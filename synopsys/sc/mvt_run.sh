#!/bin/sh
#*********************************************************** 
#NOTES:
#1. Make sure to use 'source' command when executing .sh from within another script.
#	doing so makes the Called_script have the same environment variables/functions
#	as the 'Caller_script'.
#2. Terminal Command: 
#	./hvt_run.sh | tee -i MVT_all_run06.log
#*********************************************************** 
#VARIABLES
run='run10'
previous_pwd=$(pwd)
project_dir='/home/user7/Documents/OmarAmgad/asic_project/sc_project'
#*********************************************************** 
#MAKE SURE WE ARE IN THE CORRECT DIRECTORY
echo "Current Directory:$previous_pwd."
echo "Project Directory:$project_dir."
cd $project_dir
#*********************************************************** 
#SYNTHESIS
cd ./synthesis/MVT/
source ./dc_mvt.sh | tee -i $project_dir/mvt_synth_all_$run.log
echo "Done DC. check reports."
#*********************************************************** 
#PLACE AND ROUTE
cd $project_dir
cd ./pnr/MVT/
source ./icc_mvt.sh | tee -i $project_dir/mvt_pnr_all_$run.log
echo "Done ICC. check reports."
#*********************************************************** 
#PrimeTime
cd $project_dir
cd ./sta/MVT/
source ./pt_mvt.sh | tee -i $project_dir/mvt_sta_all_$run.log
echo "Done ICC. check reports."
#*********************************************************** 
#DONE
cd previous_pwd
echo "Done All."
