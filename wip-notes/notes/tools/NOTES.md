# Notes of the "tools" helper (branch wt-tools, checkout /home/user/wt/tools)

## A4 and C2 (first helper, 23 Dec 2026)
Commits: A4 = c793ed4 (the lead merged it in a3f3e28). C2 = 7df05b0 (the workflow), 69341a8 (exit code 137) and the small one after it.

**Tests**
- `tools/run/tests.sh [names]`: 89 tests, about 2 minutes, four at a time, at most 1.7 GB of memory together. `J=2` when others work. `LOGS=<dir>` keeps the logs.
- After a change to tests.sh: `tools/run/tests_check.sh` (under a minute, 19 cases).
- A new test must print "N checks, M failed" (or "N passed, M failed") and quit with 1 when a check failed.
- `sea_lanes_test` is most of the time (80 s of computing: the path search, about 50 ms a course). A faster `SeaLanes.path` would halve the whole run.
- `closing_test` starts the whole game with a small town: 25 s.

**Closing crash**: last section of claude/engine-facts.md. Give a function a name when a static variable or RenderingServer keeps it.
Small projects that show each case: tools/vg/p/t_*.gd (run with `-s`). `RoofTiles.queue` still holds nameless functions while the game runs; main.gd empties it
in `_exit_tree`. That line is a precaution: without it the whole game closed well too, though the small scripts crash.

**The workflow** `.github/workflows/tests.yml`
- The stand-in for GitHub's machine: `tools/emu.sh LABEL COMMIT [WORKFLOW]` plays the file's steps in a clean Ubuntu 24.04 (`tools/clean`, made with debootstrap), result in
  `tools/emu_LABEL.txt`. `STORE=<dir>` is its cache folder (delete it for a run from nothing). `AFTER_CHECKOUT="..."` changes the checkout first (`red_hook.sh`).
- `tools/venv-ci/bin/actionlint` and `check-jsonschema --builtin-schema vendor.github-workflows` check the syntax; `tools/pat/pat` says which pushes run.
- The repo's default branch is `ccr-a64c58df-ktverl`, not main: a "Run workflow" button (workflow_dispatch) would not show, so the file has none.

**Learned**
- `git add` what the import makes (`.uid` files) with new scripts.
- valgrind on the whole game takes 15 minutes and up to 1.9 GB: not while others do PC-renderer runs (it helped to get two of them killed at 14:26 and 14:34).
- A game started by a test (OS.create_process) has its own process group: follow parents, not groups.

## E1 and E4 (second helper, 23 Dec 2026)
**E1** (commits b63a991, 9c8561a and d7638a4, the picture)
- `drop_half_done()` in plot_field.gd is the one list of what is half drawn; `set_tool()` calls it. A new tool drawn in steps (D3, G6: the curved quay) adds its
  points there. `tests/half_drawn_test.gd` finds every variable that ends in `_pts` by itself and fails when one is left over.
- `tests/qa/half_drawn.gd`: the same with the real mouse and keys, 110 s in a window (`--halfonly=pier,quay` for parts). Old version: run it in Rio-base by its full path.
- `m.get_viewport().disable_3d = true` makes a click test 100 times quicker; clicks near the bottom of the screen land on the tool strip, so keep the spots in the upper 650 px.

**E4: nothing to mend.** The house at the south end of Porto Vecchio's shore lane, `89.3,21.5`.
- Walk to the well (66, -66): 140.10 of 140 with "Open ground walking" on, 139.24 off. It walks 106.5 m (105.7 before) and climbs 4.0 m (counted eight times).
- The 0.85 m more is the way round the bread stall and the clothing stall; before, people walked straight through both. Every house on that lane has the same +0.85.
- It is the shortest clear way: worked out afresh from every place on the lane where one could step down, the best is 140.08; brushing past the stalls as close as
  the rules allow at all 139.88. Without the bread stall 139.92, without the clothing stall 139.78.
- The town is kept in `tools/e4/town.var` (read with `FileAccess.get_var()`), so a walk can be looked at in 3 s without the late save: `trace.gd`, `what_if.gd`, `step_off.gd`.
- Seen beside it, not touched: the house card rounds, so that house reads "The fountain is 140 away. The limit is 140." in red (house_facts.gd, `W.reach`,
  `W.reach_short` and the walks; the same in `Households.why_not` and `WaterLine.say`). Showing 141 whenever it is over the limit would put it right.
- Town 1: the wood store at (514.8, 109.8) and the door of house `507.5,103.7` are "walled in" (the store's own pile of goods stands
  right beside it, and a house on the other side), so people there still walk straight through, as before. The game's log says so itself.

## E2 (second helper, 23 Dec 2026): people who carry have it in their hands
**Where it is**
- Who has what: `Movers.carries()` (trips) and `ld.items` in live_view.gd (live fish carriers). Drawing: `scripts/hand_loads.gd` (extends CartLoads), called in the two
  loops of `movers_view._process`. Numbers: `data/hand_loads.json`. Test: `tests/hand_loads_test.gd` (64 checks).
- The people's models are untouched. `kit/people/holds.res` holds, for each hold (front, shoulder, hang), a second place for every corner of the arms; `shaders/people.gdshader`
  reads it by `VERTEX_ID`, only when INSTANCE_CUSTOM.a says 2 or more (2 x hold + how far to the next moment). Chest movement per moment carries arms and load alike.
- After a new `people.res` the corners are numbered differently: run the three lines in tools/kit/people/new/README.md again (seconds). The test says so if it was forgotten.
- A new good without a line in hand_loads.json is a closed crate in both arms.

**Tools left in tools/e2/**
- `hands.sh gl|pc <checkout> <out> args`: the picture script on the late save (`tests/qa/hands.gd`: --spots=file --views= --only= --click --time). Finds its own places; works on old versions.
- `studio.sh studio5.gd people.json <out>`: people with any load in any moment of the walk, plain ground, PC renderer, 2 minutes, little memory. `tint2.gd`: measures the simple shape's
  colours against the real loads (writes the new "far" colours). `bench.gd`, `busy.sh <checkout>`: times of the parts, and of the busiest moment of the late save.

**Learned**
- The late save's busiest moment for people is 482 s into the day (16:43): 44 on trips, 13 live carriers. Most are at the well on Porto Vecchio's piazza.
- Loading the late save with the PC renderer takes 5 minutes when others work, so a picture run of 10 minutes is mostly loading: find the places without pictures first (`--headless`, 50 s).
- A run started with `timeout` inside a foreground command leaves the game behind when the shell is stopped (setsid in g.sh): start long ones with run_in_background.
- Beside it, not touched: goods for a house being made bigger have no walking figure (a plain block, only while that good is shown on the map); people's legs go into the
  piazza steps (that is G1).

## E2, checked by a third helper (24 Dec, 00:00): everything for it in tools/chk/
- Merged godot-v1 (v1.353): 91 rule tests, 11 stories pass. same.sh/cmp.py: people with empty hands are the same picture to the last pixel (old/new). day.gd (headless): a whole day of the late save, 7653 looks, 0 differ.
- noe2/ = the game without E2 (worktree, remove at the end). view.sh = pictures + frame time in the PC renderer (vnew, vold = noe2, vbase = v1.339); click.sh = the click check.
- cards.gd (headless): the card of 3441 live carriers through a day against their hands: 0 differ. busy.sh old/new 3 turns: +0.2 to 0.35 ms a frame of CPU at the busiest moment. Waiting for vbase, vold, vnew pictures and frame times (queue).

## E3: a start made by the lead (24 Dec, 01:15). READ THIS BEFORE YOU BUILD E3
- A counting script that needs no pictures is ready: `$S/tools/e3/boats_meet.gd`. Copy it to `godot/tests/qa/boats_meet.gd` (with its .uid) and keep it in the repo.
  `$S/room.sh 1500 $S/g.sh 400 LOG godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/boats_meet.gd --list` takes 34 s.
  It sets the day's clock moment by moment, calls `_sail_boats`, `_sail_trade_ships`, `_sail_route_boats`, `_sail_voyages`, `_sail_outposts`, and counts every pair of hulls that overlap.
- On v1.358 with the late save it finds **19 meetings a day, 15 boats** (log `$S/tools/e3/m1.log`): 12 between two fishing boats (65 s together, 5.7 m at the deepest),
  4 between two route boats, 3 between a fishing boat and a route boat. No ship, founding boat or outpost boat was at sea in that day of that save: look at those too (Voyages, TradePost on the day the ship calls, Outposts).
  - Fishing boats: all at two places, close to the berths: (134..142, -37..-43) and (553..556, 134..142), when they leave (6.5 to 6.9 h) and when they come home (8.7 to 9.1 h). Neighbours cross each other's way right off the berth.
  - Route boats: 3 with 4 at (98,-107.7), 3 with 2 at (71.7,-102.4), and 4 with 2 and 1 at the berth (535.8,147.2) at 16.2 to 16.3 h.
- H1 (another helper) will soon change WHEN the rowing gozzi leave and come home (each trip its own time, about 1.4 m/s). So do not tune their hours: mend the WAYS (who passes where, a wait before crossing, a bow turned aside),
  which will still hold when the hours change. Route boats, ships, ferries and founding boats keep their hours. No change to the catch or to when a trip counts.
- Count before and after, with the game's own day, and also with the hours shifted a little (for example the gozzi's `gozzo_late` at 0.5 and 1.5 times), so the mend is not only luck at these hours.
- FOUND: from 60 m in the shade the simple shapes are near black, the real loads are not (chk/v3.png): hand_far.gdshader SPECULAR 0.2 and a studio without a sky; mending it (chk/tint3.gd)
- FOUND 2: the bucket's triangles are wound the wrong way (cull_disabled turns the normal round), so the sun lit it from the wrong side and its simple shape was tuned too dark. Mending both; then new far colours from chk/tint3.gd
- all mended and committed, merged v1.359, 93 tests pass; waiting for chk/vnew (new pictures of the well, late save, PC renderer), then sheet e2-before-after.jpg, day.gd once more, report
- E2 all done, reported.
