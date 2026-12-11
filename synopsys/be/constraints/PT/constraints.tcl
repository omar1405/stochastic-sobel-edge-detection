set clk_per 8
create_clock -period $clk_per [get_port clk]
set_propagated_clock [all_clocks]
set_clock_latency -min 0.3 [get_clocks clk]
set_input_delay -clock clk 1.0 [remove_from_collection [all_inputs] [get_ports clk]]
set_output_delay -clock clk 1.0 [all_outputs]
set_load 0.001 [all_outputs]
set_input_transition 0.5 [remove_from_collection [all_inputs] [get_port clk]]
set_operating_condition -max slow -min slow
set power_enable_analysis true 

