#!/bin/bash
# K1: the fresh-start game, the yardstick of the depth run (data/fresh_start.json): a new game played by
# script with nothing added by hand. Prints what was reached, the coin curve and PASS or FAIL.
#   tools/run/fresh_start.sh [OUT_LOG]           (run from the repo root; three to six minutes)
#   tools/run/fresh_start.sh --old [OUT_LOG]     the old way, now and then: plots suggested along every road, approved with the brush; no window
#   Any other flag goes to the game: --freshdays=30, --freshquiet, --freshsay (a line about every shape drawn), --pdsave=<slot> (keeps the
#   town as a save, for tools/run/redraw_check.sh <slot> or the game's flag --playtimes=<slot>).
# C1 (v1.354): it plays the way Adam plays: every plot is drawn with the Plots tool, ticked, and approved with the hammer, by real clicks and
# keys. Clicks need a window. With xvfb-run it is a pretended one; else a real one opens (black: the 3D picture is off, which makes it quick):
# leave the mouse alone while it plays. When the Plots tool does not do what it must, it says FAIL, at which step and why.
OUT=/tmp/fresh_start.log; OLD=; MORE=()
for a in "$@"; do case "$a" in --old) OLD=1;; --*) MORE+=("$a");; *) OUT=$a;; esac; done
if [ -n "$OLD" ]; then
  timeout ${T:-1200} godot --headless --path godot -- --play --freshstart --freshold "${MORE[@]}" > "$OUT" 2>&1; rc=$?
else
  W=()
  if command -v xvfb-run > /dev/null; then W=(xvfb-run -a -s "-screen 0 1600x900x24")
  elif [ "$(uname -s)" = Linux ] && [ -z "$DISPLAY$WAYLAND_DISPLAY" ]; then echo "Fresh start: there is no screen here to click on: install xvfb, or play the old way with --old"; exit 2; fi
  timeout ${T:-1200} "${W[@]}" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- \
    --play --freshstart "${MORE[@]}" > "$OUT" 2>&1; rc=$?
fi
grep -E "SCRIPT ERROR" -A3 "$OUT" | head -12
grep "Fresh start: " "$OUT" | sed -n '/---- report ----/,$p'
if ! grep -qE "Fresh start: (PASS|FAIL)" "$OUT"; then echo "Fresh start: FAIL: the game stopped before the end (exit $rc: 124 = out of time, over 128 = a crash), see $OUT"; exit 1; fi
if [ $rc -gt 1 ]; then echo "Fresh start: the game did not close as it should (exit $rc: 124 = out of time, over 128 = a crash)"; exit 1; fi   # A4
[ $rc = 0 ] && grep -q "Fresh start: PASS" "$OUT"
