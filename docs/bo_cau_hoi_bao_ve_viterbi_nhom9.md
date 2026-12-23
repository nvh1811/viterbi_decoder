# Bộ Câu Hỏi & Đáp Án Bảo Vệ Đồ Án VLSI — Bộ Giải Mã Viterbi (`viterbi_top`, Nhóm 9)

> [!TIP]
> **Chiến thuật bảo vệ với Thầy & Anh Giang:**
> 1. **Trả lời đúng trọng tâm ngay 1–2 câu đầu** (định nghĩa → kết luận → bằng chứng thực tế trong dự án). Không vòng vo dài dòng để tránh bị hỏi xoáy sang các nhánh phụ.
> 2. **Luôn mở sẵn đúng file** trên máy theo bản đồ file ở [Mục 1.4](#c4-các-thông-số-ppa-kết-luận-nằm-ở-report-nào-chỉ-ra) để khi bị hỏi "chỉ ra trên Spec / RTL / Report" là bấm tới ngay trong 3 giây.
> 3. **Nắm chắc 2 "cạm bẫy" dễ bị hỏi nhất ở bản `v2.0` của nhóm:**
>    - Tại sao số cell giảm mạnh còn **292 cell** (tổng hợp) / **64 FF**? → Trả lời bằng **4 kỹ thuật tối ưu PPA** của nhóm ([Mục 1.6](#c6-tại-sao-số-cell-và-diện-tích-nhỏ-như-vậy-nhóm-đã-tối-ưu-những-gì)).
>    - Tại sao `report_power.rpt` mức Top ghi `0.283 mW` nhưng kết luận là **`1.223 mW`**, và tại sao trong `report_timing_setup.rpt` chu kỳ `4.0 ns` nhưng `Capture Clock Edge = 2.000 ns`? → Xem giải thích chi tiết ở [Mục 1.4](#c4-các-thông-số-ppa-kết-luận-nằm-ở-report-nào-chỉ-ra) và [Mục 2.8](#g8-sta-setup-time-hold-time-và-cách-đọc-báo-cáo-timing).

---

## Tóm tắt nhanh các con số "thuộc lòng" của dự án Nhóm 9 (`v2.0` Final)

| Hạng mục | Thông số của nhóm (`v2.0`) | So với Spec / Bản cũ (`v1.0` / `v1.1`) |
| :--- | :--- | :--- |
| **Thuật toán & Tham số** | Hard-decision Viterbi, $K = 3$ (4 state), $R = 1/2$, $g_1 = 111$, $g_2 = 101$ | Vào 16 bit → Ra 8 bit, độ trễ **8 chu kỳ** (nhận khung mới mỗi 9 chu kỳ) |
| **Kiến trúc tối ưu** | **Register-Exchange `4 × 6` bit** (24 FF) + **PM 3-bit không tràn** (`max ≤ 5`) + init bước 0 trực tiếp | Giảm từ 96 FF → **64 FF** (-33.3%), độ trễ 18 → **8 chu kỳ** (nhanh 2.25×) |
| **Số Cell & Clock Gating** | **292 cell** (Synthesis 5 khối) / **311 active cell** (Layout gồm 3 buffer Top), **4 ICG (`ICGX1`)** cho 58/58 FF datapath | Giảm **53.2%** số active cell so với `v1.0` Flat (664 cell) |
| **Tần số (Performance)** | **250 MHz** ($T = 4.0\text{ ns}$), Setup Slack Top = **`+0.075 ns`** (OCV + SI On, góc `ss_1.62_125`) | Yêu cầu $\ge 200\text{ MHz}$ ✅ (tất cả 5 macro đều met $\ge +0.415\text{ ns}$) |
| **Diện tích (Area)** | **`6,656.513 µm²`** (`6,624.138 µm²` 5 Hard Macro + `32.375 µm²` 3 buffer Top) | Yêu cầu $\le 7,000\,\mu\text{m}^2$ ✅ (giảm **50.8%** so với `v1.1`: `13,528.6 µm²`) |
| **Công suất (Power)** | **`1.223 mW`** (`0.940 mW` tổng 5 Macro + `0.283 mW` mức Top) | Yêu cầu $\le 1.5\text{ mW}$ ✅ (giảm **41.8%** so với `v1.1`: `2.101 mW`) |
| **Kiểm chứng & Sign-off** | **65,536/65,536** vét cạn + **1,025/1,025** `data_file` + **100.00% Code Coverage**, **0 DRC**, **0 Connectivity**, **0 Error** | Sạch sign-off tuyệt đối ✅ |

---

# PHẦN 1: BẢO VỆ VỚI THẦY (Thuật toán, Spec ↔ RTL, Công nghệ SKY130, PPA & Code)

## C1. Khoảng cách Hamming là gì? Chọn lớn nhất hay bé nhất? Tại sao? Chỉ trong Spec và ánh xạ lên RTL

### 1. Trả lời ngắn gọn (20 giây)
- **Định nghĩa:** Khoảng cách Hamming (Hamming distance) giữa hai chuỗi nhị phân cùng độ dài là **số lượng vị trí bit khác nhau** giữa hai chuỗi đó. Với cặp 2-bit nhận $r = r_1 r_0$ và cặp mã chuẩn của nhánh $c = X_1 X_2$, khoảng cách Hamming chính là **Branch Metric (BM)**:
  $$BM = (r_1 \oplus X_1) + (r_0 \oplus X_2) \in \{0, 1, 2\}$$
- **Chọn lớn nhất hay bé nhất?** Chọn **bé nhất** (tích lũy thành Path Metric `PM` rồi chọn đường đi có tổng `PM` **nhỏ nhất**).
- **Tại sao chọn bé nhất?** Theo nguyên lý **ước lượng hợp lý cực đại (Maximum Likelihood Decoding)** trên kênh nhị phân đối xứng (BSC) có xác suất lỗi bit $p < 0.5$: khoảng cách Hamming càng nhỏ nghĩa là số bit bị nhiễu làm sai lệch càng ít, do đó xác suất chuỗi mã đó là chuỗi thực sự được phát đi là **cao nhất**. (Nếu chọn lớn nhất sẽ chọn đúng chuỗi khác xa chuỗi nhận nhất → giải mã sai hoàn toàn).

### 2. Chỉ ra trong Spec ([Nhóm 9_Specs_v2.0.pdf](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/docs/Nhóm%209_Specs_v2.0.pdf))
- **Trang 4 — Mục 1.3 (Bảng 1.1):** Định nghĩa `BM (Branch Metric)` là khoảng cách Hamming giữa cặp bit nhận và cặp mã chuẩn của nhánh (`0..2`).
- **Trang 6 — Mục 2.3 (Phạm vi thuật toán):** Nêu rõ *"Đường đi thắng cuộc là đường hợp lệ có tổng khoảng cách Hamming nhỏ nhất qua 8 bước trellis"*.
- **Trang 8 — Mục 3.3 (Tính metric và survivor):** Biểu thức tường minh:
  `BM = (in_buf_rx[1] XOR X1) + (in_buf_rx[0] XOR X2)`.
- **Trang 26–28 — Mục 9.2 (Module `bmc`, Bảng 9.5 & Hình 9.5):** Bảng chân lý 4×4 và công thức tối ưu cổng XOR/AND tính 4 giá trị `acs_bm00..acs_bm11`.

### 3. Ánh xạ lên RTL
- **Tính khoảng cách Hamming (Branch Metric) cho bước 1..7** — module `bmc` trong [met_upd.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/rtl/met_upd.v#L2-L16):
  ```verilog
  wire diff = in_buf_rx[1] ^ in_buf_rx[0]; // Bit thấp (LSB) = 1 khi 2 bit khác nhau
  wire same = ~diff;                       // = 1 khi 2 bit giống nhau

  assign acs_bm00 = { in_buf_rx[1] &  in_buf_rx[0], diff}; // So với 00
  assign acs_bm01 = { in_buf_rx[1] & ~in_buf_rx[0], same}; // So với 01
  assign acs_bm10 = {~in_buf_rx[1] &  in_buf_rx[0], same}; // So với 10
  assign acs_bm11 = {~in_buf_rx[1] & ~in_buf_rx[0], diff}; // So với 11
  ```
  > **Mẹo nếu thầy hỏi "Sao không viết phép cộng `(r[1]^0) + (r[0]^0)` mà viết ngoặc nhọn `{..., ...}`?"**
  > Trả lời: Em rút gọn logic tổ hợp cho 2-bit: khoảng cách Hamming chỉ bằng `2` (`2'b10`) khi **cả 2 bit đều lệch** (dùng 1 cổng AND cho bit cao MSB), bằng `1` (`2'b01`) khi **lệch đúng 1 bit** (dùng chung `diff`/`same` cho bit thấp LSB), giúp tiết kiệm bộ cộng 2-bit và giảm độ trễ đường găng.
- **Tính khoảng cách Hamming bước 0 trực tiếp từ `init_rx = input_data[15:14]`** — [met_upd.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/rtl/met_upd.v#L62-L64) (`init_bm00`, `init_bm11`).
- **Chọn đường đi có tổng khoảng cách Hamming bé nhất:**
  - Tại mỗi bước (ACS) — [met_upd.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/rtl/met_upd.v#L28-L32): `assign met_upd_dec = (sum_a > sum_b);` và `assign met_upd_nxt_pm = met_upd_dec ? sum_b : sum_a;` (khi hòa `sum_a == sum_b` ưu tiên chọn nhánh A → `dec = 0`).
  - Tại bước cuối (`DONE`) — [trb.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/rtl/trb.v#L23-L33): cây so sánh 2 tầng tìm `min_st` có `PM` nhỏ nhất (ưu tiên hòa `00 → 01 → 10 → 11`).

---

## C2. Đoạn nào trong Spec thể hiện sơ đồ lưới Trellis? Ánh xạ lên RTL ở đâu?

### 1. Chỉ ra trong Spec ([Nhóm 9_Specs_v2.0.pdf](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/docs/Nhóm%209_Specs_v2.0.pdf))
- **Trang 6–7 — Mục 3.1 (Hình 3.1):** Quy ước trạng thái $s_1 s_0$, trạng thái kế tiếp $\{u, s_1\}$, đa thức sinh $X_1 = u \oplus s_1 \oplus s_0$ (`111`), $X_2 = u \oplus s_0$ (`101`).
- **Trang 8 — Mục 3.2 (Bảng 3.2 & Hình 3.2):** **Đây là chỗ thể hiện trực tiếp nhất lưới Trellis 4 trạng thái qua 8 bước xử lý** và bảng ánh xạ cha A / cha B + cặp mã nhánh:

  | Trạng thái đích (`d1d0`) | Cha A (`{d0,0}`) / Cặp mã | Cha B (`{d0,1}`) / Cặp mã |
  | :---: | :---: | :---: |
  | `00` | `00` / `00` | `01` / `11` |
  | `01` | `10` / `10` | `11` / `01` |
  | `10` | `00` / `11` | `01` / `00` |
  | `11` | `10` / `01` | `11` / `10` |

- **Trang 35 — Mục 9.4.4 (Bảng 9.9):** Ánh xạ lưới Trellis thành cách đấu nối 4 khối `acs_00..acs_11`.
- **Trang 38 — Mục 9.5.4 (Bảng 9.12):** Ánh xạ kết nối cha → con trên lưới Trellis vào 4 thanh ghi lịch sử `hist00..hist11` của `sur_mem`.

### 2. Ánh xạ lên RTL (2 nơi thể hiện kết cấu dây lưới Trellis)
1. **Kết nối 4 khối `acs` trong [met_upd.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/rtl/met_upd.v#L76-L110):** Mỗi `acs_XX` nối cứng chính xác 2 PM cha và 2 BM nhánh theo Bảng 3.2:
   - `acs_00`: cha A = `pm00` (`acs_bm00`), cha B = `pm01` (`acs_bm11`) → `nxt_pm00`, `sur_mem_dec[0]`
   - `acs_01`: cha A = `pm10` (`acs_bm10`), cha B = `pm11` (`acs_bm01`) → `nxt_pm01`, `sur_mem_dec[1]`
   - `acs_10`: cha A = `pm00` (`acs_bm11`), cha B = `pm01` (`acs_bm00`) → `nxt_pm10`, `sur_mem_dec[2]`
   - `acs_11`: cha A = `pm10` (`acs_bm01`), cha B = `pm11` (`acs_bm10`) → `nxt_pm11`, `sur_mem_dec[3]`
   - **Khởi tạo nhánh bước 0 từ state `00`** ([met_upd.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/rtl/met_upd.v#L114-L118)): từ `00` chỉ đi tới được `00` (`init_bm00`) và `10` (`init_bm11`); hai trạng thái không tới được `01`, `11` gán giá trị phạt `3'd5`.
2. **Kết nối truyền lịch sử cha → con trong [sur_mem.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/rtl/sur_mem.v#L17-L20):**
   ```verilog
   hist00 <= {met_upd_dec[0] ? hist01[4:0] : hist00[4:0], met_upd_dec[0]}; // cha 00 hoặc 01
   hist01 <= {met_upd_dec[1] ? hist11[4:0] : hist10[4:0], met_upd_dec[1]}; // cha 10 hoặc 11
   hist10 <= {met_upd_dec[2] ? hist01[4:0] : hist00[4:0], met_upd_dec[2]}; // cha 00 hoặc 01
   hist11 <= {met_upd_dec[3] ? hist11[4:0] : hist10[4:0], met_upd_dec[3]}; // cha 10 hoặc 11
   ```

---

## C3. Cell là gì? Làm sao từ công nghệ SKY130 (130nm) mà cell lại có kích thước hàng chục đến ~150 µm²? (Vẽ hình layout giải thích)

> [!IMPORTANT]
> Đây là câu hỏi kiểm tra **bản chất vật lý thiết kế vi mạch** mà nhóm trước không trả lời được. Khi trả lời, bạn cần phân biệt rõ **Gate Length ($L = 130\text{ nm}$)** với **diện tích của 1 transistor** và **diện tích của 1 Standard Cell**.

### 1. Standard Cell là gì?
- **Standard Cell (ô tiêu chuẩn)** là một khối mạch logic cơ bản đã được thiết kế sẵn layout vật lý ở mức transistor (như `INVX1`, `NAND2X1`, `XOR2X1`, `DFFX1`, `ICGX1`, `CLKBUFX4`...) và đóng gói trong thư viện chuẩn (`sky130_scl_9T.lef` / `.lib`).
- Mọi standard cell trong cùng một thư viện đều có **chiều cao (Cell Height) cố định bằng nhau** (trong thư viện `sky130_scl_9T` của nhóm là **9 Track = $9 \times 0.46\,\mu\text{m} = 4.14\,\mu\text{m}$**) để xếp thành từng hàng (`row`) nối tiếp thanh nguồn `VDD` và đất `VSS` tự động trong quá trình Placement, còn **chiều rộng (Cell Width)** thay đổi theo độ phức tạp và công suất lái (`X1`, `X2`, `X4`, `X8`...) và luôn là **bội số nguyên của pitch ngang (`0.46 µm`)**.

### 2. Tại sao công nghệ 130 nm ($0.13\,\mu\text{m}$) mà 1 cell không phải $(0.13\,\mu\text{m})^2 = 0.017\,\mu\text{m}^2$, mà lại lên tới vài chục ~ 150 µm²?

Trả lời theo **3 bước nhân kích thước** (vừa nói vừa vẽ hình lên bảng/giấy):

#### Bước 1: Con số `130 nm` ($0.13\,\mu\text{m}$) CHỈ LÀ chiều dài kênh dẫn tối thiểu $L_{\min}$ (độ rộng đường Poly Gate), KHÔNG PHẢI kích thước cả transistor!
Khi vẽ layout mặt bằng (Top-View) của **1 transistor MOSFET đơn**, ngoài cực Gate rộng $L \approx 0.15\,\mu\text{m}$ (ở SKY130 $L_{\min} = 0.15\,\mu\text{m}$), ta bắt buộc phải có thêm theo luật thiết kế DRC:
- **Hai vùng khuếch tán Source (S) và Drain (D)** nằm hai bên Gate.
- **Lỗ tiếp xúc (Contact — `licon`/`mcon`)** ở S và D (mỗi contact $\sim 0.17\,\mu\text{m}$), cộng thêm khoảng cách từ Contact đến Gate (Poly-to-Contact spacing) và phần khuếch tán bao quanh Contact (Diffusion enclosure).
- **Chiều rộng kênh dẫn $W$** (để đảm bảo dòng dẫn đủ lớn, $W$ thường gấp $3\text{–}10\times L$; đặc biệt PMOS có độ linh động lỗ trống $\mu_p \approx \frac{1}{2}\mu_n$ nên $W_p$ thường to gấp $1.5\text{–}2\times W_n$).
- **Phần Poly nhô ra khỏi vùng khuếch tán (Poly endcap)** để tránh rò rỉ S–D.

#### Bước 2: Vẽ hình layout mặt bằng (Top-View) 1 Standard Cell chuẩn CMOS (ví dụ Inverter `INVX1` trên `sky130_scl_9T`)

```text
  <------------- Chiều rộng Cell = N × Pitch (0.46 um) ------------->
  |<--- 1.38 um (3 tracks cho INVX1) --->|
  +======================================+  <-- Thanh nguồn VDD (met1, ngang)    ^
  |  . . . . . .  N-WELL  . . . . . . .  |                                       |
  |   +------+   +------+   +------+     |                                       |
  |   |  S   |===| Gate |===|  D   |     |  <-- PMOS (W_p lớn ~ 1.0 - 1.3 um)    |
  |   | [C]  |   |(Poly)|   | [C]  |     |      [C] = Contact (licon + mcon)     |
  |   +------+   |L=0.15|   +------+     |                                       |
  |              |  um  |                |                                     Chiều cao
  |  --- khoảng cách an toàn N-Well ---  |  <-- DRC N-Well-to-N+ spacing       CỐ ĐỊNH
  |      (chống chốt dòng Latch-up)      |      + không gian đi dây local        9T =
  |              | Gate |                |        nối Gate/Drain (li1/met1)    4.14 um
  |   +------+   |(Poly)|   +------+     |                                       |
  |   |  S   |===|      |===|  D   |     |  <-- NMOS (W_n ~ 0.6 - 0.8 um)        |
  |   | [C]  |   +------+   | [C]  |     |                                       |
  |   +------+              +------+     |                                       |
  +======================================+  <-- Thanh đất VSS (met1, ngang)      v
```

Nhìn vào hình trên, **chiều cao chuẩn 1 hàng (Cell Height)** trong SKY130 9T bắt buộc phải đủ chứa:
$$\text{Height} = \underbrace{\text{VDD rail}}_{\sim 0.4\,\mu\text{m}} + \underbrace{\text{PMOS } W_p + \text{enclosure}}_{\sim 1.5\,\mu\text{m}} + \underbrace{\text{N-Well spacing + routing}}_{\sim 1.0\,\mu\text{m}} + \underbrace{\text{NMOS } W_n + \text{enclosure}}_{\sim 0.9\,\mu\text{m}} + \underbrace{\text{VSS rail}}_{\sim 0.4\,\mu\text{m}} \approx \mathbf{4.14\,\mu\text{m}} \text{ (= 9 tracks } \times 0.46\,\mu\text{m)}$$

#### Bước 3: Nhân lên theo số lượng Transistor và kích thước thực tế trong dự án (`sky130_scl_9T.lef`)
- **Số cột Poly (Contacted Poly Pitch — CPP):** Mỗi cặp PMOS/NMOS cùng 1 cực Gate chiếm khoảng 1–2 track ngang (`0.46–0.92 µm`), thêm biên trái/phải cách cell kế cận theo luật DRC.
- **Công thức ước tính diện tích 1 Standard Cell:**
  $$\text{Area}_{\text{cell}} = \text{Cell Width} \times \text{Cell Height} = (N_{\text{tracks}} \times 0.46\,\mu\text{m}) \times 4.14\,\mu\text{m}$$
- **Số liệu thực tế trích từ [sky130_scl_9T.lef](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/lef/sky130_scl_9T.lef) của nhóm:**

  | Standard Cell | Số transistor (ước lượng) | Kích thước ($W \times H$) | Diện tích thực tế |
  | :--- | :---: | :---: | :---: |
  | `INVX1` (cổng đảo) | 2 | `1.38 × 4.14 µm` (3T × 9T) | **`5.713 µm²`** |
  | `NAND2X1` / `NOR2X1` | 4 | `1.84 × 4.14 µm` (4T × 9T) | **`7.618 µm²`** |
  | `XOR2X1` | ~10–12 | `3.68 × 4.14 µm` (8T × 9T) | **`15.235 µm²`** |
  | `ICGX1` (Clock Gating) | ~16–18 | `6.44 × 4.14 µm` (14T × 9T) | **`26.662 µm²`** |
  | `ADDFX1` (Full Adder) | ~28 | `7.82 × 4.14 µm` (17T × 9T) | **`32.375 µm²`** |
  | `DFFX1` (FF không reset) | ~20–24 | `8.28 × 4.14 µm` (18T × 9T) | **`34.279 µm²`** |
  | `DFFRX1` (FF có reset) | ~24–28 | `9.20 × 4.14 µm` (20T × 9T) | **`38.088 µm²`** |
  | Cell phức tạp lớn (Scan FF + Set/Reset drive lớn / Multi-bit FF / 40–80 transistor) | ~50–100+ | ~`20–36 × 4.14 µm` (hoặc double-height) | **~`80 – 150 µm²`** |

- **Câu chốt ghi điểm:** *"Như vậy 130 nm chỉ là bề rộng đường Poly (Gate Length) — chi tiết nhỏ nhất quang khắc vẽ được. Khi nhân thêm vùng S/D, contact, chiều rộng $W_p/W_n$, khoảng cách N-Well chống latch-up, thanh nguồn VDD/VSS (làm chiều cao cell cố định $4.14\,\mu\text{m}$), và nhân theo số transistor bên trong cell (ví dụ FF có ~24–28 transistor rộng ~9 µm → $38\,\mu\text{m}^2$, hay cell lớn nhiều transistor/drive lớn có thể tới $100\text{–}150\,\mu\text{m}^2$), thì diện tích 1 cell lớn gấp hàng trăm đến hàng nghìn lần $(0.13\,\mu\text{m})^2$ là hoàn toàn bình thường."*

---

## C4. Các thông số PPA kết luận nằm ở report nào? Chỉ ra chính xác

> [!WARNING]
> **Phân biệt cực rõ 2 giai đoạn báo cáo:**
> - **Synthesis (Genus)** nằm ở `synthesis/reports/` và `synthesis/blocks/<khối>/reports/`: chỉ là ước lượng **trước layout** (chưa có dây thực tế, chưa có CTS, chưa có RC ký sinh thực).
> - **Post-Route Sign-off (Innovus)** nằm ở `physical_design/reports/` và `physical_design/blocks/<khối>/reports/`: **Đây mới là số liệu PPA kết luận chính thức!**

### Bảng bản đồ chỉ thẳng từng file báo cáo cho Thầy / Anh Giang

| Thông số PPA kết luận | Giá trị cuối cùng (`v2.0`) | File báo cáo cần mở chỉ ra | Dòng cụ thể cần chỉ |
| :--- | :--- | :--- | :--- |
| **Performance (Tần số & Setup Slack)** | **250 MHz** ($T = 4.0\text{ ns}$), **Slack Top = `+0.075 ns`** (OCV + SI On) | [report_timing_setup.rpt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/reports/report_timing_setup.rpt#L8-L27) | Dòng 8: `Path 1: MET (0.075 ns)`<br>Dòng 27: `Slack:= 0.075` |
| **Slack nội bộ 5 Macro** | `ctrl: +1.657`, `in_buf: +0.415`, `met_upd: +0.418`, `sur_mem: +0.512`, `trb: +0.512 ns` | `physical_design/blocks/<khối>/reports/report_timing.rpt` (VD: [met_upd/report_timing.rpt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/blocks/met_upd/reports/report_timing.rpt#L8-L28)) | Dòng 8: `Path 1: MET (0.418 ns)` |
| **Area (Diện tích Top Layout)** | **`6,656.513 µm²`** (`6,624.138 µm²` 5 Macro + `32.375 µm²` 3 buffer Top; Core kèm filler `10,705.267 µm²`) | [report_area.rpt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/reports/report_area.rpt#L1-L3) và [report_gates.rpt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/reports/report_gates.rpt#L22-L38) | `report_area.rpt` dòng 3: `Inst Count = 8, Total Area = 6656.513`<br>`report_gates.rpt` dòng 27 & 34: 3 Buffer + 5 Macro |
| **Power (Công suất tổng)** | **`1.223 mW`** = **`0.283 mW`** (mức Top) + **`0.940 mW`** (tổng 5 Macro: `0.0705 + 0.1731 + 0.3021 + 0.2326 + 0.1614`) | Top: [report_power.rpt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/reports/report_power.rpt#L192-L198)<br>5 Macro: `physical_design/blocks/<khối>/reports/report_power.rpt` (VD: [met_upd/report_power.rpt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/blocks/met_upd/reports/report_power.rpt#L183-L189)) | Dòng `Total Power` của Top (`0.28335555 mW`) cộng với `Total Power` của 5 Macro |
| **Sign-off DRC & Connectivity** | **0 DRC**, **0 Connectivity** | [report_drc.rpt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/reports/report_drc.rpt) và [report_connectivity.rpt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/reports/report_connectivity.rpt) | `No DRC violations were found`<br>`Found no problems or warnings.` |
| **Báo cáo Synthesis (đối chiếu)** | QoR Top (`Slack 142.8 ps`, `Area 6639.374`) & 5 khối | [synthesis/reports/qor_summary.txt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/synthesis/reports/qor_summary.txt) và [PPA_Comparison_v1.0_v1.1_v2.0.md](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/docs/PPA_Comparison_v1.0_v1.1_v2.0.md) | Bảng tổng hợp so sánh 3 phiên bản |

> [!NOTE]
> **Cách giải thích khi Thầy hỏi: "Sao `report_power.rpt` mức Top chỉ ghi `0.283 mW` mà bảng kết luận của em là `1.223 mW`?"**
> Chỉ thẳng vào dòng 99–107 của [physical_design/reports/report_power.rpt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/reports/report_power.rpt#L97-L108):
> `# of cell(s) missing power table: 5` (`ctrl, in_buf, met_upd, sur_mem, trb`).
> Khi xuất mô hình `.lib` của 5 Hard Macro bằng `write_timing_model`, file `.lib` đó **chỉ chứa bảng timing và điện dung chân (pin cap)** chứ không chứa bảng công suất nội (`internal power`) và rò (`leakage power`) bên trong macro. Vì vậy, `0.283 mW` ở Top mới chỉ tính công suất của 3 buffer Top + công suất chuyển mạch trên dây nối và pin ngoài giữa 5 macro. Muốn có **tổng công suất thực của cả chip**, bắt buộc phải cộng thêm công suất đã phân tích post-route của từng macro con (`0.940 mW`) → $0.940 + 0.283 = \mathbf{1.223\text{ mW}}$. (Trả lời câu này là thầy/anh Giang đánh giá cực kỳ cao vì chứng tỏ bạn thực sự hiểu tool!).

---

## C5. Internal, Switching, Leakage Power là gì? Công thức Switching Power và 5 loại Leakage Power

### 1. Phân loại 3 thành phần công suất trong báo cáo Genus / Innovus
Tổng công suất tiêu thụ của mạch CMOS gồm **Công suất động (Dynamic Power)** và **Công suất tĩnh (Static / Leakage Power)**:
$$P_{\text{total}} = \underbrace{P_{\text{switching}} + P_{\text{internal}}}_{P_{\text{dynamic}}} + \underbrace{P_{\text{leakage}}}_{P_{\text{static}}}$$

1. **Switching Power ($P_{\text{switching}}$ — Công suất chuyển mạch tải ngoài):**
   - Là công suất tiêu thụ để **nạp và xả điện dung tải bên ngoài** (điện dung dây nối $C_{\text{wire}}$ và điện dung ngõ vào của các cell kế tiếp $C_{\text{pin}}$) mỗi khi tín hiệu chuyển trạng thái $0 \to 1 \to 0$.
   - **Công thức:**
     $$P_{\text{sw}} = \alpha \cdot C_L \cdot V_{DD}^2 \cdot f$$
     Trong đó:
     - **$\alpha$ (Switching Activity Factor — hệ số hoạt động):** xác suất trung bình (hoặc số lần chuyển trạng thái $0 \to 1$ trung bình) trên một chu kỳ clock. *(Lưu ý: nếu định nghĩa theo xác suất toggle cả lên & xuống thì công thức có hệ số $\frac{1}{2}$: $P_{\text{sw}} = \frac{1}{2} \alpha_{\text{toggle}} C_L V_{DD}^2 f$; trong Innovus mặc định không có VCD thì `input_activity = 0.2` — xem dòng 173–175 trong `report_power.rpt`).*
     - **$C_L$:** tổng điện dung tải ngoài (wire cap + fanout pin cap).
     - **$V_{DD}$:** điện áp nguồn (ở corner `wc` của nhóm là `1.62 V`).
     - **$f$:** tần số xung nhịp (`250 MHz`).
2. **Internal Power ($P_{\text{internal}}$ — Công suất nội bên trong cell):**
   - Là công suất tiêu thụ **bên trong bản thân standard cell** khi chuyển mạch, gồm 2 thành phần:
     - **Short-circuit power ($P_{\text{sc}}$):** dòng ngắn mạch tức thời chạy thẳng từ `VDD` xuống `VSS` trong khoảng thời gian chuyển tiếp (rise/fall transition) khi cả PMOS và NMOS đều đang cùng dẫn một phần ($V_{tn} < V_{\text{in}} < V_{DD} - |V_{tp}|$). Transition càng chậm thì $P_{\text{sc}}$ càng lớn!
     - **Internal capacitance charging:** nạp/xả các tụ ký sinh bên trong cell (ví dụ tụ nội giữa các tầng cổng trong `DFFX1`, `XOR2X1`, `ICGX1` — kể cả khi ngõ ra Q không đổi nhưng chân `CLK` của Flip-Flop vẫn toggle liên tục).
3. **Leakage Power ($P_{\text{leakage}}$ — Công suất rò / công suất tĩnh):**
   - Là công suất tiêu thụ ngay cả khi mạch **không chuyển mạch (trạng thái tĩnh)**, do các dòng rò không lý tưởng chảy qua transistor MOSFET ở trạng thái tắt:
     $$P_{\text{leak}} = I_{\text{leak}} \cdot V_{DD}$$
   - Trong công nghệ 130 nm như SKY130, $P_{\text{leak}}$ chiếm tỷ lệ rất nhỏ (trong `met_upd` chỉ ~`0.067%`), nhưng ở công nghệ tiên tiến (<28 nm, 7 nm, 3 nm) $P_{\text{leak}}$ tăng theo hàm mũ và trở thành vấn đề lớn.

### 2. 5 loại Leakage Power (5 cơ chế dòng rò trong CMOS MOSFET)

> [!TIP]
> Thầy hỏi đúng số lượng **"5 loại"** (theo giáo trình CMOS VLSI / Kaushik Roy): hãy liệt kê rành mạch cả tên tiếng Anh và bản chất vật lý 1 câu ngắn cho mỗi loại:

1. **Subthreshold Leakage ($I_{\text{sub}}$ — Dòng rò dưới ngưỡng):** Dòng khuếch tán yếu chạy giữa Drain và Source khi $V_{GS} < V_{th}$ (transistor đang khóa). Đây là thành phần rò **lớn nhất** trong CMOS, tăng theo hàm mũ khi giảm $V_{th}$ hoặc tăng nhiệt độ ($125^\circ\text{C}$).
2. **Gate Oxide Tunneling Leakage ($I_{\text{gate}}$ — Dòng xuyên hầm qua lớp oxit cổng):** Khi lớp cách điện $\text{SiO}_2$ ở cực Gate rất mỏng, điện trường mạnh khiến electron xuyên hầm lượng tử trực tiếp từ kênh/S/D xuyên qua oxit vào cực Gate (gồm Direct tunneling và Fowler–Nordheim tunneling).
3. **Reverse-Biased p–n Junction Leakage ($I_{\text{rev}}$ — Dòng rò tiếp giáp p–n phân cực ngược):** Dòng rò từ vùng khuếch tán Source/Drain xuống đế (Substrate/Well) khi tiếp giáp p–n bị phân cực ngược, gồm khuếch tán hạt tải thiểu số và dòng sinh–tái hợp + xuyên hầm vùng-sang-vùng (BTBT – Band-to-Band Tunneling).
4. **GIDL (Gate-Induced Drain Leakage — Dòng rò cực máng cảm ứng bởi cực cổng):** Xảy ra tại vùng chồng lấn giữa Gate và Drain khi Drain ở điện áp cao ($V_{DD}$) còn Gate ở mức thấp ($0\text{ V}$ hoặc âm), tạo vùng nghèo sâu và sinh cặp electron–lỗ trống xuyên hầm chảy từ Drain xuống Substrate.
5. **Punch-through / DIBL-induced Leakage (Dòng đánh thủng kênh / Hạ thấp rào thế do cực máng):** Ở transistor kênh ngắn, vùng nghèo (depletion region) của Drain mở rộng chạm sang vùng nghèo của Source, làm hạ thấp rào thế kênh dẫn (DIBL) khiến dòng chạy xuyên sâu dưới bề mặt giữa Source và Drain dù Gate đang tắt. *(Một số tài liệu liệt kê loại thứ 5 là **Gate Current due to Hot-Carrier Injection** — dòng hạt tải nóng bơm vào lớp oxit cổng; bạn có thể nhắc kèm nếu thầy hỏi thêm).*

---

## C6. Tại sao số Cell và Diện tích thấp như vậy? Nhóm đã tối ưu những gì?

> [!IMPORTANT]
> **Số liệu đối chứng thực tế của Nhóm 9:**
> - Bản gốc `v1.0` (Flat): **624 cell** (Synthesis) / **664 active cell** (Layout), **96 FF**, diện tích **`9,253.5 µm²`** (bản `v1.1` 5 Macro là **`13,528.6 µm²`**), tần số chưa đạt 200 MHz (`-0.081 ns`).
> - Bản tối ưu `v2.0` (5 Hard Macro): **292 cell** (Synthesis) / **311 active cell** (Layout), **64 FF**, diện tích **`6,656.5 µm²`** (-50.8% so với `v1.1`), tần số **250 MHz**, công suất **`1.223 mW`** (-41.8%).

**Trả lời gọn bằng 5 kỹ thuật tối ưu cốt lõi (đều đã chứng minh vét cạn 65,536/65,536 tổ hợp 16-bit PASS 100%):**

1. **Đổi kiến trúc Survivor từ Traceback RAM (`8×4` = 32 FF) sang Register-Exchange `4×6` (24 FF):**
   - Với mã chập $K = 3$, **2 bit bản tin cuối cùng $\{u_6, u_7\}$ luôn nằm sẵn trong chỉ số trạng thái cuối $\{s_0, s_1\}$**, nên mỗi trạng thái chỉ cần lưu 6 bit lịch sử cũ hơn (`hist00..11[5:0]`).
   - Loại bỏ toàn bộ mạch truy vết ngược 8 chu kỳ, bộ đếm `tb_cnt`, thanh ghi dịch đầu ra ở `trb`, MUX đọc/ghi RAM → giảm **32 FF → 24 FF**, rút FSM từ 5 trạng thái xuống **3 trạng thái (`IDLE / RUN / DONE`)**, độ trễ giảm từ **18 → 8 chu kỳ**.
2. **Rút gọn Path Metric từ 5-bit (có mạch bão hòa) xuống 3-bit không tràn + Init bước 0 trực tiếp:**
   - Khi nhận khung ở `IDLE`, cặp bit đầu `input_data[15:14]` đi thẳng vào `met_upd` khởi tạo bước 0: `(pm00, pm01, pm10, pm11) = (init_bm00, 5, init_bm11, 5)`, nên `in_buf` giảm từ 16 FF xuống **14 FF** (và xuất trực tiếp 2 bit cao nhất `frm_reg[13:12]`, bỏ hoàn toàn MUX 8:1).
   - Nhờ khởi tạo phạt là `5` (vừa đủ loại đường không hợp lệ vì đường hợp lệ tốt nhất ở bước 0 có `PM ≤ 2`), nhóm đã kiểm chứng vét cạn cả **65,536/65,536** tổ hợp 16-bit: mọi tổng `sum_a, sum_b ≤ 7` và mọi PM lưu trong thanh ghi luôn `≤ 5` → **không bao giờ tràn 3-bit**, xóa sạch mạch kiểm tra bão hòa và thu hẹp 40% bộ cộng/so sánh của 4 khối `acs`.
3. **Tối ưu mạch tổ hợp `bmc` và `trb`:**
   - `bmc` tính trực tiếp 4 khoảng cách Hamming bằng cổng `XOR/AND` dùng chung tín hiệu `diff`/`same` thay vì 4 bộ cộng 2-bit.
   - `trb` dùng cây so sánh 2 tầng 3-bit (chỉ 3 bộ so sánh) kết hợp MUX song song, chốt thẳng `output_data` trong 1 chu kỳ.
4. **Chèn Integrated Clock Gating (`ICGX1`) & bỏ reset bất đồng bộ không cần thiết ở datapath:**
   - Mở khóa `*ICGX*` trong Genus (`lp_insert_clock_gating true`), chèn **4 cell `ICGX1`** quản lý **58/58 FF datapath** (`in_buf`, `met_upd`, `sur_mem`, `trb`) → vừa cắt MUX giữ giá trị (feedback MUX ở từng FF, giảm cell area ~`650 µm²`), vừa ngắt xung clock khi `IDLE/DONE` giảm mạnh dynamic power.
   - Bỏ chân reset `rstn` trên 50 FF datapath (`frm_reg`, `pm00..11`, `hist00..11`) vì mọi khung mới luôn nạp đè toàn bộ trước/trong `RUN` → tool chọn `DFFX1` (`34.28 µm²`) nhỏ hơn `DFFRX1` (`38.09 µm²`) và giảm tải mạng reset (chỉ giữ `rstn` ở `ctrl` và `output_data` trong `trb`).
5. **Tối ưu Floorplan 5 Hard Macro:**
   - Căn kích thước Core từng macro đúng bội số `CoreSite (0.46 × 4.14 µm)`, lề gọn `1.84 µm`, power ring `met3/met4` gọn `0.52/0.30/0.20 µm`, đặt 5 macro theo 2 cột đúng luồng dữ liệu để giảm chiều dài dây và diện tích khoảng trống.

---

## C7. Các câu Thầy hay hỏi xoáy để kiểm tra "có thực sự hiểu code RTL không"

| Câu hỏi xoáy có thể gặp | Trả lời chuẩn, ngắn gọn |
| :--- | :--- |
| **Phân biệt `=` (blocking) và `<=` (non-blocking) trong code của em?** | `=` dùng trong **mạch tổ hợp** (`always @(*)` ở `ctrl.v` tính `nxt_st`) — thực thi tuần tự ngay lập tức. `<=` dùng trong **mạch tuần tự** (`always @(posedge clk)` tạo Flip-Flop) — tất cả vế phải được tính trước rồi cập nhật **đồng thời** sau cạnh lên clock, tránh race condition. |
| **`assign` là gì? Khác gì với `always`?** | `assign` là phép gán liên tục cho kiểu `wire`, tổng hợp thành mạch tổ hợp hoặc nối dây trực tiếp. `always` gán cho biến kiểu `reg` (trong Verilog là kiểu lưu trữ trong khối procedural: `always @(*)` tổng hợp ra **mạch tổ hợp**, còn `always @(posedge clk)` tổng hợp ra **Flip-Flop**). |
| **Sao `in_buf`, `met_upd`, `sur_mem` không có `negedge rstn`? Nhỡ ban đầu toàn `X` thì sao?** | Không ảnh hưởng vì ở cạnh nhận khung `E0` (`IDLE` + `viterbi_enable = 1`): `in_buf` nạp đè đủ 14 bit mới, `met_upd` khởi tạo đè cả 4 thanh ghi PM bằng `(init_bm00, 5, init_bm11, 5)`, còn `sur_mem` dịch trái 1 bit/chu kỳ qua **7 bước RUN** nên toàn bộ 6 bit lịch sử cũ (`X`) bị đẩy hết ra ngoài trước khi đến `DONE`. |
| **Tại sao `sur_mem` chỉ lưu 6 bit mà giải mã được đủ 8 bit `output_data[7:0]`?** | Vì với $K = 3$, trạng thái của bộ mã hóa chập chính là 2 bit đầu vào gần nhất: `state = {s1, s0} = {u7, u6}`. Ở cuối khung, 6 bit đầu `{u0..u5}` lấy từ `win_hist[5:0]`, còn 2 bit cuối lấy thẳng từ `min_st`: `{win_hist, min_st[0], min_st[1]}`. *(Lưu ý thứ tự bit: `s1 = min_st[1]` là bit mới nhất `u7` đứng ở LSB `output_data[0]`, `s0 = min_st[0]` là `u6` đứng ở `output_data[1]`).* |
| **Tại sao trong `sur_mem.v` dùng `hist00 <= {met_upd_dec[0] ? hist01[4:0] : hist00[4:0], met_upd_dec[0]}` — tại sao bit ghép vào LSB lại chính là `met_upd_dec` chứ không phải bit đầu vào `u`?** | Nhờ quy ước đánh số trạng thái $s_1 s_0 \to \{u, s_1\}$: hai cha của trạng thái đích $d_1 d_0$ là `cha A = {d0, 0}` và `cha B = {d0, 1}`. Khi dịch chuyển vào $d_1 d_0$, bit bị đẩy ra khỏi thanh ghi trạng thái chính là bit thấp $s_0$ của cha: bằng `0` nếu đến từ cha A (`dec = 0`), bằng `1` nếu đến từ cha B (`dec = 1`). Vì thế bit bị đẩy ra khỏi trạng thái cha luôn **trùng khớp 100%** với `met_upd_dec`! |
| **Trong `ctrl.v`, tại sao có `default: nxt_st = IDLE;` và `start_flag = rstn && ...`?** | FSM dùng 2 bit (`cur_st[1:0]`) cho 3 trạng thái hợp lệ nên dư mã lỗi `2'b11`. Nhánh `default` đảm bảo nếu mạch bị nhiễu rơi vào `2'b11` thì tự phục hồi về `IDLE` ở chu kỳ sau, tắt hết 4 cờ enable và không phát `output_done` (đã test bằng `TC-10`). Còn `rstn &&` trong `start_flag` khóa chặt cờ nạp/init khi đang giữ reset bất đồng bộ. |
| **Tại sao `pm01` và `pm11` ở bước 0 lại khởi tạo bằng `3'd5` chứ không phải `7` hay `3`?** | Nếu đặt `3` thì có thể bị đường không hợp lệ vượt mặt đường hợp lệ có nhiễu; nếu đặt `7` thì ở bước 1 cộng thêm `BM = 2` thành `9` gây **tràn 3-bit** (`>7`). Đặt `5` là giá trị toán học tối ưu: bước 0 các trạng thái hợp lệ `00, 10` có `PM ≤ 2`, nên ở bước 1 mọi phép cộng `5 + BM ≤ 7` (không tràn), đồng thời các đường xuất phát từ `01, 11` có tổng tối thiểu `5`, luôn lớn hơn đường từ `00, 10` (tối đa `2 + 2 = 4`) → đảm bảo bị loại 100% ở bước 1! |

---

# PHẦN 2: BẢO VỆ VỚI ANH GIANG (Synthesis Genus, SDC, Layout Innovus & STA)

## G1. Các bước chạy Cadence Genus (Logic Synthesis)

Quy trình tổng hợp logic (ánh xạ trực tiếp từ [genus_blocks.tcl](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/synthesis/scripts/genus_blocks.tcl) và [synthesis.tcl](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/synthesis/synthesis.tcl) của nhóm):

```mermaid
flowchart LR
    A["1. Set Search Path<br/>(init_lib_search_path<br/>init_hdl_search_path)"] --> B["2. Read Libraries<br/>(read_libs .lib<br/>& cấu hình dont_use/ICG)"]
    B --> C["3. Read RTL & Elaborate<br/>(read_hdl .v<br/>elaborate top)"]
    C --> D["4. Read Constraints<br/>(read_sdc .sdc)"]
    D --> E["5. Synthesis 3 bước<br/>(syn_generic -> syn_map<br/>-> syn_opt)"]
    E --> F["6. Reports & Outputs<br/>(report_* & write_hdl<br/>write_sdc)"]
```

Chi tiết từng bước và lệnh trong dự án của nhóm:
1. **Thiết lập đường dẫn thư viện & RTL:** `set_db init_lib_search_path ../lib/`, `set_db init_hdl_search_path ../rtl/`.
2. **Đọc thư viện chuẩn (`.lib`) & cấu hình cell:**
   - `read_libs sky130_ss_1.62_125_nldm.lib` (ở mức Top đọc thêm 5 file `*_ss.lib` của 5 Hard Macro).
   - Cấm Scan FF: `set_db [get_db lib_cells *SDFF*] .dont_use true`.
   - Mở khóa và bật Clock Gating (ở 5 khối con): `set_db [get_db lib_cells *ICGX*] .dont_use false`, `set_db lp_insert_clock_gating true`.
3. **Đọc mã RTL & Elaborate:** `read_hdl <file>.v` → `elaborate <top>` (kiểm tra cú pháp, dựng cây phân cấp module, gắn tham số, kiểm tra lỗi chưa nối chân; ở Top set `dont_touch true` cho 5 instance macro `u_*`).
4. **Đọc ràng buộc thời gian (SDC):** `read_sdc ../constraints/<file>.sdc` (và set `syn_*_effort high`).
5. **Tổng hợp 3 pha:**
   - **`syn_generic`:** biên dịch RTL sang cổng logic chung không phụ thuộc công nghệ (generic GTECH gates), tối ưu biểu thức đại số Boolean và chia sẻ tài nguyên.
   - **`syn_map`:** ánh xạ (technology mapping) các cổng generic sang **standard cell thực tế** của thư viện SKY130 (`NAND2X1`, `AOI21X1`, `DFFX1`, `ICGX1`...) thỏa mãn timing/area.
   - **`syn_opt` (và `syn_opt -incremental`):** tối ưu sau mapping (sizing cell, chèn buffer, tái cấu trúc cây logic trên critical path để đạt slack dương và giảm diện tích/công suất). *(Ở mức Top vì 5 macro đã map sẵn nên chỉ cần chạy `syn_opt`).*
6. **Xuất báo cáo & đầu ra cho Backend (Innovus):**
   - Báo cáo: `report_area`, `report_gates`, `report_power`, `report_clock_gating`, `report_timing`, `report_qor`.
   - Đầu ra: `write_hdl > *_netlist.v` (Gate-level Netlist) và `write_sdc > *.sdc` (SDC sau tổng hợp).

---

## G2. File Constraint (`.sdc`) chứa những ràng buộc gì?

**SDC (Synopsys Design Constraints)** là file đặc tả môi trường timing và quy tắc thiết kế cho cả Genus và Innovus.

### 1. Các ràng buộc nhóm đã khai báo trong [constraints.sdc](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/constraints/constraints.sdc) và 5 file block SDC:
- **`create_clock`:** Khai báo xung nhịp, chu kỳ $T$ và độ rộng xung (`waveform`). Trong dự án: `create_clock -name clk -period 4.0 -waveform {0 2.0} [get_ports clk]` → **250 MHz**, duty cycle 50%.
- **`set_clock_transition`:** Thời gian chuyển mức cạnh lên/xuống (`rise`/`fall` slew) của xung clock trước CTS (`0.1 ns`).
- **`set_clock_uncertainty`:** Độ bất định của clock (`0.1 ns`), dùng để dự phòng cho **clock skew** (trước CTS) và **clock jitter** (biến thiên nguồn dao động), làm giảm Required Time để thiết kế an toàn hơn.
- **`set_input_delay -max`:** Độ trễ tín hiệu bên ngoài trước khi đến chân input của chip/macro (ở Top đặt `0.5 ns` cho mọi input trừ `clk`; ở các block con như `met_upd.sdc` chia ngân sách timing theo từng bus `0.5 / 0.7 / 1.2 ns`).
- **`set_output_delay -max`:** Thời gian tín hiệu đầu ra phải đến sớm hơn cạnh clock để đáp ứng mạch ngoài + setup time của FF kế tiếp (ở Top đặt `0.5 ns`; ở `met_upd.sdc` đặt `1.0 ns` cho `sur_mem_dec` và `2.2 ns` cho `trb_pm`).

### 2. Các ràng buộc quan trọng khác thường gặp trong SDC (phòng anh Giang hỏi mở rộng)
- **Design Rule Constraints (DRC logic):** `set_max_transition` (giới hạn độ dốc slew lớn nhất để tránh short-circuit power & delay lớn), `set_max_capacitance` (tải điện dung tối đa 1 pin lái được), `set_max_fanout` (số cổng tối đa 1 ngõ ra kéo được).
- **Môi trường I/O:** `set_driving_cell` (mô phỏng cell bên ngoài đang lái chân input), `set_load` (điện dung tải ngoài gắn vào chân output).
- **Clock nâng cao:** `set_clock_latency` (độ trễ nguồn + mạng clock trước CTS), `create_generated_clock` (clock chia tần/rẽ nhánh).
- **Timing Exceptions (ngoại lệ timing):** `set_false_path` (đường không cần kiểm tra timing, VD đường reset bất đồng bộ hoặc giao miền clock bất đồng bộ), `set_multicycle_path` (đường cho phép chạy trong nhiều hơn 1 chu kỳ clock), `set_max_delay` / `set_min_delay`.

---

## G3. Các bước Layout (Physical Design Flow) & Floorplan Density là gì?

### 1. Quy trình Layout trên Cadence Innovus (10 bước chuẩn trong [run_block_common.tcl](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/blocks/run_block_common.tcl) và [run_top.tcl](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/scripts/run_top.tcl))

```mermaid
flowchart TD
    S1["1. Import Design<br/>(Netlist .v + LEF/TLEF + MMMC view)"] --> S2["2. Floorplan & Macro Placement<br/>(Core size, IO margin, Halo, I/O Pins)"]
    S2 --> S3["3. Power Planning<br/>(Global Nets, Add Ring, Add Stripe, Special Route)"]
    S3 --> S4["4. Placement & Pre-CTS Opt<br/>(place_opt_design / place_design)"]
    S4 --> S5["5. CTS — Clock Tree Synthesis<br/>(CLKBUF/CLKINV, clock_opt_design / ccopt_design)"]
    S5 --> S6["6. Routing — NanoRoute<br/>(Timing-Driven + SI-Driven, route_design)"]
    S6 --> S7["7. Add Filler Cells<br/>(FILL64..FILL1 lấp khe trống, nối liên tục N-Well/VDD/VSS)"]
    S7 --> S8["8. RC Extraction & Post-Route STA<br/>(extract_rc, OCV setup & hold)"]
    S8 --> S9["9. Physical Verification<br/>(check_drc = 0, check_connectivity = 0)"]
    S9 --> S10["10. Sign-off Export<br/>(Macro: LEF/LIB/GDS | Top: merge viterbi.gds)"]
```

- **Lưu ý quy trình Bottom-Up 5 Hard Macro của nhóm:** Chạy bước 1→10 cho **5 khối con** (`ctrl, in_buf, met_upd, sur_mem, trb`), xuất mỗi khối thành 1 Hard Macro gồm 4 file (`.lef`, `_ss.lib`, `_ff.lib`, `.gds`) → Tổng hợp mức Top → Chạy bước 1→10 cho **`viterbi_top`** ghép 5 Hard Macro và `write_stream -merge` ra `viterbi.gds`.

### 2. Floorplan Density (Core Utilization) là gì?
- **Định nghĩa:** Là **tỷ lệ phần trăm diện tích chiếm bởi các Standard Cell (và Macro) trên tổng diện tích vùng Core**:
  $$\text{Core Utilization (Density)} = \frac{\text{Tổng diện tích Cell + Macro}}{\text{Diện tích vùng Core}}$$
- **Nếu đặt Density quá cao (VD > 90–95% ngay từ đầu):**
  - Không còn khe trống để tool chèn buffer khi tối ưu timing (`place_opt_design`), không còn chỗ đặt clock buffer khi chạy **CTS**, gây **tắc nghẽn đi dây (Routing Congestion)**, phát sinh hàng loạt lỗi **DRC (Short/Spacing)** và timing không hội tụ.
- **Nếu đặt Density quá thấp (VD < 40–50%):**
  - Lãng phí diện tích silicon (không đạt chỉ tiêu Area), các cell nằm xa nhau → dây dài → tăng RC ký sinh → giảm tốc độ và tăng Switching Power.
- **Thông số thực tế nhóm đã dùng:**
  - Trong 5 khối macro con (khối nhỏ, dây ít): mật độ **pre-CTS ~83–87%**, sau khi chèn CTS buffer/opt lên **~87–95%**, phần khe còn lại được lấp sạch bằng `FILL1..FILL64` và vẫn đạt **0 DRC**.
  - Ở mức Top (`viterbi_top`): 5 Hard Macro + 3 buffer chiếm **`6,656.5 / 10,705.3 µm² ≈ 62.2%`** diện tích Core, chừa rãnh routing trung tâm `11.96 µm` và khe ngang `8.28 µm` (cùng Halo `2.5 µm`) để đi bus 24-bit `trb_hist`, 12-bit `trb_pm` và nguồn `met4/met5` sạch 0 DRC.

---

## G4. Hướng Metal (ngang/dọc) và Power Grid (VDD/VSS): So sánh có Macro và Không Macro

### 1. Hướng đi dây từng lớp Metal trong SKY130 ([sky130_scl_9T.tlef](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/lef/sky130_scl_9T.tlef))

| Lớp Metal | Hướng ưu tiên (Preferred Direction) | Pitch | Min Width | Vai trò chính trong dự án Nhóm 9 (`v2.0`) |
| :---: | :---: | :---: | :---: | :--- |
| **`met1`** | **Ngang (Horizontal)** | `0.46 µm` | `0.14 µm` | Thanh nguồn/đất follow-pin (VDD/VSS) của standard cell + đi dây cục bộ trong cell |
| **`met2`** | **Dọc (Vertical)** | `0.46 µm` | `0.14 µm` | Đi dây tín hiệu dọc trong macro & Top + **Pin I/O cạnh Top/Bottom** của 5 macro |
| **`met3`** | **Ngang (Horizontal)** | `0.69 µm` | `0.30 µm` | Lớp đi dây cao nhất trong 5 macro + **Power Ring Top/Bottom** của macro + **Pin I/O cạnh Left/Right** |
| **`met4`** | **Dọc (Vertical)** | `0.69 µm` | `0.30 µm` | **Power Ring Left/Right & Power Stripe dọc** trong macro + **Ring Left/Right & Spine dọc** ở Top + routing Top |
| **`met5`** | **Ngang (Horizontal)** | `3.22 µm` | `1.60 µm` | **Power Ring Top/Bottom & 3 cặp Power Stripe ngang** mức Top (thả `via4` cấp nguồn cho 5 macro) |

> **Tại sao các lớp kim loại liền kề phải đặt vuông góc xen kẽ (H – V – H – V – H)?**
> 1. Tránh chồng chéo ngắn mạch trên cùng 1 lớp, dễ luồn dây rẽ nhánh qua `via` mà không chặn đường nhau (giảm congestion).
> 2. **Giảm điện dung ghép (Coupling Capacitance — Crosstalk)** giữa hai lớp kế tiếp vì diện tích chồng lấn giữa dây ngang và dây dọc chỉ là 1 điểm giao nhỏ thay vì chạy song song dài.

### 2. VDD, VSS dùng metal mấy? Khác nhau thế nào giữa CÓ Macro (Hierarchical `v2.0`) và KHÔNG Macro (Flat `v1.0`)?

| Tiêu chí | Thiết kế KHÔNG Macro (**Flat** — bản `v1.0`) | Thiết kế CÓ 5 Hard Macro (**Hierarchical** — bản `v2.0`) |
| :--- | :--- | :--- |
| **Cấu trúc phân cấp nguồn** | Chỉ có **1 tầng lưới nguồn duy nhất** cho toàn chip. | Chia làm **2 tầng lưới nguồn** để không bị chập ngắn mạch (`short`) giữa Top và bên trong Macro. |
| **Power Ring (Vòng nguồn)** | 1 vòng quanh Core (thường dùng lớp trên cùng dày, điện trở nhỏ: `met5` ngang / `met4` dọc, hoặc `met3/met4`). | - **Bên trong 5 Macro con:** Top/Bottom = **`met3`** (H), Left/Right = **`met4`** (V) (`width=0.52, spacing=0.30 µm`).<br>- **Mức Top (`viterbi_top`):** Top/Bottom = **`met5`** (H), Left/Right = **`met4`** (V) (`width=1.8, spacing=1.8 µm`). |
| **Power Stripe (Sọc nguồn)** | Sọc chạy thẳng từ trên xuống dưới (hoặc ngang) qua toàn bộ vùng standard cell. | - **Bên trong 5 Macro con:** 1 cặp stripe dọc **`met4`** (`width=1.2 µm` đủ rộng đón `via4`).<br>- **Mức Top:** **3 cặp stripe ngang `met5`** (`width=1.8 µm`) chạy ngang qua tâm 5 macro và thả **`via4`** xuống stripe/ring `met4` của macro + **1 cặp spine dọc `met4`** chạy giữa rãnh trung tâm cấp cho 3 buffer Top. |
| **Special Route (`route_special`)** | Chạy `sroute` nối `core_pin` (`met1` follow-pin của mọi standard cell) lên thẳng Ring/Stripe. | - **Trong Macro:** `route_special` nối `core_pin` (`met1`) lên `met3/met4`.<br>- **Mức Top:** 5 Macro đã nhận nguồn trực tiếp từ `met5` qua `via4` (`update_power_vias`); còn `route_special` chỉ nối `core_pin` trên `met1` (tắt jogging/layer change) cho std cell ở rãnh giữa để **không đâm dây vào vùng chặn (`OBS`)** của 5 macro! |
| **Giới hạn lớp đi dây tín hiệu** | Dùng tự do toàn bộ `met1..met5`. | - **Trong Macro:** giới hạn `design_top_routing_layer = met3`, xuất LEF chặn `OBS` đến `met4`, **chừa trống hoàn toàn `met5`** cho Top.<br>- **Mức Top:** dùng full `met1..met5`. |

---

## G5. CTS (Clock Tree Synthesis) là gì? Tại sao cần? Dùng cell nào và tại sao cần cả Buffer & Inverter?

### 1. CTS là gì và tại sao cần CTS?
- **Định nghĩa:** **CTS (Clock Tree Synthesis — Tổng hợp cây xung nhịp)** là bước xây dựng mạng phân phối xung nhịp (dạng cây cân bằng như H-tree/balanced tree) từ cổng `clk` đến chân clock (`CK`) của tất cả các Flip-Flop / ICG trong thiết kế.
- **Tại sao bắt buộc phải có CTS?**
  - Trước CTS, clock được coi là **lý tưởng (ideal clock)**: 1 chân `clk` kéo thẳng tất cả Flip-Flop (fanout cực lớn) với độ trễ = 0.
  - Thực tế vật lý, 1 nguồn clock không thể kéo trực tiếp hàng chục/hàng nghìn Flip-Flop vì tải điện dung $C$ quá lớn sẽ làm **slew/transition bị bẹt (chậm)**, độ trễ từ nguồn đến các FF gần–xa chênh lệch lớn (**Clock Skew lớn**), dễ gây **vi phạm Hold time** (nếu capture clock đến trễ hơn launch clock) và giảm tần số hoạt động (**vi phạm Setup time**).
  - **Mục tiêu của CTS:** Giảm tối thiểu **Clock Skew** (độ lệch thời điểm đến giữa các FF), kiểm soát **Insertion Delay (Clock Latency)** hợp lý và đảm bảo **Clock Transition (Slew)** sắc nét.

### 2. Trong dự án nhóm dùng cell nào cho CTS? Tại sao cần dùng cả `CLKBUF` và `CLKINV`?
- Trong [run_block_common.tcl](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/blocks/run_block_common.tcl#L224-L225) và [run_top.tcl](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/scripts/run_top.tcl#L207-L208), nhóm cấu hình:
  ```tcl
  set_db cts_buffer_cells   {CLKBUFX4 CLKBUFX8}
  set_db cts_inverter_cells {CLKINVX4 CLKINVX8}
  ```
- **Tại sao dùng `CLKBUF` / `CLKINV` chuyên dụng thay vì `BUF` / `INV` thường?**
  - Cell clock chuyên dụng được thiết kế có **kích thước PMOS/NMOS cân bằng cực chuẩn để $t_{\text{rise}} \approx t_{\text{fall}}$**, giúp giữ nguyên **Duty Cycle 50%** của xung clock (tránh hiện tượng xung clock bị méo/hẹp dần qua nhiều tầng — *pulse width degradation*). Điều này **đặc biệt sống còn** với thiết kế của nhóm vì nhóm dùng **Clock Gating `ICGX1`** nhạy cảm với nửa chu kỳ (cạnh xuống `2.0 ns`)!
- **Tại sao lại cần cả hai loại Buffer (`CLKBUFX*`) VÀ Inverter (`CLKINVX*`)?**
  - **Vai trò của `CLKINV` (Inverter):**
    - 1 Buffer thực chất là 2 Inverter nối tiếp. Dùng chuỗi **số chẵn Inverter** (2 tầng, 4 tầng...) cho độ trễ nhỏ hơn, diện tích nhỏ hơn, tiêu thụ công suất ít hơn so với dùng toàn Buffer.
    - Quan trọng hơn: khi nối tiếp Inverter, cạnh lên tầng trước thành cạnh xuống tầng sau → **tự triệt tiêu sai lệch giữa $t_{\text{rise}}$ và $t_{\text{fall}}$** (bảo toàn Duty Cycle tốt nhất).
  - **Vai trò của `CLKBUF` (Buffer):**
    - Giữ nguyên pha (không đảo pha) của xung clock — rất cần khi số tầng nhánh cây là số lẻ, hoặc khi cần chèn thêm **1 tầng đơn lẻ** để tinh chỉnh độ trễ cân bằng skew giữa các nhánh, hoặc bù tải tại nhánh cuối/rẽ nhánh đặc biệt (như nhánh đi vào chân `CK` của `ICGX1` hay giữa các macro).
  - Kết hợp cả hai cho phép tool linh hoạt tối ưu nhất cả **Skew, Latency, Duty Cycle và Power**.

---

## G6. RC viết tắt của cái gì? Extract RC làm gì?

- **RC** viết tắt của **Resistance (Điện trở — $R$)** và **Capacitance (Điện dung — $C$)** ký sinh (parasitics) của hệ thống dây nối kim loại (interconnect) và các lỗ xuyên tầng (`via`).
- **Tại sao phải `extract_rc` sau Routing?**
  - Trước Routing, tool chỉ ước lượng gần đúng chiều dài dây (wireload model hoặc virtual route).
  - Sau khi `route_design` đã đi dây vật lý chính xác trên `met1..met5`, lệnh `extract_rc` sử dụng file mô hình công nghệ **`qrcTechFile_RCgen`** (khai báo trong `mmmc.view`) để trích xuất chính xác mạng $R$, điện dung đất $C_g$ và **điện dung ghép giữa các dây liền kề $C_c$ (coupling capacitance)** của mọi net, từ đó tính chính xác **Net Delay** ($\propto R \cdot C$) và **Crosstalk (SI)** cho bước phân tích STA Sign-off!

---

## G7. Timing-Driven và SI-Driven là gì? Nếu tích chọn thì sao, bỏ tích thì sao?

Trong lệnh NanoRoute ([run_top.tcl](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/scripts/run_top.tcl#L216-L217)):
```tcl
set_db route_with_timing_driven true
set_db route_with_si_driven true
```

### 1. Timing-Driven Routing
- **Là gì?** Chế độ đi dây **ưu tiên cho các đường găng (Critical Paths)** có slack nhỏ/âm trước: đi tuyến ngắn nhất, ít via nhất, lên các lớp metal trên có điện trở $R$ nhỏ hơn để giảm tối đa wire delay.
- **Nếu CÓ tích (`true`):** Hội tụ timing tốt hơn, dễ đạt Setup Slack dương ở tần số cao (250 MHz của nhóm). Đánh đổi: thời gian chạy router lâu hơn một chút.
- **Nếu BỎ tích (`false`):** Router chỉ tối ưu theo tổng chiều dài dây và chống tắc nghẽn một cách cào bằng; các dây trên critical path có thể bị đẩy đi vòng xa hoặc qua nhiều via → tăng RC delay → **dễ bị vi phạm Setup Timing (Slack âm)** dù pre-route đang đạt!

### 2. SI-Driven Routing (Signal Integrity — Toàn vẹn tín hiệu)
- **Là gì?** Chế độ đi dây có xét đến **nhiễu xuyên âm (Crosstalk)** gây ra bởi điện dung ghép $C_c$ giữa hai dây kim loại chạy song song gần nhau (dây gây nhiễu *Aggressor* và dây bị nhiễu *Victim*):
  - **Crosstalk Glitch (Nhiễu gai):** Khi Victim đang giữ tĩnh (0 hoặc 1) mà Aggressor chuyển mạch nhanh → bơm xung nhiễu vào Victim, có thể làm lật logic sai.
  - **Crosstalk Delay (Delta Delay):** Khi Victim và Aggressor chuyển mạch **ngược chiều** cùng lúc → hiệu ứng Miller làm $C_c$ tăng gấp đôi → kéo chậm tín hiệu (gây lỗi **Setup**); khi chuyển mạch **cùng chiều** → đẩy nhanh tín hiệu (gây lỗi **Hold**).
- **Nếu CÓ tích (`true`):** Router tự động giãn khoảng cách (wire spreading), đổi lớp metal hoặc giảm đoạn chạy song song ở những net nhạy cảm có coupling cao → giảm crosstalk glitch và delta delay, sạch sign-off khi bật `SI On`.
- **Nếu BỎ tích (`false`):** Dây chạy sát nhau tối đa → điện dung ghép $C_c$ lớn → khi chạy Post-Route STA có bật `SI On` sẽ phát sinh **Setup/Hold violation do crosstalk delay** hoặc **lỗi nhiễu glitch** (mạch chạy thật trên chip rất dễ chập chờn).

---

## G8. STA, Setup Time, Hold Time và Cách đọc Báo cáo Timing

### 1. STA (Static Timing Analysis) là gì?
- Là phương pháp **phân tích thời gian tĩnh** để kiểm tra toàn bộ mọi đường dẫn tín hiệu (timing paths: Reg-to-Reg, In-to-Reg, Reg-to-Out, In-to-Out) trong mạch có thỏa mãn yêu cầu tần số và ổn định hay không **mà không cần chạy mô phỏng vector đầu vào** (khác với Dynamic Simulation).
- **Ưu điểm:** Nhanh, bao phủ 100% đường dẫn trong mọi góc PVT (`wc` chậm nhất cho Setup, `bc` nhanh nhất cho Hold). **Nhược điểm:** Không kiểm tra chức năng logic (chức năng phải kiểm bằng testbench QuestaSim).

### 2. Setup Time ($T_{\text{setup}}$) và Hold Time ($T_{\text{hold}}$) là gì?

```text
  Clock (Capture):  _________|^^^^^^^^^|_________
                             ^ Cạnh lên Capture Clock
                    |<------>|<------>|
                    | T_setup| T_hold |
  Data (D pin):   XX|=================|XXXXXXXXXX
                    ^ Dữ liệu PHẢI    ^ Dữ liệu chỉ được
                      ổn định TRƯỚC     phép đổi SAU mốc này
```

- **Setup Time ($T_{\text{setup}}$):** Khoảng thời gian **tối thiểu trước cạnh tích cực của clock** mà dữ liệu đầu vào `D` của Flip-Flop phải đến và giữ ổn định để FF chốt đúng giá trị.
  - **Điều kiện Setup (kiểm tra ở góc chậm nhất `wc` — `ss_1.62_125`, đường đi chậm nhất `-late`):**
    $$T_{\text{arrival}} = T_{\text{launch\_clk}} + T_{cq} + T_{\text{comb}} + T_{\text{wire}}$$
    $$T_{\text{required}} = T_{\text{capture\_clk}} - T_{\text{setup}} - T_{\text{uncertainty}}$$
    $$\text{Setup Slack} = T_{\text{required}} - T_{\text{arrival}} \ge 0$$
  - *Bản chất:* Dữ liệu không được chạy **quá chậm** (nếu chậm quá → trễ chuyến tàu sau → **giảm tần số $f$** có thể cứu được Setup!).
- **Hold Time ($T_{\text{hold}}$):** Khoảng thời gian **tối thiểu sau cạnh tích cực của clock** mà dữ liệu đầu vào `D` vẫn phải giữ ổn định để FF kịp chốt xong giá trị cũ trước khi bị dữ liệu mới ghi đè.
  - **Điều kiện Hold (kiểm tra ở góc nhanh nhất `bc` — `ff_1.98_0`, đường đi nhanh nhất `-early`):**
    $$T_{\text{arrival,min}} = T_{\text{launch\_clk}} + T_{cq,\min} + T_{\text{comb},\min}$$
    $$T_{\text{required,min}} = T_{\text{capture\_clk}} + T_{\text{hold}} + T_{\text{uncertainty}}$$
    $$\text{Hold Slack} = T_{\text{arrival,min}} - T_{\text{required,min}} \ge 0$$
  - *Bản chất:* Dữ liệu không được chạy **quá nhanh** xuyên sang FF kế tiếp cùng 1 cạnh clock. **Chú ý quan trọng:** Hold **không phụ thuộc chu kỳ clock $T$**, nên chip chế tạo ra mà lỗi Hold là **chết hẳn** (không hạ tần số cứu được), sửa bằng cách **chèn thêm delay buffer** trên đường dữ liệu!

### 3. Hướng dẫn đọc từng dòng trên Báo cáo Timing thật của nhóm ([report_timing_setup.rpt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/reports/report_timing_setup.rpt#L8-L37))

```text
Path 1: MET (0.075 ns) Setup Check with Pin u_in_buf/clk->ctrl_shift_en
               View: wc
         Startpoint: (R) u_ctrl/clk            <-- Điểm phát: cạnh lên (R) clock tại macro u_ctrl
              Clock: (R) clk
           Endpoint: (R) u_in_buf/ctrl_shift_en <-- Điểm thu: chân enable ctrl_shift_en vào u_in_buf
              Clock: (F) clk                   <-- CHÚ Ý: Cạnh xuống (F) của clock!

                       Capture       Launch
         Clock Edge:+    2.000        0.000    <-- Capture tại 2.0 ns (nửa chu kỳ!)
        Src Latency:+    0.000       -0.001
        Net Latency:+    0.001 (P)    0.001 (P) <-- (P) = Propagated clock (đã qua CTS)
            Arrival:=    2.001        0.000

              Setup:-    0.175                 <-- T_setup của chân ctrl_shift_en bên trong u_in_buf
        Uncertainty:-    0.100                 <-- Clock uncertainty từ SDC
      Required Time:=    1.726                 <-- 2.001 - 0.175 - 0.100 = 1.726 ns
       Launch Clock:=    0.000
          Data Path:+    1.651                 <-- Tổng trễ dữ liệu = 1.146 (ctrl) + 0.505 (CLKBUFX2)
              Slack:=    0.075                 <-- 1.726 - 1.651 = +0.075 ns >= 0 -> MET!
```

> [!IMPORTANT]
> **CÂU HỎI ĐẲNG CẤP NẾU ANH GIANG HOẶC THẦY ĐỌC FILE NÀY:**
> *"Chu kỳ clock của em là `4.0 ns` (250 MHz), tại sao ở Path 1 `Capture Clock Edge` lại chỉ có `2.000 ns` mà không phải `4.000 ns`?"*
>
> **Trả lời cực nét:**
> - Vì bên trong macro `u_in_buf` (cũng như `u_met_upd`, `u_sur_mem`), nhóm sử dụng **Integrated Clock Gating (`ICGX1`)** kiểu `latch_posedge` (chốt mức thấp `clk = 0`).
> - Tín hiệu `ctrl_shift_en` (xuất từ FF của `u_ctrl` tại cạnh lên `0.0 ns`) đi vào chân `E` của `ICGX1`. Để không tạo gai (glitch) trên clock đã gate, latch bên trong `ICGX1` kiểm tra **Clock Gating Setup** đối với **cạnh xuống `(F)` của clock tại `2.000 ns`** (tức nửa chu kỳ!).
> - Dù bị kiểm tra gắt gấp đôi (half-cycle path chỉ có `2.0 ns` thay vì `4.0 ns`), thiết kế của nhóm vẫn đạt **MET (`+0.075 ns`)** ở tận `250 MHz`!

---

## G9. OCV (On-Chip Variation) là gì? Nó làm gì?

- **Định nghĩa:** **OCV (On-Chip Variation — Biến thiên trên cùng một đế chip)** là hiện tượng các transistor và dây nối nằm ở các vị trí khác nhau **trên cùng một con chip (cùng 1 die)** không hoàn toàn giống nhau về **PVT cục bộ** (Process: độ dày oxit/độ rộng kênh khắc hơi khác; Voltage: sụt áp IR-drop khác nhau giữa tâm và rìa chip; Temperature: điểm nóng cục bộ hotspot).
- **OCV làm gì trong STA?** (`set_db timing_analysis_type ocv` trong script Innovus của nhóm)
  - Thay vì giả sử mọi cell trên chip cùng chậm như nhau hoặc cùng nhanh như nhau (chế độ *Single* hoặc *BC/WC* đơn thuần), **OCV áp dụng hệ số suy giảm/tăng tốc khác nhau (Timing Derate)** cho hai nhánh Launch và Capture trên cùng 1 đường kiểm tra:
    - Khi kiểm tra **Setup**: giả lập trường hợp xấu nhất — nhánh **Launch + Data path chạy chậm hơn** (late) trong khi nhánh **Capture clock chạy nhanh hơn** (early).
    - Khi kiểm tra **Hold**: giả lập ngược lại — nhánh **Launch + Data path chạy nhanh hơn** (early) trong khi nhánh **Capture clock chạy chậm hơn** (late).
  - *Bổ sung nhanh:* Với phần nhánh clock **đi chung** từ gốc đến điểm rẽ nhánh (common clock path), một cell vật lý không thể vừa nhanh vừa chậm cùng lúc → công cụ tự loại bỏ phần bi quan thừa bằng cơ chế **CPPR / CRPR** (*Clock Path Pessimism Removal*).

---

## G10. DRC là gì? Tại sao cần DRC? (và Connectivity / LVS)

- **DRC (Design Rule Check — Kiểm tra luật thiết kế vật lý):** Là bước kiểm tra hình học của toàn bộ layout (`met1..met5`, `via`, `poly`, `diff`, `nwell`...) so với các ràng buộc công nghệ của nhà máy đúc chip (foundry SkyWater 130 nm quy định trong `.tlef`).
- **Tại sao bắt buộc phải có DRC?**
  - Nhà máy chế tạo chip có giới hạn quang khắc và ăn mòn hóa học. Nếu vi phạm DRC, khi sản xuất chip thật sẽ bị **đứt dây (open)**, **chập mạch (short)**, **via không ăn khớp** hoặc hỏng lớp oxit gate → giảm tỷ lệ chip sống (**Yield**), thậm chí chip chết hoàn toàn.
- **Một số lỗi DRC phổ biến trong SKY130:**
  - `MinWidth` (dây quá mảnh, VD `met5 < 1.6 µm`, `met3 < 0.3 µm`), `MinSpacing` (2 dây quá gần nhau), `Short` (2 net khác nhau đè lên nhau), `MinArea` (miếng kim loại quá nhỏ), `Via Enclosure` (kim loại bao quanh via không đủ rộng → nhóm đã phải chỉnh `met4` stripe `1.2 µm` để `via4` sạch 0 DRC), `Antenna` (dây kim loại dài tích điện tĩnh khi khắc plasma phá hỏng oxit cực gate).
- **Connectivity Check (`check_connectivity`):** Kiểm tra **tính liên thông điện** của netlist — đảm bảo không có dây hở mạch (`Open`), không có chân lơ lửng (`Floating pin`), không có net chưa nối dây (`Unrouted`) và không bị chập ngắn mạch giữa 2 net khác tên.
- *(Nếu anh Giang hỏi thêm **LVS — Layout Versus Schematic**)*: So sánh mạch trích xuất ngược từ layout (GDS) với sơ đồ nguyên lý / gate-level netlist để đảm bảo 100% khớp về số lượng thiết bị, kích thước và kết nối điện.

---

## G11. Cách đọc nhanh 5 loại báo cáo chính trong Innovus & Genus

1. **Báo cáo Timing (`report_timing_setup.rpt`, `report_timing_hold.rpt`):**
   - Nhìn dòng đầu tiên: `MET` (đạt) hay `VIOLATED` (lỗi) + giá trị **Slack** (dương là đạt).
   - Xem `View` (`wc` cho Setup, `bc` cho Hold), `Startpoint` → `Endpoint`.
   - Xem bảng tổng hợp: `Required Time` vs `Arrival Time` (`Launch Clock + Input Delay + Data Path`), hiệu là `Slack`.
   - Xem bảng chi tiết từng điểm (`Timing Point`, `Cell`, `Fanout`, `Trans` = slew, `Delay` = trễ từng chặng, `Arrival` = thời điểm cộng dồn) để biết cell/net nào tốn delay nhất (nút thắt cổ chai).
   - Trong `qor_summary.txt` của Genus: xem **Critical Path Slack (WNS)**, **TNS** (Total Negative Slack — tổng mọi slack âm, phải bằng `0.0`), và **Violating Paths** (phải bằng `0`).
2. **Báo cáo Area & Gates (`report_area.rpt`, `report_gates.rpt`):**
   - `report_area.rpt` báo **diện tích active cell + macro** (không gồm Filler): ở Top của nhóm là `8 instances` (5 Macro + 3 Buffer) = **`6,656.513 µm²`**.
   - `report_gates.rpt` liệt kê chi tiết từng loại cell (`DFFX1`, `ICGX1`, `CLKBUFX4`, `FILL1..64`...) và tổng diện tích gồm cả Physical Cell (Filler) = tổng diện tích vùng Core (`10,705.267 µm²`).
3. **Báo cáo Power (`report_power.rpt`):**
   - Kiểm tra **Power View** (`wc`, `VDD = 1.62 V`), **Power Units** (`1 mW`), **Switching Activity** (`0.2`).
   - Đọc bảng `Total Power`: tách rõ `Internal`, `Switching`, `Leakage` và tỷ lệ `%`.
   - Đọc bảng theo `Group` (`Sequential`, `Combinational`, `Clock`, `Macro`) để biết nhóm nào ngốn điện nhất (ở `met_upd` là `Combinational` 51.2% và `Sequential` 33.4%; ở Top nhớ cộng công suất 5 macro do `.lib` macro không có bảng power!).
4. **Báo cáo DRC & Connectivity (`report_drc.rpt`, `report_connectivity.rpt`):**
   - Tìm dòng kết luận cuối: `No DRC violations were found` và `Found no problems or warnings.` → đạt 0/0.
5. **Báo cáo Coverage (`cov_store/summary.txt` / `coverage_html/index.html`):**
   - Đọc 5 hạng mục `BCESF` (Branch, Condition, Expression, Statement, FSM) — dự án nhóm đạt **100.00%** toàn bộ trên DUT.

---

# PHẦN 3: BẢNG TỪ ĐIỂN THUẬT NGỮ TRA CỨU NHANH (CHEAT SHEET)

| Thuật ngữ / Viết tắt | Tên đầy đủ | Ý nghĩa ngắn gọn & liên hệ dự án Nhóm 9 |
| :--- | :--- | :--- |
| **K, R** | Constraint Length, Coding Rate | $K=3$ (độ dài ràng buộc, $2^{K-1}=4$ state), $R=1/2$ (vào 1 bit mã hóa ra 2 bit). |
| **BM / PM** | Branch Metric / Path Metric | BM = khoảng cách Hamming từng nhánh (2-bit: `0..2`); PM = tổng BM tích lũy (3-bit: `0..5`). |
| **ACS** | Add–Compare–Select | Cộng `PM + BM`, so sánh 2 nhánh cha A/B, chọn nhánh nhỏ hơn (hòa chọn A). |
| **RE vs TB** | Register Exchange vs Traceback | RE lưu trực tiếp chuỗi bit lịch sử trong FF (nhanh, 8 chu kỳ, hợp $K=3$); TB lưu bit quyết định vào RAM rồi truy vết ngược (chậm, 18 chu kỳ). |
| **PPA** | Power – Performance – Area | 3 chỉ tiêu tối ưu kinh điển của vi mạch: Công suất (`1.223 mW`), Tần số (`250 MHz`), Diện tích (`6,656.5 µm²`). |
| **RTL** | Register Transfer Level | Mã mô tả hành vi phần cứng ở mức thanh ghi và logic tổ hợp (Verilog `.v`). |
| **Netlist** | Gate-Level Netlist | File Verilog sau synthesis gồm toàn các standard cell & dây nối thực tế (`viterbi_netlis.v`). |
| **LIB (Liberty)** | Timing & Power Library (`.lib`) | Chứa bảng tra độ trễ (NLDM), công suất, điện dung chân, setup/hold của từng standard cell hoặc macro. |
| **LEF / TLEF** | Library Exchange Format | `.tlef` (Tech LEF) định nghĩa lớp kim loại, hướng, pitch, DRC cơ bản; `.lef` định nghĩa kích thước, vị trí chân (PIN) và vùng chặn (OBS) của cell/macro. |
| **GDSII** | Graphic Design System II (`.gds`) | File hình học đa giác cuối cùng gửi sang nhà máy chế tạo chip (`viterbi.gds`). |
| **QRC / SPEF** | Quantus RC Tech / Standard Parasitic Exchange Format | File công nghệ trích xuất RC (`qrcTechFile_RCgen`) và file lưu giá trị R, C ký sinh sau đi dây. |
| **MMMC** | Multi-Mode Multi-Corner | Phân tích đồng thời nhiều chế độ hoạt động & nhiều góc PVT (`wc`: `ss_1.62V_125C` cho Setup, `bc`: `ff_1.98V_0C` cho Hold). |
| **PVT** | Process – Voltage – Temperature | 3 yếu tố ảnh hưởng tốc độ transistor: Slow–Low V–High T (`ss/1.62V/125°C`) là chậm nhất; Fast–High V–Low T (`ff/1.98V/0°C`) là nhanh nhất. |
| **OCV / CPPR** | On-Chip Variation / Clock Path Pessimism Removal | Mô phỏng biến thiên cục bộ giữa 2 nhánh launch/capture trên cùng 1 die; CPPR gỡ bỏ độ bi quan thừa trên đoạn clock đi chung. |
| **WNS / TNS** | Worst Negative Slack / Total Negative Slack | Slack âm tệ nhất và tổng mọi slack âm; cả hai phải bằng `0` (hoặc WNS ≥ 0) mới đạt timing. |
| **ICG** | Integrated Clock Gating | Cell chuẩn (`ICGX1`) gồm Latch + cổng AND để ngắt xung clock vào nhóm FF khi không hoạt động mà không sinh glitch. |
| **CoreSite** | Standard Cell Placement Site | Ô lưới đặt cell nhỏ nhất của SKY130 9T: `0.46 µm (ngang) × 4.14 µm (dọc)`. |
| **Halo** | Placement Blockage Halo | Khoảng đệm cấm đặt standard cell xung quanh Hard Macro (`2.5 µm`) để chừa chỗ đi dây ra vào chân macro. |
| **OBS** | Obstruction (trong LEF) | Vùng kim loại đã bị sử dụng bên trong Hard Macro mà router mức Top không được đâm dây xuyên qua. |
| **Filler Cell** | Physical Filler (`FILL1..FILL64`) | Cell rỗng không chứa logic, lấp kín khe trống trên hàng để đảm bảo thanh `VDD/VSS` và `N-Well` liên tục toàn chip (đạt DRC). |
| **Slew / Transition** | Thời gian chuyển mức tín hiệu | Thời gian tín hiệu tăng từ 10%→90% (hoặc 20%→80%) mức điện áp; slew chậm làm tăng delay và short-circuit power. |
| **Antenna Effect** | Hiệu ứng ăng-ten (Plasma-induced gate oxide damage) | Dây kim loại dài nối vào cực Gate tích điện tích lớn trong quá trình khắc plasma làm thủng oxit Gate; sửa bằng nhảy lớp metal (`layer hopping`) hoặc chèn diode. |
| **IR Drop** | Sụt áp trên lưới nguồn ($V = I \cdot R$) | Điện áp nguồn thực tế tại cell bị giảm do dòng tiêu thụ chảy qua điện trở dây nguồn; khắc phục bằng Power Ring & Stripe dày trên lớp metal cao (`met4/met5`). |

---

# PHẦN 4: GIẢI ĐÁP CHI TIẾT 29 CÂU HỎI TỰ ÔN TẬP (THEO ĐÚNG THỨ TỰ)

## Nhóm A — Thuật toán, RTL & Kiểm chứng (Câu 1 – Câu 11)

### Q1. Quyết định cứng (Hard-decision), quyết định mềm (Soft-decision) là gì? Tại sao dùng quyết định cứng?
- **Quyết định cứng (Hard-decision):** Bộ giải điều chế trước bộ giải mã đã lượng tử hóa tín hiệu thu thành **bit nhị phân cứng `0` hoặc `1`** (1 bit/ký hiệu). Bộ giải mã Viterbi đo độ sai lệch bằng **khoảng cách Hamming**.
- **Quyết định mềm (Soft-decision):** Giữ lại thông tin độ tin cậy nhiều mức (VD lượng tử hóa 3–4 bit hoặc giá trị xác suất LLR — Log-Likelihood Ratio). Bộ giải mã đo bằng **khoảng cách Euclid** → độ lợi sửa lỗi tốt hơn ~2 dB, nhưng phần cứng bộ cộng/lưu trữ lớn hơn nhiều lần.
- **Tại sao nhóm dùng quyết định cứng?**
  1. Đúng yêu cầu đặc tả (Spec) đầu vào là khung nhị phân 16-bit (`input_data[15:0]`).
  2. Kiến trúc cực gọn: Branch Metric chỉ rộng 2 bit (`0..2`), tính bằng cổng `XOR/AND`, giúp đạt mượt các chỉ tiêu PPA chặt ($\le 7,000\,\mu\text{m}^2$, $\le 1.5\text{ mW}$, $\ge 200\text{ MHz}$).

### Q2. Độ dài ràng buộc ($K$) là gì? Tỷ lệ mã ($R$) là gì?
- **Độ dài ràng buộc ($K$ — Constraint Length):** Số bit đầu vào liên tiếp cùng tham gia tạo ra ngõ ra mã hóa tại 1 thời điểm (gồm 1 bit hiện tại $u$ và $K-1$ bit nhớ trong thanh ghi dịch).
  - Trong dự án: **$K = 3$** → có $K-1 = 2$ bit nhớ (`s1, s0`) → lưới Trellis có $2^{K-1} = \mathbf{4\text{ trạng thái}}$ (`00, 01, 10, 11`). $K$ càng lớn sửa lỗi càng mạnh nhưng độ phức tạp phần cứng tăng theo hàm mũ $2^{K-1}$.
- **Tỷ lệ mã ($R = k/n$ — Coding Rate):** Tỷ số giữa số bit bản tin gốc ($k$) trên số bit mã hóa phát ra ($n$).
  - Trong dự án: **$R = 1/2$** → cứ **1 bit đầu vào** sinh ra **2 bit mã hóa** $(X_1, X_2)$ theo đa thức $g_1 = 111$, $g_2 = 101$ → khung bản tin 8-bit mã hóa thành khung 16-bit (thêm độ dư thừa 100% để phát hiện & sửa lỗi kênh).

### Q3. `start_flag` là gì?
- Nằm ở [ctrl.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/rtl/ctrl.v#L48-L51):
  ```verilog
  wire start_flag = rstn && (cur_st == IDLE) && viterbi_enable;
  assign in_buf_load_flag  = start_flag;
  assign met_upd_init_flag = start_flag;
  ```
- Là tín hiệu tổ hợp báo **thời điểm bắt đầu nhận 1 khung mới hợp lệ**: chỉ lên `1` khi mạch **không bị reset (`rstn = 1`)**, FSM đang rảnh ở **`IDLE`**, và nhận yêu cầu **`viterbi_enable = 1`**.
- Nó kích đồng thời 2 hành động ở cạnh `E0`: `in_buf` chốt 14 bit `[13:0]` và `met_upd` tính luôn bước 0 từ `[15:14]`. Việc `AND` thêm `rstn` đảm bảo khi đang giữ reset bất đồng bộ (`rstn = 0`) thì không có cờ enable nào bật nhầm.

### Q4. Tại sao Path Metric (`PM`) chỉ cần dùng 3 bit? Minh chứng ở đâu?
- **Lý do toán học & thiết kế:**
  - Tại bước 0 (xuất phát từ state `00`), nhóm khởi tạo trực tiếp `(pm00, pm01, pm10, pm11) = (init_bm00, 5, init_bm11, 5)` với `init_bm00, init_bm11 ∈ [0..2]`.
  - Hai trạng thái không tới được (`01, 11`) đặt phạt bằng **`5`**: đủ lớn để chắc chắn thua mọi đường hợp lệ ở bước 1 (đường hợp lệ tối đa $2 + 2 = 4 < 5$), nhưng đủ nhỏ để phép cộng $5 + BM_{\max} = 5 + 2 = 7$ **không tràn 3-bit**.
  - Ở các bước tiếp theo, do lưới Trellis $K=3$ liên thông mạnh và khung chỉ dài 8 bước, mọi giá trị `PM` thắng cuộc lưu trong thanh ghi luôn **$\le 5$**, và mọi phép cộng `PM + BM` trong `acs` luôn **$\le 7$** (`3'b111`) → **không bao giờ tràn, bỏ được hoàn toàn mạch bão hòa**.
- **Minh chứng thực tế ở đâu?**
  1. **Kiểm chứng vét cạn 100% không gian đầu vào** trong [tb_viterbi_top.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/tb/tb_top/tb_viterbi_top.v): chạy thử đủ **$2^{16} = 65,536/65,536$** khung 16-bit và so sánh từng khung với mô hình chuẩn 5-bit `ref_viterbi_decode` → **PASS 65,536/65,536 (0 sai lệch)**!
  2. Unit test vét cạn 324 tổ hợp trong [tb_acs.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/tb/tests/tb_acs.v) và mô tả trong Spec ([Nhóm 9_Specs_v2.0.pdf](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/docs/Nhóm%209_Specs_v2.0.pdf), Bảng 2.1 tr.5 & Mục 3.3 tr.9).

### Q5. Tại sao `hist` trong `sur_mem` chỉ dùng 6 bit (thay vì 8 bit)?
- Bản tin cần giải mã có **8 bit** $\{u_0, u_1, u_2, u_3, u_4, u_5, u_6, u_7\}$.
- Với mã chập $K = 3$, **2 bit đầu vào mới nhất $\{u_7, u_6\}$ luôn nằm sẵn trong chỉ số trạng thái cuối $\{s_1, s_0\}$** của chính lưới Trellis!
- Vì vậy mỗi thanh ghi lịch sử (`hist00..hist11`) chỉ cần lưu **6 bit cũ hơn $\{u_0..u_5\}$** → tiết kiệm ngay $4 \times 2 = \mathbf{8\text{ Flip-Flop}}$ (chỉ tốn $4 \times 6 = 24\text{ FF}$). Đến pha `DONE`, khối `trb` ghép `{win_hist[5:0], min_st[0], min_st[1]}` là đủ 8 bit bản tin.

### Q6. Tại sao thông lượng (Throughput) bằng $\frac{8}{9} \times 200\text{ Mbps}$?
- Mỗi lần giải mã hoàn chỉnh xuất ra **8 bit dữ liệu gốc** (`output_data[7:0]`).
- Dù độ trễ (latency) từ `E0` đến `E8` là **8 chu kỳ**, nhưng tại cạnh `E8` FSM đang ở trạng thái `DONE` (để chốt `output_data` và phát `output_done = 1`), nên khung tiếp theo chỉ được nạp sớm nhất tại cạnh **`E9`** (khi FSM đã về `IDLE`).
- Tức là **khoảng cách nhận khung liên tiếp tối thiểu là 9 chu kỳ clock** → công thức thông lượng liên tục cực đại:
  $$\text{Throughput} = \frac{8\text{ bit}}{9\text{ chu kỳ}} \times f_{\text{clk}}$$
  - Tại chỉ tiêu Spec $f_{\text{clk}} = 200\text{ MHz}$: $\frac{8}{9} \times 200 \approx \mathbf{177.8\text{ Mbps}}$.
  - Tại tần số thực tế bản `v2.0` đạt được $f_{\text{clk}} = 250\text{ MHz}$: $\frac{8}{9} \times 250 \approx \mathbf{222.2\text{ Mbps}}$.

### Q7. Tại sao `bmc` dùng `diff` và `same`? Tại sao dùng cổng AND? Tại sao ghép ra đúng 2 bit BM và chứng minh công thức đó đúng bằng cách nào?
- Khoảng cách Hamming của cặp 2-bit $r = r_1 r_0$ so với cặp chuẩn $X_1 X_2$ chỉ có 3 giá trị: `0` (`2'b00`), `1` (`2'b01`), `2` (`2'b10`).
- Ta tách biểu diễn 2-bit `{MSB, LSB}` như sau:
  1. **Bit cao (MSB = 1 khi và chỉ khi `BM = 2`):** `BM = 2` xảy ra khi **CẢ 2 bit nhận đều sai khác với cặp chuẩn** → dùng đúng **1 cổng AND 2 ngõ vào**:
     - So với `00`: cả 2 bit lệch khi $r_1 = 1 \text{ và } r_0 = 1 \implies \text{MSB}_{00} = r_1 \ \& \ r_0$.
     - So với `01`: lệch cả 2 khi $r_1 = 1, r_0 = 0 \implies \text{MSB}_{01} = r_1 \ \& \ \sim r_0$.
     - So với `10`: lệch cả 2 khi $r_1 = 0, r_0 = 1 \implies \text{MSB}_{10} = \sim r_1 \ \& \ r_0$.
     - So với `11`: lệch cả 2 khi $r_1 = 0, r_0 = 0 \implies \text{MSB}_{11} = \sim r_1 \ \& \ \sim r_0$.
  2. **Bit thấp (LSB = 1 khi và chỉ khi `BM = 1` — số bit lệch là lẻ):**
     - So với `00` hoặc `11` (2 bit chuẩn giống nhau): lệch đúng 1 bit khi $r_1 \ne r_0 \implies \text{LSB} = \text{diff} = r_1 \oplus r_0$.
     - So với `01` hoặc `10` (2 bit chuẩn khác nhau): lệch đúng 1 bit khi $r_1 = r_0 \implies \text{LSB} = \text{same} = \sim\text{diff}$.
  3. **Vì sao ghép `{MSB, LSB}` luôn đúng?** Vì `MSB = 1` (lệch 2 bit) và `LSB = 1` (lệch 1 bit) **xung khắc nhau** (không bao giờ cùng bằng `1` để ra `2'b11 = 3`): khi lệch 0 bit ra `2'b00`, lệch 1 bit ra `2'b01`, lệch 2 bit ra `2'b10`.
- **Chứng minh đúng bằng cách gì?** Lập **Bảng chân lý (Truth Table)** duyệt đủ cả 4 trường hợp `in_buf_rx ∈ {00, 01, 10, 11}` đối chiếu 16/16 ô với công thức gốc $(r_1 \oplus X_1) + (r_0 \oplus X_2)$ (xem Spec Bảng 9.5 tr.28) và chạy kiểm chứng 100% trên `tb_bmc.v`.

### Q8. Tại sao cần mở rộng bit BM (`{1'b0, bmc_bm_a}`) rồi mới cộng? Tại sao `sum` là 3 bit?
- Trong [met_upd.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/rtl/met_upd.v#L28-L29): `wire [2:0] sum_a = met_upd_pm_a + {1'b0, bmc_bm_a};`
- **Tại sao mở rộng `{1'b0, bmc_bm_a}`?** Vì `met_upd_pm_a` là **3 bit** còn `bmc_bm_a` là **2 bit**. Ghép thêm `1'b0` vào MSB (zero-extension) để hai toán hạng cộng có **độ rộng bằng nhau (3 bit + 3 bit)** tường minh, đúng chuẩn Clean RTL/Linting (tránh cảnh báo lệch độ rộng bit của QuestaSim/Genus).
- **Tại sao `sum` chỉ 3 bit (không cần 4 bit)?** Vì `pm` hợp lệ $\le 5$ và `bm` $\le 2 \implies \text{sum}_{\max} = 5 + 2 = 7 = \text{3'b111}$, nằm gọn trong 3 bit không dấu, **không bao giờ phát sinh bit nhớ (carry = 0)** → tiết kiệm bộ cộng và bộ so sánh 4-bit.

### Q9. Tại sao lại ghép `met_upd_dec` vào cuối (LSB) của `hist`?
- Theo quy ước chuyển trạng thái $s_1 s_0 \to \{u, s_1\}$, hai trạng thái cha của trạng thái đích $d_1 d_0$ là **Cha A = `{d0, 0}`** (ứng với `dec = 0`) và **Cha B = `{d0, 1}`** (ứng với `dec = 1`).
- Khi dịch chuyển sang trạng thái mới, bit bị **đẩy ra khỏi thanh ghi trạng thái** chính là bit thấp $s_0$ của trạng thái cha (chính là bit bản tin đã đi vào cách đây 2 chu kỳ):
  - Nếu chọn Cha A (`dec = 0`) → bit đẩy ra là **`0`** (= `dec`).
  - Nếu chọn Cha B (`dec = 1`) → bit đẩy ra là **`1`** (= `dec`).
- Do đó, sao chép 5 bit thấp của lịch sử cha, dịch trái 1 bit rồi chèn `met_upd_dec[s]` vào LSB (`{parent[4:0], met_upd_dec[s]}`) sẽ giữ lại chính xác liên tục 6 bit bản tin `{u0..u5}` theo đúng thứ tự từ trái sang phải!

### Q10. Con số `324` tính như thế nào khi kiểm tra vét cạn `acs`?
- Trong [tb_acs.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/tb/tests/tb_acs.v#L36-L39), testbench chạy 4 vòng lặp `for` lồng nhau duyệt toàn bộ miền giá trị hợp lệ của 4 cổng vào khối `acs`:
  - `met_upd_pm_a ∈ {0, 1, 2, 3, 4, 5}` → **6** giá trị
  - `met_upd_pm_b ∈ {0, 1, 2, 3, 4, 5}` → **6** giá trị
  - `bmc_bm_a ∈ {0, 1, 2}` → **3** giá trị
  - `bmc_bm_b ∈ {0, 1, 2}` → **3** giá trị
- Tổng số tổ hợp vét cạn:
  $$6 \times 6 \times 3 \times 3 = \mathbf{324\text{ trường hợp}}$$

### Q11. `ref_viterbi_decode` ở đâu? Nó là gì?
- Nằm trong [tb_viterbi_top.v](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/tb/tb_top/tb_viterbi_top.v#L49-L122) (hàm `function [7:0] ref_viterbi_decode`).
- Nó là **Golden Reference Model (Mô hình tham chiếu chuẩn độc lập)** viết bằng Verilog hành vi theo đúng thuật toán Viterbi kinh điển **5-bit có bão hòa + Traceback 8 bước**.
- Testbench dùng hàm này tính đáp án chuẩn cho từng khung trong toàn bộ **65,536 tổ hợp 16-bit** rồi so sánh tự động với ngõ ra của phần cứng `viterbi_top` (`dut`) — qua đó chứng minh bản tối ưu 3-bit + Register-Exchange của nhóm **chính xác tuyệt đối 100%** so với thuật toán gốc.

---

## Nhóm B — Công nghệ, Thư viện, Tổng hợp Genus & Ràng buộc SDC (Câu 12 – Câu 18)

### Q12. `130 nm` là gì?
- Là **nút công nghệ bán dẫn (Process Node — SkyWater 130 nm)**, chỉ **kích thước đặc trưng tối thiểu (Minimum Feature Size — chiều dài kênh dẫn Gate $L_{\min}$)** của transistor MOSFET mà quy trình quang khắc tạo được (chi tiết cách từ `130 nm` suy ra kích thước Standard Cell xem ở [Mục C3](#c3-cell-là-gì-làm-sao-từ-công-nghệ-sky130-130nm-mà-cell-lại-có-kích-thước-hàng-chục-đến-150-µm²-vẽ-hình-layout-giải-thích)).

### Q13. Công thức tính Diện tích, Công suất động, Scan Flip-Flop (`SDFF`) là gì, ICG là gì?
- **Công thức tính Diện tích (Area):**
  - 1 Standard Cell (SKY130 9T): $\text{Area}_{\text{cell}} = W_{\text{cell}} \times H_{\text{cell}} = (N_{\text{tracks}} \times 0.46\,\mu\text{m}) \times 4.14\,\mu\text{m}$.
  - Tổng diện tích Active Top: $\text{Area}_{\text{top}} = \sum \text{Area}_{\text{5 Macro LEF}} + \sum \text{Area}_{\text{buffer Top}} = 6,624.138 + 32.375 = \mathbf{6,656.513\,\mu\text{m}^2}$.
  - Diện tích Core: $\text{Area}_{\text{core}} = W_{\text{core}} \times H_{\text{core}} = \text{Area}_{\text{active}} / \text{Core Utilization}$.
- **Công thức Công suất động (Dynamic Power):**
  $$P_{\text{dyn}} = P_{\text{switching}} + P_{\text{internal}}, \qquad P_{\text{switching}} = \alpha \cdot C_L \cdot V_{DD}^2 \cdot f$$
  (Trong đó $\alpha$ là hệ số chuyển mạch, $C_L$ là điện dung tải ngoài, $V_{DD}$ là điện áp nguồn, $f$ là tần số clock).
- **Scan Flip-Flop (`SDFF`) là gì?**
  - Là Flip-Flop có gắn thêm **MUX 2:1 ở ngõ vào `D`** (thêm chân `SI` – Scan Input và `SE` – Scan Enable) để ghép các FF thành thanh ghi dịch **Scan Chain** phục vụ kiểm thử lỗi vật lý sau chế tạo chip (**DFT — Design For Testability**).
  - Trong dự án, nhóm đặt `set_db [get_db lib_cells *SDFF*] .dont_use true` vì không triển khai DFT/Scan Chain; cấm `SDFF` giúp tránh bị chọn cell lớn hơn, tốn diện tích/công suất hơn `DFFX1` thường.
- **ICG (Integrated Clock Gating) là gì?**
  - Là cell chuyên dụng tích hợp sẵn **Latch nhạy mức thấp + cổng AND** dùng để **ngắt xung clock** cấp vào nhóm Flip-Flop khi không cần cập nhật (`enable = 0`) mà **không phát sinh xung gai (glitch)** như khi tự lắp cổng AND rời.

### Q14. File `.sdc` gồm những gì? Giải thích các thông số và ý nghĩa
*(Xem chi tiết lệnh ở [Mục G2](#g2-file-constraint-sdc-chứa-những-ràng-buộc-gì)).* Tóm tắt ý nghĩa từng con số trong [constraints.sdc](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/constraints/constraints.sdc) của nhóm:
- `create_clock -period 4.0 -waveform {0 2.0}`: Định nghĩa clock `clk` chu kỳ **4.0 ns (250 MHz)**, cạnh lên tại `0 ns`, cạnh xuống tại `2.0 ns` (duty cycle 50%).
- `set_clock_transition -rise/-fall 0.1`: Thời gian chuyển mức cạnh lên/xuống của clock trước CTS là **0.1 ns** (dùng để tra bảng delay trong `.lib`).
- `set_clock_uncertainty 0.1`: Trừ đi **0.1 ns** biên an toàn khỏi Required Time để dự phòng cho **clock skew** và **clock jitter**.
- `set_input_delay -max 0.5`: Giả sử tín hiệu bên ngoài mất tối đa **0.5 ns** sau cạnh clock mới tới chân input của chip → chip chỉ còn `4.0 - 0.5 = 3.5 ns` để xử lý tới FF đầu tiên.
- `set_output_delay -max 0.5`: Yêu cầu dữ liệu ở chân output phải ra ổn định **sớm hơn 0.5 ns** trước cạnh clock kế tiếp để mạch bên ngoài kịp chốt.
- *(Ở các file `.sdc` khối con như `met_upd.sdc`, nhóm chia ngân sách delay theo đúng đường đi giữa các khối, ví dụ `output_delay = 2.2 ns` cho `trb_pm` vì khối `trb` phía sau còn cần thời gian so sánh cây 2 tầng).*

### Q15. Cell là gì? `ICGX1` là gì?
- **Cell (Standard Cell):** Khối mạch logic cơ bản thiết kế sẵn ở mức transistor với chiều cao cố định `4.14 µm` (9T) trong thư viện SKY130 (chi tiết xem [Mục C3](#c3-cell-là-gì-làm-sao-từ-công-nghệ-sky130-130nm-mà-cell-lại-có-kích-thước-hàng-chục-đến-150-µm²-vẽ-hình-layout-giải-thích)).
- **`ICGX1` là gì?** Là tên cụ thể của cell **Integrated Clock Gating** trong thư viện `sky130_scl_9T` có **công suất lái mức `X1`** (kích thước `6.44 × 4.14 = 26.662 µm²`), kiểu `latch_posedge` (không có chân Test Enable `TE`, nên trong Genus nhóm đặt `lp_clock_gating_control_point none`). Dự án dùng **4 con `ICGX1`** (mỗi khối `in_buf, met_upd, sur_mem, trb` 1 con) để điều khiển toàn bộ **58/58 FF datapath**.

### Q16. Các file `.lib` và `.lef` dùng để làm gì và ý nghĩa của nó?
- **File `.lib` (Liberty Timing & Power Library):**
  - Chứa **đặc tính điện, logic, timing và power** của từng cell/macro: hàm Boolean, điện dung chân (`pin cap`), bảng tra phi tuyến NLDM cho độ trễ cell (`cell delay`) & độ dốc ngõ ra (`transition`) theo `input slew` và `output load`, bảng `setup/hold`, bảng `internal power` & `leakage power`.
  - **Dùng ở:** cả **Genus** (ánh xạ & tối ưu logic) và **Innovus** (trong `mmmc.view` để chạy STA và tính Power).
- **File `.lef` / `.tlef` (Library Exchange Format):**
  - Chứa **thông tin hình học vật lý trừu tượng (Abstract Physical View)**, **chỉ dùng ở Innovus**:
    - **`.tlef` (Tech LEF):** Định nghĩa công nghệ nhà máy — danh sách lớp kim loại `met1..met5`, hướng ngang/dọc, pitch, MinWidth, MinSpacing, Via, và lưới `CoreSite (0.46 × 4.14 µm)`.
    - **`.lef` (Cell/Macro LEF):** Định nghĩa kích thước khung chữ nhật (`SIZE`), vị trí + lớp kim loại của từng chân tín hiệu/nguồn (`PIN`), và vùng vật cản kim loại (`OBS`) để router không đi dây đè vào bên trong cell/macro.

### Q17. `QoR` là gì? Đường găng (Critical Path) là gì?
- **`QoR` (Quality of Results):** Báo cáo tóm tắt tổng thể chất lượng kết quả tổng hợp (`report_qor` trong Genus), gom toàn bộ thông số chính trên 1 trang: **WNS** (Critical Path Slack), **TNS**, số đường vi phạm (**Violating Paths**), số lượng cell (**Instance Count**), tổng diện tích (**Cell Area**), **Max Fanout** và thời gian chạy.
- **Đường găng (Critical Path):** Là **đường dẫn tín hiệu có độ trễ lớn nhất (Setup Slack nhỏ nhất)** giữa hai điểm đồng bộ trong thiết kế. Đường găng quyết định trực tiếp **tần số hoạt động tối đa $f_{\max}$** của toàn chip — muốn chip chạy nhanh hơn, bắt buộc phải rút ngắn độ trễ trên đường găng. *(Ở mức Top `v2.0`, đường găng là `u_ctrl/clk → u_ctrl/met_upd_en → FE_OCPC2_met_upd_en → u_in_buf/ctrl_shift_en` với Slack `+0.075 ns`).*

### Q18. Góc chậm `wc`, góc nhanh `bc` là gì?
- **`wc` (Worst-Case Corner — góc chậm nhất):** Dùng thư viện `sky130_ss_1.62_125_nldm.lib` (**Process Slow-Slow**, **Voltage thấp 1.62 V**, **Temperature cao 125 °C**) → transistor dẫn yếu nhất, mạch chạy **chậm nhất** → dùng kiểm tra **Setup Time** (đảm bảo ở điều kiện xấu nhất chip vẫn chạy kịp 250 MHz).
- **`bc` (Best-Case Corner — góc nhanh nhất):** Dùng thư viện `sky130_ff_1.98_0_nldm.lib` (**Process Fast-Fast**, **Voltage cao 1.98 V**, **Temperature thấp 0 °C**) → transistor dẫn mạnh nhất, mạch chạy **nhanh nhất** → dùng kiểm tra **Hold Time** (đảm bảo ở điều kiện nhanh nhất dữ liệu không chạy xuyên qua FF kế tiếp).

---

## Nhóm C — Thiết kế vật lý Backend (Innovus), STA & Báo cáo (Câu 19 – Câu 29)

### Q19. `RC` là gì? Dùng để làm gì?
- Viết tắt của **Resistance ($R$ — Điện trở)** và **Capacitance ($C$ — Điện dung)** ký sinh của dây kim loại và lỗ `via`.
- Dùng để tính chính xác **Net Delay** ($\propto R \cdot C$) và **nhiễu xuyên âm Crosstalk** (từ tụ ghép $C_c$) sau khi đã đi dây vật lý, thông qua bước `extract_rc` sử dụng file công nghệ `qrcTechFile_RCgen` (chi tiết xem [Mục G6](#g6-rc-viết-tắt-của-cái-gì-extract-rc-làm-gì)).

### Q20. `SI-Driven` và `OCV` là gì?
- **`SI-Driven` (Signal Integrity Driven Routing):** Chế độ đi dây có tính đến nhiễu xuyên âm (Crosstalk) do tụ ghép $C_c$ giữa các dây chạy song song, tự giãn dây/đổi tầng để tránh glitch và delay delta (xem [Mục G7](#g7-timing-driven-và-si-driven-là-gì-nếu-tích-chọn-thì-sao-bỏ-tích-thì-sao)).
- **`OCV` (On-Chip Variation):** Phân tích STA có xét biến thiên PVT cục bộ giữa các vị trí khác nhau trên **cùng 1 đế chip**, áp dụng hệ số derate khác nhau cho nhánh Launch và nhánh Capture để kết quả timing sát thực tế sản xuất nhất (xem [Mục G9](#g9-ocv-on-chip-variation-là-gì-nó-làm-gì)).

### Q21. Tại sao trong 5 macro con nhóm lại chừa lề biên `1.84 µm`?
Xem [run_block_common.tcl](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/blocks/run_block_common.tcl#L5-L79), con số `1.84 µm` được tính toán chính xác dựa trên 2 lý do:
1. **Khớp chuẩn lưới công nghệ SKY130:** `1.84 µm = 4 × 0.46 µm` (đúng 4 lần pitch ngang của `CoreSite`), giúp toàn bộ khung die và vị trí đặt macro ở Top luôn nằm tròn trên lưới sản xuất (`manufacturing grid`), không bị lệch tọa độ.
2. **Vừa khít Power Ring gọn nhất mà vẫn sạch 0 DRC:** Vòng nguồn `met3/met4` trong macro có `offset (0.20) + width VDD (0.52) + spacing (0.30) + width VSS (0.52) = 1.54 µm`, nằm gọn trong lề `1.84 µm` (còn dư `0.30 µm` ra mép die), đồng thời độ rộng `0.52 µm` đủ lớn cho `via3 M3M4_PR (0.38 µm)` → thu nhỏ tối đa diện tích 5 khung macro xuống `6,624.1 µm²` (`< 7,000 µm²`).

### Q22. `MET` là gì?
- Trong báo cáo STA của Innovus (`report_timing_setup.rpt`), **`MET`** (*Timing Met*) nghĩa là **đường dẫn đạt yêu cầu thời gian (`Slack ≥ 0`)**. Ngược lại nếu `Slack < 0` sẽ ghi **`VIOLATED`** (vi phạm timing).

### Q23. Filler là gì? Tại sao cần dùng Filler?
- **Filler Cell** (`FILL1, FILL2, FILL4, FILL8, FILL16, FILL32, FILL64`) là các **cell vật lý rỗng (không chứa logic)** dùng để lấp đầy các khoảng trống giữa những standard cell trên hàng sau khi Placement & Routing xong.
- **Tại sao bắt buộc phải chèn Filler?**
  1. Nối **liên tục thanh nguồn `VDD` và đất `VSS`** (`met1`) dọc suốt cả hàng cell.
  2. Nối **liên tục vùng giếng `N-Well` / đế P-sub**, tránh lỗi DRC (`N-Well min-spacing / min-area`) và phòng chống chốt dòng **Latch-up**.
  3. Giữ mật độ vật liệu đều trên bề mặt chip phục vụ quá trình mài phẳng hóa học (**CMP**) tại nhà máy.

### Q24. Slack là gì? Slack như thế nào thì tốt?
- **Slack (Độ dư thời gian):** Khoảng thời gian còn dư giữa thời điểm yêu cầu và thời điểm tín hiệu thực sự đến:
  - $\text{Setup Slack} = T_{\text{required}} - T_{\text{arrival}}$
  - $\text{Hold Slack} = T_{\text{arrival}} - T_{\text{required}}$
- **Slack như thế nào thì tốt?**
  - **Bắt buộc $\ge 0$ (`MET`)** — âm là lỗi.
  - **Tốt nhất là dương nhỏ vừa đủ an toàn (VD `+0.05` đến `+0.2 ns`):**
    - Nếu dương **quá lớn** (VD `+2.0 ns`) nghĩa là thiết kế đang **dư thừa (over-designed)** — chưa tận dụng hết tốc độ hoặc đang tốn diện tích/công suất không cần thiết.
    - Slack Top **`+0.075 ns` @ 250 MHz** (đã bật OCV + SI On) của nhóm là điểm cân bằng PPA rất đẹp!

### Q25. Core là gì? Halo bảo vệ là gì?
- **Core (Vùng lõi):** Khu vực hình chữ nhật bên trong chip/macro được chia thành các hàng `CoreSite` dùng để đặt Standard Cell và Hard Macro (nằm bên trong dải biên Core-to-IO nơi đặt Power Ring và chân I/O).
- **Halo (Placement Blockage Halo):** Vành đai đệm **cấm đặt standard cell** bao quanh 4 cạnh của mỗi Hard Macro (`2.5 µm` trong [run_top.tcl](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/scripts/run_top.tcl#L123)).
- **Tác dụng của Halo:** Chừa khoảng trống thông thoáng quanh mép macro để dây tín hiệu đi ra/vào các chân pin macro dễ dàng, ngăn standard cell dính sát chân pin gây **tắc nghẽn dây (congestion)** và lỗi **DRC**.

### Q26. "Cặp Spine" là gì?
- Trong [run_top.tcl](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/scripts/run_top.tcl#L157-L165), **cặp spine** là **1 cặp đường nguồn dọc `VDD/VSS` trên lớp `met4` (`width = 1.2 µm`, `spacing = 0.8 µm`) chạy như "trục xương sống" ở chính giữa rãnh trung tâm** giữa 2 cột Hard Macro.
- **Tác dụng:** Cung cấp nguồn trực tiếp xuống thanh follow-pin `met1` cho các standard cell/buffer đặt ở rãnh giữa mức Top (`CLKBUFX2`, `CLKBUFX4`) và giao nối với 3 cặp stripe ngang `met5` qua `via4` tạo lưới nguồn vững chắc, chống sụt áp IR-drop.

### Q27. Stripe để làm gì?
- **Power Stripe (Sọc nguồn):** Các thanh kim loại dày dẫn `VDD/VSS` chạy xuyên qua bên trong vùng Core (nối liền hai cạnh đối diện của Power Ring).
- **Tác dụng:**
  1. Giảm **sụt áp IR-Drop** ($V = I \cdot R$) và chống **đứt dây điện di (Electromigration)** cho các cell nằm sâu giữa chip (nếu chỉ có Ring ngoài rìa, dòng chảy qua đường `met1` mảnh dài sẽ tụt áp mạnh).
  2. Riêng ở mức Top 5 Hard Macro: **3 cặp stripe ngang `met5`** còn đóng vai trò **cầu dẫn nguồn từ trên cao thả `via4` thẳng xuống stripe/ring `met4` của 5 Hard Macro**.

### Q28. Góc PVT là gì? `FE_OCPC2_met_upd_en` là gì?
- **Góc PVT (Process – Voltage – Temperature):** Tổ hợp 3 yếu tố vật lý quyết định tốc độ & công suất mạch CMOS:
  - **P (Process):** Sai số chế tạo bán dẫn (`ss` chậm, `tt` điển hình, `ff` nhanh).
  - **V (Voltage):** Điện áp nguồn (`1.62 V` chậm, `1.8 V` chuẩn, `1.98 V` nhanh).
  - **T (Temperature):** Nhiệt độ hoạt động (`125 °C` chậm, `25 °C` chuẩn, `0 °C` nhanh).
- **`FE_OCPC2_met_upd_en` là gì?** *(Xuất hiện ở dòng 35 của `report_timing_setup.rpt` và dòng 224 của `report_power.rpt`)*
  - Là **tên một buffer `CLKBUFX2`** do **Cadence Innovus tự động chèn thêm** trong pha tối ưu đặt cell / CTS mức Top:
    - `FE_` = tiền tố tự động của Cadence First Encounter / Innovus.
    - `OCPC` = *Optimization (Pre/Post-CTS) Buffer/Clone* — cell tối ưu lực lái & timing.
    - `2` = chỉ số thứ tự (sau `FE_OCPC0_in_buf_load_flag` và `FE_OCPC1_met_upd_init_flag`).
    - `met_upd_en` = tên net mà buffer này đang đệm.
  - **Tại sao tool tự chèn nó?** Net `met_upd_en` từ `u_ctrl` phải kéo nhiều macro (`u_in_buf`, `u_sur_mem`, `u_met_upd`) qua rãnh giữa nên tải $C$ và chiều dài dây lớn → Innovus tự chèn `CLKBUFX2` để **cải thiện slew (transition) và đạt Setup Timing**!

### Q29. Nhóm đã làm gì để tối ưu được PPA?
*(Xem đầy đủ số liệu so sánh 3 phiên bản `v1.0 → v1.1 → v2.0` ở [Mục C6](#c6-tại-sao-số-cell-và-diện-tích-nhỏ-như-vậy-nhóm-đã-tối-ưu-những-gì) và [PPA_Comparison_v1.0_v1.1_v2.0.md](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/docs/PPA_Comparison_v1.0_v1.1_v2.0.md)).* Tóm gọn 5 đòn tối ưu khi trả lời nhanh trong 30 giây:
1. **Đổi Survivor RAM `8×4` (Traceback 18 chu kỳ) → Register-Exchange `4×6` (8 chu kỳ):** giảm 32 → 24 FF, nhanh gấp **2.25×**, rút FSM 5 → 3 trạng thái.
2. **Rút PM 5-bit bão hòa → 3-bit không tràn + Init bước 0 trực tiếp từ `[15:14]`:** `in_buf` giảm 16 → 14 FF, cắt 40% logic ACS, đẩy tần số từ `<200 MHz` lên **250 MHz**.
3. **Tối ưu mạch tổ hợp `bmc` (XOR/AND) & `trb` (cây so sánh 2 tầng song song):** rút ngắn critical path.
4. **Chèn 4 Clock Gating `ICGX1` (58/58 FF datapath) + bỏ `rstn` thừa trên 50 FF datapath (`DFFX1`):** giảm mạnh cả Area (-50.8% vs `v1.1`) và Power (`2.101 → 1.223 mW`, -41.8%).
5. **Tối ưu Floorplan 5 Hard Macro:** chuẩn lưới `CoreSite`, lề `1.84 µm`, bố trí 2 cột theo luồng dữ liệu, lưới nguồn `met3/met4/met5` sạch **0 DRC / 0 Connectivity**.

---

# PHẦN 5: 7 CÂU HỎI MỞ RỘNG DỰ ĐOÁN THÊM (RẤT DỄ BỊ HỎI KÈM)

### B1. Code Coverage `BCESF` (`100.00%`) gồm 5 tiêu chí nào? Khác gì `Toggle`?
- Trong [cov_store/summary.txt](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/cov_store/summary.txt), `vcover report -code bcesf` đo 5 tiêu chí trên toàn bộ DUT:
  - **B (Branch):** Mọi nhánh `if / else / case / ?:` đều được chạy qua cả đúng lẫn sai.
  - **C (Condition):** Mọi điều kiện con trong biểu thức điều kiện đều được kích hoạt.
  - **E (Expression):** Mọi tổ hợp bảng chân lý của các phép toán logic đều được quét.
  - **S (Statement):** 100% dòng lệnh RTL đều được thực thi.
  - **F (FSM):** Mọi trạng thái và chuyển tiếp hợp lệ của máy trạng thái đều được đi qua.
- **Toggle (`t`):** Kiểm tra từng bit dây/thanh ghi đều chuyển đủ `0 → 1` và `1 → 0`. Nhóm biên dịch `+cover=sbceft` nhưng lọc báo cáo `-code bcesf` theo đúng chuẩn V-Plan.

### B2. Khả năng sửa lỗi tối đa của bộ giải mã Viterbi ($K=3, R=1/2$) là bao nhiêu bit?
- Khoảng cách tự do nhỏ nhất (*Free Distance*) của mã chập $K=3, R=1/2$ ($g_1=111, g_2=101$) là **$d_{\text{free}} = 5$**.
- Số lỗi bit **chắc chắn sửa được trong 1 cụm/cửa sổ lỗi** là:
  $$t = \left\lfloor \frac{d_{\text{free}} - 1}{2} \right\rfloor = \left\lfloor \frac{5 - 1}{2} \right\rfloor = \mathbf{2\text{ bit lỗi}}$$
- *(Nếu 3–4 bit lỗi nằm tách xa nhau trên khung 16-bit thì nhiều trường hợp Viterbi vẫn sửa đúng, còn nếu 3 bit lỗi tụm sát nhau trong 1 cụm thì có thể giải mã sai sang nhánh khác).*

### B3. Làm sao testbench kiểm chứng được mã lỗi FSM `2'b11` (TC-10) khi mạch bình thường không bao giờ vào `2'b11`?
- Trong `tb_viterbi_top.v` và `tb_ctrl.v`, nhóm dùng câu lệnh mô phỏng **`force dut.u_ctrl.cur_st = 2'b11;`** (rồi `release`) để mô phỏng sự cố nhiễu vật lý (SEU — Single Event Upset) làm lật bit thanh ghi FSM vào trạng thái thừa `2'b11`.
- Sau đó kiểm tra ở ngay cạnh clock kế tiếp: toàn bộ 4 cờ enable tắt về `0`, `output_done = 0`, `step_cnt = 0`, `output_data` giữ nguyên giá trị cũ và `cur_st` tự phục hồi về `IDLE (2'b00)`.

### B4. Tại sao nhóm chia thành 5 Hard Macro thay vì làm Flat (dù Flat thường nhỏ hơn)?
- Thiết kế phân cấp (**Hierarchical Bottom-Up**) là quy trình công nghiệp chuẩn cho SoC/ASIC lớn:
  1. Cho phép nhiều kỹ sư **thiết kế, tổng hợp và layout song song** từng khối độc lập.
  2. Tái sử dụng khối IP/Macro đã đóng gói (`.lef/.lib/.gds`) mà không cần chạy lại layout bên trong khi chỉnh sửa mức Top.
  3. Giảm mạnh thời gian chạy & bộ nhớ của tool khi thiết kế phình to.
- Dù làm 5 Hard Macro tốn thêm diện tích 5 vòng nguồn và rãnh nối dây, nhờ tối ưu RTL `v2.0` nên tổng diện tích Top của nhóm vẫn chỉ **`6,656.5 µm²`** (`< 7,000 µm²`, nhỏ hơn cả bản `v1.0` Flat `9,253.5 µm²`!).

### B5. Tại sao khi xuất `viterbi.gds` mức Top phải dùng `-merge` 5 file `macros/gds/*.gds`?
- Vì khi import vào mức Top, 5 file **`macros/lef/*.lef`** chỉ là **bản mô tả vỏ trừu tượng (Abstract)** chứa khung chữ nhật, chân `PIN` và vùng chặn `OBS` — hoàn toàn **không chứa hình vẽ transistor, poly, diffusion và standard cell bên trong từng macro**.
- Do đó ở bước cuối `write_stream viterbi.gds -merge {...}`, bắt buộc phải ghép 5 file `.gds` chi tiết của 5 macro con vào bản vẽ Top thì file GDS gửi đi đúc chip mới đầy đủ 100% mạch điện!

### B6. Tại sao trong `physical_design/reports/report_timing_hold.rpt` mức Top ghi `"No constrained timing paths found"`?
- Kiểm tra log sign-off ([innovus_top.log](file:///d:/HUST/2026.1/VLSI/Viterbi_decoder/physical_design/reports/innovus_top.log#L5613-L5623)): lệnh `time_design -post_route -hold` ở góc nhanh `bc` đã chạy xong với **`Violating Paths = 0, TNS = 0.000`**.
- Lý do `report_timing -early` không liệt kê path ở mức Top là vì:
  1. Trong `constraints.sdc` nhóm chỉ khai báo ràng buộc `-max` (`set_input_delay -max`, `set_output_delay -max`) cho Setup, không đặt `-min` cho I/O.
  2. Toàn bộ các đường Flip-Flop nội bộ (Reg-to-Reg) nằm **bên trong 5 Hard Macro** và đã được kiểm tra Hold (`time_design -post_route -hold` góc `bc`) sạch 0 vi phạm ngay trong Pha 1 layout từng macro!

### B7. Phân biệt 3 khái niệm hay nhầm trong CTS: Clock Latency, Clock Skew và Clock Jitter
- **Clock Latency (Insertion Delay):** Tổng độ trễ từ nguồn phát clock đến chân `CK` của 1 Flip-Flop (gồm *Source Latency* bên ngoài chip + *Network Latency* đi qua cây buffer CTS bên trong chip).
- **Clock Skew:** **Độ chênh lệch** thời điểm cạnh clock đến giữa 2 Flip-Flop khác nhau trong mạch ($\text{Skew} = T_{\text{clk,capture}} - T_{\text{clk,launch}}$). Skew là **sai lệch theo không gian** (cố định trên layout) — **CTS** sinh ra để giảm thiểu Skew!
- **Clock Jitter:** Độ dao động ngẫu nhiên của chu kỳ/cạnh clock từ chu kỳ này sang chu kỳ kế tiếp (do nhiễu nguồn, PLL không lý tưởng). Jitter là **sai lệch theo thời gian** (không sửa được bằng CTS, phải dự phòng bằng `set_clock_uncertainty` trong `.sdc`).
