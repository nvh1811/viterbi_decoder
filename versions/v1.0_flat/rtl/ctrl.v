// Khối ctrl: FSM 5 trạng thái điều khiển luồng giải mã (8 FORWARD + 1 SELECT + 8 TRACEBACK + 1 DONE)
module ctrl (
    input  wire       clk,                      // xung clock hệ thống
    input  wire       rstn,                     // reset bất đồng bộ mức thấp
    input  wire       viterbi_enable,           // yêu cầu bắt đầu giải mã khung mới
    output wire       in_buf_load_flag,         // cho phép in_buf chốt khung 16-bit
    output wire       met_upd_init_flag,        // đặt PM ban đầu (0,31,31,31)
    output wire       met_upd_en,               // bật cập nhật PM ở pha FORWARD
    output wire       sur_mem_we,               // bật ghi sur_mem ở pha FORWARD
    output wire       trb_sel_flag,             // bật chọn state nhỏ nhất ở pha SELECT
    output wire       trb_tb_en,                // bật truy vết lùi ở pha TRACEBACK
    output wire       trb_out_flag,             // chốt output_data ở pha DONE
    output reg  [2:0] in_buf_sur_mem_fwd_cnt,   // bộ đếm tiến 0..7 cho FORWARD
    output reg  [2:0] sur_mem_trb_tb_cnt,       // bộ đếm lùi 7..0 cho TRACEBACK
    output reg        output_done               // xung báo hoàn thành (1 chu kỳ sau DONE)
);
    // 5 trạng thái hợp lệ (mã lỗi 101..111 tự phục hồi về IDLE)
    localparam IDLE       = 3'b000;
    localparam FORWARD    = 3'b001;
    localparam SELECT     = 3'b010;
    localparam TRACEBACK  = 3'b011;
    localparam DONE       = 3'b100;

    reg [2:0] cur_st;
    reg [2:0] nxt_st;

    // Mạch tổ hợp xác định trạng thái kế tiếp của FSM
    always @(*) begin
        case (cur_st)
            IDLE:      nxt_st = viterbi_enable                   ? FORWARD   : IDLE;
            FORWARD:   nxt_st = (in_buf_sur_mem_fwd_cnt == 3'd7) ? SELECT    : FORWARD;
            SELECT:    nxt_st = TRACEBACK;
            TRACEBACK: nxt_st = (sur_mem_trb_tb_cnt == 3'd0)     ? DONE      : TRACEBACK;
            DONE:      nxt_st = IDLE;
            default:   nxt_st = IDLE;
        endcase
    end

    // Mạch tuần tự cập nhật FSM, hai bộ đếm và cờ output_done
    always@(posedge clk or negedge rstn) begin
        if(!rstn) begin
            in_buf_sur_mem_fwd_cnt <= 3'd0;
            sur_mem_trb_tb_cnt     <= 3'd0;
            output_done            <= 1'b0;
            cur_st                 <= IDLE;
        end else begin
            cur_st <= nxt_st;

            case (cur_st)
                IDLE: begin
                    output_done            <= 1'b0;
                    in_buf_sur_mem_fwd_cnt <= viterbi_enable ? 3'd0 : in_buf_sur_mem_fwd_cnt;
                end

                FORWARD: begin
                    output_done            <= 1'b0;
                    in_buf_sur_mem_fwd_cnt <= (in_buf_sur_mem_fwd_cnt == 3'd7) ? in_buf_sur_mem_fwd_cnt : (in_buf_sur_mem_fwd_cnt + 1'b1);
                end

                SELECT: begin
                    output_done        <= 1'b0;
                    sur_mem_trb_tb_cnt <= 3'd7;
                end

                TRACEBACK: begin
                    output_done        <= 1'b0;
                    sur_mem_trb_tb_cnt <= (sur_mem_trb_tb_cnt == 3'd0) ? sur_mem_trb_tb_cnt : (sur_mem_trb_tb_cnt - 1'b1);
                end

                DONE: begin
                    output_done <= 1'b1;
                end

                // Gặp mã FSM không hợp lệ thì xóa bộ đếm & cờ về mặc định
                default: begin
                    in_buf_sur_mem_fwd_cnt <= 3'd0;
                    sur_mem_trb_tb_cnt     <= 3'd0;
                    output_done            <= 1'b0;
                end
            endcase
        end
    end     

    // Phát 7 tín hiệu enable điều khiển các khối datapath theo pha hiện tại
    assign in_buf_load_flag  = rstn && (cur_st == IDLE)      && viterbi_enable;
    assign met_upd_init_flag = rstn && (cur_st == IDLE)      && viterbi_enable;
    assign met_upd_en        = (cur_st == FORWARD);
    assign sur_mem_we        = (cur_st == FORWARD);
    assign trb_sel_flag      = (cur_st == SELECT);
    assign trb_tb_en         = (cur_st == TRACEBACK);
    assign trb_out_flag      = (cur_st == DONE);     

endmodule
