# ============================================================
# de1soc.sdc  —  Kişi 4
# Timing Constraints — DE1-SoC 50 MHz clock
# ============================================================

# 50 MHz ana clock (20 ns periyot)
create_clock -name CLOCK_50 -period 20.0 [get_ports {CLOCK_50}]

# I/O gecikme toleransları (kombinasyonel yollar)
set_input_delay  -clock CLOCK_50 -max 3.0 [get_ports {SW[*]}]
set_input_delay  -clock CLOCK_50 -max 3.0 [get_ports {KEY[*]}]
set_output_delay -clock CLOCK_50 -max 3.0 [get_ports {LEDR[*]}]
set_output_delay -clock CLOCK_50 -max 3.0 [get_ports {HEX0[*]}]
set_output_delay -clock CLOCK_50 -max 3.0 [get_ports {HEX1[*]}]
set_output_delay -clock CLOCK_50 -max 3.0 [get_ports {HEX2[*]}]
set_output_delay -clock CLOCK_50 -max 3.0 [get_ports {HEX3[*]}]
set_output_delay -clock CLOCK_50 -max 3.0 [get_ports {HEX4[*]}]
set_output_delay -clock CLOCK_50 -max 3.0 [get_ports {HEX5[*]}]
set_output_delay -clock CLOCK_50 -max 3.0 [get_ports {GPIO_TX}]

# False path: UART TX çıkışında multi-cycle yok (tek bit async serial)
set_false_path -from * -to [get_ports {GPIO_TX}]
