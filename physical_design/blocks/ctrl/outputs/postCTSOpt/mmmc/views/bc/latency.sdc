set_clock_latency -source -early -min   -7e-05 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min   -7e-05 [get_ports {clk}] -clock clk 
