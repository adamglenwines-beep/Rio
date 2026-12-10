#!/bin/bash
# The fixed views for the long run (claude/run-plan.md, "Checking"). Takes the same pictures every
# time so a chunk can be judged side by side with the build before it.
#   tools/run/fixed_views.sh OUT_DIR [browser|pc] [valley|town|all] [extra game flags...]
# browser = the Compatibility renderer the web build uses (default); pc = Forward+ on software Vulkan (slow).
# Writes OUT_DIR/<view>.png and OUT_DIR/timing-*.txt. Run from the repo root.
OUT=${1:?out dir}; REND=${2:-browser}; WHICH=${3:-all}; shift; shift; shift
mkdir -p "$OUT"
if [ "$REND" = pc ]; then
  export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
  R="--rendering-method forward_plus --rendering-driver vulkan"; T=3000
else
  R="--rendering-driver opengl3 --rendering-method gl_compatibility"; T=900
fi
run() { timeout $T xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot $R --resolution 1600x900 -- "$@" --shots="$OUT"; }
# name,x,y,z,yaw,pitch,dist,fov  (yaw 0 looks inland from the sea)
VALLEY_CAMS="
--cam=v-from-sea,0,9,20,0,-9,150,46
--cam=v-beach,9,1,60,18,-16,46,50
--cam=v-cliff-foot,52,3,62,40,-7,40,52
--cam=v-terraces,38,13,5,-35,-16,70,46
--cam=v-lane,5,8,22,190,-8,14,60
--cam=v-house-front,9.2,6.6,45,95,-2,11,55
--cam=v-courtyard,-14,11,-7,20,-50,26,46
--cam=v-overview,0,8,6,32,-33,140,44
"
VALLEY_VIEWS=v-from-sea,v-beach,v-cliff-foot,v-terraces,v-lane,v-house-front,v-courtyard,v-overview
TOWN_VIEWS=piazza,market,pier-from-sea,harbour-from-above,breakwater-rocks,quay-wall
if [ "$WHICH" != town ]; then
  run --plots=valley --valley --timing $VALLEY_CAMS --views=${VIEWS:-$VALLEY_VIEWS} "$@" > "$OUT/log-valley.txt" 2>&1
  grep -E '^Plots: rules|^Ground cover' "$OUT/log-valley.txt" > "$OUT/timing-valley.txt"
fi
if [ "$WHICH" != valley ]; then
  run --views=${VIEWS:-$TOWN_VIEWS} "$@" > "$OUT/log-town.txt" 2>&1
fi
grep -E 'SCRIPT ERROR|ERROR: .*gdshader|Parse Error' "$OUT"/log-*.txt | head -20
ls "$OUT" | grep -c png
