// Khối trb (Traceback): chọn state PM nhỏ nhất, truy vết 8 bước và xuất bản tin 8-bit
module trb (
    input  wire        clk,             // xung clock hệ thống
    input  wire        rstn,            // reset bất đồng bộ mức thấp
    input  wire [19:0] met_upd_pm,      // bus 4 PM từ met_upd
    input  wire [3:0]  sur_mem_word,    // 4 bit quyết định đọc từ sur_mem
    input  wire [2:0]  ctrl_tb_cnt,     // bộ đếm lùi 7..0 từ ctrl
    input  wire        ctrl_sel_flag,   // cờ pha SELECT (chọn state bắt đầu)
    input  wire        ctrl_tb_en,      // cờ pha TRACEBACK (lùi từng bước)
    input  wire        ctrl_out_flag,   // cờ pha DONE (chốt kết quả ra output_data)
    output reg  [7:0]  output_data      // bản tin 8-bit đã giải mã
);
    // Tách bus 20-bit thành 4 giá trị PM 5-bit
    wire [4:0] pm00 = met_upd_pm[4:0];
    wire [4:0] pm01 = met_upd_pm[9:5];
    wire [4:0] pm10 = met_upd_pm[14:10];
    wire [4:0] pm11 = met_upd_pm[19:15];

    wire [1:0] min_st;                  // state có PM nhỏ nhất ở pha SELECT

    wire       dec;                     // bit quyết định ứng với tb_st hiện tại
    wire [1:0] prev_st;                 // state cha trước đó trên trellis

    reg [1:0] tb_st;                    // state đang xét trong quá trình truy vết
    reg [7:0] work_reg;                 // thanh ghi gom dần 8 bit giải mã

    // Tìm PM nhỏ nhất bằng cây so sánh 2 tầng; hòa ưu tiên 00 -> 01 -> 10 -> 11
    wire       sel_01 = (pm00 <= pm01);
    wire [4:0] min_01 = sel_01 ? pm00 : pm01;
    wire       sel_23 = (pm10 <= pm11);
    wire [4:0] min_23 = sel_23 ? pm10 : pm11;
    wire       sel_hi = (min_01 <= min_23);
    assign min_st     = sel_hi ? {1'b0, ~sel_01} : {1'b1, ~sel_23};

    // Chọn bit quyết định tương ứng với tb_st và tính state trước đó
    assign dec =        (tb_st == 2'b00) ? sur_mem_word[0] :
                        (tb_st == 2'b01) ? sur_mem_word[1] :
                        (tb_st == 2'b10) ? sur_mem_word[2] : sur_mem_word[3];

    assign prev_st = {tb_st[0], dec};

    // Cập nhật thanh ghi: reset -> SELECT chọn min_st -> TRACEBACK lùi & ghi bit -> DONE xuất output
    always@(posedge clk or negedge rstn) begin
        if(!rstn) begin
            tb_st       <= 2'b00;
            work_reg    <= 8'd0;
            output_data <= 8'd0;
        end else if(ctrl_sel_flag) begin
            tb_st       <= min_st;
            work_reg    <= 8'd0;
            output_data <= output_data;
        end else if(ctrl_tb_en) begin
            tb_st                        <= prev_st;
            work_reg[3'd7 - ctrl_tb_cnt] <= tb_st[1];
            output_data                  <= output_data;
        end else if(ctrl_out_flag) begin
            tb_st       <= tb_st;
            work_reg    <= work_reg;
            output_data <= work_reg;
        end else begin
            tb_st       <= tb_st;
            work_reg    <= work_reg;
            output_data <= output_data;
        end
    end

endmodule
