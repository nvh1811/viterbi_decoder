`timescale 1ns/1ps

module tb_trb;
    reg         clk;
    reg         rstn;
    reg  [11:0] met_upd_pm;
    reg  [23:0] sur_mem_hist;
    reg         ctrl_out_flag;
    wire [7:0]  output_data;

    integer total_cnt;
    integer pass_cnt;
    integer err_cnt;

    trb dut (
        .clk           (clk),
        .rstn          (rstn),
        .met_upd_pm    (met_upd_pm),
        .sur_mem_hist  (sur_mem_hist),
        .ctrl_out_flag (ctrl_out_flag),
        .output_data   (output_data)
    );

    initial clk = 1'b0;
    always #2.5 clk = ~clk;

    task check_out;
        input [7:0]   exp_data;
        input [639:0] msg;
        begin
            total_cnt = total_cnt + 1;
            if (output_data !== exp_data) begin
                $display("[FAIL] %0s | exp=0x%02h got=0x%02h", msg, exp_data, output_data);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] %0s | output_data=0x%02h", msg, output_data);
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_trb (Chon PM min 3-bit, ghep 8-bit & chot output) ===");
        total_cnt     = 0;
        pass_cnt      = 0;
        err_cnt       = 0;
        rstn          = 1'b0;
        ctrl_out_flag = 1'b0;
        met_upd_pm    = 12'd0;
        // 4 lich su 6-bit khac nhau: h00=6'h11, h01=6'h22, h10=6'h33, h11=6'h2A
        sur_mem_hist  = {6'h2A, 6'h33, 6'h22, 6'h11};

        // 1. Reset bat dong bo -> output_data = 0
        @(posedge clk);
        #1;
        check_out(8'h00, "Reset (rstn=0): output_data == 0x00");

        @(negedge clk);
        rstn = 1'b1;

        // 2. Chon state 00 (pm00=1 nho nhat) -> {6'h11, 2'b00} = 8'h44
        met_upd_pm    = {3'd4, 3'd3, 3'd2, 3'd1};
        ctrl_out_flag = 1'b1;
        @(posedge clk);
        #1;
        check_out({6'h11, 1'b0, 1'b0}, "Chon state 00 (min=1)");

        // 3. Hold khi ctrl_out_flag = 0 -> giu nguyen 0x44
        @(negedge clk);
        ctrl_out_flag = 1'b0;
        met_upd_pm    = {3'd0, 3'd5, 3'd5, 3'd5};
        @(posedge clk);
        #1;
        check_out({6'h11, 1'b0, 1'b0}, "Hold khi ctrl_out_flag=0: giu nguyen 0x44");

        // 4. Chon state 01 (pm01=1 < pm00=3, <= pm10=2, <= pm11=4) -> {6'h22, 1'b1, 1'b0}
        @(negedge clk);
        ctrl_out_flag = 1'b1;
        met_upd_pm    = {3'd4, 3'd2, 3'd1, 3'd3};
        @(posedge clk);
        #1;
        check_out({6'h22, 1'b1, 1'b0}, "Chon state 01 (min=1)");

        // 5. Chon state 10 (pm10=1 < pm00=4, < pm01=2, <= pm11=3) -> {6'h33, 1'b0, 1'b1}
        @(negedge clk);
        met_upd_pm = {3'd3, 3'd1, 3'd2, 3'd4};
        @(posedge clk);
        #1;
        check_out({6'h33, 1'b0, 1'b1}, "Chon state 10 (min=1)");

        // 6. Chon state 11 (pm11=0 nho nhat tuyet doi) -> {6'h2A, 1'b1, 1'b1}
        @(negedge clk);
        met_upd_pm = {3'd0, 3'd2, 3'd3, 3'd4};
        @(posedge clk);
        #1;
        check_out({6'h2A, 1'b1, 1'b1}, "Chon state 11 (min=0)");

        // 7. Hoa toan bo 4 state (2,2,2,2) -> uu tien 00
        @(negedge clk);
        met_upd_pm = {3'd2, 3'd2, 3'd2, 3'd2};
        @(posedge clk);
        #1;
        check_out({6'h11, 1'b0, 1'b0}, "Hoa 4 state -> uu tien 00");

        // 8. Hoa 01,10,11 (pm00=5, con lai 2) -> uu tien 01
        @(negedge clk);
        met_upd_pm = {3'd2, 3'd2, 3'd2, 3'd5};
        @(posedge clk);
        #1;
        check_out({6'h22, 1'b1, 1'b0}, "Hoa 01/10/11 -> uu tien 01");

        // 9. Hoa 10,11 (pm00=5, pm01=4, pm10=2, pm11=2) -> uu tien 10
        @(negedge clk);
        met_upd_pm = {3'd2, 3'd2, 3'd4, 3'd5};
        @(posedge clk);
        #1;
        check_out({6'h33, 1'b0, 1'b1}, "Hoa 10/11 -> uu tien 10");

        // 10. Reset bat dong bo giua chu ky -> xoa ngay ve 0
        #1;
        rstn = 1'b0;
        #1;
        check_out(8'h00, "Reset bat dong bo giua chu ky -> 0x00");

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_trb | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, err_cnt, $realtime);
        if (err_cnt == 0)
            $display("=== KET QUA tb_trb: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_trb: FAIL (%0d loi) ===", err_cnt);
        $finish;
    end
endmodule
