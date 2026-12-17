# =============================================================================
# Makefile cho BTL Viterbi Decoder — Nhóm 9 VLSI
# Cấu trúc thư mục đầu ra chuẩn dự án:
#   sim/summary.txt           : Bảng tổng hợp PASS/FAIL toàn bộ testbench
#   sim/logs/{sim,cov,build}/ : Toàn bộ file log tách theo giai đoạn
#   sim/work/{rtl_lib,rtl_cov_lib,tb_lib,tb_cov_lib}/ : Thư viện biên dịch tạm
#   ../cov_store/             : Cơ sở dữ liệu coverage (.ucdb) & báo cáo text
#   ../coverage_html/         : Báo cáo Code Coverage dạng HTML xuất từ UCDB
#
# Cách dùng:
#   make                   : Chạy Top testbench (tb_viterbi_top)
#   make gui               : Mở giao diện Waveform QuestaSim (mặc định TB=tb_viterbi_top)
#   make unit TB=tb_in_buf : Chạy 1 unit testbench (hoặc: make tb_in_buf)
#   make all_unit          : Chạy toàn bộ 7 unit testbench và cập nhật sim/summary.txt
#   make regress           : Chạy toàn bộ 8 testbench (7 unit + top) & xuất sim/summary.txt
#   make cov TB=tb_ctrl    : Đo code coverage cho 1 TB -> ../cov_store/ & ../coverage_html/
#   make cov_all           : Chạy coverage tất cả TB & gộp -> ../cov_store/ & ../coverage_html/
#   make cov_merge         : Gộp các file ../cov_store/cov_*.ucdb -> ../coverage_html/
#   make summary           : Tổng hợp lại sim/summary.txt từ các log hiện có
#   make clean             : Xóa sạch logs/, work/, summary.txt, ../cov_store/, ../coverage_html/
#   make help              : Hiển thị hướng dẫn chi tiết
# =============================================================================

SHELL       := /bin/bash
.SHELLFLAGS := -o pipefail -c

# Cấu trúc thư mục kết quả (đồng bộ cây thư mục chuẩn dự án)
LOG_DIR     := logs
LOG_BUILD   := $(LOG_DIR)/build
LOG_SIM     := $(LOG_DIR)/sim
LOG_COV     := $(LOG_DIR)/cov
COV_STORE   := ../cov_store
COV_UCDB    := $(COV_STORE)
COV_RPT_DIR := $(COV_STORE)/reports
COV_HTML    := ../coverage_html
WORK_DIR    := work
RTL_LIB     := $(WORK_DIR)/rtl_lib
RTL_COV_LIB := $(WORK_DIR)/rtl_cov_lib
TB_LIB      := $(WORK_DIR)/tb_lib
TB_COV_LIB  := $(WORK_DIR)/tb_cov_lib
SUMMARY_TXT := summary.txt

FILELIST    := filelist.f
TB          ?= tb_viterbi_top
DUT_INST    ?= dut

# Cờ coverage & tùy chọn xuất báo cáo:
# - COV_TYPE        : thu thập đủ Statement, Branch, Condition, Expression, FSM, Toggle
# - COV_RPT         : mặc định lọc 5 hạng mục theo V-Plan (bcesf) cho cả text & HTML; đặt COV_RPT=bcesft nếu muốn cả Toggle
# - COV_PER_TB_HTML : 1 khi chạy lẻ `make cov`; 0 khi chạy `make cov_all` để chỉ giữ HTML gộp chính
COV_TYPE        ?= sbceft
COV_RPT         ?= bcesf
COV_PER_TB_HTML ?= 1

VLOG_FLAGS     := -timescale "1ns/1ps"
# Batch regression không dùng +acc để giữ tối ưu vopt và log sạch (0 Warning, 0 Suppressed)
VOPT_FLAGS_SIM :=
# Coverage dùng -fsmdebug để trích xuất đủ FSM coverage mà không phát sinh (vopt-10908)
VOPT_FLAGS_COV := -voptargs="-fsmdebug"
# GUI mode giữ +acc cho cửa sổ Waveform (WLF)
VOPT_FLAGS_GUI := -voptargs="+acc"

RTL_MODULES   := in_buf bmc acs met_upd sur_mem trb ctrl viterbi_top
RTL_COV_UNITS := in_buf bmc acs met_upd sur_mem trb ctrl
RTL_SRCS    := $(shell grep -E '^[[:space:]]*\.\./rtl/' $(FILELIST) 2>/dev/null | tr -d '\r')
UNIT_TESTS  := tb_in_buf tb_ctrl tb_bmc tb_acs tb_met_upd tb_sur_mem tb_trb
ALL_TESTS   := $(UNIT_TESTS) tb_viterbi_top
COV_TESTS   ?= $(ALL_TESTS)

.DEFAULT_GOAL := all
.PHONY: all help sim gui unit $(UNIT_TESTS) all_unit regress cov cov_unit cov_all cov_merge summary clean

# Kiểm tra log mô phỏng: 0 lỗi, 0 warning, 0 suppressed warning và đạt PASS 100%
define check_sim_log
	@if grep -Eq '\[FAIL\]|\[ERROR\]|TONG SO LOI|Errors: [1-9]|Warnings: [1-9]|Suppressed Warnings: [1-9]|\*\* Error|\*\* Fatal' "$(1)" || ! grep -Eq 'PASS 100%' "$(1)"; then \
		echo ">>> [RESULT] $(TB): FAIL (xem $(1))"; \
		exit 1; \
	else \
		echo ">>> [RESULT] $(TB): PASS"; \
	fi
endef

# Biên dịch Testbench $(TB) vào thư viện $(1), ghi log vào $(2) (chỉ compile 1 file TB nếu có)
define compile_tb_unit
	@mkdir -p $(LOG_BUILD) $(WORK_DIR)
	@if [ ! -d "$(1)" ]; then vlib $(1); fi
	@if [ -f "../tb/tb_top/$(TB).v" ]; then \
		echo "vlog $(VLOG_FLAGS) -work $(1) ../tb/tb_top/$(TB).v"; \
		vlog $(VLOG_FLAGS) -work $(1) ../tb/tb_top/$(TB).v > $(2) 2>&1 || { cat $(2); exit 1; }; \
	elif [ -f "../tb/tests/$(TB).v" ]; then \
		echo "vlog $(VLOG_FLAGS) -work $(1) ../tb/tests/$(TB).v"; \
		vlog $(VLOG_FLAGS) -work $(1) ../tb/tests/$(TB).v > $(2) 2>&1 || { cat $(2); exit 1; }; \
	else \
		echo "vlog $(VLOG_FLAGS) -work $(1) -f $(FILELIST)"; \
		vlog $(VLOG_FLAGS) -work $(1) -f $(FILELIST) > $(2) 2>&1 || { cat $(2); exit 1; }; \
	fi
endef

# Biên dịch RTL dùng chung (chỉ biên dịch lại khi file RTL hoặc filelist.f thay đổi)
$(RTL_LIB)/.stamp: $(RTL_SRCS) $(FILELIST)
	@mkdir -p $(LOG_BUILD) $(WORK_DIR)
	@if [ -d "$(RTL_LIB)" ]; then vdel -lib $(RTL_LIB) -all; fi
	@vlib $(RTL_LIB)
	@echo "vlog $(VLOG_FLAGS) -work $(RTL_LIB) <RTL_SRCS>"
	@vlog $(VLOG_FLAGS) -work $(RTL_LIB) $(RTL_SRCS) > $(LOG_BUILD)/rtl.log 2>&1 || { cat $(LOG_BUILD)/rtl.log; exit 1; }
	@touch $@

$(RTL_COV_LIB)/.stamp: $(RTL_SRCS) $(FILELIST)
	@mkdir -p $(LOG_BUILD) $(WORK_DIR)
	@if [ -d "$(RTL_COV_LIB)" ]; then vdel -lib $(RTL_COV_LIB) -all; fi
	@vlib $(RTL_COV_LIB)
	@echo "vlog +cover=$(COV_TYPE) $(VLOG_FLAGS) -work $(RTL_COV_LIB) <RTL_SRCS>"
	@vlog +cover=$(COV_TYPE) $(VLOG_FLAGS) -work $(RTL_COV_LIB) $(RTL_SRCS) > $(LOG_BUILD)/rtl_cov.log 2>&1 || { cat $(LOG_BUILD)/rtl_cov.log; exit 1; }
	@touch $@

# 0. Hướng dẫn sử dụng
help:
	@echo "=== Makefile — Viterbi Decoder (Nhom 9 VLSI) ==="
	@echo "  make                      : Chay Top testbench (TB=tb_viterbi_top)"
	@echo "  make sim TB=<tb>          : Chay console 1 testbench -> logs/sim/<tb>.log"
	@echo "  make gui TB=<tb>          : Mo QuestaSim GUI + waveform day du"
	@echo "  make unit TB=<tb>         : Chay 1 unit testbench (hoac: make <ten_tb>)"
	@echo "  make all_unit             : Chay ca 7 unit test & cap nhat summary.txt"
	@echo "  make regress              : Chay tat ca 8 TB (unit + top) & xuat summary.txt"
	@echo "  make cov TB=<tb>          : Do coverage 1 TB -> ../cov_store & ../coverage_html"
	@echo "  make cov_all              : Chay coverage tat ca TB & gop -> ../cov_store & ../coverage_html"
	@echo "  make cov_merge            : Gop ../cov_store/cov_*.ucdb -> ../coverage_html"
	@echo "  make summary              : Tao lai summary.txt tu cac log hien co"
	@echo "  make clean                : Xoa toan bo file tam (logs/, work/, ../cov_store, ../coverage_html)"
	@echo "Bien tuy chon: TB=$(TB) | COV_TYPE=$(COV_TYPE) | COV_RPT=$(COV_RPT) | COV_PER_TB_HTML=$(COV_PER_TB_HTML)"

# 1. Chạy mặc định Top Testbench (Console mode)
all: sim

sim: $(RTL_LIB)/.stamp
	@mkdir -p $(LOG_SIM)
	$(call compile_tb_unit,$(TB_LIB),$(LOG_BUILD)/$(TB).log)
	vsim -c $(VOPT_FLAGS_SIM) -L $(RTL_LIB) -work $(TB_LIB) $(TB) -do "run -all; quit -f" | tee $(LOG_SIM)/$(TB).log
	$(call check_sim_log,$(LOG_SIM)/$(TB).log)
	@$(MAKE) --no-print-directory summary

# 2. Mở giao diện Waveform GUI (mặc định chỉ add tín hiệu DUT để tránh trùng lặp & ẩn biến testbench)
gui: $(RTL_LIB)/.stamp
	$(call compile_tb_unit,$(TB_LIB),$(LOG_BUILD)/$(TB).log)
	vsim -gui -onfinish stop $(VOPT_FLAGS_GUI) -L $(RTL_LIB) -work $(TB_LIB) $(TB) -do \
		'configure wave -signalnamewidth 1; configure wave -timelineunits ns; if {[find instances sim:/$(TB)/dut] ne ""} { add wave -noupdate -divider "DUT ($(TB)/dut)"; add wave -noupdate sim:/$(TB)/dut/*; foreach inst [find instances -recursive sim:/$(TB)/dut/*] { set p [lindex $$inst 0]; if {$$p ne "" && $$p ne "/$(TB)/dut"} { catch {add wave -noupdate -group [string map [list "/$(TB)/dut/" ""] $$p] sim:$${p}/*} } } } else { add wave -noupdate -group "TB_$(TB)" sim:/$(TB)/* }; run -all; wave zoom full'

# 3. Chạy từng Unit Test cụ thể (VD: make unit TB=tb_in_buf hoặc make tb_in_buf)
unit: sim

$(UNIT_TESTS):
	@$(MAKE) --no-print-directory unit TB=$@

# 4. Chạy toàn bộ 7 Unit Test và tổng hợp PASS/FAIL
all_unit: $(RTL_LIB)/.stamp
	@mkdir -p $(LOG_SIM)
	@fail_list=""; pass_cnt=0; fail_cnt=0; \
	for t in $(UNIT_TESTS); do \
		echo ""; \
		echo "=== Chay kiem thu: $$t ==="; \
		if $(MAKE) --no-print-directory unit TB=$$t; then \
			pass_cnt=$$((pass_cnt + 1)); \
		else \
			fail_cnt=$$((fail_cnt + 1)); \
			fail_list="$$fail_list $$t"; \
		fi; \
	done; \
	echo ""; \
	echo "============================================="; \
	echo "TONG KET UNIT TESTS: PASS=$$pass_cnt | FAIL=$$fail_cnt"; \
	if [ -n "$$fail_list" ]; then \
		echo "CAC TEST FAIL:$$fail_list"; \
		echo "============================================="; \
		exit 1; \
	fi; \
	echo "============================================="

# Chạy toàn bộ 8 testbench (7 unit + tb_viterbi_top) và in bảng summary
regress: $(RTL_LIB)/.stamp
	@mkdir -p $(LOG_SIM)
	@fail_list=""; pass_cnt=0; fail_cnt=0; \
	for t in $(ALL_TESTS); do \
		echo ""; \
		echo "=== Chay regression: $$t ==="; \
		if $(MAKE) --no-print-directory sim TB=$$t; then \
			pass_cnt=$$((pass_cnt + 1)); \
		else \
			fail_cnt=$$((fail_cnt + 1)); \
			fail_list="$$fail_list $$t"; \
		fi; \
	done; \
	echo ""; \
	cat $(SUMMARY_TXT); \
	if [ -n "$$fail_list" ]; then \
		echo "CAC TEST FAIL:$$fail_list"; \
		exit 1; \
	fi

# 5. Đo Code Coverage cho 1 Testbench (dùng -fsmdebug để trích xuất FSM sạch warning)
cov: $(RTL_COV_LIB)/.stamp
	@mkdir -p $(LOG_COV) $(COV_UCDB) $(COV_RPT_DIR)
	$(call compile_tb_unit,$(TB_COV_LIB),$(LOG_BUILD)/cov_$(TB).log)
	vsim -c -coverage $(VOPT_FLAGS_COV) -L $(RTL_COV_LIB) -work $(TB_COV_LIB) $(TB) \
		-do "coverage save -onexit $(COV_UCDB)/cov_$(TB).ucdb; run -all; quit -f" | tee $(LOG_COV)/sim_cov_$(TB).log
	MSYS_NO_PATHCONV=1 vcover report -details -code $(COV_RPT) -instance=/$(TB)/$(DUT_INST). $(COV_UCDB)/cov_$(TB).ucdb > $(COV_RPT_DIR)/cov_$(TB).txt
	@if [ "$(COV_PER_TB_HTML)" = "1" ]; then \
		mkdir -p $(COV_HTML); \
		MSYS_NO_PATHCONV=1 vcover report -html -output $(COV_HTML)/$(TB) -details -code $(COV_RPT) -instance=/$(TB)/$(DUT_INST). $(COV_UCDB)/cov_$(TB).ucdb; \
	fi
	@echo "--- Coverage Summary ($(TB)/$(DUT_INST), code=$(COV_RPT)) ---"
	MSYS_NO_PATHCONV=1 vcover report -summary -code $(COV_RPT) -instance=/$(TB)/$(DUT_INST). $(COV_UCDB)/cov_$(TB).ucdb
	$(call check_sim_log,$(LOG_COV)/sim_cov_$(TB).log)

cov_unit: cov

# 6. Chạy coverage cho tất cả TB rồi gộp kết quả (chỉ xuất 1 bộ HTML gộp vào ../coverage_html/)
cov_all: $(RTL_COV_LIB)/.stamp
	@mkdir -p $(LOG_COV) $(COV_UCDB) $(COV_RPT_DIR) $(COV_HTML)
	@rm -f $(COV_UCDB)/cov_*.ucdb
	@fail_tests=""; \
	for t in $(COV_TESTS); do \
		echo ""; \
		echo "=== Chay Coverage: $$t ==="; \
		if ! $(MAKE) --no-print-directory cov TB=$$t COV_PER_TB_HTML=$(if $(filter command line environment,$(origin COV_PER_TB_HTML)),$(COV_PER_TB_HTML),0); then \
			fail_tests="$$fail_tests $$t"; \
		fi; \
	done; \
	$(MAKE) --no-print-directory cov_merge; \
	$(MAKE) --no-print-directory summary; \
	if [ -n "$$fail_tests" ]; then \
		echo ">>> CANH BAO: Co TB fail trong luc chay cov_all:$$fail_tests"; \
		exit 1; \
	fi

# 7. Gộp tất cả file UCDB đã có và xuất báo cáo tổng hợp vào ../cov_store/ & ../coverage_html/
cov_merge:
	@mkdir -p $(COV_STORE)
	@ucdbs=$$(ls $(COV_UCDB)/cov_*.ucdb 2>/dev/null | grep -v 'cov_merged\.ucdb' || true); \
	if [ -z "$$ucdbs" ]; then \
		echo "Khong tim thay file $(COV_UCDB)/cov_*.ucdb de gop. Hay chay 'make cov TB=...' hoac 'make cov_all' truoc."; \
		exit 1; \
	fi; \
	echo "=== Gop coverage tu: $$ucdbs ==="; \
	vcover merge $(COV_UCDB)/cov_merged.ucdb $$ucdbs; \
	vcover report -code $(COV_RPT) $(COV_UCDB)/cov_merged.ucdb > $(COV_STORE)/summary.txt; \
	: > $(COV_STORE)/details_du.txt; \
	for du in $(RTL_COV_UNITS); do \
		vcover report -details -code $(COV_RPT) -du=$$du $(COV_UCDB)/cov_merged.ucdb >> $(COV_STORE)/details_du.txt; \
	done; \
	rm -rf $(COV_HTML); \
	MSYS_NO_PATHCONV=1 vcover report -html -output $(COV_HTML) -details -code $(COV_RPT) -instance=/. $(COV_UCDB)/cov_merged.ucdb; \
	echo "=== TONG HOP COVERAGE DA GOP (code=$(COV_RPT)) ==="; \
	cat $(COV_STORE)/summary.txt

# 8. Tổng hợp nhanh trạng thái tất cả log thành 1 file sim/summary.txt duy nhất
summary:
	@{ \
		echo "===================================================================================================="; \
		echo "VITERBI DECODER — REGRESSION SUMMARY"; \
		echo "Generated : $$(date '+%Y-%m-%d %H:%M:%S')"; \
		echo "===================================================================================================="; \
		printf "%-16s %-7s %7s %7s %6s %-14s %-10s %s\n" "Testbench" "Status" "Total" "Pass" "Fail" "SimTime" "Err/Warn" "Log"; \
		echo "----------------------------------------------------------------------------------------------------"; \
		pass_n=0; fail_n=0; seen=""; \
		for f in $$(for t in $(ALL_TESTS); do echo "$(LOG_SIM)/$$t.log"; done; (ls $(LOG_SIM)/*.log 2>/dev/null | sort) || true); do \
			[ -f "$$f" ] || continue; \
			base=$$(basename "$$f" .log); \
			case " $$seen " in *" $$base "*) continue;; esac; \
			seen="$$seen $$base"; \
			sum_line=$$((grep -E '\[SUMMARY\]' "$$f" | tail -n1 | tr -d '\r') || true); \
			total=$$(echo "$$sum_line" | sed -n 's/.*Total=\([0-9]*\).*/\1/p'); \
			pass=$$(echo "$$sum_line" | sed -n 's/.*Pass=\([0-9]*\).*/\1/p'); \
			fail=$$(echo "$$sum_line" | sed -n 's/.*Fail=\([0-9]*\).*/\1/p'); \
			stime=$$(echo "$$sum_line" | sed -n 's/.*Time=\(.*\)/\1/p'); \
			ew_line=$$((grep -E '^# Errors:' "$$f" | tail -n1 | tr -d '\r') || true); \
			errs=$$(echo "$$ew_line" | sed -n 's/.*Errors: \([0-9]*\).*/\1/p'); \
			warns=$$(echo "$$ew_line" | sed -n 's/.*Warnings: \([0-9]*\).*/\1/p'); \
			[ -z "$$total" ] && total="-"; [ -z "$$pass" ] && pass="-"; [ -z "$$fail" ] && fail="-"; \
			[ -z "$$stime" ] && stime="-"; [ -z "$$errs" ] && errs="-"; [ -z "$$warns" ] && warns="-"; \
			if grep -Eq '\[FAIL\]|\[ERROR\]|TONG SO LOI|Errors: [1-9]|Warnings: [1-9]|Suppressed Warnings: [1-9]|\*\* Error|\*\* Fatal' "$$f" || ! grep -Eq 'PASS 100%' "$$f"; then \
				st="FAIL"; fail_n=$$((fail_n + 1)); \
			else \
				st="PASS"; pass_n=$$((pass_n + 1)); \
			fi; \
			printf "%-16s %-7s %7s %7s %6s %-14s %-10s %s\n" "$$base" "$$st" "$$total" "$$pass" "$$fail" "$$stime" "$$errs / $$warns" "logs/sim/$$base.log"; \
		done; \
		echo "----------------------------------------------------------------------------------------------------"; \
		echo "OVERALL: $$pass_n PASSED | $$fail_n FAILED (total=$$((pass_n + fail_n)))"; \
		if [ -f "$(COV_STORE)/summary.txt" ]; then \
			cov_tot=$$(grep -E 'Total Coverage By Instance' "$(COV_STORE)/summary.txt" | tail -n1 | tr -d '\r'); \
			echo "COVERAGE: $$cov_tot -> ../cov_store/summary.txt | ../coverage_html/index.html"; \
		fi; \
		echo "===================================================================================================="; \
	} > $(SUMMARY_TXT)
	@echo ">>> Da cap nhat $(SUMMARY_TXT)"

# 9. Dọn dẹp toàn bộ file tạm của Makefile và run.do
clean:
	rm -rf $(LOG_DIR) $(WORK_DIR) $(SUMMARY_TXT) $(COV_STORE) $(COV_HTML) transcript *.wlf vsim.wlf modelsim.ini *.ucdb cov_html
