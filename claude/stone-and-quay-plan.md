# Stone, walking and quay run: the plan and checklist (Adam, 22 Dec 2026)

This file is the whole brief for the run. Every session reads it, does the next unticked chunk, ticks it off here, and
carries on until every box is ticked or marked. Details marked "Claude's pick" are ones Adam has not checked; list them in
the handoff. Live when this was written: v1.310. Fetch first and build on the newest `godot-v1`.

**PC only.** No browser version, no web export, no live link (`CLAUDE.md`, "Workflow").

## What Adam wants
1. The stonework to look like one town built it: walls, lanes, stairs, ramps, breakwall and quay.
2. **Good pathfinding.** His words: "I want pathfinding to be very important here. People can walk pretty much anywhere in a
   piazza like real life (except through spaces occupied by markets / wells etc)".
3. A real stone quay and a real breakwall, in this run.
4. The wider look of his before and target pictures, including the hillside at Cala del Ceppo.

## The pictures (`docs/mockups/stone-and-quay/`)
The targets were made by an image generator from his screenshots. Copy the **look**, not the changes of layout: it moved
steps, changed house colours, added props and garbled the writing.

| File | What to take from it |
|---|---|
| `1-adam-notes-corner-BEFORE.jpg` | His notes at Porto Vecchio. 1 lane paving, 2 lane wall, 3 piazza floor, 4 piazza wall. Orange: "Gaps between these stones too wide or bare (it looks like empty space too much)" |
| `3-corner-target-MAIN.jpg` | **The close-up target.** Filled joints, flat caps, one wall round the corner, grass at the foot |
| `2-corner-target-stone-only.jpg` | The same stone, less planting |
| `4-corner-target-cobbled-lane.jpg` | Only its cobbled lane, sunlit stone and plants along the wall |
| `5-wide-BEFORE.jpg` | Porto Vecchio now, from his usual height |
| `6-wide-target-quay-ramp-MAIN.jpg` | **The wide target.** Adam loves the overall look, "including the stone ramp that connected to the rest of the scene and the water over the boat ramp" |
| `7-cala-stairs-hill-BEFORE.jpg` | Cala del Ceppo now: striped stairs, blurred hill, round green blobs |
| `8-cala-stairs-hill-target-MAIN.jpg` | **The stairs, hill and plaster target** |
| `9-level1-houses-target-MAIN.jpg` | **The Level 1 house target. Adam: "THE MAJOR INSPIRATION".** Honey stone, pale filled joints, soft corners, grass at the foot |
| `10-level1-prosperous-target.jpg` | Only its trim: pediments, corner stones, the row of small blocks under the roof. Not its grey stone |
| `11-level1-getting-by-target.jpg` | Only its plain stone lintels, wooden doors, rough mossy stone foot. Not its grey stone |
| `12-level1-poor-target.jpg` | Only its roof timbers at the gable, plain brick chimney, few plants. Not its grey stone |
| `13-level1-houses-BEFORE-v1.310.jpg` | Level 1 houses before: poor, getting by, prosperous. Still true: v1.311's new windows, doors and plants were taken out again in v1.312 |
| `14-boat-mooring-adam-notes-BEFORE.jpg` | His notes on boats: "Why not here?" (an empty pier at Cala) and "Chaotic" (Porto Vecchio) |
| `15-sea-floor-round-hulls-BUG.jpg` | Sea floor showing in the water at a tartana's bow and along a leudo's side |
| `16-sea-cross-hatched-BEFORE.jpg` | The sea looking "a little cross hatched" |
| `17-cliffs-terraces-BEFORE.jpg` | Cala del Ceppo's hill now: streaked cliffs, brown banks with green stripes |
| `18-cliffs-terraces-target-MAIN.jpg` | **The cliff and terrace target** |

## What Adam decided (22 Dec)
- Lanes: cobbles, smaller and plainer than the piazza's slabs, in the same colours. The 3rd and 4th pictures were weighed in
  chat and cobbles were Claude's advice; he said to add all of it.
- Breakwall: **rough boulders on the sea side, a flat-topped stone wall on the harbour side.**
- A ramp joins up **only when the player places it against a piazza or a road.** Piazzas have no set place for one.
- **People and mules really use the join**; it is not for looks only.
- Piazzas, quays and ramp landings are **one kind of open ground**, with the six rules in chunk W1. He said yes to each.
- Quay: **a paved shore.** The player draws the sea edge and the ground behind is paved back to the lane or piazza. In this
  first version people walk on it, boats tie up to it, and the dockhouse can stand on it.
- From before and still true: a quay is open to any town that can pay for it; boats never pass through a pier or wall.
- This lifts his 21 Dec hold on putting the new stones on lanes. **House bases are still on hold,
  except under Level 1 houses (Part H).** The hold on terrace walls was lifted at 11:30 pm (Part C).
- **Boats, added 22 Dec, 11:30 pm** (Part M): gozzi tie up **side by side, nose in**. Rules and looks change **together**: where a
  boat ties up is where its catch comes ashore. When a pier is full he likes all three of: the town's other piers, the beach,
  and neat rows on buoys. The order is his too: other piers, then empty
  beach only, then buoys (M1). **Do not change boat sizes in this run**: he asked about it, and
  Claude's advice was to judge them again once the mooring is tidy.
- **Level 1 houses, added 22 Dec, 11:30 pm** (Part H): on Capraia their walls become **honey stone**, in place of the dark
  volcanic colour. Other islands keep their own colours. **Shutter and door colours stay as they are in the game today**, trade
  colours included, although the pictures show faded ones. This job goes in before the quay.

## Rules for the run
- As in `claude/real-carrying-plan.md`, "Rules for the run" and "Running unattended", and `claude/live-goods-plan.md`,
  "Running unattended". Read `CLAUDE.md`, `godot/README.md`, `claude/engine-facts.md`, `claude/speed-review.md` and the newest
  handoff first. Ignore any browser steps in them.
- **Read this file again after every chunk** (fetch `godot-v1` first). Adam may add to it.
- Adam is asleep. Do not stop to ask. Take the most sensible reading, note it as a "Claude's pick", and go on. Three real
  tries a chunk; then keep the part that works, mark the line `[part: why]` or `[skipped: why]`, and go on.
- Each finished chunk is its own published version. Nothing half done on `godot-v1` or `main`. Never force-push.
- Adam watches usage. Small checks for small chunks: pictures and the tests the chunk touches. The full sweep is chunk Z1.
- Every number goes in data under `godot/data/`, with an "about" line in plain words.
- **Real pictures from the game, PC renderer**, before and after, from the same places as his own pictures: the Porto Vecchio
  corner, the wide view, and the Cala stairs. Take them **in full daylight as well**: his Porto Vecchio pictures are in shade.
  Keep them in `docs/progress/stone-and-quay/`. Put each beside its target and say plainly what still falls short.
- Every random choice is seeded from the place, never the clock: the same after a redraw, a save and a load.
- **Speed.** Adam's PC is a GTX 1050 Ti with an i7-3770 and big towns are already slow at times. Time a big town before S1
  and after every chunk, old and new taking turns. If a chunk costs over about 5% of a frame in the wide view, or lengthens a
  whole-town redraw by over about 5%, make it cheaper before going on. Never report cloud times as his.
- Old saves do not matter.

## Switches
Each on by default, in Test tools, with a flag to turn it off. Off = as v1.310.
- "New stonework" (S1 to S4 and the ramp's look), `--oldstone`
- "Open ground walking" (W1, W2), `--oldwalk`
- "Quay" (all Q chunks), `--noquay`
- "New hillside and plaster" (L chunks), `--oldhill`
- "New mooring" (M1), `--oldmooring`
- "New cliffs and terraces" (C chunks), `--oldcliffs`
- F1 is a plain bug and needs no switch. F2 goes under the sea's own switch or a new one, whichever is simpler
- "Level 1 stone houses" (H chunks), `--oldlevel1`. Off = as v1.312 (the same houses as v1.310).

## Where things are (read from the code at v1.310; check, do not trust)
- `scripts/stone_wall.gd`, `shaders/stone_wall.gdshader`, `data/piazza_look.json` `wall`: the separate-stone walls. `gap` is
  0.012 m, so the holes Adam sees come from the stones' rounded corners, uneven `proud`, and a dark `backing` set behind them.
  **`"shadows": false`: the stones cast no shadow.**
- `scripts/plot_field.gd`:
  - `_draw_lanes`: lanes. Stepped pieces are flat quads, each tread `tread_col.darkened(0.05 * (i % 3))`. **That is the cause of
    the stripes on the stairs.** The side wall is one flat `rubble` quad, the edge band a flat pale `stone` quad. Paving is
    `cobble_warm`, or `lane_N` by the level of the houses along it (`play.json` `lane_surface`).
  - `_draw_steps`: doorsteps, **not** lane stairs. (The v1.293 note in `PROGRESS.md` names the wrong function.)
  - `_draw_pad`: the piazza. `_draw_harbour`: docks, piers, ramps. `_ramp_stone`: the ramp's sides and its landing (back up to
    8 m to where the ground meets it, else steps down). `_draw_breakwall`: plain grey boxes.
- The ramp landing uses `mats["cobble"]` (`main.gd`, calm colour 0.45, 0.42, 0.38), which turns blue-purple in shade.
- `scripts/breakwall.gd`, `data/breakwall.json`, `scripts/calm.gd`: placing, cost and calm water. These work.
- `scripts/households.gd`: `set_lanes`, `hooks`, `tree_from`: the lane network and reach. **A piazza is 17 points, its middle
  and 16 round the edge**, and the middle is the well. `scripts/movers.gd` `route` returns the way; `scripts/movers_view.gd`
  `_room` keeps walkers off house walls. Nothing was found that steers them round a well or a stall.
- `data/kit_dock.json`: quay wall 2.4 m (three variants), quay corner, quay steps, slipway. `main.gd` about line 6086 shows the
  quay pieces being placed in the old test scene.
- `scripts/ground_cover.gd` (tufts, weeds, scrub domes, bushes), `data/ground.json`, `shaders/field.gdshader`: the hillside.
- `shaders/plaster*.gdshader`: plaster.
- Level 1 houses (read at v1.311; **the v1.311 house pieces were taken out in v1.312**, so windows, doors, trims and plants are the v1.310 ones):
  - `scripts/plot_field.gd` `_sync_houses`: `house_bare(h)` is true for Level 1. `spec.bare_tint` = the island's stone colour times
    `data/lime.json` `bare_shade` (1.25). `spec.stone_tint` colours the dressed stone. `scripts/main.gd` `_house_wall_mat` hands them
    to `shaders/plaster.gdshader` (`bare`, `stone_pick`).
  - **Why the walls are dark:** `stone_wall_c.jpg` is already honey-coloured. Capraia's colour in `data/stone.json` (0.36, 0.33, 0.32)
    turns it dark brown.
  - `data/look.json` `w2`: the three wall pictures. **`wall_stone_c.jpg`, on 3 houses in 10, is a photo of a cliff face, not a
    built wall.** All three share one bump picture, `stone_wall_n.jpg`, which only fits the first.
  - `data/kit.json` `rules.house`: chances of corner stones, string course and foot band (`plinth`) by wealth.

---

## Part F: three quick jobs, first (added by Adam, 22 Dec, 11:30 pm)

- [x] **F1 (v1.313) · No sea floor round the ships** (picture 15). A bug.
  - The sea is left out inside each hull (`shaders/water.gdshader`, `boats` / `hulls`; `scripts/sea.gd` `hull_outline`,
    `hull_kind`, `_feed_hulls`). **Likely cause at the tartana:** `hull_outline` multiplies by the boat's inverse transform, which
    takes out the node's own scale, so a tartana drawn at 0.72 (`boat_sizes.gd`) gets a full-size hole, about 39% too big.
  - **Likely cause at the leudo**, which is not scaled: `dy * hull_flare` widens the hole where a wave stands above the waterline.
    Check this; also the outline band and the roll shift. The hole must never pass the hull's skin at that height.
  - **Check the gozzo and the sailing gozzo too** (Adam asked). They take their outline from a water mask, not the hull.
  - Water must still not show inside any boat.
  - *Done when* close pictures of all four boats, at rest and sailing, in calm and high waves, from bow, side and above, show
    neither sea floor outside the hull nor water inside it.

- [x] **F2 (v1.314) · The cross-hatched sea** (picture 16).
  - **Likely cause:** `r1` and `r3` are the same `ripple_tex`, one turned 34 degrees, and v1.307 draws both strongly as light and
    dark (`face`, `sea3.chop` 1.0). The shader's own notes say two such layers once wove "into a tartan". Check whether the crossing
    waves of the `mixed` preset add to it: switch each off in turn and look.
  - **Break the pattern up; do not just fade it** (Adam: OK). For example bend the layers by slow noise, let the strength and
    direction change from patch to patch, or use a second, different ripple picture. Keep the livelier look of v1.307.
  - *Done when* no weave shows from his height, close up or in the wide view, in daylight, in still pictures and a row of frames.

- [x] **F3 (v1.315) · Shore rocks along the rest of that side of Capraia.**
  - Adam likes the new rocks at Cala. Carry them on along that side of the island, from Cala del Ceppo (61, 64) to Porto Vecchio
    (74, -78) and on along the same coast. `data/sea_rocks.json` `spots`, `scripts/sea_rocks.gd`; same models, same look.
  - **Leave a gap at Porto Vecchio** so it looks as if boats can land in its harbour, as `clear` and `open` do at Cala. Leave the
    sea round existing beaches, ramps and piers open.
  - Uneven: thick at headlands and under cliffs, thin or none at beaches. Not an even line. Cala was once too crowded at 47.
  - The rules for boats steering round big rocks, and rocks giving way to built things, hold here too. Every route that works
    today must still work.
  - *Done when* pictures show the whole side from the sea and from above, Porto Vecchio's gap, and the sea lane tests pass.

---

## Part S: stone

- [x] **S1 (v1.316) · The piazza wall, and three faults.**
  - **Gaps.** Bring the backing forward to just behind the stone faces and make it look like sandy mortar and earth, a little
    uneven, not one dark colour. Fit stones closer. Put small wedge stones in the holes where corners meet. Vary stone sizes a
    little more. Reduce how far stones stick out. **Keep thin dark joints**, or the wall goes flat again.
  - **Shadows.** Turn the stones' shadows on near the camera and measure. If too dear, darken the joints in the shader instead.
  - **Caps.** Flat, fairly level, slight overhang, never overlapping like roof tiles. Give the sloping caps beside the piazza
    steps a second try.
  - **White slabs.** Plain white slabs lie by the lane wall and under a stall post in picture 1. Find what they are (perhaps an
    unfinished prop, a missing material, or a leftover piece) and fix the cause, not the one place.
  - **Blue cobbles.** The ramp landings and some paving look blue-purple in shade. Bring them to the town's stone colour.
  - *Done when* the corner view beside picture 3 shows no hole that reads as empty space, in sun and in shade.

- [x] **S2 (v1.317) · Lanes.**
  - Lane side walls and edge bands become the S1 wall with the S1 caps. Where a lane wall meets a piazza wall, **the stones carry
    on round the corner**, with no straight seam.
  - Lane paving: small worn cobbles with earth and grit in the joints, in the piazza's colours. Keep the rule that a lane starts
    rough and gets better as its houses rise. No white kerbs. Aprons beside lanes follow, as they do now.
  - Dirt, small weeds and a few loose stones at the foot of lane walls and piazza walls.
  - The piazza floor must read as slabs from his usual height (picture 5): stronger colour differences between stones, kept with
    distance, with no pattern to find.
  - Lanes are long. Separate stones only near the camera; past that a flat wall whose colour and size of stone match.
  - *Done when* the corner and wide views stand beside pictures 3 and 6, and a big town's frame and redraw times are given.

- [x] **S3 (v1.318) · Lane stairs** (pictures 7 and 8).
  - Remove the stripes. Each step is a row of worn, separate stone blocks: slightly uneven front edges, lengths and heights,
    dark joints, soft worn corners. Colour varies from stone to stone, never by every third step.
  - Low stone edging or side walls where the ground falls away; grass and dirt creeping in at the sides.
  - On a bend the blocks fan out, with no thin wedges or gaps. Stairs meet lanes and piazzas cleanly.
  - People still walk at the right height, and carts still may not use stairs.
  - *Done when* the Cala view stands beside picture 8, with a villager on the stairs, plus one straight and one curved flight.

- [x] **S4 (v1.319) · The breakwall.**
  - Sea side: piled, weathered boulders of mixed sizes (the kit's sea boulders), going down under the water. Harbour side: an
    upright wall of S1 stones. Top: flat stone paving with caps. The outer end is rounded off with boulders.
  - Bends, joins and the shore end have no gaps. Wet and darker near the waterline. The foam already forms round breakwalls; keep
    it. Placing, cost and calm water do not change. No boulder may block water the rules call open.
  - *Done when* it is shown from the harbour, the sea and the wide view, with one bend.

## Part W: walking

- [x] **W1 (v1.320) · Open ground.** Adam's six rules, all agreed:
  1. Piazzas, quays and ramp landings are one kind of open ground.
  2. People cross it in any direction, by the shortest clear way.
  3. Wells, stalls, buildings, large props and beached boats are blocked, with a little space round them.
  4. When something is added or removed, the ways round it are worked out again.
  5. Lanes join the open ground wherever they touch it, so boat to ramp to piazza to lane is one smooth walk.
  6. Mules use it too, and carts, but not where there are steps.
  - Build it as one thing any paved shape can use (an outline, a height, blocked shapes), so W2 and Q2 only add shapes to it.
    Claude's pick: join up the corners of the blocked shapes and the points where lanes enter, and search that. It is exact and
    small. A fine grid is the fall-back.
  - **Keep the rules and the picture the same**: what a trip counts is what is walked on screen (as the real carrying run did).
    Do not build a second network beside the lanes' one. Keep the kept answers (`_kept`, `_graphs`) working.
  - Ways are smooth, with no sharp zigzag, and people spread out a little instead of sharing one line.
  - A stall may never seal off a door, the well or a lane. If a place is walled in, fall back to the old way and log it.
  - People passing through each other is **not** part of this run.
  - *Done when* a test puts a well, eight stalls and a building on a piazza and walks 200 trips between edges, doors, stalls
    and the well: none enters a blocked shape, none fails, and none is more than 10% longer than the shortest clear way. Also:
    remove a stall mid-game and ways change; a top-down picture with the walks drawn on it; how many houses' reach changed;
    redraw and end-of-day times in a big town, old and new.

- [x] **W2 (v1.321) · Ramps that join** a piazza or a road.
  - If a ramp's top is within about 4 m of a piazza wall or a lane's edge (one number in data), a stone landing joins them. Side
    walls in S1 stone, a cobbled top, steps where the heights differ. Further away it stays a plain cobbled ramp with stone edges.
  - The landing opens the wall's caps where it meets a piazza. It is redrawn when the piazza is enlarged, raised or lowered, and
    when a lane is added, moved or removed.
  - Ramp, landing and what it joins look built as one piece (picture 6). Timber runners stay.
  - People and mules use the join through W1's open ground, round a beached boat. A fisher's walk takes it if it is shorter.
  - While placing a ramp, show whether it will join.
  - *Done when* pictures show Porto Vecchio's right-hand ramp joined to its piazza, a ramp joined to a lane and one joined to
    nothing, and a fisher is followed from boat to stall over the join.

## Part H: Level 1 houses (added by Adam, 22 Dec, 11:30 pm)
Pictures 9 to 13. Bare stone houses only (`house_bare`), on every plot shape. **Not** plastered houses at Level 2 and up, and
not the country cottages. **Use the old (v1.310) windows, doors, plants and steps:** Adam rejected the v1.311 ones on 22 Dec and they were
removed in v1.312. Do not bring them back and do not remake them. No change to house sizes,
plot shapes, storeys, costs or rules.

- [x] **H1 (v1.322) · The walls.**
  - **Honey stone on Capraia.** Give house walls their own colour in data, apart from the quarry stone's colour, so that
    piazzas, lanes, placed buildings, stone goods and the words in the game do not change. Start from `stone_wall_c.jpg` with
    little or no tint and match it by eye to picture 9 in the game's own daylight. Palmaria, Giannutri and Gorgona keep theirs.
  - **Pale, filled joints.** Sandy mortar nearly level with the stones, a little uneven, with thin shadow lines. No dark gaps.
  - **Real walls only.** Replace the cliff photo with a built stone wall and give each picture its own matching bumps. Two good
    walls are better than three. If a new CC0 picture is needed, note its licence as before.
  - Small changes from house to house and stone to stone in colour and size, so a row does not look copied. A house keeps its look.
  - A few larger, flatter stones near the ground, and small worn patches of old mortar or plaster with soft broken edges.
  - The rising bare wall on a building site matches the finished wall.
  - *Done when* a row of Level 1 houses at Cala del Ceppo stands beside picture 9 in sun and in shade, from his usual height and
    close up, with one house from each other island to show it has not changed.

- [x] **H2 (v1.323) · Corners, surrounds and the foot.**
  - **Corners:** on every Level 1 house, slightly larger stones in the wall's own colour, set in turn left and right. Prosperous
    houses keep clearer dressed corners (picture 10), in worn stone, not white. No sharp seam where two walls meet.
  - **Surrounds, sills, cornices and string courses:** worn stone a little paler than the wall, not cream paint. Leave out the
    string course on poor and getting by houses.
  - **The foot:** take away the flat smooth band. Poor and prosperous walls run straight into the ground. Getting by houses have a
    low rough stone foot with a little moss (picture 11). On a slope the wall's own stone carries on down as the base, with no
    change of colour at the floor line.
  - **Grass and dirt** at the foot of the walls, thin and uneven, never in front of a door or through paving. Use what S2 made
    for the foot of lane walls.
  - Shutters and doors: **colours stay as they are.** Do not fade them.
  - *Done when* poor, getting by and prosperous houses are shown beside pictures 9 to 12, on flat ground and on a slope.

- [x] **H3 (v1.324) · Roof edge and chimney by wealth.** Small. Skip it if H1 and H2 took long.
  - Poor: a few plain timber ends showing under the gable, a plain square brick chimney, fewer plants (`data/plants.json`).
  - Prosperous: the row of small blocks under the roof edge is back since v1.312. Check that it shows; nothing to rebuild.
  - **Leave the roof tiles alone.**
  - Two small faults found on 22 Dec: slate roofs have bright orange ridges and edges, because `RoofTiles.dull` runs only for clay
    roofs (`kit_house.gd`). Two iron straps float above the arch of the cellar door (`kit/base_door.glb`). Fix both.
  - *Done when* one house of each wealth, a slate roof and a cellar door are shown before and after.

**Speed for Part H:** mostly surface work in one shader, so keep it to at most two more picture reads for each wall point.
Count triangles and drawing jobs for a row of ten houses before and after each chunk; H1 should add none.

## Part L: hillside and plaster (pictures 7 and 8)
These are Claude's reading of Adam's newest pictures. Try each once, show it, and list it for his verdict.

- [x] **L1 (v1.325) · The hill.**
  - The ground reads as blurred paint. Add real dry grass in clumps near the camera, thinning with distance into a ground colour
    that matches it, so there is no visible line where grass stops.
  - Replace the round green blobs with low, spiky, grey-green shrubs, and add half-buried pale stones.
  - Bare earth and small stones along the edges of paths and stairs, fading into grass.
  - Grass is the likeliest thing here to slow the PC. Give it a density number and a distance number, and follow the Picture
    setting (`quality.json`): less on "smooth", least on "smoothest".
  - *Done when* the Cala view stands beside picture 8, and frame times are given with grass on and off.

- [x] **L2 (v1.326) · Weathered plaster**, chapel first.
  - The chapel's walls are clean and flat. Add soft stains under the eaves, grime at the foot, faint patches and small areas where
    stone shows through with a soft broken edge.
  - The brown patches of missing plaster on houses look like stickers. Give them a broken edge, a little depth and paler plaster
    round them. Keep the rule tying wear to wealth. **Do not change house colours or models.**
  - *Done when* the chapel and one poor, one middle and one rich house are shown before and after.

## Part M: where boats tie up (added by Adam, 22 Dec, 11:30 pm; before the quay, which uses it)

- [x] **M1 (v1.327) · Mooring** (picture 14; his other example is a photo of a Ligurian harbour, small bright boats side by side, all at the
  same angle, noses to the quay).
  - **What is wrong now:** `_draw_moored` puts a town's idle boats on **one** dock or pier (`_dock_of`), and what does not fit goes
    at anchor in a line straight out to sea (`beyond`). `_draw_boats` puts fishing boats off the shore nearest their house, 4 m
    apart (`trades.json` `boats.apart`), though a gozzo is 7 m long, so they overlap. `_live_park` picks a third way.
  - **One harbour master:** a single place that gives every boat of a town its spot (fishing, idle, route, outpost, founding), so no
    two overlap. Both the rules and the drawing ask it. Do not leave three systems side by side.
  - **Gozzi:** side by side, nose in to the pier, dock or quay, about 3 m apart, all at nearly the same angle, with small
    differences. A line from the bow to the deck. Where two piers are close, leave room to row between.
  - **Tartane and leudi:** alongside, towards the deep end, by the water depth rule. They get first claim on deep berths, and gozzi
    take the shallower part.
  - **When a pier is full** (the order is Adam's decision, 22 Dec, 11:35 pm):
    1. any other dock, pier or quay of the town in reach, nearest to the boat's drop-off first;
    2. gozzi: pulled up in a neat row on a gentle beach, clear of the waves, **only if there is empty beach** (Adam). Beach built over
       by a ramp, house, lane, piazza, quay, pier or anything else is not free, nor is an approved plot or the way to a ramp or
       pier. If something is built there later, those gozzi move on by this same order;
    3. everything else: neat rows on mooring buoys, all swinging the same way, in the calmest deep enough water (`calm.gd`), clear
       of sea lanes, ramps and pier heads. Never a line out to sea.
  - Ramps still hold one boat each. Boats already at a spot keep it until something is built or removed, so they do not shuffle.
  - **Rules and looks together:** the catch comes ashore where the boat is. From a berth it is carried down the deck, from the beach
    carried up, from a buoy rowed in (`live_fish.json` `parking.row_h`). Say how the fish landed and eaten changed over ten days.
  - Boats never pass through piers, walls, rocks or each other's berths on the way in or out.
  - Buoys: small and simple, made in code or as one small model. The Pier tool's preview shows how many gozzi and how many big boats
    would fit.
  - *Done when* Cala and Porto Vecchio stand beside picture 14 by day and night, his long pier at Cala is used when the first is
    full, a test finds no two boats overlapping in a town with 25 boats, and one gozzo is followed out and home.

## Part Q: the quay. The riskiest part, so it comes after everything above is published

- [x] **Q1 (v1.328) · Draw it and see it.**
  - In the Harbour menu, drawn like a pier or breakwall: straight runs along the shore, clicking each corner. The player draws
    the sea edge; **the ground between that edge and the nearest lane, piazza or rising ground is paved** (at most 12 m back:
    approved by Adam, 22 Dec). The preview shows the paved area and the cost, and says why if it is refused.
  - A flat deck at one height above the water. Face: the kit's quay wall pieces, or S1 stone if it matches better, down to the sea
    bed. Caps along the edge. Cobbles as on the lanes. Where the ground behind is higher, a retaining wall in S1 stone.
  - Start with simple shores: fairly straight and not steep. Refuse cliffs politely.
  - It must not cover ramps, piers, houses or approved plots; it stops cleanly beside them. Ramps and piers may start from it.
  - Costs stone and coin by its area (approved by Adam, 22 Dec; the numbers are Claude's pick, list them). Any town may build one. It can be removed.
  - Foam and waves meet its face properly. No sea shows through the paving, and no grass pokes up through it.
  - *Done when* a quay at Porto Vecchio joins its lane, piazza and ramp and stands beside picture 6, with one bend, and it is the
    same after a save and a load.

- [x] **Q2 (v1.329) · Walk on it.** The quay is open ground (W1). Lanes, piazzas, ramps and piers that touch it join it, with steps where
  heights differ. Bollards, crates and boats on it are blocked shapes.
  - *Done when* a carrier is followed from boat to quay to piazza to house, and W1's test passes on a quay.

- [x] **Q3 (v1.330) · Boats and the dockhouse.**
  - Boats tie up at its sea edge through M1: gozzi nose in, bigger boats alongside. Berths by its length, with the water depth rule and spacing piers use, and the calm water
    rule. They never pass through it, and sail round it.
  - The dockhouse may stand on it, as it may on a pier, and is the harbour's fixed point there.
  - *Done when* a gozzo, a tartana and a leudo each berth where the depth allows and are refused where it does not; a route runs
    ten days to a dockhouse on a quay; and no boat crosses a quay, pier or breakwall.

## Part R: water

- [x] **R1 (v1.331) · Water washing over the ramps** (picture 6). A thin sheet slides up the ramp and drains back with the waves, leaving
  dark, wet stone that dries. A little foam at its front edge. Use the sea's own wave clock (`sea_wash.gd`). Not water curling
  round each timber. Visuals only. Only the ramps: the rest of sea round two is not in this run.
  - *Done when* a row of frames shows one wave going up and back.

## Part T: the new lemon tree (added 22 Dec, 11 pm)

- [x] **T1 (v1.332) · Swap in the approved lemon tree.** Small and on its own: about one file of code and one of data.
  - Adam approved this lemon tree on 22 Dec. The model is finished: **do not remake or recolour it.**
  - The files are in `godot/kit/props/trees_lemon2/`: `lemon.gltf` with its pictures, and `lemon_leaves.gdshader`. It has the
    same parts (`Trunk`, `Leaves`, `LeavesFar`), size and pivot rules as the old one. Approved look:
    `docs/mockups/lemon-tree/lemon-before-after.jpg`.
  - `data/trees.json`: point `files.lemon` at `kit/props/trees_lemon2/lemon.gltf`.
  - `scripts/island_trees.gd`, `meshes()`: for this lemon only, `Leaves` and `LeavesFar` each get a ShaderMaterial on
    `lemon_leaves.gdshader`, with `tex` = the imported material's `albedo_texture` and `cut` = 0.45 near, 0.3 far. **This is
    needed:** each leaf card is stored once and the shader draws both sides, so with the normal material leaves vanish from
    behind. Skip the BaseMaterial3D leaf settings for it. `Trunk` stays as it is now.
  - Keep `leaves_lod_bias` 128 and the 45 m near distance, and the committed `.import` settings (mipmaps on, or it glitters).
  - Update the lemon's entry in `data/kit_trees_new.json`: Trunk 724, Leaves 2,454, LeavesFar 512; 5.5 x 5.0 x 5.4 m.
  - **No switch, and the old lemon goes** (Adam, 22 Dec). Once the new one works, delete `lemon.*` and `lemon_*` from
    `godot/kit/props/trees_new/` (9 files; leave the palm and oleander), and take the lemon out of `trees_new.py` and
    `trees_new_tex.py` in `tools/kit/props/` so a rebuild does not bring it back. Check nothing still points at the old files.
    Note the change in `TREES.md`.
  - **Leave the olive, stone pine and fig alone.** New versions were shown to Adam on 22 Dec and he turned them down. Do not
    change how many trees there are, or where they stand.
  - *Done when* a lemon terrace is shown before and after in the PC renderer, near and from 60 m, matching the approved picture;
    the other trees are unchanged; and it is its own published version.

## Part C: cliffs and terraces (pictures 17 and 18; added by Adam, 22 Dec, 11:30 pm)

- [x] **C1 (v1.333) · Terraces.** `scripts/terrace_walls.gd`, `data/ground.json` `terrace_walls` and `vines`, `tools/kit/terrace.py`,
  `shaders/field.gdshader`.
  - From his height they read as brown banks with green stripes. They should read as **dry-stone walls holding level strips of soil
    with rows of vines**. The walls and vines exist already: find out first why they do not show (colour too near the soil,
    too small, hidden by distance, the flat face standing in) and write it down.
  - Walls: greyer and paler than the soil, a dark line of shade at the foot, uneven tops, colour from the island's own stone.
  - Vines: separate bushy plants on short stakes near the camera, a broken row far off. Not a solid green ribbon.
  - Dry soil and some grass between rows. Walls end cleanly against rock. Flights of stone steps as in S3's look.
  - No change to which ground is terraced, or to any rule.

- [x] **C2 (v1.334) · Cliffs.** `field.gdshader` rock, `main.gd` crags (about line 5710), `tools/kit/rocks.py`.
  - Now: a smooth slope with a streaked picture and pale blocks stuck on it. Target: cracked grey rock with ledges, upright
    splits, deep shade in the cracks, and grass and shrubs on the ledges.
  - Look first at the picture and bumps on the ground itself (two sizes, upright cracks, no long level streaks), as it is the
    cheapest. Then larger rock pieces set **into** the slope with the same rock on both, so no block looks stuck on. Rubble at the foot.
  - Outlines may change by drawn pieces only. **The ground's height map, and every rule that reads it, stay as they are.** No rock
    piece may stand in a lane, plot, terrace or building.
  - Up to three tries. Keep one only if it clearly beats today's.

*C1 and C2 are done when* the Cala view stands beside picture 18 in the same evening light and at midday, with the wide view of the
island, and frame times on and off.

## Part P: the new man and woman (added by Adam, 23 Dec: "add this to repo, end of run, default in game")

- [x] **P1 (v1.335) · Swap in the new man and woman.** Small: one tested patch. **Last job before Z1.**
  - The figures are finished: **do not remake, recolour or re-bake them.** Pictures: `docs/mockups/people/new-villagers.jpg` (before
    and after); Adam's targets are `target-man.jpg` and `target-manor-lords.jpg` beside it.
  - The files are already here and nothing uses them yet: `godot/kit/people/people.res`, `man_c/_n.webp`, `woman_c/_n.webp` (keep their
    committed `.import` settings), `godot/shaders/people.gdshader`, `godot/tools/bake_people.gd`. How they were made:
    `tools/kit/people/new/README.md`.
  - Run `git apply --3way claude/people-figures.patch`. It changes `scripts/movers_view.gd` and `data/movers.json` only, and was tested
    in the PC renderer on v1.315. If W1 has moved those lines, make the same changes by hand:
    1. `_ready`: "man" and "woman" come from `people.res`, each with a "_far" set, drawn with `people.gdshader`.
    2. `_moment()`: also gives how far on this person is between two moments of the walk. That goes in the colour's alpha, and
       the shader blends the two, so the walk is smooth.
    3. Farther from the camera than `near_m` (30 m, `movers.json`) a person is drawn from the "_far" set.
  - **On by default.** `--oldpeople` brings the old ones back for comparing. Mules, carts and trips stay as they are.
  - About 8,000 triangles near and 1,100 far (the old ones had about 1,000). **The hand-made far set is meant**, against the
    usual rule in `CLAUDE.md`: Godot picks one detail level for a whole MultiMesh, and these MultiMeshes span the town.
  - Time it on the late save with and without `--oldpeople`, taking turns. If it is slower, lower `near_m` first, then turn shadows off
    for the "_far" set. Do not cut the models.
  - Look at the children (drawn as small adults), the seller at the stall, and people on steps and on a slope.
  - Pictures: `--play --freshstart --freshdays=6 x--shots --peopleshots=<dir>`, with and without `--oldpeople` (the `x--shots` only
    stops the test start from closing the game first).
  - Add MakeHuman (CC0) to `CREDITS.md`.
  - *Done when* old and new are shown side by side in the PC renderer from 6, 20 and 60 m, the timing is written down, and it is its
    own published version.

## Part Z: finish

- [x] **Z1 (v1.336) · Checks and handoff.**
  - The full rule tests; a late save in real frames (`--playtimes`); every switch on and off, taking turns.
  - `claude/handoff-<date>-stone-and-quay-run.md`: what was done, what got worse, Claude's picks, what to look at on his PC and
    where, and questions as tick boxes with a picture beside each. Update `godot/README.md`, `PROGRESS.md`, `DESIGN.md`.

## The order, and what to do if time runs out
F1, F2, F3, S1, S2, S3, S4, W1, W2, H1, H2, H3, L1, L2, M1, Q1, Q2, Q3, R1, T1, C1, C2, P1, Z1. **If the night is ending early, do T1 (the lemon tree) first: it is
small and needs nothing above it.** Then write a short handoff at the last published chunk;
the next session goes on from the first unticked box. If W1 fails, W2 is drawn for looks only and Q2 waits. If Q1 fails after
three tries, leave its switch **off**, say so, and do R1.

## Honest limits (Claude, 22 Dec)
- F1 to W2 is a fair goal for one night. The rest probably needs two more.
- Terraces about 75% of picture 18, cliffs about 60% after two or three tries. Mooring: one round, then a second after he has seen it.
- Stone: about 75 to 80% of the targets from the usual height, less close up. Ramp joins: about 70%. Quay after one try: about
  60%, in simple places only. Hillside: about 60%, as thick grass is dear on his graphics card.
- Level 1 houses: about 75% of picture 9 from the usual height, and 50 to 60% of pictures 10 to 12 close up. Two or three rounds.
- The targets have painted light the game cannot fully match.

## Not in this run
Changing boat sizes, bases of Level 2 houses and up, house models and
colours other than Part H, people stepping
aside for each other, new coasts, and the rest of the sea rounds.
