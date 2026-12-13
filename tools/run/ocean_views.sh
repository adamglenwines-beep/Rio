#!/bin/bash
# The ocean run's fixed views (claude/ocean-run-plan.md): the harbour, a cove, the open sea, a cliff foot and the
# far view, on the island with town A drawn. Same pictures every time.
#   tools/run/ocean_views.sh OUT_DIR [browser|pc] [extra game flags...]     (run from the repo root)
# PC pictures are slow (1 to 3 minutes a view); VIEWS=o-harbour,o-far picks some.
OUT=${1:?out dir}; REND=${2:-browser}; shift; shift
# name,x,y,z,yaw,pitch,dist,fov   (yaw 0 looks north, 90 looks west, -90 looks east)
OCAMS="--cam=o-harbour,74,1,-76,115,-32,48,50 --cam=o-cove,61,0,64,80,-30,58,50 --cam=o-open,240,0,-30,-90,-10,80,50 --cam=o-cliffs,-100,2,-10,-90,-22,60,50 --cam=o-far,10,8,0,42,-9,620,44"
VIEWS=${VIEWS:-o-harbour,o-cove,o-open,o-cliffs,o-far} bash "$(dirname "$0")/island_views.sh" "$OUT" "$REND" $OCAMS "$@"
# W2: close-ups of the dock with three gozzi moored in the shallows (--floorshow), in the scripted two-town game.
if [ "${BOATS:-1}" = 1 ]; then
  if [ "$REND" = pc ]; then export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json; R="--rendering-method forward_plus --rendering-driver vulkan"; else R="--rendering-driver opengl3 --rendering-method gl_compatibility"; fi
  timeout 3000 xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot $R --resolution 1600x900 -- --play --playtest --town2 --routes --floorshow --timing --cam=o-dock,86,0,-72,100,-38,34,50 --cam=o-boats,100,0,-76,110,-50,16,50 --views=o-dock,o-boats "$@" --shots="$OUT" > "$OUT/log-boats.txt" 2>&1
  grep -E 'SCRIPT ERROR|ERROR: .*gdshader' "$OUT/log-boats.txt" | head -5
fi
