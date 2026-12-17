#!/bin/bash
# run.sh outdir time args...
o=/home/claude/work/out/$1; T=$2; shift 2; rm -rf $o; mkdir -p $o
export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json ASSET=1 CALA=${CALA:-1} LIGHT=1 SEA1=1 SEA2=1
export ROOFTEST=${ROOFTEST:-0,1,2,3} FRAMES=${FRAMES:-3}
xvfb-run -a -s "-screen 0 1600x900x24" timeout 1500 /home/claude/gd/ex/Godot_v4.7.2-stable_linux.x86_64 --path /home/claude/work/repo/godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 -- --play --island --playtest=arrived --sitesdone --alllevels=2 --fixedsun --time=$T --shots=$o "$@" > $o/log 2>&1
echo done $? >> $o/log
