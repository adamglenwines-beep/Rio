# Borgo long run: the plan and checklist (agreed with Adam, 10 Dec 2026)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

This file is the whole brief for the long Claude Code run. Every session reads it, does the
next unticked chunk, ticks it off here, and carries on. Adam planned it in a chat on
10 Dec 2026; the choices below are his unless marked "Claude's pick".

## How a session works
1. Set up (see "Setup"). Fetch `godot-v1` and `main`; build on whatever is newest.
2. Read `CLAUDE.md`, `claude/engine-facts.md`, `claude/handoff-2026-12-10-v1.38.md`,
   `godot/README.md` (the sections for the chunk you are on) and the end of `PROGRESS.md`.
3. Find the first chunk below marked `[ ]` or `[in progress]`. Mark it `[in progress]` with
   your branch name, commit and push that one line to `godot-v1`.
4. Build the chunk on its own branch, `run/<chunk id>` (if that branch already exists on
   GitHub, a session stopped partway: look at what is there and continue or restart it).
   Push the branch often.
5. Check it (see "Checking"). Fix what looks wrong before moving on.
6. Merge into `godot-v1`, publish (see "Publishing"), add the entry to `REVIEW.md`, mark the
   chunk `[x] v1.NN` here, push.
7. Go straight on to the next chunk. Keep going until the list is done or the session ends.
   **Never leave half a chunk on `godot-v1` or `main`.**

Adam is not watching and is not a professional developer. Do not stop to ask questions: take
the most reasonable reading, note it in `PROGRESS.md`, carry on. Stop only before something
that cannot be undone.

## Rules for the whole run
- **Three tries.** If a chunk (or a part of one) is not working after three real attempts,
  drop that part, keep what does work, mark it `[skipped: why]` or note the part dropped,
  and move on. A build that makes the fixed views look worse is not published.
- **Do not reinvent.** Before writing a new method, check (a) `claude/engine-facts.md` and
  what Godot already does, (b) the CC0 texture library in `assets/textures/` (74 sets; only a
  few are used in `godot/textures/`), (c) the standard way games do the thing. Example: cliffs
  in most games are separate rock meshes over a smooth ground, with a tiling rock texture
  projected from three sides (triplanar).
- **No hand-made far versions of models** (`claude/engine-facts.md`).
- **No new engine plugins or add-ons** (Terrain3D and the like). Adam agreed to leave that out.
- **New looks are on by default, each with an off switch**: a panel button and a command-line
  flag, like `--noplants`. Old and new must both still work.
- **Every number is data** (`godot/data/*.json`), and game rules stay apart from drawing.
- **Both renderers.** Everything must work in the browser build (Compatibility) and on the PC
  (Forward+). If an effect cannot work in the browser, give the browser a simpler version.
- **Edits with checks.** When changing a script by search-and-replace, stop if the line to
  replace is not found (a silent miss broke v1.23).
- **Leave the old browser game alone** (`src/`, `index.html`).
- **Leave Adam's open decisions alone.** Do not change: the default palette (Sheila) or any
  palette's colours; trade colours (parked); the shares of shops and workshops; the steepness
  numbers; the camera; `wedge.chance`. Do not add trees, bougainvillea or olive trees. Do not
  start: town levels, window variety, painted decoration, roof painting, new small buildings
  other than the two stand-ins in chunk G2.
- **Other sessions.** Never force-push. Fetch before every merge and publish; if someone else
  has pushed, merge their work in and re-check before publishing.

## Setup (cloud workspace; these worked on 8 to 10 Dec)
- Blender: `pip install --break-system-packages bpy` (`import bpy` before `bmesh`/`mathutils`).
- Godot 4.7.2 Linux editor and export templates from the GitHub release `godotengine/godot`,
  tag `4.7.2-stable`. Only `web_nothreads_*` and `version.txt` from the templates are needed,
  in `~/.local/share/godot/export_templates/4.7.2.stable/`.
- `apt-get update && apt-get install -y mesa-vulkan-drivers xvfb`.
- Import once, and again after adding `.glb` files or a script with a `class_name`:
  `godot --headless --path godot --import`.
- Browser-renderer pictures:
  `timeout 600 xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --shots=/tmp/shots --views=a,b`
- PC-renderer pictures (slow, 1 to 2 minutes a view; run in the background):
  `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json timeout 1800 xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 -- --shots=/tmp/shots --views=a,b`
- Headless Godot hangs with `--shots`: always `xvfb-run` inside `timeout`.
- Useful flags (see `godot/README.md`): `--valley`, `--plots=hillside|valley`, `--uses`,
  `--grow=N`, `--palette=id`, `--cam=name,x,y,z,yaw,-18,13,50`, `--timing`, `--clicktest`,
  `--noplants`, `--nowear`, `--nolife`.
- Reference photos: the private repo `adamglenwines-beep/Rio-reference` (it should be attached
  to the session; clone it and list its folders). Look at the relevant photos before modelling
  or tuning anything, and say in `REVIEW.md` which ones you compared against.
- The Manor Lords and Corsair Cove wikis cannot be reached from here; do not try.

## Checking
- **Fixed views.** Chunk R0 sets up a fixed list of camera views (about 10: valley from the
  sea, the beach, a cliff foot, the terraces, a hillside lane close up, a house front close up,
  a courtyard, the piazza, the harbour and pier, an overview). Take all of them before and
  after every chunk, in the browser renderer. Look at the pictures. "Did anything get worse"
  is judged side by side on these.
- **PC-renderer stills** of the two or three views a chunk changes most, before publishing.
  For the water chunks, all the water views.
- **Scripts:** `--clicktest`, and for palettes the same-picture check, must still pass.
  Chunks G1 to G3 add their own script tests and run them every time.
- **Timings:** R0 records start-up and re-planning times (`--timing`) for flat, hillside and
  valley. If a chunk makes either more than 1.5 times slower, fix that before publishing.
  Report the numbers in `REVIEW.md` every time.
- **Download size:** about 100 MB at v1.38. Keep it under 120 MB (shrink textures, share
  meshes, or leave unused folders out with `exclude_filter` in `godot/export_presets.cfg`).
- **What you cannot check:** movement, frame rate on Adam's PC, how anything feels with a
  mouse. Say so in each entry; do not guess.

## Publishing (once per finished chunk)
1. Bump `VERSION` in `godot/scripts/main.gd`: next number after the newest (v1.39, v1.40, …)
   with a short name.
2. `godot --headless --path godot --export-release Web`.
3. Commit on `godot-v1`, push, then push `godot-v1:main` (fast-forward; merge if not, never force).
4. Wait for the "pages build and deployment" run for that commit to succeed (`gh run list`).
5. Add a section to `godot/README.md`, notes to `PROGRESS.md` (never delete sections), and the
   entry to `REVIEW.md`.
R0 changes nothing in the game, so it is pushed without a new version.

## REVIEW.md (at the top of the repo; Adam reads it on GitHub)
Newest entry first. Written plainly for a non-developer. Each entry, kept short:
- **Version and name**, and how to see it (which button, layout and ground).
- **One before-and-after picture pair**, side by side in one JPG (about 1600 px wide, under
  300 KB), stored in `godot/screenshots/review/`. A second pair only if it shows something else.
- **What changed**, in two or three lines.
- **Claude's honest read:** what came out well, what looks made-by-code, what got worse.
- **Only you can judge:** the things that need Adam's eye or his PC.
- **Switch:** the button and flag that turn it off.
- **Verdict:** a line left blank for Adam: `Keep / Tweak / Roll back:`
At the very top keep a table of every version with a one-line state, so he can scan it.

## Adam's steer
- His ratings of how the game looks, out of 10: buildings 8, ground and terrain 6, **water and
  shoreline 3**. Graphics matter most. Dream targets: Manor Lords and Corsair Cove. Colour
  anchor: Sheila Alessandrini's stylised Cinque Terre scene (Rio-reference `style-target-v3/`).
- The chunks are in his order of importance. If the run is cut short, what is lost is the
  bottom of the list.
- He has not reviewed v1.23 to v1.38 one by one.

## The checklist

### Stage 1: looks

- [x] (no new version) **R0 · Catch-up review sheet.** Create `REVIEW.md` with an entry for each of v1.23 to
  v1.38, using pictures already in `godot/screenshots/` where they show the build and new
  ones where they do not. Set up the fixed views and record the baseline pictures and timings.
  No change to the game. *Done when* Adam could go through sixteen builds in about fifteen minutes.

- [x] v1.39 **W1 · The shore edge.** Today the sea is a flat sheet (`shaders/water.gdshader`) with a
  fixed shore line and no foam. Make the water know where the land is, from the land's own
  height, so it follows any ground and survives later terrain changes: shallow-to-deep colour
  by depth, a soft foam line where water meets beach and rock, a wet darker band on the sand.
  Works on the valley and in the town scene (harbour, pier, breakwater, boats). The palettes'
  sea colours must still drive it. *Done when* the shore reads as a shore in the sea, beach
  and harbour views in both renderers.

- [x] v1.40 **W2 · Surf, sea bed and movement.** Surf and foam at the cliff foot and round boulders,
  breakwater and pier legs; the sea bed showing through the shallows (`ganges_river_pebbles`
  is in the library); gentle wave movement and foam that drifts; small breaking waves on the
  beach if they can be made to look right. Ideas from the Sea of Thieves technical art talk
  (SIGGRAPH 2018) noted in `claude/later-ideas.md`: colour that brightens at wave peaks, foam
  where objects meet the water. *Done when* a still looks alive, and a few frames a second
  apart show sensible movement.

- [x] v1.41 (reflections of boats still faint; see REVIEW.md) **W3 · PC water pass.** On the PC renderer: reflections, depth and light on the water
  tuned in the PC stills, with the browser version kept working. Compare against the water in
  the reference photos and Sheila's scene. *Done when* the PC water views are clearly ahead
  of v1.38 side by side.

- [x] v1.42 (wall face itself little changed; see REVIEW.md) **H1 · Hillside kit pieces: bases.** Replace the code-drawn stone under hillside houses
  (v1.24) with Blender-made kit pieces in the kit's conventions (`tools/kit/`, `kit.json`,
  slots, pivots): battered rubble base runs that tile and stretch with the bays, the stone
  band, cellar door, vent. Use the stone textures in the library. *Done when* the hillside
  close-ups show no code-drawn boxes under the houses.

- [x] v1.43 (yard walls not done; upper door rule fires in no test town; see REVIEW.md) **H2 · Hillside kit pieces: steps and doors.** Thresholds, landings, side flights of
  steps, yard retaining walls, and an upper-floor door bay (v1.26 has none, so a house on two
  lanes cannot have a door on its upper lane). *Done when* doors above the lane and
  second-lane doors use kit pieces.

- [x] v1.44 **P1 · Palettes on the piazza scene.** The **Colours** button and `--palette` work in
  the town scene as they do on the paths test. Do not change any palette or the default.
  *Done when* stepping through all seven and back gives the same picture as starting fresh.

- [x] v1.45 (correct but sparse; see REVIEW.md) **F1 · Plants on the houses.** Place the plants pack (`data/kit_plants.json`, fit
  details under `placing`; notes in `claude/plants-pack-2026-12-10.md` and
  `tools/kit/props/PLANTS.md`) by rule: flowered window boxes in place of the plain one, sill
  pots, balcony rail boxes and balcony pots, doorstep pots, wall pots. Amount follows the
  house's wealth band (poor: none or few; middle: some; rich: many). Nothing blocks a door or
  window. Flower and pot colours vary per house. Adam loves lots of colourful pots: his
  favourite reference is `facades/FAVOURITE-courtyard-bougainvillea-colourful-pots.jpg`.
  Give small pieces a distance cut-off (Godot's visibility range) and share meshes for
  identical ones; report objects and triangles drawn in the town views before and after.
  *Done when* a street looks lived-in and the counts are reported.

- [x] v1.46 **F2 · Plants in yards and squares; textured props on the market.** Pot clusters, urns,
  potted trees and step pots in back yards, courtyards, on stair lanes and round the piazza,
  by rule (density, slope, clear of doors and routes), fitting in with the v1.32 yard things.
  Swap `display_focaccia_tex` and `linen_bolts_tex` in on the piazza market.
  *Done when* yards and the piazza are dressed and the market shows the textured pieces.

- [x] v1.47 **T1 · Rock, pebble and dry-stone textures.** The valley's rock is colour worked out in
  code; `field.gdshader` has textures for scrub, dry earth and soil only. Put real textures on
  the cliffs and steep rock (`cliff_side`, `seaside_rock`, `rock_face_03`, `Rock034`,
  `Rock060`), boulders (`rocks_ground_06`), the beach (`ganges_river_pebbles`) and the terrace
  wall faces (`stone_wall`), projected so they do not stretch on steep faces, in the way v1.36
  did the ground (two sizes against tiling, colour kept). Fix the shaded terrace walls that
  go near-black. *Done when* the cliff, beach and terrace views are textured and no wall is
  a dark slab.

- [x] v1.48 (no separate end pieces: walls taper to the ground) **T2 · Terrace walls as pieces.** Dry-stone wall pieces made in Blender (runs, ends, a
  capping course, steps up between terraces) placed along the terrace lines in place of flat
  faces. Terraces stop cleanly at the town: no strip running into a house wall, no thin spikes
  near the valley floor. *Done when* terraces look built close up and hold together from the sea.

- [x] v1.49 **T3 · Low vine rows.** Rows of low vines on the worked terraces, in place of the
  painted green rows. Vines only: no trees, no olives. Built so many rows are cheap to draw
  and thin out with distance. *Done when* the terraces read as vineyards from the town and
  from the sea.

- [x] v1.50 (ledges kept on the third try; gullies, fallen blocks and higher ridges not done) **T4 · Cliff shapes (risky; up to three tries).** Rock pieces made in Blender (faces,
  ledges, gullies, fallen blocks) set along the coast over the smooth ground, textured as in
  T1, and higher ridges so the valley stops reading as dunes. Keep a try only if it clearly
  beats the published cliffs in the fixed views; otherwise drop it and say so. The rules
  (houses, lanes) must still see the same ground.

- [x] v1.51 (rust only where a balcony rail meets the wall, not below the slab) **S1 · Staining.** First the check Adam asked for: render the same house front with its
  windows, shutters and doors hidden, beside the normal one, and keep the pair in `REVIEW.md`
  (he noticed the blank back of a wall looks more weathered than its front). Then make the
  wall paint know where the openings are: streaks from sill ends, patches sized to fit between
  windows, peeling at the foot, at corners and under the eaves, rust below iron; stronger on
  fronts than on blank walls; tied to wealth (rich near clean, poor patchy). The rules are in
  `claude/later-ideas.md` under "Windows and weathering". Staining only: no window variety, no
  painted decoration.

### Stage 2: households (only after every Stage 1 chunk is ticked or skipped)
Read `claude/game-framework.md` first; it is the design. `claude/handoff-2026-12-10-v1.35.md`
lists how the uses and growth builds differ from it. This is a first slice: no goods, no
production chains, no trade, no coin, no town levels. All numbers are guesses in data files.

- [x] v1.52 **G1 · Household rules, no drawing.** A new rules script and data file: one family per
  home floor; household levels 1 and 2 from the framework; needs for level 1 (water, food,
  fuel, faith) and as much of level 2 as needs no goods; "in reach" measured in climbing
  effort along lanes, not metres; wealth = the share of the current level's needs met; bands
  poor under 30%, getting by 30 to 79%, prosperous 80% and over; a household at 100% moves up
  a level; households never drop a level. Script tests that set up small towns and check the
  results. No change to what is drawn. *Done when* the tests pass and a `--households` print
  lists each family's needs and wealth.

- [x] v1.53 **G2 · Things to place.** Simple stand-ins the player places with a click, using
  existing kit pieces where they exist (`shrine.glb`, the fountain and well props, a market
  stall, a wood store): fountain (water), shrine (faith), market stall (food), wood store
  (fuel). Each supplies without limit for now. Springs as fixed spots on each ground, with the
  framework's setting: wells only on springs by default, a switch to allow them anywhere.
  A view that shows each house's reach to each service. *Done when* placing a fountain
  visibly changes which houses have water.

- [x] v1.54 **G3 · Wealth shows, and growth has a reason.** Each house's wealth band comes from its
  households (not random) and drives the look it already has: plaster condition, shutters,
  and the amount of plants from F1. Growth (v1.34) is driven by how well the town meets
  needs, not by the clock; family floors follow household level (one at level 1, up to two at
  level 2). A small panel showing families, needs met and bands. Off by default behind a
  "Households: on/off" button, because it changes how the test towns look. *Done when* a
  town with a fountain and shrine near some houses and not others shows the difference.

## End of each session
Final message, and the same in `PROGRESS.md`: which chunks were finished (with versions),
which is in progress and on which branch, what was skipped and why, the live link
https://adamglenwines-beep.github.io/Rio/godot-web/ with the label Adam should see, and a
pointer to `REVIEW.md`.
