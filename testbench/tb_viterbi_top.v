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
