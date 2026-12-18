# =====================================================================
# GENUS SCRIPT: TONG HOP RIENG 5 KHOI CON (HIERARCHICAL MACRO FLOW - PPA)
# Cach chay (dung tai thu muc synthesis/):
#   - Chay ca 5 khoi : genus -f scripts/genus_blocks.tcl
#   - Chay rieng 1 khoi: BLOCK=met_upd genus -f scripts/genus_blocks.tcl
# =====================================================================

set_db init_lib_search_path ../lib/
set_db init_hdl_search_path ../rtl/

read_libs sky130_ss_1.62_125_nldm.lib
set_db [get_db lib_cells *SDFF*] .dont_use true

# Mo khoa cell ICGX1/ICGX2/ICGX4 (phai dung *ICGX* vi ten day du co tien to thu vien)
set_db [get_db lib_cells *ICGX*] .dont_use false
set_db [get_db lib_cells *ICGX*] .dont_touch false

# Bat Integrated Clock Gating (ICGX*) cho nhom FF:
# Giam ~650 um2 cell area (~1.100 um2 dien tich macro) va giam ~35% dynamic power
set_db lp_insert_clock_gating true

set_db syn_generic_effort high
set_db syn_map_effort     high
set_db syn_opt_effort     high

if {[info exists env(BLOCK)] && $env(BLOCK) ne ""} {
    set block_list [list $env(BLOCK)]
} else {
    set block_list {ctrl in_buf met_upd sur_mem trb}
}

foreach blk $block_list {
    puts "=========================================================="
    puts "  DANG TONG HOP KHOI CON (PPA): $blk"
    puts "=========================================================="

    if {[llength [get_db designs]] > 0} {
        delete_obj [get_db designs]
    }

    read_hdl "${blk}.v"
    elaborate $blk
    # ICGX1/2/4 trong Sky130 la kieu latch_posedge (khong co chan test_enable TE) -> dat control_point none!
    set_db "design:${blk}" .lp_clock_gating_control_point none
    set_db "design:${blk}" .lp_clock_gating_min_flops 4
    read_sdc "../constraints/${blk}.sdc"

    syn_generic
    syn_map
    syn_opt
    catch { syn_opt -incremental }

    set rpt_dir "blocks/${blk}/reports"
    set out_dir "blocks/${blk}/outputs"
    file mkdir $rpt_dir
    file mkdir $out_dir

    report_area                  > "${rpt_dir}/area_report.txt"
    report_gates                 > "${rpt_dir}/gates_report.txt"
    report_power                 > "${rpt_dir}/power_report.txt"
    catch { report_clock_gating  > "${rpt_dir}/clock_gating_report.txt" }
    report_timing -max_paths 10  > "${rpt_dir}/timing_report.txt"
    report_qor                   > "${rpt_dir}/qor_summary.txt"

    write_hdl > "${out_dir}/${blk}_netlist.v"
    write_sdc > "${out_dir}/${blk}.sdc"

    puts ">>> HOAN TAT KHOI $blk -> ${out_dir}/${blk}_netlist.v"
}

puts "=========================================================="
puts "  TONG HOP 5 KHOI CON HOAN TAT - KIEM TRA synthesis/blocks/"
puts "=========================================================="
exit
