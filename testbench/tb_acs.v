`timescale 1ns / 1ps

module tb_acs;

    reg  [4:0] met_upd_pm_a;
    reg  [4:0] met_upd_pm_b;
    reg  [1:0] bmc_bm_a;
    reg  [1:0] bmc_bm_b;
    wire [4:0] met_upd_nxt_pm;
    wire       met_upd_dec;

    integer error_count;
    integer pa, pb, ba, bb;
    integer sum_a, sum_b;
    integer expected_pm;
    integer expected_dec;

    acs dut (
        .met_upd_pm_a  (met_upd_pm_a),
        .met_upd_pm_b  (met_upd_pm_b),
        .bmc_bm_a      (bmc_bm_a),
        .bmc_bm_b      (bmc_bm_b),
        .met_upd_nxt_pm(met_upd_nxt_pm),
        .met_upd_dec   (met_upd_dec)
    );

    initial begin
        error_count = 0;
        
        met_upd_pm_a = 0;  met_upd_pm_b = 0;  bmc_bm_a = 0; bmc_bm_b = 0; #1;
        if ((met_upd_nxt_pm !== 0) || (met_upd_dec !== 0)) begin error_count = error_count + 1; $display("LOI ACS V01"); end

        met_upd_pm_a = 0;  met_upd_pm_b = 31; bmc_bm_a = 1; bmc_bm_b = 0; #1;
        if ((met_upd_nxt_pm !== 1) || (met_upd_dec !== 0)) begin error_count = error_count + 1; $display("LOI ACS V02"); end

        met_upd_pm_a = 31; met_upd_pm_b = 10; bmc_bm_a = 1; bmc_bm_b = 2; #1;
        if ((met_upd_nxt_pm !== 12) || (met_upd_dec !== 1)) begin error_count = error_count + 1; $display("LOI ACS V03"); end

        met_upd_pm_a = 4;  met_upd_pm_b = 3;  bmc_bm_a = 2; bmc_bm_b = 1; #1;
        if ((met_upd_nxt_pm !== 4) || (met_upd_dec !== 1)) begin error_count = error_count + 1; $display("LOI ACS V04"); end

        met_upd_pm_a = 5;  met_upd_pm_b = 4;  bmc_bm_a = 1; bmc_bm_b = 2; #1;
        if ((met_upd_nxt_pm !== 6) || (met_upd_dec !== 0)) begin error_count = error_count + 1; $display("LOI ACS V05"); end

        met_upd_pm_a = 4;  met_upd_pm_b = 4;  bmc_bm_a = 1; bmc_bm_b = 1; #1;
        if ((met_upd_nxt_pm !== 5) || (met_upd_dec !== 0)) begin error_count = error_count + 1; $display("LOI ACS V06"); end

        met_upd_pm_a = 29; met_upd_pm_b = 30; bmc_bm_a = 1; bmc_bm_b = 1; #1;
        if ((met_upd_nxt_pm !== 30) || (met_upd_dec !== 0)) begin error_count = error_count + 1; $display("LOI ACS V07"); end

        met_upd_pm_a = 30; met_upd_pm_b = 29; bmc_bm_a = 1; bmc_bm_b = 1; #1;
        if ((met_upd_nxt_pm !== 30) || (met_upd_dec !== 1)) begin error_count = error_count + 1; $display("LOI ACS V08"); end

        met_upd_pm_a = 30; met_upd_pm_b = 28; bmc_bm_a = 2; bmc_bm_b = 2; #1;
        if ((met_upd_nxt_pm !== 30) || (met_upd_dec !== 1)) begin error_count = error_count + 1; $display("LOI ACS V09"); end

        met_upd_pm_a = 28; met_upd_pm_b = 30; bmc_bm_a = 2; bmc_bm_b = 2; #1;
        if ((met_upd_nxt_pm !== 30) || (met_upd_dec !== 0)) begin error_count = error_count + 1; $display("LOI ACS V10"); end

        met_upd_pm_a = 30; met_upd_pm_b = 30; bmc_bm_a = 1; bmc_bm_b = 2; #1;
        if ((met_upd_nxt_pm !== 31) || (met_upd_dec !== 0)) begin error_count = error_count + 1; $display("LOI ACS V11"); end

        met_upd_pm_a = 31; met_upd_pm_b = 30; bmc_bm_a = 1; bmc_bm_b = 2; #1;
        if ((met_upd_nxt_pm !== 31) || (met_upd_dec !== 0)) begin error_count = error_count + 1; $display("LOI ACS V12"); end

        met_upd_pm_a = 31; met_upd_pm_b = 31; bmc_bm_a = 2; bmc_bm_b = 0; #1;
        if ((met_upd_nxt_pm !== 31) || (met_upd_dec !== 0)) begin error_count = error_count + 1; $display("LOI ACS V13"); end

        // Vong vet can 32 x 32 x 3 x 3 = 9216 to hop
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
                        if (sum_a >= 31) sum_a = 31;
                        if (sum_b >= 31) sum_b = 31;

                        if (sum_a <= sum_b) begin
                            expected_pm = sum_a;
                            expected_dec = 0;
                        end else begin
                            expected_pm = sum_b;
                            expected_dec = 1;
                        end

                        if ((met_upd_nxt_pm !== expected_pm) || (met_upd_dec !== expected_dec)) begin
                            error_count = error_count + 1;
                            $display("LOI ACS: A=%0d B=%0d bmA=%0d bmB=%0d, expected=%0d/%0d actual=%0d/%0d", pa, pb, ba, bb, expected_pm, expected_dec, met_upd_nxt_pm, met_upd_dec);
                        end
                    end
                end
            end
        end

        if (error_count > 0) begin
            $display("TONG SO LOI tb_acs = %0d", error_count);
        end
        $finish;
    end

endmodule
