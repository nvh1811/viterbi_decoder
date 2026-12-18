set_clock_latency -source -early -max -rise  -0.9818 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -max -fall  -0.748 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -rise  -0.9818 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -fall  -0.748 [get_ports {clk}] -clock clk 
