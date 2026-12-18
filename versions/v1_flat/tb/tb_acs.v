`timescale 1ns/1ps

module tb_acs;
    reg  [4:0] met_upd_pm_a;
    reg  [4:0] met_upd_pm_b;
    reg  [1:0] bmc_bm_a;
    reg  [1:0] bmc_bm_b;
    wire [4:0] met_upd_nxt_pm;
    wire       met_upd_dec;

    integer total_cnt;
    integer pass_cnt;
    integer sweep_pass;
    integer error_count;
    integer pa, pb, ba, bb;
    integer sum_a, sum_b;
    integer expected_pm;
    integer expected_dec;

    acs dut (
        .met_upd_pm_a   (met_upd_pm_a),
        .met_upd_pm_b   (met_upd_pm_b),
        .bmc_bm_a       (bmc_bm_a),
        .bmc_bm_b       (bmc_bm_b),
        .met_upd_nxt_pm (met_upd_nxt_pm),
        .met_upd_dec    (met_upd_dec)
    );

    task check_acs_case;
        input [4:0]   exp_pm;
        input         exp_dec;
        input [639:0] label;
        input         show_pass;
        begin
            total_cnt = total_cnt + 1;
            if ((met_upd_nxt_pm !== exp_pm) || (met_upd_dec !== exp_dec)) begin
                error_count = error_count + 1;
                if (error_count <= 10) begin
                    $display("[FAIL] %0s: pm_a=%0d pm_b=%0d bm_a=%0d bm_b=%0d | exp=(pm=%0d, dec=%0d) got=(pm=%0d, dec=%b)",
                             label, met_upd_pm_a, met_upd_pm_b, bmc_bm_a, bmc_bm_b,
                             exp_pm, exp_dec, met_upd_nxt_pm, met_upd_dec);
                end
            end else begin
                pass_cnt = pass_cnt + 1;
                if (show_pass) begin
                    $display("[PASS] %0s | pm_a=%0d pm_b=%0d bm_a=%0d bm_b=%0d -> pm=%0d dec=%b",
                             label, met_upd_pm_a, met_upd_pm_b, bmc_bm_a, bmc_bm_b,
                             met_upd_nxt_pm, met_upd_dec);
                end else begin
                    sweep_pass = sweep_pass + 1;
                end
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_acs (VT-022 | TC-03: 13 vector bien & vet can 9216 to hop) ===");
        $display("[INFO] Kiem tra 13 vector bien V01..V13 va vet can pm_a=0..31, pm_b=0..31, bm_a=0..2, bm_b=0..2");
        total_cnt   = 0;
        pass_cnt    = 0;
        sweep_pass  = 0;
        error_count = 0;

        // 1. Kiem tra 13 vector bien V01..V13 (Bang A.1)
        met_upd_pm_a = 0;  met_upd_pm_b = 0;  bmc_bm_a = 0; bmc_bm_b = 0; #1;
        check_acs_case(5'd0,  1'b0, "V01", 1'b1);

        met_upd_pm_a = 0;  met_upd_pm_b = 31; bmc_bm_a = 1; bmc_bm_b = 0; #1;
        check_acs_case(5'd1,  1'b0, "V02", 1'b1);

        met_upd_pm_a = 31; met_upd_pm_b = 10; bmc_bm_a = 1; bmc_bm_b = 2; #1;
        check_acs_case(5'd12, 1'b1, "V03", 1'b1);

        met_upd_pm_a = 4;  met_upd_pm_b = 3;  bmc_bm_a = 2; bmc_bm_b = 1; #1;
        check_acs_case(5'd4,  1'b1, "V04", 1'b1);

        met_upd_pm_a = 5;  met_upd_pm_b = 4;  bmc_bm_a = 1; bmc_bm_b = 2; #1;
        check_acs_case(5'd6,  1'b0, "V05", 1'b1);

        met_upd_pm_a = 4;  met_upd_pm_b = 4;  bmc_bm_a = 1; bmc_bm_b = 1; #1;
        check_acs_case(5'd5,  1'b0, "V06", 1'b1);

        met_upd_pm_a = 29; met_upd_pm_b = 30; bmc_bm_a = 1; bmc_bm_b = 1; #1;
        check_acs_case(5'd30, 1'b0, "V07", 1'b1);

        met_upd_pm_a = 30; met_upd_pm_b = 29; bmc_bm_a = 1; bmc_bm_b = 1; #1;
        check_acs_case(5'd30, 1'b1, "V08", 1'b1);

        met_upd_pm_a = 30; met_upd_pm_b = 28; bmc_bm_a = 2; bmc_bm_b = 2; #1;
        check_acs_case(5'd30, 1'b1, "V09", 1'b1);

        met_upd_pm_a = 28; met_upd_pm_b = 30; bmc_bm_a = 2; bmc_bm_b = 2; #1;
        check_acs_case(5'd30, 1'b0, "V10", 1'b1);

        met_upd_pm_a = 30; met_upd_pm_b = 30; bmc_bm_a = 1; bmc_bm_b = 2; #1;
        check_acs_case(5'd31, 1'b0, "V11", 1'b1);

        met_upd_pm_a = 31; met_upd_pm_b = 30; bmc_bm_a = 1; bmc_bm_b = 2; #1;
        check_acs_case(5'd31, 1'b0, "V12", 1'b1);

        met_upd_pm_a = 31; met_upd_pm_b = 31; bmc_bm_a = 2; bmc_bm_b = 0; #1;
        check_acs_case(5'd31, 1'b0, "V13", 1'b1);

        // 2. Vet can toan bo 32 x 32 x 3 x 3 = 9216 to hop
        for (pa = 0; pa <= 31; pa = pa + 1) begin
            for (pb = 0; pb <= 31; pb = pb + 1) begin
                for (ba = 0; ba <= 2; ba = ba + 1) begin
                    for (bb = 0; bb <= 2; bb = bb + 1) begin
                        met_upd_pm_a = pa;
                        met_upd_pm_b = pb;
                        bmc_bm_a     = ba;
                        bmc_bm_b     = bb;
                        #1;

                        sum_a = pa + ba;
                        sum_b = pb + bb;
                        if (sum_a >= 31) sum_a = 31;
                        if (sum_b >= 31) sum_b = 31;

                        if (sum_a <= sum_b) begin
                            expected_pm  = sum_a;
                            expected_dec = 0;
                        end else begin
                            expected_pm  = sum_b;
                            expected_dec = 1;
                        end

                        check_acs_case(expected_pm[4:0], expected_dec[0], "SWEEP", 1'b0);
                    end
                end
            end
        end

        if (sweep_pass == 9216) begin
            $display("[PASS] Hoan thanh vet can 9216/9216 to hop (cong, bao hoa=31 & tie-breaking chinh xac)");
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
