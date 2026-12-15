# =====================================================================
# GENUS SCRIPT: TONG HOP MUC TOP viterbi_top VOI 5 HARD MACRO
# YEU CAU: Da chay xong layout 5 khoi con va xuat 5 file *_ss.lib vao
#          ../layout/macros/lib/
# Cach chay (dung tai thu muc syn/):
#   genus -f scripts/genus_top.tcl
# =====================================================================

set macro_blocks {ctrl in_buf met_upd sur_mem trb}
set macro_libs   {}

foreach blk $macro_blocks {
    set lib_path "../layout/macros/lib/${blk}_ss.lib"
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

read_sdc constraints/constrain.sdc

set_db syn_generic_effort high
set_db syn_map_effort     high
set_db syn_opt_effort     high

syn_generic
syn_map
syn_opt

file mkdir top/reports
file mkdir top/outputs

report_area                  > top/reports/area_report.txt
report_power                 > top/reports/power_report.txt
report_timing -max_paths 10  > top/reports/timing_report.txt
report_qor                   > top/reports/qor_summary.txt

write_hdl > top/outputs/viterbi_top_netlist.v
write_sdc > top/outputs/viterbi_top.sdc

puts "=========================================================="
puts "  TONG HOP MUC TOP (MACRO) HOAN TAT -> syn/top/outputs/   "
puts "=========================================================="
exit
