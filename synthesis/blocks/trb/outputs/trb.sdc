# ####################################################################

#  Created by Genus(TM) Synthesis Solution 23.17-s085_1 on Tue Dec 15 20:34:57 +07 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000fF
set_units -time 1000ps

# Set the current design
current_design trb

create_clock -name "clk" -period 5.0 -waveform {0.0 2.5} [get_ports clk]
set_clock_transition 0.1 [get_clocks clk]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[19]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[18]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[17]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[16]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[15]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[14]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[13]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[12]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[11]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[10]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[9]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[8]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[7]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[6]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[5]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[4]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[3]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[2]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[1]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.0 [get_ports {met_upd_pm[0]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 3.2 [get_ports {sur_mem_word[3]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 3.2 [get_ports {sur_mem_word[2]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 3.2 [get_ports {sur_mem_word[1]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 3.2 [get_ports {sur_mem_word[0]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports rstn]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {ctrl_tb_cnt[2]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {ctrl_tb_cnt[1]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {ctrl_tb_cnt[0]}]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports ctrl_sel_flag]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports ctrl_tb_en]
set_input_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports ctrl_out_flag]
set_output_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports {output_data[7]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports {output_data[6]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports {output_data[5]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports {output_data[4]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports {output_data[3]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports {output_data[2]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports {output_data[1]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports {output_data[0]}]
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
