// Khối bmc: tính khoảng cách Hamming giữa cặp 2-bit nhận và 4 nhánh chuẩn (00, 01, 10, 11)
module bmc (
    input  wire [1:0] in_buf_rx,        // cặp 2-bit nhận từ in_buf
    output wire [1:0] acs_bm00,         // branch metric so với 00
    output wire [1:0] acs_bm01,         // branch metric so với 01
    output wire [1:0] acs_bm10,         // branch metric so với 10
    output wire [1:0] acs_bm11          // branch metric so với 11
);
    wire diff = in_buf_rx[1] ^ in_buf_rx[0];
    wire same = ~diff;

    assign acs_bm00 = { in_buf_rx[1] &  in_buf_rx[0], diff};
    assign acs_bm01 = { in_buf_rx[1] & ~in_buf_rx[0], same};
    assign acs_bm10 = {~in_buf_rx[1] &  in_buf_rx[0], same};
    assign acs_bm11 = {~in_buf_rx[1] & ~in_buf_rx[0], diff};
endmodule

// Khối acs (Add-Compare-Select): cộng 3-bit không tràn (tổng <= 7 trên cả 65.536 đầu vào), chọn nhánh nhỏ hơn
module acs (
    input  wire [2:0] met_upd_pm_a,     // PM 3-bit của nhánh cha A (0..5)
    input  wire [2:0] met_upd_pm_b,     // PM 3-bit của nhánh cha B (0..5)
    input  wire [1:0] bmc_bm_a,         // BM 2-bit của nhánh A (0..2)
    input  wire [1:0] bmc_bm_b,         // BM 2-bit của nhánh B (0..2)
    output wire [2:0] met_upd_nxt_pm,   // PM 3-bit nhỏ hơn sau khi chọn
    output wire       met_upd_dec       // bit quyết định: 0 chọn A (ưu tiên khi hòa), 1 chọn B
);
    // Do PM bước 0 khởi tạo (bm00, 5, bm11, 5), mọi phép cộng PM + BM ở các bước 1..7 luôn <= 7
    wire [2:0] sum_a = met_upd_pm_a + {1'b0, bmc_bm_a};
    wire [2:0] sum_b = met_upd_pm_b + {1'b0, bmc_bm_b};

    assign met_upd_dec    = (sum_a > sum_b);
    assign met_upd_nxt_pm = met_upd_dec ? sum_b : sum_a;
endmodule

// Khối met_upd: gồm 1 bmc + 4 acs 3-bit + 4 thanh ghi Path Metric 3-bit (12 FF)
module met_upd (
    input  wire        clk,             // xung clock hệ thống (cạnh lên)
    input  wire        ctrl_init_flag,  // khởi tạo PM bước 0 trực tiếp từ init_rx (input_data[15:14])
    input  wire        ctrl_en,         // cho phép cập nhật PM ở pha RUN
    input  wire [1:0]  init_rx,         // cặp 2-bit đầu tiên input_data[15:14] cho bước 0
    input  wire [1:0]  in_buf_rx,       // cặp 2-bit hiện tại từ in_buf cho bước 1..7
    output wire [11:0] trb_pm,          // bus 12-bit gom 4 PM 3-bit {pm11, pm10, pm01, pm00}
    output wire [3:0]  sur_mem_dec      // 4 bit quyết định gửi sang khối sur_mem
);
    wire [1:0] acs_bm00;
    wire [1:0] acs_bm01;
    wire [1:0] acs_bm10;
    wire [1:0] acs_bm11;

    wire [2:0] nxt_pm00;
    wire [2:0] nxt_pm01;
    wire [2:0] nxt_pm10;
    wire [2:0] nxt_pm11;

    // 4 thanh ghi PM 3-bit (không cần reset bất đồng bộ vì luôn nạp bởi ctrl_init_flag trước khi RUN)
    reg [2:0] pm00;
    reg [2:0] pm01;
    reg [2:0] pm10;
    reg [2:0] pm11;

    // Tính nhanh BM00 và BM11 của bước 0 (xuất phát từ state 00: chỉ nhánh 00/00 và 00/11 hợp lệ)
    wire       init_diff = init_rx[1] ^ init_rx[0];
    wire [1:0] init_bm00 = { init_rx[1] &  init_rx[0], init_diff};
    wire [1:0] init_bm11 = {~init_rx[1] & ~init_rx[0], init_diff};

    // Tính 4 branch metric cho các bước 1..7
    bmc u_bmc (
        .in_buf_rx (in_buf_rx),
        .acs_bm00  (acs_bm00),
        .acs_bm01  (acs_bm01),
        .acs_bm10  (acs_bm10),
        .acs_bm11  (acs_bm11)
    );

    // 4 khối ACS 3-bit theo lưới trellis (g1 = 111, g2 = 101)
    acs acs_00 (
        .met_upd_pm_a   (pm00),
        .met_upd_pm_b   (pm01),
        .bmc_bm_a       (acs_bm00),
        .bmc_bm_b       (acs_bm11),
        .met_upd_nxt_pm (nxt_pm00),
        .met_upd_dec    (sur_mem_dec[0])
    );

    acs acs_01 (
        .met_upd_pm_a   (pm10),
        .met_upd_pm_b   (pm11),
        .bmc_bm_a       (acs_bm10),
        .bmc_bm_b       (acs_bm01),
        .met_upd_nxt_pm (nxt_pm01),
        .met_upd_dec    (sur_mem_dec[1])
    );

    acs acs_10 (
        .met_upd_pm_a   (pm00),
        .met_upd_pm_b   (pm01),
        .bmc_bm_a       (acs_bm11),
        .bmc_bm_b       (acs_bm00),
        .met_upd_nxt_pm (nxt_pm10),
        .met_upd_dec    (sur_mem_dec[2])
    );

    acs acs_11 (
        .met_upd_pm_a   (pm10),
        .met_upd_pm_b   (pm11),
        .bmc_bm_a       (acs_bm01),
        .bmc_bm_b       (acs_bm10),
        .met_upd_nxt_pm (nxt_pm11),
        .met_upd_dec    (sur_mem_dec[3])
    );

    // Cập nhật đồng thời 4 thanh ghi PM: bước 0 nạp (bm00, 5, bm11, 5); bước 1..7 chốt nxt_pm
    always @(posedge clk) begin
        if (ctrl_init_flag) begin
            pm00 <= {1'b0, init_bm00};
            pm01 <= 3'd5;
            pm10 <= {1'b0, init_bm11};
            pm11 <= 3'd5;
        end else if (ctrl_en) begin
            pm00 <= nxt_pm00;
            pm01 <= nxt_pm01;
            pm10 <= nxt_pm10;
            pm11 <= nxt_pm11;
        end
    end

    assign trb_pm = {pm11, pm10, pm01, pm00};

endmodule
