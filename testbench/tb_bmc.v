`timescale 1ns / 1ps

module tb_bmc;

    reg [1:0] in_buf_rx;
    wire [1:0] acs_bm00;
    wire [1:0] acs_bm01;
    wire [1:0] acs_bm10;
    wire [1:0] acs_bm11;

    reg [1:0] expected_bm00;
    reg [1:0] expected_bm01;
    reg [1:0] expected_bm10;
    reg [1:0] expected_bm11;

    integer i;
    integer total_cnt;
    integer pass_cnt;
    integer error_count;

    bmc dut (
        .in_buf_rx(in_buf_rx),
        .acs_bm00(acs_bm00),
        .acs_bm01(acs_bm01),
        .acs_bm10(acs_bm10),
        .acs_bm11(acs_bm11)
    );

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_bmc (VT-022 | Branch Metric Computation) ===");
        $display("[INFO] Kiem tra toan bo 4 to hop ngo vao in_buf_rx (00..11)");
        total_cnt   = 0;
        pass_cnt    = 0;
        error_count = 0;

        for (i = 0; i < 4; i = i + 1) begin
            in_buf_rx = i;
            case (i)
                0: begin
                    expected_bm00 = 0;
                    expected_bm01 = 1;
                    expected_bm10 = 1;
                    expected_bm11 = 2;
                end
                1: begin
                    expected_bm00 = 1;
                    expected_bm01 = 0;
                    expected_bm10 = 2;
                    expected_bm11 = 1;
                end
                2: begin
                    expected_bm00 = 1;
                    expected_bm01 = 2;
                    expected_bm10 = 0;
                    expected_bm11 = 1;
                end
                default: begin
                    expected_bm00 = 2;
                    expected_bm01 = 1;
                    expected_bm10 = 1;
                    expected_bm11 = 0;
                end
            endcase

            #1;
            total_cnt = total_cnt + 1;
            if ((acs_bm00 !== expected_bm00) || (acs_bm01 !== expected_bm01) ||
                (acs_bm10 !== expected_bm10) || (acs_bm11 !== expected_bm11)) begin
                $display("[FAIL] in_buf_rx=%b | exp={%0d,%0d,%0d,%0d} got={%0d,%0d,%0d,%0d}",
                         in_buf_rx, expected_bm00, expected_bm01, expected_bm10, expected_bm11,
                         acs_bm00, acs_bm01, acs_bm10, acs_bm11);
                error_count = error_count + 1;
            end else begin
                $display("[PASS] in_buf_rx=%b | bm00=%0d bm01=%0d bm10=%0d bm11=%0d",
                         in_buf_rx, acs_bm00, acs_bm01, acs_bm10, acs_bm11);
                pass_cnt = pass_cnt + 1;
            end
        end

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
