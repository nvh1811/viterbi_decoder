// Khối sur_mem: bộ nhớ survivor 8x4-bit lưu bit quyết định (ghi đồng bộ, đọc tổ hợp)
module sur_mem (
    input  wire       clk,              // xung clock hệ thống
    input  wire       rstn,             // reset mức thấp (dùng để khóa ghi)
    input  wire       ctrl_we,          // cho phép ghi ở pha FORWARD
    input  wire [2:0] ctrl_fwd_cnt,     // địa chỉ hàng khi ghi (0..7)
    input  wire [3:0] met_upd_dec,      // 4 bit quyết định từ 4 khối ACS
    input  wire [2:0] ctrl_tb_cnt,      // địa chỉ hàng khi đọc ngược (7..0)
    output wire [3:0] trb_word          // 4 bit đọc ra đưa sang khối trb
);
    reg [3:0] sur_arr [0:7];            // mảng nhớ 8 hàng x 4 bit (32 flip-flop)

    // Ghi đồng bộ theo cạnh lên clock; khi rstn=0 thì khóa ghi và giữ nguyên dữ liệu
    always @(posedge clk) begin
        if (rstn) begin
            if (ctrl_we) begin
                sur_arr[ctrl_fwd_cnt] <= met_upd_dec;
            end
        end
    end

    // Đọc tổ hợp trực tiếp theo địa chỉ truy vết ctrl_tb_cnt
    assign trb_word = sur_arr[ctrl_tb_cnt];

endmodule
