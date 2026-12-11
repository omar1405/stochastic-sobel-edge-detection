#!/bin/sh
#*********************************************************** 
#NOTES:
#1. Make sure to use 'source' command when executing .sh from within another script.
#	doing so makes the Called_script have the same environment variables/functions
#	as the 'Caller_script'.
#2. Terminal Command: 
#	./hvt_run.sh | tee -i HVT_all_run06.log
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
cd ./synthesis/HVT/
source ./dc_hvt.sh | tee -i $project_dir/hvt_synth_all_$run.log
echo "Done DC. check reports."
#*********************************************************** 
#PLACE AND ROUTE
cd $project_dir
cd ./pnr/HVT/
source ./icc_hvt.sh | tee -i $project_dir/hvt_pnr_all_$run.log
echo "Done ICC. check reports."
#*********************************************************** 
#PrimeTime
cd $project_dir
cd ./sta/HVT/
source ./pt_hvt.sh | tee -i $project_dir/hvt_sta_all_$run.log
echo "Done ICC. check reports."
#*********************************************************** 
#DONE
cd previous_pwd
echo "Done All."
