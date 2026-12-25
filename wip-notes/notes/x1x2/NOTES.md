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
