create_clock -period $BE_REDUCED_CLK_PERIOD [get_port "b_clk"]
create_clock -period $SC_REDUCED_CLK_PERIOD [get_port "k_clk"]
set_propagated_clock [all_clocks]
set_clock_latency -min $MIN_CLOCK_LATENCY [all_clocks]
#set_input_delay -clock b_clk $INPUT_DELAY [remove_from_collection [all_inputs] [all_clocks]]
#set_output_delay -clock b_clk $OUTPUT_DELAY [all_outputs]
set_input_delay $INPUT_DELAY -clock b_clk [get_ports "rst_n frame_start valid_in data_in"]
set_output_delay $OUTPUT_DELAY -clock b_clk [get_ports "dout0 dout1 dout2 vout0 vout1 vout2"]
set_load $LOAD_OUTPUT [all_outputs]
set_input_transition $INPUT_TRANSITION [remove_from_collection [all_inputs] [all_clocks]]
#set_operating_condition -max slow -min slow
set power_enable_analysis true 

