# Y10 notes
- Generator: tools/island/make_island4.py + new mountains.py; numbers gorgona_source.json "mountains"; tool mountain_wall.py (tops, saddles, how impassable).
- $S/y10: go.sh = make + numbers + quick look all.png; set.py key=value = change numbers; view.py/plan.py; pics.sh OUT HOURS VIEWS CHECKOUT = game pictures (tests/qa/gorgona_look.gd). oldtree = a git worktree of c39ba5fc for "before" (remove at the end: git worktree remove).
- Bake after a ground change: CLIFF_WORK=$S/y10/clf bash tools/cliffs/bake.sh gorgona (3 min); tools/sea/isle_beds.py, shore_waves.py (check whether anything changes).
- foot_ways.gd: _is_wall: nobody walks up a wall slantwise (old rule looked at single steps only; the lower mountain let zigzags through).
- gorgona_test.gd: _mountains().
- 07:20: BUILT and committed. low.json/built.json/high.json = the three shapes (34, 46, 56 m). Left: look at built/ low/ high/ pictures, results of fresh_new/fresh_old/isle runs (see CHECKS.md).
- Tried and dropped: an even wall with a flat bench above it (looked like a cake); a wall steepest in its middle (lost width); rounded corner between wall and sea cliff at the shore (a way up opened);
  beach flattening over the mountain's ends (same). Seeds 3 to 101 looked at; 19 has the best wall and several tops.

## Sonnet helper (routine), 26 Dec
- Running: farfull y10t1 (y10/t1.out), timing (logs/y10/turns.log, y10/turns.far). Sheet committed; readme.md written; sheet script sheet_final.py.
- DONE 08:10: farfull all passed; timing 3 rounds in logs/y10/turns.log (needs ENVS=QUIET QUIET=1500 for far.sh, else g.sh stops it); sheet committed (d08b004a); oldtree removed; handed in.
