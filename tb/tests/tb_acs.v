`timescale 1ns/1ps

module tb_acs;
    reg  [2:0] met_upd_pm_a;
    reg  [2:0] met_upd_pm_b;
    reg  [1:0] bmc_bm_a;
    reg  [1:0] bmc_bm_b;
    wire [2:0] met_upd_nxt_pm;
    wire       met_upd_dec;

    integer pa, pb, ba, bb;
    integer sa, sb;
    reg [2:0] exp_pm;
    reg       exp_dec;
    integer   total_cnt;
    integer   pass_cnt;
    integer   err_cnt;

    acs dut (
        .met_upd_pm_a   (met_upd_pm_a),
        .met_upd_pm_b   (met_upd_pm_b),
        .bmc_bm_a       (bmc_bm_a),
        .bmc_bm_b       (bmc_bm_b),
        .met_upd_nxt_pm (met_upd_nxt_pm),
        .met_upd_dec    (met_upd_dec)
    );

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_acs (Vet can 324 to hop PM 0..5 x BM 0..2) ===");
        total_cnt = 0;
        pass_cnt  = 0;
        err_cnt   = 0;

        // Vet can toan bo mien hop le: pm_a, pm_b in [0..5], bm_a, bm_b in [0..2] -> sum <= 7
        for (pa = 0; pa <= 5; pa = pa + 1) begin
            for (pb = 0; pb <= 5; pb = pb + 1) begin
                for (ba = 0; ba <= 2; ba = ba + 1) begin
                    for (bb = 0; bb <= 2; bb = bb + 1) begin
                        met_upd_pm_a = pa[2:0];
                        met_upd_pm_b = pb[2:0];
                        bmc_bm_a     = ba[1:0];
                        bmc_bm_b     = bb[1:0];
                        #1;

                        sa      = pa + ba;
                        sb      = pb + bb;
                        exp_dec = (sa > sb) ? 1'b1 : 1'b0;
                        exp_pm  = exp_dec ? sb[2:0] : sa[2:0];

                        total_cnt = total_cnt + 1;
                        if (met_upd_nxt_pm !== exp_pm || met_upd_dec !== exp_dec) begin
                            if (err_cnt < 10) begin
                                $display("[FAIL] pa=%0d ba=%0d pb=%0d bb=%0d | exp(pm=%0d,dec=%b) got(pm=%0d,dec=%b)",
                                         pa, ba, pb, bb, exp_pm, exp_dec, met_upd_nxt_pm, met_upd_dec);
                            end
                            err_cnt = err_cnt + 1;
                        end else begin
                            pass_cnt = pass_cnt + 1;
                        end
                    end
                end
            end
        end

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_acs | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, err_cnt, $realtime);
        if (err_cnt == 0)
            $display("=== KET QUA tb_acs: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_acs: FAIL (%0d loi) ===", err_cnt);
        $finish;
    end
endmodule
