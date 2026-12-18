`timescale 1ns/1ps

module tb_met_upd;
    reg         clk;
    reg         ctrl_init_flag;
    reg         ctrl_en;
    reg  [1:0]  init_rx;
    reg  [1:0]  in_buf_rx;
    wire [11:0] trb_pm;
    wire [3:0]  sur_mem_dec;

    integer total_cnt;
    integer pass_cnt;
    integer err_cnt;
    integer r;
    integer step;
    reg [15:0] frame;
    reg [2:0]  ref_pm0, ref_pm1, ref_pm2, ref_pm3;
    reg [2:0]  nxt0, nxt1, nxt2, nxt3;
    reg [3:0]  ref_dec;
    reg [1:0]  bm00, bm01, bm10, bm11;
    reg [2:0]  sa, sb;

    met_upd dut (
        .clk            (clk),
        .ctrl_init_flag (ctrl_init_flag),
        .ctrl_en        (ctrl_en),
        .init_rx        (init_rx),
        .in_buf_rx      (in_buf_rx),
        .trb_pm         (trb_pm),
        .sur_mem_dec    (sur_mem_dec)
    );

    initial clk = 1'b0;
    always #2.5 clk = ~clk;

    task check_pm_dec;
        input [11:0]  exp_pm;
        input [3:0]   exp_dec;
        input         chk_dec;
        input [639:0] msg;
        begin
            total_cnt = total_cnt + 1;
            if (trb_pm !== exp_pm || (chk_dec && (sur_mem_dec !== exp_dec))) begin
                $display("[FAIL] %0s | exp_pm=%o got_pm=%o | exp_dec=%b got_dec=%b",
                         msg, exp_pm, trb_pm, exp_dec, sur_mem_dec);
                err_cnt = err_cnt + 1;
            end else begin
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    // Chay 1 khung 16-bit de kiem chung ca 4 ACS (dec=0 va dec=1)
    task run_frame;
        input [15:0] frm;
        reg   [1:0]  rx;
        begin
            // Buoc 0: init tu frm[15:14]
            @(negedge clk);
            init_rx        = frm[15:14];
            in_buf_rx      = frm[13:12];
            ctrl_init_flag = 1'b1;
            ctrl_en        = 1'b1; // init uu tien hon en
            @(posedge clk);
            #1;
            ref_pm0 = {2'b00, (frm[15] ^ 1'b0)} + {2'b00, (frm[14] ^ 1'b0)};
            ref_pm1 = 3'd5;
            ref_pm2 = {2'b00, (frm[15] ^ 1'b1)} + {2'b00, (frm[14] ^ 1'b1)};
            ref_pm3 = 3'd5;
            check_pm_dec({ref_pm3, ref_pm2, ref_pm1, ref_pm0}, 4'b0000, 1'b0, "Init buoc 0");

            // Hold 1 chu ky (init=0, en=0)
            @(negedge clk);
            ctrl_init_flag = 1'b0;
            ctrl_en        = 1'b0;
            @(posedge clk);
            #1;
            check_pm_dec({ref_pm3, ref_pm2, ref_pm1, ref_pm0}, 4'b0000, 1'b0, "Hold khi en=0");

            // Buoc 1..7
            for (step = 1; step < 8; step = step + 1) begin
                rx = frm[15 - 2*step -: 2];
                @(negedge clk);
                in_buf_rx = rx;
                ctrl_en   = 1'b1;
                #1;
                bm00 = {1'b0, (rx[1] ^ 1'b0)} + {1'b0, (rx[0] ^ 1'b0)};
                bm01 = {1'b0, (rx[1] ^ 1'b0)} + {1'b0, (rx[0] ^ 1'b1)};
                bm10 = {1'b0, (rx[1] ^ 1'b1)} + {1'b0, (rx[0] ^ 1'b0)};
                bm11 = {1'b0, (rx[1] ^ 1'b1)} + {1'b0, (rx[0] ^ 1'b1)};

                sa = ref_pm0 + {1'b0, bm00}; sb = ref_pm1 + {1'b0, bm11};
                ref_dec[0] = (sa > sb); nxt0 = ref_dec[0] ? sb : sa;

                sa = ref_pm2 + {1'b0, bm10}; sb = ref_pm3 + {1'b0, bm01};
                ref_dec[1] = (sa > sb); nxt1 = ref_dec[1] ? sb : sa;

                sa = ref_pm0 + {1'b0, bm11}; sb = ref_pm1 + {1'b0, bm00};
                ref_dec[2] = (sa > sb); nxt2 = ref_dec[2] ? sb : sa;

                sa = ref_pm2 + {1'b0, bm01}; sb = ref_pm3 + {1'b0, bm10};
                ref_dec[3] = (sa > sb); nxt3 = ref_dec[3] ? sb : sa;

                // Kiem tra sur_mem_dec to hop truoc canh clock
                check_pm_dec({ref_pm3, ref_pm2, ref_pm1, ref_pm0}, ref_dec, 1'b1, "Kiem tra sur_mem_dec truoc canh");

                @(posedge clk);
                #1;
                ref_pm0 = nxt0; ref_pm1 = nxt1; ref_pm2 = nxt2; ref_pm3 = nxt3;
                check_pm_dec({ref_pm3, ref_pm2, ref_pm1, ref_pm0}, ref_dec, 1'b0, "Cap nhat 4 PM sau canh");
            end
        end
    endtask

    initial begin
        $timeformat(-9, 2, " ns", 0);
        $display("=== BAT DAU MO PHONG: tb_met_upd (1 bmc + 4 acs 3-bit + 4 PM 3-bit) ===");
        total_cnt      = 0;
        pass_cnt       = 0;
        err_cnt        = 0;
        ctrl_init_flag = 1'b0;
        ctrl_en        = 1'b0;
        init_rx        = 2'b00;
        in_buf_rx      = 2'b00;

        // Chay 4 khung da dang phu du 4 gia tri init_rx (00,01,10,11) va ca dec=0/1 cho ca 4 ACS
        run_frame(16'h0000);
        run_frame(16'h5A3C);
        run_frame(16'hA5C3);
        run_frame(16'hFFFF);
        run_frame(16'h35FB);
        run_frame(16'hE17E);

        $display("------------------------------------------------------------");
        $display("[SUMMARY] TB=tb_met_upd | Total=%0d | Pass=%0d | Fail=%0d | Time=%0t",
                 total_cnt, pass_cnt, err_cnt, $realtime);
        if (err_cnt == 0)
            $display("=== KET QUA tb_met_upd: PASS 100%% (0 loi) ===");
        else
            $display("=== KET QUA tb_met_upd: FAIL (%0d loi) ===", err_cnt);
        $finish;
    end
endmodule
