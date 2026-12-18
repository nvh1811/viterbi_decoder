// Khối đệm đầu vào (in_buf): chốt khung 16-bit và tách thành 8 cặp bit cho met_upd
module in_buf (
    input  wire        clk,             // xung clock hệ thống
    input  wire        rstn,            // reset bất đồng bộ mức thấp
    input  wire        ctrl_load_flag,  // cờ cho phép chốt khung mới từ ctrl
    input  wire [15:0] input_data,      // khung dữ liệu 16-bit đầu vào
    input  wire [2:0]  ctrl_fwd_cnt,    // bộ đếm 0..7 chọn cặp bit ở pha FORWARD
    output wire [1:0]  met_upd_rx       // cặp 2-bit tách ra gửi sang met_upd
);
    reg [15:0] frm_reg;                 // thanh ghi giữ khung 16-bit đang xử lý

    // Chốt input_data khi có cờ load, ưu tiên reset về 0
    always@(posedge clk or negedge rstn) begin
        if(!rstn) begin
            frm_reg <= 16'b0;
        end else if(ctrl_load_flag) begin
            frm_reg <= input_data;
        end else begin
            frm_reg <= frm_reg;
        end
    end

    // MUX 8:1 xuất từng cặp bit từ trái sang phải ([15:14] -> [1:0])
    assign met_upd_rx = (ctrl_fwd_cnt == 3'd0) ? frm_reg[15:14] :
                        (ctrl_fwd_cnt == 3'd1) ? frm_reg[13:12] :
                        (ctrl_fwd_cnt == 3'd2) ? frm_reg[11:10] :
                        (ctrl_fwd_cnt == 3'd3) ? frm_reg[9:8]   :
                        (ctrl_fwd_cnt == 3'd4) ? frm_reg[7:6]   :
                        (ctrl_fwd_cnt == 3'd5) ? frm_reg[5:4]   :
                        (ctrl_fwd_cnt == 3'd6) ? frm_reg[3:2]   : frm_reg[1:0];

endmodule
