# Constraint cho khoi con: trb (Chon PM min 3-bit & chot output_data, 250 MHz, chu ky 4.0 ns)
create_clock -name clk -period 4.0 -waveform {0 2.0} [get_ports clk]

set_clock_transition -rise 0.1 [get_clocks clk]
set_clock_transition -fall 0.1 [get_clocks clk]
set_clock_uncertainty 0.1 [get_clocks clk]

set_input_delay  -max 0.8 -clock [get_clocks clk] [get_ports {met_upd_pm[*] sur_mem_hist[*]}]
set_input_delay  -max 1.2 -clock [get_clocks clk] [get_ports {rstn ctrl_out_flag}]

set_output_delay -max 0.5 -clock [get_clocks clk] [get_ports {output_data[*]}]
