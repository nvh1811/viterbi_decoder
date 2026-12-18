`timescale 1ns/1ps

module tb_bmc;
    reg  [1:0] in_buf_rx;
    wire [1:0] acs_bm00;
    wire [1:0] acs_bm01;
    wire [1:0] acs_bm10;
    wire [1:0] acs_bm11;

    integer total_cnt;
    integer pass_cnt;
    integer error_count;

    bmc dut (
        .in_buf_rx (in_buf_rx),
        .acs_bm00  (acs_bm00),
        .acs_bm01  (acs_bm01),
        .acs_bm10  (acs_bm10),
        .acs_bm11  (acs_bm11)
    );

    task check_bmc_vec;
        input [7:0] exp_pack;
        input       check_xz;
        begin
            total_cnt = total_cnt + 1;
            if (check_xz) begin
                if ((^acs_bm00 !== 1'bx) || (^acs_bm01 !== 1'bx) ||
                    (^acs_bm10 !== 1'bx) || (^acs_bm11 !== 1'bx)) begin
                    $display("[FAIL] in_buf_rx=%b | exp X tren cac bm, got={%b,%b,%b,%b}",
                             in_buf_rx, acs_bm00, acs_bm01, acs_bm10, acs_bm11);
                    error_count = error_count + 1;
                end else begin
                    $display("[PASS] in_buf_rx=%b | bm00=%b bm01=%b bm10=%b bm11=%b",
                             in_buf_rx, acs_bm00, acs_bm01, acs_bm10, acs_bm11);
                    pass_cnt = pass_cnt + 1;
                end
            end else begin
                if ({acs_bm00, acs_bm01, acs_bm10, acs_bm11} !== exp_pack) begin
                    $display("[FAIL] in_buf_rx=%b | exp={%0d,%0d,%0d,%0d} got={%0d,%0d,%0d,%0d}",
                             in_buf_rx, exp_pack[7:6], exp_pack[5:4], exp_pack[3:2], exp_pack[1:0],
                             acs_bm00, acs_bm01, acs_bm10, acs_bm11);
                    error_count = error_count + 1;
                end else begin
                    $display("[PASS] in_buf_rx=%b | bm00=%0d bm01=%0d bm10=%0d bm11=%0d",
                             in_buf_rx, acs_bm00, acs_bm01, acs_bm10, acs_bm11);
                    pass_cnt = pass_cnt + 1;
                end
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_bmc (VT-022 | TC-02 Branch Metric Computation) ===");
        $display("[INFO] Kiem tra 4 to hop hop le (00..11) va 3 dau vao X/Z (2'bx0, 2'b0x, 2'bzz)");
        total_cnt   = 0;
        pass_cnt    = 0;
        error_count = 0;

        // 1. Kiem tra 4 to hop nhi phan hop le (00..11)
        in_buf_rx = 2'b00;
        #1;
        check_bmc_vec({2'd0, 2'd1, 2'd1, 2'd2}, 1'b0);

        in_buf_rx = 2'b01;
        #1;
        check_bmc_vec({2'd1, 2'd0, 2'd2, 2'd1}, 1'b0);

        in_buf_rx = 2'b10;
        #1;
        check_bmc_vec({2'd1, 2'd2, 2'd0, 2'd1}, 1'b0);

        in_buf_rx = 2'b11;
        #1;
        check_bmc_vec({2'd2, 2'd1, 2'd1, 2'd0}, 1'b0);

        // 2. Kiem tra 3 dau vao X/Z (TC-02 muc 3.1.2)
        in_buf_rx = 2'bx0;
        #1;
        check_bmc_vec(8'd0, 1'b1);

        in_buf_rx = 2'b0x;
        #1;
        check_bmc_vec(8'd0, 1'b1);

        in_buf_rx = 2'bzz;
        #1;
        check_bmc_vec(8'd0, 1'b1);

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_bmc | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, error_count, $realtime);
        if (error_count == 0)
            $display("=== KET QUA tb_bmc: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_bmc: FAIL (%0d loi) ===", error_count);
        $finish;
    end
endmodule
