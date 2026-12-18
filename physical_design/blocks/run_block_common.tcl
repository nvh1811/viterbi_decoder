# =====================================================================
# INNOVUS COMMON UI 23.x - MASTER AUTO-LAYOUT SCRIPT CHO 5 MACRO CON (PPA)
# Kien truc: Register-Exchange 6-bit + PM 3-bit + Clock Gating ICGX*
# - Kich thuoc Core toi uu chinh xac theo Sky130 CoreSite (0.46 x 4.14 um)
# - Le 1.84 um + Ring 0.52/0.30/0.20 (tong 1.54 um, du rong cho via3 M3M4_PR 0.38 um)
# - Tong dien tich 5 Hard Macro LEF ~ 6.624 um2 (< 7.000 um2 ke ca CTS Top!)
# - Dat Pin bang -spread_type RANGE dung chieu CLOCKWISE tren ca 4 canh (cach goc 2.8 um)
# =====================================================================

if {![info exists BLK] || $BLK eq ""} {
    set BLK [file tail [pwd]]
}

puts "=========================================================="
puts "  BAT DAU AUTO-LAYOUT HARD MACRO (PPA): $BLK"
puts "=========================================================="

# 1. Kich thuoc Core chinh xac boi so CoreSite (0.46 x 4.14 um) khop dien tich cell ICG thuc te
#    ctrl=371, in_buf=718, met_upd=1590, sur_mem=1154, trb=800 um2
switch -exact -- $BLK {
    "ctrl" {
        set CW        20.70
        set CH        20.70
        set N_STRIPES 1
    }
    "in_buf" {
        set CW        28.52
        set CH        28.98
        set N_STRIPES 1
    }
    "met_upd" {
        set CW        44.16
        set CH        41.40
        set N_STRIPES 1
    }
    "sur_mem" {
        set CW        35.88
        set CH        37.26
        set N_STRIPES 1
    }
    "trb" {
        set CW        28.98
        set CH        33.12
        set N_STRIPES 1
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

# Mo khoa *ICGX* trong Innovus de CTS/Opt resize sach neu can
catch {
    set_db [get_db base_cells *ICGX*] .dont_use false
    set_db [get_db base_cells *ICGX*] .dont_touch false
}

# 3. Floorplan gon chinh xac (le 1.84 um = 4x0.46 um, tong 5 macro LEF = 6.624 um2)
set_io_flow_flag 0
create_floorplan -site CoreSite -core_size $CW $CH 1.84 1.84 1.84 1.84

# Doc kich thuoc Die thuc te de dat pin cach 4 goc >= 2.80 um (tranh cham vong nguon met3!)
set dbox [join [get_db current_design .bbox]]
set dx0  [lindex $dbox 0]
set dy0  [lindex $dbox 1]
set dx1  [lindex $dbox 2]
set dy1  [lindex $dbox 3]
set ins  2.80

# 4. Dat Pin chuan luat Sky130 (-spread_type RANGE theo DUNG CHIEU CLOCKWISE cua Innovus):
#    LEFT:   (dx0, dy0+ins) -> (dx0, dy1-ins)
#    TOP:    (dx0+ins, dy1) -> (dx1-ins, dy1)
#    RIGHT:  (dx1, dy1-ins) -> (dx1, dy0+ins)
#    BOTTOM: (dx1-ins, dy0) -> (dx0+ins, dy0)
set_db assign_pins_edit_in_batch true
switch -exact -- $BLK {
    "ctrl" {
        edit_pin -pin {clk rstn viterbi_enable output_done} \
            -side LEFT  -layer met3 -pin_width 0.32 -pin_depth 0.80 \
            -spread_type RANGE -start [list $dx0 [expr {$dy0 + $ins}]] -end [list $dx0 [expr {$dy1 - $ins}]] \
            -fix_overlap 1 -fixed_pin
        edit_pin -pin {in_buf_load_flag met_upd_init_flag met_upd_en} \
            -side TOP   -layer met2 -pin_width 0.16 -pin_depth 0.50 \
            -spread_type RANGE -start [list [expr {$dx0 + $ins}] $dy1] -end [list [expr {$dx1 - $ins}] $dy1] \
            -fix_overlap 1 -fixed_pin
        edit_pin -pin {trb_out_flag} \
            -side RIGHT -layer met3 -pin_width 0.32 -pin_depth 0.80 \
            -spread_type RANGE -start [list $dx1 [expr {$dy1 - $ins}]] -end [list $dx1 [expr {$dy0 + $ins}]] \
            -fix_overlap 1 -fixed_pin
    }
    "in_buf" {
        edit_pin -pin {input_data* clk} \
            -side LEFT   -layer met3 -pin_width 0.32 -pin_depth 0.80 \
            -spread_type RANGE -start [list $dx0 [expr {$dy0 + $ins}]] -end [list $dx0 [expr {$dy1 - $ins}]] \
            -fix_overlap 1 -fixed_pin
        edit_pin -pin {met_upd_rx*} \
            -side RIGHT  -layer met3 -pin_width 0.32 -pin_depth 0.80 \
            -spread_type RANGE -start [list $dx1 [expr {$dy1 - $ins}]] -end [list $dx1 [expr {$dy0 + $ins}]] \
            -fix_overlap 1 -fixed_pin
        edit_pin -pin {ctrl_load_flag ctrl_shift_en} \
            -side BOTTOM -layer met2 -pin_width 0.16 -pin_depth 0.50 \
            -spread_type RANGE -start [list [expr {$dx1 - $ins}] $dy0] -end [list [expr {$dx0 + $ins}] $dy0] \
            -fix_overlap 1 -fixed_pin
    }
    "met_upd" {
        edit_pin -pin {clk ctrl_init_flag ctrl_en init_rx* in_buf_rx*} \
            -side LEFT   -layer met3 -pin_width 0.32 -pin_depth 0.80 \
            -spread_type RANGE -start [list $dx0 [expr {$dy0 + $ins}]] -end [list $dx0 [expr {$dy1 - $ins}]] \
            -fix_overlap 1 -fixed_pin
        edit_pin -pin {sur_mem_dec* trb_pm*} \
            -side BOTTOM -layer met2 -pin_width 0.16 -pin_depth 0.50 \
            -spread_type RANGE -start [list [expr {$dx1 - $ins}] $dy0] -end [list [expr {$dx0 + $ins}] $dy0] \
            -fix_overlap 1 -fixed_pin
    }
    "sur_mem" {
        edit_pin -pin {clk ctrl_en} \
            -side LEFT  -layer met3 -pin_width 0.32 -pin_depth 0.80 \
            -spread_type RANGE -start [list $dx0 [expr {$dy0 + $ins}]] -end [list $dx0 [expr {$dy1 - $ins}]] \
            -fix_overlap 1 -fixed_pin
        edit_pin -pin {met_upd_dec*} \
            -side TOP   -layer met2 -pin_width 0.16 -pin_depth 0.50 \
            -spread_type RANGE -start [list [expr {$dx0 + $ins}] $dy1] -end [list [expr {$dx1 - $ins}] $dy1] \
            -fix_overlap 1 -fixed_pin
        edit_pin -pin {trb_hist*} \
            -side RIGHT -layer met3 -pin_width 0.32 -pin_depth 0.80 \
            -spread_type RANGE -start [list $dx1 [expr {$dy1 - $ins}]] -end [list $dx1 [expr {$dy0 + $ins}]] \
            -fix_overlap 1 -fixed_pin
    }
    "trb" {
        edit_pin -pin {sur_mem_hist*} \
            -side LEFT  -layer met3 -pin_width 0.32 -pin_depth 0.80 \
            -spread_type RANGE -start [list $dx0 [expr {$dy0 + $ins}]] -end [list $dx0 [expr {$dy1 - $ins}]] \
            -fix_overlap 1 -fixed_pin
        edit_pin -pin {clk rstn ctrl_out_flag met_upd_pm*} \
            -side TOP   -layer met2 -pin_width 0.16 -pin_depth 0.50 \
            -spread_type RANGE -start [list [expr {$dx0 + $ins}] $dy1] -end [list [expr {$dx1 - $ins}] $dy1] \
            -fix_overlap 1 -fixed_pin
        edit_pin -pin {output_data*} \
            -side RIGHT -layer met3 -pin_width 0.32 -pin_depth 0.80 \
            -spread_type RANGE -start [list $dx1 [expr {$dy1 - $ins}]] -end [list $dx1 [expr {$dy0 + $ins}]] \
            -fix_overlap 1 -fixed_pin
    }
}
set_db assign_pins_edit_in_batch false

# 5. Global Nets (phai khai bao TRUOC khi ve Power Ring/Stripe)
connect_global_net VDD -type pg_pin -pin_base_name VDD -inst_base_name *
connect_global_net VDD -type tie_hi -all
connect_global_net VSS -type pg_pin -pin_base_name VSS -inst_base_name *
connect_global_net VSS -type tie_lo -all

# 6. Power Ring gon chuan (met3 H / met4 V, 0.52/0.30/0.20 -> tong 1.54 um trong le 1.84 um, du rong cho via3 M3M4_PR!)
add_rings -nets {VDD VSS} -type core_rings -follow core \
    -layer {top met3 bottom met3 left met4 right met4} \
    -width {top 0.52 bottom 0.52 left 0.52 right 0.52} \
    -spacing {top 0.30 bottom 0.30 left 0.30 right 0.30} \
    -offset {top 0.20 bottom 0.20 left 0.20 right 0.20}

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

set cw 30.0
if {![catch {set cbox [join [get_db current_design .core_bbox]]}] && [llength $cbox] >= 4} {
    set cw [expr {[lindex $cbox 2] - [lindex $cbox 0]}]
}

set s_off [format "%.2f" [expr {$cw * 0.50 - 1.5}]]
add_stripes -nets {VDD VSS} -layer met4 -direction vertical \
    -width 1.2 -spacing 0.6 -number_of_sets 1 \
    -start_from left -start_offset $s_off \
    -switch_layer_over_obs false -max_same_layer_jog_length 2 \
    -pad_core_ring_top_layer_limit met4 -pad_core_ring_bottom_layer_limit met1 \
    -block_ring_top_layer_limit met4 -block_ring_bottom_layer_limit met1 \
    -use_wire_group 0 -snap_wire_center_to_grid none

# 8. Special Route (Follow Pins -> Stripe/Ring, gioi han met1..met4)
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

# 9. Gioi han routing tin hieu toi da den met3 (chua met4-met5 cho muc Top)
set_db design_top_routing_layer met3

# 10. Placement & CTS
place_opt_design
write_db outputs/placeOpt

set_db cts_buffer_cells   {CLKBUFX4 CLKBUFX8}
set_db cts_inverter_cells {CLKINVX4 CLKINVX8}
create_clock_tree_spec
clock_opt_design
write_db outputs/postCTSOpt

# 11. NanoRoute (Timing & SI Driven)
set_db route_detail_fix_antenna 1
set_db route_antenna_diode_insertion 0
set_db route_with_timing_driven true
set_db route_with_si_driven true
set_db route_detail_end_iteration 25
route_design -global_detail

# 12. Add Filler & Fix DRC (neu con)
add_fillers -base_cells FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1 -prefix FILLER
check_drc -out_file reports/drc_check_1.rpt

set drc_cnt [llength [get_db markers -if {.type == geometry}]]
if {$drc_cnt > 0} {
    puts ">>> Phat hien $drc_cnt loi DRC sau Add Filler -> chay lai route_design de sua..."
    set_db route_detail_end_iteration 35
    route_design
}

# 13. Extract RC, Post-Route Timing & Final Verification
reset_parasitics
extract_rc
set_db timing_analysis_type ocv
time_design -post_route
time_design -post_route -hold

check_drc          -out_file reports/report_drc.rpt
check_connectivity -out_file reports/report_connectivity.rpt

# 14. Xuat bao cao PPA, DB & Chup anh layout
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

# 15. Xuat du 4 file Hard Macro vao ../../macros/
write_lef_abstract "../../macros/lef/${BLK}.lef" -stripe_pins -pg_pin_layers {met3 met4} -top_layer met4

set_analysis_view -setup {wc bc} -hold {wc bc}
write_timing_model -view wc "../../macros/lib/${BLK}_ss.lib"
write_timing_model -view bc "../../macros/lib/${BLK}_ff.lib"

write_stream "../../macros/gds/${BLK}.gds"

puts "=========================================================="
puts "  HOAN TAT HARD MACRO (PPA): $BLK"
puts "=========================================================="
exit
