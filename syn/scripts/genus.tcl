set_db init_lib_search_path ../lib/
set_db init_hdl_search_path ../rtl/

read_libs sky130_ss_1.62_125_nldm.lib

set_db [get_db lib_cells *SDFF*] .dont_use true

# Mo khoa cell ICGX* (trong file .lib dang dat mac dinh dont_use/dont_touch = true)
set_db [get_db base_cells ICGX*] .dont_use false
set_db [get_db base_cells ICGX*] .dont_touch false

# Bat chen clock gating tu dong (ICG) de giam power va mux hoi tiep o thanh ghi
set_db lp_insert_clock_gating true

read_hdl { viterbi_top.v in_buf.v met_upd.v sur_mem.v trb.v ctrl.v }

elaborate viterbi_top

read_sdc constraints/constrain.sdc

set_db syn_generic_effort high
set_db syn_map_effort high
set_db syn_opt_effort high

syn_generic
syn_map
syn_opt

file mkdir reports
file mkdir outputs

report_area         > reports/area_report.txt
report_power        > reports/power_report.txt
report_clock_gating > reports/clock_gating_report.txt
report_timing -max_paths 10 > reports/timing_report.txt
report_qor          > reports/qor_summary.txt

write_hdl > outputs/viterbi_top_netlist.v
write_sdc > outputs/viterbi_top.sdc

puts "=========================================================="
puts "  TONG HOP HOAN TAT - KIEM TRA TRONG REPORTS VA OUTPUTS   "
puts "=========================================================="