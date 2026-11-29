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
    reg [3:0] expected_decisions [0:7];
    reg [19:0] expected_pm [0:7];

    integer error_count;
    integer i;
    reg [19:0] old_pm;

    met_upd dut (
        .clk            (clk),
        .rstn           (rstn),
        .ctrl_init_flag (ctrl_init_flag),
        .ctrl_en        (ctrl_en),
        .in_buf_rx      (in_buf_rx),
        .trb_pm         (trb_pm),
        .sur_mem_dec    (sur_mem_dec)
    );

    initial begin
        clk = 1'b0;
        forever #2.5 clk = ~clk;
    end

    initial begin
        error_count = 0;

        rx_vectors[0] = 2'b11;
        rx_vectors[1] = 2'b10;
        rx_vectors[2] = 2'b10;
        rx_vectors[3] = 2'b01;
        rx_vectors[4] = 2'b00;
        rx_vectors[5] = 2'b11;
        rx_vectors[6] = 2'b11;
        rx_vectors[7] = 2'b10;

        expected_decisions[0] = 4'b0000;
        expected_decisions[1] = 4'b0000;
        expected_decisions[2] = 4'b1101;
        expected_decisions[3] = 4'b0010;
        expected_decisions[4] = 4'b1110;
        expected_decisions[5] = 4'b0001;
        expected_decisions[6] = 4'b0001;
        expected_decisions[7] = 4'b1000;

        expected_pm[0] = 20'hF83E2;
        expected_pm[1] = 20'h10C03;
        expected_pm[2] = 20'h10461;
        expected_pm[3] = 20'h08842;
        expected_pm[4] = 20'h10842;
        expected_pm[5] = 20'h18862;
        expected_pm[6] = 20'h18863;
        expected_pm[7] = 20'h19044;

        rstn = 1'b0;
        ctrl_init_flag = 1'b0;
        ctrl_en = 1'b0;
        in_buf_rx = 2'b00;

        #1;
        if (trb_pm !== 20'hFFFFF) begin
            error_count = error_count + 1;
            $display("LOI MET_UPD: reset, trb_pm=%h, mong doi FFFFF", trb_pm);
        end

        @(negedge clk);
        rstn = 1'b1;
        ctrl_init_flag = 1'b1;
        ctrl_en = 1'b1;

        @(posedge clk);
        #1;
        if (trb_pm !== 20'hFFFE0) begin
            error_count = error_count + 1;
            $display("LOI MET_UPD: init, trb_pm=%h, mong doi FFFE0", trb_pm);
        end

        ctrl_init_flag = 1'b0;
        ctrl_en = 1'b0;

        for (i = 0; i < 8; i = i + 1) begin
            @(negedge clk);
            old_pm = trb_pm;
            in_buf_rx = rx_vectors[i];
            ctrl_en = 1'b1;
            #1;

            if (sur_mem_dec !== expected_decisions[i]) begin
                error_count = error_count + 1;
                $display("LOI MET_UPD buoc %0d: sur_mem_dec=%b, mong doi=%b", i, sur_mem_dec, expected_decisions[i]);
            end

            if (trb_pm !== old_pm) begin
                error_count = error_count + 1;
                $display("LOI MET_UPD buoc %0d: PM thay doi truoc canh len", i);
            end

            @(posedge clk);
            #1;
            if (trb_pm !== expected_pm[i]) begin
                error_count = error_count + 1;
                $display("LOI MET_UPD buoc %0d: trb_pm=%h, mong doi=%h", i, trb_pm, expected_pm[i]);
            end

            ctrl_en = 1'b0;
        end

        @(negedge clk);
        old_pm = trb_pm;
        in_buf_rx = 2'b00;
        ctrl_en = 1'b0;
        @(posedge clk);
        #1;
        if (trb_pm !== old_pm) begin
            error_count = error_count + 1;
            $display("LOI MET_UPD: PM khong giu nguyen khi ctrl_en=0");
        end

        #1;
        rstn = 1'b0;
        #1;
        if (trb_pm !== 20'hFFFFF) begin
            error_count = error_count + 1;
            $display("LOI MET_UPD: reset bat dong bo khong dua PM ve 31 ngay lap tuc");
        end

        if (error_count > 0) begin
            $display("TONG SO LOI tb_met_upd = %0d", error_count);
        end
        $finish;
    end

endmodule
