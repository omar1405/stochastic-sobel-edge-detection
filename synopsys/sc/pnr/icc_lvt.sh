#!/bin/sh
run='run08'
app='icc_run'
PROJECT_DIR="/home/user7/Documents/OmarAmgad/asic_project/sc_project"
##LVT
#t=256
sed -i '10s/.*/set TOTAL_LENGTH 256/'  $PROJECT_DIR/pnr/LVT/T256/P256/"$app".tcl;       sed -i '11s/.*/set PACKET_LENGTH 256/'  $PROJECT_DIR/pnr/LVT/T256/P256/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 256/'  $PROJECT_DIR/pnr/LVT/T256/P128/"$app".tcl;       sed -i '11s/.*/set PACKET_LENGTH 128/'  $PROJECT_DIR/pnr/LVT/T256/P128/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 256/'  $PROJECT_DIR/pnr/LVT/T256/P64/"$app".tcl;        sed -i '11s/.*/set PACKET_LENGTH 64/'  $PROJECT_DIR/pnr/LVT/T256/P64/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 256/'  $PROJECT_DIR/pnr/LVT/T256/P32/"$app".tcl;        sed -i '11s/.*/set PACKET_LENGTH 32/'  $PROJECT_DIR/pnr/LVT/T256/P32/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 256/'  $PROJECT_DIR/pnr/LVT/T256/P16/"$app".tcl;        sed -i '11s/.*/set PACKET_LENGTH 16/'  $PROJECT_DIR/pnr/LVT/T256/P16/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 256/'  $PROJECT_DIR/pnr/LVT/T256/P8/"$app".tcl;         sed -i '11s/.*/set PACKET_LENGTH 8/'  $PROJECT_DIR/pnr/LVT/T256/P8/"$app".tcl
#t=128
sed -i '10s/.*/set TOTAL_LENGTH 128/'  $PROJECT_DIR/pnr/LVT/T128/P128/"$app".tcl;       sed -i '11s/.*/set PACKET_LENGTH 128/'  $PROJECT_DIR/pnr/LVT/T128/P128/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 128/'  $PROJECT_DIR/pnr/LVT/T128/P64/"$app".tcl;        sed -i '11s/.*/set PACKET_LENGTH 64/'  $PROJECT_DIR/pnr/LVT/T128/P64/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 128/'  $PROJECT_DIR/pnr/LVT/T128/P32/"$app".tcl;        sed -i '11s/.*/set PACKET_LENGTH 32/'  $PROJECT_DIR/pnr/LVT/T128/P32/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 128/'  $PROJECT_DIR/pnr/LVT/T128/P16/"$app".tcl;        sed -i '11s/.*/set PACKET_LENGTH 16/'  $PROJECT_DIR/pnr/LVT/T128/P16/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 128/'  $PROJECT_DIR/pnr/LVT/T128/P8/"$app".tcl;         sed -i '11s/.*/set PACKET_LENGTH 8/'  $PROJECT_DIR/pnr/LVT/T128/P8/"$app".tcl
#t=64
sed -i '10s/.*/set TOTAL_LENGTH 64/'  $PROJECT_DIR/pnr/LVT/T64/P64/"$app".tcl;          sed -i '11s/.*/set PACKET_LENGTH 64/'  $PROJECT_DIR/pnr/LVT/T64/P64/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 64/'  $PROJECT_DIR/pnr/LVT/T64/P32/"$app".tcl;          sed -i '11s/.*/set PACKET_LENGTH 32/'  $PROJECT_DIR/pnr/LVT/T64/P32/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 64/'  $PROJECT_DIR/pnr/LVT/T64/P16/"$app".tcl;          sed -i '11s/.*/set PACKET_LENGTH 16/'  $PROJECT_DIR/pnr/LVT/T64/P16/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 64/'  $PROJECT_DIR/pnr/LVT/T64/P8/"$app".tcl;           sed -i '11s/.*/set PACKET_LENGTH 8/'  $PROJECT_DIR/pnr/LVT/T64/P8/"$app".tcl
#t=32
sed -i '10s/.*/set TOTAL_LENGTH 32/'  $PROJECT_DIR/pnr/LVT/T32/P32/"$app".tcl;          sed -i '11s/.*/set PACKET_LENGTH 32/'  $PROJECT_DIR/pnr/LVT/T32/P32/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 32/'  $PROJECT_DIR/pnr/LVT/T32/P16/"$app".tcl;          sed -i '11s/.*/set PACKET_LENGTH 16/'  $PROJECT_DIR/pnr/LVT/T32/P16/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 32/'  $PROJECT_DIR/pnr/LVT/T32/P8/"$app".tcl;           sed -i '11s/.*/set PACKET_LENGTH 8/'  $PROJECT_DIR/pnr/LVT/T32/P8/"$app".tcl
#t=16
sed -i '10s/.*/set TOTAL_LENGTH 16/'  $PROJECT_DIR/pnr/LVT/T16/P16/"$app".tcl;          sed -i '11s/.*/set PACKET_LENGTH 16/'  $PROJECT_DIR/pnr/LVT/T16/P16/"$app".tcl
sed -i '10s/.*/set TOTAL_LENGTH 16/'  $PROJECT_DIR/pnr/LVT/T16/P8/"$app".tcl;           sed -i '11s/.*/set PACKET_LENGTH 8/'  $PROJECT_DIR/pnr/LVT/T16/P8/"$app".tcl
#t=8
sed -i '10s/.*/set TOTAL_LENGTH 8/'  $PROJECT_DIR/pnr/LVT/T8/P8/"$app".tcl;             sed -i '11s/.*/set PACKET_LENGTH 8/'  $PROJECT_DIR/pnr/LVT/T8/P8/"$app".tcl
#UPDATE AREA FROM DC
#t=256
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T256/P256/area.rpt  | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T256/P256/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T256/P128/area.rpt  | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T256/P128/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T256/P64/area.rpt   | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T256/P64/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T256/P32/area.rpt   | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T256/P32/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T256/P16/area.rpt   | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T256/P16/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T256/P8/area.rpt    | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T256/P8/"$app".tcl
#t=128
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T128/P128/area.rpt  | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T128/P128/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T128/P64/area.rpt   | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T128/P64/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T128/P32/area.rpt   | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T128/P32/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T128/P16/area.rpt   | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T128/P16/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T128/P8/area.rpt    | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T128/P8/"$app".tcl
#t=64
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T64/P64/area.rpt    | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T64/P64/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T64/P32/area.rpt    | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T64/P32/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T64/P16/area.rpt    | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T64/P16/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T64/P8/area.rpt     | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T64/P8/"$app".tcl
#t=32
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T32/P32/area.rpt    | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T32/P32/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T32/P16/area.rpt    | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T32/P16/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T32/P8/area.rpt     | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T32/P8/"$app".tcl
#t=16
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T16/P16/area.rpt    | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T16/P16/"$app".tcl
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T16/P8/area.rpt     | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T16/P8/"$app".tcl
#t=8
sed -i '24s/.*/set REPORTED_DC_AREA '$(awk 'NR==29' $PROJECT_DIR/reports/DC/LVT/T8/P8/area.rpt      | tr 'Totalarea:' ' ' | xargs)'/' $PROJECT_DIR/pnr/LVT/T8/P8/"$app".tcl
#EECUTE ICC SCRIPTS
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T256/P256/"$app".tcl     |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T256/P256/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T256/P128/"$app".tcl     |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T256/P128/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T256/P64/"$app".tcl      |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T256/P64/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T256/P32/"$app".tcl      |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T256/P32/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T256/P16/"$app".tcl      |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T256/P16/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T256/P8/"$app".tcl       |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T256/P8/"$run".log
#t=128
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T128/P128/"$app".tcl     |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T128/P128/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T128/P64/"$app".tcl      |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T128/P64/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T128/P32/"$app".tcl      |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T128/P32/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T128/P16/"$app".tcl      |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T128/P16/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T128/P8/"$app".tcl       |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T128/P8/"$run".log
#t=64
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T64/P64/"$app".tcl       |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T64/P64/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T64/P32/"$app".tcl       |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T64/P32/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T64/P16/"$app".tcl       |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T64/P16/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T64/P8/"$app".tcl        |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T64/P8/"$run".log
#t=32
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T32/P32/"$app".tcl       |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T32/P32/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T32/P16/"$app".tcl       |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T32/P16/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T32/P8/"$app".tcl        |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T32/P8/"$run".log
#t=16
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T16/P16/"$app".tcl       |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T16/P16/"$run".log
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T16/P8/"$app".tcl        |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T16/P8/"$run".log
#t=8
icc_shell -shared_license -64bit -f $PROJECT_DIR/pnr/LVT/T8/P8/"$app".tcl         |   tee -i $PROJECT_DIR/logfiles/ICC/LVT/T8/P8/"$run".log
