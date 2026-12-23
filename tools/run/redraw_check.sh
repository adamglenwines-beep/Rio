#!/bin/bash
# A5: the picture check on a late save, before each release: after each kind of change to the town everything is drawn again and compared, and
# every house is held against what it should be. With no SLOT the scripted game is played first to make one (3 to 6 minutes; C1, v1.347: the way
# Adam plays, so the town is one of drawn plots; OLD=1 makes the town of the old way).
#   tools/run/redraw_check.sh [SLOT]        (run from the repo root; LOG=<file> keeps what it printed)
SLOT=${1:-}
LOG=${LOG:-/tmp/redraw_check.log}
if [ -z "$SLOT" ]; then
  SLOT=redrawcheck
  bash tools/run/fresh_start.sh ${OLD:+--old} "$LOG" --freshquiet --pdsave=$SLOT > /dev/null || echo "The scripted game that makes the save did not pass: $(grep -E "Fresh start: (FAIL|STUCK)" "$LOG" | tail -1)"
  if ! grep -q "saved the town to slot $SLOT" "$LOG"; then echo "Redraw check: FAIL: the scripted game made no save to look at (see $LOG)"; exit 1; fi
fi
W=""; [ -z "$DISPLAY" ] && W="xvfb-run -a -s '-screen 0 1600x900x24'"   # (it needs a window; on a machine without a screen a pretended one)
eval timeout 1500 $W godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- \
  --play --plotdraw --askplots --redrawcheck --qa=res://tests/qa/redraw.gd --qasave="$SLOT" > "$LOG" 2>&1
grep -E "SCRIPT ERROR" -A2 "$LOG" | head -12
grep "Redraw check: " "$LOG"
grep -q "Redraw check: .*: PASS" "$LOG"
