#!/bin/bash
# K3: the dock's panel (Boats / Routes / New town) at three window sizes, with the screen check.
#   tools/run/dock_shots.sh OUT_DIR        (run from the repo root; the scripted two-town game)
OUT=${1:?out dir}; mkdir -p "$OUT"
for RES in 1280x720 1600x900 1920x1080; do
  for TAB in boats routes found; do
    timeout 600 xvfb-run -a -s "-screen 0 ${RES}x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution $RES -- --play --playtest --town2 --routes --popup=dock,$TAB --cam=ui,84,4,-40,72,-34,90,46 --views=ui --ui --uicheck --shots="$OUT/tmp" > "$OUT/log-$RES-$TAB.txt" 2>&1
    mv "$OUT/tmp/ui.png" "$OUT/dock-$RES-$TAB.png"
    echo "$RES $TAB: $(grep -E 'UI check|SCRIPT ERROR' "$OUT/log-$RES-$TAB.txt" | cut -c1-200 | tr '\n' ' ')"
  done
done
rmdir "$OUT/tmp" 2>/dev/null
