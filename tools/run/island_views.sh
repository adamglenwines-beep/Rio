#!/bin/bash
# The fixed views on the island (claude/island-run-plan.md, "Checking"). Same pictures every time.
#   tools/run/island_views.sh OUT_DIR [browser|pc] [extra game flags...]     (run from the repo root)
# Draws the ready-made town A ("island_town") with the scripted services, so the town views show a town.
OUT=${1:?out dir}; REND=${2:-browser}; shift; shift
mkdir -p "$OUT"
if [ "$REND" = pc ]; then
  export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
  R="--rendering-method forward_plus --rendering-driver vulkan"; T=3000
else
  R="--rendering-driver opengl3 --rendering-method gl_compatibility"; T=1200
fi
# name,x,y,z,yaw,pitch,dist,fov   (yaw 0 looks north, 90 looks west from the east; the island is 210 m by 375 m, north up)
CAMS="
--cam=i-from-se,10,8,0,42,-16,430,44
--cam=i-port-cove,72,3,-70,110,-24,75,48
--cam=i-shore-lane,94,5,-30,140,-12,45,55
--cam=i-piazza,66,4,-66,160,-30,38,50
--cam=i-slope-behind,70,10,-25,90,-16,110,48
--cam=i-coast-path,96,5,24,8,-18,90,48
--cam=i-ceppo,58,4,62,80,-26,80,48
--cam=i-west-cliffs,-75,15,-10,-90,-8,150,46
--cam=i-quarry,26,16,-38,70,-30,65,48
--cam=i-overview,0,10,0,0,-52,440,44
"
VIEWS_ALL=i-from-se,i-port-cove,i-shore-lane,i-piazza,i-slope-behind,i-coast-path,i-ceppo,i-west-cliffs,i-quarry,i-overview
timeout $T xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot $R --resolution 1600x900 -- --plots=island_town --island --timing --services=fountain:66:-66,shrine:62:-54,fish_stall:60.5:-68.5,wood_store:56:-62 $CAMS --views=${VIEWS:-$VIEWS_ALL} "$@" --shots="$OUT" > "$OUT/log-island.txt" 2>&1
grep -E '^Start-up|^Plots: rules|^Ground cover|^Island ground|^Cliff rocks|^Terrace walls|^Shore map|^Frame time' "$OUT/log-island.txt" | awk '!seen[$1$2]++ || /Frame/' | cut -c1-200 > "$OUT/timing-island.txt"
grep -E 'SCRIPT ERROR|ERROR: .*gdshader|Parse Error' "$OUT/log-island.txt" | head -10
ls "$OUT" | grep -c png
