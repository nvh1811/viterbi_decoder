# =====================================================================
# INNOVUS COMMON UI 23.x - MASTER AUTO-LAYOUT SCRIPT CHO 5 MACRO CON
# Chay tu ben trong physical_design/blocks/<BLK>/:
#   innovus -files scripts/run.tcl
# =====================================================================

if {![info exists BLK] || $BLK eq ""} {
    set BLK [file tail [pwd]]
}

puts "=========================================================="
puts "  BAT DAU AUTO-LAYOUT HARD MACRO: $BLK"
puts "=========================================================="

# 1. Thong so Floorplan & Stripe rieng cho tung khoi
switch -exact -- $BLK {
    "ctrl" {
        set AR        1.0
        set UTIL      0.85
        set N_STRIPES 1
    }
    "in_buf" {
        set AR        1.2
        set UTIL      0.85
        set N_STRIPES 1
    }
    "met_upd" {
        set AR        1.0
        set UTIL      0.80
        set N_STRIPES 2
    }
    "sur_mem" {
        set AR        1.0
        set UTIL      0.82
        set N_STRIPES 2
    }
    "trb" {
        set AR        1.0
        set UTIL      0.82
        set N_STRIPES 2
    }
    default {
        puts "ERROR: Khong nhan dien duoc khoi '$BLK'"
        exit 1
    }
}

file mkdir outputs
file mkdir reports
file mkdir ../../macros/lef
file mkdir ../../macros/lib
file mkdir ../../macros/gds

# 2. Import Design (Sky130 9T + Netlist + MMMC)
set_db init_power_nets  VDD
set_db init_ground_nets VSS

read_mmmc scripts/mmmc.view
read_physical -lef { \
    ../../../lef/sky130_scl_9T.tlef \
    ../../../lef/sky130_scl_9T.lef \
    ../../../lef/sky130_scl_9T_phyCells.lef \
}
read_netlist "../../../synthesis/blocks/${BLK}/outputs/${BLK}_netlist.v" -top $BLK
init_design

# 3. Floorplan (gon 3.0 um le 4 canh de giam dien tich macro muc Top)
set_io_flow_flag 0
create_floorplan -site CoreSite -core_density_size $AR $UTIL 3.0 3.0 3.0 3.0

# 4. Dat Pin chuan luat Sky130 (met3: 0.32x0.80, met2: 0.16x0.50)
switch -exact -- $BLK {
    "ctrl" {
        edit_pin -pin {clk rstn viterbi_enable output_done} \
            -side LEFT  -layer met3 -pin_width 0.32 -pin_depth 0.80 -spread_type CENTER -spacing 1.38 -fix_overlap 1 -fixed_pin
        edit_pin -pin {in_buf_load_flag met_upd_init_flag met_upd_en} \
            -side TOP   -layer met2 -pin_width 0.16 -pin_depth 0.50 -spread_type CENTER -spacing 0.92 -fix_overlap 1 -fixed_pin
        edit_pin -pin {sur_mem_we in_buf_sur_mem_fwd_cnt* sur_mem_trb_tb_cnt* trb_sel_flag trb_tb_en trb_out_flag} \
            -side RIGHT -layer met3 -pin_width 0.32 -pin_depth 0.80 -spread_type CENTER -spacing 1.00 -fix_overlap 1 -fixed_pin
    }
    "in_buf" {
        edit_pin -pin {input_data* clk rstn} \
            -side LEFT   -layer met3 -pin_width 0.32 -pin_depth 0.80 -spread_type CENTER -spacing 1.00 -fix_overlap 1 -fixed_pin
        edit_pin -pin {met_upd_rx*} \
            -side RIGHT  -layer met3 -pin_width 0.32 -pin_depth 0.80 -spread_type CENTER -spacing 1.38 -fix_overlap 1 -fixed_pin
        edit_pin -pin {ctrl_load_flag ctrl_shift_en} \
            -side BOTTOM -layer met2 -pin_width 0.16 -pin_depth 0.50 -spread_type CENTER -spacing 0.92 -fix_overlap 1 -fixed_pin
    }
    "met_upd" {
        edit_pin -pin {clk rstn ctrl_init_flag ctrl_en in_buf_rx*} \
            -side LEFT   -layer met3 -pin_width 0.32 -pin_depth 0.80 -spread_type CENTER -spacing 1.38 -fix_overlap 1 -fixed_pin
        edit_pin -pin {sur_mem_dec*} \
            -side BOTTOM -layer met2 -pin_width 0.16 -pin_depth 0.50 -spread_type CENTER -spacing 0.92 -fix_overlap 1 -fixed_pin
        edit_pin -pin {trb_pm*} \
            -side RIGHT  -layer met3 -pin_width 0.32 -pin_depth 0.80 -spread_type CENTER -spacing 1.38 -fix_overlap 1 -fixed_pin
    }
    "sur_mem" {
        edit_pin -pin {clk rstn ctrl_we ctrl_fwd_cnt* ctrl_tb_cnt*} \
            -side LEFT   -layer met3 -pin_width 0.32 -pin_depth 0.80 -spread_type CENTER -spacing 1.38 -fix_overlap 1 -fixed_pin
        edit_pin -pin {met_upd_dec*} \
            -side TOP    -layer met2 -pin_width 0.16 -pin_depth 0.50 -spread_type CENTER -spacing 0.92 -fix_overlap 1 -fixed_pin
        edit_pin -pin {trb_word*} \
            -side BOTTOM -layer met2 -pin_width 0.16 -pin_depth 0.50 -spread_type CENTER -spacing 0.92 -fix_overlap 1 -fixed_pin
    }
    "trb" {
        edit_pin -pin {clk rstn ctrl_sel_flag ctrl_tb_en ctrl_out_flag ctrl_tb_cnt*} \
            -side LEFT  -layer met3 -pin_width 0.32 -pin_depth 0.80 -spread_type CENTER -spacing 1.38 -fix_overlap 1 -fixed_pin
        edit_pin -pin {sur_mem_word* met_upd_pm*} \
            -side TOP   -layer met2 -pin_width 0.16 -pin_depth 0.50 -spread_type CENTER -spacing 0.92 -fix_overlap 1 -fixed_pin
        edit_pin -pin {output_data*} \
            -side RIGHT -layer met3 -pin_width 0.32 -pin_depth 0.80 -spread_type CENTER -spacing 1.38 -fix_overlap 1 -fixed_pin
    }
}

# 5. Global Nets (phai khai bao TRUOC khi ve Power Ring/Stripe)
connect_global_net VDD -type pg_pin -pin_base_name VDD -inst_base_name *
connect_global_net VDD -type tie_hi -all
connect_global_net VSS -type pg_pin -pin_base_name VSS -inst_base_name *
connect_global_net VSS -type tie_lo -all

# 6. Power Ring (met3 H / met4 V, 0.6/0.3/0.5 vua khit le 3.0 um)
add_rings -nets {VDD VSS} -type core_rings -follow core \
    -layer {top met3 bottom met3 left met4 right met4} \
    -width {top 0.6 bottom 0.6 left 0.6 right 0.6} \
    -spacing {top 0.3 bottom 0.3 left 0.3 right 0.3} \
    -offset {top 0.5 bottom 0.5 left 0.5 right 0.5}

# 7. Power Stripes (met4 V, width=1.2 >= 1.18 um de via4 M4M5_PR muc Top tha xuong sach 0 DRC)
set_db add_stripes_ignore_block_check false
set_db add_stripes_break_at none
set_db add_stripes_spacing_type edge_to_edge
set_db add_stripes_stacked_via_top_layer met4
set_db add_stripes_stacked_via_bottom_layer met1
set_db add_stripes_orthogonal_only true
set_db add_stripes_allow_jog { padcore_ring block_ring }
set_db add_stripes_skip_via_on_pin { standardcell }
set_db add_stripes_skip_via_on_wire_shape { noshape }

set cw 40.0
if {![catch {set cbox [join [get_db current_design .core_bbox]]}] && [llength $cbox] >= 4} {
    set cw [expr {[lindex $cbox 2] - [lindex $cbox 0]}]
}

if {$N_STRIPES == 1} {
    set s_off [format "%.2f" [expr {$cw * 0.50 - 1.5}]]
    add_stripes -nets {VDD VSS} -layer met4 -direction vertical \
        -width 1.2 -spacing 0.6 -number_of_sets 1 \
        -start_from left -start_offset $s_off \
        -switch_layer_over_obs false -max_same_layer_jog_length 2 \
        -pad_core_ring_top_layer_limit met4 -pad_core_ring_bottom_layer_limit met1 \
        -block_ring_top_layer_limit met4 -block_ring_bottom_layer_limit met1 \
        -use_wire_group 0 -snap_wire_center_to_grid none
} else {
    set s_off [format "%.2f" [expr {$cw * 0.25}]]
    add_stripes -nets {VDD VSS} -layer met4 -direction vertical \
        -width 1.2 -spacing 0.6 -number_of_sets 2 \
        -start_from left -start_offset $s_off -stop_offset $s_off \
        -switch_layer_over_obs false -max_same_layer_jog_length 2 \
        -pad_core_ring_top_layer_limit met4 -pad_core_ring_bottom_layer_limit met1 \
        -block_ring_top_layer_limit met4 -block_ring_bottom_layer_limit met1 \
        -use_wire_group 0 -snap_wire_center_to_grid none
}

# 8. Special Route (Follow Pins -> Stripe, gioi han met1..met4)
set_db route_special_via_connect_to_shape { stripe ring }
route_special -connect core_pin \
    -layer_change_range { met1(1) met4(4) } \
    -block_pin_target nearest_target \
    -core_pin_target first_after_row_end \
    -allow_jogging 1 \
    -crossover_via_layer_range { met1(1) met4(4) } \
    -nets { VDD VSS } \
    -allow_layer_change 1 \
    -target_via_layer_range { met1(1) met4(4) }

write_db outputs/floorplanning

# 8. Gioi han routing tin hieu toi da den met3 (chua met4-met5 cho muc Top)
set_db design_top_routing_layer met3

# 9. Placement & CTS
place_opt_design
write_db outputs/placeOpt

set_db cts_buffer_cells   {CLKBUFX4 CLKBUFX8}
set_db cts_inverter_cells {CLKINVX4 CLKINVX8}
create_clock_tree_spec
clock_opt_design
write_db outputs/postCTSOpt

# 10. NanoRoute (Timing & SI Driven)
set_db route_detail_fix_antenna 1
set_db route_antenna_diode_insertion 0
set_db route_with_timing_driven true
set_db route_with_si_driven true
set_db route_detail_end_iteration 25
route_design -global_detail

# 11. Add Filler & Fix DRC (neu con)
add_fillers -base_cells FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1 -prefix FILLER
check_drc -out_file reports/drc_check_1.rpt

# Chay them 1 vong route_design sua DRC neu co vi pham
set drc_cnt [llength [get_db markers -if {.type == geometry}]]
if {$drc_cnt > 0} {
    puts ">>> Phat hien $drc_cnt loi DRC sau Add Filler -> chay lai route_design de sua..."
    set_db route_detail_end_iteration 30
    route_design
}

# 12. Extract RC, Post-Route Timing & Final Verification
reset_parasitics
extract_rc
set_db timing_analysis_type ocv
time_design -post_route
time_design -post_route -hold

check_drc          -out_file reports/report_drc.rpt
check_connectivity -out_file reports/report_connectivity.rpt

# 13. Xuat bao cao PPA, DB & Chup anh layout
report_power  > reports/report_power.rpt
report_area   > reports/report_area.rpt
report_gates  > reports/report_gates.rpt
report_timing > reports/report_timing.rpt
write_db outputs/postRouteOpt

catch {
    gui_show
    gui_fit
    gui_dump_picture "reports/layout_${BLK}.png" -format png
}

# 14. Xuat du 4 file Hard Macro vao ../../macros/
#     - LEF chi chan OBS den met4 (met5 trong sach cho Power Stripe muc Top)
#     - LIB xuat du 2 corner wc (ss 1.62V/125C) va bc (ff 1.98V/0C)
write_lef_abstract "../../macros/lef/${BLK}.lef" -stripe_pins -pg_pin_layers {met3 met4} -top_layer met4

set_analysis_view -setup {wc bc} -hold {wc bc}
write_timing_model -view wc "../../macros/lib/${BLK}_ss.lib"
write_timing_model -view bc "../../macros/lib/${BLK}_ff.lib"

write_stream "../../macros/gds/${BLK}.gds"

puts "=========================================================="
puts "  HOAN TAT HARD MACRO: $BLK"
puts "=========================================================="
exit
