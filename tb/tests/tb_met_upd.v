`timescale 1ns/1ps

module tb_met_upd;
    reg         clk;
    reg         rstn;
    reg         ctrl_init_flag;
    reg         ctrl_en;
    reg  [1:0]  in_buf_rx;
    wire [19:0] trb_pm;
    wire [3:0]  sur_mem_dec;

    reg  [1:0]  rx_vectors         [0:7];
    reg  [3:0]  expected_decisions [0:7];
    reg  [19:0] expected_pm        [0:7];

    integer     total_cnt;
    integer     pass_cnt;
    integer     error_count;
    integer     step_err;
    integer     i;
    reg  [19:0] old_pm;
    reg  [3:0]  sampled_dec;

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
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_met_upd (VT-022 | TC-13 Reset, Init, Hold & 8 buoc 0xE93E) ===");
        $display("[INFO] Chu ky dong ho: 5.0 ns | Kiem tra reset, init, sur_mem_dec, trb_pm va hold qua 8 buoc");
        total_cnt   = 0;
        pass_cnt    = 0;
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

        // 1. Reset bat dong bo (rstn = 0)
        rstn           = 1'b0;
        ctrl_init_flag = 1'b0;
        ctrl_en        = 1'b0;
        in_buf_rx      = 2'b00;

        #1;
        total_cnt = total_cnt + 1;
        if (trb_pm !== 20'hFFFFF) begin
            $display("[FAIL] Reset (rstn=0): exp trb_pm=0xfffff, got=0x%h", trb_pm);
            error_count = error_count + 1;
        end else begin
            $display("[PASS] Reset (rstn=0): Khoi tao pm={31,31,31,31} | trb_pm=0x%h", trb_pm);
            pass_cnt = pass_cnt + 1;
        end

        // 2. Init PM khi ctrl_init_flag = 1 (uu tien hon ctrl_en = 1)
        @(negedge clk);
        rstn           = 1'b1;
        ctrl_init_flag = 1'b1;
        ctrl_en        = 1'b1;

        @(posedge clk);
        #1;
        total_cnt = total_cnt + 1;
        if (trb_pm !== 20'hFFFE0) begin
            $display("[FAIL] Init (ctrl_init_flag=1): exp trb_pm=0xfffe0, got=0x%h", trb_pm);
            error_count = error_count + 1;
        end else begin
            $display("[PASS] Init (ctrl_init_flag=1): Dat pm={0,31,31,31} | trb_pm=0x%h", trb_pm);
            pass_cnt = pass_cnt + 1;
        end

        ctrl_init_flag = 1'b0;
        ctrl_en        = 1'b0;

        // 3. 8 buoc FORWARD voi khung 0xE93E (Phu luc A.5)
        for (i = 0; i < 8; i = i + 1) begin
            @(negedge clk);
            step_err  = 0;
            old_pm    = trb_pm;
            in_buf_rx = rx_vectors[i];
            ctrl_en   = 1'b1;
            #1;
            sampled_dec = sur_mem_dec;

            total_cnt = total_cnt + 1;
            if (sur_mem_dec !== expected_decisions[i]) begin
                $display("[FAIL] Buoc %0d (rx=%b): exp sur_mem_dec=%b, got=%b",
                         i, rx_vectors[i], expected_decisions[i], sur_mem_dec);
                error_count = error_count + 1;
                step_err    = step_err + 1;
            end else begin
                pass_cnt = pass_cnt + 1;
            end

            total_cnt = total_cnt + 1;
            if (trb_pm !== old_pm) begin
                $display("[FAIL] Buoc %0d (rx=%b): trb_pm doi truoc posedge (exp=0x%h, got=0x%h)",
                         i, rx_vectors[i], old_pm, trb_pm);
                error_count = error_count + 1;
                step_err    = step_err + 1;
            end else begin
                pass_cnt = pass_cnt + 1;
            end

            @(posedge clk);
            #1;
            total_cnt = total_cnt + 1;
            if (trb_pm !== expected_pm[i]) begin
                $display("[FAIL] Buoc %0d (rx=%b): exp trb_pm=0x%h, got=0x%h",
                         i, rx_vectors[i], expected_pm[i], trb_pm);
                error_count = error_count + 1;
                step_err    = step_err + 1;
            end else begin
                pass_cnt = pass_cnt + 1;
            end

            if (step_err == 0) begin
                $display("[PASS] Buoc %0d (rx=%b): sur_mem_dec=%b | trb_pm=0x%h",
                         i, rx_vectors[i], sampled_dec, trb_pm);
            end

            ctrl_en = 1'b0;
        end

        // 4. Hold PM khi ctrl_en = 0
        @(negedge clk);
        old_pm    = trb_pm;
        in_buf_rx = 2'b00;
        ctrl_en   = 1'b0;
        @(posedge clk);
        #1;
        total_cnt = total_cnt + 1;
        if (trb_pm !== old_pm) begin
            $display("[FAIL] Hold (ctrl_en=0): exp trb_pm=0x%h, got=0x%h", old_pm, trb_pm);
            error_count = error_count + 1;
        end else begin
            $display("[PASS] Hold (ctrl_en=0): Giu nguyen trb_pm=0x%h", trb_pm);
            pass_cnt = pass_cnt + 1;
        end

        // 5. Async reset cuoi
        #1;
        rstn = 1'b0;
        #1;
        total_cnt = total_cnt + 1;
        if (trb_pm !== 20'hFFFFF) begin
            $display("[FAIL] Async Reset (rstn=0): exp trb_pm=0xfffff, got=0x%h", trb_pm);
            error_count = error_count + 1;
        end else begin
            $display("[PASS] Async Reset (rstn=0): Xoa pm ve {31,31,31,31} | trb_pm=0x%h", trb_pm);
            pass_cnt = pass_cnt + 1;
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
