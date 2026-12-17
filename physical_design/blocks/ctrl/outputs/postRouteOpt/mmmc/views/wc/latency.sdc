set_clock_latency -source -early -max   -8e-05 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max   -8e-05 [get_ports {clk}] -clock clk 
