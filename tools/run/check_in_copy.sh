#!/bin/bash
# The whole check batch (rule tests, the ten island views, the UI pictures at three sizes) run on
# one commit in a SECOND checkout, so work can go on in the main one while it runs (the batch
# takes 30 to 60 minutes with software drawing, and editing scripts under it spoils the pictures).
# NO_VIEWS=1 leaves the island views out (for chunks that change no drawing).
#   tools/run/check_in_copy.sh COMMIT OUT_DIR        (run from the repo root; COPY=/path to move the copy)
COPY=${COPY:-/home/user/Rio-check}; C=${1:?commit}; OUT=${2:?out dir}; mkdir -p "$OUT"
if [ ! -d "$COPY" ]; then
  git worktree add -q --detach "$COPY" "$C" && cp -r godot/.godot "$COPY/godot/"
fi
cd "$COPY" && git checkout -q --detach "$C" || exit 1
timeout 1200 godot --headless --path godot --import > "$OUT/import.log" 2>&1
bash tools/run/tests.sh > "$OUT/tests.txt" 2>&1; echo "tests exit $?" >> "$OUT/tests.txt"
[ -n "$NO_VIEWS" ] || bash tools/run/island_views.sh "$OUT/views" browser > "$OUT/views.txt" 2>&1
bash tools/run/fresh_start.sh "$OUT/fresh_start.log" > "$OUT/fresh_start.txt" 2>&1; echo "fresh start exit $?" >> "$OUT/fresh_start.txt"   # K1: the yardstick (C1, v1.347: played the way Adam plays)
bash tools/run/fresh_start.sh --old "$OUT/fresh_start_old.log" > "$OUT/fresh_start_old.txt" 2>&1; echo "fresh start, the old way, exit $?" >> "$OUT/fresh_start_old.txt"
bash tools/run/ui_shots.sh "$OUT/ui" > "$OUT/ui.txt" 2>&1
[ -x tools/run/dock_shots.sh ] && bash tools/run/dock_shots.sh "$OUT/dock" >> "$OUT/ui.txt" 2>&1   # K3
echo "check done: $(git log --oneline -1)" > "$OUT/done.txt"
