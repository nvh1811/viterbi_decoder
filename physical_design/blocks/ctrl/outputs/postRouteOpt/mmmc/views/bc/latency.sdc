set_clock_latency -source -early -min   -8e-05 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -min   -8e-05 [get_ports {clk}] -clock clk 
