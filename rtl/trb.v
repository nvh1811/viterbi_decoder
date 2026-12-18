// Khối trb: chọn trạng thái PM nhỏ nhất (ưu tiên 00->01->10->11), ghép 8-bit bản tin và chốt output_data
module trb (
    input  wire        clk,           // xung clock hệ thống (cạnh lên)
    input  wire        rstn,          // reset bất đồng bộ mức thấp
    input  wire [11:0] met_upd_pm,    // bus 4 PM 3-bit từ met_upd {pm11, pm10, pm01, pm00}
    input  wire [23:0] sur_mem_hist,  // bus 4 lịch sử 6-bit từ sur_mem {hist11, hist10, hist01, hist00}
    input  wire        ctrl_out_flag, // cờ pha DONE cho phép chốt kết quả ra output_data
    output reg  [7:0]  output_data    // bản tin 8-bit đã giải mã (giữ nguyên đến khung sau hoặc reset)
);
    // Tách bus 12-bit thành 4 giá trị PM 3-bit
    wire [2:0] pm00 = met_upd_pm[2:0];
    wire [2:0] pm01 = met_upd_pm[5:3];
    wire [2:0] pm10 = met_upd_pm[8:6];
    wire [2:0] pm11 = met_upd_pm[11:9];

    // Tách bus 24-bit thành 4 thanh ghi lịch sử 6-bit {u1..u6}
    wire [5:0] hist00 = sur_mem_hist[5:0];
    wire [5:0] hist01 = sur_mem_hist[11:6];
    wire [5:0] hist10 = sur_mem_hist[17:12];
    wire [5:0] hist11 = sur_mem_hist[23:18];

    // Cây so sánh 2 tầng 3-bit kết hợp chọn lịch sử song song để rút ngắn critical path
    wire       sel_01   = (pm00 <= pm01);
    wire [2:0] min_01   = sel_01 ? pm00   : pm01;
    wire [5:0] hist_01  = sel_01 ? hist00 : hist01;

    wire       sel_23   = (pm10 <= pm11);
    wire [2:0] min_23   = sel_23 ? pm10   : pm11;
    wire [5:0] hist_23  = sel_23 ? hist10 : hist11;

    wire       sel_hi   = (min_01 <= min_23);
    wire [1:0] min_st   = sel_hi ? {1'b0, ~sel_01} : {1'b1, ~sel_23};
    wire [5:0] win_hist = sel_hi ? hist_01 : hist_23;

    // Ghép đủ 8 bit bản tin: {u1..u6, u7=min_st[0], u8=min_st[1]} và chốt tại pha DONE
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            output_data <= 8'd0;
        end else if (ctrl_out_flag) begin
            output_data <= {win_hist, min_st[0], min_st[1]};
        end
    end

endmodule
