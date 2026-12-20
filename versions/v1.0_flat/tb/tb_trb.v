`timescale 1ns/1ps

module tb_trb;
    reg         clk;
    reg         rstn;
    reg  [19:0] met_upd_pm;
    reg  [3:0]  sur_mem_word;
    reg  [2:0]  ctrl_tb_cnt;
    reg         ctrl_sel_flag;
    reg         ctrl_tb_en;
    reg         ctrl_out_flag;
    wire [7:0]  output_data;

    integer total_cnt;
    integer pass_cnt;
    integer err_cnt;
    integer step;
    reg [3:0] sur_rom       [0:7];
    reg [7:0] exp_work_step [0:7];
    reg [1:0] exp_st_step   [0:7];

    trb dut (
        .clk           (clk),
        .rstn          (rstn),
        .met_upd_pm    (met_upd_pm),
        .sur_mem_word  (sur_mem_word),
        .ctrl_tb_cnt   (ctrl_tb_cnt),
        .ctrl_sel_flag (ctrl_sel_flag),
        .ctrl_tb_en    (ctrl_tb_en),
        .ctrl_out_flag (ctrl_out_flag),
        .output_data   (output_data)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task test_select_case;
        input [19:0]  pm_vec;
        input [1:0]   exp_st;
        input [639:0] msg;
        begin
            @(negedge clk);
            met_upd_pm    = pm_vec;
            ctrl_sel_flag = 1'b1;
            @(posedge clk);
            #1;
            ctrl_sel_flag = 1'b0;
            total_cnt = total_cnt + 1;
            if (dut.tb_st !== exp_st) begin
                $display("[FAIL] %0s | exp_st=%b, got=%b", msg, exp_st, dut.tb_st);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] %0s | tb_st=%b", msg, dut.tb_st);
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_trb (VT-023 | TC-04 & TC-13) ===");
        $display("[INFO] Chu ky dong ho: 10.0 ns | Kiem tra reset, SELECT, truy vet 8 buoc, DONE va uu tien co");
        total_cnt     = 0;
        pass_cnt      = 0;
        err_cnt       = 0;
        rstn          = 1'b0;
        met_upd_pm    = 20'd0;
        sur_mem_word  = 4'd0;
        ctrl_tb_cnt   = 3'd0;
        ctrl_sel_flag = 1'b0;
        ctrl_tb_en    = 1'b0;
        ctrl_out_flag = 1'b0;

        // 1. TC-13: Reset
        @(posedge clk);
        #1;
        total_cnt = total_cnt + 1;
        if (output_data !== 8'd0 || dut.tb_st !== 2'b00 || dut.work_reg !== 8'd0) begin
            $display("[FAIL] Reset: Thanh ghi chua ve 0");
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] TC-13: Reset tb_st, work_reg, output_data ve 0");
            pass_cnt = pass_cnt + 1;
        end

        @(negedge clk);
        rstn = 1'b1;

        // 2. 3.5.1: Thang tuyet doi cho 00, 01, 10, 11
        test_select_case({5'd9, 5'd8, 5'd7, 5'd1}, 2'b00, "3.5.1 Thang tuyet doi state 00");
        test_select_case({5'd9, 5'd8, 5'd2, 5'd6}, 2'b01, "3.5.1 Thang tuyet doi state 01");
        test_select_case({5'd9, 5'd1, 5'd5, 5'd4}, 2'b10, "3.5.1 Thang tuyet doi state 10");
        test_select_case({5'd2, 5'd7, 5'd7, 5'd7}, 2'b11, "3.5.1 Thang tuyet doi state 11");

        // 3. 3.5.2: Hoa 2 state (00-01, 00-10, 00-11, 01-10, 01-11, 10-11)
        test_select_case({5'd7, 5'd6, 5'd2, 5'd2}, 2'b00, "3.5.2 Hoa 2 state (00-01) -> 00");
        test_select_case({5'd8, 5'd2, 5'd7, 5'd2}, 2'b00, "3.5.2 Hoa 2 state (00-10) -> 00");
        test_select_case({5'd2, 5'd6, 5'd7, 5'd2}, 2'b00, "3.5.2 Hoa 2 state (00-11) -> 00");
        test_select_case({5'd7, 5'd2, 5'd2, 5'd6}, 2'b01, "3.5.2 Hoa 2 state (01-10) -> 01");
        test_select_case({5'd2, 5'd7, 5'd2, 5'd6}, 2'b01, "3.5.2 Hoa 2 state (01-11) -> 01");
        test_select_case({5'd5, 5'd5, 5'd9, 5'd9}, 2'b10, "3.5.2 Hoa 2 state (10-11) -> 10");

        // 4. 3.5.3: Hoa 3 state (00-01-10, 00-01-11, 00-10-11, 01-10-11)
        test_select_case({5'd8, 5'd3, 5'd3, 5'd3}, 2'b00, "3.5.3 Hoa 3 state (00-01-10) -> 00");
        test_select_case({5'd3, 5'd8, 5'd3, 5'd3}, 2'b00, "3.5.3 Hoa 3 state (00-01-11) -> 00");
        test_select_case({5'd3, 5'd3, 5'd8, 5'd3}, 2'b00, "3.5.3 Hoa 3 state (00-10-11) -> 00");
        test_select_case({5'd4, 5'd4, 5'd4, 5'd8}, 2'b01, "3.5.3 Hoa 3 state (01-10-11) -> 01");

        // 5. TC-13: Giu nguyen trang thai khi cac enable = 0 (tu ca 3.5.3: tb_st=2'b01)
        @(posedge clk);
        #1;
        total_cnt = total_cnt + 1;
        if (dut.tb_st !== 2'b01) begin
            $display("[FAIL] TC-13: Giu nguyen trang thai khi enable=0 (got %b)", dut.tb_st);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] TC-13: Giu nguyen thanh ghi khi cac enable=0");
            pass_cnt = pass_cnt + 1;
        end

        // 6. 3.5.4: Hoa ca 4 state (00-01-10-11) -> 00
        test_select_case({5'd2, 5'd2, 5'd2, 5'd2}, 2'b00, "3.5.4 Hoa 4 state (00-01-10-11) -> 00");

        // 7. 3.6.1 & 3.6.2: SELECT -> TRACEBACK (8 nhip, assert tung buoc) -> DONE
        sur_rom[7] = 4'b0100; exp_work_step[7] = 8'h01; exp_st_step[7] = 2'b01;
        sur_rom[6] = 4'b0000; exp_work_step[6] = 8'h01; exp_st_step[6] = 2'b10;
        sur_rom[5] = 4'b0100; exp_work_step[5] = 8'h05; exp_st_step[5] = 2'b01;
        sur_rom[4] = 4'b0010; exp_work_step[4] = 8'h05; exp_st_step[4] = 2'b11;
        sur_rom[3] = 4'b0000; exp_work_step[3] = 8'h15; exp_st_step[3] = 2'b10;
        sur_rom[2] = 4'b0100; exp_work_step[2] = 8'h35; exp_st_step[2] = 2'b01;
        sur_rom[1] = 4'b0010; exp_work_step[1] = 8'h35; exp_st_step[1] = 2'b11;
        sur_rom[0] = 4'b0000; exp_work_step[0] = 8'hB5; exp_st_step[0] = 2'b10;

        @(negedge clk);
        met_upd_pm    = {5'd9, 5'd1, 5'd5, 5'd4};
        ctrl_sel_flag = 1'b1;
        @(posedge clk);
        #1;
        ctrl_sel_flag = 1'b0;
        $display("[INFO] SELECT: tb_st=%b", dut.tb_st);

        for (step = 7; step >= 0; step = step - 1) begin
            @(negedge clk);
            ctrl_tb_en   = 1'b1;
            ctrl_tb_cnt  = step[2:0];
            sur_mem_word = sur_rom[step];

            @(posedge clk);
            #1;
            total_cnt = total_cnt + 1;
            if (^dut.work_reg === 1'bx || ^dut.tb_st === 1'bx) begin
                $display("[FAIL] 3.6.1/3.6.2 step=%0d: tin hieu X/Z (work=%h st=%b)",
                         step, dut.work_reg, dut.tb_st);
                err_cnt = err_cnt + 1;
            end else if (dut.work_reg !== exp_work_step[step] || dut.tb_st !== exp_st_step[step]) begin
                $display("[FAIL] 3.6.1/3.6.2 step=%0d: exp work=%h st=%b | got work=%h st=%b",
                         step, exp_work_step[step], exp_st_step[step], dut.work_reg, dut.tb_st);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] 3.6.1/3.6.2 step=%0d: work=%h tb_st=%b",
                         step, dut.work_reg, dut.tb_st);
                pass_cnt = pass_cnt + 1;
            end
        end

        @(negedge clk);
        ctrl_tb_en = 1'b0;

        ctrl_out_flag = 1'b1;
        @(posedge clk);
        #1;
        ctrl_out_flag = 1'b0;
        total_cnt = total_cnt + 1;
        if (output_data !== 8'hB5) begin
            $display("[FAIL] DONE: exp output_data=8'hB5 (got %h)", output_data);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] DONE & 3.6.1/3.6.2: output_data=8'hB5");
            pass_cnt = pass_cnt + 1;
        end

        // 8. 3.6.4: Uu tien khi bat dong thoi cac co canh tranh
        // 7a. rstn=0 uu tien hon ctrl_sel_flag=1
        @(negedge clk);
        rstn          = 1'b0;
        met_upd_pm    = {5'd9, 5'd1, 5'd5, 5'd4};
        ctrl_sel_flag = 1'b1;
        @(posedge clk);
        #1;
        total_cnt = total_cnt + 1;
        if (dut.tb_st !== 2'b00 || output_data !== 8'd0) begin
            $display("[FAIL] 3.6.4: rstn=0 khong uu tien hon ctrl_sel_flag=1");
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] 3.6.4: Uu tien rstn=0 hon ctrl_sel_flag=1");
            pass_cnt = pass_cnt + 1;
        end
        @(negedge clk);
        rstn          = 1'b1;
        ctrl_sel_flag = 1'b0;

        // 7b. ctrl_sel_flag=1 uu tien hon ctrl_tb_en=1
        @(negedge clk);
        met_upd_pm    = {5'd9, 5'd8, 5'd7, 5'd1};
        ctrl_sel_flag = 1'b1;
        ctrl_tb_en    = 1'b1;
        ctrl_tb_cnt   = 3'd7;
        sur_mem_word  = 4'b1111;
        @(posedge clk);
        #1;
        total_cnt = total_cnt + 1;
        if (dut.tb_st !== 2'b00) begin
            $display("[FAIL] 3.6.4: ctrl_sel_flag=1 khong uu tien hon ctrl_tb_en=1 (got %b)", dut.tb_st);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] 3.6.4: Uu tien ctrl_sel_flag=1 hon ctrl_tb_en=1 | tb_st=%b", dut.tb_st);
            pass_cnt = pass_cnt + 1;
        end
        @(negedge clk);
        ctrl_sel_flag = 1'b0;
        ctrl_tb_en    = 1'b0;

        // 7c. Tao work_reg != output_data truoc (hien output_data = 8'h00),
        // sau do bat dong thoi ctrl_tb_en=1 va ctrl_out_flag=1
        @(negedge clk);
        met_upd_pm    = {5'd9, 5'd1, 5'd5, 5'd4};
        ctrl_sel_flag = 1'b1;
        @(posedge clk);
        #1;
        @(negedge clk);
        ctrl_sel_flag = 1'b0;

        // Nhip chuan bi: tb_st dang la 2'b10 -> ghi tb_st[1]=1 vao work_reg[1] => work_reg = 8'h02 (!= 8'h00)
        ctrl_tb_en   = 1'b1;
        ctrl_tb_cnt  = 3'd6;
        sur_mem_word = 4'b0000;
        @(posedge clk);
        #1;

        // Nhip test 7c: bat dong thoi ctrl_tb_en=1 va ctrl_out_flag=1
        @(negedge clk);
        ctrl_tb_en    = 1'b1;
        ctrl_out_flag = 1'b1;
        ctrl_tb_cnt   = 3'd5;
        sur_mem_word  = 4'b0000;
        @(posedge clk);
        #1;
        total_cnt = total_cnt + 1;
        if (dut.work_reg !== 8'h02 || output_data !== 8'h00) begin
            $display("[FAIL] 3.6.4: ctrl_tb_en=1 khong thang ctrl_out_flag=1 (exp work=02 out=00 | got work=%h out=%h)",
                     dut.work_reg, output_data);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] 3.6.4: Uu tien ctrl_tb_en=1 hon ctrl_out_flag=1 | work_reg=%h output_data=%h",
                     dut.work_reg, output_data);
            pass_cnt = pass_cnt + 1;
        end
        @(negedge clk);
        ctrl_tb_en    = 1'b0;
        ctrl_out_flag = 1'b0;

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
