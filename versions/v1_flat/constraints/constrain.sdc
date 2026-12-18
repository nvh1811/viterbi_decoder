create_clock -name clk -period 5 -waveform {0 2.5} [get_ports clk]

set_clock_transition -rise 0.1 [get_clocks clk]
set_clock_transition -fall 0.1 [get_clocks clk]

set_clock_uncertainty 0.1 [get_clocks clk]

set_input_delay  -max 0.5 -clock [get_clocks clk] \
    [remove_from_collection [all_inputs] [get_ports clk]]

set_output_delay -max 0.5 -clock [get_clocks clk] [all_outputs]