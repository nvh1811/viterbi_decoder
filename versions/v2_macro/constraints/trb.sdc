# Constraint cho khoi con: trb (200 MHz, chu ky 5 ns)
# met_upd_pm toi som (~1.0ns) tu FF met_upd -> cay so sanh min_st
# sur_mem_word toi tre (~3.2ns) tu MUX doc sur_mem -> MUX 4:1 -> tb_st FF
create_clock -name clk -period 5.0 -waveform {0 2.5} [get_ports clk]

set_clock_transition -rise 0.1 [get_clocks clk]
set_clock_transition -fall 0.1 [get_clocks clk]
set_clock_uncertainty 0.1 [get_clocks clk]

set_input_delay  -max 1.0 -clock [get_clocks clk] [get_ports {met_upd_pm[*]}]
set_input_delay  -max 3.2 -clock [get_clocks clk] [get_ports {sur_mem_word[*]}]
set_input_delay  -max 1.5 -clock [get_clocks clk] \
    [get_ports {rstn ctrl_tb_cnt[*] ctrl_sel_flag ctrl_tb_en ctrl_out_flag}]

set_output_delay -max 0.5 -clock [get_clocks clk] [get_ports {output_data[*]}]
