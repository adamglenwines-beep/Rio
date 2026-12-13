#!/bin/bash
# Shore job (13 Dec 2026): the coast from far, middle and near, plus the ocean run's cove and far views.
#   tools/run/shore_views.sh OUT_DIR [browser|pc] [extra game flags...]   (run from the repo root)
OUT=${1:?out dir}; REND=${2:-browser}; shift; shift
SCAMS="--cam=s-high,70,0,-20,100,-58,260,44 --cam=s-mid,80,0,-40,100,-42,120,44 --cam=s-low,68,0,66,80,-40,60,48 --cam=s-near,70,0,68,80,-35,16,55 --cam=o-cove,61,0,64,80,-30,58,50 --cam=o-far,10,8,0,42,-9,620,44"
VIEWS=${VIEWS:-s-high,s-mid,s-low,s-near,o-cove,o-far} bash "$(dirname "$0")/island_views.sh" "$OUT" "$REND" $SCAMS "$@"
