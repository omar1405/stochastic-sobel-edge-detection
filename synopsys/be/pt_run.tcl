#****************************
# NON-CONFIGURABLE VARIABLES
set PREVIOUS_STAGE "ICC"
set STAGE "PT"
 set XVT "LVT"
# set XVT "HVT"
# set XVT "MXT"
#****************************
#ADDING THE NETLISTS AND PARASITICS
read_verilog ./netlist/$PREVIOUS_STAGE/$XVT/binary_top_postlayout.v
link_design binary_top
current_design 
read_parasitic ./netlist/$PREVIOUS_STAGE/$XVT/binary_top_postlayout.spef.max
report_annotated_parasitics
#****************************
#CONSTRAINTS
source ./constraints/$STAGE/constraints.tcl
#****************************
#LOG REPORTs
report_constraints -all
report_clock
report_port -input_delay
report_port -output_delay
report_port -drive
report_port [all_outputs]
report_design
report_analysis_coverage
report_analysis_coverage -status_details untested -check_type {setup hold out_setup out_hold} -exclude_untested no_clock
#****************************
redirect -file ./reports/$STAGE/$XVT/coverage.rpt {report_analysis_coverage -status_details untested -check_type {setup hold out_setup out_hold} -exclude_untested no_clock}
redirect -file ./reports/$STAGE/$XVT/constraints.rpt {report_constraints -all}
redirect -file ./reports/$STAGE/$XVT/timing_setup.rpt {report_timing}
redirect -file ./reports/$STAGE/$XVT/timing_hold.rpt {report_timing -delay min}
redirect -file ./reports/$STAGE/$XVT/power.rpt {report_power}
redirect -file ./reports/$STAGE/$XVT/qor.rpt {report_qor}
redirect -file ./reports/$STAGE/$XVT/parasitic.rpt {report_annotated_parasitics}

#****************************
# exit

