`timescale 1ns / 1ps

module tb_bmc;

    reg  [1:0] in_buf_rx;
    wire [1:0] acs_bm00;
    wire [1:0] acs_bm01;
    wire [1:0] acs_bm10;
    wire [1:0] acs_bm11;

    integer error_count;

    bmc dut (
        .in_buf_rx (in_buf_rx),
        .acs_bm00  (acs_bm00),
        .acs_bm01  (acs_bm01),
        .acs_bm10  (acs_bm10),
        .acs_bm11  (acs_bm11)
    );

    initial begin
        error_count = 0;

        in_buf_rx = 2'b00;
        #1;
        if ({acs_bm00, acs_bm01, acs_bm10, acs_bm11} !== {2'd0, 2'd1, 2'd1, 2'd2}) begin
            error_count = error_count + 1;
            $display("LOI BMC: rx=00, BM=%b%b%b%b", acs_bm00, acs_bm01, acs_bm10, acs_bm11);
        end

        in_buf_rx = 2'b01;
        #1;
        if ({acs_bm00, acs_bm01, acs_bm10, acs_bm11} !== {2'd1, 2'd0, 2'd2, 2'd1}) begin
            error_count = error_count + 1;
            $display("LOI BMC: rx=01, BM=%b%b%b%b", acs_bm00, acs_bm01, acs_bm10, acs_bm11);
        end

        in_buf_rx = 2'b10;
        #1;
        if ({acs_bm00, acs_bm01, acs_bm10, acs_bm11} !== {2'd1, 2'd2, 2'd0, 2'd1}) begin
            error_count = error_count + 1;
            $display("LOI BMC: rx=10, BM=%b%b%b%b", acs_bm00, acs_bm01, acs_bm10, acs_bm11);
        end

        in_buf_rx = 2'b11;
        #1;
        if ({acs_bm00, acs_bm01, acs_bm10, acs_bm11} !== {2'd2, 2'd1, 2'd1, 2'd0}) begin
            error_count = error_count + 1;
            $display("LOI BMC: rx=11, BM=%b%b%b%b", acs_bm00, acs_bm01, acs_bm10, acs_bm11);
        end

        in_buf_rx = 2'bx0;
        #1;
        if ((^acs_bm00 !== 1'bx) || (^acs_bm01 !== 1'bx) || (^acs_bm10 !== 1'bx) || (^acs_bm11 !== 1'bx)) begin
            error_count = error_count + 1;
            $display("LOI BMC: rx=x0, dau ra khong phai X het");
        end

        in_buf_rx = 2'b0x;
        #1;
        if ((^acs_bm00 !== 1'bx) || (^acs_bm01 !== 1'bx) || (^acs_bm10 !== 1'bx) || (^acs_bm11 !== 1'bx)) begin
            error_count = error_count + 1;
            $display("LOI BMC: rx=0x, dau ra khong phai X het");
        end

        in_buf_rx = 2'bzz;
        #1;
        if ((^acs_bm00 !== 1'bx) || (^acs_bm01 !== 1'bx) || (^acs_bm10 !== 1'bx) || (^acs_bm11 !== 1'bx)) begin
            error_count = error_count + 1;
            $display("LOI BMC: rx=zz, dau ra khong phai X het");
        end

        if (error_count > 0) begin
            $display("TONG SO LOI tb_bmc = %0d", error_count);
        end
        $finish;
    end

endmodule
