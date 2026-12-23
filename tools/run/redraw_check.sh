#!/bin/bash
# A5: the picture check on a late save, before each release: after each kind of change to the town everything is drawn again and compared, and
# every house is held against what it should be. With no SLOT the scripted game is played first to make one (3 to 6 minutes).
#   tools/run/redraw_check.sh [SLOT]        (run from the repo root; LOG=<file> keeps what it printed)
SLOT=${1:-}
LOG=${LOG:-/tmp/redraw_check.log}
if [ -z "$SLOT" ]; then
  SLOT=redrawcheck
  timeout 1500 godot --headless --path godot -- --play --freshstart --freshquiet --pdsave=$SLOT > "$LOG" 2>&1
  grep -q "Fresh start: PASS" "$LOG" || echo "The scripted game that makes the save did not pass (see $LOG)"
fi
W=""; [ -z "$DISPLAY" ] && W="xvfb-run -a -s '-screen 0 1600x900x24'"   # (it needs a window; on a machine without a screen a pretended one)
eval timeout 1500 $W godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- \
  --play --plotdraw --askplots --redrawcheck --qa=res://tests/qa/redraw.gd --qasave="$SLOT" > "$LOG" 2>&1
grep -E "SCRIPT ERROR" -A2 "$LOG" | head -12
grep "Redraw check: " "$LOG"
grep -q "Redraw check: .*: PASS" "$LOG"
