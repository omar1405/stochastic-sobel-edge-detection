set_max_area 0
create_clock -period $BIN_PERIOD [get_ports "b_clk"]
create_clock -period $SC_PERIOD [get_ports "k_clk"]
set_clock_transition $BIN_CLOCK_TRANSITION [get_clocks "b_clk"]
set_clock_transition $SC_CLOCK_TRANSITION [get_clocks "k_clk"]
set_input_delay $INPUT_DELAY -clock b_clk [get_ports "rst_n frame_start valid_in data_in"]
set_output_delay $OUTPUT_DELAY -clock b_clk [get_ports "dout0 dout1 dout2 vout0 vout1 vout2"]
set_load $LOAD [get_ports "data_out_valid  data_out dout0 dout1 dout2 vout0 vout1 vout2"]
set_input_transition 0.8 [get_ports "rst_n frame_start valid_in data_in"]
set power_enable_analysis true 
remove_unconnected_ports -blast_buses [get_cells -hierarchical *]
