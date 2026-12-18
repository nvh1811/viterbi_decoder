// Khối ctrl: FSM 3 trạng thái (IDLE, RUN, DONE) + phục hồi mã lỗi 2'b11 và bộ đếm 7 bước RUN
module ctrl (
    input  wire clk,               // xung clock hệ thống (cạnh lên)
    input  wire rstn,              // reset bất đồng bộ mức thấp
    input  wire viterbi_enable,    // yêu cầu bắt đầu giải mã khung mới
    output wire in_buf_load_flag,  // cho phép in_buf chốt input_data[13:0]
    output wire met_upd_init_flag, // khởi tạo PM bước 0 từ input_data[15:14]
    output wire met_upd_en,        // cho phép in_buf dịch, met_upd cập nhật PM, sur_mem đổi thanh ghi
    output wire trb_out_flag,      // cho phép trb chốt kết quả 8-bit ra output_data
    output reg  output_done        // xung báo hoàn thành (mức 1 trong đúng 1 chu kỳ sau DONE)
);
    // 3 trạng thái hợp lệ (mã thừa 2'b11 tự phục hồi về IDLE)
    localparam IDLE = 2'b00;
    localparam RUN  = 2'b01;
    localparam DONE = 2'b10;

    reg [1:0] cur_st;
    reg [1:0] nxt_st;
    reg [2:0] step_cnt;            // đếm 7 chu kỳ RUN (0..6) cho các cặp bit bước 1..7

    // Mạch tổ hợp xác định trạng thái kế tiếp (DONE và mã thừa 2'b11 đều về IDLE)
    always @(*) begin
        case (cur_st)
            IDLE:    nxt_st = viterbi_enable ? RUN : IDLE;
            RUN:     nxt_st = (step_cnt == 3'd6) ? DONE : RUN;
            default: nxt_st = IDLE;
        endcase
    end

    // Mạch tuần tự cập nhật FSM, bộ đếm bước và cờ output_done
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            cur_st      <= IDLE;
            step_cnt    <= 3'd0;
            output_done <= 1'b0;
        end else begin
            cur_st      <= nxt_st;
            output_done <= (cur_st == DONE);
            if (cur_st == RUN) begin
                step_cnt <= step_cnt + 3'd1;
            end else begin
                step_cnt <= 3'd0;
            end
        end
    end

    // Phát tín hiệu điều khiển các khối datapath theo trạng thái hiện tại
    wire start_flag = rstn && (cur_st == IDLE) && viterbi_enable;

    assign in_buf_load_flag  = start_flag;
    assign met_upd_init_flag = start_flag;
    assign met_upd_en        = (cur_st == RUN);
    assign trb_out_flag      = (cur_st == DONE);

endmodule
