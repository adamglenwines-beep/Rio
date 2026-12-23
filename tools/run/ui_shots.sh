#!/bin/bash
# The game screen at three window sizes (island-run-plan.md, "Checking", from U1 on), with the screen check.
#   tools/run/ui_shots.sh OUT_DIR [extra game flags...]     (run from the repo root)
# Each size gets six pictures: the scripted game with one Build group's cards open and a hover panel; the
# slim Build strip as it is while placing (F3); the house pop-up;
# the Roads tool at a new game; the Test tools open. Prints the "UI check" lines (0 faults wanted).
OUT=${1:?out dir}; shift; mkdir -p "$OUT"
for RES in 1280x720 1600x900 1920x1080; do
  run() { timeout 500 xvfb-run -a -s "-screen 0 ${RES}x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution $RES -- "$@" --cam=ui,84,4,-40,72,-34,90,46 --views=ui --ui --uicheck --shots="$OUT/tmp" > "$OUT/log-$RES-$N.txt" 2>&1; mv "$OUT/tmp/ui.png" "$OUT/ui-$RES-$N.png"; grep -E "UI check|SCRIPT ERROR" "$OUT/log-$RES-$N.txt" | cut -c1-220; }
  N=build run --play --playtest --tool=place --group=work --hover=food "$@"
  N=placing run --play --playtest --tool=place "$@"
  N=popup run --play --playtest --tool=use --pick=89,-50 "$@"
  N=start run --play "$@"
  N=test run --play --playtest --testtools "$@"
  N=production run --play --freshstart --freshdays=24 --freshquiet --production=fish,1 "$@"   # P2: the production screen, three weeks into the fresh-start game (C1, v1.347: played the way Adam plays, plots drawn by clicks)
  N=chain run --play --freshstart --freshdays=24 --freshquiet --chain=fish "$@"   # v1.170: the resource chain screen (add --chain=salted_fish to a full fresh-start game for a works' chain)
done
rmdir "$OUT/tmp" 2>/dev/null
ls "$OUT" | grep -c png
