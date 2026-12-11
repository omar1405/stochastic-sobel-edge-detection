#****************************
# NON-CONFIGURABLE VARIABLES
set PREVIOUS_STAGE "DC"
set STAGE "ICC"
set XVT "LVT"
set PROJECT_DIR "/home/user7/Documents/OmarAmgad/asic_project/sc_project"
source $PROJECT_DIR/pnr/$XVT/.synopsys_dc.setup
#****************************
# NON-FIXED CONFIGURABLE PARAMETERS
set TOTAL_LENGTH 128
set PACKET_LENGTH 16
# FIXED CONFIGURABLE VARIABLES
set TOTAL_TEXT "T$TOTAL_LENGTH"
set PACKET_TEXT "P$PACKET_LENGTH"
#****************************
##ICC VARIABLES
# FLOORPLANNING VARIABLES
set CORE_UTILS 0.7
set IO_TO_CORE_DIST 70
# POWER RING VARIABLES
set POWER_WIDTH 5
set DIST_BETWEEN_VDD_AND_VSS 6
# POWER STRAPS/RAILS VARIABLES
set REPORTED_DC_AREA 172710.436082
set POWER_STRAP_DIST [expr $IO_TO_CORE_DIST + 0.5*sqrt($REPORTED_DC_AREA)]
#****************************
# CONFIGURABLE VARIABLES
set PROJECT_DIR "/home/user7/Documents/OmarAmgad/asic_project/sc_project"
set NETLIST_SEARCH_PATH "$PROJECT_DIR/netlist/$PREVIOUS_STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/"
set SYN_DDC_LOCATION "$PROJECT_DIR/netlist/$PREVIOUS_STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/"
set search_path "$search_path $PROJECT_DIR/ $NETLIST_SEARCH_PATH"
set link_library "* $target_library dw_foundation.sldb"
#****************************
import_designs $PROJECT_DIR/netlist/$PREVIOUS_STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/stochastic_top.ddc -format ddc
#selfnote01: 5 is th 'miximal' width of whatever written here.
#selfnote02: write Metal layers as M3, not as METAL3.
#****************************
#define power/ground nets+pins, then tie together
derive_pg_connection -power_net VDD -power_pin VDD -ground_net VSS -ground_pin VSS
derive_pg_connection -power_net VDD -ground_net VSS -tie
#****************************
#create floorplan
create_floorplan -core_utilization $CORE_UTILS -left_io2core $IO_TO_CORE_DIST -bottom_io2core $IO_TO_CORE_DIST -right_io2core $IO_TO_CORE_DIST -top_io2core $IO_TO_CORE_DIST
#****************************
#power rings
create_rectangular_rings -nets {VDD VSS} -left_offset 1 -left_segment_layer M4 -left_segment_width $POWER_WIDTH -right_offset 1 -right_segment_layer M4 -right_segment_width $POWER_WIDTH -bottom_offset 1 -bottom_segment_layer M3 -bottom_segment_width $POWER_WIDTH -top_offset 1 -top_segment_layer M3 -top_segment_width $POWER_WIDTH
#****************************
#power straps/rails
create_power_straps -direction horizontal -start_at $POWER_STRAP_DIST -nets {VDD VSS} -layer M3 -width $POWER_WIDTH -pitch_within_group $DIST_BETWEEN_VDD_AND_VSS
create_power_straps -direction vertical -start_at $POWER_STRAP_DIST -nets {VDD VSS} -layer M4 -width $POWER_WIDTH -pitch_within_group $DIST_BETWEEN_VDD_AND_VSS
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
redirect -file $PROJECT_DIR/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/verify.rpt {verify_zrt_route}
redirect -file -append $PROJECT_DIR/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/verify.rpt {verify_lvs}
redirect -file $PROJECT_DIR/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/timing.rpt {report_timing -delay max -path short}
redirect -file -append $PROJECT_DIR/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/timing.rpt {report_timing -delay min -path short}
redirect -file $PROJECT_DIR/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/qor.rpt {report_qor}
redirect -file $PROJECT_DIR/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/power.rpt {report_power}
redirect -file $PROJECT_DIR/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/area.rpt {report_area}
#****************************
save_mw_ce -as "stochastic_top_routed"
write -f ddc -hier -out "$PROJECT_DIR/netlist/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/stochastic_top_postlayout.ddc"
write_verilog -no_physical_only_cells -no_core_filler_cells -out "$PROJECT_DIR/netlist/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/stochastic_top_postlayout.v"
write_sdc "$PROJECT_DIR/netlist/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/stochastic_top_postlayout.sdc"
extract_rc
write_parasitics -output "$PROJECT_DIR/netlist/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/stochastic_top_postlayout.spef"
#****************************
#start_gui
exit
#TERMINAL COMMAND: icc_shell -shared_license -64bit -f icc_run.tcl | tee ./logfiles/ICC/LVT/rUN01.log
