#!/bin/bash
# Close-up water (13 Dec 2026): shallow pebbles and the bank by the Shellfish beds south of town A, very close.
#   tools/run/close_views.sh OUT_DIR [browser|pc] [extra game flags...]   (run from the repo root)
OUT=${1:?out dir}; REND=${2:-browser}; shift; shift
CCAMS="--cam=c-edge,69,0,67,80,-38,7,55 --cam=c-pebbles,66,0,66,80,-55,3.5,55 --cam=c-bank,71,0,69,60,-22,9,55 --cam=s-near,70,0,68,80,-35,16,55"
VIEWS=${VIEWS:-c-edge,c-pebbles,c-bank,s-near} bash "$(dirname "$0")/island_views.sh" "$OUT" "$REND" $CCAMS "$@"
