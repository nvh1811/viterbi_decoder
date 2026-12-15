# ####################################################################

#  Created by Genus(TM) Synthesis Solution 23.17-s085_1 on Tue Dec 15 20:34:48 +07 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000fF
set_units -time 1000ps

# Set the current design
current_design ctrl

create_clock -name "clk" -period 5.0 -waveform {0.0 2.5} [get_ports clk]
set_clock_transition 0.1 [get_clocks clk]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports rstn]
set_input_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports viterbi_enable]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports in_buf_load_flag]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports met_upd_init_flag]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports met_upd_en]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports sur_mem_we]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports trb_sel_flag]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports trb_tb_en]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports trb_out_flag]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {in_buf_sur_mem_fwd_cnt[2]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {in_buf_sur_mem_fwd_cnt[1]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {in_buf_sur_mem_fwd_cnt[0]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {sur_mem_trb_tb_cnt[2]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {sur_mem_trb_tb_cnt[1]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 1.5 [get_ports {sur_mem_trb_tb_cnt[0]}]
set_output_delay -clock [get_clocks clk] -add_delay -max 0.5 [get_ports output_done]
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
