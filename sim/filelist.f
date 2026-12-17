// =============================================================================
// File        : sim/filelist.f
// Mô tả       : Danh sách file mã nguồn RTL và Testbench dùng đường dẫn tương đối
// Cách dùng   : Chạy từ thư mục sim/ với lệnh: vlog -f filelist.f
// =============================================================================

// --- 1. Các module RTL ---
../rtl/in_buf.v
../rtl/met_upd.v
../rtl/sur_mem.v
../rtl/trb.v
../rtl/ctrl.v
../rtl/viterbi_top.v

// --- 2. Các Unit Testbench (tb/tests/) ---
../tb/tests/tb_in_buf.v
../tb/tests/tb_ctrl.v
../tb/tests/tb_sur_mem.v
../tb/tests/tb_trb.v
../tb/tests/tb_bmc.v
../tb/tests/tb_acs.v
../tb/tests/tb_met_upd.v

// --- 3. Top Testbench (tb/tb_top/) ---
../tb/tb_top/tb_viterbi_top.v
