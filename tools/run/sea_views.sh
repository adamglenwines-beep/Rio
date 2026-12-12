#!/bin/bash
# The fixed views of the sea and its islands (claude/weekend-run-plan.md, J1). Same pictures every time.
#   tools/run/sea_views.sh OUT_DIR [extra game flags...]     (run from the repo root; browser renderer)
# "sea" (the whole sea) and "isle-<name>" (each island's opening view) are the game's own views
# (data/sea.json -> overview, data/islands/<name>.json -> start_view); the rest are given here.
OUT=${1:?out dir}; shift
# name,x,y,z,yaw,pitch,dist,fov   (x east, z south; Giannutri's middle is at 520,170 and Palmaria's at 480,-230)
CAMS="
--cam=s-from-capraia,150,6,-40,-78,-9,330,50
--cam=s-giannutri-top,520,0,170,0,-80,330,44
--cam=s-palmaria-top,480,0,-230,0,-80,270,44
--cam=s-giannutri-low,525,4,135,60,-14,150,48
--cam=s-palmaria-low,478,4,-270,170,-14,140,48
"
VIEWS_ALL=sea,isle-capraia,isle-giannutri,isle-palmaria,s-from-capraia,s-giannutri-top,s-palmaria-top,s-giannutri-low,s-palmaria-low
T=${T:-1500} bash tools/run/shot.sh "$OUT" --play --island --timing $CAMS --views=${VIEWS:-$VIEWS_ALL} "$@"
ls "$OUT" | grep -c png
