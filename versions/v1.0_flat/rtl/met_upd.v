// Khối bmc: tính khoảng cách Hamming giữa cặp bit nhận vào và 4 nhánh chuẩn (00, 01, 10, 11)
module bmc (
    input  wire [1:0] in_buf_rx,        // cặp 2-bit nhận từ in_buf
    output wire [1:0] acs_bm00,         // branch metric so với 00
    output wire [1:0] acs_bm01,         // branch metric so với 01
    output wire [1:0] acs_bm10,         // branch metric so với 10
    output wire [1:0] acs_bm11          // branch metric so với 11
);
    // XOR tìm số bit sai khác cho từng mẫu
    wire [1:0] e00 = in_buf_rx ^ 2'b00;
    wire [1:0] e01 = in_buf_rx ^ 2'b01;
    wire [1:0] e10 = in_buf_rx ^ 2'b10;
    wire [1:0] e11 = in_buf_rx ^ 2'b11;

    // Cộng 2 bit XOR ra khoảng cách Hamming (0..2)
    assign acs_bm00 = {1'b0, e00[1]} + {1'b0, e00[0]};
    assign acs_bm01 = {1'b0, e01[1]} + {1'b0, e01[0]};
    assign acs_bm10 = {1'b0, e10[1]} + {1'b0, e10[0]};
    assign acs_bm11 = {1'b0, e11[1]} + {1'b0, e11[0]};
endmodule

// Khối acs (Add-Compare-Select): cộng PM+BM, bão hòa tại 31 và chọn nhánh nhỏ hơn
module acs (
    input  wire [4:0] met_upd_pm_a,     // PM của nhánh cha A
    input  wire [4:0] met_upd_pm_b,     // PM của nhánh cha B
    input  wire [1:0] bmc_bm_a,         // BM của nhánh A
    input  wire [1:0] bmc_bm_b,         // BM của nhánh B
    output wire [4:0] met_upd_nxt_pm,   // PM nhỏ hơn sau khi chọn (bão hòa 31)
    output wire       met_upd_dec       // bit quyết định: 0 chọn A, 1 chọn B
);
    // Cộng 6-bit để tránh tràn khi tổng vượt quá 31
    wire [5:0] sum_a = {1'b0, met_upd_pm_a} + {4'b0000, bmc_bm_a};
    wire [5:0] sum_b = {1'b0, met_upd_pm_b} + {4'b0000, bmc_bm_b};

    // Bão hòa giá trị tổng ở mức tối đa 31 (tránh tràn 5-bit)
    wire [4:0] cand_a = (sum_a >= 6'd31) ? 5'd31 : sum_a[4:0];
    wire [4:0] cand_b = (sum_b >= 6'd31) ? 5'd31 : sum_b[4:0];

    // So sánh chọn nhánh nhỏ hơn; nếu hòa ưu tiên nhánh A (dec = 0)
    assign met_upd_dec    = cand_a > cand_b;
    assign met_upd_nxt_pm = met_upd_dec ? cand_b : cand_a;

endmodule

// Khối met_upd: gồm 1 bmc + 4 acs + 4 thanh ghi Path Metric 5-bit cho 4 state
module met_upd (
    input  wire        clk,             // xung clock hệ thống
    input  wire        rstn,            // reset bất đồng bộ mức thấp
    input  wire        ctrl_init_flag,  // cờ khởi tạo PM đầu khung (ưu tiên hơn ctrl_en)
    input  wire        ctrl_en,         // cho phép cập nhật PM ở pha FORWARD
    input  wire [1:0]  in_buf_rx,       // cặp 2-bit nhận vào ở bước hiện tại
    output wire [19:0] trb_pm,          // bus gom 4 PM {pm11, pm10, pm01, pm00} gửi sang trb
    output wire [3:0]  sur_mem_dec      // 4 bit quyết định lưu vào sur_mem
);
    wire [1:0] acs_bm00;
    wire [1:0] acs_bm01;
    wire [1:0] acs_bm10;
    wire [1:0] acs_bm11;

    wire [4:0] nxt_pm00;
    wire [4:0] nxt_pm01;
    wire [4:0] nxt_pm10;
    wire [4:0] nxt_pm11;

    reg [4:0] pm00;                     // PM của trạng thái 00
    reg [4:0] pm01;                     // PM của trạng thái 01
    reg [4:0] pm10;                     // PM của trạng thái 10
    reg [4:0] pm11;                     // PM của trạng thái 11

    // Tính 4 giá trị branch metric
    bmc u_bmc(  .in_buf_rx(in_buf_rx), 
                .acs_bm00(acs_bm00), 
                .acs_bm01(acs_bm01), 
                .acs_bm10(acs_bm10), 
                .acs_bm11(acs_bm11)
            );
    
    // 4 khối ACS nối theo sơ đồ lưới trellis (g1 = 111, g2 = 101)
    acs acs_00( .met_upd_pm_a(pm00),
                .met_upd_pm_b(pm01),
                .bmc_bm_a(acs_bm00),
                .bmc_bm_b(acs_bm11),
                .met_upd_nxt_pm(nxt_pm00),
                .met_upd_dec(sur_mem_dec[0])
            );

    acs acs_01( .met_upd_pm_a(pm10),
                .met_upd_pm_b(pm11),
                .bmc_bm_a(acs_bm10),
                .bmc_bm_b(acs_bm01),
                .met_upd_nxt_pm(nxt_pm01),
                .met_upd_dec(sur_mem_dec[1])
            );

    acs acs_10( .met_upd_pm_a(pm00),
                .met_upd_pm_b(pm01),
                .bmc_bm_a(acs_bm11),
                .bmc_bm_b(acs_bm00),
                .met_upd_nxt_pm(nxt_pm10),
                .met_upd_dec(sur_mem_dec[2])
            );

    acs acs_11( .met_upd_pm_a(pm10),
                .met_upd_pm_b(pm11),
                .bmc_bm_a(acs_bm01),
                .bmc_bm_b(acs_bm10),
                .met_upd_nxt_pm(nxt_pm11),
                .met_upd_dec(sur_mem_dec[3])
            );

    // Cập nhật 4 thanh ghi PM: reset -> tất cả 31; init -> (0,31,31,31); ctrl_en -> chốt nxt_pm
    always@(posedge clk or negedge rstn) begin
        if(!rstn) begin
            pm00 <= 5'd31;
            pm01 <= 5'd31;
            pm10 <= 5'd31;
            pm11 <= 5'd31;
        end else if(ctrl_init_flag) begin
            pm00 <= 5'd0;
            pm01 <= 5'd31;
            pm10 <= 5'd31;
            pm11 <= 5'd31;
        end else if(ctrl_en) begin
            pm00 <= nxt_pm00;
            pm01 <= nxt_pm01;
            pm10 <= nxt_pm10;
            pm11 <= nxt_pm11;
        end else begin
            pm00 <= pm00;
            pm01 <= pm01;
            pm10 <= pm10;
            pm11 <= pm11;
        end
    end

    assign trb_pm = {pm11, pm10, pm01, pm00};

endmodule
