# Constraint cho khoi con: sur_mem (200 MHz, chu ky 5 ns)
# Ghi: met_upd_dec toi tre (~3.8ns), sur_mem chi qua 1 tang MUX -> FF
# Doc: ctrl_tb_cnt toi som (~1.2ns) -> MUX 8:1 -> trb_word toi trb truoc 3.2ns
create_clock -name clk -period 5.0 -waveform {0 2.5} [get_ports clk]

set_clock_transition -rise 0.1 [get_clocks clk]
set_clock_transition -fall 0.1 [get_clocks clk]
set_clock_uncertainty 0.1 [get_clocks clk]

set_input_delay  -max 3.8 -clock [get_clocks clk] [get_ports {met_upd_dec[*]}]
set_input_delay  -max 1.5 -clock [get_clocks clk] [get_ports {rstn ctrl_we ctrl_fwd_cnt[*]}]
set_input_delay  -max 1.2 -clock [get_clocks clk] [get_ports {ctrl_tb_cnt[*]}]

set_output_delay -max 1.8 -clock [get_clocks clk] [get_ports {trb_word[*]}]
