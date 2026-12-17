# =====================================================================
# GENUS SCRIPT: TONG HOP MUC TOP viterbi_top VOI 5 HARD MACRO
# YEU CAU: Da chay xong layout 5 khoi con va xuat 5 file *_ss.lib vao
#          ../physical_design/macros/lib/
# Cach chay (dung tai thu muc synthesis/):
#   genus -f synthesis.tcl
# =====================================================================

set macro_blocks {ctrl in_buf met_upd sur_mem trb}
set macro_libs   {}

foreach blk $macro_blocks {
    set lib_path "../physical_design/macros/lib/${blk}_ss.lib"
    if {![file exists $lib_path]} {
        puts "ERROR: Khong tim thay file timing macro: $lib_path"
        puts "       Hay chay xong Pha 1 layout cho khoi $blk va xuat ${blk}_ss.lib truoc!"
        exit 1
    }
    lappend macro_libs $lib_path
}

set_db init_hdl_search_path ../rtl/

# Nap thu vien standard cell Sky130 + 5 file .lib cua 5 Hard Macro
read_libs [concat [list ../lib/sky130_ss_1.62_125_nldm.lib] $macro_libs]
set_db [get_db lib_cells *SDFF*] .dont_use true

# Chi doc viterbi_top.v (khong doc RTL 5 khoi con de Genus giu chung la Hard Macro)
read_hdl viterbi_top.v
elaborate viterbi_top

# Giu nguyen 5 instance macro, khong cho Genus sua/xoa
set_db [get_db insts u_*] .dont_touch true

read_sdc ../constraints/constraints.sdc

set_db syn_generic_effort high
set_db syn_map_effort     high
set_db syn_opt_effort     high

# viterbi_top la netlist structural chi gom 5 Hard Macro da map san (khong co glue logic RTL),
# nen Genus da nhan la mapped -> chi chay syn_opt de toi uu timing/buffer giua 5 macro.
syn_opt

file mkdir reports
file mkdir outputs

report_area                  > reports/area_report.txt
report_power                 > reports/power_report.txt
report_timing -max_paths 10  > reports/timing_report.txt
report_qor                   > reports/qor_summary.txt

write_hdl > outputs/viterbi_top_netlist.v
write_sdc > outputs/viterbi_top.sdc

# Tu dong copy netlist & SDC sang physical_design/ theo dung cau truc chuan
file copy -force outputs/viterbi_top_netlist.v ../physical_design/viterbi_netlis.v
file copy -force outputs/viterbi_top.sdc       ../physical_design/viterbi_sdc.sdc

puts "=========================================================="
puts "  TONG HOP MUC TOP (MACRO) HOAN TAT -> synthesis/outputs/ "
puts "  Da copy sang ../physical_design/viterbi_netlis.v & .sdc "
puts "=========================================================="
exit
