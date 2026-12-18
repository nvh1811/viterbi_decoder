`timescale 1ns/1ps

module tb_in_buf;
    reg         clk;
    reg         ctrl_load_flag;
    reg         ctrl_shift_en;
    reg  [13:0] input_data;
    wire [1:0]  met_upd_rx;

    integer total_cnt;
    integer pass_cnt;
    integer err_cnt;
    integer step;
    reg [13:0] test_vec;

    in_buf dut (
        .clk            (clk),
        .ctrl_load_flag (ctrl_load_flag),
        .ctrl_shift_en  (ctrl_shift_en),
        .input_data     (input_data),
        .met_upd_rx     (met_upd_rx)
    );

    initial clk = 1'b0;
    always #2.5 clk = ~clk;

    task check_rx;
        input [1:0]   exp_rx;
        input [639:0] msg;
        begin
            total_cnt = total_cnt + 1;
            if (met_upd_rx !== exp_rx) begin
                $display("[FAIL] %0s | exp=%b got=%b", msg, exp_rx, met_upd_rx);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] %0s | met_upd_rx=%b", msg, met_upd_rx);
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_in_buf (Thanh ghi dich 14-bit) ===");
        total_cnt      = 0;
        pass_cnt       = 0;
        err_cnt        = 0;
        ctrl_load_flag = 1'b0;
        ctrl_shift_en  = 1'b0;
        input_data     = 14'd0;

        // 1. Nap 14-bit test_vec = 14'b11_10_01_00_10_11_01 (7 cap bit: 11,10,01,00,10,11,01)
        test_vec = 14'b11_10_01_00_10_11_01;
        @(negedge clk);
        input_data     = test_vec;
        ctrl_load_flag = 1'b1;
        ctrl_shift_en  = 1'b1; // Load uu tien cao hon shift
        @(posedge clk);
        #1;
        check_rx(2'b11, "Load uu tien hon shift: xuat cap 1 = 11");

        // 2. Hold (load=0, shift=0) -> giu nguyen du lieu
        @(negedge clk);
        ctrl_load_flag = 1'b0;
        ctrl_shift_en  = 1'b0;
        input_data     = 14'h0000;
        @(posedge clk);
        #1;
        check_rx(2'b11, "Hold (load=0, shift=0): giu nguyen cap 1 = 11");

        // 3. Dich trai 2-bit qua 6 canh de xuat lan luot cap 2..7 va sau do ve 00
        @(negedge clk);
        ctrl_shift_en = 1'b1;
        for (step = 1; step < 7; step = step + 1) begin
            @(posedge clk);
            #1;
            check_rx(test_vec[13 - 2*step -: 2], "Dich trai 2-bit xuat cap tiep theo");
        end

        @(posedge clk);
        #1;
        check_rx(2'b00, "Sau khi dich het 7 cap: met_upd_rx == 00");

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_in_buf | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, err_cnt, $realtime);
        if (err_cnt == 0)
            $display("=== KET QUA tb_in_buf: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_in_buf: FAIL (%0d loi) ===", err_cnt);
        $finish;
    end
endmodule
