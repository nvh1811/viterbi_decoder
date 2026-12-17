set_clock_latency -source -early -max   -7e-05 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max   -7e-05 [get_ports {clk}] -clock clk 
