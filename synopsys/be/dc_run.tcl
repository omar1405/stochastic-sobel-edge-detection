#****************************
# NON-CONFIGURABLE VARIABLES
set STAGE "DC"
 set XVT "LVT"
# set XVT "HVT"
# set XVT "MXT"
#****************************
#CONFIGURABLE VARIABLES
#BE
set PERIOD 		10
set CLOCK_TRANSITION 	0.1
set INPUT_DELAY 	1
set OUTPUT_DELAY 	1
set LOAD 		0.001
#****************************
# STEP 1: READ DESIGN
set RTL_SEARCH_PATH "./sources/v4/"
set search_path "$search_path ./ $RTL_SEARCH_PATH"
set link_library "* $target_library dw_foundation.sldb"
analyze -format sverilog {binary_top.v binary_kernel_io_v2.v pic_buffer_v2.v BGF_v2.v BMF_v2.v pxBuffer.v B_minmax.v BSO_v2.v}
#****************************
# STEP 2: ELABORATE DESIGN
elaborate binary_top
#****************************
# STEP 3: SET CONSTRAINTS
source ./constraints/$STAGE/constraints.tcl
#****************************
# STEP 4: SYNTHESIZE
compile
#****************************
# STEP 5: GENERATE NETLIST
# redirect change_names { change_names -rules verilog -hierarchy -verbose } 
write -f ddc -hierarchy -out ./netlist/$STAGE/$XVT/binary_top_$STAGE.ddc
write -f Verilog -hierarchy -out ./netlist/$STAGE/$XVT/binary_top_$STAGE.v
write_sdc ./netlist/$STAGE/$XVT/binary_top_$STAGE.sdc
#****************************
# STEP 6: GENERATE REPORTS
redirect -file ./reports/$STAGE/$XVT/power.rpt {report_power}
redirect -file ./reports/$STAGE/$XVT/area.rpt {report_area}
redirect -file ./reports/$STAGE/$XVT/timing.rpt {report_timing}
redirect -file ./reports/$STAGE/$XVT/clock.rpt {report_clock}
redirect -file -append ./reports/$STAGE/$XVT/clock.rpt {report_clock -skew}
#****************************
# 7 FINISH
exit
# TERMINAL COMMAND: dc_shell -f ./dc_run.tcl |tee -i run01.log
