// Khối in_buf: thanh ghi dịch 14-bit lưu input_data[13:0] (cặp 1..7), dịch trái 2-bit mỗi chu kỳ RUN
module in_buf (
    input  wire        clk,             // xung clock hệ thống (cạnh lên)
    input  wire        ctrl_load_flag,  // cờ cho phép chốt 14-bit còn lại của khung mới
    input  wire        ctrl_shift_en,   // cờ cho phép dịch trái 2-bit ở pha RUN
    input  wire [13:0] input_data,      // 7 cặp bit input_data[13:0] (cặp [15:14] xử lý ngay ở bước 0)
    output wire [1:0]  met_upd_rx       // cặp 2-bit hiện tại xuất trực tiếp sang met_upd
);
    // Không dùng reset bất đồng bộ (dùng DFFX1 nhỏ hơn) vì luôn được nạp đủ 14-bit trước khi RUN
    reg [13:0] frm_reg;

    always @(posedge clk) begin
        if (ctrl_load_flag) begin
            frm_reg <= input_data;
        end else if (ctrl_shift_en) begin
            frm_reg <= {frm_reg[11:0], 2'b00};
        end
    end

    // Xuất trực tiếp 2 bit cao nhất (không qua MUX 8:1 để tối ưu critical path)
    assign met_upd_rx = frm_reg[13:12];

endmodule
