# V3 · Shorter freezes: notes (the lead, 25 Dec 01:00 UTC)
Checkout /home/user/wt/v3, branch wt-v3, base 64dad7f9 (S1's groups + U1). Saves late and fresh are in xdg-v3. The checkout still holds the import of an older version: run an import first
(`$S/room.sh 1200 timeout 900 godot --headless --path godot --import`), then `godot --headless --path godot -s res://../tools/run/unpack_here.gd`.

## Helper 1 (from 01:00 UTC)
- Import runs in the queue: log v3/import.log, then v3/unpack.log ends with "done".
- Added (uncommitted at first): FreezeLog.now()/fine() (small pieces, measured in CPU time of the main thread from /proc/self/schedstat; only for the timing script),
  tests/qa/freezes.gd (every kind of change on the late save, longest frame and what it is made of). Run:
  `$S/room.sh 1800 $S/g.sh 900 $S/v3/f1.log godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/freezes.gd --qasave=late --rounds=3 --eachframe`
- Idea: marks by content for each town (keys), planning + trades + drawing by town; then the longest single steps in pieces.
- NO import needed (two class names added to .godot/global_script_class_cache.cfg by hand). Full runs wait long (this chunk is last in the lead's prio.txt), so:
- **tests/qa/light.gd**: the save in PlotField + GroundCover without the island's picture: 0.45 GB, no seat, 70 s: `$S/v3/l.sh LOG --rounds=2 --eachframe` (SLOT=fresh is the bigger town).
- First numbers (l2.log, slot fresh, 2 towns, 59 houses, CPU ms, longest frame): end of day 430-440; family 71-97; house up a level 172; trade 190; lane 2218-2396 (nearly all = GroundCover.replant); shape ticked 430-530 (late: 1426, plan: rows 832); building 250-350.
- Design: caches keyed by content (pieces by house/lane/town), work ahead in slices, then one short commit; nothing half made is ever seen.
- Baseline table with finer pieces: v3/OLD-fresh.log (commit "finer marks").
- PLAN: (1) scripts/pace.gd: work in slices (await pace.go), (2) `_steps` entries with a "rule" flag: finished at once at a click/key (_input) so nothing half made is seen,
  (3) day's end in parts, never dropped; autosave text in a worker; (4) trades per town kept by signature (= mark per town); (5) drawing pieces kept per house/lane/town, one mesh per town;
  (6) planning: faces/backs kept per house; (7) plants: candidates in slices in a queue that does not hold up the rules. Start word --wholetown = everything drawn whole as before.
- SAME PICTURE AS BEFORE: `lx.sh LOG --rounds=3 --digest` (light.gd with xvfb) prints a word per part after each change; `cmpw.sh LOG late|fresh` compares with the base's words (OLDW-*.w, made from the base's drawing code). boats_node drifts by itself.
- Town = island in both saves (Porto Vecchio isle 0, Cala isle 1, outpost isle 2): marks go by island.
- Code pattern: scripts/pace.gd (`if Pace.over(): if await Pace.gone(): return`), each step builds in locals, commits at its end.


## State 25 Dec ~04:15 UTC (all committed on wt-v3 up to 762f069c or later; nothing half done)
- Built: pace.gd (long steps stop and go on next frame), town_marks.gd (marks per island), planning quick ways (plots.gd), end of a day in parts (field_daily `_day_parts`), autosave written by a worker
  (save_game `save_aside`), drawing begins a frame after the change (`_rest_in`), shape ticked: drawn once (`_zd_drawn_after`), plants of a neighbour island give way (ground_cover `_strays`), New game forgets the marks.
- Tests: tests/pace_test.gd (21 checks), tests/qa/marks.gd (needs window: `QA=marks SLOT=fresh lx.sh LOG`): 1196 checks, 0 failed on fresh; late: only what base does too (a tick's plan is drawn with the next change).
- Tools: `$V/both.sh NAME` words against base; `$V/table.sh` old/new taking turns -> T-*.log; `$V/checks.sh` tests, redraw check, stories, scripted game -> *.out. base overlay `$V/base` (delete at the end).
- Left: read those results, whole-game timing if the queue allows, readme.md, StructuredOutput.

**From the lead, 25 Dec 05:45 UTC: runs now go to GitHub's machines.** `pl.sh` with vulkan does it by itself (same words, same folders, pictures and log come back at the end, no waiting in line, about 1 minute of setting up);
`$S/far.sh LIMIT LOG cmd...` does it for anything else over two minutes: all rule tests (`LOGS=$S/logs/mine J=4 $S/far.sh 1200 $S/logs/mine.log bash tools/run/tests.sh`), scripted games, stories, the picture check. Several at once are fine.
`HERE=1 $S/pl.sh ...` keeps a small scene here. How it works: the first part of $S/ENV.md. What still waits in line here may be stopped and started again that way.

## DONE 25 Dec ~06:35 UTC: everything committed on wt-v3; all checks passed (tests 104/104, redraw PASS, stories 12/12, scripted game same two words as U1's). readme.md is final. Overlay deleted.

## TRY 2 (25 Dec ~08:20 UTC, after the judge): quay and pier stops
Judge: a quay/pier stops 4 times uncut (click 650 = _sync_pier_blocks/SeaLanes; boat_ways().look() 800; a piece of "buildings" 430-650; boats). Cistern with a crowded harbour 720 (Mooring.day_of, 10 directions of A*). Bush on a new lane for a moment.
Plan: freezes.gd gets --only=quay,pier,wall,ramp,crowded; exact caches (SeaLanes paths kept across blocks when no looked-at square changed; a boat's tried ways kept while what they looked at is the same); day_of pauses; boat_ways by boat; quay drawing in pieces; bases awaited; plants under a new lane hidden at once.

## Lead, 25 Dec 08:52 UTC: the machine was restarted and your forerunner (try 2's mender) was cut off. Committed up to a2e99602; uncommitted: tests/qa/marks.gd (harbour cases: quay, pier, breakwater built and taken away; its first run mk1.log was lost). Read git log/diff since a5bb21fe, go on from there: run marks, freezes with --only=quay,pier,wall,ramp,crowded old and new, all checks (farfull.sh), readme, commit, hand in. NOTE for a run under 5 minutes of silence rule: print a line per case.

## Try 2, second mender (from 09:00 UTC)
marks.gd now gives the harbour master the same book when drawing afresh (places hang on where boats lay before). Branch v3-old = base + timing marks + freezes.gd (for BESIDE=). Running: mk2-*.log (marks), tt-*.log (old/new times harbour only).
Then (09:20): trees give way at once, buildings drawn before boats (_boats_aside hides a boat under a new quay), live plan waits for harbour master (_harbour_first). Marks 0 failed. Running: t3-* (full old/new table), farfull 'v3b', pics, mk4.
09:50: _boats_step loops when a boat/route comes meanwhile (Mooring.known). t3-*.log = full table (tab3.py). Running last: rk*, mk5*, farfull v3d. Then readme, hand in.
DONE ~10:15: all green, readme.md final, commit 59b3d7da. v3-old branch removed.
