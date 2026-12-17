# ####################################################################

#  Created by Genus(TM) Synthesis Solution 23.17-s085_1 on Tue Dec 15 20:34:55 +07 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000fF
set_units -time 1000ps

# Set the current design
current_design sur_mem

create_clock -name "clk" -period 5.0 -waveform {0.0 2.5} [get_ports clk]
set_clock_transition 0.1 [get_clocks clk]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks clk] -add_delay -max 3.8 [get_ports {met_upd_dec[3]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 3.8 [get_ports {met_upd_dec[2]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 3.8 [get_ports {met_upd_dec[1]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 3.8 [get_ports {met_upd_dec[0]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports rstn]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports ctrl_we]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {ctrl_fwd_cnt[2]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {ctrl_fwd_cnt[1]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {ctrl_fwd_cnt[0]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.2 [get_ports {ctrl_tb_cnt[2]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.2 [get_ports {ctrl_tb_cnt[1]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.2 [get_ports {ctrl_tb_cnt[0]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.8 [get_ports {trb_word[3]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.8 [get_ports {trb_word[2]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.8 [get_ports {trb_word[1]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.8 [get_ports {trb_word[0]}]
set_wire_load_mode "enclosed"
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFRX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFRX4]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSRX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSRX4]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFSX4]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFX1]
set_dont_use true [get_lib_cells sky130_ss_1.62_125/SDFFX4]
set_clock_uncertainty -setup 0.1 [get_clocks clk]
set_clock_uncertainty -hold 0.1 [get_clocks clk]
