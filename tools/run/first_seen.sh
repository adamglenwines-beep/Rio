#!/bin/bash
# FIRST1: is there a kind of thing in the game that would hold the picture up the first time it is seen? (scripts/first_draw.gd, data/first_draw.json)
#   tools/run/first_seen.sh [SLOT]      a late save without a window (slot "late"): every tool, one card of each kind, and a day at 10x (about 3 minutes)
#   tools/run/first_seen.sh --new       the scripted new game, his way, 91 days (about 5 minutes; needs xvfb-run or a window)
#   tools/run/first_seen.sh --card SLOT with the PC renderer: counts what the graphics card really prepares, and in which picture (without a graphics card: slow, 10 GB)
# It ends with PASS or FAIL. A line NOT ON THE LIST names a new kind: put the words between ": " and " | /root" into "kinds" of data/first_draw.json.
OUT=${OUT:-/tmp/first_seen.log}; QA="--qa=res://tests/qa/first_seen.gd"
case "$1" in
  --new) if [ -z "$DISPLAY$WAYLAND_DISPLAY" ]; then W=(xvfb-run -a -s "-screen 0 1600x900x24"); else W=(); fi
    timeout ${T:-1700} "${W[@]}" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play $QA --parts=watch --kinds --freshstart > "$OUT" 2>&1;;
  --card) if [ -z "$DISPLAY$WAYLAND_DISPLAY" ]; then W=(xvfb-run -a -s "-screen 0 1280x720x24"); else W=(); fi
    timeout ${T:-3600} "${W[@]}" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 320x180 -- --play --plotdraw --askplots --seachart --firstdraw "--qasave=${2:-late}" $QA --scale=0.3 --parts=tools,cards,tour,chart > "$OUT" 2>&1
    grep -a "First seen: \[\|First seen: sum\|First seen: open" "$OUT" | cut -c1-400; grep -a "SCRIPT ERROR" -A2 "$OUT" | head; exit;;
  *) timeout ${T:-1700} godot --headless --path godot -- --play --plotdraw --askplots --seachart "--qasave=${1:-late}" $QA --parts=tools,cards,play --speed=fastest --days=${DAYS:-1} > "$OUT" 2>&1;;
esac
grep -a "SCRIPT ERROR" -A3 "$OUT" | head -12
grep -a "NOT ON THE LIST\|no longer in the game\|First seen: PASS\|First seen: FAIL" "$OUT"
grep -aq "First seen: PASS" "$OUT" && ! grep -aq "SCRIPT ERROR" "$OUT"
