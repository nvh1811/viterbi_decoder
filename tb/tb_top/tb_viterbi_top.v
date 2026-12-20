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

    reg  [7:0]  previous_output;
    reg  [7:0]  exp_tmp;

    integer     i;
    integer     j;
    integer     k;
    integer     f;
    integer     busy_cycle;
    integer     done_count;
    integer     total_cnt;
    integer     pass_cnt;
    integer     error_count;
    integer     sec_err;
    integer     vec_pass_cnt;
    integer     vec_fail_cnt;
    integer     exh_fail_cnt;

    viterbi_top dut (
        .clk            (clk),
        .rstn           (rstn),
        .viterbi_enable (viterbi_enable),
        .input_data     (input_data),
        .output_data    (output_data),
        .output_done    (output_done)
    );

    always #2.5 clk = ~clk;

    // Mo hinh tham chieu chuan 5-bit Viterbi K=3, R=1/2 (g1=111, g2=101, hoa A & 00->01->10->11)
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

                sa = {1'b0, pm0} + {4'b0000, bm00};
                sb = {1'b0, pm1} + {4'b0000, bm11};
                ca = (sa >= 6'd31) ? 5'd31 : sa[4:0];
                cb = (sb >= 6'd31) ? 5'd31 : sb[4:0];
                sur[step][0] = (ca > cb);
                npm0         = sur[step][0] ? cb : ca;

                sa = {1'b0, pm2} + {4'b0000, bm10};
                sb = {1'b0, pm3} + {4'b0000, bm01};
                ca = (sa >= 6'd31) ? 5'd31 : sa[4:0];
                cb = (sb >= 6'd31) ? 5'd31 : sb[4:0];
                sur[step][1] = (ca > cb);
                npm1         = sur[step][1] ? cb : ca;

                sa = {1'b0, pm0} + {4'b0000, bm11};
                sb = {1'b0, pm1} + {4'b0000, bm00};
                ca = (sa >= 6'd31) ? 5'd31 : sa[4:0];
                cb = (sb >= 6'd31) ? 5'd31 : sb[4:0];
                sur[step][2] = (ca > cb);
                npm2         = sur[step][2] ? cb : ca;

                sa = {1'b0, pm2} + {4'b0000, bm01};
                sb = {1'b0, pm3} + {4'b0000, bm10};
                ca = (sa >= 6'd31) ? 5'd31 : sa[4:0];
                cb = (sb >= 6'd31) ? 5'd31 : sb[4:0];
                sur[step][3] = (ca > cb);
                npm3         = sur[step][3] ? cb : ca;

                pm0 = npm0; pm1 = npm1; pm2 = npm2; pm3 = npm3;
            end

            if (pm0 <= pm1 && pm0 <= pm2 && pm0 <= pm3)
                st = 2'b00;
            else if (pm1 <= pm2 && pm1 <= pm3)
                st = 2'b01;
            else if (pm2 <= pm3)
                st = 2'b10;
            else
                st = 2'b11;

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
                    $display("[FAIL] %0s (idx=%0d) | exp=0x%02h got=0x%02h", msg, idx, expected, actual);
                end
            end else begin
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    // Kiem tra reset bat dong bo tai tung pha: 0=IDLE, 1=RUN, 2=DONE
    task run_reset_phase_check;
        input [1:0]   phase_sel;
        input [639:0] phase_name;
        integer       cyc;
        begin
            sec_err = 0;

            @(negedge clk);
            input_data     = 16'h35FB; // Ban tin 0x64
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            @(negedge clk);
            viterbi_enable = 1'b0;

            if (phase_sel == 2'd0) begin
                repeat (8) @(posedge clk); // E8: done=1
                #1;
                check_bit(output_done, 1'b1, "Reset prep IDLE: done tai E8", phase_sel);
                @(posedge clk);            // E9: done=0, IDLE
                #1;
            end else if (phase_sel == 2'd1) begin
                repeat (3) @(posedge clk); // E3: giua pha RUN
                #1;
            end else begin
                repeat (7) @(posedge clk); // E7: pha DONE
                #1;
            end

            // Kich reset giua 2 canh clock
            rstn = 1'b0;
            #1;
            check_bit(output_done, 1'b0, "Reset tuc thi: output_done == 0", phase_sel);
            check_byte(output_data, 8'd0, "Reset tuc thi: output_data == 0", phase_sel);

            repeat (2) @(posedge clk);
            #1;
            rstn = 1'b1;

            // 15 chu ky IDLE khong phat xung done muon
            for (cyc = 0; cyc < 15; cyc = cyc + 1) begin
                @(posedge clk);
                #1;
                check_bit(output_done, 1'b0, "Sau reset: khong phat done muon", phase_sel);
            end

            // Nap lai khung chuan 0x35FB -> 0x64
            @(negedge clk);
            input_data     = 16'h35FB;
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            @(negedge clk);
            viterbi_enable = 1'b0;
            repeat (7) @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "Phuc hoi sau reset: done==0 tai E7", phase_sel);
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b1, "Phuc hoi sau reset: done==1 tai E8", phase_sel);
            check_byte(output_data, 8'h64, "Phuc hoi sau reset: data==0x64 tai E8", phase_sel);
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "Phuc hoi sau reset: done==0 tai E9", phase_sel);

            if (sec_err == 0) begin
                $display("[PASS] Reset tai pha %0s: xoa output, im lang & khoi phuc dung 0x64", phase_name);
            end
        end
    endtask

    // Kiem tra phuc hoi trang thai FSM bat hop le 2'b11 (TC-10) tai 3 pha: 0=IDLE, 1=RUN, 2=DONE
    task run_illegal_state_check;
        input [1:0]   phase_sel;
        input [639:0] phase_name;
        begin
            sec_err = 0;

            // Buoc 1: Giai ma khung 0x35FB -> 0x64 de output_data khac 0 (chung minh giu gia tri)
            @(negedge clk);
            input_data     = 16'h35FB;
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            @(negedge clk);
            viterbi_enable = 1'b0;
            repeat (8) @(posedge clk); // E8: output_data = 0x64, output_done = 1
            #1;
            check_bit(output_done, 1'b1, "TC10 prep: done==1 tai E8", phase_sel);
            check_byte(output_data, 8'h64, "TC10 prep: output_data==0x64 tai E8", phase_sel);
            @(posedge clk);            // E9: ve IDLE, output_done = 0, output_data giu 0x64
            #1;

            // Buoc 2: Dua DUT vao pha muc tieu (IDLE / RUN / DONE) trong khi output_data van la 0x64
            if (phase_sel == 2'd0) begin
                check_bit(dut.u_ctrl.cur_st == 2'b00, 1'b1, "TC10 prep IDLE: cur_st==00", phase_sel);
            end else begin
                @(negedge clk);
                input_data     = 16'hE17E; // Khung tam de vao RUN/DONE
                viterbi_enable = 1'b1;
                @(posedge clk);            // E0 -> RUN
                #1;
                @(negedge clk);
                viterbi_enable = 1'b0;
                if (phase_sel == 2'd1) begin
                    repeat (3) @(posedge clk); // E3: giua pha RUN (step_cnt == 3)
                    #1;
                    check_bit(dut.u_ctrl.cur_st == 2'b01, 1'b1, "TC10 prep RUN: cur_st==01", phase_sel);
                    check_bit(dut.met_upd_en, 1'b1, "TC10 prep RUN: met_upd_en==1", phase_sel);
                end else begin
                    repeat (7) @(posedge clk); // E7: pha DONE (trb_out_flag == 1)
                    #1;
                    check_bit(dut.u_ctrl.cur_st == 2'b10, 1'b1, "TC10 prep DONE: cur_st==10", phase_sel);
                    check_bit(dut.trb_out_flag, 1'b1, "TC10 prep DONE: trb_out_flag==1", phase_sel);
                end
            end

            // Buoc 3: Ep ma bat hop le 2'b11 -> ca 4 tin hieu enable phai ve 0 ngay lap tuc
            force dut.u_ctrl.cur_st = 2'b11;
            if (phase_sel == 2'd0) begin
                viterbi_enable = 1'b1; // Kiem chung start_flag van bi khoa khi enable=1
            end
            #0.5;
            check_bit(dut.in_buf_load_flag,  1'b0, "TC10 2'b11: in_buf_load_flag==0",  phase_sel);
            check_bit(dut.met_upd_init_flag, 1'b0, "TC10 2'b11: met_upd_init_flag==0", phase_sel);
            check_bit(dut.met_upd_en,        1'b0, "TC10 2'b11: met_upd_en==0",        phase_sel);
            check_bit(dut.trb_out_flag,      1'b0, "TC10 2'b11: trb_out_flag==0",      phase_sel);

            // Buoc 4: Nha force truoc canh len ke tiep -> FSM tu phuc hoi ve IDLE (00)
            release dut.u_ctrl.cur_st;
            @(negedge clk);
            viterbi_enable = 1'b0;
            @(posedge clk);
            #1;
            check_bit(dut.u_ctrl.cur_st == 2'b00,   1'b1,  "TC10 phuc hoi: cur_st==IDLE (00)", phase_sel);
            check_bit(dut.u_ctrl.step_cnt == 3'd0,  1'b1,  "TC10 phuc hoi: step_cnt==0",       phase_sel);
            check_bit(output_done,                  1'b0,  "TC10 phuc hoi: output_done==0",    phase_sel);
            check_byte(output_data,                 8'h64, "TC10 phuc hoi: giu output_data",   phase_sel);

            // Buoc 5: Nap khung chuan 0xE17E -> giai ma dung 0xB2 sau phuc hoi
            @(negedge clk);
            input_data     = 16'hE17E;
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            @(negedge clk);
            viterbi_enable = 1'b0;
            repeat (7) @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC10 sau phuc hoi: done==0 tai E7", phase_sel);
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b1, "TC10 sau phuc hoi: done==1 tai E8", phase_sel);
            check_byte(output_data, ref_viterbi_decode(16'hE17E), "TC10 sau phuc hoi: data==0xB2 tai E8", phase_sel);
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "TC10 sau phuc hoi: done==0 tai E9", phase_sel);

            if (sec_err == 0) begin
                $display("[PASS] Phuc hoi FSM 2'b11 tai pha %0s: 4 enable=0, ve IDLE giu 0x64 & giai ma dung 0xB2", phase_name);
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_viterbi_top (Kien truc PPA: Register-Exchange 6-bit + PM 3-bit) ===");
        $display("[INFO] Do tre: 8 chu ky (E0->E8) | Khoang cach khung toi thieu: 9 chu ky (E0->E9)");

        clk            = 1'b0;
        rstn           = 1'b0;
        viterbi_enable = 1'b0;
        input_data     = 16'd0;
        total_cnt      = 0;
        pass_cnt       = 0;
        error_count    = 0;
        vec_pass_cnt   = 0;
        vec_fail_cnt   = 0;
        exh_fail_cnt   = 0;

        $readmemb("../tb/data_file/input.txt", input_vectors);
        $readmemb("../tb/data_file/output.txt", expected_outputs);
        $display("[INFO] Da nap %0d vector tu ../tb/data_file/", NUM_VECTORS);

        // 13 vector SELECT & tie-breaking
        select_inputs[0]  = 16'h0000; select_expected[0]  = 8'h00;
        select_inputs[1]  = 16'h0006; select_expected[1]  = 8'h02;
        select_inputs[2]  = 16'h0003; select_expected[2]  = 8'h01;
        select_inputs[3]  = 16'h0005; select_expected[3]  = 8'h03;
        select_inputs[4]  = 16'h0001; select_expected[4]  = 8'h00;
        select_inputs[5]  = 16'h000C; select_expected[5]  = 8'h02;
        select_inputs[6]  = 16'h0011; select_expected[6]  = 8'h00;
        select_inputs[7]  = 16'h001F; select_expected[7]  = 8'h04;
        select_inputs[8]  = 16'h0012; select_expected[8]  = 8'h00;
        select_inputs[9]  = 16'h001C; select_expected[9]  = 8'h02;
        select_inputs[10] = 16'h0014; select_expected[10] = 8'h00;
        select_inputs[11] = 16'h0114; select_expected[11] = 8'h00;
        select_inputs[12] = 16'h4501; select_expected[12] = 8'h00;

        // Kiem tra rstn=0 khi viterbi_enable=1
        @(negedge clk);
        viterbi_enable = 1'b1;
        repeat (2) @(posedge clk);
        #1;
        check_bit(output_done, 1'b0, "Reset voi enable=1: output_done==0", 0);
        check_byte(output_data, 8'd0, "Reset voi enable=1: output_data==0", 0);

        @(negedge clk);
        viterbi_enable = 1'b0;
        rstn           = 1'b1;
        @(posedge clk);

        // =====================================================================
        // 1. Kiem tra 1025 vector chuan tu tb/data_file/input.txt & output.txt
        // =====================================================================
        for (i = 0; i < NUM_VECTORS; i = i + 1) begin
            sec_err = 0;
            @(negedge clk);
            input_data     = input_vectors[i];
            viterbi_enable = 1'b1;

            @(posedge clk); // E0
            #1;
            check_bit(output_done, 1'b0, "1025-vec: done sau E0", i);

            @(negedge clk);
            viterbi_enable = 1'b0;

            repeat (7) @(posedge clk); // E1..E7
            #1;
            check_bit(output_done, 1'b0, "1025-vec: done tai E7", i);

            @(posedge clk); // E8
            #1;
            check_bit(output_done, 1'b1, "1025-vec: done tai E8", i);
            check_byte(output_data, expected_outputs[i], "1025-vec: output_data tai E8", i);

            @(posedge clk); // E9
            #1;
            check_bit(output_done, 1'b0, "1025-vec: done ha ve 0 tai E9", i);

            if (sec_err == 0)
                vec_pass_cnt = vec_pass_cnt + 1;
            else
                vec_fail_cnt = vec_fail_cnt + 1;
        end
        if (vec_fail_cnt == 0) begin
            $display("[PASS] Bo 1025 vector data_file: PASS %0d/%0d", vec_pass_cnt, NUM_VECTORS);
        end

        // =====================================================================
        // 2. Chay lien tiep 9 chu ky & doi input_data ngay sau E0
        // =====================================================================
        sec_err = 0;
        @(negedge clk);
        input_data     = input_vectors[0];
        viterbi_enable = 1'b1;
        @(posedge clk); // E0 khung 0
        #1;
        @(negedge clk);
        input_data = input_vectors[1]; // Doi du lieu ngay sau E0, giu enable=1

        repeat (7) @(posedge clk); // E1..E7 khung 0
        #1;
        check_bit(output_done, 1'b0, "Lien tiep 9cc: done==0 tai E7 khung 0", 0);

        @(posedge clk); // E8 khung 0
        #1;
        check_bit(output_done, 1'b1, "Lien tiep 9cc: done==1 tai E8 khung 0", 0);
        check_byte(output_data, expected_outputs[0], "Lien tiep 9cc: data khung 0", 0);

        @(posedge clk); // E9 = E0 khung 1 (vi enable van = 1)
        #1;
        check_bit(output_done, 1'b0, "Lien tiep 9cc: done==0 tai E9", 0);

        @(negedge clk);
        viterbi_enable = 1'b0;

        repeat (8) @(posedge clk); // E1..E8 khung 1
        #1;
        check_bit(output_done, 1'b1, "Lien tiep 9cc: done==1 tai E8 khung 1", 1);
        check_byte(output_data, expected_outputs[1], "Lien tiep 9cc: data khung 1", 1);

        @(posedge clk); // E9 khung 1
        #1;
        check_bit(output_done, 1'b0, "Lien tiep 9cc: done==0 tai E9 khung 1", 1);

        if (sec_err == 0) begin
            $display("[PASS] Chay lien tiep 9 chu ky & doi input_data sau E0");
        end

        // =====================================================================
        // 3. 13 vector SELECT & tie-breaking
        // =====================================================================
        sec_err = 0;
        for (j = 0; j < 13; j = j + 1) begin
            @(negedge clk);
            input_data     = select_inputs[j];
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            @(negedge clk);
            viterbi_enable = 1'b0;
            repeat (8) @(posedge clk);
            #1;
            check_bit(output_done, 1'b1, "SELECT 13-vec: done==1", j);
            check_byte(output_data, select_expected[j], "SELECT 13-vec: output_data", j);
            @(posedge clk);
        end
        if (sec_err == 0) begin
            $display("[PASS] 13 vector SELECT & quy tac uu tien hoa 00->01->10->11");
        end

        // =====================================================================
        // 4. Giu output_data qua 10 chu ky IDLE va 7 chu ky xu ly khung moi
        // =====================================================================
        sec_err = 0;
        @(negedge clk);
        input_data     = 16'h35FB; // 0x64
        viterbi_enable = 1'b1;
        @(posedge clk);
        @(negedge clk);
        viterbi_enable = 1'b0;
        repeat (8) @(posedge clk);
        #1;
        check_byte(output_data, 8'h64, "Hold test khung 1: 0x64", 1);
        previous_output = output_data;

        repeat (10) begin
            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "Hold IDLE: done==0", 0);
            check_byte(output_data, previous_output, "Hold IDLE: giu output_data", 0);
        end

        @(negedge clk);
        input_data     = 16'hE17E; // 0xB2
        viterbi_enable = 1'b1;
        @(posedge clk); // E0
        #1;
        check_byte(output_data, previous_output, "Hold E0: giu output_data cu", 2);
        @(negedge clk);
        viterbi_enable = 1'b0;

        repeat (7) begin
            @(posedge clk);
            #1;
            check_byte(output_data, previous_output, "Hold E1..E7: giu output_data cu", 2);
            check_bit(output_done, 1'b0, "Hold E1..E7: done==0", 2);
        end

        @(posedge clk); // E8
        #1;
        check_bit(output_done, 1'b1, "Hold E8: done==1", 2);
        check_byte(output_data, 8'hB2, "Hold E8: cap nhat 0xB2", 2);
        @(posedge clk);

        if (sec_err == 0) begin
            $display("[PASS] Giu output_data=0x64 trong IDLE & RUN, cap nhat 0xB2 dung tai E8");
        end

        // =====================================================================
        // 5. Bo qua viterbi_enable khi dang ban (tai chu ky 1, 4, 7, 8)
        // =====================================================================
        for (k = 0; k < 4; k = k + 1) begin
            sec_err    = 0;
            done_count = 0;
            if (k == 0)      busy_cycle = 1;
            else if (k == 1) busy_cycle = 4;
            else if (k == 2) busy_cycle = 7;
            else             busy_cycle = 8;

            @(negedge clk);
            input_data     = input_vectors[k];
            viterbi_enable = 1'b1;
            @(posedge clk); // E0
            #1;
            if (busy_cycle > 1) begin
                @(negedge clk);
                viterbi_enable = 1'b0;
                repeat (busy_cycle - 1) begin
                    @(posedge clk);
                    #1;
                    if (output_done) done_count = done_count + 1;
                end
            end

            // Kich enable xen ngang khi ban (tai canh E[busy_cycle])
            @(negedge clk);
            input_data     = input_vectors[k + 1];
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            if (output_done) done_count = done_count + 1;
            @(negedge clk);
            viterbi_enable = 1'b0;

            repeat (8 - busy_cycle) begin
                @(posedge clk);
                #1;
                if (output_done) done_count = done_count + 1;
            end

            check_bit(output_done, 1'b1, "Busy ignore: done==1 tai E8", busy_cycle);
            check_byte(output_data, expected_outputs[k], "Busy ignore: dung data khung goc", busy_cycle);
            check_bit(done_count == 1, 1'b1, "Busy ignore: dung 1 xung done", busy_cycle);

            @(posedge clk);
            #1;
            check_bit(output_done, 1'b0, "Busy ignore: done==0 tai E9", busy_cycle);

            if (busy_cycle == 8) begin
                repeat (10) begin
                    @(posedge clk);
                    #1;
                    check_bit(output_done, 1'b0, "Busy ignore (8cc): khung xen ngang bi bo qua", 8);
                end
            end
            if (sec_err == 0) begin
                $display("[PASS] Bo qua viterbi_enable khi ban (busy_cycle=%0d)", busy_cycle);
            end
        end

        // =====================================================================
        // 6. Reset giua khung tai du 3 pha (IDLE, RUN, DONE) & luc output_done=1
        // =====================================================================
        run_reset_phase_check(2'd0, "IDLE");
        run_reset_phase_check(2'd1, "RUN");
        run_reset_phase_check(2'd2, "DONE");

        // Reset ngay luc output_done == 1 tai E8
        sec_err = 0;
        @(negedge clk);
        input_data     = 16'h35FB;
        viterbi_enable = 1'b1;
        @(posedge clk);
        @(negedge clk);
        viterbi_enable = 1'b0;
        repeat (8) @(posedge clk);
        #1;
        check_bit(output_done, 1'b1, "Reset tai E8: done==1 truoc reset", 1);
        rstn = 1'b0;
        #1;
        check_bit(output_done, 1'b0, "Reset tai E8: done==0 ngay lap tuc", 1);
        check_byte(output_data, 8'd0, "Reset tai E8: data==0 ngay lap tuc", 1);
        @(posedge clk);
        @(negedge clk);
        rstn = 1'b1;
        @(posedge clk);
        if (sec_err == 0) begin
            $display("[PASS] Reset bat dong bo dung luc output_done=1 tai E8");
        end

        // =====================================================================
        // 7. Phuc hoi trang thai FSM bat hop le 2'b11 (TC-10) tai IDLE, RUN, DONE
        // =====================================================================
        run_illegal_state_check(2'd0, "IDLE");
        run_illegal_state_check(2'd1, "RUN");
        run_illegal_state_check(2'd2, "DONE");

        // =====================================================================
        // 8. Kiem tra vet can TOAN BO 65.536 dau vao 16-bit (0x0000 .. 0xFFFF)
        // =====================================================================
        $display("[INFO] Bat dau kiem tra vet can 65.536/65.536 to hop input_data[15:0] (chay lien tiep 9cc)...");
        @(negedge clk);
        viterbi_enable = 1'b1;
        for (f = 0; f < 65536; f = f + 1) begin
            input_data = f[15:0];
            @(posedge clk); // E0: nap khung f
            repeat (8) @(posedge clk); // E1..E8: hoan thanh khung f
            #1;
            exp_tmp = ref_viterbi_decode(f[15:0]);
            total_cnt = total_cnt + 1;
            if (output_done !== 1'b1 || output_data !== exp_tmp) begin
                exh_fail_cnt = exh_fail_cnt + 1;
                error_count  = error_count + 1;
                if (exh_fail_cnt <= 10) begin
                    $display("[FAIL] Vet can input=0x%04h | exp=0x%02h got=0x%02h done=%b",
                             f[15:0], exp_tmp, output_data, output_done);
                end
            end else begin
                pass_cnt = pass_cnt + 1;
            end
            @(negedge clk); // Chuan bi khung f+1 cho canh E9 (IDLE & enable=1)
        end
        viterbi_enable = 1'b0;
        @(posedge clk);

        if (exh_fail_cnt == 0) begin
            $display("[PASS] Vet can TOAN BO 65.536/65.536 khung 16-bit: CHINH XAC 100%% (0 sai lech)!");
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
