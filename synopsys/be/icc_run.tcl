#****************************
# NON-CONFIGURABLE VARIABLES
set PREVIOUS_STAGE "DC"
set STAGE "ICC"
# set XVT "LVT"
# set XVT "HVT"
 set XVT "MXT"
#****************************
# CONFIGURABLE VARIABLES
set NETLIST_SEARCH_PATH "./netlist/$PREVIOUS_STAGE/$XVT"
set SYN_DDC_LOCATION "./netlist/$PREVIOUS_STAGE/$XVT/"
set search_path "$search_path ./ $NETLIST_SEARCH_PATH"
set link_library "* $target_library dw_foundation.sldb"
#****************************
import_designs ./netlist/$PREVIOUS_STAGE/$XVT/binary_top_$PREVIOUS_STAGE.ddc -format ddc -top binary_top
#selfnote01: 5 is th 'miximal' width of whatever written here.
#selfnote02: write Metal layers as M3, not as METAL3.
#****************************
#define power/ground nets+pins, then tie together
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS -ground_pin VSS
derive_pg_connection -power_net VDD -ground_net VSS -tie
#****************************
#create floorplan
create_floorplan -core_utilization 0.7 -left_io2core 70 -bottom_io2core 70 -right_io2core 70 -top_io2core 70
#****************************
#power rings
create_rectangular_rings -nets {VDD VSS} -left_offset 1 -left_segment_layer M4 -left_segment_width 5 -right_offset 1 -right_segment_layer M4 -right_segment_width 5 -bottom_offset 1 -bottom_segment_layer M3 -bottom_segment_width 5 -top_offset 1 -top_segment_layer M3 -top_segment_width 5
#****************************
#power straps/rails
create_power_straps  -direction horizontal  -start_at 250.000 -nets  {VDD VSS}  -layer M3 -width 5 -pitch_within_group 10
create_power_straps  -direction vertical  -start_at 250 -nets  {VDD VSS}  -layer M4 -width 5 -pitch_within_group 10
#****************************
#place
set_pnet_options -complete {M3 M4}
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS -ground_pin VSS
derive_pg_connection -power_net VDD -ground_net VSS -tie
create_fp_placement -timing_driven -no_hierarchy_gravity
preroute_standard_cells -remove_floating_pieces
#****************************
#optimize placement
preroute_standard_cells -remove_floating_pieces
set_separate_process_options -placement false
place_opt -congestion
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS -ground_pin VSS
derive_pg_connection -power_net VDD -ground_net VSS -tie
#****************************
#clock tree synthesis
remove_clock_uncertainty [all_clocks]
set_fix_hold [all_clocks]
clock_opt
#****************************
#optimize routes
route_opt
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS -ground_pin VSS
derive_pg_connection -power_net VDD -ground_net VSS -tie
#****************************
#verify DRC
verify_zrt_route
#****************************
#verify LVS
verify_lvs
#****************************
#check timing constraints
extract_rc
report_timing -delay max -path short
report_timing -delay min -path short
report_power
report_qor
#****************************
redirect -file ./reports/$STAGE/$XVT/timing.rpt {report_timing -delay max -path short}
redirect -file -append ./reports/$STAGE/$XVT/timing.rpt {report_timing -delay min -path short}
redirect -file ./reports/$STAGE/$XVT/qor.rpt {report_qor}
redirect -file ./reports/$STAGE/$XVT/power.rpt {report_power}
redirect -file ./reports/$STAGE/$XVT/area.rpt {report_area}
#****************************
save_mw_ce -as "binary_top_routed"
write -f ddc -hier -out "./netlist/$STAGE/$XVT/binary_top_postlayout.ddc"
write_verilog -no_physical_only_cells -no_core_filler_cells -out "./netlist/$STAGE/$XVT/binary_top_postlayout.v"
write_sdc "./netlist/$STAGE/$XVT/binary_top_postlayout.sdc"
extract_rc
write_parasitics -output "./netlist/$STAGE/$XVT/binary_top_postlayout.spef"
#****************************
#start_gui
exit
#TERMINAL COMMAND: icc_shell -shared_license -64bit -f icc_run.tcl | tee ./logfiles/ICC/LVT/rUN01.log
