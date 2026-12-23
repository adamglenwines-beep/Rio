#!/bin/bash
# K1: the fresh-start game, the yardstick of the depth run (data/fresh_start.json): a new game played by
# script with nothing added by hand. Prints what was reached, the coin curve and PASS or FAIL.
#   tools/run/fresh_start.sh [OUT_LOG]        (run from the repo root; about a minute and a half)
OUT=${1:-/tmp/fresh_start.log}
timeout 1200 godot --headless --path godot -- --play --freshstart > "$OUT" 2>&1; rc=$?
grep -E "SCRIPT ERROR" -A3 "$OUT" | head -12
grep "Fresh start: " "$OUT" | sed -n '/---- report ----/,$p'
if [ $rc != 0 ]; then echo "Fresh start: the game did not close as it should (exit $rc: 124 = out of time, over 128 = a crash)"; exit 1; fi   # A4
grep -q "Fresh start: PASS" "$OUT"
