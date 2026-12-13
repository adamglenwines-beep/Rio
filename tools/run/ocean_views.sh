#!/bin/bash
# The ocean run's fixed views (claude/ocean-run-plan.md): the harbour, a cove, the open sea, a cliff foot and the
# far view, on the island with town A drawn. Same pictures every time.
#   tools/run/ocean_views.sh OUT_DIR [browser|pc] [extra game flags...]     (run from the repo root)
# PC pictures are slow (1 to 3 minutes a view); VIEWS=o-harbour,o-far picks some.
OUT=${1:?out dir}; REND=${2:-browser}; shift; shift
# name,x,y,z,yaw,pitch,dist,fov   (yaw 0 looks north, 90 looks west, -90 looks east)
OCAMS="--cam=o-harbour,74,1,-76,115,-32,48,50 --cam=o-cove,61,0,64,80,-30,58,50 --cam=o-open,150,0,-30,-90,-12,70,50 --cam=o-cliffs,-100,2,-10,-90,-22,60,50 --cam=o-far,10,8,0,42,-9,620,44"
VIEWS=${VIEWS:-o-harbour,o-cove,o-open,o-cliffs,o-far} bash "$(dirname "$0")/island_views.sh" "$OUT" "$REND" $OCAMS "$@"
