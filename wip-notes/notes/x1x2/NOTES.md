# X1 and X2: notes
Checkout /home/user/wt/steps, branch wt-steps, base 64dad7f9. Saves late and fresh in xdg-steps. Imported and unpacked (25 Dec 02:20 UTC).
Plan of the work:
- data/door_steps.json (numbers), scripts/door_steps.gd (rules: which kind, rows, flight, what fits), scripts/door_steps_view.gd (drawing: one batch of slabs, one of rail bars, one of
  stone sides per stone, kit pieces for the plain kind), shaders/rail_iron.gdshader; hook in _draw_steps (scripts/field/field_drawing.gd); switches "stairs" and "lowstep" in data/stone_run.json
  (--oldstairs, --oldlowstep). People: scripts/movers_view.gd (their way starts at the door) + PlotField.walk_heights.
- tests/qa/doors.gd lists every door by its height over the lane (--qasave=, or --streets=N made-up hilly streets) and counts clashes; tests/door_steps_test.gd.
Measured so far: late: 52 doors, 41 level, 9 of 5 to 8 cm, 2 of 10 and 14 cm. fresh: 61 doors, 50 level, 7 of 5 to 8 cm, 2 of 13 cm, one 1.2 to 1.7 m on an upper floor.
Commands: x1x2/count.sh NAME flags (tests/qa/doors.gd without a window; --streets=36 --lift --each [--oldstairs --oldlowstep]); x1x2/pics.sh none|gl|pc NAME --street=17 --shots=... --walk=... (tests/qa/door_pictures.gd)
Street 17 (layout "converge") has two real rail stairs of 1.82 and 2.30 m on a wedge house at 2.6,-125.8 and 6.1,-130.5, a plain one 0.72 at 4.6,-117.7, low 0.29 at 1.5,-116.4, 0.14 at 17.3,-115.4.
Old way counted on 36 lifted streets, 587 stairs: 487 clashes (lane's middle 260, cellar doors 121, walls 69, pipes 21, doors 7). First new: 71 of 597.
25 Dec 03:50 UTC. Counts done: 60 natural streets: 117 ways up (104 low, 7 plain, 6 rail), 2 clashes (door 22.5,-123.3 lane's middle; 514.9,-249.8 own house's wall); old way on the same streets 80 ways up, 27 clashes.
late save, old and new in turns, GL: the steps' part of a redraw 29.2 -> 46.3 ms (noisy, 9 to 112), whole redraw 1543 -> 1561 ms, steps cost 10 -> 15 draw calls of 222, 9680 -> 13200 triangles of 327842 (one batch more: slabs). Since then plain stairs use 2 of 3 step shapes (data plain_shapes).
Pictures: run.sh gl|pc NAME v1.txt --qasave=fresh --lifts=... (f1 GL, p1 PC waiting in the queue from 03:35). Houses with a free view in fresh: 519.7/525.6/532.3,100 (face +z), 493.6/499.4/505.2,104 (face -z, lane slopes .07 to .09).
To do: look, mend, final pictures old+new, tests (tests/door_steps_test.gd passes), split commits X1/X2 (soft reset to 64dad7f9), readme.md, two sheets, StructuredOutput.

**From the lead, 25 Dec 05:45 UTC: runs now go to GitHub's machines.** `pl.sh` with vulkan does it by itself (same words, same folders, pictures and log come back at the end, no waiting in line, about 1 minute of setting up);
`$S/far.sh LIMIT LOG cmd...` does it for anything else over two minutes: all rule tests (`LOGS=$S/logs/mine J=4 $S/far.sh 1200 $S/logs/mine.log bash tools/run/tests.sh`), scripted games, stories, the picture check. Several at once are fine.
`HERE=1 $S/pl.sh ...` keeps a small scene here. How it works: the first part of $S/ENV.md. What still waits in line here may be stopped and started again that way.
25 Dec, evening: looks are done (sheets in docs/progress/plots-checks-cliffs made by x1x2/sheet.py out of p2 and p3), fits are remembered between redraws (_fits, _house_things), readme.md written. Waiting: tests (testlogs, tests.out), GL timings (t-late.out, t-street.out). Left: split into two commits (index only), StructuredOutput.
commits: X1 42f9cd0b, X2 4715b957 on 64dad7f9 (4715b957 = the final tree)

## From the lead, 06:22 UTC 25 Dec (for whoever mends next; if nobody does, I bring it in myself)
- Tried on today's code (v1.394): 106 of 106 rule tests, 12 of 12 stories, picture check 0 faults, scripted game the same word as v1.394, late save in real frames 0 script errors.
- **"New game" left three things behind** (tests/qa/new_game.gd): the caches of door_steps_view (`_house_things`, `_grid`, `_steps_of`, `_fits`, `_lanes`) keep the old town. My mend is in $S/me/x12-mend.patch
  (scripts/new_game.gd strip(): `f.door_steps.clear()` + `f.door_steps.forget()`, forget() also empties `_grid`, `_steps_of`, `_lanes`; the loaded numbers and materials are named in KEPT of tests/qa/new_game.gd). Take it with `git apply`.
- The two sheets are 854 and 774 KB: under 500 KB each, please (quality 82, or a little smaller).

## Try 2 (25 Dec, 06:40 to 08:00 UTC): the judge's faults
Done and committed on wt-steps (work commits on top of 4715b957): lane measured over the whole depth (lane_in, deep_of); low step on every floor; DoorSteps.kept (saved, "door_steps" in the save) keeps what a house was given;
people, mules, carts led round steps (DoorSteps.past, view.round_them); upper doors only where steps have room (field_drawing._steps_have_room, plots.json upper_door); doors behind another building get nothing; New game clears it;
trade goods redrawn by the switch; rail less blue in shade (metal, shine, in_shade); doors.gd counts on saves, --stay, --walkers.
Scratch: x1x2/t2 (go.sh NAME script flags; map.gd/map.py = a map of a spot). Pictures p6 (fresh, all sheet views), p7, p8 (street 23 seed 77, rail). Sheets by sheet2.py.
Final (07:40): commit ff8352ff. 104 rule tests, fresh start (same words as before), redraw check late, 12 stories, 0 clashes on 306 natural ways up. Lifted by hand: 51 of 759 still run into something; some walkers cross steps in lanes about 3.4 m wide.

## Judge, round 2 (25 Dec, 08:50 UTC)
Scratch judge2/: loc.sh (own hillside streets, headless), cnt.sh (doors.gd counts), pc.sh / dp.sh (pictures), get.sh RUN NAME (fetch a GitHub run). Own seeds: 2024 natural = 163 ways up, 1 clash (street 45, a 5 cm step into an annex corner); lift seed 9; stay seed 9: 0 of 192 changed.
Judge round 2 verdict (09:12 UTC): PASS, small points only. Redraw old commit against new, 6 turns on GitHub, late: 355.7 against 359.9 ms (+1.2%). 104 tests pass, redraw check 0 faults, switches leave nothing over.
