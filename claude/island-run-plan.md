# Borgo island run: the plan and checklist (agreed with Adam, 11 Dec 2026)

This file is the whole brief for the island run in Claude Code. Every session reads it, does the
next unticked chunk, ticks it off here, and carries on. Adam planned it in a chat on the
morning of 11 Dec 2026. Every choice below is his unless marked "Claude's pick".

Live at the start: **v1.63 · Lateen boats** on `main` and `godot-v1`. The first playable
(`claude/playable-plan.md`, v1.56 to v1.60) and the long run (`claude/run-plan.md`, v1.39 to
v1.54) are finished.

## How a session works
Exactly as `claude/run-plan.md` "How a session works", with this file in place of its checklist:
1. Fetch `godot-v1` and `main`; build on the newest.
2. Read `CLAUDE.md`, this file, `claude/engine-facts.md`, `claude/game-framework.md`,
   `claude/playable-plan.md` (the rules agreed for the first playable still hold), the end of
   `PROGRESS.md`, and the `godot/README.md` sections for the chunk you are on.
3. Find the first chunk below marked `[ ]` or `[in progress]`. Mark it `[in progress]` with its
   branch name, commit and push that one line to `godot-v1`.
4. Build the chunk on its own branch `run/<chunk id>`. If that branch already exists, a session
   stopped partway: look at what is there, then continue or restart it. Push the branch often.
5. Check it (see "Checking"). Fix what looks wrong.
6. Merge into `godot-v1`, publish, add the `REVIEW.md` entry, mark the chunk `[x] v1.NN`, push.
7. Go straight on to the next chunk. **Never leave half a chunk on `godot-v1` or `main`.**

Adam is not watching and is not a professional developer. Do not stop to ask questions: take the
most reasonable reading, note it in `PROGRESS.md`, carry on. Stop only before something that
cannot be undone.

## Rules for the whole run
All the rules in `claude/run-plan.md` "Rules for the whole run" still hold (three tries; do not
reinvent; no hand-made far versions; no engine plugins or add-ons; new things on by default with
an off switch; every number in `godot/data/*.json`; game rules apart from drawing; both
renderers; checked edits; leave `src/` and `index.html` alone; never force-push; fetch before
every merge). Changes and additions for this run:
- **Order matters.** The chunks are in Adam's order of importance. If the run is cut short, what
  is lost is the bottom of the list.
- **Keep Adam's defaults from v1.55**: see-through buildings off, Lighting old, Tone Filmic,
  Crooked off, Stains as before, Walls painted.
- **Still parked; do not start**: town levels as a system (the well looks below are the only
  exception), window variety, painted decoration, roof painting, trees, bougainvillea and olive
  trees, palette changes (Sheila stays the default), people walking or working on screen.
- **Not in this run** (the later islands run): Islands 2 and 3, founding by boat, choosing what
  a boat carries, outposts with ferried workers, boat trade routes between towns. Do not build
  them, but do not design anything that rules them out. Islands 2 and 3 will also be made from
  Adam's maps (Giannutri is the likely one).
- **Villages stay separate.** Reach is strict, as in the first playable: a need is met only by a
  supplier within climbing effort along lanes. Families never use another town's market. No link
  between towns unless Adam later builds one on purpose.
- **Download size is a hard limit** (see "Download size"). Check it before every publish.
- **New assets (Adam, 11 Dec):** any model this run needs (well and fountain looks, chapel,
  store house, woodcutter and quarry pieces, construction stages, icons' source models) is made
  the way the earlier packs were: **in Blender**, from the **reference photos** in
  `Rio-reference` (say which ones in `REVIEW.md`), using the **CC0 texture library** in
  `assets/textures/` where it helps, **parallax mapping** (the v1.7 "Parallax stone and paving"
  method, with offset limiting) on stone, paving and other flat surfaces where it adds depth,
  and given the **"gozzo treatment"**: image textures, baked contact shading, proper detail.
  Colours sit within the game's palettes (Sheila is the default). Kit conventions as in `tools/kit/` (pivots, slots, a manifest in
  `godot/data/`), a short notes file per pack, Blender renders in `godot/screenshots/`. Reuse an
  existing piece before making a new one.

## Setup
As `claude/run-plan.md` "Setup" (Blender as a Python module, Godot 4.7.2 and its
`web_nothreads` export templates, mesa-vulkan-drivers and xvfb, import once, the picture
commands, `--timing`). Clone `adamglenwines-beep/Rio-reference` for the reference photos. Adam's
island maps are in `Rio-reference/islands/` if he has added them
(`capraia-map.png`, `giannutri-map.png`). If they are not there, use the outline in this file.

## Checking
As `claude/run-plan.md` "Checking", with these changes:
- **New fixed views on the island**, set up in chunk I1 (about 10): the whole island from the
  south-east sea; the port cove; town A's shore lane; town A's piazza and well; the slope behind
  town A; the east-coast path towards Cala del Ceppo; the Cala del Ceppo site; the wild west
  cliffs; the quarry site; an overview. Take all of them before and after every chunk from I1
  on, in the browser renderer, and look at them side by side. Keep the old valley and town-scene
  views working too, for chunks that touch shared code.
- **UI pictures:** from U1 on, every chunk also takes the game screen at 1280x720, 1600x900 and
  1920x1080, and checks that no panel runs off the screen (the v1.60 panel did on Adam's
  laptop).
- **Script tests:** the households, fishing and coin tests from v1.52 to v1.60 must still pass.
  Chunks A1 to A4, W1 and T2 add their own tests and run them every time.
- **Timings:** as before, start-up and re-planning times. The island must not make either more
  than 1.5 times slower than the valley at v1.63. Report the numbers every time.
- **What you cannot check:** how it plays, frame rate on Adam's PC, how the UI feels with a
  mouse. Say so in each entry; do not guess.

## Publishing
As `claude/run-plan.md` "Publishing": bump `VERSION` in `godot/scripts/main.gd` (v1.64, v1.65,
…) with a short name; export; push `godot-v1` then `godot-v1:main`. Publishing now goes through
the **"Publish website" workflow** (`.github/workflows/pages.yml`): wait for that run to succeed
(`gh run list`). Then the `godot/README.md` section, `PROGRESS.md` notes (never delete sections)
and the `REVIEW.md` entry. `REVIEW.md` keeps its format: version table at the top, one
before-and-after picture pair, what changed, Claude's honest read, only you can judge, switch,
and a blank `Keep / Tweak / Roll back:` line.

## Download size
At v1.63, `godot-web/index.pck` is 102.7 MB (97.98 MiB). GitHub refuses any file over 100 MiB,
so the next asset would break publishing. Chunk S0 fixes this before anything else. After S0,
before every publish: report the size of the browser download. Whatever S0 chooses, keep the
browser download under 100 MiB so it loads in a sensible time.

## The island (agreed 11 Dec)
- **Island 1 is Capraia** (Tuscan Archipelago), from Adam's Google map. North is always up.
- **Size:** a third of the area of a 1/12-scale Capraia: about 1/21 scale, roughly
  **210 m east-west by 375 m north-south**. The size is one number in data so it can be raised
  later.
- **Outline** (metres, x east, z south, centred on the island; traced from Adam's map, clockwise
  from the northern cape Punta della Teglia):
  `[29,-188] [41,-169] [50,-158] [68,-146] [73,-130] [64,-111] [60,-92] [68,-79] [80,-83]
  [84,-72] [95,-71] [102,-62] [102,-40] [105,-20] [99,-2] [102,20] [93,39] [84,54] [62,59]
  [60,69] [51,81] [39,91] [32,102] [18,114] [3,130] [-11,143] [-21,164] [-28,188] [-39,182]
  [-45,160] [-60,148] [-77,140] [-93,113] [-105,85] [-102,72] [-93,62] [-83,43] [-80,20]
  [-77,-3] [-74,-27] [-68,-59] [-72,-83] [-60,-111] [-36,-136] [-2,-158] [14,-169] [3,-176]
  [7,-184]`. The inlet at about `[68..84, -83..-72]` is the port cove (Porto Vecchio).
- **Shape of the land** (from the real island): a ridge runs down the middle, nearer the west
  coast (roughly `[-37,-130]` → `[-46,-49]` highest → `[-48,-20]` → `[-18,118]`). **The west
  coast is high, rocky and wild**: steep cliffs, nothing built. **The east side is gentler**:
  valleys sloping down to coves.
- **Height (Claude's pick):** at true 1/21 scale the summit would be only about 21 m, which is
  too flat for a cliff village. Exaggerate heights: the ridge about 60 to 70 m (as the valley's
  ridges), the west cliffs dropping straight to the sea, the east slopes steep enough for the
  stepped lanes and terraces the hillside kit was built for. Heights are numbers in data.
- **How to make it:** real elevation data for Capraia first, if it can be reached from the
  workspace (most outside sites cannot; do not spend more than one try). Otherwise build the
  ground from the outline and the description above, the standard way: a height map from
  distance to coast plus the ridge line plus noise, then hand-tuned. **Save the result as a
  fixed file**; it is not regenerated each game. Islands are pre-made, as Anno does.
- **Ground pieces:** the island is about 1.7 times the valley's detailed ground. Split the ground
  into pieces, with less detail far from the camera, using Godot's own tools (no add-ons).
  Reuse the valley's ground shader, textures, cliffs, terraces, vines, beach and water.
- **Town A** sits at the **port cove** and is about the size of the **"Valley town"** layout
  (about 75 x 140 m). It runs **along the east coast from the cove**: a shore lane following the
  coast, the well piazza at the cove, houses climbing the slope behind. It does not cross the
  island.
- **Town 2's site** is **Cala del Ceppo**, about `[61,64]`, about 140 m south of town A along
  the east coast. Built in chunk T2, not before.
- **Springs:** fixed spots in data. One at the port cove (town A's well) and one at Cala del
  Ceppo (town 2), plus one or two more inland. A well can only be placed on a spring.
- **Resources (Claude places them; Adam reviews from the pictures):** scattered about the map
  as in Manor Lords and marked with an icon, except things you can see without one.
  - Stone: rocky ground reachable from town A by lane (the east side of the ridge, not the
    sheer west cliffs).
  - Woods: inland slopes. **Trees are still parked**, so woods are a resource area marked by its
    icon and a ground tint, with no tree models (Claude's pick).
  - Fishing: plentiful off the east coves. Later there may be different fish and seafood
    (scallops and the like): leave room in the data for kinds of catch.
  - Vine slopes: the gentle east valleys.
  - Springs give water only.
- **The valley stays** in Test tools as a ground to test on. The island becomes the game's map.
  If the island fails after three tries, the game stays on the valley, and the rest of the run
  goes on there (town 2 then goes at the valley's other end).

## The checklist

### Stage 0: room to grow
- [x] v1.64 (lossy textures were enough: 102.7 MB → 51.6 MB; step 3 not needed) **S0 · Download size.** Make room for this run's models. In order: (1) switch the
  imported textures from lossless to lossy (WebP or the compressed import Godot offers for the
  web) on a test branch first, and compare the fixed views side by side; keep it only if nothing
  visibly worsens; (2) leave unused texture folders out of the export (`exclude_filter`);
  (3) if `index.pck` is still near 100 MiB, build the web export inside the "Publish website"
  workflow (download Godot 4.7.2 and its templates there, export, publish), so `index.pck` is
  no longer committed. Report the size before and after, and what each step saved. No change to
  the game. *Done when* the browser download is well under 100 MiB, or no longer committed, and
  the site still publishes.

### Stage 1: the island and the UI
- [x] v1.65 (built from the outline; real elevation data was not usable) **I1 · Island 1.** Build Capraia as above, save it as a fixed ground, and make it the
  game's map (a new game opens on the island, at the port cove). Springs, resource spots and
  their icons as data. Plots, lanes, terraces, cliffs, beach, foam and the rolling sea all work
  on it. Set up the new fixed views and baseline timings. Up to three tries; fall back to the
  valley if it does not hold together. *Done when* a new game starts on the island, Adam's
  first-playable steps (draw a lane, approve plots, families arrive, fishing, stall, coin) work
  at the port cove, and the overview reads as Capraia.
- [x] v1.66 **U1 · UI layout (Manor Lords as the starting point).** Replace the tall side panel:
  - **Top bar:** short numbers only: coin, families, and water, food, fuel and faith met. Each
    opens a detail panel on hover (progressive disclosure).
  - **Bottom tool bar:** Roads (draw paths), Approve plots, Build (place things), Functions
    (choose a house's function), Boxes view. It fades in over about a third of a second. Hover
    panels appear after about a tenth of a second. Both times are numbers in data.
  - **Pop-up info** beside a clicked house or building (its function, family, needs, job), kept
    on screen, never covering the thing clicked.
  - **Goal and "what to do next"** as a small card, not a wall of text.
  - **Test tools** in a separate menu, hidden by default (ground, layouts, palettes, looks
    switches).
  - **Style (Claude's pick, agreed):** plain muted panels in greys and ochres, quiet text for
    detail, stronger headings, one soft dark red only for problems. Readable first, theme second,
    one consistent style. Text contrast checked by numbers on every panel (no white text on
    light panels, no dark text on dark ones), text never cut off or overflowing.
  - Every hotkey and existing feature still reachable.
  *Done when* nothing runs off the screen at 1280x720, 1600x900 and 1920x1080, every v1.60
  action can be done from the new UI, and the contrast check passes.
- [x] v1.67 **U2 · Icons and build cards.** Icons for coin, families, water, food (fish), fuel,
  faith, stone, wood and each placeable thing, **rendered from our own Blender models** (fish
  crates, wood stack, stone blocks, fountain, shrine) on a plain background. Similar icons must
  differ by **shape and direction**, not just colour. The build menu shows a rendered picture of
  each building with its cost. *Done when* the top bar and build menu use icons and none of them
  can be mistaken for another at a glance (show the full set side by side in `REVIEW.md`).

### Stage 2: the heart of the town
- [x] v1.68 **W1 · The well town centre.** The well becomes the heart of every town. **Placing a well
  founds a town:** it makes the well, a piazza around it, and the market place for that town's
  stalls, all in one placement. **Wells only on springs.** Each town has its own market; stalls
  belong to the town whose piazza they stand in. The look grows with the town, from a basic well
  on dirt up to an ornate fountain on marble or cobbles. References: Riomaggiore's square down
  by the water and Luca's town square (see `Rio-reference`). Make the looks in Blender with the
  "gozzo treatment" (image textures from `assets/textures`, baked contact shading, parallax
  mapping on the paving as in v1.7), one per
  level of the five-level draft in `claude/town-levels.md`:
  1. a basic well on beaten earth;
  2. a stone well-head with a little rough paving;
  3. a small fountain on stone paving;
  4. a carved fountain on cobbles with a stone surround;
  5. an ornate fountain on marble or patterned paving.
  Town levels are not built yet, so the look follows a simple stand-in rule in data, such as
  number of families (Claude's pick), with a Test tools switch to step through all five. Town A's
  first well comes with the starting purse; later wells cost stone and coin (see T2).
  The old free-standing fountain and market stall placements are replaced by this. Existing
  rules for water reach still apply, measured from the well. *Done when* starting a game and
  placing the first well on the port-cove spring makes a piazza with a market, stalls can only
  go in a town's piazza, and all five looks show in the review pictures.

### Stage 3: second playable slice (A)
- [x] v1.69 **A1 · Woodcutter and quarry.** Two new house functions, picked like fishing:
  - **Woodcutter:** only on plots near a woods area; supplies fuel to **10 families**, fewer
    with distance from the woods; colour green.
  - **Quarry family:** only on plots near a stone spot; produces stone; colour a stone grey or
    ochre that reads clearly against the others (Claude's pick).
  The wood store stops supplying fuel without limit; fuel now comes from woodcutters. Stone is a
  new good that the town stores (see A2). Rules first, with tests; then drawing. *Done when*
  tests pass and the review pictures show both functions working.
- [x] v1.70 **A2 · The store house (magazzino).** A placeable building. Producers (fishing,
  woodcutter, quarry) deliver to the nearest store in reach; stalls draw from a store. **The
  player chooses which stall(s) a store supplies.** Shown in the pop-up info. Without a store,
  producers carry straight to the stall as now. *Done when* a town with a store feeds stalls you
  pick, and tests cover it.
- [x] v1.71 **A3 · Needs that bite.** (a) The free market stall stops counting as food: food comes
  only from fish (fishing is now needed). (b) A placeable **chapel**, so level-2 families can
  meet faith at their level (v1.60 asked for one and none could be placed). (c) Coin tuning:
  v1.60 was too easy after a few minutes; costs, rent and the starting purse rebalanced in
  `coin.json` so coin stays tight for the first goals. All numbers are guesses for Adam to tune.
  *Done when* tests pass and a scripted game shows coin is not piling up by the third goal.
- [x] v1.72 **A4 · Bulk function brush.** A brush to give many houses a function at once (drag over
  houses, as with approving plots), respecting each function's terrain rules (fishing near the
  shore, woodcutter near woods, quarry near stone). *Done when* dragging over a row of houses
  near the shore makes them all fishing families and skips those that cannot be.

### Stage 4: harbour (B)
- [x] v1.73 **B1 · Harbour pieces in the game.** Make the dockhouse levels 1 to 5 (v1.61), the dock
  pieces and the slipway (v1.62 harbour kit) placeable at the port cove, snapped to the shore and
  to each other (same deck height). Boats beach and families hand-carry goods until there is a
  dock. Per-level numbers stay in data (`claude/harbour-dockhouse.md` holds the open ones).
  The piazza-scene buildings Adam liked ("Back to the town") become placeable buildings too,
  with no new rules unless they already have one. *Done when* a dock and a level-1 dockhouse can
  be built at the cove and the review pictures show them in the island town.

### Stage 5: movement without people (C)
- [x] v1.74 **C1 · Boats and building in stages.** (a) Each fishing family's boat sails out in the
  morning and back in the afternoon (the day clock already exists), on simple routes that keep
  to water and avoid the shore; boats at sea ride the rolling sea. (b) A new house goes up in
  stages (foundation, walls, roof) over its arrival time, instead of popping in. No people on
  screen. *Done when* a few frames a second apart show boats leaving and returning and a house
  being built.

### Stage 6: town 2
- [in progress: run/T2] **T2 · Founding town 2 at Cala del Ceppo.** Place a well on the Cala del Ceppo spring. It
  becomes a **construction site** that asks for its materials (**stone and coin**). Carriers
  bring the stone from town A's store along a lane; if no lane connects, the site says so, and
  the player draws one. When the materials are in, the town is founded: the well and piazza
  appear and plots can be approved around it. **The first settlers are families from town A with
  no assigned job** (plain homes not staffing a stall), who move over; after that, new arrivals
  come as in town A. They bring a **small automatic food stock** to start. Town 2 has its own
  market, needs, reach and goal panel. It is **not linked** to town A: its families never use
  town A's market. *Done when* the scripted test founds town 2, jobless families move, town A
  shrinks by that many, and town 2 grows on its own.

## End of each session
Final message, and the same in `PROGRESS.md`: which chunks were finished (with versions), which
is in progress and on which branch, what was skipped and why, what got worse, the browser
download size, the live link https://adamglenwines-beep.github.io/Rio/godot-web/ with the label
Adam should see, how to play the new game step by step from a new game on the island, and a
pointer to `REVIEW.md`.
