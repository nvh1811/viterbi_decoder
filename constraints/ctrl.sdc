# Constraint cho khoi con: ctrl (200 MHz, chu ky 5 ns)
# Output ctrl lai sang in_buf, met_upd, sur_mem, trb -> ep output_delay 1.5 ns de tin hieu toi som
create_clock -name clk -period 5.0 -waveform {0 2.5} [get_ports clk]

set_clock_transition -rise 0.1 [get_clocks clk]
set_clock_transition -fall 0.1 [get_clocks clk]
set_clock_uncertainty 0.1 [get_clocks clk]

set_input_delay  -max 0.5 -clock [get_clocks clk] \
    [remove_from_collection [all_inputs] [get_ports clk]]

set_output_delay -max 1.5 -clock [get_clocks clk] \
    [remove_from_collection [all_outputs] [get_ports output_done]]
set_output_delay -max 0.5 -clock [get_clocks clk] [get_ports output_done]
