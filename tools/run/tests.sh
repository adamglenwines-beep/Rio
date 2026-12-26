#!/bin/bash
# Runs every rule test (godot/tests/*_test.gd) and prints one line each. Run from the repo root.
fail=0
for t in godot/tests/*_test.gd; do
  out=$(timeout 300 godot --headless --path godot -s tests/$(basename $t) 2>&1)
  line=$(echo "$out" | grep -iE 'passed|failed|checks' | tail -1)
  echo "$(basename $t): $line"
  echo "$out" | grep -qE 'SCRIPT ERROR|[1-9][0-9]* failed' && { fail=1; echo "$out" | grep -E 'SCRIPT ERROR|FAIL' | head -5; }
done
exit $fail
