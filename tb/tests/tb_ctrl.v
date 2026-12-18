`timescale 1ns/1ps

module tb_ctrl;
    reg  clk;
    reg  rstn;
    reg  viterbi_enable;
    wire in_buf_load_flag;
    wire met_upd_init_flag;
    wire met_upd_en;
    wire trb_out_flag;
    wire output_done;

    integer total_cnt;
    integer pass_cnt;
    integer err_cnt;
    integer k;

    ctrl dut (
        .clk               (clk),
        .rstn              (rstn),
        .viterbi_enable    (viterbi_enable),
        .in_buf_load_flag  (in_buf_load_flag),
        .met_upd_init_flag (met_upd_init_flag),
        .met_upd_en        (met_upd_en),
        .trb_out_flag      (trb_out_flag),
        .output_done       (output_done)
    );

    initial clk = 1'b0;
    always #2.5 clk = ~clk;

    // 4 tin hieu enable: {in_buf_load_flag, met_upd_init_flag, met_upd_en, trb_out_flag}
    task check_state;
        input [3:0]   exp_en;
        input         exp_done;
        input [1:0]   exp_st;
        input [639:0] msg;
        reg   [3:0]   cur_en;
        begin
            total_cnt = total_cnt + 1;
            cur_en = {in_buf_load_flag, met_upd_init_flag, met_upd_en, trb_out_flag};
            if (cur_en !== exp_en || output_done !== exp_done || dut.cur_st !== exp_st) begin
                $display("[FAIL] %0s | exp(en=%b,done=%b,st=%b) got(en=%b,done=%b,st=%b)",
                         msg, exp_en, exp_done, exp_st, cur_en, output_done, dut.cur_st);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] %0s", msg);
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_ctrl (FSM 3 trang thai, bo dem 7 buoc RUN & phuc hoi 2'b11) ===");
        total_cnt      = 0;
        pass_cnt       = 0;
        err_cnt        = 0;
        rstn           = 1'b0;
        viterbi_enable = 1'b1; // Kiem tra rstn=0 chan start_flag ngay ca khi viterbi_enable=1

        // 1. Reset check
        @(posedge clk);
        #1;
        check_state(4'b0000, 1'b0, 2'b00, "Reset (rstn=0, enable=1): IDLE, tat enable");

        @(negedge clk);
        rstn           = 1'b1;
        viterbi_enable = 1'b0;
        @(posedge clk);
        #1;
        check_state(4'b0000, 1'b0, 2'b00, "IDLE voi viterbi_enable=0: giu IDLE");

        // 2. Nhan khung moi: IDLE -> RUN (7 chu ky: step_cnt 0..6) -> DONE -> IDLE
        @(negedge clk);
        viterbi_enable = 1'b1;
        #1;
        check_state(4'b1100, 1'b0, 2'b00, "IDLE & viterbi_enable=1 truoc E0: bat load & init");

        // Canh E0 -> vao RUN (step_cnt = 0)
        @(posedge clk);
        #1;
        check_state(4'b0010, 1'b0, 2'b01, "Sau E0: RUN (step_cnt=0), met_upd_en=1");

        // Giu viterbi_enable=1 trong RUN de xac nhan bi bo qua
        for (k = 1; k <= 6; k = k + 1) begin
            @(posedge clk);
            #1;
            check_state(4'b0010, 1'b0, 2'b01, "Trong RUN: giu met_upd_en=1, bo qua enable");
        end

        // Canh E7 (step_cnt==6) -> vao DONE
        @(posedge clk);
        #1;
        check_state(4'b0001, 1'b0, 2'b10, "Sau E7: DONE, trb_out_flag=1");

        // Ha viterbi_enable=0 truoc E8 de E8->IDLE khong nap ngay
        @(negedge clk);
        viterbi_enable = 1'b0;

        // Canh E8 (DONE) -> output_done=1, ve IDLE
        @(posedge clk);
        #1;
        check_state(4'b0000, 1'b1, 2'b00, "Sau E8: IDLE, output_done=1 (dung 1 chu ky)");

        // Canh E9 (IDLE, enable=0) -> output_done=0
        @(posedge clk);
        #1;
        check_state(4'b0000, 1'b0, 2'b00, "Sau E9: IDLE, output_done ha ve 0");

        // 3. Kiem tra reset bat dong bo giua RUN (bao phu chuyen trang thai RUN -> IDLE)
        @(negedge clk);
        viterbi_enable = 1'b1;
        @(posedge clk); // Vao RUN
        #1;
        rstn = 1'b0;
        #1;
        check_state(4'b0000, 1'b0, 2'b00, "Reset bat dong bo giua RUN -> IDLE");

        // 4. Kiem tra reset bat dong bo tai DONE (bao phu chuyen trang thai DONE -> IDLE do reset)
        @(negedge clk);
        rstn           = 1'b1;
        viterbi_enable = 1'b1;
        @(posedge clk); // E0 -> RUN
        @(negedge clk);
        viterbi_enable = 1'b0;
        repeat (7) @(posedge clk); // E7 -> DONE
        #1;
        rstn = 1'b0;
        #1;
        check_state(4'b0000, 1'b0, 2'b00, "Reset bat dong bo tai DONE -> IDLE");

        @(negedge clk);
        rstn           = 1'b1;
        viterbi_enable = 1'b0;
        @(posedge clk);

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
