# Constraint cho khoi con: in_buf (200 MHz, chu ky 5 ns)
# met_upd_rx xuat thang tu FF frm_reg[15:14] -> ep output_delay cao (3.5 ns) de giu CK->Q nho cho met_upd
create_clock -name clk -period 5.0 -waveform {0 2.5} [get_ports clk]

set_clock_transition -rise 0.1 [get_clocks clk]
set_clock_transition -fall 0.1 [get_clocks clk]
set_clock_uncertainty 0.1 [get_clocks clk]

set_input_delay  -max 0.5 -clock [get_clocks clk] [get_ports {input_data[*] rstn}]
set_input_delay  -max 1.5 -clock [get_clocks clk] [get_ports {ctrl_load_flag ctrl_shift_en}]

set_output_delay -max 3.5 -clock [get_clocks clk] [get_ports {met_upd_rx[*]}]
