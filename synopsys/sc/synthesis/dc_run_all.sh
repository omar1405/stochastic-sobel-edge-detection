#!/bin/sh
run='run05'
app='dc_run'
xvt='LVT'
##LVT
#t=256
dc_shell -f ./"$xvt"/T256/P256/"$app".tcl  |   tee -i ../logfiles/DC/LVT/T256/P256/"$run".log
dc_shell -f ./"$xvt"/T256/P128/"$app".tcl  |   tee -i ../logfiles/DC/LVT/T256/P128/"$run".log
dc_shell -f ./"$xvt"/T256/P64/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T256/P64/"$run".log
dc_shell -f ./"$xvt"/T256/P32/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T256/P32/"$run".log
dc_shell -f ./"$xvt"/T256/P16/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T256/P16/"$run".log
dc_shell -f ./"$xvt"/T256/P8/"$app".tcl    |   tee -i ../logfiles/DC/LVT/T256/P8/"$run".log
#t=128
dc_shell -f ./"$xvt"/T128/P128/"$app".tcl  |   tee -i ../logfiles/DC/LVT/T128/P128/"$run".log
dc_shell -f ./"$xvt"/T128/P64/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T128/P64/"$run".log
dc_shell -f ./"$xvt"/T128/P32/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T128/P32/"$run".log
dc_shell -f ./"$xvt"/T128/P16/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T128/P16/"$run".log
dc_shell -f ./"$xvt"/T128/P8/"$app".tcl    |   tee -i ../logfiles/DC/LVT/T128/P8/"$run".log
#t=64
dc_shell -f ./"$xvt"/T64/P64/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T64/P64/"$run".log
dc_shell -f ./"$xvt"/T64/P32/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T64/P32/"$run".log
dc_shell -f ./"$xvt"/T64/P16/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T64/P16/"$run".log
dc_shell -f ./"$xvt"/T64/P8/"$app".tcl    |   tee -i ../logfiles/DC/LVT/T64/P8/"$run".log
#t=32
dc_shell -f ./"$xvt"/T32/P32/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T32/P32/"$run".log
dc_shell -f ./"$xvt"/T32/P16/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T32/P16/"$run".log
dc_shell -f ./"$xvt"/T32/P8/"$app".tcl    |   tee -i ../logfiles/DC/LVT/T32/P8/"$run".log
#t=16
dc_shell -f ./"$xvt"/T16/P16/"$app".tcl   |   tee -i ../logfiles/DC/LVT/T16/P16/"$run".log
dc_shell -f ./"$xvt"/T16/P8/"$app".tcl    |   tee -i ../logfiles/DC/LVT/T16/P8/"$run".log
#t=8
dc_shell -f ./"$xvt"/T8/P8/"$app".tcl    |   tee -i ../logfiles/DC/LVT/T8/P8/"$run".log
