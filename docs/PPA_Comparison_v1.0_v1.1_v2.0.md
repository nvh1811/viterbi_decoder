# Tổng Hợp Quá Trình Tối Ưu PPA (v1.0 → v1.1 → v2.0) — Bộ Giải Mã Viterbi (`viterbi_top`)

Tài liệu này tổng hợp đầy đủ số liệu thực nghiệm từ báo cáo Cadence Genus & Innovus (công nghệ SkyWater 130nm, góc xấu nhất `sky130_ss_1.62_125_nldm.lib`, 1.62 V, 125 °C) qua 3 phiên bản thiết kế để phục vụ trực tiếp cho báo cáo và bảo vệ đồ án.

---

## 1. Bảng so sánh tổng quan 3 phiên bản

| Tiêu chí | Mục tiêu Spec | **v1.0 — Flat (RTL gốc)** | **v1.1 — 5 Hard Macro (RTL cũ)** | **v2.0 — 5 Hard Macro (Tối ưu PPA)** | Cải thiện v2.0 vs v1.1 |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Thư mục lưu trữ** | — | `versions/v1.0_flat/` | `versions/v1.1_macro/` | **Cấp chính (`rtl/`, `physical_design/`)** | — |
| **Kiến trúc Survivor** | — | Traceback RAM `8×4` (32 FF) | Traceback RAM `8×4` (32 FF) | **Register-Exchange `4×6` (24 FF)** | Bỏ pha Traceback |
| **Độ rộng Path Metric** | — | 5-bit + bão hòa (`0..31`) | 5-bit + bão hòa (`0..31`) | **3-bit không tràn (`0..7`, max ≤ 5)** | Cắt 40% đường dữ liệu ACS |
| **FSM & Độ trễ (Latency)** | — | 5 trạng thái, 18 chu kỳ | 5 trạng thái, 18 chu kỳ | **3 trạng thái (`IDLE/RUN/DONE`), 8 chu kỳ** | **Nhanh gấp 2.25×** |
| **Tổng số Flip-Flop** | — | 96 FF | 96 FF | **64 FF** (58/58 FF datapath có Clock Gating `ICGX*`) | **-33.3% FF** |
| **Tần số đích / Setup Slack** | **≥ 200 MHz** (`Slack ≥ 0`) | 200 MHz (`-0.081 ns`) ❌ | 200 MHz (Top `+0.210 ns`, `met_upd` `-0.029 ns`) ❌ | **250 MHz (`+0.075 ns`, OCV + SI On)** ✅ | **+50 MHz (+25%)** |
| **Diện tích Top Layout** | **≤ 7,000 µm²** | `9,253.480 µm²` ❌ | `13,528.646 µm²` ❌ | **`6,656.513 µm²`** ✅ | **-50.8%** |
| **Tổng công suất** | **≤ 1.5 mW** | `1.423 mW` ✅ | `2.101 mW` (`1.285` macro + `0.816` top) ❌ | **`1.223 mW`** (`0.940` macro + `0.283` top) ✅ | **-41.8%** |
| **DRC / Connectivity** | `0 / 0` | Flat | `0 / 0` | **`0 DRC / 0 Connectivity`** ✅ | Sạch Sign-off |
| **Innovus Session Errors** | `0` | — | — | **`0 error(s)`** ✅ | Sạch tuyệt đối |
| **Kiểm chứng & Coverage** | `100%` | 1,025 vectors | 1,025 vectors, 100% cov | **65,536/65,536 exhaustive + 1,025 vectors + TC-10 (`2'b11`), 100.00% cov** ✅ | Vét cạn toàn không gian 16-bit |
| **Kết luận đạt PPA** | **Đạt đủ** | **CHƯA ĐẠT** | **CHƯA ĐẠT** | **PASS 100% MỌI TIÊU CHÍ** ✅ | — |

---

## 2. Chi tiết 5 Hard Macro: v1.1 (RTL cũ) vs v2.0 (Tối ưu PPA)

| Khối Macro | v1.1 Cell Area (µm²) | v1.1 Power (mW) | v1.1 Slack @ 200 MHz | **v2.0 LEF Macro Area (µm²)** | **v2.0 Cell Area (µm²)** | **v2.0 Power (mW)** | **v2.0 Slack @ 250 MHz** | **v2.0 DRC / Conn** |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `ctrl` | 807.5 | 0.1203 | +2.030 ns | **594.4** (`24.38×24.38`) | 371.4 | **0.0705** | **+1.657 ns** | 0 / 0 |
| `in_buf` | 994.1 | 0.1639 | +0.847 ns | **1,051.7** (`32.20×32.66`) | 718.0 (1 ICG) | **0.1731** | **+0.415 ns** | 0 / 0 |
| `met_upd` | 3,010.9 | 0.4447 | **-0.029 ns** ❌ | **2,156.6** (`47.84×45.08`) | 1,590.2 (1 ICG) | **0.3021** | **+0.418 ns** | 0 / 0 |
| `sur_mem` | 2,072.0 | 0.3031 | +0.624 ns | **1,619.6** (`39.56×40.94`) | 1,154.1 (1 ICG) | **0.2326** | **+0.512 ns** | 0 / 0 |
| `trb` | 1,715.9 | 0.2529 | +0.065 ns | **1,201.9** (`32.66×36.80`) | 799.8 (1 ICG) | **0.1614** | **+0.512 ns** | 0 / 0 |
| **Tổng 5 Macro** | **8,600.3** | **1.2848** | Fail ở `met_upd` | **6,624.1** | **4,633.4 (4 ICG)** | **0.9397** | **All MET @ 250 MHz** | **0 / 0** |

---

## 3. 4 kỹ thuật tối ưu chính giải quyết các nút thắt PPA

1. **Chuyển từ Traceback RAM (`8×4`, 32 FF) sang Register-Exchange 6-bit (`4×6`, 24 FF):**
   - Với `K = 3`, 2 bit giải mã cuối cùng `{u7, u8}` luôn trùng với chỉ số trạng thái `{s0, s1}` của nút thắng cuộc, nên mỗi trạng thái chỉ cần lưu 6 bit lịch sử cũ hơn (`win_hist[5:0]`).
   - Loại bỏ hoàn toàn pha `TRACEBACK` 8 chu kỳ và thanh ghi dịch truy vết trong `trb`, giảm độ trễ từ **18 → 8 chu kỳ**, rút gọn FSM từ 5 xuống **3 trạng thái** (`IDLE`, `RUN`, `DONE`).
2. **Khởi tạo bước 0 trực tiếp từ `input_data[15:14]` & rút Path Metric từ 5-bit xuống 3-bit không tràn:**
   - Khi nhận khung mới, `in_buf` chỉ cần lưu 14 bit `[13:0]`; cặp bit đầu `[15:14]` đi thẳng vào `met_upd` khởi tạo `(pm00, pm01, pm10, pm11) = (init_bm00, 5, init_bm11, 5)`.
   - Đã kiểm chứng vét cạn trên toàn bộ **65,536/65,536** tổ hợp đầu vào 16-bit: mọi phép cộng `sum_a, sum_b ≤ 7` và `met_upd_nxt_pm` hợp lệ lớn nhất ≤ `5` → loại bỏ hoàn toàn mạch bão hòa và thu hẹp bộ cộng/so sánh trong 4 khối `acs`, đẩy tần số từ `< 200 MHz` lên **250 MHz** (`+0.418 ns` tại `met_upd` và `+0.075 ns` mức Top).
3. **Integrated Clock Gating (`ICGX*`) & loại bỏ reset thừa trên thanh ghi datapath:**
   - Mở khóa cell `*ICGX*` trong thư viện Sky130 (`lp_clock_gating_control_point none`), chèn 4 ICG cho **58/58 FF datapath** (`in_buf`, `met_upd`, `sur_mem`, `trb`).
   - Bỏ reset bất đồng bộ không cần thiết trên thanh ghi datapath (`in_buf`, `met_upd`, `sur_mem`) để dùng `DFFX1` gọn hơn `DFFRX1` (chỉ giữ reset ở `ctrl` và thanh ghi ngõ ra `output_data` của `trb`), giúp tổng công suất giảm từ `2.101 mW` xuống **`1.223 mW`**.
4. **Tối ưu Floorplan, Power Grid & Luồng Chạy 5 Hard Macro:**
   - Căn kích thước Core từng macro đúng bội số `CoreSite (0.46 × 4.14 µm)`, lề `1.84 µm`, Power Ring `met3/met4` `0.52/0.30/0.20 µm` đủ cho `via3 (M3M4_PR)` và rải pin theo chiều clockwise cách góc `2.80 µm`.
   - Mức Top cấp nguồn trực tiếp cho 5 macro qua 3 cặp stripe `met5` + `via4`, `route_special` chỉ nối `core_pin` tránh chọc vào blockage macro, và tự động hóa chạy Innovus trên Linux native để đạt **0 DRC, 0 Connectivity, 0 Error**.

---

## 4. Bản đồ vị trí file báo cáo & ảnh phục vụ viết báo cáo

- **Phiên bản `v1.0` (Flat — RTL gốc 96 FF):**
  - RTL & TB: `versions/v1.0_flat/rtl/`, `versions/v1.0_flat/tb/`
  - Báo cáo & ảnh Layout: `versions/v1.0_flat/layout_reports/` (`layout.png`, `fig3_1_floorplan.png`, `fig3_2_placement_cts.png`, `report_*.rpt`)
  - Báo cáo Synthesis: `versions/v1.0_flat/synthesis_reports/`
- **Phiên bản `v1.1` (5 Hard Macro — RTL cũ 96 FF):**
  - RTL & TB: `versions/v1.1_macro/rtl/`, `versions/v1.1_macro/tb/`
  - Báo cáo & ảnh Layout Top + 5 Macro: `versions/v1.1_macro/layout_reports/` (`top/layout_top.png`, `top/viterbi_v2.gds`, `blocks/*/layout_*.png`)
  - Báo cáo Synthesis Top + 5 Macro: `versions/v1.1_macro/synthesis_reports/`
- **Phiên bản `v2.0` (5 Hard Macro — Final PASS 100% PPA, 64 FF):**
  - RTL & TB: `rtl/`, `tb/`
  - Coverage HTML (100.00%): `coverage_html/index.html`, `cov_store/summary.txt`
  - Synthesis Top & 5 Macro: `synthesis/reports/`, `synthesis/blocks/*/reports/`
  - Layout Top & 5 Macro: `physical_design/reports/` (`layout_top.png`, `innovus_top.log`, `report_*.rpt`), `physical_design/blocks/*/reports/`, `physical_design/viterbi.gds`
  - Hình ảnh kết quả báo cáo (nền trắng in giấy): `docs/figures/report/`
