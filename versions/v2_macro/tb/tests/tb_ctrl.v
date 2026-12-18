`timescale 1ns/1ps

module tb_ctrl;
    reg        clk;
    reg        rstn;
    reg        viterbi_enable;
    wire       in_buf_load_flag;
    wire       met_upd_init_flag;
    wire       met_upd_en;
    wire       sur_mem_we;
    wire       trb_sel_flag;
    wire       trb_tb_en;
    wire       trb_out_flag;
    wire [2:0] in_buf_sur_mem_fwd_cnt;
    wire [2:0] sur_mem_trb_tb_cnt;
    wire       output_done;

    integer total_cnt;
    integer pass_cnt;
    integer err_cnt;
    integer prev_err;
    integer prev_413_err;
    integer k;

    ctrl dut (
        .clk                    (clk),
        .rstn                   (rstn),
        .viterbi_enable         (viterbi_enable),
        .in_buf_load_flag       (in_buf_load_flag),
        .met_upd_init_flag      (met_upd_init_flag),
        .met_upd_en             (met_upd_en),
        .sur_mem_we             (sur_mem_we),
        .trb_sel_flag           (trb_sel_flag),
        .trb_tb_en              (trb_tb_en),
        .trb_out_flag           (trb_out_flag),
        .in_buf_sur_mem_fwd_cnt (in_buf_sur_mem_fwd_cnt),
        .sur_mem_trb_tb_cnt     (sur_mem_trb_tb_cnt),
        .output_done            (output_done)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    // 7 tin hieu enable: {in_buf_load_flag, met_upd_init_flag, met_upd_en, sur_mem_we, trb_sel_flag, trb_tb_en, trb_out_flag}
    task check_enables;
        input [6:0]   exp_en;
        input         exp_done;
        input [639:0] msg;
        reg   [6:0]   cur_en;
        begin
            total_cnt = total_cnt + 1;
            cur_en = {in_buf_load_flag, met_upd_init_flag, met_upd_en,
                      sur_mem_we, trb_sel_flag, trb_tb_en, trb_out_flag};
            if (cur_en !== exp_en || output_done !== exp_done) begin
                $display("[FAIL] %0s | exp_en=%b exp_done=%b | got_en=%b got_done=%b",
                         msg, exp_en, exp_done, cur_en, output_done);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] %0s", msg);
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    task check_fwd_hold;
        input [639:0] phase_name;
        begin
            total_cnt = total_cnt + 1;
            if (in_buf_sur_mem_fwd_cnt !== 3'd7) begin
                $display("[FAIL] 4.1.3 (%0s): fwd_cnt khong giu 7 (got %0d)",
                         phase_name, in_buf_sur_mem_fwd_cnt);
                err_cnt = err_cnt + 1;
            end else begin
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    task check_tb_zero_hold;
        input [639:0] phase_name;
        begin
            total_cnt = total_cnt + 1;
            if (sur_mem_trb_tb_cnt !== 3'd0) begin
                $display("[FAIL] 4.1.3 (%0s): tb_cnt khong giu 0 (got %0d)",
                         phase_name, sur_mem_trb_tb_cnt);
                err_cnt = err_cnt + 1;
            end else begin
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_ctrl (VT-021 | TC-13 FSM, bo dem & 7 enable) ===");
        $display("[INFO] Chu ky dong ho: 10.0 ns | Kiem tra reset, dem FORWARD/TRACEBACK, giu bo dem va 101/110/111");
        total_cnt      = 0;
        pass_cnt       = 0;
        err_cnt        = 0;
        rstn           = 1'b0;
        viterbi_enable = 1'b0;

        // 1. Reset check
        @(posedge clk);
        #2;
        check_enables(7'b0000000, 1'b0, "Reset enables");
        total_cnt = total_cnt + 1;
        if (in_buf_sur_mem_fwd_cnt !== 3'd0 || sur_mem_trb_tb_cnt !== 3'd0) begin
            $display("[FAIL] Reset counters: fwd=%0d tb=%0d",
                     in_buf_sur_mem_fwd_cnt, sur_mem_trb_tb_cnt);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Reset trang thai va bo dem");
            pass_cnt = pass_cnt + 1;
        end

        // 2. IDLE -> bat viterbi_enable -> FORWARD (0..7)
        @(negedge clk);
        rstn           = 1'b1;
        viterbi_enable = 1'b1;
        #2;
        prev_413_err = err_cnt;
        check_tb_zero_hold("IDLE_START");

        // Nhip load dau tien (neu ctrl.v load khung truoc khi tang fwd_cnt)
        @(posedge clk);
        #2;
        viterbi_enable = 1'b0;

        prev_err = err_cnt;
        for (k = 0; k < 8; k = k + 1) begin
            total_cnt = total_cnt + 1;
            if (in_buf_sur_mem_fwd_cnt !== k[2:0]) begin
                $display("[FAIL] FORWARD step %0d: exp fwd_cnt=%0d, got=%0d",
                         k, k, in_buf_sur_mem_fwd_cnt);
                err_cnt = err_cnt + 1;
            end else begin
                pass_cnt = pass_cnt + 1;
            end
            @(posedge clk);
            #2;
        end
        if (err_cnt == prev_err)
            $display("[PASS] FORWARD dem fwd_cnt 0..7");

        // 3. SELECT: check fwd_cnt giu 7 (4.1.3)
        check_fwd_hold("SELECT");
        @(posedge clk);
        #2;

        // 4. TRACEBACK: dem tb_cnt 7..0 va check fwd_cnt giu 7 (4.1.3)
        prev_err = err_cnt;
        for (k = 7; k >= 0; k = k - 1) begin
            check_fwd_hold("TRACEBACK");
            total_cnt = total_cnt + 1;
            if (sur_mem_trb_tb_cnt !== k[2:0]) begin
                $display("[FAIL] TRACEBACK step %0d: exp tb_cnt=%0d, got=%0d",
                         k, k, sur_mem_trb_tb_cnt);
                err_cnt = err_cnt + 1;
            end else begin
                pass_cnt = pass_cnt + 1;
            end
            @(posedge clk);
            #2;
        end
        if (err_cnt == prev_err)
            $display("[PASS] TRACEBACK dem tb_cnt 7..0 va giu fwd_cnt=7");

        // 5. DONE: check fwd_cnt giu 7 va tb_cnt giu 0 (4.1.3)
        check_fwd_hold("DONE");
        check_tb_zero_hold("DONE");
        @(posedge clk);
        #2;

        // Quay ve IDLE: check tb_cnt giu 0 (4.1.3)
        check_tb_zero_hold("IDLE_AFTER_DONE");
        if (err_cnt == prev_413_err)
            $display("[PASS] 4.1.3 Kiem tra giu gia tri 2 bo dem qua cac pha");

        // 6. 4.1.4: Kiem tra 7 enable = 0 ngay tai #2 truoc posedge cho ma trang thai khong hop le 101, 110, 111
        prev_err = err_cnt;
        @(negedge clk);
        force dut.cur_st = 3'b101;
        #2;
        check_enables(7'b0000000, 1'b1, "4.1.4 Invalid state 3'b101 at #2");
        @(posedge clk);

        @(negedge clk);
        force dut.cur_st = 3'b110;
        #2;
        check_enables(7'b0000000, 1'b0, "4.1.4 Invalid state 3'b110 at #2");
        @(posedge clk);

        @(negedge clk);
        force dut.cur_st = 3'b111;
        #2;
        check_enables(7'b0000000, 1'b0, "4.1.4 Invalid state 3'b111 at #2");
        @(posedge clk);

        @(negedge clk);
        release dut.cur_st;
        if (err_cnt == prev_err)
            $display("[PASS] 4.1.4 Kiem tra 7 enable=0 tai #2 cho trang thai 101, 110, 111");

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_ctrl | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, err_cnt, $realtime);
        if (err_cnt == 0)
            $display("=== KET QUA tb_ctrl: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_ctrl: FAIL (%0d loi) ===", err_cnt);
        $finish;
    end
endmodule
