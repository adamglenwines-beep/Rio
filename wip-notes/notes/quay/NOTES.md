# Notes of the "quay" helper (branch wt-quay, checkout /home/user/wt/quay)

## D3+G6: quays straight or curved, and a little out over the water (23 Dec 2026)

**What it is**
- `quay.gd` line(clicks, bent) makes the edge: a fine polyline ("pts") and the numbers of its corners ("turns"). From corner to corner is one run
  (`stretches`, `runs`). A curved run also carries "bend", "along", "ways", "few"; ask `Quay.spot(run, metres)` for a place, its direction and the way
  to sea, `Quay.beside()` for something long lying along it, `Quay.nearest()` for the way back. Never use run.dir / run.out of a curved run for a place.
- `plan()` sends rays from the edge to the land. An edge that turns 80 degrees or more in all (`closed_from`) gets "bars": its own pieces, which the
  paving may not cross. Drawn out from the shore and back to it: paved one way (`straight_in`), square to the line between its two ends.
- `quay_tool.gd`: clicks, the V key, buttons (`game_ui.gd _quay_row`), preview, building, ways. `look()` keeps what stands near (`_seen`) while one
  quay is drawn; the preview's paving follows the pointer every 90 ms (`curve.look_every`).
- Numbers and words: `data/quay.json`.

**Commands** (S = this folder)
- Rule tests: `$S/rules.sh /home/user/wt/quay quay quay_berth quay_walk ramp ramp_join mooring breakwall piers sea_lanes boat_routes open_ground`
- Real clicks: `$S/gl.sh <checkout> <log> --qa=$S/qa/draw.gd --steps=$S/steps2.json --out=$S/out --qasave=late` (steps2 draws, builds, saves to Slot 1;
  steps3 after loading; steps6 takes all away again; steps7 the picture of the drawing). Real clicks do not work headless.
- Pictures: `$S/pics.sh`, `$S/pics2.sh`; script `$S/qa/shots.gd` (`--old` for v1.339, `--quays=x,z,c;x,z,s;x,z --piers= --houses= --ramps= --view=`).
- Timing: `$S/bt3.sh <rounds>` (redraw, look, build; old and new in turns), `$S/fr.sh <rounds>` (a frame, PC renderer).
- What building costs, part by part: `$S/qa/build2.gd`.

**Traps**
- `git stash` nothing: other helpers share the repository's store. Before pictures come from /home/user/Rio-base.
- `sea_shut_by()` tries walls: use `SeaLanes.kept()` / `put_back()`, or every boat's course is found again (0.5 s).
- A look at the plan puts plots nobody asked for beside the houses and takes them away again, twice in every redraw: a memory keyed on the number of
  houses is thrown away each time. Keep the last few answers (as `PlotField.ramp_joins` and `QuayTool.ways` do now).
- `dock_length()` was asked for before the kit's sizes were read when a save with a pier on a quay was loaded: it now reads them itself.
- The late save has a wood store that stands in 0.6 m of water in front of the houses (102, -6), put there by the scripted game. A quay is kept clear
  of it, and it can hardly be seen.
- The black bands at the foot of houses are only in the quick (OpenGL) renderer.
- Lambdas in GDScript copy the values around them: write results into an array.

## Finishing (23 Dec, 22:00 to 23:00)
- Merged with godot-v1 (v1.352) and wt-map (F1). `_standing` / `_standing_no` (houses that stand) are what quays and ramps look at now; `_joins_quick`, `_joins_kept`
  added to new_game.gd's list; SeaLanes.reset() forgets `_rows` and `_sea` (tests/qa/new_game.gd found it).
- Passed after the merge: all 90 rule tests, stories 1 to 11, tests/qa/quays.gd (45), half_drawn.gd (32), new_game.gd (run it headless).
- Real clicks on the late save: steps9.json (both quays, pier, dockhouse, saved to Slot 1); pictures: slot 1 loaded in the PC renderer, out/m.
- Timing after the merge: bt3m.log.
- Merged with v1.354; redraw check on slot 1 (both quays) passed; pictures d3-*.jpg committed. Chunk finished.

## G1: people walk on the steps that are drawn (23/24 Dec 2026)
- `PlotField.walk_y(p)`: the height to stand at = what is drawn (paving 5 cm over the lane's / piazza's level). Knows a piazza's flights (`pad_stairs`: [foot, foot's height,
  top, way down, how many steps]; `_draw_pad` draws from the same list), a lane's treads (`_on_lane_y`), a quay's (`QuayTool.steps_y`), a stone way's (`RampJoin.tread_y`).
  `walk_steps` says whether the last spot was on steps. What it looks through is gathered once a frame (`_walk_look`; `sync_pads` empties it).
- `PlotField.walk_heights(path, cum)`: {"ys", "treads"}; "treads" has a height every 16 cm where there are steps; `Movers.where` uses it. MoversView and LiveView both ask it.
- Rule test: tests/steps_test.gd. In the game: tests/qa/steps.gd (window, `--qasave=late`; pictures with --out=, --view=yaw,pitch,dist). Probe with more words: qa/steps.gd here,
  `st.sh <checkout> <log> <slot> --long [--raise=4] [--quay=60,-85;78,-85]`; cost: qa/walkcost.gd.
- Finished: merged with v1.357, picture g1-down-the-steps.jpg committed.
- The late save has one piazza flight only (town 0, down to the shore); raising the piazzas gives more. The osteria's tables stand over the top of the raised one.
- Picture renamed g1-piazza-steps.jpg (README v1.358 names it so).

## G2, G3: looked at again after the lead's v1.355 / v1.356 (24 Dec 2026)
- G2: complete, nothing changed. The switch "Pots by rule" is gone; only the clay colour of house pots is left in dressing.gd / .json.
- G3: the well is right at every level, with every kind of well. Two more faults found and mended: `_f2_begin` ("places": what a redraw depends on) did not know a piazza's size
  and outline, so after "Enlarge the piazza" the hill was not cut until the level changed; and a piazza could be lowered to where wave crests come up through it (`above_sea` 1.3
  in levelling.json, `Levelling.clamp_y`).
- Check with the real mouse: tests/qa/piazza_clicks.gd (new game or late save). `nw.sh <checkout> <tag> gl|pc [--out=dir]` runs qa/piazza_clicks.gd (a copy that also runs in v1.339) in a new
  game: 3 to 4 GB, no lock. How high the waves get: qa/waves.gd (headless).
- Known, not mended: a flight of steps only looks at the ground and at quays (`pad_stairs`), so a very long one can come down across another piazza.
- Traps: `mv` a picture folder away BEFORE starting a wait on a file in it; pkill -f with a script's name also hits your own shell.

## G4 and G5: the breakwater (branch wt-quay; G4 = one commit, G5 = one commit on top; quay-backup = the old line of work, may go)
Commands
- `qa/bw.gd` with `bw.sh <checkout> <tag> [--view=name,x,z,yaw,pitch,dist] [--old] [--probe]`: walls by the rules in a new town at Porto Vecchio, pictures in the PC renderer in `out/bw_<tag>/`. Works in v1.339 with `--old`. Takes only the pictures that are not there yet and tries again when killed for memory. `--probe` looks for broken vertices.
- `bwqa.sh`: `tests/qa/breakwater.gd` with the real mouse (49 checks, about half a minute). The same script makes pictures with people, a mule and a cart: `QAS=res://tests/qa/breakwater.gd bw.sh ...`.
- `qa/bway.gd` (headless): ways, routes and cost of many walls. `qa/late_lane.gd`: lanes drawn and taken away after the wall stands.
Traps
- `out/bw_old`, `bw_old2` = v1.339 before; `bw_g4only` = G4 alone; `bw_fig2` = G5 with people.
- `StoneWall._bed_wall` moves its end by tan(half the turn): on a line that folds back (180 degrees) that is endless, and a brown beam shoots over the sea. Lines handed to it must not fold back or have two points on one spot (`BreakwallStone.unfold`).
- On the inner side of a bend a quad's two corners are one point, so its normal must come from the diagonals, or the paving there is not drawn.
- The slope stays level in a bend: the two runs share their inner side there and one height has to do for both.
- After merging a branch with new class names, a copy of the checkout needs `godot --headless --import` once.
- The note after building is soon replaced by the hover text: a check must look for the words on the screen, not in `f.note`.

## Checking D3+G6, G1 to G5 (24 Dec, 05:20 to 07:00); everything in quay/chk/
- Mended (G5, on top of v1.364): a wall could not start within 5 m of a quay's first point (`wall_check` kept the quay's small square clear); `holds()` did not know breakwalls (it was luck
  whether a quay could go); the wall's words said "people can go out" on a quay no lane touches; quay paving could lie over a wall's slope; the wall's side: a quay near it counted as shore, so
  the boulders lay on the harbour side (`wall_side`).
- `fz.sh <script> <log>`: headless on the late save: fuzz.gd (296 odd quays by the rules, all towns), wfuzz.gd (113 walls), shapes.gd (curl, snake, round head, finger; SAVE= for a new town),
  cross.gd (where along a quay a wall may start), side.gd (which side the harbour is). `seq.sh` with STEPS="..." runs the window checks one after another in one place of the queue.
- `bt4.sh`: redraw, building, old and new in turns. `late_in.sh`: frame old/new and pictures of quays in town 1 of the late save.
- Also mended: a click on a quay opened the breakwall whose box reaches over it (`service_under` now asks `_click_on_it`). Finished 07:22: window checks breakwater 56, quays 45, odd 26, steps 14, piazza 63,
  half 32, stories 12, redraw 25, fresh start both ways, 94 rule tests: all passed.
