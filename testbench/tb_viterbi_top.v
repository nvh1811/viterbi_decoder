`timescale 1ns / 1ps

module tb_viterbi_top;

    localparam NUM_VECTORS = 1025;
    localparam CLK_PERIOD = 5.0;

    reg clk;
    reg rstn;
    reg viterbi_enable;
    reg [15:0] input_data;
    wire [7:0] output_data;
    wire output_done;

    reg [15:0] input_vectors [0:NUM_VECTORS-1];
    reg [7:0] expected_outputs [0:NUM_VECTORS-1];

    integer i;
    integer total_cnt;
    integer pass_cnt;
    integer error_count;
    integer valid_vectors;
    integer wait_count;

    viterbi_top dut (
        .clk(clk),
        .rstn(rstn),
        .viterbi_enable(viterbi_enable),
        .input_data(input_data),
        .output_data(output_data),
        .output_done(output_done)
    );

    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD / 2.0) clk = ~clk;
    end

    task test_mid_reset;
        input integer wait_pos_cycles;
        input [2:0]   exp_pre_st;
        input [639:0] msg;
        begin
            @(negedge clk);
            input_data     = 16'hA55A;
            viterbi_enable = 1'b1;
            @(posedge clk);
            @(negedge clk);
            viterbi_enable = 1'b0;

            if (wait_pos_cycles > 0)
                repeat (wait_pos_cycles) @(posedge clk);
            #1;

            if (dut.u_ctrl.cur_st !== exp_pre_st) begin
                total_cnt = total_cnt + 1;
                error_count = error_count + 1;
                $display("[FAIL] %0s | khong vao dung trang thai truoc reset: exp=%b got=%b",
                         msg, exp_pre_st, dut.u_ctrl.cur_st);
            end else begin
                @(negedge clk);
                rstn = 1'b0;
                #1;
                total_cnt = total_cnt + 1;
                if (output_done !== 1'b0 || output_data !== 8'd0 || dut.u_ctrl.cur_st !== 3'b000) begin
                    error_count = error_count + 1;
                    $display("[FAIL] %0s | done=%b data=%h cur_st=%b",
                             msg, output_done, output_data, dut.u_ctrl.cur_st);
                end else begin
                    pass_cnt = pass_cnt + 1;
                    $display("[PASS] %0s", msg);
                end
            end

            @(posedge clk);
            @(negedge clk);
            rstn = 1'b1;
        end
    endtask

    task test_fsm_recovery;
        input [2:0] bad_st;
        begin
            force dut.u_ctrl.cur_st = bad_st;
            @(posedge clk);
            #1;
            release dut.u_ctrl.cur_st;
            @(posedge clk);
            #1;
            total_cnt = total_cnt + 1;
            if (dut.u_ctrl.cur_st !== 3'b000 || output_done !== 1'b0) begin
                error_count = error_count + 1;
                $display("[FAIL] FSM phuc hoi tu %b -> exp cur_st=000 done=0 | got cur_st=%b done=%b",
                         bad_st, dut.u_ctrl.cur_st, output_done);
            end else begin
                pass_cnt = pass_cnt + 1;
                $display("[PASS] FSM phuc hoi trang thai loi %b ve IDLE", bad_st);
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_viterbi_top (VT-024 | Top-level 1025 vector) ===");
        $display("[INFO] Chu ky dong ho: %.1f ns | Tai du lieu tu ../data_file/input.txt & output.txt", CLK_PERIOD);

        total_cnt   = 0;
        pass_cnt    = 0;
        error_count = 0;
        rstn = 1'b0;
        viterbi_enable = 1'b0;
        input_data = 16'h0000;

        for (i = 0; i < NUM_VECTORS; i = i + 1) begin
            input_vectors[i] = 16'hxxxx;
            expected_outputs[i] = 8'hxx;
        end

        $readmemb("../data_file/input.txt", input_vectors);
        $readmemb("../data_file/output.txt", expected_outputs);

        #1;
        valid_vectors = 0;
        for (i = 0; i < NUM_VECTORS; i = i + 1) begin
            if ((^input_vectors[i] !== 1'bx) && (^expected_outputs[i] !== 1'bx))
                valid_vectors = valid_vectors + 1;
        end

        if (valid_vectors != NUM_VECTORS) begin
            $display("[ERROR] So dong du lieu hop le khong dung: expected=%0d actual=%0d",
                     NUM_VECTORS, valid_vectors);
            $display("[ERROR] Kiem tra duong dan input.txt va output.txt khi chay trong thu muc sim/");
            $display("------------------------------------------------------------");
            $display("[SUMMARY] TB=tb_viterbi_top | Total=0 | Pass=0 | Fail=1 | Time=%0t", $realtime);
            $display("=== KET QUA tb_viterbi_top: FAIL (Loi nap du lieu) ===");
            $finish;
        end
        $display("[INFO] Da nap thanh cong %0d/%0d vector kiem thu", valid_vectors, NUM_VECTORS);

        repeat (2) @(negedge clk);
        rstn = 1'b1;

        for (i = 0; i < NUM_VECTORS; i = i + 1) begin
            @(negedge clk);
            input_data = input_vectors[i];
            viterbi_enable = 1'b1;

            @(negedge clk);
            viterbi_enable = 1'b0;

            wait_count = 0;
            while ((output_done !== 1'b1) && (wait_count < 20)) begin
                @(posedge clk);
                #1;
                wait_count = wait_count + 1;
            end

            total_cnt = total_cnt + 1;
            if (output_done !== 1'b1) begin
                error_count = error_count + 1;
                if (error_count <= 10)
                    $display("[FAIL] Vector[%0d] in=%b | Timeout cho output_done sau %0d chu ky",
                             i, input_vectors[i], wait_count);
            end else if (output_data !== expected_outputs[i]) begin
                error_count = error_count + 1;
                if (error_count <= 10)
                    $display("[FAIL] Vector[%0d] in=%b | exp=%b got=%b",
                             i, input_vectors[i], expected_outputs[i], output_data);
            end else begin
                pass_cnt = pass_cnt + 1;
            end

            if (((i + 1) % 256) == 0 || (i + 1) == NUM_VECTORS) begin
                $display("[INFO] Tien do: da kiem tra %0d/%0d vector (Pass=%0d, Fail=%0d)",
                         i + 1, NUM_VECTORS, pass_cnt, error_count);
            end

            @(posedge clk);
            #1;
        end

        if (error_count == 0) begin
            $display("[PASS] Giai ma chinh xac toan bo %0d/%0d vector khung 16-bit", pass_cnt, total_cnt);
        end else if (error_count > 10) begin
            $display("[INFO] Da an bot %0d loi tiep theo de giu log gon", error_count - 10);
        end

        // Kiem tra reset giua chừng tai FORWARD, SELECT, TRACEBACK & phuc hoi FSM loi 101/110/111
        $display("[INFO] Kiem tra reset giua khung (FORWARD/SELECT/TRACEBACK) va phuc hoi FSM loi");
        test_mid_reset(0, 3'b001, "Reset giua FORWARD (FORWARD -> IDLE): Huy khung & xoa output");
        test_mid_reset(8, 3'b010, "Reset giua SELECT (SELECT -> IDLE): Huy khung & xoa output");
        test_mid_reset(9, 3'b011, "Reset giua TRACEBACK (TRACEBACK -> IDLE): Huy khung & xoa output");

        test_fsm_recovery(3'b101);
        test_fsm_recovery(3'b110);
        test_fsm_recovery(3'b111);

        // Xac nhan giai ma lai binh thuong sau khi phuc hoi FSM
        @(negedge clk);
        input_data     = input_vectors[1024];
        viterbi_enable = 1'b1;
        @(negedge clk);
        viterbi_enable = 1'b0;
        wait_count = 0;
        while ((output_done !== 1'b1) && (wait_count < 20)) begin
            @(posedge clk);
            #1;
            wait_count = wait_count + 1;
        end
        total_cnt = total_cnt + 1;
        if (output_done !== 1'b1 || output_data !== expected_outputs[1024]) begin
            error_count = error_count + 1;
            $display("[FAIL] Giai ma sau phuc hoi FSM | done=%b exp=%b got=%b",
                     output_done, expected_outputs[1024], output_data);
        end else begin
            pass_cnt = pass_cnt + 1;
            $display("[PASS] Giai ma chinh xac khung moi sau phuc hoi FSM (%b)", output_data);
        end

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_viterbi_top | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, error_count, $realtime);
        if (error_count == 0)
            $display("=== KET QUA tb_viterbi_top: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_viterbi_top: FAIL (%0d loi) ===", error_count);

        $finish;
    end

endmodule
