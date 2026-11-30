`timescale 1ns / 1ps

module tb_viterbi_top;

parameter NUM_VECTORS = 1025;

reg clk;
reg rstn;
reg viterbi_enable;
reg [15:0] input_data;

wire [7:0] output_data;
wire output_done;

reg [15:0] input_vectors [0:NUM_VECTORS-1];
reg [7:0] expected_outputs [0:NUM_VECTORS-1];

reg [15:0] select_inputs [0:12];
reg [7:0] select_expected [0:12];

reg [7:0] previous_output;

integer i;
integer j;
integer total_cnt;
integer pass_cnt;
integer error_count;
integer sec_err;
integer vec_pass_cnt;
integer vec_fail_cnt;
integer done_count;
integer k;
integer busy_cycle;

viterbi_top dut (
    .clk(clk),
    .rstn(rstn),
    .viterbi_enable(viterbi_enable),
    .input_data(input_data),
    .output_data(output_data),
    .output_done(output_done)
);

always #2.5 clk = ~clk;

task check_bit;
    input         actual;
    input         expected;
    input [639:0] msg;
    input integer idx;
    begin
        total_cnt = total_cnt + 1;
        if (actual !== expected) begin
            error_count = error_count + 1;
            sec_err = sec_err + 1;
            if (error_count <= 10) begin
                $display("[FAIL] %0s (idx=%0d) | exp=%b got=%b", msg, idx, expected, actual);
            end
        end else begin
            pass_cnt = pass_cnt + 1;
        end
    end
endtask

task check_byte;
    input [7:0]   actual;
    input [7:0]   expected;
    input [639:0] msg;
    input integer idx;
    begin
        total_cnt = total_cnt + 1;
        if (actual !== expected) begin
            error_count = error_count + 1;
            sec_err = sec_err + 1;
            if (error_count <= 10) begin
                $display("[FAIL] %0s (idx=%0d) | exp=0x%h (%b) got=0x%h (%b)",
                         msg, idx, expected, expected, actual, actual);
            end
        end else begin
            pass_cnt = pass_cnt + 1;
        end
    end
endtask

initial begin
    $timeformat(-9, 2, " ns", 0);
    $display("=== BAT DAU MO PHONG: tb_viterbi_top (VT-024 | 1025 vector, giao thuc & reset) ===");
    $display("[INFO] Chu ky dong ho: 5.0 ns | Tai du lieu tu ../data_file/input.txt & output.txt");

    clk = 0;
    rstn = 0;
    viterbi_enable = 0;
    input_data = 0;
    total_cnt = 0;
    pass_cnt = 0;
    error_count = 0;
    vec_pass_cnt = 0;
    vec_fail_cnt = 0;
    done_count = 0;

    $readmemb("../data_file/input.txt", input_vectors);
    $readmemb("../data_file/output.txt", expected_outputs);
    $display("[INFO] Da nap thanh cong %0d/%0d vector kiem thu", NUM_VECTORS, NUM_VECTORS);

    select_inputs[0] = 16'h0000;
    select_inputs[1] = 16'h0006;
    select_inputs[2] = 16'h0003;
    select_inputs[3] = 16'h0005;
    select_inputs[4] = 16'h0001;
    select_inputs[5] = 16'h000C;
    select_inputs[6] = 16'h0011;
    select_inputs[7] = 16'h001F;
    select_inputs[8] = 16'h0012;
    select_inputs[9] = 16'h001C;
    select_inputs[10] = 16'h0014;
    select_inputs[11] = 16'h0114;
    select_inputs[12] = 16'h4501;

    select_expected[0] = 8'h00;
    select_expected[1] = 8'h02;
    select_expected[2] = 8'h01;
    select_expected[3] = 8'h03;
    select_expected[4] = 8'h00;
    select_expected[5] = 8'h02;
    select_expected[6] = 8'h00;
    select_expected[7] = 8'h04;
    select_expected[8] = 8'h00;
    select_expected[9] = 8'h02;
    select_expected[10] = 8'h00;
    select_expected[11] = 8'h00;
    select_expected[12] = 8'h00;

    repeat (3) @(posedge clk);
    #1;
    rstn = 1;

    @(negedge clk);

    for (i = 0; i < NUM_VECTORS; i = i + 1) begin
        sec_err = 0;
        input_data = input_vectors[i];
        viterbi_enable = 1;

        @(posedge clk);
        #1;

        check_bit(output_done, 1'b0, "1025-vec: output_done sau E0", i);

        repeat (18) @(posedge clk);
        #1;

        check_bit(output_done, 1'b1, "1025-vec: output_done tai E18", i);
        check_byte(output_data, expected_outputs[i], "1025-vec: output_data tai E18", i);

        @(negedge clk);
        viterbi_enable = 0;

        @(posedge clk);
        #1;

        check_bit(output_done, 1'b0, "1025-vec: output_done sau E19", i);

        if (sec_err == 0)
            vec_pass_cnt = vec_pass_cnt + 1;
        else
            vec_fail_cnt = vec_fail_cnt + 1;

        if (((i + 1) % 256 == 0) || (i == NUM_VECTORS - 1)) begin
            $display("[INFO] Tien do: da kiem tra %0d/%0d vector (Pass=%0d, Fail=%0d)",
                     i + 1, NUM_VECTORS, vec_pass_cnt, vec_fail_cnt);
        end

        if (i < NUM_VECTORS - 1) begin
            @(negedge clk);
        end
    end

    if (vec_fail_cnt == 0) begin
        $display("[PASS] Giai ma chinh xac toan bo %0d/%0d vector khung 16-bit", NUM_VECTORS, NUM_VECTORS);
    end

    sec_err = 0;
    @(negedge clk);
    input_data = input_vectors[0];
    viterbi_enable = 1;

    @(posedge clk);
    #1;

    @(negedge clk);
    input_data = input_vectors[1];

    repeat (17) @(posedge clk);
    #1;

    check_bit(output_done, 1'b0, "Lien tiep: output_done tai E17 khung 0", 0);

    @(posedge clk);
    #1;

    check_bit(output_done, 1'b1, "Lien tiep: output_done tai E18 khung 0", 0);
    check_byte(output_data, expected_outputs[0], "Lien tiep: output_data khung 0", 0);

    @(posedge clk);
    #1;

    check_bit(output_done, 1'b0, "Lien tiep: output_done ha ve 0 tai E19", 0);

    repeat (18) @(posedge clk);
    #1;

    check_bit(output_done, 1'b1, "Lien tiep: output_done tai E18 khung 1", 1);
    check_byte(output_data, expected_outputs[1], "Lien tiep: output_data khung 1", 1);

    if (sec_err == 0) begin
        $display("[PASS] Khung lien tiep (19 chu ky): Giai ma dung 2 khung & xung output_done rong 1 chu ky");
    end

    @(negedge clk);
    viterbi_enable = 0;

    @(posedge clk);
    #1;

    for (j = 0; j < 13; j = j + 1) begin
        sec_err = 0;
        @(negedge clk);
        input_data = select_inputs[j];
        viterbi_enable = 1;

        @(posedge clk);
        #1;

        @(negedge clk);
        viterbi_enable = 0;

        repeat (17) @(posedge clk);
        #1;

        check_bit(output_done, 1'b0, "SELECT Bang A.2: output_done tai E17", j + 1);

        @(posedge clk);
        #1;

        check_bit(output_done, 1'b1, "SELECT Bang A.2: output_done tai E18", j + 1);
        check_byte(output_data, select_expected[j], "SELECT Bang A.2: output_data", j + 1);

        @(posedge clk);
        #1;

        check_bit(output_done, 1'b0, "SELECT Bang A.2: output_done tai E19", j + 1);

        if (sec_err == 0) begin
            if (j + 1 < 10)
                $display("[PASS] SELECT S0%0d: input=0x%h -> output_data=0x%h",
                         j + 1, select_inputs[j], select_expected[j]);
            else
                $display("[PASS] SELECT S%0d: input=0x%h -> output_data=0x%h",
                         j + 1, select_inputs[j], select_expected[j]);
        end
    end

    sec_err = 0;
    previous_output = output_data;

    @(negedge clk);
    input_data = input_vectors[2];
    viterbi_enable = 1;

    @(posedge clk);
    #1;

    @(negedge clk);
    viterbi_enable = 0;

    repeat (17) @(posedge clk);
    #1;

    check_byte(output_data, previous_output, "TC-08: giu output_data truoc E18", 2);
    check_bit(output_done, 1'b0, "TC-08: output_done tai E17", 2);

    @(posedge clk);
    #1;

    check_bit(output_done, 1'b1, "TC-08: output_done tai E18", 2);
    check_byte(output_data, expected_outputs[2], "TC-08: cap nhat output_data tai E18", 2);

    @(posedge clk);
    #1;

    check_bit(output_done, 1'b0, "TC-08: output_done tai E19", 2);

    if (sec_err == 0) begin
        $display("[PASS] TC-08: Giu nguyen output_data=0x%h den E17, cap nhat 0x%h tai E18",
                 previous_output, expected_outputs[2]);
    end

    sec_err = 0;
    @(negedge clk);
    input_data = input_vectors[0];
    viterbi_enable = 1;

    @(posedge clk);
    #1;

    @(negedge clk);
    viterbi_enable = 0;

    repeat (5) @(posedge clk);

    #1;
    rstn = 0;
    #1;

    check_bit(output_done, 1'b0, "TC-09: output_done sau async reset", 0);
    check_byte(output_data, 8'd0, "TC-09: output_data sau async reset", 0);

    repeat (3) @(posedge clk);
    #1;
    rstn = 1;

    repeat (20) begin
        @(posedge clk);
        #1;

        check_bit(output_done, 1'b0, "TC-09: output_done trong 20 chu ky sau reset", 0);
    end

    if (sec_err == 0) begin
        $display("[PASS] TC-09: Reset bat dong bo giua khung xoa output & khong phat xung muon trong 20 chu ky");
    end

    sec_err = 0;
    @(negedge clk);
    input_data = input_vectors[0];
    viterbi_enable = 1;

    @(posedge clk);
    #1;

    @(negedge clk);
    viterbi_enable = 0;

    repeat (17) @(posedge clk);

    @(posedge clk);
    #1;

    check_bit(output_done, 1'b1, "TC-09 khoi phuc: output_done tai E18", 0);
    check_byte(output_data, expected_outputs[0], "TC-09 khoi phuc: output_data tai E18", 0);

    @(posedge clk);
    #1;

    check_bit(output_done, 1'b0, "TC-09 khoi phuc: output_done tai E19", 0);

    if (sec_err == 0) begin
        $display("[PASS] TC-09: Giai ma chinh xac khung khoi phuc sau reset (0x%h)", expected_outputs[0]);
    end

    @(negedge clk);
    rstn = 0;
    #1;
    rstn = 1;

    repeat (3) @(posedge clk);

    for (k = 0; k < 4; k = k + 1) begin
        sec_err = 0;
        done_count = 0;

        if (k == 0)
            busy_cycle = 1;
        else if (k == 1)
            busy_cycle = 9;
        else if (k == 2)
            busy_cycle = 17;
        else
            busy_cycle = 18;

        @(negedge clk);
        input_data = input_vectors[k];
        viterbi_enable = 1;

        @(posedge clk);
        #1;

        repeat (busy_cycle) @(negedge clk);

        input_data = input_vectors[k + 1];
        viterbi_enable = 1;

        @(posedge clk);
        #1;

        if (busy_cycle < 18) begin
            check_bit(output_done, 1'b0, "TC-07: output_done khi kich enable luc ban", busy_cycle);
        end

        @(negedge clk);
        viterbi_enable = 0;

        repeat (18 - busy_cycle) @(posedge clk);
        #1;

        check_bit(output_done, 1'b1, "TC-07: output_done tai E18", busy_cycle);
        check_byte(output_data, expected_outputs[k], "TC-07: output_data tai E18", busy_cycle);

        @(posedge clk);
        #1;

        check_bit(output_done, 1'b0, "TC-07: output_done tai E19", busy_cycle);

        if (sec_err == 0) begin
            $display("[PASS] TC-07 (busy_cycle=%0d): Bo qua viterbi_enable khi ban & giai ma dung khung %0d",
                     busy_cycle, k);
        end

        @(negedge clk);
        rstn = 0;
        #1;
        rstn = 1;

        repeat (3) @(posedge clk);
    end

    if (error_count > 10) begin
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