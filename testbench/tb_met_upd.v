`timescale 1ns / 1ps

module tb_met_upd;

    reg clk;
    reg rstn;
    reg ctrl_init_flag;
    reg ctrl_en;
    reg [1:0] in_buf_rx;
    wire [19:0] trb_pm;
    wire [3:0] sur_mem_dec;

    reg [1:0] rx_vectors [0:7];
    reg [4:0] exp_pm00 [0:7];
    reg [4:0] exp_pm01 [0:7];
    reg [4:0] exp_pm10 [0:7];
    reg [4:0] exp_pm11 [0:7];

    integer i;
    integer total_cnt;
    integer pass_cnt;
    integer error_count;

    met_upd dut (
        .clk(clk),
        .rstn(rstn),
        .ctrl_init_flag(ctrl_init_flag),
        .ctrl_en(ctrl_en),
        .in_buf_rx(in_buf_rx),
        .trb_pm(trb_pm),
        .sur_mem_dec(sur_mem_dec)
    );

    initial begin
        clk = 0;
        forever begin
           #2.5;
           clk = ~clk;
        end
    end

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_met_upd (VT-022 | Reset, Init, Hold & 8 buoc FORWARD) ===");
        $display("[INFO] Chu ky dong ho: 5.0 ns | Kiem tra reset, ctrl_init_flag, ctrl_en=0 va chuoi 8 vector");
        total_cnt      = 0;
        pass_cnt       = 0;
        error_count    = 0;
        rstn           = 1'b0;
        ctrl_init_flag = 1'b0;
        ctrl_en        = 1'b0;
        in_buf_rx      = 2'b00;

        rx_vectors[0] = 2'b00;
        rx_vectors[1] = 2'b11;
        rx_vectors[2] = 2'b11;
        rx_vectors[3] = 2'b01;
        rx_vectors[4] = 2'b10;
        rx_vectors[5] = 2'b11;
        rx_vectors[6] = 2'b10;
        rx_vectors[7] = 2'b11;

        exp_pm00[0]=0; exp_pm01[0]=31; exp_pm10[0]=2; exp_pm11[0]=31;
        exp_pm00[1]=2; exp_pm01[1]=3;  exp_pm10[1]=0; exp_pm11[1]=3;
        exp_pm00[2]=3; exp_pm01[2]=1;  exp_pm10[2]=2; exp_pm11[2]=1;
        exp_pm00[3]=2; exp_pm01[3]=1;  exp_pm10[3]=2; exp_pm11[3]=2;
        exp_pm00[4]=2; exp_pm01[4]=2;  exp_pm10[4]=2; exp_pm11[4]=2;
        exp_pm00[5]=2; exp_pm01[5]=3;  exp_pm10[5]=2; exp_pm11[5]=3;
        exp_pm00[6]=3; exp_pm01[6]=2;  exp_pm10[6]=3; exp_pm11[6]=3;
        exp_pm00[7]=2; exp_pm01[7]=4;  exp_pm10[7]=3; exp_pm11[7]=4;

        #1;
        total_cnt = total_cnt + 1;
        if (trb_pm !== {5'd31, 5'd31, 5'd31, 5'd31}) begin
            $display("[FAIL] Reset (rstn=0): exp={31,31,31,31} got={%0d,%0d,%0d,%0d}",
                     trb_pm[4:0], trb_pm[9:5], trb_pm[14:10], trb_pm[19:15]);
            error_count = error_count + 1;
        end else begin
            $display("[PASS] Reset (rstn=0): Khoi tao pm={31,31,31,31}");
            pass_cnt = pass_cnt + 1;
        end

        @(negedge clk);
        rstn = 1'b1;
        ctrl_init_flag = 1'b1;
        ctrl_en = 1'b1;
        @(posedge clk);
        #1;
        total_cnt = total_cnt + 1;
        if (trb_pm !== {5'd31, 5'd31, 5'd31, 5'd0}) begin
            $display("[FAIL] Init (ctrl_init_flag=1): exp={0,31,31,31} got={%0d,%0d,%0d,%0d}",
                     trb_pm[4:0], trb_pm[9:5], trb_pm[14:10], trb_pm[19:15]);
            error_count = error_count + 1;
        end else begin
            $display("[PASS] Init (ctrl_init_flag=1): Dat pm={0,31,31,31}");
            pass_cnt = pass_cnt + 1;
        end

        @(negedge clk);
        ctrl_init_flag = 1'b0;
        ctrl_en = 1'b0;
        in_buf_rx = 2'b11;
        @(posedge clk);
        #1;
        total_cnt = total_cnt + 1;
        if (trb_pm !== {5'd31, 5'd31, 5'd31, 5'd0}) begin
            $display("[FAIL] Hold (ctrl_en=0): exp={0,31,31,31} got={%0d,%0d,%0d,%0d}",
                     trb_pm[4:0], trb_pm[9:5], trb_pm[14:10], trb_pm[19:15]);
            error_count = error_count + 1;
        end else begin
            $display("[PASS] Hold (ctrl_en=0): Giu nguyen pm={0,31,31,31}");
            pass_cnt = pass_cnt + 1;
        end

        for (i = 0; i < 8; i = i + 1) begin
            @(negedge clk);
            in_buf_rx = rx_vectors[i];
            ctrl_en = 1'b1;
            @(posedge clk);
            #1;
            total_cnt = total_cnt + 1;
            if (trb_pm !== {exp_pm11[i], exp_pm10[i], exp_pm01[i], exp_pm00[i]}) begin
                $display("[FAIL] Buoc %0d (rx=%b): exp={%0d,%0d,%0d,%0d} got={%0d,%0d,%0d,%0d}",
                         i, rx_vectors[i], exp_pm00[i], exp_pm01[i], exp_pm10[i], exp_pm11[i],
                         trb_pm[4:0], trb_pm[9:5], trb_pm[14:10], trb_pm[19:15]);
                error_count = error_count + 1;
            end else begin
                $display("[PASS] Buoc %0d (rx=%b): pm={%0d,%0d,%0d,%0d} | sur_mem_dec=%b",
                         i, rx_vectors[i], trb_pm[4:0], trb_pm[9:5], trb_pm[14:10], trb_pm[19:15], sur_mem_dec);
                pass_cnt = pass_cnt + 1;
            end
        end

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_met_upd | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, error_count, $realtime);
        if (error_count == 0)
            $display("=== KET QUA tb_met_upd: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_met_upd: FAIL (%0d loi) ===", error_count);

        $finish;
    end

endmodule
