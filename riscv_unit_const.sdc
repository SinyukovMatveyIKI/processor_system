# constraints - только определение тактовой частоты
create_clock -name sysclk -period 40.000 [get_nets {sysclk}]

# до тех пор, пока дизайн не поместится
# set_clock_uncertainty 0.5 [get_clocks sysclk]
# set_input_delay -clock sysclk -max 5.0 [get_ports {resetn_i sw_i[*] rx_i}]
# set_output_delay -clock sysclk -max 5.0 [get_ports {led_o[*] hex_led_o[*] hex_sel_o[*] tx_o}]