# Constraint cho khoi con: met_upd (200 MHz, chu ky 5 ns)
# Critical path: in_buf_rx (tu FF in_buf ~0.6ns) -> bmc -> acs -> sur_mem_dec (sang sur_mem can ~1.2ns)
create_clock -name clk -period 5.0 -waveform {0 2.5} [get_ports clk]

set_clock_transition -rise 0.1 [get_clocks clk]
set_clock_transition -fall 0.1 [get_clocks clk]
set_clock_uncertainty 0.1 [get_clocks clk]

set_input_delay  -max 0.8 -clock [get_clocks clk] [get_ports {in_buf_rx[*]}]
set_input_delay  -max 1.5 -clock [get_clocks clk] [get_ports {rstn ctrl_init_flag ctrl_en}]

# sur_mem_dec phai xong truoc 3.8 ns de kip di day top va setup vao sur_mem
set_output_delay -max 1.2 -clock [get_clocks clk] [get_ports {sur_mem_dec[*]}]
# trb_pm xuat thang tu 4 thanh ghi PM -> giu CK->Q gon cho cay so sanh cua trb
set_output_delay -max 2.5 -clock [get_clocks clk] [get_ports {trb_pm[*]}]
