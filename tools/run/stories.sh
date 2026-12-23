#!/bin/bash
# The stories of the drawn plots review, played in the real game with the real mouse and keys (godot/tests/qa/stories.gd).
# This is the one command that runs them all. (The game's flag --drawtest starts them too, since C1, v1.347; the old draw test is gone.)
#   tools/run/stories.sh [3,4,5] [extra game flags...]      (run from the repo root; "" = all of them; about ten seconds a story)
#   PC=1 tools/run/stories.sh 3 --storyshots=<dir>          with the PC renderer, for pictures (slow without a graphics card)
# Prints one line a story and "Stories: N of M passed". Fails when one fails, and when the game stops before the end.
W=${1:-}; shift
LOG=${LOG:-/tmp/stories.log}
R="--rendering-driver opengl3 --rendering-method gl_compatibility"
[ -n "$PC" ] && R="--rendering-driver vulkan --rendering-method forward_plus" && [ -f /usr/share/vulkan/icd.d/lvp_icd.json ] && export VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json
timeout ${T:-900} xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot $R --resolution 1600x900 -- \
  --play --plotdraw --askplots --qa=res://tests/qa/stories.gd --stories=$W "$@" > "$LOG" 2>&1
rc=$?
grep -aE "^Story |^Stories: |^  [a-z0-9]|SCRIPT ERROR|Parse Error" "$LOG"
if ! grep -aq "^Stories: " "$LOG"; then echo "Stories: the game stopped before the end (exit $rc), see $LOG"; exit 1; fi
if [ $rc -gt 128 ]; then echo "Stories: the game crashed while closing (exit $rc), see $LOG"; exit 1; fi      # A4: a clean game ends with 0 or 1
grep -aq "^Stories: \([0-9]*\) of \1 passed" "$LOG"
