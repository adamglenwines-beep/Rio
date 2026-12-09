#!/bin/bash
# usage: run.sh quality outdir args...
q=$1; out=$2; shift 2
cd /home/claude/Rio
if [ "$q" = pc ]; then
VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json timeout 1500 xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 -- --shots=$out "$@" 2>&1 | grep -a "SCRIPT ERROR\|Parse Error\|TRADES"
else
timeout 600 xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --shots=$out "$@" 2>&1 | grep -a "SCRIPT ERROR\|Parse Error\|TRADES"
fi
