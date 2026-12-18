`timescale 1ns/1ps

module tb_sur_mem;
    reg         clk;
    reg         ctrl_en;
    reg  [3:0]  met_upd_dec;
    wire [23:0] trb_hist;

    integer total_cnt;
    integer pass_cnt;
    integer err_cnt;
    integer step;

    reg [5:0] ref_h00, ref_h01, ref_h10, ref_h11;
    reg [5:0] nxt_h00, nxt_h01, nxt_h10, nxt_h11;
    reg [3:0] dec_seq [0:7];

    sur_mem dut (
        .clk         (clk),
        .ctrl_en     (ctrl_en),
        .met_upd_dec (met_upd_dec),
        .trb_hist    (trb_hist)
    );

    initial clk = 1'b0;
    always #2.5 clk = ~clk;

    task check_hist;
        input [23:0]  exp_hist;
        input [639:0] msg;
        begin
            total_cnt = total_cnt + 1;
            if (trb_hist !== exp_hist) begin
                $display("[FAIL] %0s | exp=0x%06h got=0x%06h", msg, exp_hist, trb_hist);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] %0s | trb_hist=0x%06h", msg, trb_hist);
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_sur_mem (Register-Exchange 4 x 6-bit) ===");
        total_cnt   = 0;
        pass_cnt    = 0;
        err_cnt     = 0;
        ctrl_en     = 1'b0;
        met_upd_dec = 4'b0000;

        // 8 vector dec bao phu ca dec[i]=0 va dec[i]=1 cho ca 4 trang thai
        dec_seq[0] = 4'b0000;
        dec_seq[1] = 4'b1111;
        dec_seq[2] = 4'b1010;
        dec_seq[3] = 4'b0101;
        dec_seq[4] = 4'b1100;
        dec_seq[5] = 4'b0011;
        dec_seq[6] = 4'b0110;
        dec_seq[7] = 4'b1001;

        ref_h00 = 6'd0; ref_h01 = 6'd0; ref_h10 = 6'd0; ref_h11 = 6'd0;

        // 1. Chay 6 chu ky dau de day het gia tri X ban dau ra khoi 4 thanh ghi 6-bit
        for (step = 0; step < 6; step = step + 1) begin
            @(negedge clk);
            ctrl_en     = 1'b1;
            met_upd_dec = dec_seq[step];
            @(posedge clk);
            #1;
            nxt_h00 = {met_upd_dec[0] ? ref_h01[4:0] : ref_h00[4:0], met_upd_dec[0]};
            nxt_h01 = {met_upd_dec[1] ? ref_h11[4:0] : ref_h10[4:0], met_upd_dec[1]};
            nxt_h10 = {met_upd_dec[2] ? ref_h01[4:0] : ref_h00[4:0], met_upd_dec[2]};
            nxt_h11 = {met_upd_dec[3] ? ref_h11[4:0] : ref_h10[4:0], met_upd_dec[3]};
            ref_h00 = nxt_h00; ref_h01 = nxt_h01; ref_h10 = nxt_h10; ref_h11 = nxt_h11;
        end
        check_hist({ref_h11, ref_h10, ref_h01, ref_h00}, "Sau 6 buoc dich dau: khong con X, khop ref");

        // 2. Kiem tra Hold khi ctrl_en = 0
        @(negedge clk);
        ctrl_en     = 1'b0;
        met_upd_dec = 4'b1111;
        @(posedge clk);
        #1;
        check_hist({ref_h11, ref_h10, ref_h01, ref_h00}, "Hold khi ctrl_en=0: giu nguyen trb_hist");

        // 3. Chay them 2 buoc nua va kiem tra tung buoc
        for (step = 6; step < 8; step = step + 1) begin
            @(negedge clk);
            ctrl_en     = 1'b1;
            met_upd_dec = dec_seq[step];
            @(posedge clk);
            #1;
            nxt_h00 = {met_upd_dec[0] ? ref_h01[4:0] : ref_h00[4:0], met_upd_dec[0]};
            nxt_h01 = {met_upd_dec[1] ? ref_h11[4:0] : ref_h10[4:0], met_upd_dec[1]};
            nxt_h10 = {met_upd_dec[2] ? ref_h01[4:0] : ref_h00[4:0], met_upd_dec[2]};
            nxt_h11 = {met_upd_dec[3] ? ref_h11[4:0] : ref_h10[4:0], met_upd_dec[3]};
            ref_h00 = nxt_h00; ref_h01 = nxt_h01; ref_h10 = nxt_h10; ref_h11 = nxt_h11;
            check_hist({ref_h11, ref_h10, ref_h01, ref_h00}, "Trao doi thanh ghi dung theo dec[3:0]");
        end

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_sur_mem | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, err_cnt, $realtime);
        if (err_cnt == 0)
            $display("=== KET QUA tb_sur_mem: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_sur_mem: FAIL (%0d loi) ===", err_cnt);
        $finish;
    end
endmodule
