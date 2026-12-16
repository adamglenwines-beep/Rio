# Plot drawing run: the plan and checklist (Adam, 16 Dec 2026)

This file is the whole brief for the next Claude Code run. Every session reads it, does the next unticked chunk, ticks it
off here, and carries straight on until every box is ticked or marked. Adam is asleep while it runs: do not ask him
anything and do not wait for a yes. Details marked "Claude's pick" are ones he has not checked; list them in the handoff.

Live when this was written: v1.230 · Trees. Fetch first and build on the newest `godot-v1`.

## What Adam wants
Draw house plots by hand, as in Manor Lords, but with as many points as he likes. He tried it in a clickable mockup and
wants that in the game. **If he does not like it, it must be easy to go back** (see "Going back").

**The mockup is the target for how it feels:** `docs/mockups/plot-drawing/index.html`. Open it in a browser and use it
before writing any code. Its "Capraia coast" button shows real island ground. Pictures are beside it.
`tests.txt` has its browser tests, and `game-planner-run.txt` says how to run the game's planner by itself.

**Copy the mockup's feel, not its house placing.** The game keeps its own planner (`godot/scripts/plots.gd`): its sizes,
rows, shared walls, slope rules, wedge houses and fillers. Adam calls the houses round the Cala del Ceppo piazza
"beautiful, almost perfect". The mockup's placing is simpler and leaves gaps. Do not port it.

## Rules for the run
- As in `claude/live-goods-plan.md`, "Rules for the run" and "Running unattended" (three real tries, time limits on every
  command, push side branches hourly, nothing half done on `godot-v1` or `main`, never force-push). Its chunks are
  finished; do not redo them. Setup, checking and publishing are in `claude/run-plan.md`.
- Read `CLAUDE.md`, `DESIGN.md`, `godot/README.md`, `claude/engine-facts.md` and the newest handoff first.
- **Read this file again after every chunk.** Adam may add to it.
- Side branches: `run/draw-D1` and so on. Each chunk is its own published version. (Not M1, M2, SEA1 and SEA2:
  they publish nothing but a report.)
- Rules apart from mouse and drawing: a new rules file (such as `plot_draw.gd`) with numbers and words in
  `godot/data/plot_draw.json`. Input and drawing go where the other plot tools have theirs (`plot_field.gd`, `game_ui.gd`).
- Old saves do not matter. Saving and loading within the new version must work.

## Going back
- **One switch**, "Draw plots: on / off", in Test tools, with `"on"` in `plot_draw.json` and a flag `--noplotdraw`.
  It stays **off** until D5.
- Off = the game exactly as v1.230: Suggest plots and Change plots work as they do now. Do not remove or change them.
- With it on, the new tool is the main plot button, Suggest plots is hidden, and no plots appear by themselves. Change
  plots stays (Claude's pick).
- Houses already built or approved stay where they are when it is switched either way. Zones not yet approved are dropped
  when it is switched off (Claude's pick).
- Put a git tag `before-plot-drawing` on the last commit before D1 and push it. Name it in the handoff.

## What is there to build on (read from the code at v1.230)
- `Plots.generate()` plans strips along every lane (`_strip`), and round piazzas (`_front_strips`) from outlines in
  `fronts`. `want_line` skips whole lanes. `_fits` is where a plot is refused.
- `Suggest` and `asked_only` (v1.220) keep only the suggestions that were asked for. They filter houses **after**
  planning, and do not filter `plots.wedges`, so paving is still drawn where the houses are hidden. Do not copy that fault.
- `PlotEdit` (v1.204) has hand-made plots, limits, clash checks, `recut_plan` (More and Fewer) and undo.
- `Play.fixed` stores approved and built plots. The planner goes round them (`_put_fixed`). `replan_plots()` plans again
  without redrawing the town: use it, not a whole `refresh`.
- `_route_round` (`plot_field.gd`) and `LaneRoute` already bend a new lane round approved and built plots.
- **In this game the hammer means "approve".** Families then come and build, as now. It does not make a house at once.

## The order
D1 drawing a zone. D2 houses in the zone. D3 the tools after the tick. D4 houses with no road yet. D5 test, switch on.
Then anything Adam has added under "Also in this run".

---

- [x] v1.231 **D1 · Draw a zone** (switch off)
  - A plot button picks the tool up. Until then, clicking the map does nothing new. Click points on the ground, as many as
    he likes; a tick (or Enter, or a click on the first point) finishes. At least three points.
  - Points **snap** to lane edges, piazza edges and house corners, corners first. Two points on the same lane edge follow its
    curve. **X** switches snapping off and on, even mid-shape (S moves the camera). Adam says the mockup's snapping feels
    good: take its distances, which are in screen points as well as metres, so it feels the same at every zoom.
  - The outline goes **round** built houses, planned houses, lanes, piazzas and placed buildings. The tick cuts the shape to the free
    ground for good, so nothing is left reaching under a house. Cut in two, it becomes two zones.
  - Over a dot or a line the pointer is a hand. Pulling a dot moves it; pulling a line adds a dot.
  - Right-click takes back the last point. With one point or none it puts the tool away. A right-button drag still moves the
    camera as now. Esc drops the drawing. Undo (Ctrl+Z) and redo (Ctrl+Y) cover every step, in D2 to D4 too.
  - **No houses while drawing**, only the outline and lightly tinted ground. The outline lies on the ground on slopes and
    must not sink into terraces.
  - *Done when* real clicks in a test draw a five-point zone along a bend, snap on and off, pull a line into a new dot, go
    round a house, undo and redo; and pictures show it on flat ground and on a slope, from a normal height and high up.

- [x] v1.232 **D2 · Houses appear after the tick** (switch off)
  - The **game's planner** fills the zone. A zone is a limit on where plots may go, handed to the planner before it plans
    (in `_fits` or beside it), so that a row starts and ends inside the zone. Do not plan the whole lane and then hide houses.
  - Every present rule holds: water line, steepness, sizes, shared walls, depth between lanes, nothing on piazzas or placed
    buildings, built and approved plots never moved. Houses along the shore may still have a corner in the sea, as now: Adam
    likes it. (The mockup stops at the shore; the game should not.)
  - Houses face the lane or piazza edge along the zone. At a corner they face **both** roads.
  - Planned houses show as plain plots with their front marked. **No stripes** and no line down the middle of a roof.
  - Pave nothing for a planned house that is not shown.
  - Round a piazza, do what the planner does now. **Do not build a new rule for houses wrapping round piazza corners**: that
    is on hold while the piazza itself is being decided.
  - If nothing fits, say why in plain words: too steep, too far from water, no room.
  - Several zones can be planned at once, and a zone beside another goes round its planned houses.
  - *Done when* a test draws one zone round the whole side of a lane and gets the same houses as Suggest plots gives there at
    v1.230 (list any that differ and why); houses on a bend, a slope and a piazza edge stay inside their zones; and pictures
    put Suggest plots and the drawn zone side by side.

- [x] v1.233 **D3 · The buttons after the tick** (switch off)
  - Round buttons beside the zone, not on top of it: a big hammer and a big bin for **all** planned houses in every zone, plus and
    minus (one house more or fewer in this zone, reusing the `recut_plan` limits), and rotate (the next side to face).
  - Each planned house has a small hammer with a small bin under it. The bin returns the land as if no plot had been there,
    so it can be drawn on again. It is not "bare ground" as in Change plots.
  - Once one house in a zone is approved or deleted by itself, the rest of that zone is **locked** as it stands.
  - Dragging a corner or line of a ticked zone must **not** turn or shuffle its houses. Only a house that no longer fits changes.
  - Clicking an older zone picks it up again. The buttons stay a fixed size on the screen, and small ones hide when zoomed far out
    (Claude's pick).
  - Zones and their planned houses are saved and load the same.
  - *Done when* a test by real clicks uses every button in two zones, undoes back to the start, and saves and loads in the middle.

- [x] v1.234 **D4 · Plan houses first, then draw the road** (switch off)
  - A zone may lie away from any road. Its houses face one side of the zone (rotate changes it), with the front marked in
    another colour until a road reaches it. The planner can treat that side as a front line, as it does a piazza edge.
  - The hammer **skips** a house until a road or piazza is within reach of its front, and the game says how many it skipped and
    why. It must never be possible to approve a house that nobody can walk to.
  - A new road **bends round planned houses**, as it does round approved ones today. Adam decided this on 16 Dec; it replaces
    the older rule that only approved and built houses count. Update `DESIGN.md`.
  - When a road arrives, the planned houses stay where they are. One whose back now faces the road turns its door to it.
  - *Done when* a test plans a zone with no road, finds the hammer skips it, draws a road past it that bends round the
    houses, approves them, and families can reach them.

- [x] v1.235 **D5 · Test it and switch it on** (on)
  - Run all the existing tests with the switch off (the same as before) and on. Scripted games that need plots along every road
    keep the old setting.
  - Play the three-town scripted game and measure, off and on: the time for the tick, one press of plus, and finishing a road.
    Cloud numbers, so say so. Aim: the tick answers within half a second there.
  - Look at your own pictures beside the mockup's and answer yes or no in `PROGRESS.md` for each point in D1 to D4.
  - Turn the switch **on** only if all that passes. Otherwise leave it off, publish, and say plainly what is wrong.

---

## Also in this run (Adam may add to this)
Do what is written here after D5, in the order given, unless it says otherwise.

### New trees (Adam, 16 Dec, 11 pm)
Adam gave a picture of five trees: `docs/reference/trees-lemon-palm-oleander.png`. Top row is a 3/4 raised view, bottom row
a side view at the same scale. The **stone pine and olive in it are the ones already in the game** (the labels, 10,127 and
12,445 triangles, are exactly the totals in `godot/data/kit_trees.json`). **Do not remake them.** Three are new: the **lemon
tree** (Citrus limon, 4,180 triangles in the picture), the **Riviera date palm** (Phoenix canariensis, 5,840) and the
**oleander** (Nerium oleander, 5,210). Adam wants them built first and stored, and added to the game as a separate step.

- [x] (files only, no version) **T1 · Build the lemon, date palm and oleander, and keep them out of the game**
  - Make them the way the five were made: Blender, same method and files as `tools/kit/props/TREES.md` (`trees_tex.py`,
    `trees.py`). Add the three in a new script beside them, or to the same ones, but the five existing trees must come out
    **unchanged**. Same layout: `Trunk`, `Leaves`, `LeavesFar` in each `.gltf`, metres, pivot bottom centre, bark from the
    CC0 photos where it suits (the palm needs its own trunk look: the crosshatch of old leaf bases, as in the picture).
  - Copy the picture's look: lemon is round and dense with yellow fruit in the leaves; date palm is a thick trunk with a big
    crown of long arching fronds; oleander is a many-stemmed bush with pink flower clusters. Compare with the picture each round.
  - Aim at or under the picture's triangle counts (Claude's pick: the olive and pine were heavy; lighter is better). Say the real
    counts. Sizes in metres are Claude's pick from the real trees; put the three beside the five at the same scale in a picture
    and check the proportions against the picture's row.
  - **Where they go:** `godot/kit/props/trees_new/`, listed in `godot/data/kit_trees_new.json`. **Not** in `kit_trees.json`,
    and nothing in the game loads them. The export takes every file in the project, so check the download size and say how
    much these add (Adam already accepted that for earlier packs).
  - Up to three fix rounds per tree, looking at a picture each time. List what is still weak in `TREES.md`, plainly.
  - Put the files on `godot-v1` as new files only, with no change to game code, and say so in `PROGRESS.md`.
  - *Done when* a contact sheet shows the three in both views like the reference, with the existing five beside them at the same
    scale; each imports in Godot with no errors; the counts, sizes and weak points are in `TREES.md`; and the game's own pictures
    are the same as before.

- [x] v1.236 **T2 · Put the three new trees in the game** (walled pockets and lane edges not done; see PROGRESS)
  - Read `godot/scripts/island_trees.gd` and `godot/data/trees.json` and add the three the same way the five are placed. Keep
    the five as they are. Use the same switch or setting as the five, if they have one.
  - Where they grow (Claude's picks, all in data so Adam can change them): **lemon** on sunny terraces and in sheltered, walled
    pockets near villages; if lemon terraces still show placeholder trees (a brown stick with a green blob), swap in the new lemon.
    **Date palm** rare, near harbour fronts and piazza edges, never along lanes. **Oleander** along walls, lane edges and sunny slopes.
  - Speed matters (Adam's game already hangs): Godot makes reduced versions of imported meshes by itself (`claude/engine-facts.md`).
    Do not add anything that is not needed. Measure the three-town game with and without the new trees and give the numbers, as
    cloud numbers. If the new trees cost more than about a tenth of the frame time (Claude's pick), thin them or plant fewer, and say so.
  - *Done when* pictures from the fixed views show the new trees in place beside the five, the tests pass, and a save and load
    in the new version is right.

### Shade under the roof edges (Adam, 16 Dec, 11:45 pm)
Do this after T2 and before M1. **This one goes in the real game.** Adam was sent the idea by another chat and asked for it if it was good and easy.

- [x] v1.237 **E1 · A dark band on the walls under the roof** (gables on kit houses only; see PROGRESS)
  - **What is there now** (`godot/shaders/plaster.gdshader`): both looks already darken the top 1.1 m of the wall, by 26% at most, in plain
    grey. It hardly shows, for three reasons. It is weak and wide. It goes on before the bare brick and stone, so brick patches and level 1
    stone houses get none. And it goes by height only, so on a gable end it is a level line, not a slope along the roof.
  - **Eaves:** make it two parts: a narrow dark line close under the roof (about 0.15 to 0.25 m), then a softer fade to about 0.6 to 0.9 m
    (Claude's picks). Put it on **after** brick, stone and stains, once, for every kind of wall. Multiply by a warm dark brown, not grey or blue:
    the shade in this game already reads purple. Replace the old band; do not add a second one on top.
  - **Gables:** the band should follow the slope of the roof. `kit_house.gd` builds those walls in `roof_polygon` ("gables: carry each wall
    without an eave up"), and `house.gd` has its own. The wall needs to know how far it is below the roof there, for example carried in the
    mesh's points. If that takes more than three tries, finish the eaves, leave the gables and say so.
  - Where the sun already casts the roof's real shadow on a wall, the two together must not go black. Party walls with no roof edge
    over them, yard walls, church and harbour buildings that share the shader must not get a band in the wrong place.
  - Numbers in data with the other wall stains (`godot/data/kit.json`), with a switch in Test tools, "Roof edge shade: on / off", on. Off = as before.
  - *Done when* before and after pictures show level 1, 2 and 3 houses round Cala del Ceppo's piazza, sunny and shaded sides, a gable end, close up
    and from about 170 m, at 10 am and late in the day; the roof edge reads more clearly and the walls don't look dirty; tests pass.
  - M1 then uses it too, so that the mockup has it.

### Graphics mockup at Cala del Ceppo, with a report to download (Adam, 16 Dec, 11:30 pm)
Do this after E1 and before the Speed chunks (F1 to F4). **It is a mockup. It changes nothing in Adam's game:** no new version, no publishing of the game, no test
patches on `godot-v1` or `main`. Only the report files go on `godot-v1`.

Adam wants to see the useful suggestions from tonight's chat and two outside reviews in real pictures from the game, in one report he
can download. Read `claude/cala-look-handoff-2026-12-16.md` first. The work starts from two test branches:
`test/cala-town` (the town as the game looks now) and `test/cala-look` (the changes tried so far). `tools/look_test/README.md` there
says how to run them. Work on a new branch, `test/cala-look-2`, made from `test/cala-look`. Merge nothing back.
Targets: `docs/reference/cala-target-look.jpg` (the look) and `docs/reference/cala-harbour-places-idea.jpg` (the harbour idea: "not
EXACTLY what I was thinking, but inspo"). Both are on the test branches.

- [x] (test/cala-look-2) **M1 · Make the mockup** (item 8 harbour places not built; item 7 partly; see the report). Take these in order. Picture each one by itself against the step before. Up to three tries each, then move on.
  1. **Keep what worked:** darker ground, no haze, neutral shade, browner uneven roofs, more bushes, shore rocks, foam, greener sea.
     Fix what it got wrong: weeds also grow on the lanes (they share the piazza's floor shader); the line between shallow and
     deep sea is too sharp.
  2. **Level 1 stone walls** (`plaster.gdshader`, `_house_wall_mat`). Today every bare stone house uses one picture, `stone_wall_c`,
     with no bumps and one roughness. Use `stone_wall_n.jpg`, which is already in the game; add roughness that varies; give bare stone
     the foot dirt, eave shade and sill streaks that plaster has; shift stone colour and size a little from house to house.
  3. **Three or four stone types**, each still taking the island's own stone colour (`Origins.tint`). CC0 textures only, with licences noted.
     Adam parked stone changes in the game and prefers the country cottage's wall stone, so make that one of them. This is for him to look at only.
  4. **A light bump on plaster** for level 2 houses.
  5. **Ambient occlusion on sunlit corners:** `ssao_light_affect` is 0 in the normal light. Try about 0.1 to 0.3.
  6. **Doors and arches onto the piazza.** The houses show none there. Find out why and say so. Show a mockup of it if it is simple.
  7. **Small things from the target:** barrels, a bench, climbing plants, better bushes than round blobs. Use pieces the game has first.
  8. **Fixed harbour places.** One piazza model with three places in its sea wall: slipway, dock stairs, and a walkway along the wall.
     Each has an "empty" piece (plain wall and rocks) and a "built" piece (for example a ramp cut into the wall). Show four pictures: none
     built, slipway only, stairs and dock only, all three. Away from the wall, piers are still drawn freely.
  - **Leave out, and say why in the report:** contact shadows on the sun (Godot 4.7 has no such setting), stronger sun (the picture is
    already too bright), and simply turning on "Full" lighting (it came out paler and hazier in a test). Filmic tone, SSAO, colour
    grading and 4096 soft shadows are already on.
  - *Done when* each item above has a before and after from the same camera, or a plain note saying why not.

- [x] **M2 · The report** (docs/reports/cala-graphics-report.pdf). One PDF, `docs/reports/cala-graphics-report.pdf`, under 20 MB, on `godot-v1`, with its pictures beside it.
  - Plain everyday words in short sentences. Adam is not a developer. Big pictures, each labelled.
  - First page: the target, the game now and the best result, side by side, with an honest guess at how close it is.
  - Then one page for each item: before, after, what changed, worth doing or not, and how big the job is in the real game.
  - Pictures at about 170 m, 80 m and close up, at 10 am and late in the day. Level 1 and level 2 houses.
  - Cost: triangles and frame time, before and after, as cloud numbers (say so). Adam's game already hangs, so say which items are heavy.
  - Last page: the order you would do them in, and tick-box questions for Adam.
  - Open the PDF and look at every page before finishing. Give Adam this link in the handoff:
    `https://github.com/adamglenwines-beep/Rio/raw/godot-v1/docs/reports/cala-graphics-report.pdf`
  - *Done when* the link downloads the PDF, and `git diff` shows no game file changed on `godot-v1` by M1 or M2.

### Speed: the game freezes (Adam, 17 Dec, 7 am)
Do these after M2 and before the sea test (SEA1 and SEA2), in this order. **These go in the real game**, each as its own version. Adam has now approved speed fixes;
this replaces the old line "no speed fixes from `claude/speed-review.md`".

**What was found on Adam's PC** (17 Dec, a save at day 905 with 100 families). Every change runs the whole of `refresh()` in `plot_field.gd`:

| Action | Freeze |
|---|---|
| An ordinary end of day (one rebuild) | 9.3 s |
| Finishing a road | 20 s, 8 s of it planning plots |
| Changing one house's function | 15.5 s (8.2 s with `refresh(false)`) |
| Approving a plot with a family waiting | 12 s |
| Placing a building | 10 s |

Parts of one rebuild: the families' day 2.3 s, ground plants 1.4, buildings 1.3, settling families 0.9, uphill map 0.9, yards 0.8.
In his real freeze logs about 600 nights had a freeze and only 5 had two rebuilds, so "one redraw a night" (A in the old review) is
not worth a chunk. Drawing the picture is under 2% of the frozen time.

**For all of these**
- The game must play the same. Same coin, stock, families, levels and goods after 30 scripted days, before and after. The only
  allowed difference is speed.
- Time before and after with the same script and the same machine. They are cloud numbers, so say so.
- If `docs/progress/pc-speed/report.md` is on `godot-v1` or on branch `pc-speed`, read it before F2 (and again before F3). It is
  measurements from Adam's own PC, following `claude/pc-speed-test-brief.md`. **Its numbers outrank the ones here**, and may change
  the order of F2 to F4. If it is not there, carry on without it and say so.

- [x] v1.238 **F1 · Quick fixes**
  - `choose_function()` and `end_stroke()` (the function brush) call `refresh()`, which plans every plot again. Use `refresh(false)`.
    Planning never looks at functions. Check that nothing else they need hangs on `_replanned`.
  - **Approve brush** (`_paint`): with a family waiting, every new plot the drag catches rebuilds the town. Mark the plots during the
    drag (the cheap branch that is there now), and rebuild once when the mouse is let go, as `end_stroke` does. A single click still
    works at once. Cover letting go outside the window and changing tool in the middle of a drag.
  - **Families' needs worked out twice**: `Households.step()` calls `evaluate(town)`, moves houses up, then always calls `evaluate(town)`
    again. If nobody moved up, return the first answer. Prove with a test that the two are the same in that case.
  - `finish_path()` with fewer than two points still runs a whole `refresh()`. It should only clear the drawing.
  - **The test towns share Adam's save folder**, because they have the same project name, and one wrote over his autosave. On
    `test/cala-town`, `test/cala-look` and `test/cala-look-2`, change `config/name` in `godot/project.godot` to "Borgo Test Town". Leave
    the real game's name alone.
  - **A timing flag**, `--speedtest=<slot>`: loads that save, then times one ordinary end of day (clock set just short of rent day,
    one normal step; not a whole day at once, which makes families arrive together and gives three rebuilds), a function change,
    approving a plot with and without a family waiting, placing a building, and finishing a road. Prints a table with the parts, and
    never writes to any save slot. Every chunk below reports this table, and Adam's PC can run it.
  - *Done when* each has a test, the 30-day game is the same, and the table is in `PROGRESS.md`.

- [x] v1.239 **F2 · Draw only what changed**
  - The biggest win. Today an ordinary day redraws everything, and about two thirds of a rebuild is drawing.
  - **Each drawing step decides for itself.** It keeps a short record of everything it was last drawn from, and skips itself when that
    is the same. No single "did anything change today?" test: one miss there would leave the whole town stale.
  - In this order, checking each before the next: ground plants and worn earth (`cover.rebuild`, and the other things hung on
    `after_refresh`), the uphill map (`_uphill`, with `_burial` and `_cut_pads`), yards (`_draw_yards`), buildings (`_draw_boats`,
    `_draw_works`, `services_changed`), then town life, lanes and steps if they still cost much.
  - About `_uphill`: it also fills `yards`, `buried` and `doors` on the houses, which later steps read. Those must still be there when it
    skips. `plots.houses` is a fresh copy at each rebuild, so keep them by house id. The slow part, `_cut_pads`, only visits ground
    round levelled spots (piazzas and the like), and those rarely change.
  - The families' day and settling families **always** run. Only drawing may be skipped.
  - Then, if plants, yards or the uphill map still cost much when one house changes, redo only the ground near the change.
  - **Count the quiet days**: over 100 scripted days, how many had each step skipped. Report it.
  - **A check for stale pictures**: a flag `--redrawcheck` that, after each rebuild, does it again with nothing skipped and compares.
    Run it through a scripted game with building, upgrades, functions, lanes added and deleted, piazzas, cottages, outposts, a
    second town, and a save and load. Any difference is a fault to fix, not to excuse.
  - **A switch**, "Draw only what changed: on / off", in Test tools, on. Off = everything redrawn every time, as now.
  - *Done when* the check finds no difference, and an ordinary day costs well under half of what it did.

- [x] v1.240 **F3 · The families' day, faster**
  - Find out first which parts cost the most (`Trades.work` for each town, `house_efforts`, settling, the panels) and write it down.
    Then fix the top ones: way-finding kept until lanes, houses or buildings change; nothing worked out twice; no search through every
    house for every family.
  - If a day is still over about half a second in the cloud's late game, try doing one town a frame (L in `claude/speed-review.md`). The
    order of the night's jobs must not change. If that gets tangled, leave it and say so.
  - *Done when* the results are the same to the last coin and fish over 30 days with two and three towns, and the table shows the gain.

- [x] v1.241 **F4 · Roads: plan again only near the new road** (easy half only: houses match on 20 of 20 roads and other islands are untouched; some paving differs, see README v1.241)
  - Finishing or deleting a road, and placing a building, plans every plot in every town. Plan only the part near the change.
    First the easy half: only the town or island that was touched.
  - Built, approved and hand-drawn plots never move (R1, G1 and the plot drawing tool).
  - Compare with a whole plan on at least 20 different roads: away from the new road nothing may differ. If they cannot be made to
    match in three real tries, keep only the easy half and say so.
  - *Done when* that comparison passes and the table shows the gain.

In the handoff, give Adam one table: each action, before F1 and after F4, plus what is still slow and why. Ask him to run
`--speedtest` on his PC through the Claude app, with the exact line to use.

### Clear sea at Cala del Ceppo, on the test copy (Adam, 17 Dec, 7 am)
Do these last, after F4, in this order. **This is a test. It changes nothing in Adam's game:** no new version, no publishing, and no
water code, island files or settings on `godot-v1` or `main`. Adam agreed to try it on the test copy first. Only the pictures and
notes go on `godot-v1`.

Work on a new branch, `test/cala-sea`, made from `test/cala-look-2` (or from `test/cala-look` if M1 did not make that branch). Merge
nothing back. `tools/look_test/README.md` there says how to run the town.

**Target:** `docs/reference/cala-sea-target.jpg` (on `godot-v1`). Copy its **sea**, not its houses. Clear green-blue shallows that blend
slowly into a soft deep blue, boulders and dark weed seen on the bottom, a net of light over the floor, and a boat's shadow
lying on the bottom. It is a still picture, so do not expect an exact match.

**What is there now** (`water.gdshader`, `water.json`, `tools/island/sea_floor.py`, read at v1.235). The sea is already coloured by real
depth and paints pebbles, weed, rock, boat shadows and a net of light on the floor. Close up it is already near the target. From the
target's height it is not, because:
- the net of light fades out with distance (`floor.caustic_fade`), and the floor pictures are flattened (`soft.soft_far`, `soft_flat`);
- the shelf is about 6 m wide (up to 16 m more in coves) and 2.2 m deep, then drops to 15 to 30 m within about 14 m (28 m in coves),
  which shows as a hard line between turquoise and navy;
- the rock lumps come from a map with 1 m squares, so they are soft smudges;
- the deep blue is strong and slightly purple in the game, and nearly black-blue in `test/cala-look`.

**Rules for both**
- The water stays **solid**, so its reflections keep working. Do not make it truly see-through.
- Adam turned the far detail down on purpose: the shore looked bad zoomed out (v1.134). Do not just switch it all back on. From far off
  use fewer, larger, softer shapes. No speckle, no shimmer when the camera moves, no pattern that visibly repeats.
- Up to three real tries each. Each has its own switch in Test tools, so old and new can be compared. Numbers in data.
- Same cameras every time: one matching the target's height and angle, then about 170 m, 80 m and close up, at 10 am and late in the day.
  Also take a short row of pictures a moment apart while the camera moves, to look for shimmer.

- [x] (test/cala-sea) **SEA1 · Colour, wider shallows, light on the bottom from further up** (test copy only; report docs/reports/cala-sea.md)
  - **Colour:** softer, greener deep blue and clear green-blue shallows. Measured in the target, for guidance only (screen colours, after
    light and tone): open sea about (51, 102, 134), middle depth about (58, 140, 132), cove about (54, 107, 96). Compare them with our own
    finished pictures, not with the numbers in the files.
  - **Wider, gentler shallows** round Cala: a long slope with no hard line. Change the sea floor only. Every spot on land, and the
    coastline, must stay exactly where it is. Keep the floor shape in the island's source file, and change only the stretch round Cala.
  - **Net of light:** keep it at the target's height, larger and softer the further away the camera is, and gone only well beyond that. It
    must still be strongest in shallow water and fade with depth. Let the floor keep its broad light and dark shapes at that height.
  - **Rules that use depth:** piers, berths (gozzo, leudo, dockhouse), building over water and the breakwall all read the depth. List
    what the wider shallows change at Cala: where a pier now has to be longer, and where a deep berth is lost. Do not change those rules.
  - *Done when* before and after pictures from the same cameras show no hard line, the light net at the target's height and a closer
    colour match; the land's heights are the same as before; and the list of harbour changes is written.

- [x] (test/cala-sea) **SEA2 · Real boulders and weed on the bottom** (test copy only; report docs/reports/cala-sea.md)
  - Model a piece of sea floor for Cala: boulders of mixed sizes (roughly 1 to 4 m), smaller stones, pale gravel and weed patches. Use the
    game's own rocks and CC0 textures first. Denser near the rocks and the sea wall, with open pale patches between.
  - **Take its picture from straight above**: one for colour and one for height, fine enough for crisp boulders (about 10 cm a dot, Claude's
    pick). The solid water shader then shows that picture as its floor, with the bending, fading, boat shadows and net of light it
    already has. Keep strong sun shadows out of the colour picture, because the sun moves; shade from the height picture.
  - A boulder must look right from a slant, not like a flat sticker. The shader already finds the floor along the line of sight: use the
    height picture there.
  - Rocks that stick out of the water must carry on below it, with no cut-off line where they meet the surface.
  - Boats must not sail through a boulder that reaches near the surface. Keep them low, or out of the boats' way.
  - Fade the edges into the ordinary painted floor, so that there is no visible border round Cala.
  - Write down what it would take for the whole coast of every island: picture sizes, memory, download size, and whether a set of
    boulder pieces used again and again would be better than one big picture.
  - *Done when* the target view shows separate boulders and weed through the water, at a slant and from above, and close up they hold together.

**Cost, for both:** frame time before and after, with each switch off and on, as cloud numbers (say so). A cloud machine has no graphics
card, so Adam's PC has the last word: give the exact steps for him to run `test/cala-sea` there.

**Report:** `docs/reports/cala-sea.md` on `godot-v1`, with its pictures beside it. Plain words. Target, game before, SEA1, then SEA2 from the same
camera; what is still weaker than the target; the cost; the harbour changes; and tick-box questions: keep it, change it, or leave it.
Moving it into the real game is a later job that needs Adam's yes. So are waves washing in round the rocks and new sparkles on the water.

## Not in this run
- Piazza corners and piazza looks in the game itself (M1 and M2 are a mockup and a report only). The new sea in the game itself (SEA1 and SEA2
  are a test only). Roads standing high above a slope, open road ends and paving faults.
- People's walking speed and the length of a day. Back yards and retaining walls (leave as they are).
- The merging of thin scraps into a neighbour, height lines on the ground and shading of steep ground (all three are in the
  mockup, but Adam has not asked for them in the game).

## End
Stop when every box is ticked or marked. Write a handoff in `claude/` and ask Adam to copy it to the project: what was done,
what got worse, how to go back (the switch and the tag), every "Claude's pick", and tick-box questions with pictures:
does drawing feel as good as the mockup; are the houses as good as with Suggest plots; keep it, change it or go back.
