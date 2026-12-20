`timescale 1ns/1ps

module tb_viterbi_top;
    parameter NUM_VECTORS = 1025;

    reg         clk;
    reg         rstn;
    reg         viterbi_enable;
    reg  [15:0] input_data;

    wire [7:0]  output_data;
    wire        output_done;

    reg  [15:0] input_vectors    [0:NUM_VECTORS-1];
    reg  [7:0]  expected_outputs [0:NUM_VECTORS-1];

    reg  [15:0] select_inputs    [0:12];
    reg  [7:0]  select_expected  [0:12];
    reg  [1:0]  select_exp_state [0:12];

    reg  [7:0]  a3_msgs          [0:7];
    reg  [15:0] a3_clean_frames  [0:7];
    reg  [15:0] a4_masks         [0:23];

    reg  [7:0]  previous_output;
    reg  [7:0]  saved_out;
    reg  [15:0] frame_tmp;
    reg  [15:0] mask_tmp;
    reg  [7:0]  exp_tmp;
    reg  [4:0]  min_pm;

    integer     i;
    integer     j;
    integer     m;
    integer     b1;
    integer     b2;
    integer     phase_idx;
    integer     bad_idx;
    integer     total_cnt;
    integer     pass_cnt;
    integer     error_count;
    integer     sec_err;
    integer     vec_pass_cnt;
    integer     vec_fail_cnt;
    integer     tc_pass_cnt;
    integer     tc_fail_cnt;
    integer     done_count;
    integer     k;
    integer     busy_cycle;

    viterbi_top dut (
        .clk            (clk),
        .rstn           (rstn),
        .viterbi_enable (viterbi_enable),
        .input_data     (input_data),
        .output_data    (output_data),
        .output_done    (output_done)
    );

    always #2.5 clk = ~clk;

    // Bo ma hoa chập K=3, R=1/2, g1=111, g2=101 (ma hoa tu MSB bit 7 den LSB bit 0)
    function [15:0] encode_viterbi;
        input [7:0] msg;
        integer     step;
        reg   [1:0] st;
        reg         u;
        reg         g1;
        reg         g2;
        reg  [15:0] frm;
        begin
            st  = 2'b00;
            frm = 16'd0;
            for (step = 0; step < 8; step = step + 1) begin
                u  = msg[7 - step];
                g1 = u ^ st[1] ^ st[0];
                g2 = u ^ st[0];
                frm[15 - 2*step -: 2] = {g1, g2};
                st = {u, st[1]};
            end
            encode_viterbi = frm;
        end
    endfunction

    // Mo hinh tham chieu Viterbi K=3, R=1/2 khop quy tac hoa va bao hoa RTL
    function [7:0] ref_viterbi_decode;
        input [15:0] frame;
        integer      step;
        integer      s;
        reg   [1:0]  rx;
        reg   [1:0]  bm00, bm01, bm10, bm11;
        reg   [4:0]  pm0, pm1, pm2, pm3;
        reg   [4:0]  npm0, npm1, npm2, npm3;
        reg   [5:0]  sa, sb;
        reg   [4:0]  ca, cb;
        reg   [3:0]  sur [0:7];
        reg   [1:0]  st;
        reg   [7:0]  dec_out;
        begin
            pm0     = 5'd0;
            pm1     = 5'd31;
            pm2     = 5'd31;
            pm3     = 5'd31;
            dec_out = 8'd0;

            for (step = 0; step < 8; step = step + 1) begin
                rx   = frame[15 - 2*step -: 2];
                bm00 = {1'b0, (rx[1] ^ 1'b0)} + {1'b0, (rx[0] ^ 1'b0)};
                bm01 = {1'b0, (rx[1] ^ 1'b0)} + {1'b0, (rx[0] ^ 1'b1)};
                bm10 = {1'b0, (rx[1] ^ 1'b1)} + {1'b0, (rx[0] ^ 1'b0)};
                bm11 = {1'b0, (rx[1] ^ 1'b1)} + {1'b0, (rx[0] ^ 1'b1)};

                // State 00: A=(00, bm00), B=(01, bm11)
                sa = {1'b0, pm0} + {4'b0000, bm00};
                sb = {1'b0, pm1} + {4'b0000, bm11};
                ca = (sa >= 6'd31) ? 5'd31 : sa[4:0];
                cb = (sb >= 6'd31) ? 5'd31 : sb[4:0];
                sur[step][0] = (ca > cb);
                npm0         = sur[step][0] ? cb : ca;

                // State 01: A=(10, bm10), B=(11, bm01)
                sa = {1'b0, pm2} + {4'b0000, bm10};
                sb = {1'b0, pm3} + {4'b0000, bm01};
                ca = (sa >= 6'd31) ? 5'd31 : sa[4:0];
                cb = (sb >= 6'd31) ? 5'd31 : sb[4:0];
                sur[step][1] = (ca > cb);
                npm1         = sur[step][1] ? cb : ca;

                // State 10: A=(00, bm11), B=(01, bm00)
                sa = {1'b0, pm0} + {4'b0000, bm11};
                sb = {1'b0, pm1} + {4'b0000, bm00};
                ca = (sa >= 6'd31) ? 5'd31 : sa[4:0];
                cb = (sb >= 6'd31) ? 5'd31 : sb[4:0];
                sur[step][2] = (ca > cb);
                npm2         = sur[step][2] ? cb : ca;

                // State 11: A=(10, bm01), B=(11, bm10)
                sa = {1'b0, pm2} + {4'b0000, bm01};
                sb = {1'b0, pm3} + {4'b0000, bm10};
                ca = (sa >= 6'd31) ? 5'd31 : sa[4:0];
                cb = (sb >= 6'd31) ? 5'd31 : sb[4:0];
                sur[step][3] = (ca > cb);
                npm3         = sur[step][3] ? cb : ca;

                pm0 = npm0;
                pm1 = npm1;
                pm2 = npm2;
                pm3 = npm3;
            end

            // SELECT: uu tien 00 -> 01 -> 10 -> 11 khi hoa
            if (pm0 <= pm1 && pm0 <= pm2 && pm0 <= pm3)
                st = 2'b00;
            else if (pm1 <= pm2 && pm1 <= pm3)
                st = 2'b01;
            else if (pm2 <= pm3)
                st = 2'b10;
            else
                st = 2'b11;

            // TRACEBACK 8 buoc (7 -> 0)
            for (s = 7; s >= 0; s = s - 1) begin
                dec_out[7 - s] = st[1];
                st             = {st[0], sur[s][st]};
            end
            ref_viterbi_decode = dec_out;
        end
    endfunction

    task check_bit;
        input         actual;
        input         expected;
        input [639:0] msg;
        input integer idx;
        begin
            total_cnt = total_cnt + 1;
            if (actual !== expected) begin
                error_count = error_count + 1;
                sec_err     = sec_err + 1;
                if (error_count <= 10) begin
                    $display("[FAIL] %0s (idx=%0d) | exp=%b got=%b", msg, idx, expected, actual);
                end
            end else begin
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    task check_vec;
        input [19:0]  actual;
        input [19:0]  expected;
        input [4:0]   width_tag;
        input [639:0] msg;
        input integer idx;
        begin
            total_cnt = total_cnt + 1;
            if (actual !== expected) begin
                error_count = error_count + 1;
                sec_err     = sec_err + 1;
                if (error_count <= 10) begin
                    $display("[FAIL] %0s (idx=%0d, w=%0d) | exp=0x%h got=0x%h",
                             msg, idx, width_tag, expected, actual);
                end
            end else begin
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    task check_byte;
        input [7:0]   actual;
        input [7:0]   expected;
        input [639:0] msg;
        input integer idx;
        begin
            total_cnt = total_cnt + 1;
            if (actual !== expected) begin
                error_count = error_count + 1;
                sec_err     = sec_err + 1;
                if (error_count <= 10) begin
                    $display("[FAIL] %0s (idx=%0d) | exp=0x%h (%b) got=0x%h (%b)",
                             msg, idx, expected, expected, actual, actual);
                end
            end else begin
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    // Kiem tra toan bo thanh ghi sau reset tai mot pha (TC-09: 1.1.1, 1.1.2, 1.2.1, 1.2.2)
    task run_reset_phase_check;
        input [2:0]   phase_sel; // 0=IDLE, 1=FWD3, 2=SELECT, 3=TB4, 4=DONE
        input [639:0] phase_name;
        integer       cyc;
        begin
            sec_err = 0;

            // Neu o IDLE, chay xong 1 khung truoc de cac thanh ghi khac 0 truoc khi reset
            if (phase_sel == 3'd0) begin
                @(negedge clk);
                input_data     = 16'h35FB;
                viterbi_enable = 1'b1;
                @(posedge clk);
                #1;
                @(negedge clk);
                viterbi_enable = 1'b0;
                repeat (18) @(posedge clk);
                #1;
                check_bit(output_done, 1'b1, "TC-09 prep IDLE: done tai E18", phase_sel);
                @(posedge clk);
                #1;
                check_bit(output_done, 1'b0, "TC-09 prep IDLE: done ha o E19", phase_sel);
            end else begin
                @(negedge clk);
                input_data     = 16'h35FB;
                viterbi_enable = 1'b1;
                @(posedge clk);
                #1;
                @(negedge clk);
                viterbi_enable = 1'b0;

                if (phase_sel == 3'd1)
                    repeat (3) @(posedge clk);   // E3: FORWARD buoc 3 (fwd_cnt=3)
                else if (phase_sel == 3'd2)
                    repeat (8) @(posedge clk);   // E8: SELECT
                else if (phase_sel == 3'd3)
                    repeat (12) @(posedge clk);  // E12: TRACEBACK buoc 4 (tb_cnt=4)
                else
                    repeat (17) @(posedge clk);  // E17: DONE
                #1;
            end

            // Kich reset giua 2 canh clock (dang o clk=1, truoc negedge)
            rstn = 1'b0;
            #1;

            // 1.1.1 & 1.1.2: Kiem tra tuc thi truoc canh clock tiep theo
            check_vec({17'd0, dut.u_ctrl.cur_st},                  20'd0,     5'd3,  "TC-09: cur_st == IDLE",       phase_sel);
            check_bit(output_done,                                 1'b0,             "TC-09: output_done == 0",     phase_sel);
            check_vec({17'd0, dut.u_ctrl.in_buf_sur_mem_fwd_cnt},  20'd0,     5'd3,  "TC-09: fwd_cnt == 0",         phase_sel);
            check_vec({17'd0, dut.u_ctrl.sur_mem_trb_tb_cnt},      20'd0,     5'd3,  "TC-09: tb_cnt == 0",          phase_sel);
            check_byte(output_data,                                8'd0,             "TC-09: output_data == 0",     phase_sel);
            check_vec({4'd0, dut.u_in_buf.frm_reg},                20'd0,     5'd16, "TC-09: frm_reg == 0",         phase_sel);
            check_vec({12'd0, dut.u_trb.work_reg},                 20'd0,     5'd8,  "TC-09: work_reg == 0",        phase_sel);
            check_vec({18'd0, dut.u_trb.tb_st},                    20'd0,     5'd2,  "TC-09: tb_st == 00",          phase_sel);
            check_vec(dut.u_met_upd.trb_pm,                        20'hFFFFF, 5'd20, "TC-09: pm00..pm11 == 31",     phase_sel);

            repeat (2) @(posedge clk);
            #1;
            rstn = 1'b1;

            // 1.2.1: Giu >= 20 chu ky va dam bao khong phat xung muon
            for (cyc = 0; cyc < 20; cyc = cyc + 1) begin
                @(posedge clk);
                #1;
                check_bit(output_done, 1'b0, "TC-09: 20 chu ky khong phat done", phase_sel);
            end

            // 1.2.2: Nap lai khung chuan 0x35FB -> 0x64
            @(negedge clk);
            input_data     = 16'h35FB;
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            @(negedge clk);
            viterbi_enable = 1'b0;
            repeat (17) @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-09 khoi phuc: output_done tai E17", phase_sel);
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b1, "TC-09 khoi phuc: output_done tai E18", phase_sel);
            check_byte(output_data, 8'h64, "TC-09 khoi phuc: output_data tai E18", phase_sel);
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-09 khoi phuc: output_done tai E19", phase_sel);

            if (sec_err == 0) begin
                $display("[PASS] TC-09 (%0s): Reset xoa du thanh ghi, 20 chu ky im lang & khoi phuc dung 0x64",
                         phase_name);
            end
        end
    endtask

    // Kiem tra phuc hoi FSM loi 101/110/111 tai IDLE, FORWARD, TRACEBACK (TC-10: 4.2.1..4.2.3)
    task run_fsm_recover_case;
        input [2:0]   phase_sel; // 0=IDLE, 1=FORWARD, 2=TRACEBACK
        input [2:0]   bad_st;
        input [15:0]  rec_frame;
        input [7:0]   rec_exp;
        input [639:0] phase_name;
        reg   [6:0]   cur_en;
        begin
            sec_err   = 0;
            saved_out = output_data;

            if (phase_sel == 3'd1) begin
                @(negedge clk);
                input_data     = 16'hE17E;
                viterbi_enable = 1'b1;
                @(posedge clk);
                #1;
                @(negedge clk);
                viterbi_enable = 1'b0;
                repeat (3) @(posedge clk);
                #1;
            end else if (phase_sel == 3'd2) begin
                @(negedge clk);
                input_data     = 16'hE17E;
                viterbi_enable = 1'b1;
                @(posedge clk);
                #1;
                @(negedge clk);
                viterbi_enable = 1'b0;
                repeat (12) @(posedge clk);
                #1;
            end

            // 4.2.1: Force cur_st thanh ma loi va check 7 enable == 0 tai #2 truoc posedge
            @(negedge clk);
            force dut.u_ctrl.cur_st = bad_st;
            #2;
            cur_en = {dut.in_buf_load_flag, dut.met_upd_init_flag, dut.met_upd_en,
                      dut.sur_mem_we, dut.trb_sel_flag, dut.trb_tb_en, dut.trb_out_flag};
            check_vec({13'd0, cur_en}, 20'd0, 5'd7, "TC-10: 7 enable == 0 khi force", bad_st);
            release dut.u_ctrl.cur_st;

            // 4.2.2: Qua 1 canh clock -> ve IDLE, xoa 2 bo dem & output_done, giu nguyen output_data
            @(posedge clk);
            #1;
            check_vec({17'd0, dut.u_ctrl.cur_st},                 20'd0, 5'd3, "TC-10: cur_st ve IDLE",      bad_st);
            check_bit(output_done,                                1'b0,        "TC-10: output_done == 0",    bad_st);
            check_vec({17'd0, dut.u_ctrl.in_buf_sur_mem_fwd_cnt}, 20'd0, 5'd3, "TC-10: fwd_cnt == 0",        bad_st);
            check_vec({17'd0, dut.u_ctrl.sur_mem_trb_tb_cnt},     20'd0, 5'd3, "TC-10: tb_cnt == 0",         bad_st);
            check_byte(output_data,                               saved_out,   "TC-10: giu output_data cu",  bad_st);

            // 4.2.3: Giai ma khung chuan ngay sau khi phuc hoi
            @(negedge clk);
            input_data     = rec_frame;
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            @(negedge clk);
            viterbi_enable = 1'b0;
            repeat (17) @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-10 giai ma: output_done tai E17", bad_st);
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b1, "TC-10 giai ma: output_done tai E18", bad_st);
            check_byte(output_data, rec_exp, "TC-10 giai ma: output_data tai E18", bad_st);
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-10 giai ma: output_done tai E19", bad_st);

            if (sec_err == 0) begin
                $display("[PASS] TC-10 (%0s | cur_st=%b): 7 enable=0, phuc hoi IDLE & giai ma dung 0x%h",
                         phase_name, bad_st, rec_exp);
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_viterbi_top (VT-024 | TC-01, TC-04..TC-12) ===");
        $display("[INFO] Chu ky dong ho: 5.0 ns | Tai du lieu tu ../tb/data_file/input.txt & output.txt");

        clk            = 1'b0;
        rstn           = 1'b0;
        viterbi_enable = 1'b0;
        input_data     = 16'd0;
        total_cnt      = 0;
        pass_cnt       = 0;
        error_count    = 0;
        vec_pass_cnt   = 0;
        vec_fail_cnt   = 0;
        done_count     = 0;

        $readmemb("../tb/data_file/input.txt", input_vectors);
        $readmemb("../tb/data_file/output.txt", expected_outputs);
        $display("[INFO] Da nap thanh cong %0d/%0d vector kiem thu", NUM_VECTORS, NUM_VECTORS);

        // Bang A.2: 13 vector pha SELECT
        select_inputs[0]  = 16'h0000; select_expected[0]  = 8'h00; select_exp_state[0]  = 2'b00;
        select_inputs[1]  = 16'h0006; select_expected[1]  = 8'h02; select_exp_state[1]  = 2'b01;
        select_inputs[2]  = 16'h0003; select_expected[2]  = 8'h01; select_exp_state[2]  = 2'b10;
        select_inputs[3]  = 16'h0005; select_expected[3]  = 8'h03; select_exp_state[3]  = 2'b11;
        select_inputs[4]  = 16'h0001; select_expected[4]  = 8'h00; select_exp_state[4]  = 2'b00;
        select_inputs[5]  = 16'h000C; select_expected[5]  = 8'h02; select_exp_state[5]  = 2'b01;
        select_inputs[6]  = 16'h0011; select_expected[6]  = 8'h00; select_exp_state[6]  = 2'b00;
        select_inputs[7]  = 16'h001F; select_expected[7]  = 8'h04; select_exp_state[7]  = 2'b00;
        select_inputs[8]  = 16'h0012; select_expected[8]  = 8'h00; select_exp_state[8]  = 2'b00;
        select_inputs[9]  = 16'h001C; select_expected[9]  = 8'h02; select_exp_state[9]  = 2'b01;
        select_inputs[10] = 16'h0014; select_expected[10] = 8'h00; select_exp_state[10] = 2'b00;
        select_inputs[11] = 16'h0114; select_expected[11] = 8'h00; select_exp_state[11] = 2'b00;
        select_inputs[12] = 16'h4501; select_expected[12] = 8'h00; select_exp_state[12] = 2'b00;

        // Bang A.3: 8 ban tin dai dien va khung sach
        a3_msgs[0] = 8'h00; a3_clean_frames[0] = 16'h0000;
        a3_msgs[1] = 8'hFF; a3_clean_frames[1] = 16'hDAAA;
        a3_msgs[2] = 8'hAA; a3_clean_frames[2] = 16'hE222;
        a3_msgs[3] = 8'h55; a3_clean_frames[3] = 16'h3888;
        a3_msgs[4] = 8'h0F; a3_clean_frames[4] = 16'h00DA;
        a3_msgs[5] = 8'hF0; a3_clean_frames[5] = 16'hDA70;
        a3_msgs[6] = 8'h64; a3_clean_frames[6] = 16'h35FB;
        a3_msgs[7] = 8'hB2; a3_clean_frames[7] = 16'hE17E;

        // Bang A.4: 24 mat na loi 2..16 bit
        a4_masks[0]  = 16'hC000; a4_masks[1]  = 16'h0840; a4_masks[2]  = 16'h0003; a4_masks[3]  = 16'h8001;
        a4_masks[4]  = 16'h0007; a4_masks[5]  = 16'h8104; a4_masks[6]  = 16'h0F00; a4_masks[7]  = 16'h8421;
        a4_masks[8]  = 16'h1F00; a4_masks[9]  = 16'hA502; a4_masks[10] = 16'h003F; a4_masks[11] = 16'hA82A;
        a4_masks[12] = 16'h007F; a4_masks[13] = 16'h552A; a4_masks[14] = 16'h00FF; a4_masks[15] = 16'hAA55;
        a4_masks[16] = 16'h01FF; a4_masks[17] = 16'h03FF; a4_masks[18] = 16'h07FF; a4_masks[19] = 16'h0FFF;
        a4_masks[20] = 16'h1FFF; a4_masks[21] = 16'h3FFF; a4_masks[22] = 16'h7FFF; a4_masks[23] = 16'hFFFF;

        repeat (3) @(posedge clk);
        #1;
        rstn = 1'b1;

        @(negedge clk);

        // =====================================================================
        // 1. TC-12 & 2.1.1: Kiem tra 1025 vector tu tb/data_file/ (khoang cach 20 chu ky)
        // =====================================================================
        for (i = 0; i < NUM_VECTORS; i = i + 1) begin
            sec_err        = 0;
            input_data     = input_vectors[i];
            viterbi_enable = 1'b1;

            @(posedge clk);
            #1;

            // 2.1.1: Kiem tra trang thai & thanh ghi ngay tai E0
            if (i == 0) begin
                check_vec({4'd0, dut.u_in_buf.frm_reg}, {4'd0, input_vectors[0]}, 5'd16, "2.1.1 E0: frm_reg == input_data", 0);
                check_vec(dut.u_met_upd.trb_pm, 20'hFFFE0, 5'd20, "2.1.1 E0: PM = (0,31,31,31)", 0);
                check_vec({17'd0, dut.u_ctrl.in_buf_sur_mem_fwd_cnt}, 20'd0, 5'd3, "2.1.1 E0: fwd_cnt == 0", 0);
                check_vec({17'd0, dut.u_ctrl.cur_st}, 20'd1, 5'd3, "2.1.1 E0: cur_st == FORWARD", 0);
                if (sec_err == 0) begin
                    $display("[PASS] 2.1.1 Tai canh E0: frm_reg, PM=(0,31,31,31), fwd_cnt=0, cur_st=FORWARD");
                end
            end

            check_bit(output_done, 1'b0, "1025-vec: output_done sau E0", i);

            repeat (18) @(posedge clk);
            #1;

            check_bit(output_done, 1'b1, "1025-vec: output_done tai E18", i);
            check_byte(output_data, expected_outputs[i], "1025-vec: output_data tai E18", i);

            @(negedge clk);
            viterbi_enable = 1'b0;

            @(posedge clk);
            #1;

            check_bit(output_done, 1'b0, "1025-vec: output_done sau E19", i);

            if (sec_err == 0)
                vec_pass_cnt = vec_pass_cnt + 1;
            else
                vec_fail_cnt = vec_fail_cnt + 1;

            if (((i + 1) % 256 == 0) || (i == NUM_VECTORS - 1)) begin
                $display("[INFO] Tien do TC-12: da kiem tra %0d/%0d vector (Pass=%0d, Fail=%0d)",
                         i + 1, NUM_VECTORS, vec_pass_cnt, vec_fail_cnt);
            end

            if (i < NUM_VECTORS - 1) begin
                @(negedge clk);
            end
        end

        if (vec_fail_cnt == 0) begin
            $display("[PASS] TC-12: Giai ma chinh xac toan bo %0d/%0d vector khung 16-bit", NUM_VECTORS, NUM_VECTORS);
        end

        // =====================================================================
        // 2. TC-07 (2.2.2, 2.2.3, 5.1.3): Doi du lieu sau E0 & chay lien tiep 19 chu ky
        // =====================================================================
        sec_err = 0;
        @(negedge clk);
        input_data     = input_vectors[0];
        viterbi_enable = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        input_data = input_vectors[1];

        repeat (17) @(posedge clk);
        #1;

        check_bit(output_done, 1'b0, "Lien tiep 19cc: output_done tai E17 khung 0", 0);

        @(posedge clk);
        #1;

        check_bit(output_done, 1'b1, "Lien tiep 19cc: output_done tai E18 khung 0", 0);
        check_byte(output_data, expected_outputs[0], "Lien tiep 19cc: output_data khung 0", 0);

        @(posedge clk);
        #1;

        check_bit(output_done, 1'b0, "Lien tiep 19cc: output_done ha ve 0 tai E19", 0);

        repeat (18) @(posedge clk);
        #1;

        check_bit(output_done, 1'b1, "Lien tiep 19cc: output_done tai E18 khung 1", 1);
        check_byte(output_data, expected_outputs[1], "Lien tiep 19cc: output_data khung 1", 1);

        if (sec_err == 0) begin
            $display("[PASS] TC-07 (19 chu ky): Doi input_data sau E0, giu enable den E19 & giai ma dung 2 khung");
        end

        @(negedge clk);
        viterbi_enable = 1'b0;

        @(posedge clk);
        #1;

        // =====================================================================
        // 3. TC-04 (3.5.1..3.5.5): Kiem tra 13 vector SELECT S01..S13 (Bang A.2)
        // =====================================================================
        for (j = 0; j < 13; j = j + 1) begin
            sec_err = 0;
            @(negedge clk);
            input_data     = select_inputs[j];
            viterbi_enable = 1'b1;

            @(posedge clk);
            #1;

            @(negedge clk);
            viterbi_enable = 1'b0;

            repeat (9) @(posedge clk);
            #1;
            check_vec({18'd0, dut.u_trb.tb_st}, {18'd0, select_exp_state[j]}, 5'd2,
                      "SELECT Bang A.2: tb_st sau SELECT", j + 1);

            repeat (8) @(posedge clk);
            #1;

            check_bit(output_done, 1'b0, "SELECT Bang A.2: output_done tai E17", j + 1);

            @(posedge clk);
            #1;

            check_bit(output_done, 1'b1, "SELECT Bang A.2: output_done tai E18", j + 1);
            check_byte(output_data, select_expected[j], "SELECT Bang A.2: output_data", j + 1);

            @(posedge clk);
            #1;

            check_bit(output_done, 1'b0, "SELECT Bang A.2: output_done tai E19", j + 1);

            if (sec_err == 0) begin
                if (j + 1 < 10)
                    $display("[PASS] SELECT S0%0d: input=0x%h -> state=%b, output_data=0x%h",
                             j + 1, select_inputs[j], select_exp_state[j], select_expected[j]);
                else
                    $display("[PASS] SELECT S%0d: input=0x%h -> state=%b, output_data=0x%h",
                             j + 1, select_inputs[j], select_exp_state[j], select_expected[j]);
            end
        end

        // =====================================================================
        // 4. TC-08 (5.2.1): Cho 10 chu ky IDLE va giu nguyen output_data den E18
        // =====================================================================
        sec_err = 0;
        @(negedge clk);
        input_data     = 16'h35FB; // Ban tin 0x64
        viterbi_enable = 1'b1;
        @(posedge clk);
        #1;
        @(negedge clk);
        viterbi_enable = 1'b0;
        repeat (18) @(posedge clk);
        #1;
        check_bit(output_done, 1'b1, "TC-08 khung 1: output_done tai E18", 1);
        check_byte(output_data, 8'h64, "TC-08 khung 1: output_data == 0x64", 1);

        previous_output = output_data;

        // Cho 10 chu ky o IDLE (E19 + 9 chu ky IDLE)
        repeat (10) begin
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-08 cho IDLE: output_done == 0", 0);
            check_byte(output_data, previous_output, "TC-08 cho IDLE: giu output_data", 0);
        end

        @(negedge clk);
        input_data     = 16'hE17E; // Ban tin 0xB2
        viterbi_enable = 1'b1;
        @(posedge clk);
        #1;
        check_byte(output_data, previous_output, "TC-08 khung 2 E0: giu output_data", 2);
        check_bit(output_done, 1'b0, "TC-08 khung 2 E0: output_done == 0", 2);

        @(negedge clk);
        viterbi_enable = 1'b0;

        repeat (17) begin
            @(posedge clk);
            #1;
            check_byte(output_data, previous_output, "TC-08 khung 2 E1..E17: giu output_data", 2);
            check_bit(output_done, 1'b0, "TC-08 khung 2 E1..E17: output_done == 0", 2);
        end

        @(posedge clk);
        #1;
        check_bit(output_done, 1'b1, "TC-08 khung 2 E18: output_done == 1", 2);
        check_byte(output_data, 8'hB2, "TC-08 khung 2 E18: cap nhat 0xB2", 2);

        @(posedge clk);
        #1;
        check_bit(output_done, 1'b0, "TC-08 khung 2 E19: output_done == 0", 2);

        if (sec_err == 0) begin
            $display("[PASS] TC-08: Giu output_data=0x%h qua 10 chu ky IDLE + 17 chu ky xu ly, doi 0x%h tai E18",
                     previous_output, output_data);
        end

        // =====================================================================
        // 5. TC-09 (1.1.1..1.2.2): Reset giua khung tai du 5 pha & luc output_done=1
        // =====================================================================
        run_reset_phase_check(3'd0, "IDLE");
        run_reset_phase_check(3'd1, "FORWARD_B3");
        run_reset_phase_check(3'd2, "SELECT");
        run_reset_phase_check(3'd3, "TRACEBACK_B4");
        run_reset_phase_check(3'd4, "DONE");

        // 1.1.3 bo sung: Kiem tra ha rstn=0 giua 2 canh clock ngay khi output_done == 1 tai E18
        sec_err = 0;
        @(negedge clk);
        input_data     = 16'h35FB;
        viterbi_enable = 1'b1;
        @(posedge clk);
        #1;
        @(negedge clk);
        viterbi_enable = 1'b0;
        repeat (18) @(posedge clk);
        #1;
        check_bit(output_done, 1'b1, "TC-09 1.1.3: output_done == 1 truoc khi reset", 1);
        rstn = 1'b0;
        #1;
        check_bit(output_done, 1'b0, "TC-09 1.1.3: output_done doi ngay ve 0", 1);
        check_byte(output_data, 8'd0, "TC-09 1.1.3: output_data doi ngay ve 0", 1);
        check_vec(dut.u_met_upd.trb_pm, 20'hFFFFF, 5'd20, "TC-09 1.1.3: PM doi ngay ve 31", 1);

        repeat (2) @(posedge clk);
        #1;
        rstn = 1'b1;
        repeat (3) @(posedge clk);

        if (sec_err == 0) begin
            $display("[PASS] TC-09 (1.1.3): Reset giua 2 canh clock khi output_done=1 xoa ngay output_done & PM=31");
        end

        // =====================================================================
        // 6. TC-07 (2.2.1 & 2.2.4): Bo qua viterbi_enable khi ban & khoang cach 18/25
        // =====================================================================
        for (k = 0; k < 4; k = k + 1) begin
            sec_err    = 0;
            done_count = 0;

            if (k == 0)
                busy_cycle = 1;
            else if (k == 1)
                busy_cycle = 9;
            else if (k == 2)
                busy_cycle = 17;
            else
                busy_cycle = 18;

            @(negedge clk);
            input_data     = input_vectors[k];
            viterbi_enable = 1'b1;

            @(posedge clk);
            #1;
            if (output_done === 1'b1) done_count = done_count + 1;

            repeat (busy_cycle) begin
                @(negedge clk);
                if (output_done === 1'b1) done_count = done_count + 1;
            end

            input_data     = input_vectors[k + 1];
            viterbi_enable = 1'b1;

            @(posedge clk);
            #1;
            if (output_done === 1'b1) done_count = done_count + 1;

            if (busy_cycle < 18) begin
                check_bit(output_done, 1'b0, "TC-07: output_done khi kich enable luc ban", busy_cycle);
            end

            @(negedge clk);
            viterbi_enable = 1'b0;

            repeat (18 - busy_cycle) begin
                @(posedge clk);
                #1;
                if (output_done === 1'b1) done_count = done_count + 1;
            end

            check_bit(output_done, 1'b1, "TC-07: output_done tai E18", busy_cycle);
            check_byte(output_data, expected_outputs[k], "TC-07: output_data tai E18", busy_cycle);
            check_vec({16'd0, done_count[3:0]}, 20'd1, 5'd4, "TC-07: chi co 1 xung output_done", busy_cycle);

            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-07: output_done tai E19", busy_cycle);

            // Voi khoang cach 18 chu ky (busy_cycle=18), cho them 18 chu ky xac nhan khung sau bi bo qua
            if (busy_cycle == 18) begin
                repeat (18) begin
                    @(posedge clk);
                    #1;
                    check_bit(output_done, 1'b0, "TC-07 (18cc): khung sau bi bo qua, khong phat done", 18);
                end
            end

            if (sec_err == 0) begin
                $display("[PASS] TC-07 (busy_cycle=%0d): Bo qua enable khi ban, 1 xung done & giai ma dung khung %0d",
                         busy_cycle, k);
            end

            @(negedge clk);
            rstn = 1'b0;
            #1;
            rstn = 1'b1;
            repeat (3) @(posedge clk);
        end

        // 2.2.4 bo sung: Khoang cach 25 chu ky giua 2 khung (nhan & giai ma dung)
        sec_err = 0;
        @(negedge clk);
        input_data     = 16'h35FB;
        viterbi_enable = 1'b1;
        @(posedge clk);
        #1;
        @(negedge clk);
        viterbi_enable = 1'b0;
        repeat (18) @(posedge clk);
        #1;
        check_bit(output_done, 1'b1, "TC-07 (25cc) khung 1: output_done tai E18", 1);
        check_byte(output_data, 8'h64, "TC-07 (25cc) khung 1: output_data == 0x64", 1);

        repeat (6) begin
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-07 (25cc) cho IDLE: output_done == 0", 1);
        end

        @(negedge clk);
        input_data     = 16'hE17E;
        viterbi_enable = 1'b1;
        @(posedge clk);
        #1; // Day la E25 ke tu E0 khung 1
        @(negedge clk);
        viterbi_enable = 1'b0;
        repeat (17) @(posedge clk);
        #1;
        check_bit(output_done, 1'b0, "TC-07 (25cc) khung 2: output_done tai E17", 2);
        @(posedge clk);
        #1;
        check_bit(output_done, 1'b1, "TC-07 (25cc) khung 2: output_done tai E18", 2);
        check_byte(output_data, 8'hB2, "TC-07 (25cc) khung 2: output_data == 0xB2", 2);
        @(posedge clk);
        #1;
        check_bit(output_done, 1'b0, "TC-07 (25cc) khung 2: output_done tai E19", 2);

        if (sec_err == 0) begin
            $display("[PASS] TC-07 (2.2.4 - 25 chu ky): Nhan va giai ma dung khung thu 2 sau 25 chu ky");
        end

        // =====================================================================
        // 7. TC-10 (4.2.1..4.2.3): Phuc hoi FSM 101/110/111 tai IDLE, FORWARD, TRACEBACK
        // =====================================================================
        for (phase_idx = 0; phase_idx < 3; phase_idx = phase_idx + 1) begin
            for (bad_idx = 0; bad_idx < 3; bad_idx = bad_idx + 1) begin
                if (bad_idx == 0)
                    run_fsm_recover_case(phase_idx[2:0], 3'b101, 16'h35FB, 8'h64,
                                         (phase_idx == 0) ? "IDLE" : (phase_idx == 1) ? "FORWARD" : "TRACEBACK");
                else if (bad_idx == 1)
                    run_fsm_recover_case(phase_idx[2:0], 3'b110, 16'hE17E, 8'hB2,
                                         (phase_idx == 0) ? "IDLE" : (phase_idx == 1) ? "FORWARD" : "TRACEBACK");
                else
                    run_fsm_recover_case(phase_idx[2:0], 3'b111, 16'hDA70, 8'hF0,
                                         (phase_idx == 0) ? "IDLE" : (phase_idx == 1) ? "FORWARD" : "TRACEBACK");
            end
        end

        // =====================================================================
        // 8. TC-05 (5.2.2): Giai ma 256 ban tin sach (0..255), PM cuoi min == 0, tre 18cc
        // =====================================================================
        tc_pass_cnt = 0;
        tc_fail_cnt = 0;
        for (i = 0; i < 256; i = i + 1) begin
            sec_err   = 0;
            frame_tmp = encode_viterbi(i[7:0]);

            @(negedge clk);
            input_data     = frame_tmp;
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-05: output_done sau E0", i);

            @(negedge clk);
            viterbi_enable = 1'b0;

            repeat (8) @(posedge clk);
            #1;
            // Tai E8 (sau 8 buoc FORWARD), PM cua trang thai cuoi phai bang 0
            min_pm = dut.u_met_upd.pm00;
            if (dut.u_met_upd.pm01 < min_pm) min_pm = dut.u_met_upd.pm01;
            if (dut.u_met_upd.pm10 < min_pm) min_pm = dut.u_met_upd.pm10;
            if (dut.u_met_upd.pm11 < min_pm) min_pm = dut.u_met_upd.pm11;
            check_vec({15'd0, min_pm}, 20'd0, 5'd5, "TC-05: PM cuoi nho nhat == 0", i);

            repeat (9) @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-05: output_done tai E17", i);

            @(posedge clk);
            #1;
            check_bit(output_done, 1'b1, "TC-05: output_done tai E18", i);
            check_byte(output_data, i[7:0], "TC-05: output_data == ban tin goc", i);

            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-05: output_done tai E19", i);

            if (sec_err == 0)
                tc_pass_cnt = tc_pass_cnt + 1;
            else
                tc_fail_cnt = tc_fail_cnt + 1;
        end
        if (tc_fail_cnt == 0) begin
            $display("[PASS] TC-05: Giai ma 256/256 ban tin sach (0..255), PM cuoi=0 & tre dung 18 chu ky");
        end

        // =====================================================================
        // 9. TC-06 (5.2.4, 5.2.5, 5.2.6): Bang A.3, 0xE93E, 4096 loi don, 120x8 loi 2b & A.4
        // =====================================================================
        // 9a. 8 ban tin Bang A.3 voi 0 loi + ca loi 0xE93E (5.2.4)
        sec_err = 0;
        for (m = 0; m < 8; m = m + 1) begin
            frame_tmp = encode_viterbi(a3_msgs[m]);
            check_vec({4'd0, frame_tmp}, {4'd0, a3_clean_frames[m]}, 5'd16, "TC-06 A.3: encoder khop bang", m);

            @(negedge clk);
            input_data     = a3_clean_frames[m];
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            @(negedge clk);
            viterbi_enable = 1'b0;
            repeat (17) @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-06 A.3: output_done tai E17", m);
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b1, "TC-06 A.3: output_done tai E18", m);
            check_byte(output_data, a3_msgs[m], "TC-06 A.3: output_data 0 loi", m);
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-06 A.3: output_done tai E19", m);
        end

        // Ca 0xE93E = 0xE17E ^ 0x0840
        frame_tmp = 16'hE17E ^ 16'h0840;
        exp_tmp   = ref_viterbi_decode(frame_tmp);
        @(negedge clk);
        input_data     = frame_tmp;
        viterbi_enable = 1'b1;
        @(posedge clk);
        #1;
        @(negedge clk);
        viterbi_enable = 1'b0;
        repeat (18) @(posedge clk);
        #1;
        check_bit(output_done, 1'b1, "TC-06 0xE93E: output_done tai E18", 0);
        check_byte(output_data, exp_tmp, "TC-06 0xE93E: khop mo hinh tham chieu", 0);
        @(posedge clk);
        #1;
        check_bit(output_done, 1'b0, "TC-06 0xE93E: output_done tai E19", 0);
        if (sec_err == 0) begin
            $display("[PASS] TC-06 (5.2.4): 8/8 ban tin Bang A.3 (0 loi) & ca loi 0xE93E -> 0x%h", exp_tmp);
        end

        // 9b. Quet 4.096 ca loi don: 256 ban tin x 16 vi tri bit tu MSB->LSB (5.2.5 & R3)
        tc_pass_cnt = 0;
        tc_fail_cnt = 0;
        for (i = 0; i < 256; i = i + 1) begin
            for (b1 = 0; b1 < 16; b1 = b1 + 1) begin
                sec_err   = 0;
                frame_tmp = encode_viterbi(i[7:0]) ^ (16'h8000 >> b1);
                exp_tmp   = ref_viterbi_decode(frame_tmp);

                @(negedge clk);
                input_data     = frame_tmp;
                viterbi_enable = 1'b1;
                @(posedge clk);
                #1;
                @(negedge clk);
                viterbi_enable = 1'b0;
                repeat (18) @(posedge clk);
                #1;
                check_bit(output_done, 1'b1, "TC-06 1-bit: output_done tai E18", (i * 16) + b1);
                if (b1 < 14) begin
                    check_byte(output_data, i[7:0], "TC-06 1-bit (14 bit dau): khoi phuc ban tin goc", (i * 16) + b1);
                end
                check_byte(output_data, exp_tmp, "TC-06 1-bit: khop mo hinh tham chieu", (i * 16) + b1);
                @(posedge clk);
                #1;

                if (sec_err == 0)
                    tc_pass_cnt = tc_pass_cnt + 1;
                else
                    tc_fail_cnt = tc_fail_cnt + 1;
            end
        end
        if (tc_fail_cnt == 0) begin
            $display("[PASS] TC-06 (5.2.5): Quet 4096/4096 ca loi don (3584 ca 14 bit dau & 512 ca 2 bit cuoi)");
        end

        // 9c. 8 ban tin Bang A.3 x (120 cap loi 2 bit + 24 mat na Bang A.4) (5.2.6)
        tc_pass_cnt = 0;
        tc_fail_cnt = 0;
        for (m = 0; m < 8; m = m + 1) begin
            for (b1 = 0; b1 < 16; b1 = b1 + 1) begin
                for (b2 = b1 + 1; b2 < 16; b2 = b2 + 1) begin
                    sec_err   = 0;
                    mask_tmp  = (16'h0001 << b1) | (16'h0001 << b2);
                    frame_tmp = a3_clean_frames[m] ^ mask_tmp;
                    exp_tmp   = ref_viterbi_decode(frame_tmp);

                    @(negedge clk);
                    input_data     = frame_tmp;
                    viterbi_enable = 1'b1;
                    @(posedge clk);
                    #1;
                    @(negedge clk);
                    viterbi_enable = 1'b0;
                    repeat (18) @(posedge clk);
                    #1;
                    check_bit(output_done, 1'b1, "TC-06 2-bit: output_done tai E18", m);
                    check_byte(output_data, exp_tmp, "TC-06 2-bit: khop mo hinh tham chieu", m);
                    @(posedge clk);
                    #1;

                    if (sec_err == 0)
                        tc_pass_cnt = tc_pass_cnt + 1;
                    else
                        tc_fail_cnt = tc_fail_cnt + 1;
                end
            end

            for (k = 0; k < 24; k = k + 1) begin
                sec_err   = 0;
                frame_tmp = a3_clean_frames[m] ^ a4_masks[k];
                exp_tmp   = ref_viterbi_decode(frame_tmp);

                @(negedge clk);
                input_data     = frame_tmp;
                viterbi_enable = 1'b1;
                @(posedge clk);
                #1;
                @(negedge clk);
                viterbi_enable = 1'b0;
                repeat (18) @(posedge clk);
                #1;
                check_bit(output_done, 1'b1, "TC-06 A.4: output_done tai E18", (m * 24) + k);
                check_byte(output_data, exp_tmp, "TC-06 A.4: khop mo hinh tham chieu", (m * 24) + k);
                @(posedge clk);
                #1;

                if (sec_err == 0)
                    tc_pass_cnt = tc_pass_cnt + 1;
                else
                    tc_fail_cnt = tc_fail_cnt + 1;
            end
        end
        if (tc_fail_cnt == 0) begin
            $display("[PASS] TC-06 (5.2.6): 8x120=960 cap loi 2-bit & 8x24=192 mat na Bang A.4 khop 100%%");
        end

        // =====================================================================
        // 10. TC-11 (5.2.3): Vet can 65.536 gia tri input_data x 2 luot (cach 19cc)
        // =====================================================================
        // Luot 1: 0x0000 -> 0xFFFF
        tc_pass_cnt = 0;
        tc_fail_cnt = 0;
        for (i = 0; i < 65536; i = i + 1) begin
            sec_err = 0;
            exp_tmp = ref_viterbi_decode(i[15:0]);

            @(negedge clk);
            input_data     = i[15:0];
            viterbi_enable = 1'b1;

            @(posedge clk); // E0 (cung la E19 cua khung truoc)
            #1;
            check_bit(output_done, 1'b0, "TC-11 L1: output_done sau E0", i);

            @(negedge clk);
            viterbi_enable = 1'b0;

            repeat (17) @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-11 L1: output_done tai E17", i);

            @(posedge clk); // E18
            #1;
            check_bit(output_done, 1'b1, "TC-11 L1: output_done tai E18", i);
            check_byte(output_data, exp_tmp, "TC-11 L1: output_data khop tham chieu", i);

            if (sec_err == 0)
                tc_pass_cnt = tc_pass_cnt + 1;
            else
                tc_fail_cnt = tc_fail_cnt + 1;

            if (((i + 1) % 16384) == 0) begin
                $display("[INFO] Tien do TC-11 Luot 1: %0d/65536 (Pass=%0d, Fail=%0d)",
                         i + 1, tc_pass_cnt, tc_fail_cnt);
            end
        end
        @(posedge clk);
        #1;
        check_bit(output_done, 1'b0, "TC-11 L1: output_done ha o E19 cuoi", 65535);
        if (tc_fail_cnt == 0) begin
            $display("[PASS] TC-11 Luot 1 (0x0000 -> 0xFFFF): 65536/65536 khung khop tham chieu (cach 19cc)");
        end

        // Luot 2: 0xFFFF -> 0x0000
        tc_pass_cnt = 0;
        tc_fail_cnt = 0;
        for (i = 65535; i >= 0; i = i - 1) begin
            sec_err = 0;
            exp_tmp = ref_viterbi_decode(i[15:0]);

            @(negedge clk);
            input_data     = i[15:0];
            viterbi_enable = 1'b1;

            @(posedge clk); // E0 (cach nhau 19cc)
            #1;
            check_bit(output_done, 1'b0, "TC-11 L2: output_done sau E0", i);

            @(negedge clk);
            viterbi_enable = 1'b0;

            repeat (17) @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC-11 L2: output_done tai E17", i);

            @(posedge clk); // E18
            #1;
            check_bit(output_done, 1'b1, "TC-11 L2: output_done tai E18", i);
            check_byte(output_data, exp_tmp, "TC-11 L2: output_data khop tham chieu", i);

            if (sec_err == 0)
                tc_pass_cnt = tc_pass_cnt + 1;
            else
                tc_fail_cnt = tc_fail_cnt + 1;

            if ((i % 16384) == 0) begin
                $display("[INFO] Tien do TC-11 Luot 2: da kiem tra %0d/65536 (Pass=%0d, Fail=%0d)",
                         65536 - i, tc_pass_cnt, tc_fail_cnt);
            end
        end
        @(posedge clk);
        #1;
        check_bit(output_done, 1'b0, "TC-11 L2: output_done ha o E19 cuoi", 0);
        if (tc_fail_cnt == 0) begin
            $display("[PASS] TC-11 Luot 2 (0xFFFF -> 0x0000): 65536/65536 khung khop tham chieu (cach 19cc)");
        end

        if (error_count > 10) begin
            $display("[INFO] Da an bot %0d loi tiep theo de giu log gon", error_count - 10);
        end

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_viterbi_top | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, error_count, $realtime);
        if (error_count == 0)
            $display("=== KET QUA tb_viterbi_top: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_viterbi_top: FAIL (%0d loi) ===", error_count);

        $finish;
    end
endmodule
