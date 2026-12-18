set_clock_latency -source -early -max -rise  -0.8294 [get_ports {clk}] -clock clk 
set_clock_latency -source -early -max -fall  -0.5542 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -rise  -0.8294 [get_ports {clk}] -clock clk 
set_clock_latency -source -late -max -fall  -0.5542 [get_ports {clk}] -clock clk 
