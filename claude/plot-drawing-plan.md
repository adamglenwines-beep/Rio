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
- Side branches: `run/draw-D1` and so on. Each chunk is its own published version.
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

- [ ] **D1 · Draw a zone** (switch off)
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

- [ ] **D2 · Houses appear after the tick** (switch off)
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

- [ ] **D3 · The buttons after the tick** (switch off)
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

- [ ] **D4 · Plan houses first, then draw the road** (switch off)
  - A zone may lie away from any road. Its houses face one side of the zone (rotate changes it), with the front marked in
    another colour until a road reaches it. The planner can treat that side as a front line, as it does a piazza edge.
  - The hammer **skips** a house until a road or piazza is within reach of its front, and the game says how many it skipped and
    why. It must never be possible to approve a house that nobody can walk to.
  - A new road **bends round planned houses**, as it does round approved ones today. Adam decided this on 16 Dec; it replaces
    the older rule that only approved and built houses count. Update `DESIGN.md`.
  - When a road arrives, the planned houses stay where they are. One whose back now faces the road turns its door to it.
  - *Done when* a test plans a zone with no road, finds the hammer skips it, draws a road past it that bends round the
    houses, approves them, and families can reach them.

- [ ] **D5 · Test it and switch it on**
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

- [ ] **T1 · Build the lemon, date palm and oleander, and keep them out of the game**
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

- [ ] **T2 · Put the three new trees in the game**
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

## Not in this run
- Piazza corners and piazza looks. Roads standing high above a slope, open road ends and paving faults.
- People's walking speed and the length of a day. Back yards and retaining walls (leave as they are).
- The merging of thin scraps into a neighbour, height lines on the ground and shading of steep ground (all three are in the
  mockup, but Adam has not asked for them in the game).

## End
Stop when every box is ticked or marked. Write a handoff in `claude/` and ask Adam to copy it to the project: what was done,
what got worse, how to go back (the switch and the tag), every "Claude's pick", and tick-box questions with pictures:
does drawing feel as good as the mockup; are the houses as good as with Suggest plots; keep it, change it or go back.
