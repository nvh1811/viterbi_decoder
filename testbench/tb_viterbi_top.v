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
integer error_count;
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

initial begin
    clk = 0;
    rstn = 0;
    viterbi_enable = 0;
    input_data = 0;
    error_count = 0;
    done_count = 0;

    $readmemb("../data_file/input.txt", input_vectors);
    $readmemb("../data_file/output.txt", expected_outputs);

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
        input_data = input_vectors[i];
        viterbi_enable = 1;

        @(posedge clk);
        #1;

        if (output_done !== 1'b0) begin
            error_count = error_count + 1;
        end

        repeat (18) @(posedge clk);
        #1;

        if (output_done !== 1'b1) begin
            error_count = error_count + 1;
        end

        if (output_data !== expected_outputs[i]) begin
            error_count = error_count + 1;
        end

        @(negedge clk);
        viterbi_enable = 0;

        @(posedge clk);
        #1;

        if (output_done !== 1'b0) begin
            error_count = error_count + 1;
        end

        if (i < NUM_VECTORS - 1) begin
            @(negedge clk);
        end
    end

    @(negedge clk);
    input_data = input_vectors[0];
    viterbi_enable = 1;

    @(posedge clk);
    #1;

    @(negedge clk);
    input_data = input_vectors[1];

    repeat (17) @(posedge clk);
    #1;

    if (output_done !== 1'b0) begin
        error_count = error_count + 1;
    end

    @(posedge clk);
    #1;

    if (output_done !== 1'b1) begin
        error_count = error_count + 1;
    end

    if (output_data !== expected_outputs[0]) begin
        error_count = error_count + 1;
    end

    @(posedge clk);
    #1;

    if (output_done !== 1'b0) begin
        error_count = error_count + 1;
    end

    repeat (18) @(posedge clk);
    #1;

    if (output_done !== 1'b1) begin
        error_count = error_count + 1;
    end

    if (output_data !== expected_outputs[1]) begin
        error_count = error_count + 1;
    end

    @(negedge clk);
    viterbi_enable = 0;

    @(posedge clk);
    #1;

    for (j = 0; j < 13; j = j + 1) begin
        @(negedge clk);
        input_data = select_inputs[j];
        viterbi_enable = 1;

        @(posedge clk);
        #1;

        @(negedge clk);
        viterbi_enable = 0;

        repeat (17) @(posedge clk);
        #1;

        if (output_done !== 1'b0) begin
            error_count = error_count + 1;
        end

        @(posedge clk);
        #1;

        if (output_done !== 1'b1) begin
            error_count = error_count + 1;
        end

        if (output_data !== select_expected[j]) begin
            error_count = error_count + 1;
        end

        @(posedge clk);
        #1;

        if (output_done !== 1'b0) begin
            error_count = error_count + 1;
        end
    end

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

    if (output_data !== previous_output) begin
        error_count = error_count + 1;
    end

    if (output_done !== 1'b0) begin
        error_count = error_count + 1;
    end

    @(posedge clk);
    #1;

    if (output_done !== 1'b1) begin
        error_count = error_count + 1;
    end

    if (output_data !== expected_outputs[2]) begin
        error_count = error_count + 1;
    end

    @(posedge clk);
    #1;

    if (output_done !== 1'b0) begin
        error_count = error_count + 1;
    end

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

    if (output_done !== 1'b0) begin
        error_count = error_count + 1;
    end

    if (output_data !== 8'd0) begin
        error_count = error_count + 1;
    end

    repeat (3) @(posedge clk);
    #1;
    rstn = 1;

    repeat (20) begin
        @(posedge clk);
        #1;

        if (output_done !== 1'b0) begin
            error_count = error_count + 1;
        end
    end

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

    if (output_done !== 1'b1) begin
        error_count = error_count + 1;
    end

    if (output_data !== expected_outputs[0]) begin
        error_count = error_count + 1;
    end

    @(posedge clk);
    #1;

    if (output_done !== 1'b0) begin
        error_count = error_count + 1;
    end

    @(negedge clk);
    rstn = 0;
    #1;
    rstn = 1;

    repeat (3) @(posedge clk);

    for (k = 0; k < 4; k = k + 1) begin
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

        if (busy_cycle < 18 && output_done !== 1'b0) begin
            error_count = error_count + 1;
        end

        @(negedge clk);
        viterbi_enable = 0;

        repeat (18 - busy_cycle) @(posedge clk);
        #1;

        if (output_done !== 1'b1) begin
            error_count = error_count + 1;
        end

        if (output_data !== expected_outputs[k]) begin
            error_count = error_count + 1;
        end

        @(posedge clk);
        #1;

        if (output_done !== 1'b0) begin
            error_count = error_count + 1;
        end

        @(negedge clk);
        rstn = 0;
        #1;
        rstn = 1;

        repeat (3) @(posedge clk);
    end

    if (error_count > 0) begin
        $display("TONG SO LOI: %0d", error_count);
    end

    $stop;
end

endmodule