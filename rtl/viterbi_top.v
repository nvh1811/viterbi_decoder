// Module top viterbi_top: bộ giải mã Viterbi quyết định cứng (K=3, R=1/2, 16-bit -> 8-bit)
// Kiến trúc tối ưu PPA: Register-Exchange 6-bit + Path Metric 3-bit không tràn + nạp bước 0 trực tiếp
// Độ trễ: 8 chu kỳ clock (E0 -> E8), khoảng cách nhận khung tối thiểu: 9 chu kỳ (E0 -> E9)
module viterbi_top (
    input  wire        clk,             // xung clock hệ thống (cạnh lên)
    input  wire        rstn,            // reset bất đồng bộ mức thấp
    input  wire        viterbi_enable,  // kích hoạt giải mã khung mới (mức cao 1 chu kỳ khi IDLE)
    input  wire [15:0] input_data,      // khung dữ liệu 16-bit đầu vào
    output wire [7:0]  output_data,     // bản tin 8-bit đã giải mã
    output wire        output_done      // xung báo hoàn thành (1 chu kỳ sau DONE)
);
    // Tín hiệu điều khiển từ khối ctrl
    wire        in_buf_load_flag;
    wire        met_upd_init_flag;
    wire        met_upd_en;
    wire        trb_out_flag;

    // Bus dữ liệu nối giữa các khối datapath
    wire [1:0]  in_buf_rx;
    wire [11:0] trb_pm;
    wire [3:0]  sur_mem_dec;
    wire [23:0] trb_hist;

    // 1. Khối điều khiển FSM 3 trạng thái & bộ đếm 7 bước RUN
    ctrl u_ctrl (
        .clk               (clk),
        .rstn              (rstn),
        .viterbi_enable    (viterbi_enable),
        .in_buf_load_flag  (in_buf_load_flag),
        .met_upd_init_flag (met_upd_init_flag),
        .met_upd_en        (met_upd_en),
        .trb_out_flag      (trb_out_flag),
        .output_done       (output_done)
    );

    // 2. Khối đệm đầu vào chốt 14-bit input_data[13:0] và dịch trái 2-bit mỗi chu kỳ RUN
    in_buf u_in_buf (
        .clk            (clk),
        .ctrl_load_flag (in_buf_load_flag),
        .ctrl_shift_en  (met_upd_en),
        .input_data     (input_data[13:0]),
        .met_upd_rx     (in_buf_rx)
    );

    // 3. Khối tính khoảng cách và cập nhật 4 thanh ghi Path Metric 3-bit (1 bmc + 4 acs)
    met_upd u_met_upd (
        .clk            (clk),
        .ctrl_init_flag (met_upd_init_flag),
        .ctrl_en        (met_upd_en),
        .init_rx        (input_data[15:14]),
        .in_buf_rx      (in_buf_rx),
        .trb_pm         (trb_pm),
        .sur_mem_dec    (sur_mem_dec)
    );

    // 4. Bộ nhớ survivor kiến trúc Register-Exchange (4 x 6-bit)
    sur_mem u_sur_mem (
        .clk         (clk),
        .ctrl_en     (met_upd_en),
        .met_upd_dec (sur_mem_dec),
        .trb_hist    (trb_hist)
    );

    // 5. Khối chọn trạng thái PM nhỏ nhất, ghép 8-bit kết quả và chốt output_data
    trb u_trb (
        .clk           (clk),
        .rstn          (rstn),
        .met_upd_pm    (trb_pm),
        .sur_mem_hist  (trb_hist),
        .ctrl_out_flag (trb_out_flag),
        .output_data   (output_data)
    );

endmodule
