# Bộ Giải Mã Viterbi (`viterbi_top`, K=3, R=1/2) — Nhóm 9 VLSI

Dự án thiết kế RTL, kiểm chứng chức năng & Code Coverage (QuestaSim), tổng hợp logic (Cadence Genus 23.17) và thiết kế vật lý phân cấp 5 Hard Macro (Cadence Innovus 23.10, PDK SkyWater 130nm) cho bộ giải mã Viterbi quyết định cứng (Hard-decision).

---

## 1. Thông số kỹ thuật chính (Specifications)

- **Module Top:** `viterbi_top` (`rtl/viterbi_top.v`)
- **Thuật toán:** Hard-decision Viterbi Decoder sử dụng khoảng cách Hamming.
- **Tham số mã chập:**
  - Constraint Length: `K = 3` ($2^{K-1} = 4$ trạng thái: `00`, `01`, `10`, `11`, quy ước $s_1s_0 \rightarrow \{u, s_1\}$).
  - Coding Rate: `R = 1/2`.
  - Đa thức sinh: $g_1(x) = x^2 + x + 1$ (`111`), $g_2(x) = x^2 + 1$ (`101`).
- **Độ rộng dữ liệu & bộ nhớ (Phiên bản `v2.0` tối ưu PPA):**
  - Branch Metric (`BM`): 2 bit (`0..2`).
  - Path Metric (`PM`): **3 bit không tràn** (`0..7`, cực đại hợp lệ `≤ 5` đã chứng minh vét cạn trên toàn bộ `65,536/65,536` tổ hợp đầu vào 16-bit → không cần mạch bão hòa). Khi nhận khung mới, cặp bit đầu `input_data[15:14]` được xử lý trực tiếp ngay bước 0 để khởi tạo `(pm00, pm01, pm10, pm11) = (init_bm00, 5, init_bm11, 5)`.
  - Survivor Memory (`sur_mem`): kiến trúc **Register-Exchange `4 × 6` bit** (`24` Flip-Flop, không cần reset bất đồng bộ). Với `K = 3`, 2 bit mới nhất `{u7, u8}` luôn nằm sẵn trong chỉ số trạng thái `{s0, s1}` nên chỉ cần lưu 6 bit lịch sử cũ hơn (`win_hist[5:0]`).
  - Tổng số Flip-Flop toàn chip: **64 FF** (giảm 33.3% so với 96 FF của bản `v1.0`/`v1.1`), trong đó **58/58 FF datapath** được tích hợp **Clock Gating (`ICGX*`)**.
- **Quy tắc xử lý hòa (Tie-breaking):**
  - Tại khối `acs`: nếu hai ứng viên có cùng metric thì ưu tiên nhánh A (`met_upd_dec = 0`).
  - Tại khối `trb`: cây so sánh song song 2 tầng chọn trạng thái có PM nhỏ nhất; nếu hòa thì ưu tiên theo thứ tự `00 → 01 → 10 → 11`, đồng thời MUX lấy 6 bit lịch sử + ghép 2 bit trạng thái xuất `output_data` trong đúng 1 chu kỳ.
- **Giao diện cổng của `viterbi_top`:**

  | Tín hiệu | Chiều | Độ rộng | Mô tả |
  | :--- | :--- | :---: | :--- |
  | `clk` | Input | 1 | Clock hệ thống, cập nhật tuần tự ở cạnh lên. |
  | `rstn` | Input | 1 | Reset bất đồng bộ, tích cực mức thấp (`0`). |
  | `viterbi_enable` | Input | 1 | Tín hiệu yêu cầu nhận khung (giữ 1 chu kỳ khi `IDLE`; bị bỏ qua khi mạch đang bận). |
  | `input_data` | Input | 16 | Khung dữ liệu 16-bit nhận từ kênh truyền (8 cặp bit, xử lý từ trái sang phải `[15:14]` → `[1:0]`). |
  | `output_data` | Output | 8 | Bản tin gốc 8-bit được giải mã khôi phục (giữ nguyên kết quả cũ đến lần hoàn thành tiếp theo hoặc reset). |
  | `output_done` | Output | 1 | Cờ báo hoàn thành, phát xung mức `1` trong đúng **1 chu kỳ clock** ngay sau cạnh xử lý `DONE`. |

- **Thời gian xử lý (Timing — Phiên bản `v2.0`):**
  - **Độ trễ (Latency):** Đúng **8 chu kỳ clock** từ cạnh lên nhận khung hợp lệ (`E0`: `IDLE` & `viterbi_enable = 1`, thực hiện luôn bước 0) đến cạnh chốt `output_data` và phát `output_done = 1` (`E8`: kết thúc `DONE`), gồm: `7` chu kỳ `RUN` (`step_cnt = 0..6`) + `1` chu kỳ `DONE`.
  - **Khoảng cách nhận khung tối thiểu:** **9 chu kỳ clock** (khung tiếp theo được nhận sớm nhất tại cạnh `E9` khi FSM đã trở về `IDLE`).
- **Kết quả PPA đạt được (Phiên bản `v2.0` — 5 Hard Macro, SkyWater 130nm `ss_1.62_125`, OCV + SI On):**
  - **Tần số:** **250 MHz** (`T = 4.0 ns`, **Setup Slack = `+0.075 ns`**) — vượt yêu cầu `≥ 200 MHz` ✅
  - **Diện tích Top:** **`6,656.513 µm²`** (5 Hard Macro = `6,624.1 µm²` + 3 buffer Top = `32.4 µm²`) — đạt `≤ 7,000 µm²` ✅
  - **Tổng công suất:** **`1.223 mW`** (`0.940 mW` 5 Macro + `0.283 mW` Top) — đạt `≤ 1.5 mW` ✅
  - **Sign-off & Verification:** **0 DRC**, **0 Connectivity**, **0 Innovus Error**, **65,536/65,536 exhaustive + 1,025/1,025 `data_file` + TC-10 (`2'b11`) PASS**, **100.00% Code Coverage**. Chi tiết so sánh `v1.0 → v1.1 → v2.0` xem tại [docs/PPA_Comparison_v1.0_v1.1_v2.0.md](docs/PPA_Comparison_v1.0_v1.1_v2.0.md).

---

## 2. Công cụ sử dụng (Tools)

- **Mô phỏng & Code Coverage:** QuestaSim / ModelSim (`vlog`, `vsim`, `vcover`) — dự án chạy kiểm chứng trên *Questa Altera Starter FPGA Edition 2025.2*.
- **Tổng hợp logic (Logic Synthesis):** Cadence Genus 23.17 (PDK SkyWater 130nm `sky130_ss_1.62_125_nldm.lib`, Clock Gating `ICGX*`).
- **Thiết kế vật lý & Sign-off (Physical Design):** Cadence Innovus 23.10 (luồng phân cấp 5 Hard Macro, MMMC OCV + SI On, xuất GDSII/LEF/LIB, kiểm tra STA / DRC / Connectivity).
- **Tự động hóa dòng lệnh:** GNU Make + Bash (trên Windows sử dụng **Git Bash** hoặc **MSYS2** có cài `make`).
- **Soạn thảo:** VS Code (`.vscode/settings.json` ánh xạ định dạng `*.do` sang `tcl`).
- **Vẽ sơ đồ khối & Waveform tài liệu:** [diagrams.net (draw.io)](https://app.diagrams.net/) (`docs/Viterbi_decoder_v1.1.drawio`, `docs/Viterbi_decoder_v2.0.drawio`) và [WaveDrom Editor](https://wavedrom.com/editor.html) (`docs/timing_diagram/{v1.1,v2.0}/*.txt`).

---

## 3. Cấu trúc thư mục & Thành phần dự án

```text
Viterbi_decoder/
├── constraints/
│   ├── constraints.sdc                    # File ràng buộc thời gian SDC cho synthesis mức Top
│   └── {ctrl,in_buf,met_upd,sur_mem,trb}.sdc # File SDC cho 5 khối con (Hierarchical Macro)
├── cov_store/                             # Dữ liệu coverage (.ucdb) từng bài test, bản merge & báo cáo text
├── coverage_html/                         # Báo cáo Code Coverage dạng HTML xuất từ UCDB
├── docs/
│   ├── PPA_Comparison_v1.0_v1.1_v2.0.md   # Bảng tổng hợp so sánh PPA thực nghiệm v1.0 -> v1.1 -> v2.0
│   ├── timing_diagram/                    # Sơ đồ timing WaveDrom (JSON/.txt) phân tách v1.1/ và v2.0/
│   ├── Nhóm 9_Specs_v1.0.pdf / v1.1 / v2.0 # Đặc tả thiết kế qua các phiên bản (v1.0, v1.1, v2.0)
│   ├── Nhóm 9_Tim_hieu_thuat_toan.pdf     # Tài liệu tìm hiểu thuật toán & dự kiến thiết kế phần cứng
│   ├── Nhóm 9_V_Plan.xlsx / V_Plan_Docs_v1.1.pdf / v2.0.pdf # Kế hoạch kiểm chứng (Verification Plan)
│   ├── Quy định thiết kế module và code.pdf
│   ├── huong_dan_layout_macro.txt         # Hướng dẫn chạy luồng Hierarchical (5 Hard Macro)
│   ├── Viterbi_decoder_v1.1.drawio        # File sơ đồ thiết kế v1.0 / v1.1 (RTL cơ sở 96 FF)
│   ├── Viterbi_decoder_v2.0.drawio        # File sơ đồ thiết kế v2.0 (RTL tối ưu PPA 64 FF)
│   ├── figures/                           # Sơ đồ khối, FSM, Datapath, Trellis (v1.1/, v2.0/) & ảnh báo cáo (report/)
│   ├── waveform_png/                      # Hình ảnh waveform lý thuyết (.png) chia v1.1/ & v2.0/
│   └── waveform_svg/                      # Hình ảnh waveform lý thuyết (.svg) chia v1.1/ & v2.0/
├── lef/                                   # Thư viện vật lý LEF SkyWater 130nm
├── lib/                                   # Thư viện timing Liberty SkyWater 130nm
├── qrc/                                   # File công nghệ trích xuất ký sinh RC phục vụ backend
├── ref/                                   # Tài liệu & mẫu tham khảo của môn học
├── rtl/                                   # [v2.0 - Final] 6 file RTL tối ưu PPA (64 FF)
│   ├── in_buf.v                           # Thanh ghi dịch 14-bit (input_data[13:0]), dịch trái 2-bit/nhịp RUN
│   ├── met_upd.v                          # Gồm bmc + 4 acs (3-bit không tràn) + 4 thanh ghi PM 3-bit
│   ├── sur_mem.v                          # Bộ nhớ survivor Register-Exchange 4x6 bit (24 FF)
│   ├── trb.v                              # Cây so sánh min-PM song song + MUX 6-bit + thanh ghi output_data 8-bit
│   ├── ctrl.v                             # FSM 3 trạng thái (IDLE/RUN/DONE, tự phục hồi 2'b11 -> IDLE) + bộ đếm 3-bit
│   └── viterbi_top.v                      # Top-level kết nối 5 khối chức năng (giữ nguyên 6 cổng chuẩn)
├── sim/
│   ├── filelist.f                         # Danh sách đường dẫn tương đối tới 6 file RTL và 8 file testbench
│   ├── Makefile                           # Script tự động chạy mô phỏng, unit test, GUI và Code Coverage
│   ├── run.do                             # Script Tcl cho QuestaSim / ModelSim (GUI và Batch mode)
│   ├── logs/                              # Log biên dịch, mô phỏng và coverage (sim/, cov/, build/)
│   └── work/                              # Thư viện biên dịch tạm của QuestaSim
├── tb/
│   ├── tb_top/
│   │   └── tb_viterbi_top.v               # [024] Testbench Top (1,025 vector data_file + vét cạn 65,536 đầu vào 16-bit)
│   ├── sva/                               # Thư mục SystemVerilog Assertions (nếu bổ sung)
│   ├── tests/
│   │   ├── tb_in_buf.v                    # [021] Unit test cho in_buf
│   │   ├── tb_ctrl.v                      # [021] Unit test cho ctrl & FSM
│   │   ├── tb_bmc.v                       # [022] Unit test cho bmc
│   │   ├── tb_acs.v                       # [022] Unit test vét cạn cho acs 3-bit
│   │   ├── tb_met_upd.v                   # [022] Unit test cho met_upd
│   │   ├── tb_sur_mem.v                   # [023] Unit test cho sur_mem Register-Exchange
│   │   └── tb_trb.v                       # [023] Unit test cho trb
│   └── data_file/
│       ├── input.txt                      # 1025 dòng khung 16-bit nhị phân
│       └── output.txt                     # 1025 dòng bản tin 8-bit nhị phân chuẩn
├── synthesis/                             # [v2.0 - Final] Genus 250 MHz + Clock Gating (ICGX*)
│   ├── synthesis.tcl                      # Script Genus tổng hợp Top ghép 5 Hard Macro
│   ├── outputs/                           # Đầu ra sau synthesis Top (viterbi_top_netlist.v, viterbi_top.sdc)
│   ├── reports/                           # Báo cáo sau synthesis Top (area, power, timing, qor)
│   ├── scripts/genus_blocks.tcl           # Script tổng hợp 5 khối con
│   └── blocks/                            # Đầu ra & báo cáo synthesis của 5 khối con
├── physical_design/                       # [v2.0 - Final] Innovus 5 Hard Macro (6,656.5 um2, 0 DRC, 0 Error)
│   ├── viterbi_sdc.sdc                    # File ràng buộc thời gian SDC copy từ phần synthesis
│   ├── viterbi_netlis.v                   # Gate-level netlist mức Top (5 Hard Macro) từ phần synthesis
│   ├── viterbi.gds                        # File GDS thành quả cuối cùng (497 KB, đã merge 5 Hard Macro)
│   ├── reports/                           # Báo cáo PPA, sign-off (0 DRC, 0 Conn, 0 Error) & layout_top.png
│   ├── outputs/                           # DB checkpoint Innovus mức Top
│   ├── run_top.sh                         # Script bash tự động chạy layout Top (qua /tmp -> 0 error)
│   ├── scripts/
│   │   ├── run_top.tcl                    # Script Innovus chạy layout Top ghép 5 Hard Macro
│   │   └── viterbi_top_mmmc.view          # Cấu hình MMMC mức Top (5 Hard Macro)
│   ├── blocks/                            # Môi trường, script (run_all.sh, run_block_common.tcl) & kết quả layout 5 khối con
│   └── macros/                            # 5 bộ Hard Macro đã xuất (lef/, lib/, gds/)
└── versions/                              # Lưu trữ đầy đủ RTL, Testbench & kết quả đối chứng v1.0, v1.1
    ├── v1.0_flat/                         # Bản v1.0 (Flat, RTL gốc commit 480d12b): rtl/, tb/, constraints/, synthesis_reports/, layout_reports/
    └── v1.1_macro/                        # Bản v1.1 (5 Hard Macro, RTL cũ commit bae0a1f): rtl/, tb/, constraints/, synthesis_reports/, layout_reports/
```

---

## 4. Hướng dẫn chạy mô phỏng & Code Coverage (Simulation)

### 4.1. Chuẩn bị môi trường trước khi chạy

1. **Cài đặt QuestaSim / ModelSim** và thêm thư mục thực thi (`win64`) vào biến môi trường `PATH` (ví dụ trên Windows: `C:\altera\25.1std\questa_fse\win64`). Kiểm tra nhanh trong terminal:
   ```bash
   vsim -version
   vlog -version
   vcover -version
   ```
2. **Chọn shell phù hợp:**
   - Nếu dùng **Cách 1 (`Makefile`)** trên Windows: mở terminal **Git Bash** hoặc **MSYS2** (đã cài `make`), vì `sim/Makefile` sử dụng `SHELL := /bin/bash`, `-o pipefail`, các lệnh Unix (`mkdir`, `rm`, `grep`, `tee`) và `MSYS_NO_PATHCONV=1`.
   - Nếu chạy trên **PowerShell / CMD** (không có `make`) hoặc dùng trực tiếp giao diện phần mềm **QuestaSim GUI**: hãy dùng **Cách 2 (`run.do`)**.
3. **Luôn chuyển vào thư mục `sim/` trước khi chạy mọi lệnh:**
   ```bash
   cd sim
   ```
   > **Quan trọng:** `filelist.f`, `Makefile`, `run.do` và `tb_viterbi_top.v` đều dùng đường dẫn tương đối (`../rtl/`, `../tb/`, `../tb/data_file/`). Nếu chạy từ thư mục gốc, `vsim` sẽ không tìm thấy file nguồn hoặc báo lỗi đọc `../tb/data_file/input.txt`.

---

### 4.2. Cách 1: Sử dụng `Makefile` (Khuyên dùng trong Git Bash / MSYS2 / Linux)

Đứng tại thư mục `sim/`, bạn có thể dùng các lệnh sau:

| Mục đích | Lệnh chạy | Mô tả chi tiết |
| :--- | :--- | :--- |
| **Xem hướng dẫn nhanh** | `make help` | In danh sách toàn bộ target và giá trị mặc định của các biến (`TB`, `COV_TYPE`, `COV_RPT`, `COV_PER_TB_HTML`). |
| **Chạy Testbench Top** | `make` *(hoặc `make sim`)* | Biên dịch RTL dùng chung vào `work/rtl_lib/`, chạy `tb_viterbi_top` (1025 vector), lưu log tại `logs/sim/tb_viterbi_top.log`, cập nhật `summary.txt` và in `[RESULT]`. |
| **Chạy 1 Testbench bất kỳ** | `make sim TB=<tên_tb>` | Chạy chế độ console (`vsim -c`) cho testbench chỉ định. Ví dụ: `make sim TB=tb_met_upd`. |
| **Chạy 1 Unit Test** | `make unit TB=<tên_tb>` *(hoặc `make <tên_tb>`)* | Ví dụ: `make unit TB=tb_in_buf` hoặc viết gọn `make tb_ctrl` (hỗ trợ cả 7 unit test: `tb_in_buf`, `tb_ctrl`, `tb_bmc`, `tb_acs`, `tb_met_upd`, `tb_sur_mem`, `tb_trb`). |
| **Chạy toàn bộ 7 Unit Test** | `make all_unit` | Tự động chạy lần lượt 7 unit testbench, in bảng tổng hợp và cập nhật `summary.txt`. |
| **Chạy toàn bộ Regression** | `make regress` | Chạy tất cả 8 testbench (7 unit + `tb_viterbi_top`) và in trực tiếp bảng tổng hợp `summary.txt`. |
| **Mở Waveform GUI** | `make gui` *(hoặc `make gui TB=<tên_tb>`)* | Mở QuestaSim GUI (mặc định `TB=tb_viterbi_top`), tự động add tín hiệu của `DUT` và gom nhóm các khối con bên trong `dut` (ẩn biến trung gian của testbench), chạy `run -all` và `wave zoom full`. |
| **Đo Coverage 1 Testbench** | `make cov TB=<tên_tb>` *(hoặc `make cov_unit TB=<tên_tb>`)* | Biên dịch RTL với `+cover=sbceft` vào `work/rtl_cov_lib/`, chạy `vsim -coverage`, xuất `../cov_store/cov_<TB>.ucdb`, báo cáo text `../cov_store/reports/cov_<TB>.txt` và HTML `../coverage_html/<TB>/`. |
| **Đo & gộp Coverage toàn bộ** | `make cov_all` | Chạy `make cov` cho toàn bộ 8 testbench trong `COV_TESTS` (chỉ xuất 1 bộ HTML gộp chính vào `../coverage_html/`), tự động gọi `make cov_merge` và cập nhật `summary.txt`. |
| **Gộp các UCDB hiện có** | `make cov_merge` | Gộp các file `../cov_store/cov_*.ucdb` thành `../cov_store/cov_merged.ucdb`, xuất `../cov_store/summary.txt`, `../cov_store/details_du.txt` và HTML `../coverage_html/`. |
| **Cập nhật bảng tổng hợp** | `make summary` | Tổng hợp trạng thái toàn bộ log hiện có thành 1 file duy nhất `sim/summary.txt`. |
| **Dọn dẹp file tạm** | `make clean` | Xóa sạch `logs/`, `work/`, `summary.txt`, `../cov_store/`, `../coverage_html/`, `transcript`, `*.wlf`, `modelsim.ini`. |

**Các biến tùy chọn trong `Makefile`:**
- `TB`: Tên module testbench cần chạy (mặc định: `tb_viterbi_top`).
- `DUT_INST`: Tên instance DUT bên trong testbench (mặc định: `dut` — khớp với toàn bộ 8 testbench hiện tại).
- `COV_TYPE`: Loại coverage thu thập khi biên dịch RTL (mặc định: `sbceft` = Statement, Branch, Condition, Expression, FSM, Toggle).
- `COV_RPT`: Bộ lọc hạng mục khi in báo cáo text & HTML (mặc định: `bcesf` theo V-Plan; đặt `COV_RPT=bcesft` để hiển thị thêm Toggle).
- `COV_TESTS`: Danh sách testbench chạy trong `make cov_all` (có thể ghi đè, ví dụ `make cov_all COV_TESTS="tb_ctrl tb_viterbi_top"`).
- `COV_PER_TB_HTML`: `1` khi chạy lẻ `make cov` (mặc định tạo HTML riêng); `0` khi chạy `make cov_all` để chỉ giữ `../coverage_html/` bản gộp.

**Cấu trúc đầu ra mô phỏng & coverage:**
```text
sim/
├── summary.txt                  # Bảng tổng hợp PASS/FAIL, số testcase, thời gian và Errors/Warnings
├── logs/
│   ├── sim/                     # Log chạy chính từng TB (tb_*.log)
│   ├── cov/                     # Log chạy khi đo coverage (sim_cov_*.log)
│   └── build/                   # Log biên dịch (rtl.log, rtl_cov.log, <tb>.log)
└── work/                        # Thư viện biên dịch tạm của QuestaSim

cov_store/                       # Cơ sở dữ liệu coverage (.ucdb), summary.txt, details_du.txt & reports/
coverage_html/                   # Báo cáo HTML tổng hợp (mở coverage_html/index.html)
```

**Ví dụ quy trình chạy nhanh:**
```bash
cd sim
make regress           # Chạy toàn bộ 8 TB (7 unit + top) và xem bảng summary.txt
make gui TB=tb_ctrl    # Mở waveform kiểm tra FSM của ctrl
make cov_all           # Chạy & gộp Code Coverage -> ../coverage_html/index.html
```

---

### 4.3. Cách 2: Sử dụng `run.do` trong QuestaSim / ModelSim (Không cần `make`)

Script `sim/run.do` hỗ trợ cả giao diện **GUI** lẫn dòng lệnh **Batch mode** (chạy trực tiếp trên PowerShell, CMD hoặc Bash).

#### A. Chạy trên giao diện QuestaSim / ModelSim GUI

1. Mở phần mềm **QuestaSim / ModelSim**.
2. Tại cửa sổ **Transcript**, chuyển vào thư mục `sim/` của dự án (dùng dấu `/` trong Tcl):
   ```tcl
   cd D:/HUST/2026.1/VLSI/Viterbi_decoder/sim
   ```
   *(Thay đổi phần đầu đường dẫn cho đúng vị trí thư mục repo trên máy của bạn.)*
3. Chọn một trong các lệnh sau tùy nhu cầu:
   ```tcl
   do run.do                  ;# Chạy Top testbench (tb_viterbi_top) + mở waveform đầy đủ
   do run.do tb_in_buf        ;# Chạy Unit test tb_in_buf + mở waveform
   do run.do tb_ctrl          ;# Chạy Unit test tb_ctrl + mở waveform
   do run.do cov              ;# Chạy tb_viterbi_top + thu thập & xuất Code Coverage
   do run.do tb_ctrl cov      ;# Chạy tb_ctrl + thu thập & xuất Code Coverage
   ```
   - Khi chạy ở chế độ GUI, `run.do` mặc định chỉ add tín hiệu của `DUT` (`dut/*`) và gom nhóm các khối con bên trong `dut` (ẩn các biến đếm/chuỗi của testbench để tránh lặp), sau đó chạy `run -all` và `wave zoom full`.
   - Khi bật tham số `cov`, kết quả được lưu vào `cov_store/cov_<TB>.ucdb`, `cov_store/reports/cov_<TB>.txt` và thư mục HTML `coverage_html/<TB>/`.

#### B. Chạy từ Terminal bằng `vsim -c` (Batch mode — dùng được trên PowerShell / CMD)

Mở PowerShell, CMD hoặc Bash, chuyển vào thư mục `sim/` và chạy trực tiếp:
```bash
cd sim

# Chạy Top testbench (tb_viterbi_top)
vsim -c -do "do run.do; quit -f"

# Chạy một Unit testbench bất kỳ
vsim -c -do "do run.do tb_in_buf; quit -f"
vsim -c -do "do run.do tb_ctrl; quit -f"
vsim -c -do "do run.do tb_bmc; quit -f"
vsim -c -do "do run.do tb_acs; quit -f"
vsim -c -do "do run.do tb_met_upd; quit -f"
vsim -c -do "do run.do tb_sur_mem; quit -f"
vsim -c -do "do run.do tb_trb; quit -f"

# Chạy kèm thu thập Code Coverage
vsim -c -do "do run.do cov; quit -f"
vsim -c -do "do run.do tb_ctrl cov; quit -f"
```
Nếu muốn gộp nhiều file `.ucdb` đã tạo trong `cov_store/` mà không dùng `make`:
```bash
vcover merge ../cov_store/cov_merged.ucdb ../cov_store/cov_*.ucdb
vcover report -summary -code bcesf ../cov_store/cov_merged.ucdb
MSYS_NO_PATHCONV=1 vcover report -html -output ../coverage_html -details -code bcesf -instance=/. ../cov_store/cov_merged.ucdb
```
> **Lưu ý:** Nếu gõ lệnh `vcover` thủ công trong Git Bash/MSYS2 có chứa đường dẫn instance bắt đầu bằng `/` (ví dụ `-instance=/tb_ctrl/dut`), cần thêm tiền tố `MSYS_NO_PATHCONV=1` ở đầu lệnh để tránh Git Bash tự chuyển đổi thành đường dẫn Windows.

#### C. Biên dịch thủ công toàn bộ bằng `filelist.f` (tùy chọn)
```tcl
cd D:/HUST/2026.1/VLSI/Viterbi_decoder/sim
vlib work
vlog -timescale "1ns/1ps" -work work -f filelist.f
vsim -voptargs="+acc" work.tb_viterbi_top
```

---

### 4.4. Quy ước đọc kết quả PASS / FAIL của các Testbench

Toàn bộ 8 testbench dùng chung một định dạng log chuẩn:
- **Header & Thông tin (`=== BAT DAU MO PHONG: ... ===`, `[INFO]`):** nêu tên testbench, mã hạng mục kiểm chứng và phạm vi/số lượng vector.
- **Chi tiết kiểm thử (`[PASS]` / `[FAIL]` / `[ERROR]`):**
  - Các unit test nhỏ (`tb_in_buf`, `tb_ctrl`, `tb_bmc`, `tb_met_upd`, `tb_sur_mem`, `tb_trb`) in từng ca `[PASS]`/`[FAIL]`.
  - Các testbench số lượng vector lớn (`tb_acs` với 324 tổ hợp 3-bit, `tb_viterbi_top` với 1.025 vector `data_file` + vét cạn 65.536 đầu vào 16-bit) in tiến độ/mốc hoàn thành và tối đa 10 dòng `[FAIL]` đầu tiên nếu có lỗi để giữ log gọn.
- **Tổng kết cuối log (`[SUMMARY]` & `=== KET QUA ... ===`):**
  - `[SUMMARY] TB=<tb> | Total=<tổng> | Pass=<đạt> | Fail=<lỗi> | Time=<thời_gian>`
  - `=== KET QUA <tb>: PASS 100% (0 loi) ===` (hoặc `FAIL (<số> loi)`).
  - Kết thúc với `Errors: 0, Warnings: 0` (chế độ batch và coverage không bật `+acc` nên không phát sinh cảnh báo `vopt-10908` hay `Suppressed Warnings`).
  - Khi chạy bằng `Makefile`, hàm `check_sim_log` tự động kiểm tra log (không lỗi/cảnh báo và có `PASS 100%`) rồi in `>>> [RESULT] <TB>: PASS` hoặc `FAIL`.

---

### 4.5. Hướng dẫn chạy Tổng hợp logic (Genus) & Thiết kế vật lý (Innovus)

1. **Tổng hợp logic bằng Cadence Genus 23.17:**
   ```bash
   # Tổng hợp 5 khối con (ctrl, in_buf, met_upd, sur_mem, trb)
   cd synthesis
   genus -f scripts/genus_blocks.tcl

   # Tổng hợp mức Top (viterbi_top) ghép 5 Hard Macro
   genus -f synthesis.tcl
   ```
   Đầu ra nằm tại `synthesis/outputs/` (`viterbi_top_netlist.v`, `viterbi_top.sdc`) và `synthesis/reports/` (`area_report.txt`, `power_report.txt`, `timing_report.txt`, `qor_summary.txt`).

2. **Thiết kế vật lý phân cấp 5 Hard Macro bằng Cadence Innovus 23.10:**
   ```bash
   # Bước 1: Layout 5 khối con và xuất Hard Macro (LEF/LIB/GDS vào physical_design/macros/)
   cd physical_design/blocks
   bash run_all.sh

   # Bước 2: Tích hợp vật lý mức Top (viterbi_top), chạy STA / DRC / Connectivity và xuất viterbi.gds
   cd ..
   bash run_top.sh
   ```
   Đầu ra sign-off nằm tại `physical_design/viterbi.gds` và `physical_design/reports/` (`report_timing_setup.rpt`, `report_timing_hold.rpt`, `report_area.rpt`, `report_power.rpt`, `report_drc.rpt`, `report_connectivity.rpt`, `layout_top.png`).

---

## 5. Hướng dẫn sử dụng Git & Phối hợp nhóm

### 5.1. Quy định vùng code (Tránh xung đột Merge Conflict)

Mỗi thành viên chỉ chỉnh sửa trong phạm vi file được phân công theo Verification Plan:
- **Nguyễn Văn Hiếu (`nvh1811`):** Thiết kế RTL trong `rtl/`, tài liệu thiết kế trong `docs/` và cấu hình mô phỏng trong `sim/` (`Makefile`, `run.do`, `filelist.f`).
- **Nguyễn Đình Tuyển (`tuyen123-1`):** Phụ trách unit test nhóm `021` và `023`: `tb/tests/tb_in_buf.v`, `tb/tests/tb_ctrl.v`, `tb/tests/tb_sur_mem.v`, `tb/tests/tb_trb.v`.
- **Vũ Nguyễn Đăng Nhật (`nt1001120224`):** Phụ trách unit test nhóm `022` và top `024`: `tb/tests/tb_bmc.v`, `tb/tests/tb_acs.v`, `tb/tests/tb_met_upd.v`, `tb/tb_top/tb_viterbi_top.v`.

---

### 5.2. Lần đầu tải dự án về máy (Clone)

```bash
git clone https://github.com/nvh1811/viterbi_decoder.git
cd viterbi_decoder
```

---

### 5.3. Quy trình làm việc (Pull → Sửa file → Chạy mô phỏng → Commit → Push)

Cả nhóm thống nhất làm việc trên nhánh `main` theo đúng 5 bước sau:

1. **Bước 1 — Kéo code mới nhất về trước khi sửa file:**
   ```bash
   git pull origin main
   ```
2. **Bước 2 — Chỉnh sửa file & chạy mô phỏng kiểm tra:**
   - Sửa các file được phân công trong `rtl/` hoặc `tb/`.
   - Vào thư mục `sim/` chạy `make` / `make all_unit` (hoặc `do run.do`) để đảm bảo không lỗi cú pháp và đạt 100% PASS.
3. **Bước 3 — Kiểm tra file thay đổi:**
   - Thư mục `sim/work/`, `sim/logs/`, `cov_store/`, `coverage_html/` và các file tạm mô phỏng đã được liệt kê trong `.gitignore`; chỉ stage các file mã nguồn/tài liệu bạn chủ ý chỉnh sửa.
4. **Bước 4 — Kiểm tra thay đổi:**
   ```bash
   git status
   ```
5. **Bước 5 — Lưu thay đổi (Commit) và đẩy lên GitHub (Push):**
   ```bash
   git add <đường_dẫn_file_đã_sửa>
   git commit -m "[RTL/TB] Mo ta ngan gon noi dung sua"
   git push origin main
   ```

---

### 5.4. Bảng tra cứu nhanh các lệnh Git thường dùng

| Mục đích | Câu lệnh Git |
| :--- | :--- |
| Kéo code mới nhất từ GitHub về máy | `git pull origin main` |
| Xem trạng thái các file đang sửa | `git status` |
| Xem chi tiết các dòng code vừa sửa | `git diff` |
| Xem lịch sử commit gọn gàng | `git log --oneline` |
| Hủy bỏ thay đổi của 1 file (chưa `git add`) | `git checkout -- <đường_dẫn_file>` |
| Bỏ file ra khỏi vùng chuẩn bị commit (đã lỡ `git add`) | `git reset HEAD <đường_dẫn_file>` |
| Tạm cất code đang sửa dở để `git pull` | `git stash` *(lấy lại bằng `git stash pop`)* |

---

### 5.5. Cách xử lý khi bị từ chối Push hoặc gặp xung đột (Conflict)

- **Trường hợp 1: Báo lỗi `rejected - non-fast-forward` khi `git push`** (do thành viên khác vừa push commit mới lên `main`):
  ```bash
  git pull --rebase origin main
  git push origin main
  ```
- **Trường hợp 2: Báo lỗi `CONFLICT` khi `git pull`:**
  1. Mở file bị báo lỗi trong VS Code, tìm các đoạn đánh dấu `<<<<<<<`, `=======`, `>>>>>>>`.
  2. Chọn giữ code phù hợp (**Accept Current Change**, **Accept Incoming Change**, hoặc **Accept Both Changes**), sau đó lưu file (`Ctrl + S`).
  3. Chạy lại mô phỏng trong `sim/` để kiểm tra, rồi hoàn tất merge/push:
     ```bash
     git add <file_bị_xung_đột>
     git commit -m "Fix merge conflict"
     git push origin main
     ```
