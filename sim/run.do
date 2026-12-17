# =============================================================================
# File        : sim/run.do
# Mô tả       : Script chạy mô phỏng tự động trên ModelSim / QuestaSim
#               Đồng bộ cấu trúc thư mục chuẩn dự án:
#                 sim/work/do_{rtl,tb}* : Thư viện biên dịch tạm
#                 ../cov_store/         : Dữ liệu coverage (.ucdb) & báo cáo text
#                 ../coverage_html/     : Báo cáo coverage dạng HTML
# Cách dùng   :
#   1. Trên GUI (tại cửa sổ Transcript của QuestaSim):
#        cd D:/HUST/2026.1/VLSI/Viterbi_decoder/sim
#        do run.do                   ;# Chạy tb_viterbi_top (chế độ thường)
#        do run.do tb_ctrl           ;# Chạy unit test tb_ctrl
#        do run.do tb_ctrl cov       ;# Chạy tb_ctrl + thu thập & báo cáo coverage
#        do run.do cov               ;# Chạy tb_viterbi_top + coverage
#   2. Trong Terminal (batch mode):
#        vsim -c -do "do run.do tb_in_buf; quit -f"
#        vsim -c -do "do run.do tb_ctrl cov; quit -f"
# =============================================================================

# 1. Đọc tham số dòng lệnh: $1 = tên testbench (hoặc "cov"), $2 = "cov"
set TB_TOP   "tb_viterbi_top"
set COV_MODE 0

if {$argc >= 1} {
    if {[string equal -nocase $1 "cov"]} {
        set COV_MODE 1
    } else {
        set TB_TOP $1
    }
}
if {$argc >= 2 && [string equal -nocase $2 "cov"]} {
    set COV_MODE 1
}

set WORK_DIR    "work"
set COV_STORE   "../cov_store"
set COV_UCDB    "${COV_STORE}"
set COV_RPT_DIR "${COV_STORE}/reports"
set COV_HTML    "../coverage_html"

if {$COV_MODE == 1} {
    set RTL_LIB "${WORK_DIR}/do_rtl_cov"
    set TB_LIB  "${WORK_DIR}/do_tb_cov"
} else {
    set RTL_LIB "${WORK_DIR}/do_rtl"
    set TB_LIB  "${WORK_DIR}/do_tb"
}

file mkdir $WORK_DIR

# 2. Đóng phiên mô phỏng đang mở (tránh khóa thư viện khi chạy lại trên GUI)
catch {quit -sim}

# 3. Tạo thư viện biên dịch gọn trong sim/work/
if {[file exists $RTL_LIB]} {
    vdel -lib $RTL_LIB -all
}
vlib $RTL_LIB

if {![file exists $TB_LIB]} {
    vlib $TB_LIB
}

# 4. Đọc danh sách file RTL từ filelist.f và biên dịch chọn lọc
set rtl_files {}
if {[file exists filelist.f]} {
    set fp [open "filelist.f" r]
    while {[gets $fp line] >= 0} {
        set trimmed [string trim $line]
        if {[string match "../rtl/*" $trimmed]} {
            lappend rtl_files $trimmed
        }
    }
    close $fp
}

if {[file exists "../tb/tb_top/${TB_TOP}.v"]} {
    set tb_file "../tb/tb_top/${TB_TOP}.v"
} else {
    set tb_file "../tb/tests/${TB_TOP}.v"
}
set vlog_cov_opt "+cover=sbceft"

if {[catch {
    if {[llength $rtl_files] > 0 && [file exists $tb_file]} {
        if {$COV_MODE == 1} {
            eval vlog $vlog_cov_opt -timescale "1ns/1ps" -work $RTL_LIB $rtl_files
        } else {
            eval vlog -timescale "1ns/1ps" -work $RTL_LIB $rtl_files
        }
        vlog -timescale "1ns/1ps" -work $TB_LIB $tb_file
    } else {
        if {$COV_MODE == 1} {
            vlog $vlog_cov_opt -timescale "1ns/1ps" -work $TB_LIB -f filelist.f
        } else {
            vlog -timescale "1ns/1ps" -work $TB_LIB -f filelist.f
        }
    }
} compile_err]} {
    echo ">>> \[ERROR\] Bien dich that bai cho $TB_TOP:"
    echo $compile_err
    return -code error $compile_err
}

# 5. Khởi chạy mô phỏng (-onfinish stop để không thoát trước khi xuất báo cáo;
#    GUI dùng +acc, batch coverage dùng -fsmdebug, batch thường tối ưu sạch warning)
if {[batch_mode] == 0} {
    set vsim_cmd [list vsim -voptargs=+acc -onfinish stop -L $RTL_LIB -work $TB_LIB]
} elseif {$COV_MODE == 1} {
    set vsim_cmd [list vsim -voptargs=-fsmdebug -onfinish stop -L $RTL_LIB -work $TB_LIB]
} else {
    set vsim_cmd [list vsim -onfinish stop -L $RTL_LIB -work $TB_LIB]
}
if {$COV_MODE == 1} {
    lappend vsim_cmd -coverage
}
lappend vsim_cmd $TB_TOP

eval $vsim_cmd

# 6. Nếu ở chế độ đồ họa (GUI), chỉ thêm Waveform của DUT (ẩn biến đếm/chuỗi của testbench)
if {[batch_mode] == 0} {
    configure wave -signalnamewidth 1
    configure wave -timelineunits ns

    if {[find instances sim:/$TB_TOP/dut] ne ""} {
        add wave -noupdate -divider "DUT ($TB_TOP/dut)"
        add wave -noupdate sim:/$TB_TOP/dut/*

        # Tự động add thêm các khối con bên trong DUT (nếu có) theo từng group
        set sub_insts [find instances -recursive sim:/$TB_TOP/dut/*]
        foreach inst $sub_insts {
            set inst_path [lindex $inst 0]
            if {$inst_path ne "" && $inst_path ne "/$TB_TOP/dut"} {
                set grp_name [string map [list "/$TB_TOP/dut/" ""] $inst_path]
                catch {add wave -noupdate -group $grp_name sim:${inst_path}/*}
            }
        }
    } else {
        add wave -noupdate -divider "TESTBENCH ($TB_TOP)"
        add wave -noupdate -group "TB_$TB_TOP" sim:/$TB_TOP/*
    }
}

# 7. Chạy mô phỏng
if {$COV_MODE == 1} {
    file mkdir $COV_UCDB
    file mkdir $COV_RPT_DIR
    file mkdir $COV_HTML
    set ucdb_file "${COV_UCDB}/cov_${TB_TOP}.ucdb"
    coverage save -onexit $ucdb_file
}

run -all

if {[batch_mode] == 0} {
    wave zoom full
}

# 8. Lưu & xuất báo cáo coverage nếu bật chế độ cov
if {$COV_MODE == 1} {
    set ucdb_file "${COV_UCDB}/cov_${TB_TOP}.ucdb"
    coverage save $ucdb_file
    echo "=== COVERAGE SUMMARY ($TB_TOP/dut) ==="
    if {[find instances sim:/$TB_TOP/dut] ne ""} {
        catch {exec vcover report -summary -code bcesf -instance=/$TB_TOP/dut. $ucdb_file} rpt_summary
        echo $rpt_summary
        catch {exec vcover report -details -code bcesf -instance=/$TB_TOP/dut. -output ${COV_RPT_DIR}/cov_${TB_TOP}.txt $ucdb_file}
        catch {exec vcover report -html -output ${COV_HTML}/${TB_TOP} -details -code bcesf -instance=/$TB_TOP/dut. $ucdb_file}
    } else {
        catch {exec vcover report -summary -code bcesf $ucdb_file} rpt_summary
        echo $rpt_summary
        catch {exec vcover report -details -code bcesf -output ${COV_RPT_DIR}/cov_${TB_TOP}.txt $ucdb_file}
    }
    echo ">>> Da luu UCDB: $ucdb_file"
}

if {[batch_mode] == 1} {
    quit -f
}
