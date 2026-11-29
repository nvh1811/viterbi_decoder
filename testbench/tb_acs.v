`timescale 1ns / 1ps

module tb_acs;

    reg [4:0] met_upd_pm_a;
    reg [4:0] met_upd_pm_b;
    reg [1:0] bmc_bm_a;
    reg [1:0] bmc_bm_b;
    wire [4:0] met_upd_nxt_pm;
    wire met_upd_dec;

    integer pa;
    integer pb;
    integer ba;
    integer bb;
    integer sum_a;
    integer sum_b;
    integer expected_pm;
    integer expected_dec;
    integer total_cnt;
    integer pass_cnt;
    integer error_count;

    acs dut (
        .met_upd_pm_a(met_upd_pm_a),
        .met_upd_pm_b(met_upd_pm_b),
        .bmc_bm_a(bmc_bm_a),
        .bmc_bm_b(bmc_bm_b),
        .met_upd_nxt_pm(met_upd_nxt_pm),
        .met_upd_dec(met_upd_dec)
    );

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_acs (VT-022 | Add-Compare-Select vet can 9216 to hop) ===");
        $display("[INFO] Pham vi vet can: pm_a=0..31, pm_b=0..31, bm_a=0..2, bm_b=0..2");
        total_cnt   = 0;
        pass_cnt    = 0;
        error_count = 0;

        for (pa = 0; pa <= 31; pa = pa + 1) begin
            for (pb = 0; pb <= 31; pb = pb + 1) begin
                for (ba = 0; ba <= 2; ba = ba + 1) begin
                    for (bb = 0; bb <= 2; bb = bb + 1) begin
                        met_upd_pm_a = pa;
                        met_upd_pm_b = pb;
                        bmc_bm_a = ba;
                        bmc_bm_b = bb;
                        #1;

                        sum_a = pa + ba;
                        sum_b = pb + bb;

                        if (sum_a >= 31)
                            sum_a = 31;
                        if (sum_b >= 31)
                            sum_b = 31;

                        if (sum_a > sum_b) begin
                            expected_pm = sum_b;
                            expected_dec = 1;
                        end
                        else begin
                            expected_pm = sum_a;
                            expected_dec = 0;
                        end

                        total_cnt = total_cnt + 1;
                        if ((met_upd_nxt_pm !== expected_pm[4:0]) || (met_upd_dec !== expected_dec[0])) begin
                            error_count = error_count + 1;
                            if (error_count <= 10) begin
                                $display("[FAIL] pm_a=%0d pm_b=%0d bm_a=%0d bm_b=%0d | exp=(pm=%0d, dec=%0d) got=(pm=%0d, dec=%b)",
                                         pa, pb, ba, bb, expected_pm, expected_dec, met_upd_nxt_pm, met_upd_dec);
                            end
                        end else begin
                            pass_cnt = pass_cnt + 1;
                        end
                    end
                end
            end
        end

        if (error_count == 0) begin
            $display("[PASS] Hoan thanh vet can %0d/%0d to hop (cong, bao hoa=31 & tie-breaking chinh xac)",
                     pass_cnt, total_cnt);
        end else if (error_count > 10) begin
            $display("[INFO] Da an bot %0d loi tiep theo de giu log gon", error_count - 10);
        end

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_acs | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, error_count, $realtime);
        if (error_count == 0)
            $display("=== KET QUA tb_acs: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_acs: FAIL (%0d loi) ===", error_count);

        $finish;
    end

endmodule
