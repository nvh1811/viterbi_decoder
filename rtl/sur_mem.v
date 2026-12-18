// Khối sur_mem: bộ nhớ survivor kiến trúc Register-Exchange 4 x 6-bit (24 FF, không cần reset)
// Với K=3, 2 bit mới nhất luôn nằm sẵn trong chỉ số trạng thái {s1, s0}, nên chỉ cần lưu 6 bit cũ hơn.
module sur_mem (
    input  wire        clk,          // xung clock hệ thống (cạnh lên)
    input  wire        ctrl_en,      // cho phép dịch-trao đổi thanh ghi ở pha RUN (7 bước)
    input  wire [3:0]  met_upd_dec,  // 4 bit quyết định từ 4 khối ACS {dec11, dec10, dec01, dec00}
    output wire [23:0] trb_hist      // bus 24-bit gom 4 lịch sử 6-bit {hist11, hist10, hist01, hist00}
);
    reg [5:0] hist00;
    reg [5:0] hist01;
    reg [5:0] hist10;
    reg [5:0] hist11;

    // Qua 7 bước dịch ở pha RUN, toàn bộ 6 bit lịch sử {u1..u6} được làm mới hoàn toàn
    always @(posedge clk) begin
        if (ctrl_en) begin
            hist00 <= {met_upd_dec[0] ? hist01[4:0] : hist00[4:0], met_upd_dec[0]};
            hist01 <= {met_upd_dec[1] ? hist11[4:0] : hist10[4:0], met_upd_dec[1]};
            hist10 <= {met_upd_dec[2] ? hist01[4:0] : hist00[4:0], met_upd_dec[2]};
            hist11 <= {met_upd_dec[3] ? hist11[4:0] : hist10[4:0], met_upd_dec[3]};
        end
    end

    assign trb_hist = {hist11, hist10, hist01, hist00};

endmodule
