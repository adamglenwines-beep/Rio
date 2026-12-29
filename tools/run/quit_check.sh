#!/bin/bash
# 29 Dec 2026: does the game close when it is closed early, while other processors are still at work for it? Every way out (the window's cross at once, after New game, after opening a saved game, after founding
# a town, in the picture of a save) at several moments after the town has opened. Each has to be gone within MOST seconds (3); one that is not gone after 25 s is stopped and counts as hanging.
#   tools/run/quit_check.sh SLOT ...      (from the repo root; WAYS="cross new load found save", ATS="0.5 3 8 hills squares line", J=2 at a time)
# (BAKE1: the bare hills are read from files in a moment; at "hills" and "line" the game is started with --nohills, so that the sums are caught at work. MORE=--nohills: at every moment)
WAYS=${WAYS:-cross new load found save}; ATS=${ATS:-0.5 3 8 hills squares line}; MOST=${MOST:-3}; J=${J:-2}
D=$(mktemp -d); export D MOST MORE
one() {
  slot=$1; way=$2; at=$3; more=$MORE; case $at in hills|line) more=--nohills;; esac; L=$D/$slot-$way-$at.log; H=$D/home-$slot-$way-$at
  mkdir -p "$H"; base="${XDG_DATA_HOME:-$HOME/.local/share}/godot/app_userdata/Borgo Godot Test"      # (a data folder of its own: several run beside each other)
  mkdir -p "$H/godot/app_userdata/Borgo Godot Test/saves"; cp "$base/saves/$slot.save" "$H/godot/app_userdata/Borgo Godot Test/saves/" 2>/dev/null
  XDG_DATA_HOME=$H setsid ${GODOT:-godot} --headless --path godot -- --play --plotdraw --askplots --seachart --qasave=$slot --qa=res://tests/qa/quit_early.gd --way=$way --at=$at $more > $L 2>&1 &
  P=$!; t0=$(date +%s%3N); said=0
  while kill -0 $P 2>/dev/null; do
    sleep 0.05; now=$(date +%s%3N)
    [ $said = 0 ] && said=$(grep -a "Quit early: closing" $L | grep -o "[0-9]*$" | head -1) && said=${said:-0}
    if [ $said != 0 ] && [ $((now - said)) -gt 25000 ]; then kill -9 -- -$P 2>/dev/null; hang=1; break; fi
    if [ $((now - t0)) -gt 200000 ]; then kill -9 -- -$P 2>/dev/null; echo "FAIL $slot $way $at: did not get as far as closing"; return; fi
  done
  end=$(date +%s%3N); [ $said = 0 ] && said=$(grep -a "Quit early: closing" $L | grep -o "[0-9]*$" | head -1); took=$((end - ${said:-0})); bad=""
  [ -n "$hang" ] && bad="hangs" ; [ -z "$bad" ] && [ $took -gt $((MOST * 1000)) ] && bad="slow"
  grep -aq "SCRIPT ERROR\|Quit early: FAIL" $L && bad="$bad errors: $(grep -a "SCRIPT ERROR\|Quit early: FAIL" $L | head -1)"
  if [ $way = save ]; then
    sv="$H/godot/app_userdata/Borgo Godot Test/saves/quittest.save"     # ("when" is the last thing in a save, then the bracket)
    { [ "$(head -c 1 "$sv")" = "{" ] && [ "$(tail -c 60 "$sv" | tail -n 1)" = "}" ] && tail -c 60 "$sv" | grep -q '^"when": '; } 2>/dev/null || bad="$bad the save is not whole"; fi
  echo "$([ -n "$bad" ] && echo "FAIL ($bad)" || echo pass) $slot $way at $at: gone after $took ms; $(grep -a "at work when it closes" $L | sed 's/.*closes: /at work: /'); $(grep -a "after [0-9]* ms" $L | sed 's/Quit early: //' | head -1)"
  [ -n "$KEEP" ] || rm -rf "$H"
}
export -f one
for s in "$@"; do for w in $WAYS; do for a in $ATS; do echo $s $w $a; done; done; done | xargs -P $J -L 1 bash -c 'one $0 $1 $2' | tee $D/all
echo "Quit check: $(grep -c "^pass" $D/all) passed, $(grep -c "^FAIL" $D/all) failed"
! grep -q "^FAIL" $D/all
