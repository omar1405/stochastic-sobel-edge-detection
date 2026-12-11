#****************************
# NON-CONFIGURABLE VARIABLES
set STAGE "DC"
 set XVT "LVT"
# set XVT "HVT"
# set XVT "MVT"
#****************************
# NON-FIXED CONFIGURABLE PARAMETERS
set TOTAL_LENGTH 		64
set PACKET_LENGTH 		16
set BIN_PERIOD 			20
# FIXED CONFIGURABLE VARIABLES
set BIN_CLOCK_TRANSITION 	0.1
set SC_PERIOD 			5
set SC_CLOCK_TRANSITION 	0.1
set INPUT_DELAY 		1
set OUTPUT_DELAY 		1
set LOAD 			0.001
set TOTAL_TEXT "T$TOTAL_LENGTH"
set PACKET_TEXT "P$PACKET_LENGTH"
#****************************
# 1 READ DESIGN
set RTL_SEARCH_PATH "/home/user7/Documents/OmarAmgad/asic_project/sc_project/sources/v4/"
set search_path "$search_path ./ $RTL_SEARCH_PATH"
set link_library "* $target_library"
analyze -format sverilog {stochastic_top.v adder_21_v6.v ones_counter.v sorter_21_v3.v adder_41_v6.v pic_buffer_v2.v SSO_v6.v b2sv4.v RNG9_LFSR.v stochastic_kernel_io_v4.v CSNG.v s2bv4.v dff_delay.v SGF_v6.v subber_21_v3.v LFSR_n.v SMF_v6.v multiplier_21_unipolar_v3.v SNG9.v cdc_sync_with_clr.sv}
#****************************
# 2 ELABORATE DESIGN
elaborate stochastic_top -parameters "STOCHASTIC_TOTAL_LENGTH=$TOTAL_LENGTH,STOCHASTIC_PACKET_LENGTH=$PACKET_LENGTH"
link
uniquify
#****************************
# 3 SET CONSTRAINTS
source /home/user7/Documents/OmarAmgad/asic_project/sc_project/constraints/$STAGE/constraints.tcl
#****************************
# 4 SYNTHESIZE
compile
#****************************
# 5 GENERATE NETLIST
##add this line
redirect change_names { change_names -rules verilog -hierarchy -verbose } 
write -f ddc -hierarchy -out /home/user7/Documents/OmarAmgad/asic_project/sc_project/netlist/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/stochastic_top.ddc
write -f Verilog -hierarchy -out /home/user7/Documents/OmarAmgad/asic_project/sc_project/netlist/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/stochastic_top.v
write_sdc /home/user7/Documents/OmarAmgad/asic_project/sc_project/netlist/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/stochastic_top.sdc
#****************************
# 6 GENERATE REPORTS
redirect -file /home/user7/Documents/OmarAmgad/asic_project/sc_project/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/power.rpt {report_power}
redirect -file /home/user7/Documents/OmarAmgad/asic_project/sc_project/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/area.rpt {report_area}
redirect -file /home/user7/Documents/OmarAmgad/asic_project/sc_project/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/timing.rpt {report_timing}
redirect -file /home/user7/Documents/OmarAmgad/asic_project/sc_project/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/clock.rpt {report_clock}
redirect -file -append /home/user7/Documents/OmarAmgad/asic_project/sc_project/reports/$STAGE/$XVT/$TOTAL_TEXT/$PACKET_TEXT/clock.rpt {report_clock -skew}
#****************************
# 7 FINISH
exit
#****************************
# TERMINAL COMMAND: dc_shell -f ./dc_run.tcl |tee -i run01.log
