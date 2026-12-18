# =====================================================================
# Ràng buộc thời gian SDC mức Top: viterbi_top (Kiến trúc tối ưu PPA)
# Mặc định đặt chu kỳ 4.0 ns (250 MHz > chỉ tiêu 200 MHz).
# Có thể giảm dần period xuống 3.5 ns (285 MHz) / 3.0 ns (333 MHz) khi
# chạy Genus/Innovus để đạt tần số cao nhất mà vẫn giữ Power <= 1.5 mW.
# =====================================================================
create_clock -name clk -period 4.0 -waveform {0 2.0} [get_ports clk]

set_clock_transition -rise 0.1 [get_clocks clk]
set_clock_transition -fall 0.1 [get_clocks clk]

set_clock_uncertainty 0.1 [get_clocks clk]

set_input_delay  -max 0.5 -clock [get_clocks clk] \
    [remove_from_collection [all_inputs] [get_ports clk]]

set_output_delay -max 0.5 -clock [get_clocks clk] [all_outputs]
