#!/bin/sh
run='run08'
app='dc_run'
PROJECT_DIR="/home/user7/Documents/OmarAmgad/asic_project/sc_project"
##LVT
#t=256
dc_shell -f $PROJECT_DIR/synthesis/LVT/T256/P256/"$app".tcl     |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T256/P256/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T256/P128/"$app".tcl     |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T256/P128/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T256/P64/"$app".tcl      |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T256/P64/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T256/P32/"$app".tcl      |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T256/P32/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T256/P16/"$app".tcl      |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T256/P16/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T256/P8/"$app".tcl       |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T256/P8/"$run".log
#t=128
dc_shell -f $PROJECT_DIR/synthesis/LVT/T128/P128/"$app".tcl     |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T128/P128/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T128/P64/"$app".tcl      |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T128/P64/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T128/P32/"$app".tcl      |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T128/P32/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T128/P16/"$app".tcl      |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T128/P16/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T128/P8/"$app".tcl       |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T128/P8/"$run".log
#t=64
dc_shell -f $PROJECT_DIR/synthesis/LVT/T64/P64/"$app".tcl       |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T64/P64/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T64/P32/"$app".tcl       |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T64/P32/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T64/P16/"$app".tcl       |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T64/P16/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T64/P8/"$app".tcl        |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T64/P8/"$run".log
#t=32
dc_shell -f $PROJECT_DIR/synthesis/LVT/T32/P32/"$app".tcl       |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T32/P32/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T32/P16/"$app".tcl       |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T32/P16/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T32/P8/"$app".tcl        |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T32/P8/"$run".log
#t=16
dc_shell -f $PROJECT_DIR/synthesis/LVT/T16/P16/"$app".tcl       |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T16/P16/"$run".log
dc_shell -f $PROJECT_DIR/synthesis/LVT/T16/P8/"$app".tcl        |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T16/P8/"$run".log
#t=8
dc_shell -f $PROJECT_DIR/synthesis/LVT/T8/P8/"$app".tcl         |   tee -i $PROJECT_DIR//logfiles/DC/LVT/T8/P8/"$run".log
