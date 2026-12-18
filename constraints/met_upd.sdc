# Constraint cho khoi con: met_upd (250 MHz, chu ky 4.0 ns)
create_clock -name clk -period 4.0 -waveform {0 2.0} [get_ports clk]

set_clock_transition -rise 0.1 [get_clocks clk]
set_clock_transition -fall 0.1 [get_clocks clk]
set_clock_uncertainty 0.1 [get_clocks clk]

set_input_delay  -max 0.5 -clock [get_clocks clk] [get_ports {init_rx[*]}]
set_input_delay  -max 0.7 -clock [get_clocks clk] [get_ports {in_buf_rx[*]}]
set_input_delay  -max 1.2 -clock [get_clocks clk] [get_ports {ctrl_init_flag ctrl_en}]

set_output_delay -max 1.0 -clock [get_clocks clk] [get_ports {sur_mem_dec[*]}]
set_output_delay -max 2.2 -clock [get_clocks clk] [get_ports {trb_pm[*]}]
