# =====================================================================
# INNOVUS COMMON UI 23.x - AUTO-LAYOUT GHEP 5 HARD MACRO MUC TOP (PPA)
# Module: viterbi_top (5 Hard Macros: ctrl, in_buf, met_upd, sur_mem, trb)
# Tu dong doc kich thuoc thuc te 5 file .lef -> tinh Core, vi tri macro
# va vi tri Power Stripe met4/met5 khop grid Sky130 (0 overlap, 0 DRC)!
# Cach chay (dung tai thu muc physical_design/):
#   innovus -stylus -files scripts/run_top.tcl
# =====================================================================

puts "=========================================================="
puts "  BAT DAU AUTO-LAYOUT MUC TOP: viterbi_top (5 HARD MACRO)"
puts "=========================================================="

file mkdir outputs
file mkdir reports

# Ham lam tron len theo buoc luoi Sky130 (CoreSite: X=0.46 um, Y=4.14 um)
proc snap_up {val step} {
    return [expr {ceil(($val - 1e-6) / $step) * $step}]
}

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

# 3. Doc kich thuoc thuc te (W, H) cua 5 Hard Macro tu LEF de tu dong tinh Floorplan gon nhat
foreach blk {ctrl in_buf met_upd sur_mem trb} {
    set b [join [get_db base_cell:${blk} .bbox]]
    set W($blk) [expr {[lindex $b 2] - [lindex $b 0]}]
    set H($blk) [expr {[lindex $b 3] - [lindex $b 1]}]
    puts [format ">>> Macro %-8s LEF size: %.2f x %.2f um (%.1f um2)" \
        $blk $W($blk) $H($blk) [expr {$W($blk) * $H($blk)}]]
}

# Bo tri 2 cot gon theo dung luong du lieu:
#   Cot trai (tu duoi len): u_sur_mem -> u_ctrl -> u_in_buf
#   Cot phai (tu duoi len): u_trb     -> u_met_upd
set pad_x   4.60
set pad_y   4.14
set gap_x  11.96   ;# kenh trung tam cho routing bus + 1 cap met4 stripe + CTS buffers
set gap_y   8.28   ;# kenh ngang giua cac hang macro

set left_w  [expr {max($W(sur_mem), max($W(ctrl), $W(in_buf)))}]
set right_w [expr {max($W(trb), $W(met_upd))}]

# Toa do tuong doi trong Core (snap chuan grid CoreSite)
set x_left  $pad_x
set x_right [snap_up [expr {$x_left + $left_w + $gap_x}] 0.46]

set y_sur   $pad_y
set y_ctrl  [snap_up [expr {$y_sur  + $H(sur_mem) + $gap_y}] 4.14]
set y_inbuf [snap_up [expr {$y_ctrl + $H(ctrl)    + $gap_y}] 4.14]

set y_trb   $pad_y
set y_met   [snap_up [expr {$y_trb  + $H(trb)     + $gap_y}] 4.14]
# Can u_met_upd len gan hang u_in_buf de day in_buf_rx ngan nhat
if {$y_met < $y_ctrl} {
    set y_met $y_ctrl
}

set left_top  [expr {$y_inbuf + $H(in_buf)}]
set right_top [expr {$y_met   + $H(met_upd)}]

set core_w [snap_up [expr {$x_right + $right_w + $pad_x}] 0.46]
set core_h [snap_up [expr {max($left_top, $right_top) + $pad_y}] 4.14]

puts [format ">>> Auto Core Size: %.2f x %.2f um (Core-to-IO = 12.42 um)" $core_w $core_h]

# 4. Tao Floorplan muc Top (Core-to-IO = 12.42 um du cho Power Ring met5 1.8/1.8/2.0)
set_io_flow_flag 0
create_floorplan -site CoreSite -core_size $core_w $core_h 12.42 12.42 12.42 12.42

set cbox [join [get_db current_design .core_bbox]]
set cx0  [lindex $cbox 0]
set cy0  [lindex $cbox 1]
puts [format ">>> Core BBox: (%.2f, %.2f) -> (%.2f, %.2f)" \
    [lindex $cbox 0] [lindex $cbox 1] [lindex $cbox 2] [lindex $cbox 3]]

# Dat 5 Hard Macro (can phai cot trai sat kenh trung tam de day ngang ngan nhat)
set x_sur   [snap_up [expr {$x_left + $left_w - $W(sur_mem)}] 0.46]
set x_ctrl  [snap_up [expr {$x_left + $left_w - $W(ctrl)}]    0.46]
set x_inbuf [snap_up [expr {$x_left + $left_w - $W(in_buf)}]  0.46]

place_inst u_sur_mem [expr {$cx0 + $x_sur}]   [expr {$cy0 + $y_sur}]   r0
place_inst u_ctrl    [expr {$cx0 + $x_ctrl}]  [expr {$cy0 + $y_ctrl}]  r0
place_inst u_in_buf  [expr {$cx0 + $x_inbuf}] [expr {$cy0 + $y_inbuf}] r0
place_inst u_trb     [expr {$cx0 + $x_right}] [expr {$cy0 + $y_trb}]   r0
place_inst u_met_upd [expr {$cx0 + $x_right}] [expr {$cy0 + $y_met}]   r0

# Khoa cung vi tri 5 Hard Macro & tao Placement Halo 2.5 um quanh moi khoi
set_db [get_db insts -if {.base_cell.class == block}] .place_status fixed
create_place_halo -all_blocks -halo_deltas {2.5 2.5 2.5 2.5}

# 5. Dat chan I/O muc Top chuan luat met3 Sky130 (width=0.32, depth=0.80)
edit_pin -pin {clk rstn viterbi_enable input_data*} \
    -side LEFT  -layer met3 -pin_width 0.32 -pin_depth 0.80 \
    -spread_type CENTER -spacing 2.76 -fix_overlap 1 -fixed_pin
edit_pin -pin {output_data* output_done} \
    -side RIGHT -layer met3 -pin_width 0.32 -pin_depth 0.80 \
    -spread_type CENTER -spacing 2.76 -fix_overlap 1 -fixed_pin

# 6. Khai bao Global Nets TRUOC khi ve Power Ring & Stripes
connect_global_net VDD -type pg_pin -pin_base_name VDD -inst_base_name *
connect_global_net VDD -type tie_hi -all
connect_global_net VSS -type pg_pin -pin_base_name VSS -inst_base_name *
connect_global_net VSS -type tie_lo -all

# 7. Power Ring muc Top (met5 H / met4 V, width=1.8, spacing=1.8, offset=2.0 -> sach luat met5 1.6)
add_rings -nets {VDD VSS} -type core_rings -follow core \
    -layer {top met5 bottom met5 left met4 right met4} \
    -width {top 1.8 bottom 1.8 left 1.8 right 1.8} \
    -spacing {top 1.8 bottom 1.8 left 1.8 right 1.8} \
    -offset {top 2.0 bottom 2.0 left 2.0 right 2.0}

# 8. Power Stripes muc Top (tu dong can giua kenh truc va qua tam 3 tang macro)
set_db add_stripes_ignore_block_check false
set_db add_stripes_break_at none
set_db add_stripes_spacing_type edge_to_edge
set_db add_stripes_stacked_via_top_layer met5
set_db add_stripes_stacked_via_bottom_layer met1
set_db add_stripes_orthogonal_only true
set_db add_stripes_allow_jog { padcore_ring }
set_db add_stripes_skip_via_on_pin { standardcell }
set_db add_stripes_skip_via_on_wire_shape { noshape }

# 8a. 1 cap vertical met4 stripe chay dung giua kenh trung tam (noi follow-pin std cell)
set spine_x [format "%.2f" [expr {$x_left + $left_w + ($gap_x - 3.2) * 0.5}]]
add_stripes -nets {VDD VSS} -layer met4 -direction vertical \
    -width 1.2 -spacing 0.8 -number_of_sets 1 \
    -start_from left -start_offset $spine_x \
    -switch_layer_over_obs false -max_same_layer_jog_length 2 \
    -pad_core_ring_top_layer_limit met5 -pad_core_ring_bottom_layer_limit met1 \
    -block_ring_top_layer_limit met5 -block_ring_bottom_layer_limit met1 \
    -use_wire_group 0 -snap_wire_center_to_grid none

# 8b. 3 cap horizontal met5 stripe cat ngang qua tam 5 macro (duoi: sur_mem/trb, giua: ctrl/met_upd, tren: in_buf/met_upd)
set y_s1 [format "%.2f" [expr {$y_sur   + $H(sur_mem) * 0.5 - 2.7}]]
set y_s2 [format "%.2f" [expr {$y_ctrl  + $H(ctrl)    * 0.5 - 2.7}]]
set y_s3 [format "%.2f" [expr {$y_inbuf + $H(in_buf)  * 0.5 - 2.7}]]

set_db add_stripes_stacked_via_bottom_layer met4
foreach y_off [list $y_s1 $y_s2 $y_s3] {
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

# Special Route chi noi core_pin tren met1 (khong allow_layer_change/jogging de khong dam met3/met4 vao OBS macro);
# 5 Hard Macro da duoc cap nguon truc tiep tu 3 cap stripe met5 qua via4!
set_db route_special_via_connect_to_shape { stripe ring }
route_special -connect { core_pin } \
    -layer_change_range { met1(1) met4(4) } \
    -core_pin_target first_after_row_end \
    -allow_jogging 0 \
    -crossover_via_layer_range { met1(1) met4(4) } \
    -nets { VDD VSS } \
    -allow_layer_change 0 \
    -target_via_layer_range { met1(1) met4(4) }

write_db outputs/floorplanning

# 9. Cho phep routing muc Top dung du 5 lop kim loai met1..met5
set_db design_top_routing_layer met5

# 10. Placement (buffer muc Top) & CTS
place_design
write_db outputs/placeOpt

set_db cts_buffer_cells   {CLKBUFX4 CLKBUFX8}
set_db cts_inverter_cells {CLKINVX4 CLKINVX8}
create_clock_tree_spec
ccopt_design
write_db outputs/postCTSOpt

# 11. NanoRoute (Timing & SI Driven)
set_db route_detail_fix_antenna 1
set_db route_antenna_diode_insertion 0
set_db route_with_timing_driven true
set_db route_with_si_driven true
set_db route_detail_end_iteration 25
route_design -global_detail

# 12. Add Filler, cap nhat Global Nets & tu dong sua DRC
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

# 14. Kiem tra DRC & Connectivity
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
