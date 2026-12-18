# Constraint cho khoi con: ctrl (250 MHz, chu ky 4.0 ns)
create_clock -name clk -period 4.0 -waveform {0 2.0} [get_ports clk]

set_clock_transition -rise 0.1 [get_clocks clk]
set_clock_transition -fall 0.1 [get_clocks clk]
set_clock_uncertainty 0.1 [get_clocks clk]

set_input_delay  -max 0.5 -clock [get_clocks clk] \
    [remove_from_collection [all_inputs] [get_ports clk]]

set_output_delay -max 1.2 -clock [get_clocks clk] \
    [remove_from_collection [all_outputs] [get_ports output_done]]
set_output_delay -max 0.5 -clock [get_clocks clk] [get_ports output_done]
