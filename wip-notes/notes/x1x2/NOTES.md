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
