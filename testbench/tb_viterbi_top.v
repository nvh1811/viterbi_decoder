`timescale 1ns / 1ps

module tb_viterbi_top;

    localparam NUM_VECTORS = 1024;
    localparam FILE_WORDS = 1025;
    localparam RUN_EXHAUSTIVE = 1;

    reg clk;
    reg rstn;
    reg viterbi_enable;
    reg [15:0] input_data;
    wire [7:0] output_data;
    wire output_done;

    reg [15:0] input_vectors [0:FILE_WORDS-1];
    reg [7:0] expected_outputs [0:FILE_WORDS-1];

    reg [15:0] select_vectors [0:12];
    reg [1:0] select_states [0:12];
    reg [7:0] select_outputs [0:12];
    reg [4:0] select_metrics [0:12];

    integer error_count;
    integer i;
    integer n;
    integer done_count;
    integer file_error;
    integer bit_a;
    integer bit_b;
    integer mask_index;
    integer message_index;
    reg [15:0] error_frame;
    reg [15:0] error_mask;
    reg [7:0] clean_messages [0:7];
    reg [15:0] clean_frames [0:7];
    reg [15:0] error_masks [0:23];

    integer pm_ref [0:35];
    integer dec_ref [0:31];
    reg [7:0] reference_output;
    reg [1:0] reference_state;
    reg [4:0] reference_metric;
    reg [4:0] final_pm00;
    reg [4:0] final_pm01;
    reg [4:0] final_pm10;
    reg [4:0] final_pm11;

    viterbi_top dut (
        .clk           (clk),
        .rstn          (rstn),
        .viterbi_enable(viterbi_enable),
        .input_data    (input_data),
        .output_data   (output_data),
        .output_done   (output_done)
    );

    initial begin
        clk = 1'b0;
        forever #2.5 clk = ~clk;
    end


    function [15:0] encode_message;
        input [7:0] message;
        integer bit_index;
        reg [2:0] shift_reg;
        reg [15:0] encoded;
        reg parity0;
        reg parity1;
        begin
            shift_reg = 3'b000;
            encoded = 16'h0000;
            for (bit_index = 7; bit_index >= 0; bit_index = bit_index - 1) begin
                shift_reg = {message[bit_index], shift_reg[2:1]};
                parity0 = ^shift_reg;
                parity1 = shift_reg[2] ^ shift_reg[0];
                encoded = {encoded[13:0], parity0, parity1};
            end
            encode_message = encoded;
        end
    endfunction


    task calculate_reference;
        input [15:0] frame;
        integer stage;
        integer rx_num;
        integer bm00, bm01, bm10, bm11;
        integer cand_a, cand_b;
        integer min_value;
        begin
            pm_ref[0] = 0;
            pm_ref[1] = 31;
            pm_ref[2] = 31;
            pm_ref[3] = 31;

            for (stage = 0; stage < 8; stage = stage + 1) begin
                rx_num = (frame >> (14 - 2 * stage)) & 3;

                bm00 = ((rx_num >> 1) & 1) + (rx_num & 1);
                bm01 = ((rx_num >> 1) & 1) + (1 - (rx_num & 1));
                bm10 = (1 - ((rx_num >> 1) & 1)) + (rx_num & 1);
                bm11 = (1 - ((rx_num >> 1) & 1)) + (1 - (rx_num & 1));

                cand_a = pm_ref[stage*4+0] + bm00;
                if (cand_a > 31) cand_a = 31;
                cand_b = pm_ref[stage*4+1] + bm11;
                if (cand_b > 31) cand_b = 31;
                dec_ref[stage*4+0] = (cand_a > cand_b);
                pm_ref[(stage+1)*4+0] = (cand_a <= cand_b) ? cand_a : cand_b;

                cand_a = pm_ref[stage*4+2] + bm10;
                if (cand_a > 31) cand_a = 31;
                cand_b = pm_ref[stage*4+3] + bm01;
                if (cand_b > 31) cand_b = 31;
                dec_ref[stage*4+1] = (cand_a > cand_b);
                pm_ref[(stage+1)*4+1] = (cand_a <= cand_b) ? cand_a : cand_b;

                cand_a = pm_ref[stage*4+0] + bm11;
                if (cand_a > 31) cand_a = 31;
                cand_b = pm_ref[stage*4+1] + bm00;
                if (cand_b > 31) cand_b = 31;
                dec_ref[stage*4+2] = (cand_a > cand_b);
                pm_ref[(stage+1)*4+2] = (cand_a <= cand_b) ? cand_a : cand_b;

                cand_a = pm_ref[stage*4+2] + bm01;
                if (cand_a > 31) cand_a = 31;
                cand_b = pm_ref[stage*4+3] + bm10;
                if (cand_b > 31) cand_b = 31;
                dec_ref[stage*4+3] = (cand_a > cand_b);
                pm_ref[(stage+1)*4+3] = (cand_a <= cand_b) ? cand_a : cand_b;
            end

            min_value = pm_ref[32];
            reference_state = 2'b00;
            if (pm_ref[33] < min_value) begin
                min_value = pm_ref[33];
                reference_state = 2'b01;
            end
            if (pm_ref[34] < min_value) begin
                min_value = pm_ref[34];
                reference_state = 2'b10;
            end
            if (pm_ref[35] < min_value) begin
                min_value = pm_ref[35];
                reference_state = 2'b11;
            end
            reference_metric = min_value;
            final_pm00 = pm_ref[32];
            final_pm01 = pm_ref[33];
            final_pm10 = pm_ref[34];
            final_pm11 = pm_ref[35];

            reference_output = 8'b0;
            for (stage = 7; stage >= 0; stage = stage - 1) begin
                reference_output[7-stage] = reference_state[1];
                reference_state = {reference_state[0], dec_ref[stage*4+reference_state]};
            end


            min_value = pm_ref[32];
            reference_state = 2'b00;
            if (pm_ref[33] < min_value) begin min_value = pm_ref[33]; reference_state = 2'b01; end
            if (pm_ref[34] < min_value) begin min_value = pm_ref[34]; reference_state = 2'b10; end
            if (pm_ref[35] < min_value) begin min_value = pm_ref[35]; reference_state = 2'b11; end
        end
    endtask


    task check_frame;
        input [15:0] frame;
        integer step;
        reg [7:0] old_output;
        begin
            calculate_reference(frame);
            old_output = output_data;

            @(negedge clk);
            input_data = frame;
            viterbi_enable = 1'b1;

            @(posedge clk);
            #1;
            if ((dut.u_ctrl.cur_st !== 3'b001) ||
                (dut.u_in_buf.frm_reg !== frame) ||
                (dut.fwd_cnt !== 3'd0) ||
                (dut.u_met_upd.pm00 !== 5'd0) ||
                (dut.u_met_upd.pm01 !== 5'd31) ||
                (dut.u_met_upd.pm10 !== 5'd31) ||
                (dut.u_met_upd.pm11 !== 5'd31)) begin
                error_count = error_count + 1;
                $display("LOI TOP E0: frame=%h, state=%b, frm=%h, fwd=%d", frame, dut.u_ctrl.cur_st, dut.u_in_buf.frm_reg, dut.fwd_cnt);
            end
            viterbi_enable = 1'b0;

            for (step = 1; step <= 18; step = step + 1) begin
                if (step <= 8) begin
                    @(negedge clk);
                    if (dut.in_buf_rx !== ((frame >> (16 - 2 * step)) & 16'h0003)) begin
                        error_count = error_count + 1;
                        $display("LOI TOP rx_pair: frame=%h, buoc=%0d, rx=%b", frame, step-1, dut.in_buf_rx);
                    end
                end
                @(posedge clk);
                #1;
                if (step == 8) begin
                    if ({dut.u_met_upd.pm11, dut.u_met_upd.pm10, dut.u_met_upd.pm01, dut.u_met_upd.pm00} !==
                        {final_pm11, final_pm10, final_pm01, final_pm00}) begin
                        error_count = error_count + 1;
                        $display("LOI TOP PM cuoi: frame=%h", frame);
                    end
                end
                if (step == 9) begin
                    if (dut.u_trb.tb_st !== reference_state) begin
                        error_count = error_count + 1;
                        $display("LOI TOP SELECT: frame=%h, state=%b, mong doi=%b", frame, dut.u_trb.tb_st, reference_state);
                    end
                end
                if ((step < 18) && (output_data !== old_output)) begin
                    error_count = error_count + 1;
                    $display("LOI TOP HOLD: output_data doi truoc E18, frame=%h, step=%0d", frame, step);
                end
                if (step == 18) begin
                    if (output_done !== 1'b1) begin
                        error_count = error_count + 1;
                        $display("LOI TOP DONE: frame=%h, output_done khong len tai E18", frame);
                    end
                    if (output_data !== reference_output) begin
                        error_count = error_count + 1;
                        $display("LOI TOP DATA: frame=%h, expected=%h, actual=%h", frame, reference_output, output_data);
                    end
                end
            end

            @(posedge clk);
            #1;
            if ((output_done !== 1'b0) || (dut.u_ctrl.cur_st !== 3'b000)) begin
                error_count = error_count + 1;
                $display("LOI TOP E19: frame=%h, done=%b, state=%b", frame, output_done, dut.u_ctrl.cur_st);
            end
        end
    endtask



    task reset_at_phase;
        input integer phase;
        integer wait_edges;
        integer pulse_count;
        integer j;
        begin
            if (phase != 0) begin
                @(negedge clk);
                input_data = 16'hE93E;
                viterbi_enable = 1'b1;
                @(posedge clk);
                #1;
                viterbi_enable = 1'b0;

                if (phase == 1) wait_edges = 3;
                else if (phase == 2) wait_edges = 8;
                else if (phase == 3) wait_edges = 12;
                else if (phase == 4) wait_edges = 17;
                else wait_edges = 18;

                for (j = 0; j < wait_edges; j = j + 1) begin
                    @(posedge clk);
                    #1;
                end
            end else begin
                @(negedge clk);
            end

            #0.2;
            rstn = 1'b0;
            #0.2;

            if ((dut.u_ctrl.cur_st !== 3'b000) ||
                (output_done !== 1'b0) ||
                (dut.fwd_cnt !== 3'd0) ||
                (dut.tb_cnt !== 3'd0) ||
                (output_data !== 8'd0) ||
                (dut.u_in_buf.frm_reg !== 16'd0) ||
                (dut.u_trb.work_reg !== 8'd0) ||
                (dut.u_trb.tb_st !== 2'b00) ||
                (dut.u_met_upd.pm00 !== 5'd31) ||
                (dut.u_met_upd.pm01 !== 5'd31) ||
                (dut.u_met_upd.pm10 !== 5'd31) ||
                (dut.u_met_upd.pm11 !== 5'd31)) begin
                error_count = error_count + 1;
                $display("LOI RESET pha %0d: thanh ghi/counter khong ve dung gia tri", phase);
            end

            pulse_count = 0;
            for (j = 0; j < 20; j = j + 1) begin
                @(posedge clk);
                #1;
                if (output_done === 1'b1) pulse_count = pulse_count + 1;
            end
            if (pulse_count != 0) begin
                error_count = error_count + 1;
                $display("LOI RESET pha %0d: co %0d xung output_done muon", phase, pulse_count);
            end

            @(negedge clk);
            rstn = 1'b1;
            check_frame(16'hE93E);
        end
    endtask


    task check_busy_input;
        input integer busy_edge;
        integer edge_no;
        integer pulse_count;
        reg [7:0] old_output;
        begin
            calculate_reference(16'hE93E);
            old_output = output_data;
            @(negedge clk);
            input_data = 16'hE93E;
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            viterbi_enable = 1'b0;
            input_data = 16'hFFFF;
            pulse_count = 0;

            for (edge_no = 1; edge_no <= 18; edge_no = edge_no + 1) begin
                @(negedge clk);
                if (edge_no == busy_edge) begin
                    viterbi_enable = 1'b1;
                    input_data = 16'hA55A;
                end else begin
                    viterbi_enable = 1'b0;
                end
                @(posedge clk);
                #1;
                if (output_done === 1'b1) pulse_count = pulse_count + 1;
                if ((edge_no < 18) && (output_data !== old_output)) begin
                    error_count = error_count + 1;
                    $display("LOI BUSY E%0d: output_data thay doi khi dang xu ly", edge_no);
                end
            end

            if ((output_done !== 1'b1) || (output_data !== reference_output) || (pulse_count != 1)) begin
                error_count = error_count + 1;
                $display("LOI BUSY E%0d: khung dang xu ly bi anh huong", busy_edge);
            end
            @(negedge clk);
            viterbi_enable = 1'b0;
            @(posedge clk);
            #1;
            if (output_done !== 1'b0) begin
                error_count = error_count + 1;
                $display("LOI BUSY E%0d: output_done khong xuong tai E19", busy_edge);
            end
            for (edge_no = 0; edge_no < 20; edge_no = edge_no + 1) begin
                @(posedge clk);
                #1;
                if (output_done !== 1'b0) begin
                    error_count = error_count + 1;
                    $display("LOI BUSY E%0d: khung B bi nhan nham sau khi kich luc ban", busy_edge);
                end
            end
        end
    endtask



    task check_invalid_state;
        input [2:0] invalid_value;
        input integer phase;
        reg [7:0] old_output;
        begin
            if (phase != 0) begin
                @(negedge clk);
                input_data = 16'hE93E;
                viterbi_enable = 1'b1;
                @(posedge clk);
                #1;
                viterbi_enable = 1'b0;
                if (phase == 1) begin
                    @(negedge clk);
                end else begin
                    repeat (9) begin
                        @(posedge clk);
                        #1;
                    end
                    @(negedge clk);
                end
            end else begin
                @(negedge clk);
            end

            old_output = output_data;
            force dut.u_ctrl.cur_st = invalid_value;
            #2;
            if ((dut.in_buf_load_flag !== 1'b0) ||
                (dut.met_upd_init_flag !== 1'b0) ||
                (dut.met_upd_en !== 1'b0) ||
                (dut.sur_mem_we !== 1'b0) ||
                (dut.trb_sel_flag !== 1'b0) ||
                (dut.trb_tb_en !== 1'b0) ||
                (dut.trb_out_flag !== 1'b0)) begin
                error_count = error_count + 1;
                $display("LOI FSM invalid=%b phase=%0d: enable khong bang 0", invalid_value, phase);
            end

            @(posedge clk);
            #1;
            release dut.u_ctrl.cur_st;
            @(posedge clk);
            #1;
            if ((dut.u_ctrl.cur_st !== 3'b000) ||
                (output_done !== 1'b0) ||
                (dut.fwd_cnt !== 3'd0) ||
                (dut.tb_cnt !== 3'd0) ||
                (output_data !== old_output)) begin
                error_count = error_count + 1;
                $display("LOI FSM recovery invalid=%b phase=%0d", invalid_value, phase);
            end
            check_frame(16'hE93E);
        end
    endtask




    task check_frame_gap;
        input integer gap;
        integer edge_no;
        integer step;
        reg [7:0] expected_a;
        reg [7:0] expected_b;
        begin
            calculate_reference(16'hA55A);
            expected_a = reference_output;
            @(negedge clk);
            input_data = 16'hA55A;
            viterbi_enable = 1'b1;
            @(posedge clk);
            #1;
            viterbi_enable = 1'b0;
            repeat (18) begin
                @(posedge clk);
                #1;
            end
            if ((output_done !== 1'b1) || (output_data !== expected_a)) begin
                error_count = error_count + 1;
                $display("LOI GAP %0d: khung A khong ket thuc dung E18", gap);
            end

            calculate_reference(16'h5AA5);
            expected_b = reference_output;
            for (edge_no = 19; edge_no <= gap; edge_no = edge_no + 1) begin
                @(negedge clk);
                if (edge_no == gap) begin
                    input_data = 16'h5AA5;
                    viterbi_enable = 1'b1;
                end else begin
                    viterbi_enable = 1'b0;
                end
                @(posedge clk);
                #1;
                if (output_data !== expected_a) begin
                    error_count = error_count + 1;
                    $display("LOI GAP %0d: output_data khung cu bi doi truoc khi khung moi xong", gap);
                end
                if (output_done !== 1'b0) begin
                    error_count = error_count + 1;
                    $display("LOI GAP %0d: output_done khong phai xung 1 chu ky", gap);
                end
            end

            if ((dut.u_in_buf.frm_reg !== 16'h5AA5) || (dut.u_ctrl.cur_st !== 3'b001)) begin
                error_count = error_count + 1;
                $display("LOI GAP %0d: khung B khong duoc nhan", gap);
            end

            @(negedge clk);
            viterbi_enable = 1'b0;
            for (step = 1; step <= 18; step = step + 1) begin
                @(posedge clk);
                #1;
                if (step < 18 && output_data !== expected_a) begin
                    error_count = error_count + 1;
                    $display("LOI GAP %0d: output_data doi som o buoc %0d", gap, step);
                end
            end
            if ((output_done !== 1'b1) || (output_data !== expected_b)) begin
                error_count = error_count + 1;
                $display("LOI GAP %0d: khung B sai output/done", gap);
            end
            @(posedge clk);
            #1;
            if (output_done !== 1'b0) begin
                error_count = error_count + 1;
                $display("LOI GAP %0d: output_done khong ha o chu ky tiep", gap);
            end
        end
    endtask

    initial begin
        error_count = 0;
        rstn = 1'b0;
        viterbi_enable = 1'b0;
        input_data = 16'h0000;

        select_vectors[0] = 16'h0000; select_states[0] = 2'b00; select_outputs[0] = 8'h00;
        select_vectors[1] = 16'h0006; select_states[1] = 2'b01; select_outputs[1] = 8'h02;
        select_vectors[2] = 16'h0003; select_states[2] = 2'b10; select_outputs[2] = 8'h01;
        select_vectors[3] = 16'h0005; select_states[3] = 2'b11; select_outputs[3] = 8'h03;
        select_vectors[4] = 16'h0001; select_states[4] = 2'b00; select_outputs[4] = 8'h00;
        select_vectors[5] = 16'h000C; select_states[5] = 2'b01; select_outputs[5] = 8'h02;
        select_vectors[6] = 16'h0011; select_states[6] = 2'b00; select_outputs[6] = 8'h00;
        select_vectors[7] = 16'h001F; select_states[7] = 2'b00; select_outputs[7] = 8'h04;
        select_vectors[8] = 16'h0012; select_states[8] = 2'b00; select_outputs[8] = 8'h00;
        select_vectors[9] = 16'h001C; select_states[9] = 2'b01; select_outputs[9] = 8'h02;
        select_vectors[10] = 16'h0014; select_states[10] = 2'b00; select_outputs[10] = 8'h00;
        select_vectors[11] = 16'h0114; select_states[11] = 2'b00; select_outputs[11] = 8'h00;
        select_vectors[12] = 16'h4501; select_states[12] = 2'b00; select_outputs[12] = 8'h00;
        select_metrics[0] = 0; select_metrics[1] = 1; select_metrics[2] = 0;
        select_metrics[3] = 1; select_metrics[4] = 1; select_metrics[5] = 1;
        select_metrics[6] = 2; select_metrics[7] = 2; select_metrics[8] = 2;
        select_metrics[9] = 2; select_metrics[10] = 2; select_metrics[11] = 3;
        select_metrics[12] = 4;

        clean_messages[0] = 8'h00; clean_frames[0] = 16'h0000;
        clean_messages[1] = 8'hFF; clean_frames[1] = 16'hDAAA;
        clean_messages[2] = 8'hAA; clean_frames[2] = 16'hE222;
        clean_messages[3] = 8'h55; clean_frames[3] = 16'h3888;
        clean_messages[4] = 8'h0F; clean_frames[4] = 16'h00DA;
        clean_messages[5] = 8'hF0; clean_frames[5] = 16'hDA70;
        clean_messages[6] = 8'h64; clean_frames[6] = 16'h35FB;
        clean_messages[7] = 8'hB2; clean_frames[7] = 16'hE17E;

        error_masks[0]  = 16'hC000; error_masks[1]  = 16'h0840;
        error_masks[2]  = 16'h0003; error_masks[3]  = 16'h8001;
        error_masks[4]  = 16'h0007; error_masks[5]  = 16'h8104;
        error_masks[6]  = 16'h0F00; error_masks[7]  = 16'h8421;
        error_masks[8]  = 16'h1F00; error_masks[9]  = 16'hA502;
        error_masks[10] = 16'h003F; error_masks[11] = 16'hA82A;
        error_masks[12] = 16'h007F; error_masks[13] = 16'h552A;
        error_masks[14] = 16'h00FF; error_masks[15] = 16'hAA55;
        error_masks[16] = 16'h01FF; error_masks[17] = 16'h03FF;
        error_masks[18] = 16'h07FF; error_masks[19] = 16'h0FFF;
        error_masks[20] = 16'h1FFF; error_masks[21] = 16'h3FFF;
        error_masks[22] = 16'h7FFF; error_masks[23] = 16'hFFFF;


        $readmemb("../data_file/input.txt", input_vectors);
        $readmemb("../data_file/output.txt", expected_outputs);

        repeat (2) @(negedge clk);
        rstn = 1'b1;


        for (i = 0; i < 13; i = i + 1) begin
            check_frame(select_vectors[i]);
            if ((reference_state !== select_states[i]) ||
                (reference_output !== select_outputs[i]) ||
                (reference_metric !== select_metrics[i])) begin
                error_count = error_count + 1;
                $display("LOI VECTOR SELECT S%0d: input=%h, state=%b/%b, output=%h/%h, PM=%0d/%0d", i+1, select_vectors[i], reference_state, select_states[i], reference_output, select_outputs[i], reference_metric, select_metrics[i]);
            end
        end


        reset_at_phase(0);
        reset_at_phase(1);
        reset_at_phase(2);
        reset_at_phase(3);
        reset_at_phase(4);
        reset_at_phase(5);


        check_busy_input(1);
        check_busy_input(9);
        check_busy_input(17);
        check_busy_input(18);
        check_frame_gap(19);
        check_frame_gap(20);
        check_frame_gap(25);
        check_frame_gap(29);


        check_invalid_state(3'b101, 0);
        check_invalid_state(3'b110, 0);
        check_invalid_state(3'b111, 0);
        check_invalid_state(3'b101, 1);
        check_invalid_state(3'b110, 1);
        check_invalid_state(3'b111, 1);
        check_invalid_state(3'b101, 2);
        check_invalid_state(3'b110, 2);
        check_invalid_state(3'b111, 2);


        for (i = 0; i < NUM_VECTORS; i = i + 1) begin
            calculate_reference(input_vectors[i]);
            if (reference_output !== expected_outputs[i]) begin
                error_count = error_count + 1;
                $display("LOI GOLDEN vector %0d: input=%h, expected_file=%h, reference=%h", i, input_vectors[i], expected_outputs[i], reference_output);
            end
            check_frame(input_vectors[i]);
        end


        for (i = 0; i < 256; i = i + 1) begin
            error_frame = encode_message(i[7:0]);
            check_frame(error_frame);
            if ((output_data !== i[7:0]) || (reference_metric !== 5'd0)) begin
                error_count = error_count + 1;
                $display("LOI TC-05: message=%h, frame=%h, output=%h, PM=%0d", i[7:0], error_frame, output_data, reference_metric);
            end
        end


        for (message_index = 0; message_index < 8; message_index = message_index + 1) begin
            check_frame(clean_frames[message_index]);
            if (output_data !== clean_messages[message_index]) begin
                error_count = error_count + 1;
                $display("LOI TC-06 sach: frame=%h", clean_frames[message_index]);
            end


            for (bit_a = 0; bit_a < 16; bit_a = bit_a + 1) begin
                error_frame = clean_frames[message_index] ^ (16'h8000 >> bit_a);
                check_frame(error_frame);
                if ((bit_a <= 13) && (output_data !== clean_messages[message_index])) begin
                    error_count = error_count + 1;
                    $display("LOI TC-06 loi don: msg=%h vi_tri_MSB=%0d output=%h", clean_messages[message_index], bit_a, output_data);
                end
            end
        end


        for (message_index = 0; message_index < 8; message_index = message_index + 1) begin
            for (bit_a = 0; bit_a < 16; bit_a = bit_a + 1) begin
                for (bit_b = bit_a + 1; bit_b < 16; bit_b = bit_b + 1) begin
                    error_mask = (16'h0001 << bit_a) | (16'h0001 << bit_b);
                    error_frame = clean_frames[message_index] ^ error_mask;
                    check_frame(error_frame);
                end
            end


            for (mask_index = 0; mask_index < 24; mask_index = mask_index + 1) begin
                error_frame = clean_frames[message_index] ^ error_masks[mask_index];
                check_frame(error_frame);
            end
        end


        check_frame(16'hE93E);


        if (RUN_EXHAUSTIVE != 0) begin
            for (i = 0; i <= 65535; i = i + 1) begin
                check_frame(i[15:0]);
            end
            for (i = 65535; i >= 0; i = i - 1) begin
                check_frame(i[15:0]);
            end
        end

        if (error_count > 0) begin
            $display("TONG SO LOI tb_viterbi_top = %0d", error_count);
        end
        $finish;
    end

endmodule
