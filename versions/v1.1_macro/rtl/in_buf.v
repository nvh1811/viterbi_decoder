// Khối đệm đầu vào (in_buf): chốt khung 16-bit và dịch trái 2-bit mỗi chu kỳ FORWARD
module in_buf (
    input  wire        clk,             // xung clock hệ thống
    input  wire        rstn,            // reset bất đồng bộ mức thấp
    input  wire        ctrl_load_flag,  // cờ cho phép chốt khung mới từ ctrl
    input  wire [15:0] input_data,      // khung dữ liệu 16-bit đầu vào
    input  wire        ctrl_shift_en,   // cờ cho phép dịch trái 2-bit ở pha FORWARD
    output wire [1:0]  met_upd_rx       // cặp 2-bit hiện tại gửi sang met_upd
);
    reg [15:0] frm_reg;                 // thanh ghi dịch giữ khung 16-bit đang xử lý

    // Ưu tiên: reset về 0 > chốt khung mới > dịch trái 2-bit > giữ nguyên
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            frm_reg <= 16'b0;
        end else if (ctrl_load_flag) begin
            frm_reg <= input_data;
        end else if (ctrl_shift_en) begin
            frm_reg <= {frm_reg[13:0], 2'b00};
        end else begin
            frm_reg <= frm_reg;
        end
    end

    // Xuất trực tiếp 2 bit cao nhất từ thanh ghi (bỏ MUX 8:1 để cắt critical path)
    assign met_upd_rx = frm_reg[15:14];

endmodule
