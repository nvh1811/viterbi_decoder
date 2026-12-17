# =====================================================================
# INNOVUS COMMON UI 23.x - AUTO-LAYOUT GHEP 5 HARD MACRO MUC TOP
# Module: viterbi_top (5 Hard Macros: ctrl, in_buf, met_upd, sur_mem, trb)
# Cach chay (dung tai thu muc physical_design/):
#   innovus -stylus -files scripts/run_top.tcl
# =====================================================================

puts "=========================================================="
puts "  BAT DAU AUTO-LAYOUT MUC TOP: viterbi_top (5 HARD MACRO)"
puts "=========================================================="

file mkdir outputs
file mkdir reports

# 1. Kiem tra du file dau vao (netlist, SDC, 5 bo macro LEF/LIB/GDS)
foreach f {viterbi_netlis.v viterbi_sdc.sdc scripts/viterbi_top_mmmc.view} {
    if {![file exists $f]} {
        puts "ERROR: Khong tim thay $f trong physical_design/."
        puts "       Hay chay 'cd synthesis && genus -f synthesis.tcl' truoc!"
        exit 1
    }
}
foreach blk {ctrl in_buf met_upd sur_mem trb} {
    foreach p [list "macros/lef/${blk}.lef" "macros/lib/${blk}_ss.lib" "macros/lib/${blk}_ff.lib" "macros/gds/${blk}.gds"] {
        if {![file exists $p]} {
            puts "ERROR: Thieu file macro: $p"
            exit 1
        }
    }
}

# 2. Import Design (Sky130 9T + 5 Hard Macro LEF + Netlist + MMMC)
set_db init_power_nets  VDD
set_db init_ground_nets VSS

read_mmmc scripts/viterbi_top_mmmc.view
read_physical -lef { \
    ../lef/sky130_scl_9T.tlef \
    ../lef/sky130_scl_9T.lef \
    ../lef/sky130_scl_9T_phyCells.lef \
    macros/lef/ctrl.lef \
    macros/lef/in_buf.lef \
    macros/lef/met_upd.lef \
    macros/lef/sur_mem.lef \
    macros/lef/trb.lef \
}
read_netlist viterbi_netlis.v -top viterbi_top
init_design

# 3. Floorplan muc Top (Core = 146.74 x 165.60 um, Core-to-IO = 12.42 um)
#    Toan bo kich thuoc la boi so cua Sky130 CoreSite (0.46 x 4.14 um)
set_io_flow_flag 0
create_floorplan -site CoreSite -core_size 146.74 165.60 12.42 12.42 12.42 12.42

# Doc toa do goc Core thuc te sau khi Innovus snap grid
set cbox [join [get_db current_design .core_bbox]]
set cx0  [lindex $cbox 0]
set cy0  [lindex $cbox 1]
puts [format ">>> Core BBox: (%.2f, %.2f) -> (%.2f, %.2f)" \
    [lindex $cbox 0] [lindex $cbox 1] [lindex $cbox 2] [lindex $cbox 3]]

# 4. Dat 5 Hard Macro theo dung luong du lieu (co kenh trung tam 11.5 um)
#    +------------------+    +----------------------+
#    |  u_in_buf        |--->|      u_met_upd       |
#    +--------+---------+    +----------+-----------+
#             ^                         |
#    +--------+---------+               | (dec & pm)
#    |  u_ctrl          |               v
#    +------------------+    +----------------------+
#    |  u_sur_mem       |--->|        u_trb         |
#    +------------------+    +----------------------+
place_inst u_sur_mem [expr {$cx0 + 4.60}]  [expr {$cy0 + 4.14}]   r0
place_inst u_ctrl    [expr {$cx0 + 14.72}] [expr {$cy0 + 74.52}]  r0
place_inst u_in_buf  [expr {$cx0 + 14.72}] [expr {$cy0 + 120.06}] r0
place_inst u_trb     [expr {$cx0 + 73.60}] [expr {$cy0 + 4.14}]   r0
place_inst u_met_upd [expr {$cx0 + 73.60}] [expr {$cy0 + 82.80}]  r0

# Khoa cung vi tri 5 Hard Macro & tao Placement Halo 3.0 um quanh moi khoi
set_db [get_db insts -if {.base_cell.class == block}] .place_status fixed
create_place_halo -all_blocks -halo_deltas {3.0 3.0 3.0 3.0}

# 5. Dat chan I/O muc Top chuan luat met3 Sky130 (width=0.32, depth=0.80)
edit_pin -pin {clk rstn viterbi_enable input_data*} \
    -side LEFT  -layer met3 -pin_width 0.32 -pin_depth 0.80 \
    -spread_type CENTER -spacing 2.76 -fix_overlap 1 -fixed_pin
edit_pin -pin {output_data* output_done} \
    -side RIGHT -layer met3 -pin_width 0.32 -pin_depth 0.80 \
    -spread_type CENTER -spacing 2.76 -fix_overlap 1 -fixed_pin

# 6. Khai bao Global Nets TRUOC khi ve Power Ring & Stripes
#    (de add_stripes nhan dien PG pin VDD/VSS cua 5 Hard Macro va tu tha via4!)
connect_global_net VDD -type pg_pin -pin_base_name VDD -inst_base_name *
connect_global_net VDD -type tie_hi -all
connect_global_net VSS -type pg_pin -pin_base_name VSS -inst_base_name *
connect_global_net VSS -type tie_lo -all

# 7. Power Ring muc Top (met5 H / met4 V, width=1.8, spacing=1.8, offset=2.0)
#    Luat met5 Sky130: MINWIDTH >= 1.6, SPACING >= 1.6 -> 1.8/1.8 an toan 100%
add_rings -nets {VDD VSS} -type core_rings -follow core \
    -layer {top met5 bottom met5 left met4 right met4} \
    -width {top 1.8 bottom 1.8 left 1.8 right 1.8} \
    -spacing {top 1.8 bottom 1.8 left 1.8 right 1.8} \
    -offset {top 2.0 bottom 2.0 left 2.0 right 2.0}

# 8. Power Stripes muc Top:
#    - 1 cap Stripe doc met4 chay giua kenh truc (dx = 66.2..69.4) noi toan bo follow-pin
#    - 3 cap Stripe ngang met5 chay qua ca 5 macro (tha via4 xuong stripe met4 1.2 um cua 5 macro)
set_db add_stripes_ignore_block_check false
set_db add_stripes_break_at none
set_db add_stripes_spacing_type edge_to_edge
set_db add_stripes_stacked_via_top_layer met5
set_db add_stripes_stacked_via_bottom_layer met1
set_db add_stripes_orthogonal_only true
set_db add_stripes_allow_jog { padcore_ring block_ring }
set_db add_stripes_skip_via_on_pin { standardcell }
set_db add_stripes_skip_via_on_wire_shape { noshape }

# 8a. 1 cap vertical met4 stripe giua kenh truc (tranh hoan toan 5 macro)
add_stripes -nets {VDD VSS} -layer met4 -direction vertical \
    -width 1.2 -spacing 0.8 -number_of_sets 1 \
    -start_from left -start_offset 66.2 \
    -switch_layer_over_obs false -max_same_layer_jog_length 2 \
    -pad_core_ring_top_layer_limit met5 -pad_core_ring_bottom_layer_limit met1 \
    -block_ring_top_layer_limit met5 -block_ring_bottom_layer_limit met1 \
    -use_wire_group 0 -snap_wire_center_to_grid none

# 8b. 3 cap horizontal met5 stripe cat ngang ca 5 macro (duoi, giua, tren)
set_db add_stripes_stacked_via_bottom_layer met4
foreach y_off {26.0 92.0 134.0} {
    add_stripes -nets {VDD VSS} -layer met5 -direction horizontal \
        -width 1.8 -spacing 1.8 -number_of_sets 1 \
        -start_from bottom -start_offset $y_off \
        -switch_layer_over_obs false -max_same_layer_jog_length 2 \
        -pad_core_ring_top_layer_limit met5 -pad_core_ring_bottom_layer_limit met1 \
        -block_ring_top_layer_limit met5 -block_ring_bottom_layer_limit met1 \
        -use_wire_group 0 -snap_wire_center_to_grid none
}

# Dam bao tha du via4 tai moi diem giao met5 <-> met4 (Ring, Spine va 5 Macro)
update_power_vias -add_vias 1 -top_layer met5 -bottom_layer met4 -nets {VDD VSS}

# Special Route noi core_pin (follow-pin cho std cell) va block_pin con sot
set_db route_special_via_connect_to_shape { stripe ring }
route_special -connect { block_pin core_pin } \
    -layer_change_range { met1(1) met5(5) } \
    -block_pin_target nearest_target \
    -core_pin_target first_after_row_end \
    -allow_jogging 1 \
    -crossover_via_layer_range { met1(1) met5(5) } \
    -nets { VDD VSS } \
    -allow_layer_change 1 \
    -target_via_layer_range { met1(1) met5(5) }

write_db outputs/floorplanning

# 9. Cho phep routing muc Top dung du 5 lop kim loai met1..met5
set_db design_top_routing_layer met5

# 10. Placement (std cell / buffer muc Top neu co) & CTS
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

# 12. Add Filler, cap nhat Global Nets cho buffer/filler moi & tu dong sua DRC
add_fillers -base_cells FILL64 FILL32 FILL16 FILL8 FILL4 FILL2 FILL1 -prefix FILLER
connect_global_net VDD -type pg_pin -pin_base_name VDD -inst_base_name *
connect_global_net VSS -type pg_pin -pin_base_name VSS -inst_base_name *
check_drc -out_file reports/drc_check_1.rpt

set drc_cnt [llength [get_db markers -if {.type == geometry}]]
if {$drc_cnt > 0} {
    puts ">>> Phat hien $drc_cnt loi DRC sau Add Filler -> chay lai route_design de sua..."
    set_db route_detail_end_iteration 35
    route_design
}

# 13. Extract RC & Post-Route OCV Timing (Setup + Hold)
reset_parasitics
extract_rc
set_db timing_analysis_type ocv
time_design -post_route
time_design -post_route -hold

# 14. Kiem tra DRC & Connectivity (dung -out_file de ghi day du bao cao)
check_drc          -out_file reports/report_drc.rpt
check_connectivity -out_file reports/report_connectivity.rpt

# 15. Xuat bao cao PPA, DB & Chup anh layout muc Top
report_power                    > reports/report_power.rpt
report_area                     > reports/report_area.rpt
report_gates                    > reports/report_gates.rpt
report_timing                   > reports/report_timing.rpt
report_timing -late  -max_paths 5 > reports/report_timing_setup.rpt
report_timing -early -max_paths 5 > reports/report_timing_hold.rpt
write_db outputs/postRouteOpt

catch {
    gui_show
    gui_fit
    gui_dump_picture "reports/layout_top.png" -format png
}

# 16. Xuat GDS tong hop cuoi cung viterbi.gds (gop 5 file GDS cua 5 Hard Macro)
write_stream viterbi.gds \
    -merge { \
        macros/gds/ctrl.gds \
        macros/gds/in_buf.gds \
        macros/gds/met_upd.gds \
        macros/gds/sur_mem.gds \
        macros/gds/trb.gds \
    }

puts "=========================================================="
puts "  HOAN TAT LAYOUT MUC TOP: physical_design/viterbi.gds"
puts "=========================================================="
exit
