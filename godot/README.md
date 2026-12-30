# Borgo: Godot test scene (V1)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

A small, flat, hand-laid Ligurian scene to judge the look in a real engine before moving the
game: a round piazza with a fountain, one lane, and six houses. No generator, terrain, sea,
trees or gameplay. Built with Godot 4.8 (since v1.533; v1.532 and older: Godot 4.7.2).

## See it
- **Browser:** https://adamglenwines-beep.github.io/Rio/godot-web/ (uses Godot's simpler
  "Compatibility" renderer, so it is flatter than the PC version).
- **On a PC (the view that counts):** download Godot 4.8 (free, no install) from
  https://godotengine.org/download, choose Import, pick `godot/project.godot`, then press F5.
  This uses the full Forward+ renderer. Since v1.6 the PC version has its own lighting set-up:
  real bounced light (SDFGI), contact shading (SSAO + SSIL), reflections on the water (SSR) and
  ACES tonemapping. The "Lighting: new / old" button switches between it and the original.
  The browser build cannot run these effects and keeps the original lighting.
- Drag to look around, right-drag or WASD to move, wheel to zoom, keys or buttons 1–6 for views.

## How it is made
- Everything is built in code when the scene starts. `scripts/main.gd` lists the six houses
  (size, floors, colour, which bays have doors, shops and balconies) and places the props.
- `scripts/house.gd` builds a house: walls with real recessed openings, stone surrounds, louvred
  shutters, balconies on corbels, plinth, string course, quoins, cornice, tiled hip roof.
- `scripts/props.gd`: pots, fountain, benches, lanterns, washing lines, awning, bougainvillea.
- `shaders/plaster.gdshader`: one limewash tint per house with tone varying inside each wall
  (mottling, faded patches, damp at the foot, brick showing where plaster has gone).
- `shaders/roof.gdshader`: stylised terracotta barrel tiles.
- Textures are from the CC0 library in `assets/textures` (ambientCG / Poly Haven), resized.

## Checking the look from the command line
`godot --path godot -- --shots=/some/folder` saves one PNG per preset view and quits.
`godot --headless --path godot --export-release Web` rebuilds `godot-web/`.

## Parallax (v1.7)
The paving (`ground.gdshader`) and rubble stone (`plaster_tex.gdshader`, where the set has a
`_h.jpg` height map) slide their texture by height so stones look raised and joints sunk.
The "Parallax: off / simple / deep" button switches between none, offset limiting (one extra
lookup) and occlusion (steps along the view ray). PC starts on deep, the browser on simple.
It fades out between 18 m and 45 m from the camera. Views 24-26 are close-ups for judging it.
`--parallax=0|1|2` sets it in screenshot mode.

## Day and night (v1.8)
`_apply_time()` in `scripts/main.gd` drives everything from one number, the hour (0-24): sun
position and colour, sky and fog colours, shade brightness, a dim moon, lamp glow, lit windows,
and a real light at every lamp (lamps record their positions in `Props.lamp_points`).
The bar at the bottom has a slider, a "Play day" button (24 hours in 90 seconds) and presets.
The scene starts at 10:20, where the sun sits exactly where it did before v1.8.
`--time=18.2` sets the hour in screenshot mode; `--ui` keeps the buttons in the shot.

## Afternoon light, sky and haze (v1.9)
- The scene opens at 15:25 (`START_TIME`): sun about 30 degrees up, coming from the west, warm.
- `shaders/sky.gdshader` replaces the plain gradient sky: glow around the sun, soft clouds,
  stars at night and two ridges of distant hills on the landward side. `_apply_time()` sets its
  colours each hour.
- PC build only: aerial perspective (far things take the sky's colour) and thin volumetric fog.
- Colour grade (cooler shadows, warmer highlights) with a "Grade: on / off" button, and a
  "Tone: ACES / AgX / Filmic" button on PC. `--tone=0|1|2` and `--nograde` in screenshot mode.

## Crooked houses (v1.11)
Houses are still built ruler-straight, then bent just before the mesh is made, so everything on a
wall (windows, shutters, trim, balconies) moves with it.
- `scripts/crook.gd` holds the bend for one house: a slight lean, walls that undulate and spread
  at the foot, rounded corners, a ridge that sags and eaves that wave. Each house gets its own
  from its `seed`. All the amounts are at the top of that file and in `Crook.for_house()`.
- `scripts/mesh_builder.gd` applies it in `commit()`: long triangles are first cut where a
  straight edge would miss the bend by more than a few millimetres; small parts (slats, pots,
  quoins) are simply moved whole. All four walls are cut at the same heights so corners stay sealed.
- `scripts/house.gd` also nudges each window and door a little off its grid position and lets
  shutters drop on their hinges.
- Lanterns, washing lines, pots and climbers near a wall follow it (`_bend_props()` in `main.gd`).
- The "Crooked: off / gentle / normal / storybook" button rebuilds the scene at that strength
  (off is exactly the pre-crooked geometry). A house spec can set `"crook": 0.0` to stay straight;
  the parish church does. `--straight` or `--crooked=1.6` set it in screenshot mode.
- Cost: bending is done in script at start-up and adds several seconds to loading (none when
  off). Before/after shots are in `screenshots/v1.11/`.

## Seeing Forward+ in the cloud workspace (no graphics card)
Install the software Vulkan driver (`apt-get install mesa-vulkan-drivers`), then:
`VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 -- --shots=/tmp/shots --views=piazza,overview`
It is slow (about a minute per view). `--views=` limits which preset views are saved and
`--basic` forces the original lighting. `screenshots/forward-plus/` holds before/after pairs.

## Building kit: first window bay (v1.10)
- `tools/kit/make_bay.py` builds a 2.4 m window bay in Blender (installed as the `bpy` Python
  package, no interface needed) and writes `godot/kit/bay_2400_ground.glb` (3.3 m) and
  `bay_2400_upper.glb` (2.95 m). Run `python3 tools/kit/make_bay.py --render /tmp/out` to also
  render previews. Kit rules are in `DESIGN.md` under "Building kit".
- Each .glb has three nodes: `Bay` (wall with recessed opening, painted surround with a cap,
  stone sill, two-casement frame with glazing bars, glass), `ShuttersOpen` and `ShuttersClosed`
  (louvred leaves with iron hinges). The game shows one shutter node per window.
- In the scene: three copies of one house stand to the left of the yellow house, facing the sea
  (views 28-31). "Drawn in code" is built like the other houses; "Kit" uses the bay pieces on its
  front; "Kit stretched 7%" is 7.7 m wide to show the largest stretch the rules allow.
  `House.build()` accepts `"kit_sides": ["front"]` to leave a side's wall to kit pieces while
  keeping plinth, string course, cornice and quoins.
- `_kit_mats()` in `main.gd` fills the pieces' named material slots: the house's plaster shader
  for `Plaster`, and plain colours for the rest (the .glb colours are previews only).

## Building kit: more bays (v1.12)
- The kit scripts are now `tools/kit/kit_common.py` (shared numbers and helpers), `parts.py`
  (shapes), `make_kit.py` (the list of pieces) and `preview.py` (test renders).
  `python3 tools/kit/make_kit.py` rebuilds every piece in `godot/kit/` and the piece list in
  `godot/data/kit.json`; add `--render /tmp/out` for preview sheets, `--only window` for some.
- `data/kit.json` lists every piece (file, nodes, width, height, level, wealth versions, slots)
  and, under `rules`, how they are used. `scripts/kit.gd` loads it and shares one mesh between all
  copies of a piece; `scripts/facade.gd` chooses pieces.
- Bays (2.4 m and 1.8 m, ground 3.3 m and upper 2.95 m): `window`, `windowsmall` (top floors),
  `balcony`, `plain`, `door` (plank door, stone surround, fanlight), `archdoor`, and 2.4 m only
  `shop` and `boat` (boat-store arch). Each bay has three surround nodes: `SurroundPoor`,
  `Surround`, `SurroundRich`; ground bays also have `Plinth`.
- Shared add-ons: `shutter_<width>x<height>` (nodes `ShutL_Open`, `ShutR_Open`, `ShutL_Closed`,
  `ShutR_Closed`, and the same with `_Poor` for rough plank leaves), `windowbox`, and `trim_2400` /
  `trim_1800` (string course and three cornices).
- Slots added: Door, Stone, Terracotta, Plant, Flower, Wood, Cloth, Lamp.
- In the scene: a sample wall with every bay far to the left (views 32–35).

## Building kit: corners, composer and a kit street (v1.13)
- **Corner pieces** for 90, 105, 120 and 135 degree corners (`tools/kit/corners.py`), with quoins
  and mitred plinth, string course and cornice. Straight trim runs in `trim_2400` / `trim_1800`.
- **Façade composer** `scripts/facade.gd`: fills a wall of any length from about 4 m with 2.4 m
  and 1.8 m bays (one stretch factor per wall, at most 7%), then chooses doors, arches, balconies,
  window boxes and shutter states by the rules in `data/kit.json` → `rules`.
- **Kit house** `scripts/kit_house.gd`: a whole house from a footprint, kit pieces only (roof and
  chimney are still drawn in code). Rounds plot corners to the nearest allowed angle.
- **House A** in the piazza is now a kit house. Views 32–33: the kit one beside a code-drawn twin.
- **Kit street**: six kit houses by the quay, one five-sided. Views 34 (whole street), 35
  (harbour fronts), 36 (the bend), 37 (up the lane), 38 (wedge between houses), 39 (from above).
- `scripts/filler.gd` fills leftover wedges by what they touch.
- Pictures in `screenshots/kit/v1.13-*.jpg`.

## Building kit: wealth, fixings and look (v1.14)
- **Wealth** (poor / middle / rich) now drives surrounds, shutter type, plaster wear, paint fade
  and wear, trim, balconies and flowers. Views 43–45 show one house three ways.
- **Fixings** (`tools/kit/fixings.py`): drainpipes and gutters, wall lamp, pots in four sizes,
  washing lines, wall shrine; placed by the rules in `data/kit.json` → `rules.fixings`.
  Views 40 (harbour front), 41 (lane, with the shrine and washing), 42 (eaves and gutters).
- **Baked shading** in every piece's vertex colours (`bake_ao` in `tools/kit/kit_common.py`).
- **Painted wood shader** `shaders/painted_wood.gdshader` for shutters and doors.
- Views 46–49 are now the wall with every bay.
- Pictures in `screenshots/kit/v1.14-*.jpg`.

## Prop kit in the scene (v1.15)
The props made in Blender by the tandem run (`tools/kit/props/`, 42 files in `kit/props/`,
listed in `data/kit_props.json`) are now loaded and placed. Nothing older was removed: the
code-drawn boats, benches and fountain are still there for comparison.
- **`scripts/prop_kit.gd` (`PropKit`)** reads `kit_props.json` and places a prop with
  `PropKit.add(parent, id, position, yaw, variant, colours)`. `variant` picks the child to show
  (`Fill0`–`Fill2`, `Open`/`Closed`, `Afloat`/`Beached`, ...). `colours` repaints a slot for
  that copy (for example `HullPaint` and `HullTrim` per boat). Materials are shared per slot
  and colour, and use the baked shading in the vertex colours.
- **Sea inside a floating boat.** The boat's `WaterMask` mesh is not drawn. Instead the water
  shader is told where each floating gozzo is (`boats`, up to 12) and the hull's width along its
  length (`hull`, read from the WaterMask mesh), and leaves the sea out inside the hull.
- **Every prop in rows** (`_prop_row()` in `main.gd`), with names, on empty ground behind the
  town: view 50 is all of them, 51–57 one row each (street furniture, stockpiles, goods,
  harbour gear, the gozzo).
- **Props in the scene** (`_prop_dressing()`): four gozzi moored west of the pier with stern
  lines to bollards and one hauled out on rollers (views 58–59), nets, pots, traps and fish
  crates on the quay (60–61), lamp posts, well, trough, café tables, benches and planters on
  the piazza (62–63), and a kerbed storage yard with a gate east of the olive press where the
  stockpiles show different fill levels (64).
- The new lamp posts light up at dusk like the older lamps.
- Pictures in `screenshots/kit-props/v1.15-*.jpg`.

## Painted walls (v1.16)
Walls only; roofs unchanged.
- `shaders/plaster.gdshader` now has a painted look (function `painted()`): a muted version of
  the house tint, deeper towards the foot and sun-bleached towards the eaves, broad brushy
  clouds of chalky and deeper colour, repainted rectangles, thin rain streaks below the eaves
  (stronger on worn walls) and a damp, slightly green foot. Fallen plaster with brick showing
  is kept.
- One setting switches every wall: the shader global `wall_paint` in `project.godot`
  (0 = plain v1.15 look, 1 = painted). In the scene: the "Walls: painted / plain" button.
  For screenshots: `--plainwalls`.
- House tints in `main.gd` are unchanged; the muting happens in the shader.
- Pictures in `screenshots/walls/v1.16-*.jpg` (before/after pairs, and the browser renderer).

## Slope test (v1.17)
A separate hill west of the kit street (`_slope_test()` in `main.gd`, numbers in the `SLOPE_*`
constants and `SLOPE_ROWS`). Views 65 (both lanes), 66–67 (each lane from above), 68–69
(walking up each lane), 70 (from above at an angle).
- **Two lanes side by side:** stepped (rises 32 cm per metre, one step every half metre) and
  ramped (13 cm per metre, cobbles with pale stone bands). Each is 3 m wide and 30 m long, with
  four kit houses on each side stepping up the hill.
- **How a house meets the slope:** its floor is level, at the height of the lane at its door.
  The door is the uphill bay of the front (`"door_at": "first" / "last"`, new in `facade.gd`).
  The rest of the front is above the lane, on a rubble-stone base that gets taller downhill
  (about 1.5 m on the steep lane, 0.6 m on the ramp). A stone doorstep joins door and lane.
- `"base_y"` in a house spec tells the wall shader where the foot of the wall is, so damp and
  gradient start at the house's own floor.

**What the kit is missing on slopes (the point of the test):**
1. A proper base piece. The base is a plain rubble box: no cellar door, vent or small window,
   no batter, and the plinth band sits on top of it like a shelf.
2. Doorsteps: plain blocks. Needs a kit landing with side steps, and a rail on steep lanes.
3. Ground floors assume flat ground, so shops and boat-store arches cannot be used on a slope,
   and there is no half-buried ground floor (door at the downhill end).
4. Roofs do not know about neighbours: a lower hip roof runs into the taller house beside it.
   Needs roofs that stop at a party wall.
5. The wall of the taller house that shows above its lower neighbour is blank.
6. Nothing behind the houses: no terraces, retaining walls or back yards on the hillside.
7. The stepped lane is one even flight: no landings, no cobbled treads, no drain.
8. Light: in the default afternoon light a 3 m lane between tall houses is dim and blue,
   with little warm light bouncing down from the sunlit walls above.

## Paths and plots (v1.18)
The first gameplay code: draw lanes with the mouse and the land beside them fills with kit
houses. It lives in its own empty flat field, away from the town: the **"Paths and plots test"**
button (top left) switches to it and "Back to the town" switches back. What was drawn is kept
while you switch.

**Using it**
- **Click** the ground to add a point (press and release without moving; dragging still turns the
  camera). The lane curves gently through the points. The white strip shows where it will go.
- **Finish** with Enter, a double-click or a right-click. **Backspace** takes back the last
  point, **Esc** gives up the path.
- Click **on an existing lane** to branch off it or to end on it (a junction). Click the path's
  **own first point** to close it into a loop. The marker turns yellow when a click will snap.
- **Delete a path**, then click a lane. **Clear everything** empties the field.
- **Showing: houses / plots only** swaps the houses for flat coloured plots, to judge the plot
  shapes without the kit: tan = along an open lane, blue = one house right through a shallow
  block, orange = two rows back to back, green = round a courtyard, red = cut shallower to fit.
- Four **ready-made layouts** (one curved lane; three depths of block; a small village; awkward
  shapes) show the same things the screenshots do.

**How it works**
- `scripts/plots.gd` (`Plots`) holds the rules and draws nothing: smoothing the clicked points
  into a lane, finding house plots, the size rule, what each wall looks onto, and which ground is
  enclosed. `scripts/plot_field.gd` (`PlotField`) draws the result and turns clicks, keys and
  buttons into calls on it. Every number is in `data/plots.json`.
- **Lanes** are 3 m wide. Bends are rounded by averaging 3 m of lane either side.
- **House plots** are rectangles. The rules walk along each edge of each lane and try a house of
  a random frontage (4.8 to 7.6 m); if it would stand on a lane or another house it is tried
  shallower, then narrower, then a little further along. A leftover too small for a house (under
  4 m) is taken up by widening the house before it (up to 9.6 m).
- **The size rule** looks at how deep the land is behind the front before the next lane:
  up to 10 m, one house runs right through and fronts both lanes; up to 14 m, two rows back to
  back, half each; deeper, houses 6.6 to 7.8 m deep round the edge and a shared courtyard (at
  least 4 m across) in the middle. With no lane behind within 24 m, a plain row.
- **Closed blocks** are found by flooding the open ground in from outside; whatever the flood
  cannot reach is enclosed, and gets yard paving. Gaps between neighbouring houses get paving too.
- **Walls** facing another house are blank party walls; a wall on a second lane gets windows; the
  back of a through house gets a second door.
- Everything is planned again after each change. A house keeps its look as long as its plot does
  not move, so only the part of the town near the change reshuffles.
- For screenshots: `-- --plots=blocks` (or `curve`, `village`, `awkward`) starts in the field with
  that layout; `--flatplots` shows plots only; `--cam=name,x,y,z,yaw,pitch,dist,fov` adds a view;
  `--clicktest` sends pretend mouse clicks through the drawing tool and prints what happened;
  `--timing` prints how long the rules and the houses took.
- Pictures in `screenshots/plots/v1.18-*.jpg`.

**What is rough (first version)**
1. Roofs still do not know about neighbours (slope-test point 4), and with 60 to 110 houses
   packed together it shows everywhere: hips run into taller walls and into each other.
2. Houses are only ever rectangles. Round a bend they fan out and leave wedge gaps (paved grey);
   the kit's angled corner pieces are not used yet.
3. Inside bends and block corners produce some very small houses (about 4 m by 4.2 m), and
   corners of blocks can leave a gap of up to about 4 m.
4. Where two lanes meet at a sharp angle the thin wedge between them is left as bare ground.
5. Courtyards are empty grey paving. Very deep blocks simply get a very large courtyard.
6. Lanes are always smoothed, so a crisp right-angle corner needs two separate paths.
7. No moving a point after it is placed, and no undo for a finished path except deleting it.
8. Filling about 110 houses took about one second in the cloud workspace; in the browser expect
   a visible pause. Frame rate with that many kit houses is not measured.
9. On the PC renderer a 3 m lane between three- and four-storey houses is very dark in the
   default afternoon light (slope-test point 8, now worse because both sides are built up):
   compare `v1.18-blocks-lane.jpg` (browser renderer) with `v1.18-blocks-lane-pc-renderer.jpg`.
   The Noon button helps; the real fix is a lighting job.

## Shared walls and the wedge house (v1.19)
The second run of paths and plots, after Adam compared v1.18 with a real Riomaggiore street
(houses there are irregular four-sided shapes that share their side walls) and asked for a
Flatiron-style wedge house, used sparingly, made with new kit pieces.

**Shared walls**
- A house plot is no longer a rectangle. It is a four-sided shape: a straight front on the lane,
  a back wall parallel to it, and two side walls that run straight back from the lane. Because
  each side wall is shared with the neighbour, a row follows a bend with no gaps: plots are
  wider at the back on the outside of a bend and narrower on the inside.
- On the inside of a tight bend the sides close in on each other, so the house is made shallower
  until its back wall is at least 2.4 m wide (`back_min`).
- The first and last house of a row get a side square to their own front, so the exposed corner
  is a right angle and takes the kit's 90 degree corner piece.
- If a shared-wall plot will not fit, the old rectangle is still tried. Gaps only remain where a
  row is broken, and those are still paved.

**Terrace houses** (`KitHouse.build` with `"terrace": true`)
- Kit bays go on the straight walls as before. A corner piece is used only where both walls are
  open to view and the angle is one the kit has (within 5 degrees); at a shared wall the two
  walls simply meet, at any angle.
- The roof (`KitHouse.roof_polygon` with `eaves`) has eaves on the front and back only and a
  plain gable at each side, flush with the shared wall, so neighbouring roofs no longer run into
  each other. The side wall is carried up to the roof line.

**The wedge house** (`Plots._wedge_houses`, numbers under `wedge` in `data/plots.json`)
- Where two lanes meet at between 15 and 75 degrees, the tip between them gets one house: a
  blunt nose 3 m wide facing the junction with a door and a balcony over it, a long front on
  each lane, and square ends for the rows behind to join. Four or five storeys. The ground in
  front of the nose is paved.
- `chance` is the "sparingly" number: 1 means every junction that could have one gets one (the
  setting for now, so they are easy to find), 0.3 would mean about one in three, 0 none.
- The two nose corners are picked from the kit's corner angles so that together they make the
  angle between the lanes. Two new corner angles were made for this, **100 and 112.5 degrees**
  (`corner_100_*`, `corner_112_*`, built by `tools/kit/corners.py`; listed in `kit.json` as
  `corner_angles_sharp` and used only by terrace houses, so the kit street is unchanged). With
  them, any angle from 15 to 75 degrees is matched to within about 4 degrees.
- No separate nose piece was needed: the nose is an ordinary 2.4 m bay with a door, and the
  rules put a balcony on the first floor above it.
- The roof has eaves on the nose and both long fronts (a hip over the nose) and gables at the back.
- Plot colour in "plots only": purple.

**Checked** with the four ready-made layouts (the "awkward" one now has a second sharp junction),
as plots and as houses, and the pretend-mouse test. Pictures: `screenshots/plots/v1.19-*.jpg`
(`v1.19-wedge-nose.jpg` is the wedge house from the junction).

**Better than v1.18:** no wedge gaps along bends; far fewer tiny houses; roofs no longer clash;
sharp junctions get a building instead of bare ground. Working out the plots is slightly faster.

**Still rough**
1. A taller house shows a blank side wall above its lower neighbour (slope-test point 5).
2. Gable ends that are open to view (the end of a row) have few or no windows and no trim along
   the roof edge.
3. Where a row is broken (junction mouths, block corners) the corners are still not angled; the
   kit's 105 to 135 degree corner pieces are used only on wedge noses so far.
4. The inside of a tight loop is still a jumble of small houses.
5. A wedge house at a very sharp junction (15 to 20 degrees) stands 8 to 12 m back from the
   point, leaving a long thin paved tip.
6. Lanes are assumed straight where they meet. If one curves hard right at the junction, the
   wedge house is skipped.
7. Courtyards are still empty paving; lanes are still dark on the PC renderer; no moving points.

## Filled gaps (v1.20)
Third run of step 3, flat ground. Adam marked up 2D plans of the four ready-made layouts: too
much land was wasted near junctions, behind houses between two lanes and inside tight loops,
and slivers showed between house fronts and the curved lane edge. A rough fill was first tried
in a scratch script as 2D sketches, which he approved; this is that fill inside the game.
All of it is in `scripts/plots.gd` ("filling the gaps") with its numbers in `plots.json -> fill`.
- **Stretched backs** (`_stretch_backs`): each back corner of a house runs on along its side
  wall when there is a lane within 6 m or another house within 4 m behind it. Houses grow a
  quarter metre at a time, taking turns, so two facing houses meet in the middle. The back wall
  can end up slanted. No corner may get sharper than 68 degrees.
- **Pockets** (`_fill_pockets`): what is still left over and narrower than about 5 m is found
  on the half-metre raster (grow everything built by 2.6 m, shrink it again). Each pocket's
  outline has the houses and lanes cut out of it exactly, and each piece then becomes:
  a **new plot** ("infill", teal) if it has 2.5 m of lane frontage and 16 square metres;
  a **piece added to the house beside it** ("annex", a paler shade of that house) if it shares
  1.5 m of wall with it; **paving** if it is a thin strip on a lane; otherwise it stays a yard.
  An annex is built as its own small block in the house's colours, at the house's height from
  8 square metres and one floor lower below that, so the kit only ever sees convex shapes.
  Corners sharper than 35 degrees get their point cut off (a 1.2 m end wall).
- **Aprons** (`_apron`): paving runs 1.4 m out from every wall that faces a lane, cut away
  where the lane already is. This is what fills the slivers on the inside of bends.
- The paved tip in front of a wedge house is left alone.
- "Gap filling: on / off" in the field's panel switches back to the v1.19 plots (`--nofill`).
- Plots-only view: teal = new plot, pale = piece added to a house; the status line counts them
  and the houses that were stretched.
- Cost: the rules for the awkward layout went from about 190 ms to about 320 ms in the cloud
  workspace.
- Pictures: `screenshots/plots/v1.20-*.jpg`, `v1.19-vs-v1.20-*.jpg`.

**What is rough**
1. An annex has its own roof and walls, so from above a house with an added piece reads as
   two roofs. A lower annex leaves a blank patch of the house wall above it.
2. A window of the main house can end up facing into an annex that covers only part of a wall.
3. Triangular and five-sided pieces have corners at angles the kit has no corner piece for;
   there the two walls simply meet.
4. House fronts are still straight, so on the inside of a tight loop paving, not the house,
   closes the gap to the lane.
5. Wedge houses are not stretched; a very sharp junction still has a long paved tip.
6. A stretched house is found again from scratch after every change, like everything else.

## City-builder camera and see-through buildings (v1.21)
Adam's choices: city-builder controls; the camera should turn round what he is looking at on
the ground, never go under the ground and not end up inside buildings; a blocking building
becomes a see-through ghost; this also applies to whatever hides the ground under the mouse.
- `scripts/orbit_camera.gd` (rewritten). WASD or arrows move, Q/E turn, R/F tilt, middle-drag
  turns and tilts, right-drag moves, the wheel zooms towards the mouse pointer, Alt + left-drag
  turns for a mouse with no middle button. The left button is free for drawing.
- The turning point is always the spot on the ground in the middle of the screen. Tilt is kept
  between almost straight down and 8 degrees; the camera stays 1.6 m above the ground; zoom is
  4 to 160 m. Movement is eased. A numbered view is shown exactly as written until the first
  move, which is why the walking views can still look level.
- `scripts/view_fader.gd` (new). A building between the camera and the middle-of-screen spot
  becomes a faint box with darker edges; the real building stops being drawn but still casts
  its shadow. This applies only when zoomed in closer than 60 m, so an overview stays whole.
  In the path-drawing field the same applies to whatever hides the ground under the pointer,
  at any zoom. A building the camera is inside or within 1.2 m of is hidden altogether. The
  building being looked at is never ghosted. Ghosts linger a quarter of a second.
- Covered: every kit house and code-built house. Not covered yet: churches, harbour buildings,
  the pier and props standing on the ground.
- "See-through buildings: on / off" button; `--nofade`; `--mouse=x,y` gives a pretend pointer
  position for screenshots.
- The ghost is a switch, not a gradual fade.
- Pictures: `screenshots/plots/v1.21-*.jpg`.
- **Not judged by anyone:** how the camera feels. That needs Adam's mouse.

## First run on a hillside (v1.22)
Step 3b of the work order, first run, done unattended with Claude's own choices (Adam asked
for the next job on the list with the recommended choices). "Ground: flat / hillside" in the
field's panel switches; what was drawn is kept (`--hill` for screenshots).
- **The hill** (`PlotField.height`): rises to the north, steeper the further up (about 13 cm
  per metre in the middle of the layouts, 28 at the top), and gently to both sides, so the
  middle is a shallow valley. One fixed shape, not editable.
- **The plots are still worked out on the map.** `plots.gd` knows nothing about height; the
  hillside is applied in `plot_field.gd` afterwards (`_lane_heights`, `_floors`, `_draw_bases`).
- **Lanes** are level from side to side, at the height of the highest ground under them, with
  a rubble retaining wall on the low side. Height is evened out over a few metres. A joining
  lane eases to the height of the lane it joins over 6 m. Where a lane rises more than 20 cm
  per metre it becomes stone steps, one every half metre; otherwise cobbles.
- **Houses** follow the v1.17 slope-test rule: a level floor at the height of the lane at the
  door, the door at the uphill end of the front, and a rubble base from the floor down into the
  ground on the downhill side. A piece added to a house shares that house's floor.
- Paving follows the lane beside a lane and the ground elsewhere. Drawing, the preview, the
  camera (turning point, height limit) and the see-through ghosts all follow the ground.
- Pictures: `screenshots/plots/v1.22-*.jpg`.

**What is rough (first run, expect several more)**
1. The base is still the plain rubble box of v1.17 (no cellar door, batter or proper plinth),
   and there are no doorsteps or landings.
2. On the uphill side the ground simply runs into the back wall; ground-floor windows there
   can be half buried. No half-buried ground floor, no terraces or retaining walls behind.
3. A house that fronts two lanes takes its floor from the front one only, so its back door
   can float above or sit below the other lane.
4. Neighbours' floors step by whatever the lane does; window lines do not line up and a
   taller wall shows blank above a lower roof (as on flat ground).
5. Courtyard paving follows the raw ground, so a courtyard on a slope is a tilted sheet.
6. Steps are one even flight with no landings; the change between cobbles and steps is abrupt.
7. The plot rules ignore steepness: the same houses are planned on a cliff as on a field.
8. The four layouts were drawn for flat ground. Nothing here has been drawn for the hill.

## Hillside: the uphill side (v1.23)
Second hillside run, the first of an unattended overnight series (10 Dec 2026): one rough point
per build, each published under its own version so any can be rolled back.
- **Back yards cut into the hill** (`PlotField._uphill`, `_draw_backyards`). Where the hill
  stands more than 35 cm above a house's floor against a wall that is open (not a lane front,
  not a shared wall), a level yard 2.4 m deep is cut behind that wall at floor level, paved,
  with a rubble retaining wall and stone cap along the back and both ends. The wall stands
  45 cm above the hill and at least 90 cm above the yard. The yard is shallower if a lane or
  another house is in the way (at least 1.4 m).
- **Buried floors.** Where there is no room for a yard, or the cut at its back would be more
  than 3.4 m high, the hill runs up to the wall and every floor whose foot is more than 60 cm
  below the ground gets no openings on that wall (`"buried"` in a wall's options, read by
  `facade.gd`).
- **The ground is not drawn where it has been dug out:** `field.gdshader` reads a top-down map
  (`cut_tex`, quarter-metre squares) that `PlotField` fills in.
- Numbers: `plots.json -> hill`.
- Pictures: `screenshots/plots/v1.23-uphill-before-after.jpg`.

**Rough**
1. The yards are empty paving; neighbours' yards sit side by side at different levels with a
   wall between, which is right, but there are no steps, doors or pots.
2. A back door is not added to a wall that now has a yard.
3. The camera and the see-through test still use the uncut hill, so the pointer can sit
   slightly above a yard floor.
4. The open hillside above the town is untouched: farm terraces belong to the full-terrain step.

## Hillside: bases and doorsteps (v1.24)
- **The base** under a house on a slope (`PlotField._draw_bases`) is no longer a plain box. It
  leans outward towards its foot (9 cm per metre, 4 cm on a lane so the lane stays clear), and
  a stone band runs along its top wherever more than 25 cm of base shows, so the house's plinth
  no longer sits on it like a shelf.
- **Cellar doors and vents:** on a wall that faces a lane, a plank cellar door with a stone
  frame where at least 1.75 m of base shows (one per wall); where 0.95 to 1.75 m shows, small
  barred vents.
- **Doorsteps** (`_draw_steps`): every door gets a stone threshold. Where the lane is more
  than 8 cm below the floor at a door, a stone landing at floor level and a flight of steps
  along the wall, going down in whichever direction reaches the lane in fewer steps.
- Numbers: `plots.json -> hill.base` and `hill.steps`.
- With `--timing` the game prints where cellar doors and flights of steps went, to aim a
  screenshot camera at them. For close-ups in a narrow lane leave the see-through buildings on.
- Pictures: `screenshots/plots/v1.24-bases-and-doorsteps.jpg`.

**Rough**
1. All drawn in code, not kit pieces: the cellar door is a flat plank door with a frame, with
   no arch and no depth. A kit base piece is still the proper answer.
2. No rail on high landings. Steps can stand in front of a neighbour's door or vent.
3. A few doors are far above their lane (2 m in the worst case seen, a wedge house and the back
   doors of through houses): they get a long flight. Build v1.26 is meant to fix the cause.
4. Landings stick 85 cm into a 3 m lane.

## Hillside: level courtyards and landings (v1.25)
- **Courtyards** (`PlotField._courtyards`, `_draw_courts`). The open ground inside a closed
  block is levelled. If the hill rises no more than 1.6 m across it, it gets one level (the
  middle height). Otherwise it is cut into straight terraces across the slope, about 1.4 m
  apart in height and 2.5 to 12 m wide, each held by a rubble wall. A wall is also drawn where
  a courtyard stands above or below a lane.
- Houses round a courtyard treat its paving as their ground: the base, the back-yard rule and
  the buried-floor rule from v1.23 all measure from it.
- The first try followed the hill's contours and gave saw-toothed terrace edges; the straight
  strips replaced it (both are in the picture).
- **Landings on stepped lanes** (`_lane_heights`): a run of steps is broken into flights of
  eight steps with a level landing 1.5 m long between them.
- Numbers: `plots.json -> hill.court` and `hill.lane_steps`.
- Pictures: `screenshots/plots/v1.25-courtyards.jpg`.

**Rough**
1. Terrace strips only run along the map's two directions (whichever the hill climbs more
   steeply), so in a block that sits at an angle to the slope the walls are not square to it.
2. There are no steps between terrace levels, and nothing in the courtyards yet.
3. Courtyard edges are on the half-metre raster; next to a lane a narrow strip of grass can show.
4. Landings are hard to tell from steps from above: both are pale stone or cobble.
5. Working out the ground on the hill went from about 0.1 s to 0.4 s for the largest layout.

## Hillside: houses on two lanes (v1.26)
- **A house takes its floor from its own lane** (`PlotField._lane_y_on`). Before, a house near
  a junction could take it from a side lane that happened to be nearer, and end up a storey
  above its own door.
- **Doors on a second lane** (`_burial`): a wall on a second lane keeps its door only if that
  lane is within 45 cm of the floor near one end of the wall; the door goes at that end. If
  not, there is no door there: a lane that is lower shows the stone base (with a cellar door
  if tall enough), a lane that is higher hides the lower floors.
- **Burial is now worked out bay by bay**, a metre at a time along every wall that is not
  shared, against lanes as well as the hill. A wall that climbs with its lane has windows only
  where they are above it.
- **Fixed:** the "no windows on buried floors" rule described under v1.23 was never reaching
  the houses (one line of code did not take). It works from this version.
- The longest flight of doorsteps in the test layouts went from ten steps (a 2 m drop) to four.
- Pictures: `screenshots/plots/v1.26-two-lanes.jpg`.

**Rough**
1. A house between two lanes at very different heights really wants a door on an upper floor
   from the higher lane. The kit has no upper-floor door piece, so there is simply no door.
2. Wedge houses still take their floor from the nearest lane at the nose, and their long
   fronts can run well above one lane.

## Hillside: plot rules that know steepness (v1.27)
- `plots.gd` is told the shape of the land through one function (`Plots.ground`, set by
  `PlotField`; not set on flat ground). It still draws nothing and knows nothing about Godot's
  scene.
- Where a house is about to be tried along a lane, the slope of the land 4 m behind the lane's
  edge is measured. Up to 8 cm per metre nothing changes. From there to 30 cm per metre the
  front shrinks towards 72% of its flat-ground width and the depth towards 80%. On moderate
  slopes a house has an even chance of one more floor; on the steepest, at most three floors.
- A front is kept short enough that the lane climbs no more than 1.3 m along it, so houses step
  up a steep lane instead of standing on a tall base at one end.
- Land steeper than 42 cm per metre gets no house. (Nothing on the test hill is that steep
  where the layouts are; the full-terrain step will use it.)
- "Steepness rules: on / off" button on the hillside; `--noslope` for screenshots.
- Numbers: `plots.json -> slope`.
- Pictures: `screenshots/plots/v1.27-steepness-rules.jpg`.

**Rough**
1. Only rows along a lane follow these rules. Wedge houses and the pieces that fill gaps do not.
2. The last house of a row can still be widened into a leftover, past the front-rise limit.
3. The numbers are guesses; nobody has judged them.

## Hillside: a layout drawn for the hill (v1.28)
- A fifth ready-made layout, **"Hill village (for the hillside)"** (`--plots=hillside`): a main
  lane climbing the valley floor, two pairs of lanes running level along the slope either
  side of it, and a stair lane on each side joining the lower level lane to the upper one.
  The level lanes were worked out from the hill's own formula so that they hardly climb.
- Nothing else changed. This closes the hillside list from v1.22: all eight rough points have
  had a first answer (v1.23 to v1.28).
- Pictures: `screenshots/plots/v1.28-hill-village.jpg`.

**Rough**
1. In "plots only" on the hillside, the coloured slabs on the uphill side of a lane are mostly
   hidden inside the hill, so the plan looks emptier than it is.
2. This layout takes about 0.7 s for the rules and 0.75 s for the ground in the cloud
   workspace, the slowest so far.
3. Where the stair lanes meet the level lanes the junction houses are small and awkward.

## Uses: homes, shops and workshops (v1.29)
Step 4 of the work order (zoning), first build. Adam's choice: uses are picked automatically,
with no zoning tool yet, so the look can be judged first.
- **Rules** in `scripts/uses.gd` (`Uses.assign`), content and numbers in `data/uses.json`.
  The file draws nothing and knows only the plots and the lanes.
- **Shops** (the best-scoring fifth of plots): a plot scores for being within 24 m of a
  junction, for standing on a lane that many other lanes join, for being a wedge house, and a
  little for being rich. **Workshops** (a tenth): far from the middle of the town, near a dead
  end, and poor. Everything else is **homes**. Upper floors are always homes.
- A shop or workshop needs a front at least 4.6 m wide, and on the hillside a lane that climbs
  no more than 35 cm along the front (shop fronts need a level threshold).
- **What shows it:** a shop's wide ground-floor bays become the kit's shop fronts (up to two),
  each with a striped awning in the house's shutter colour, and one hanging sign. A workshop
  gets one wide arched doorway (the kit's boat-store arch) with a sign board over it.
- **"Showing"** now cycles houses / plots only / **uses** (sand = homes, red = shop, blue =
  workshop). The status line counts homes, shops, workshops and roughly how many households
  the homes hold (one per floor). "Uses: on / off" switches back to all homes.
- For screenshots: `--uses` (the uses view), `--nouses`.
- Pictures: `screenshots/plots/v1.29-uses.jpg`.

**Rough**
1. There is still no zoning tool and plots still fill at once: this build only decides and
   shows uses. Painting zones and growth over time are the next zoning steps.
2. A use belongs to a plot and reshuffles whenever the plots do.
3. Awnings and signs are drawn in code and all alike; signs are blank. Awnings reach 1 m into
   a 3 m lane and can overlap a neighbour's.
4. Workshops look like boat stores because that is the only wide arch the kit has.
5. Uses do nothing yet: no goods, no customers, no effect on wealth.

## The valley by the sea: first full-terrain run (v1.30)
Step 5 of the work order, first run. Adam's choice: one fixed valley. **This one is rough:**
the town in the valley works, the cliffs do not yet (see below).
- **"Ground" now cycles flat / hillside / valley by the sea** (`PlotField.land`; `--valley`
  for screenshots). What was drawn is kept. The flat ground and the test hillside are unchanged.
- **The valley** (`PlotField.valley_height`, numbers in `plots.json -> valley`): the sea is to
  the south at height 0. A winding valley floor 14 m wide climbs inland from a small beach at
  10 cm per metre; the sides steepen into ridges; from 27 m out the slopes are cut into farm
  terraces 2.4 m high; at the coast the land drops below the water within 14 m.
- **The ground** is built straight into arrays in `main.gd` (`_valley_ground`): one-metre
  squares over the middle 280 m, eight-metre squares beyond, smooth-shaded. The sea is a flat
  sheet with the town scene's water shader.
- **`field.gdshader`** with `relief = 1`: steep ground turns to rock, the shore to sand, and
  the slopes get patches of dark scrub.
- **"Valley town (for the valley)"** layout (`--plots=valley`): a main lane up the valley floor
  from the beach, level lanes along both sides, stair lanes between them and a lane along the
  shore. All the hillside rules (v1.22 to v1.27) and the uses (v1.29) apply as they are.
- Pictures: `screenshots/plots/v1.30-valley.jpg`.

**What is wrong with it (three tries at the shape; the first is the one kept)**
1. **No real cliffs.** Where the ridges meet the sea the land is a smooth pale slope, not a
   rock face. Try 2 (steeper sides) and try 3 (higher headlands) both turned whole hillsides
   into what looked like striped cloth, and were dropped.
2. **Terraces break up at a distance.** Their walls are narrower than the one-metre squares
   of the ground, so the edges are saw-toothed up close and shimmer from the sea.
3. The cause of both: the ground is one smooth sheet. Cliffs and terrace walls need to be
   their own pieces (real walls, rock faces), or a much finer ground. That is the next
   terrain job, and it is a rebuild of this part, not a tweak.
4. Nothing grows: no trees, vines or scrub bushes, only colour. No stream, no harbour works.
5. Terraces are not land the game knows about; a lane drawn across them just runs over them.
6. The ridges are low (about 20 m near the town), so it reads as dunes more than Liguria.
7. Starting the valley takes a little longer (80,000 ground points are worked out at start).

## Terrace walls and cliffs as real shapes (v1.31)
Second run at the valley (step 5). Built after the overnight series, on Adam's "if there is
anything else you can build, please do". One try was enough for the shape; two rounds of
colour tuning.
- **Terraces are cut, not bent.** Until now the terraces were ripples in one smooth sheet of
  one-metre squares, so they broke up at a distance. Now every square on a terraced slope is
  cut along the terrace lines (`main.gd`: `_terrace_tri`, `_clip_k`): each strip is truly
  level, and each wall between strips is its own clean face in dry stone (the rubble
  material, a little darker and warmer). The level strips are drawn as worked land: tilled
  earth with low green.
- **The rules see the same ground.** `PlotField.valley_height` is now made of
  `valley_parts` (smooth height, how terraced, coast) and `terraced`; the ground mesh is
  built from the same two functions, so houses, lanes and bases still meet the ground.
- **Cliffs.** Where the land is high at the coast it now drops in a rock face about 4 m deep
  instead of a 14 m slope (`cliff_width`, `cliff_ledges`, `ledge_riser`), and the coastline
  wiggles (`coast_wiggle`). Rock is now coloured from the side it faces, in uneven beds, so
  cliff faces are not smeared. The beach at the valley mouth is unchanged.
- **Boulders** along the foot of the cliffs (`_valley_boulders`, `plots.json ->
  valley.boulders`).
- Pictures: `screenshots/plots/v1.31-valley.jpg`.

**Rough**
1. Terrace walls in shade are very dark, in full sun very pale; from far off a shaded
   terraced slope reads as a dark slab.
2. Where the slope is steepest the walls are as tall as the strips are deep, so there is
   more wall than land.
3. Terraces fade out near the valley floor in thin spikes, and they do not stop for the
   town: a house built on them still sits on a base, and the strip runs into its wall.
4. Cliff faces are plain sheets of rock: no overhangs, gullies or ledges (three ledges were
   tried and came out as zigzags). Boulders are simple lumps, all one colour family.
5. Nothing grows on the terraces yet (no vines, olives or sheds), and the sea has no surf
   at the cliff foot.
6. Start-up in the valley is a little slower (the ground is cut once, at load).

## Things in the yards (v1.32)
The backs of the houses were bare. Now they are lived in.
- **What:** pots, oil jars, washing lines, log piles, barrels, crates, sacks, casks, stone
  benches, planters, plank and stone stacks, handcarts, and a well in each courtyard that has
  room for one. Homes get mostly pots, washing, logs and benches; shops get crates, sacks
  and barrels; workshops get planks, stone and carts.
- **Rules** are in the new `scripts/yard_life.gd` (no drawing, no scene access) and every
  number and the whole list of things in the new `data/yards.json`: how much room each thing
  needs, how likely it is for each use, how far apart wells stand. Add a line there to add a
  thing.
- **Where:** along every house wall that looks onto open ground (not a lane, not a
  neighbour) where the ground in front is free and level: behind rows of houses, round
  courtyards, and in the back yards cut into the hill. On a hillside nothing is put on the
  raw slope. A washing line runs to the wall opposite if there is one, otherwise to a pole.
- **Drawing** (`plot_field.gd`, `_draw_life`): pots, jars and washing are built in code
  (`props.gd`); the rest are pieces of the prop kit made in Blender (`prop_kit.gd`).
- **"Yard things: on/off"** button; `--nolife` for screenshots.
- Pictures: `screenshots/plots/v1.32-yards.jpg`.

**Rough**
1. Things do not know about doors or windows in the wall behind them: a log pile can stand
   in front of a back door, a washing line can cross a window.
2. Things mean nothing yet: a log pile is not firewood in stock. When goods exist, the
   piles should show what the household really has.
3. Out on open ground behind a single row, washing poles stand in the field with no yard
   wall or fence round them.
4. Re-planning is about 0.1 to 0.2 s slower with things on.
5. Wells are placed by room alone; one big courtyard can get two.

## Choose a use by clicking a house (v1.33)
The first hand tool for step 4 (zoning). `claude/game-framework.md` says the player clicks a
house's ground floor and picks its use; this is that, in its simplest form.
- **"Set a use"** button, then click a house: its ground floor becomes the next use in turn
  (home, shop, workshop; `uses.json -> order`). The click finds the house under the mouse,
  walls and roof included (`PlotField.house_under`), not the ground behind it.
- **Your choice wins** over the automatic one and stays with the house: it is remembered by
  where the house's front is (`Uses.choices`, `choice_reach` 3 m), so it survives re-planning
  as long as a house still stands there. If the lanes change and no house is there, the
  choice rests and comes back if one returns. The status line counts both.
- **The rules can say no** (`Uses.can`): a front too narrow, or a lane that climbs too much
  along it, cannot take a shop or workshop. The status line says why and moves on to the
  next use.
- **"Forget my uses"** makes everything automatic again.
- The rules stay in `uses.gd` (no drawing); the mouse handling is in `plot_field.gd`.
  `--choose=x,z,use` for screenshots. The click test (`--clicktest`) now also clicks a house
  three times with the tool.
- Pictures: `screenshots/plots/v1.33-set-use.jpg`.

**Rough**
1. Clicking cycles through the uses; there is no menu, and no highlight on the house the
   mouse is over.
2. Only three uses. The framework's bottega, cantina, boat store and named workshops are
   not told apart, and a boat store is not limited to houses near the water.
3. The automatic uses are still there underneath. The framework wants uses to be the
   player's from Level 2 on; automatic ones should probably go once households exist.
4. Choices are not saved when the game is closed.

## The town grows (v1.34)
"Homes grow" is the first pillar in `claude/game-framework.md`. Until now every plot was
built to full height the moment a lane was drawn. With growth on, families arrive one at a
time.
- **"Growth: on/off"** (off by default, so earlier builds look the same). On: the town
  starts with 4 families. **"Families arrive: slow / fast / paused"** and **"+ 10 families"**.
- **Each family** takes the cheapest free place: a new small house on an empty plot (ground
  floor plus one floor), or one more floor on a house that is not yet as tall as its plot
  allows. Cost is distance from where the town began (the first point of the first lane)
  plus 28 m for each floor already there, so the town spreads and the middle grows taller.
  One family per upper floor, as the framework says.
- **Rules** in the new `scripts/growth.gd` (no drawing), numbers in the new
  `data/growth.json`. The same number of families always gives the same town.
- **Plots not built yet** show as pale outlines on the ground.
- **Uses, yard things, bases, steps** all follow what is built so far.
- **Speed.** A growth step does not work the plan out again (`refresh(false)`), and on a
  hillside the courtyard levelling and yard paving are kept between steps (they now follow
  the plan, not what is built). A step takes about 0.1 s in the cloud workspace.
- `--grow=N` for screenshots. Pictures: `screenshots/plots/v1.34-growth.jpg`.

**Rough**
1. Families arrive by the clock. Nothing attracts them or holds them back yet: no needs,
   no water, no approval. That is the next real piece of the game.
2. A house next to an empty plot shows a blank shared wall; on a hillside that wall has no
   stone base under it until the neighbour is built.
3. Each step still gives a small hitch (0.1 s); on "fast" it is noticeable.
4. A new floor appears at once: no scaffolding, no building time.
5. The town always starts at the first point of the first lane drawn.
6. Courtyards are paved and get their well before any house stands round them.


## Market on the piazza (v1.35)
Two packs of props made in side chats are now in the game.
- **Market pack** (`tools/kit/props/market.py`, list in `data/kit_market.json`, notes in
  `kit/props/market/README.md`): 13 pieces. Two stalls with striped canopies, a plain table,
  a fishmonger's slab, an umbrella, six table displays (vegetables, fruit, bread, focaccia,
  pottery, wine and oil) with three fill levels each, scales, baskets, a hawker's cart.
- **A small market** stands round the fountain on the piazza: `MARKET` and `_market()` in
  `scripts/main.gd`. Each stall lists what is laid out on its table; displays sit at the
  table-top height (0.84 m), two per table. Canopy colours are set per stall.
- **Goods props** (`tools/kit/props/goods.py`, list in `data/kit_goods.json`, notes in
  `tools/kit/props/GOODS.md`): 17 pieces such as amphorae, firewood, a wine press and an
  olive mill. They are in the labelled prop row only, after the boat.
- `scripts/prop_kit.gd` now reads all three lists.
- Views `market`, `market-greengrocer`, `market-fish-bread`, `market-wine-pots`,
  `market-from-lane`. Pictures: `screenshots/kit-market/v1.35-market.jpg`.

**Rough**
1. Decoration only. Nothing in the game uses a market yet, and the fill levels are fixed.
2. Flat colours with baked shading, like the other props; plain up close.
3. The stalls were placed by hand on the test piazza. Drawn towns get no market.
4. The fruit display is heavy (every fruit is modelled).

## Ground textures, wear and low plants (v1.36)
The open ground of the paths test (flat, hillside, valley) was noise-painted colour. Now:
- **Textures.** Three CC0 sets from `assets/textures`, copied to `textures/` at 1024 px:
  `Ground063` (stony scrub) where the ground is green, `Ground081` (dry stony earth) where it
  is dry, `Ground053` (red-brown soil) on worked terraces. Each keeps the colour and brightness
  the ground had there and adds its stones, grit and some of its own hue. Drawn at two sizes
  (4 m near, 23 m and turned far off) blended by camera distance, against tiling. `_c` is the
  colour; `_nh` holds the normal map in red and green and the height map in blue.
- **Height blending.** Where green and dry ground meet, the kind standing higher at that spot
  wins, so stones stay proud of the earth round them.
- **Wear.** `scripts/ground_cover.gd` paints a top-down map (1 m squares) of trodden ground:
  beside lanes, round houses, in back yards, and more lightly inside closed blocks. The shader
  turns it into pale packed earth. Repainted on every refresh, so it follows growth. It comes
  from where lanes and houses are, not from people walking.
- **Low plants.** Tufts of dry grass, leafy weeds and low scrub, built in code, in 32 m squares
  that are not drawn beyond 120 m (90 m in the browser). None on worn ground, lanes, paving,
  rock, sand or terrace walls. The browser build gets about a third as many. Panel button
  "Ground plants: on/off".
- Numbers: `data/ground.json`. Shaders: `shaders/field.gdshader`, `shaders/ground_plant.gdshader`.
- Flags: `--noplants`, `--nowear`, `--plainground` (old ground, for comparison).
- **These textures must keep mipmaps on** in their import settings: the shader reads each
  set's average colour from the smallest mip. (Fixed numbers for the averages came out about
  twice too dark in the browser renderer and washed the ground out.)
- Pictures: `screenshots/ground/` (before and after pairs).
- Rough: plants are plainly low-poly and cast no shadows; height blending only shows close up;
  wear does not know where doors are; the green rows on terraces are still painted. Not seen
  on the PC renderer; frame rate with the plants on a real PC is unmeasured.

## Colour palettes (v1.37)
The town on the paths test now takes its colours from one of seven palettes, and the panel
button **Colours: …** steps through them while the game runs.
- **Data:** `data/palettes.json`. Each palette may set house walls (with weights), a rare
  accent wall colour, shutters, trim, the three roof tile colours, paving, sea, sky and haze.
  `default` names the one the game starts with: **Sheila**.
- **The seven:** Sheila (measured from Sheila Alessandrini's stylised Cinque Terre scene),
  Sheila with a few pale houses (about one in six), Sheila softer, Sheila with pale houses, Historic earths (the limewash colours in
  `claude/pigments-and-colour.md`), Bolder, and Before (v1.36) which puts everything back.
- **How a house gets its colour:** the layout rules still give each house a colour slot, with
  neighbours in different slots (`scripts/plots.gd`, unchanged). `scripts/palette.gd` spreads
  the active palette over those slots by weight, then varies hue, strength and brightness a
  little per house. The accent (one blue house) replaces the slot colour for about 1 house in 20.
- **Switching** rebuilds the houses in place; the plan, uses and growth are not touched.
- `--palette=id` starts in a palette; `--colours=N` (with `--shots`) presses the button N times
  before the pictures, which is how the live switch was checked.
- **Only the paths test.** The piazza scene keeps its hand-set colours.
- **Not settled.** The palettes are a starting point picked on 10 Dec 2026; Adam has not chosen.
- **Also merged at v1.37:** the `kit-plants` and `kit-textured` asset packs, as files only.
  They are excluded from the browser export (`exclude_filter` in `export_presets.cfg`) until
  something in the game uses them; remove them from that filter then.

## Plants and textured props on display (v1.38)
- The pot plants and balcony flowers pack (`data/kit_plants.json`, 67 variants) and the two
  textured props (`data/kit_textured.json`: focaccia, linen bolts) are now read by
  `scripts/prop_kit.gd` and stand in their own labelled block of the prop display, beyond the
  first block (view `props-plants`, then the last `props-row-N` views). **On display only:**
  no house, balcony, yard or market stall uses them yet.
- Textured slots (`textured_slots` in `kit_textured.json`) keep their own textures and
  roughness; every other slot is still repainted flat as before.
- Pieces whose name ends in `_far` are skipped: Godot makes its own reduced versions
  (`claude/engine-facts.md`).
- The plants' fit details are kept as `PropKit.data.placing_plants` for the placement code.
- Both packs are now in the browser download (about 100 MB in all, up from 83 MB).


## The shore edge (v1.39)
First chunk of the water work (run plan W1). The sea used to be one flat sheet with a ruled edge.
- **The water knows where the land is.** `scripts/shore_map.gd` (`ShoreMap.build`) looks at every
  shape that crosses the water's surface (the ground, boulders, the quay, pier legs, breakwater
  rocks, boat hulls), finds the line where each meets the water, and makes a top-down map of the
  distance in metres from each spot to the nearest such line. It reads the meshes themselves, not
  the valley's formula, so it follows any ground and any later terrain change. Built once when a
  scene starts (`main.gd`, `_shore_bake`): about 0.2 s in the cloud workspace for either scene.
- **`shaders/water.gdshader`** reads the map: a pale shallow colour at the shore, through the
  palette's shallow sea colour, to its deep colour further out; a broken white line where water
  touches land; faint foam lines sliding in close to shore. The palettes' two sea colours still
  drive it. The harbour of the piazza scene uses calmer numbers (`water.json -> town`).
- **Damp sand**: `field.gdshader` darkens the valley's shore up to `wet_height` above the sea.
- The hand-laid white foam patches round the breakwater are hidden while the new shore is on.
- Numbers: `data/water.json`. Button **Shore: new / old**; flag `--oldshore`.
- Pictures: `screenshots/review/v1.39-valley.jpg`, `v1.39-harbour.jpg`; fixed views in
  `screenshots/review/fixed/v1.39/`.

**Rough**
1. The foam and shallows are painted on a flat sheet: nothing moves up and down, no waves break.
   That is the next chunk (W2).
2. The map is made once at start. A house base that a drawn town puts in the water gets no foam
   line, and boats do not drag their foam with them if they ever move.
3. The damp band hardly shows, because the valley's shore is mostly rock-coloured slope, not sand.
4. The map covers 1024 m of the valley's coast and the harbour from x = -116 to 140; beyond that
   the water falls back to its deep colour.

## Surf, sea bed and waves (v1.40)
Second chunk of the water work (run plan W2). All in `shaders/water.gdshader`, on top of v1.39's
distance-to-shore map; the sheet of water itself is still flat.
- **Breaking lines.** Within `break_reach` of any shore, lines of white run along the shore and
  travel in, one every `break_period` seconds: a clean crest at the front, thinning to lace behind,
  broken up along the coast so they are not rings. Because they follow the shore map they wrap
  round boulders, the breakwater and the pier.
- **Surf.** The foam at the water's edge surges out and falls back (`surf`, `surf_period`), at a
  different moment along each stretch.
- **Sea bed.** The library's river-pebble picture (`textures/pebbles_c.jpg`, from
  `assets/textures/ganges_river_pebbles`) shows through the shallows and is lost in the water
  colour by `bed_reach` metres out. It shifts slightly with the ripples.
- **Swell.** Three trains of waves roll towards the land in the open water. They change only the
  light and the colour (tops brighter, troughs darker, a few glints), replacing the old pale
  flecks. From the Sea of Thieves talk: colour that brightens at wave tops, foam where things
  meet the water.
- The harbour uses calmer numbers (`water.json -> waves.town`).
- Numbers: `data/water.json -> waves`. Button **Waves: on / off**; flag `--nowaves` (gives v1.39).
- `--frames=N` with `--shots` saves N more pictures of each view a second apart, to check movement.
- Pictures: `screenshots/review/v1.40-surf.jpg`, `v1.40-movement.jpg`; fixed views in
  `screenshots/review/fixed/v1.40/`.

**Rough**
1. The water does not rise and fall: boats do not bob, the waterline on the beach does not move.
   A wave is a white line sliding over a flat sheet.
2. Every shore gets the same waves: sheltered coves and exposed headlands alike (only the harbour
   has its own numbers).
3. The pebbles are one picture laid flat; under the quay it suggests a shallower harbour than the
   boats need.
4. Three tunings were needed (blobs, then speckle, then this); the foam lace is still plainly noise.

## Pots in yards and on the piazza (v1.46)
- `data/yards.json` has new things from the plants pack: `potgroup` (`pot_cluster`), `urn`,
  `pottree`, `painted`, `bowl`. A thing with `"pivot": "wall"` is stood with its back on the
  wall, facing out. The code-drawn `pots` are now less likely.
- `PlotField._draw_steps` puts `step_pots` up the wall side of a flight of three or more
  doorsteps (`plants.json -> step_pots`, by wealth).
- Town scene: `plants.json -> town` lists pieces placed by hand round the piazza.
- Market: `display_focaccia_tex` in place of `display_focaccia`; `linen_bolts_tex` by the table.
- All of it goes through `HousePlants._put`, so it has a visibility range, casts no shadow and
  follows the Plants switch.
- Pictures: `screenshots/review/v1.46-pots.jpg`, `v1.46-piazza-market.jpg`.

## Plants on the houses (v1.45)
- `scripts/house_plants.gd` (`HousePlants.dress`), called at the end of `KitHouse.build`, reads
  the bays the facade chose and adds pieces from the plants pack with `PropKit.add`:
  `windowbox_flowers`, `sill_pots`, `balcony_rail_boxes`, `balcony_pots`, `doorstep_pots`,
  `wall_pot`. Fit comes from `kit_plants.json -> placing` and the window's own
  `attach.window_box`. Rules and amounts by wealth: `data/plants.json`.
- The facade now records each window's shutter state (`bay.shut<floor>`), since sill pots need
  open shutters. Walls record `ground_pots`.
- On a slope, doorstep pots are added by `PlotField._draw_steps` only for a door level with its
  lane (`HousePlants.doorstep`, once per door).
- Every plant node is in the group `house_plants`; the plain window boxes and old balcony pots
  they replace are in `house_plain`. The switch shows one group or the other, with no rebuild.
- Each piece has a visibility range (`plants.json -> range_m`) and casts no shadow.
- `--timing` with `--shots` now prints objects, triangles and draw calls for each view.
- Off: button "Plants: on / off", `--noplants`, `plants.json -> on`.
- Not covered: the older hand-built houses in the piazza have no kit bays, so they get nothing.
- Pictures: `screenshots/review/v1.45-houses.jpg`, `v1.45-piazza.jpg`.

## Palettes in the town (v1.44)
- The town scene has a **Colours** button; `--palette=id` and `--colours=N` work there too.
- Houses: `main.gd -> _pal(spec)` gives a hand-placed house the active palette's wall, trim and
  shutter colours (`Palette.look`). Houses take colour slots in the order they are built.
  Photo-walled houses (tint white), churches and the "other buildings" are left alone.
- Roofs, paving, sea, sky and haze: `_palette_env()` and `_palette_sky()` now run in the town
  scene as well (the harbour water takes the palette's sea colours).
- A press rebuilds the scene (`_rebuild()`), so stepping right round the palettes cannot leave
  anything behind. `--colours=N` presses N times that way before any pictures are taken.
- A palette without house colours ("Before (v1.36)") leaves the town exactly as v1.43.
- Pictures: `screenshots/review/v1.44-piazza.jpg`, `v1.44-market.jpg`.

## Stone doorsteps and upper doors (v1.43)
- `steps` (made by `tools/kit/hillside.py`): `Landing`, `StepA..C`, `Threshold`. A stone slab on
  a rubble body 3 m deep; the ground hides the rest. Sizes come from `plots.json -> hill.steps`.
  `PlotField._draw_steps()` places them by the same rules as before, in batches.
- `door_2400_upper`, `door_1800_upper` (`make_kit.py -> build_updoor`): a plank door for an
  upper floor, with poor / middle / rich surrounds.
- **Upper-lane doors.** `_burial()` now looks along a second-lane wall that has no door at floor
  level for a place where the lane meets an upper floor (`hill.upper_door`: `above`, `below`).
  It records `"u<metres along>@<floor>"` in `h.doors`; the house spec passes `door_u` and
  `door_floor` to `Facade.compose`, which puts kind `door` in that bay's upper floor and marks
  the bay `door_floor`, so the doorsteps know which floor to climb to.
- `_kit_batches()` draws batches of kit pieces; a piece with more than one material gets a copy
  of its mesh with the game's materials set on it.
- Off: "Hillside stone: pieces / drawn" (now re-plans), `--drawnbases`, `hill.upper_door.on`.
- Not done: yard retaining walls are still drawn by code.
- In the two test towns no house meets the upper-door rule; see REVIEW.md.
- Pictures: `screenshots/review/v1.43-steps.jpg`, `v1.43-upper-door.jpg`.

## Hillside stone as pieces (v1.42)
The stone base under a house on a slope was drawn by code (`plot_field.gd`, v1.24). It is now
kit pieces made by `tools/kit/hillside.py` (run `python make_kit.py --only base_`):
- `base_2400`: a run of rubble wall 2.4 m wide hanging 5 m below the floor line; the ground hides
  what is not needed. Nodes `RunA..C` (open ground), `LaneA..C` (lean less, for a lane),
  `Party` (flush and plain, between two houses) and `Band` (the dressed course on top).
- `base_quoins`: corner stones, `QuoinA/B` and `LaneQuoinA/B`, alternate courses for each wall.
- `base_door`: a low cellar door, stone jambs, brick arch, boarded leaves.
- `base_vent`: a barred opening in a stone frame.
- The pieces read the lean and sizes from `data/plots.json -> hill.base`, so the game's rules
  and the models cannot drift apart. `PlotField._kit_bases()` places them; runs, band and corner
  stones are drawn in batches (one MultiMesh per kind).
- New slot name `Rubble` (filled with the game's rubble stone material).
- Off: button "Hillside stone: pieces / drawn", flag `--drawnbases`. The old drawing code is kept.
- Learnt: the rubble material lays its picture by the direction a face points. A wall face with
  small bumps therefore shows as square patches; keep such faces truly flat.
- Pictures: `screenshots/review/v1.42-cellar.jpg`, `v1.42-wall.jpg`.

## PC water (v1.41)
Third chunk of the water work (run plan W3). Only the PC renderer with **Lighting: new** changes;
the browser build's water is the same as v1.40.
- **What was wrong.** On the PC the sea was navy with hard-edged dark and pinkish patches. Four
  tests (reflections off, bounced light off, fog off, ripples off) showed the cause: the water was
  a near-perfect mirror of the painted sky, clouds and all, and the water's own colour is dark, so
  the mirrored sky drowned it.
- **The fix** (`water.json -> pc`, set in `main.gd` `_water_pc`): the mirror is blurred (`rough`
  0.25 where the browser has 0.08) and weaker when the water is looked down on (`gloss` 0.25),
  and the water's own colour is added as light (`glow` 0.3) so the palette's sea colours show
  as they do in the browser.
- **Mirror at low angles** (`mirror`): seen nearly edge-on the water becomes glossier and more
  mirror-like, so the PC's screen reflections can show houses, boats and the quay.
- Button **PC water: new / old** (PC only); flag `--nopcwater`.
- Tuning aids for pictures: `--water=name:value,...` sets numbers on the water material and
  `--env=name:value,...` on the lighting, before the pictures are taken.
- Pictures: `screenshots/review/v1.41-pc-valley.jpg`, `v1.41-pc-harbour.jpg`.

**Rough**
1. Reflections of boats and the quay are still faint in every fixed view. Three tunings: the
   strongest made them clear but brought the hard-edged sky patches back, so the middle one was
   kept. A proper answer is a mirrored second camera for the water (standard, costs a second
   drawing of the scene); not attempted.
2. Soft cloud-shaped patches remain on the open water from some angles.
3. All of this was judged on a software renderer in the cloud workspace, one still at a time.

## Real rock, pebbles and dry-stone walls (v1.47)
- `shaders/field.gdshader`: steep ground takes a cliff texture, laid from the three sides and
  mixed by which way the ground faces (no stretching), at two sizes; the painted beds stay
  underneath for colour. The beach takes pebbles. Both live in one file,
  `textures/rock_pebble.png` (rock in the colour, pebbles in the alpha), so the material stays
  at ten textures.
- Terrace walls: texture `stone_wall`, and `shaders/plaster_tex.gdshader` got a `fill` number
  (own light as a share of the colour; 0 everywhere else) so shaded walls are not black.
- Boulders: texture `boulder_c`, laid in world space, over their own colour.
- Numbers: `data/ground.json -> rock`. Off: button "Rock: textured / painted", flag
  `--paintedrock`. Code: `main.gd -> _rock_look()`.
- Pictures: `screenshots/review/v1.47-cliff-beach.jpg`, `v1.47-walls.jpg`, `v1.47-pebbles.jpg`.

## Terrace walls built of stones (v1.48)
- Pieces: `tools/kit/terrace.py` -> `twall_2000` (RunA..C: 2 m of wall, one terrace step tall;
  CapA, CapB: capping stones) and `twall_steps` (Flight). Build: `python3 tools/kit/make_kit.py
  --only twall`.
- Placement: `scripts/terrace_walls.gd`. It finds the terrace lines on the 1 m ground grid
  (where the smooth height crosses a whole number of terrace steps), chains them, and lays a
  piece every 2 m: foot on the lower terrace, leaning back and squashed to reach the top edge
  (the piece's "up" is sheared), so pieces fit whatever the slope. Drawing only: the ground and
  its flat wall faces are untouched.
- Batches: one MultiMesh per piece kind and 28 m square, not drawn beyond `range_web` /
  `range_pc`. After every re-plan `rehide()` hides pieces on trodden ground (houses, yards, lanes).
- Material: `main.gd -> terrace_piece_mat`, a plain rock surface (`textures/wall_stone_c.jpg`)
  because the pieces are separate stones; flat faces keep `stone_wall`.
- Numbers: `data/ground.json -> terrace_walls` and `rock.wall.piece_*`. Off: button "Terrace
  walls: pieces / flat", flag `--flatterraces`.
- Pictures: `screenshots/review/v1.48-walls.jpg`, `v1.48-far-and-shade.jpg`, `v1.48-close.jpg`.

## Vine rows on the terraces (v1.49)
- Piece: `tools/kit/terrace.py` -> `vine_row` (VineA..D: 2 m of row, 48 triangles: two stakes
  and one continuous ragged band of leaf; the greens are in the mesh's vertex colours). Build:
  `python3 tools/kit/make_kit.py --only vine`.
- Placement: `scripts/terrace_walls.gd -> _vines()`, called for every stretch of terrace wall:
  rows parallel to the wall on the level strip above it. Drawn with `ground_plant.gdshader`.
  Hidden on built ground by `rehide()` like the wall pieces.
- The ground shader's painted green on terraces is scaled by `painted_rows` (`vines.paint`)
  while vines are on (`main.gd -> _vine_look()`).
- Cost: `terrace_walls.lod_bias` and `vines.lod_bias` set how soon Godot's reduced versions
  switch in. `--timing` now prints "Frame time in <view>" (average of four frames).
- Numbers: `data/ground.json -> vines`. Off: button "Vines: on / off", flag `--novines`.
- Pictures: `screenshots/review/v1.49-vineyards.jpg`, `v1.49-rows.jpg`.

## Rock ledges on the cliffs (v1.50)
- Piece: `tools/kit/rocks.py` -> `crag` (LedgeA..C, about 84 triangles; RibA, RibB are built
  but not placed). Build: `python3 tools/kit/make_kit.py --only crag`.
- Placement: `main.gd -> _valley_crags()`: random spots on steep bare rock start a "bed", a run
  of overlapping ledges along the cliff at one height (it walks along the slope and steps back
  onto the height each time). `_crags_rehide()` hides ledges on built ground after re-planning.
- Material: `shaders/rock.gdshader`, the rock part of the ground shader on its own, in world
  space, so pieces and cliff match. It follows the "Rock: textured / painted" switch.
- `far_ridges` (higher far ground, `main.gd -> _far_rise()`) exists but is off: tried, no better.
- Numbers: `data/ground.json -> crags`, `far_ridges`. Off: button "Cliff rocks", flag `--nocrags`.
- Pictures: `screenshots/review/v1.50-cliffs.jpg`, `v1.50-ledges.jpg`, `v1.50-dropped.jpg`.

## Wall stains that know the windows (v1.51)
- **What:** the wall paint (`shaders/plaster.gdshader`) now knows where each bay's opening is: drip line and streaks from sill ends, repainted panels under sills and on the piers between openings (shared across the join between two bays), flaking at the foot, eaves, corners and edges of openings, rust below balcony railing fixings. Bare brick keeps clear of openings. The old window-blind rectangles stay only on blank walls.
- **How the shader knows:** `tools/kit/make_kit.py` writes the opening into every plaster face of the wall pieces as two texture coordinates, in quarter metres: UV = (half width, sill), UV2 = (head, half width of the bay; 0.95 = a corner piece). The exporter flips the second number of each pair, so the script stores `1 - value`. `mesh_builder.gd` writes an all-zero UV2 on code-drawn meshes, meaning "knows nothing". Random numbers per piece and per join come from the noise texture at the piece's place in the world, read in the vertex stage.
- **Blank walls:** `kit_house.gd` gives a wall with no opening a copy of the house's wall material with `wall_kind = 0` (`Facade.compose` now returns `any_open`).
- **Numbers:** `data/kit.json -> rules -> stains`. All strengths are scaled by the house's `wear`, which follows wealth.
- **Switches:** button **Stains: fitted / as before**, flag `--nostains` (global shader setting `wall_stains`). `--bareopenings` hides everything that is not wall plaster (check pictures only).
- **Not done:** rust below balcony slabs, lamps and pipe brackets (the piece below cannot know what is above it); weather side against sheltered side.
- Pictures: `screenshots/review/v1.51-check.jpg`, `v1.51-close.jpg`, `v1.51-valley.jpg`.

## Household rules (v1.52)
- **What:** `scripts/households.gd` (`class_name Households`), rules only, no drawing. Data: `data/households.json` (effort, bands, needs with what serves them and their reach, levels with their needs).
- **How it is handed a town:** plain data, `{"lanes": [{"pts", "ys", "closed"}], "houses": [{"id", "at", "y", "home_floors"}], "services": [{"kind", "at", "y"}]}`. `PlotField.households_town()` makes it from the drawn town; `PlotField.services` is the list of placed services (empty until v1.53).
- **Reach:** lane points become a graph (neighbours along a lane; points of different lanes within `effort.join` metres are joined). Effort of an edge = metres + `effort.climb` x height difference. `effort_map(kinds, services)` works outward from all services of a kind at once; a house's effort is its door-to-lane walk plus the lane point's number.
- **Use:** `evaluate(town)` returns every family with its needs, wealth and band and changes nothing; `step(town)` first moves families at 100% up a level. Levels are remembered in `Households.levels` by house position and floor, and never go down.
- **Tests:** `godot --headless --path godot -s tests/households_test.gd` (25 checks).
- **Print:** `--households` in the paths test, with `--services=kind:x:z,...` for stand-ins.

## Things to place, springs and the reach view (v1.53)
- **Data:** `data/households.json` gained `services` (what can be placed, what each is drawn from, the gap between them), `springs` (snap distance and the spots per ground) and `view` (marker colours and size).
- **Rules:** `Households.place_check(kind, at, springs, services, anywhere)` says whether and where a service may go (spring rule, one per spring, gap); `Households.reach_counts()` counts families per need. The house-overlap check is in `PlotField.place_service()`, which knows the plots.
- **Field:** `PlotField.services` (list of `{kind, at, y}`), `place_service()`, `remove_service()`, `services_changed()` (redraws props, pads, spring rings, the reach view and the status text; also called at the end of every `refresh()`), `_draw_reach()`. Tool `"place"`; `place_kind`; `reach_view`; static `fountains_anywhere`.
- **Buttons:** Place: <thing>, Reach: off / all / water / food / fuel / faith, Fountains: on springs / anywhere. Delete also removes a placed thing.
- **Flags:** `--services=fountain:-16:40,shrine:-22:36` (no checks), `--reach=water`, `--placetest` (prints what a series of clicks would do).
- Pictures: `screenshots/review/v1.53-reach.jpg`, `v1.53-placed.jpg`.

## Wealth shows, and growth has a reason (v1.54)
- **Switch:** static `Households.on` (button **Households: on / off**, flag `--householdson`); off by default.
- **Each refresh, when on:** `PlotField._households_turn()` runs `households.step(town)`, keeps `Households.summary()` in `PlotField.hh`, and writes each house's `wealth` (poor / middle / rich, from `data/households.json -> shows.look`) before uses are assigned and houses are built. The house key gains the wealth letter so a changed house is rebuilt.
- **Growth:** `Growth.apply(planned, origin, cap)` takes an optional `cap` (plot -> most families); the field passes `Households.family_floors(level of the house)`. In `_process`, a family arrives only if `Households.family_arrives(families, average wealth)`.
- **Panel:** `PlotField.hh_panel`, bottom left, filled by `_households_panel()`.
- **Placing:** `place_service()` / `remove_service()` call `refresh(false)` when households are on.
- **Flags for pictures:** `--turns=N` works the town out N more times (a households turn each); `--grow=N` as before.
- Rules added to `households.gd`: `summary()`, `family_floors()`, `family_arrives()`.
- Pictures: `screenshots/review/v1.54-wealth.jpg`, `v1.54-growth.jpg`.

## Adam's settings are the defaults (v1.55)
Adam's choices on 10 Dec, from his own panel. Changed defaults: **See-through buildings off**
(`--fade` turns it on), **Lighting old** on the PC renderer (`--fulllight`), **Tone Filmic**
(`--tone=0` ACES), **Crooked off** (`--crooked=1`), **Stains as before** (`--stains` for the fitted
v1.51 stains). Unchanged: Grade on, Parallax deep, Walls painted, Shore new, Plants on, Colours
Sheila, Waves on, Hillside stone pieces, PC water new. Every button still switches each one.
Not checked: no before/after pictures or timings were taken for this build; the game starts and
runs with no script errors in the browser renderer. Note: "PC water: new" only shows under the
new lighting, so with Lighting old the PC build shows the simpler water.

## The rolling sea (v1.56)
The `waves` branch (built in a chat on 10 Dec, branched at v1.47) merged in. Full notes: `claude/waves-branch-2026-12-10.md`.
- **What:** the sea's surface rises and falls (seven Gerstner waves summed in `shaders/water.gdshader`; numbers in `data/water.json -> rolling`). One shared sea worked out from world position. A grid that follows the camera replaces the flat sheets, in the valley and in the harbour.
- **Script:** `scripts/sea.gd` (`class_name Sea`). `Sea.height_at(Vector2(x, z))` gives the water's height (same sums as the shader); `sea.add_float(node, half_length, half_width)` makes a node ride the water. The four kit gozzi in the harbour use it.
- **Calm near land by rule:** the shore map of v1.39 gives the distance to land; waves fade to nothing at a beach (`calm_to`).
- **Presets:** `rolling.presets` calm / middle / lively; `preset` is `middle`. Flag `--sea=name`.
- **Switch:** button **Sea: rolling / flat**, flag `--flatsea` (flat = v1.47's water).
- **Film mode:** `--film=view:frames` with Godot's `--write-movie` (see `main.gd`).
- **Credits:** `CREDITS.md`, `data/credits.json`, `licences/`. Licence notices must stay (rule in `CREDITS.md`).
- **Frame time, browser renderer, cloud workspace, sea flat then rolling:** from the sea 3,543 / 3,642 ms; beach 3,718 / 3,913; cliff foot 3,862 / 4,009; harbour from above 853 / 1,014; quay wall 1,585 / 1,792; pier 1,102 / 1,044; breakwater 1,150 / 1,167. Worst case 1.19 times, so rolling stays the browser default.
- Pictures: `screenshots/review/v1.56-sea-valley.jpg`, `v1.56-sea-harbour.jpg`, `v1.56-sea-pc.jpg`; fixed views in `screenshots/review/fixed/v1.56/`.

## Boxes view, clearances and the function picker (v1.57)
- **Boxes view:** `PlotField.view == "boxes"` (button **Boxes view**, key **B**, flag `--boxes`). `_draw_plots()` draws every house as a low box in its function's colour (`data/uses.json -> uses.<use>.colour`; height from `boxes.base` and `boxes.per_floor`) and every placed service as a box (`data/households.json -> services.<kind>.box`). Empty plots keep their outlines. `set_view()` switches; the old **Showing** button still steps through houses / plots / uses.
- **Clearances:** `PlotField._keep_clear(list)` drops from the plan every plot that comes within `services.clear` metres (0.6) of a placed service's pad, with the pieces added to it, before growth or building. `place_service()` refuses a spot whose pad comes that close to a standing house. `PlotField.keep_clear` (flag `--overlap`) turns both off. `PlotField.blocked` counts plots kept empty.
- **Function picker:** the tool is now **Choose a function**. A click on a house sets `picked` and fills `picker` (a panel at the bottom middle): one line per function from `function_list()`, the present one marked, those the house cannot take greyed with the reason from `Uses.can()`. `choose_function(use)` does the choosing; Esc or **Close** shuts it. The picked house gets a yellow outline. Text for the lines is in `data/uses.json` (`pick`, `now`, `one`, `tip`, `colour_name`).
- **Panel:** the help text and counts moved to the top of the right-hand panel (they were off the bottom of the screen).
- **Flags for pictures:** `--pick=x,z` opens the picker on the nearest house. `--placetest` now also checks clearances (run it with `--grow=8`).
- Pictures: `screenshots/review/v1.57-boxes.jpg`, `v1.57-clear.jpg`.

## Approve plots; families arrive over time (v1.58)
The first chunk of the playable that changes how the game is played. Brief: `claude/playable-plan.md`.
- **The game opens in it.** Started with no flags (as the browser does), `main.gd` sets `Play.on`, the paths field and the valley, with no lanes. Any flag keeps the old test scenes; `--play` asks for the game. **Game rules: on / off** in the panel switches; **Back to the town** still opens the piazza scene.
- **Rules:** `scripts/play.gd` (`class_name Play`), data `data/play.json`, tests `tests/play_test.gd` (24 checks). `Play.approved` (spots the player approved; a plot is approved when one lies inside it), `Play.homes` (plot id -> families), `Play.brush()`, `Play.settle()` (who lives where: families stay put, waiting and new ones take the cheapest free approved place, as `growth.gd` costs them), `Play.arrival_rate()` / `arrival_seconds()`.
- **Field:** `PlotField.refresh()` calls `Play.settle()` in place of `Growth.apply()`; `_play_tick()` runs the clock; `_paint()` is the brush (tool `"approve"`: hold the left button and drag; Shift or the **Brush** button takes back); `_draw_empty()` fills approved plots green; `arrivals_line()` and `how_to_play()` give the panel its words; `set_play()`, `new_game()`.
- **With the game on:** households are on (looks follow wealth), automatic shops and workshops are off (`Uses.auto`), the test buttons are folded under **Test tools**.
- **Arrivals:** one family every `arrivals.seconds` (12) at first; from `first_families` (4) on, the pace runs from `rate_no_needs` (0.2) to `rate_all_needs` (2.0) times that with the share of needs met. **Families arrive: slow / fast / paused** multiplies it.
- **Placed things survive a scene rebuild** now (`PlotField.saved_services`), for the same ground.
- **Flags:** `--play`; `--playtest` (a scripted game: lane, brush, arrivals, services; stages `=lane`, `=approved`, `=arrived`, `=clock`); `--brushtest` (the brush driven by pretend mouse events).
- Picture: `screenshots/review/v1.58-approve.jpg`.

## Fishing and the fish stall (v1.59)
The first trade. Brief: `claude/playable-plan.md`, chunk F1.
- **Rules:** `scripts/trades.gd` (`class_name Trades`), data `data/trades.json`, tests `tests/trades_test.gd` (28 checks). `Trades.can(trade, shore)` (a fishing house must be within `shore_within` 45 m of the sea); `Trades.work(town, households)` works out boats, catch (`feeds` 5 per family), what the fishers eat, what is carried to a stall within `carry_reach`, whether each stall has a seller (a family in a plain home within `staff_reach`), who is fed, and what is left. `Trades.colour(function, seed)` gives the wall colour.
- **Households:** `Households.evaluate` takes an optional `town.supply` (need -> family -> source), so food can come from a family's own catch or from a staffed stall with stock, not only from being in reach of a service.
- **Data:** `fishing` in `uses.json` (ground floor `workshop` arch); `fish_stall` in `households.json` (canopy, fish table that shows its stock, crate); `functions` and `services` lists in `play.json` say what the game offers.
- **Field:** `PlotField.trade` holds the last `Trades.work` result; `_shore()` finds the waterline, `shore_dist()` / `shore_point()`; `_draw_boats()` floats one gozzo per fishing family (they ride the rolling sea through `sea.gd`'s floats); `fish_lines()` writes the panel lines; the picker shows each house's job and its distance to the sea.
- **Colours:** fishing houses red, plain homes cream or lime (`trades.json` `colours`). **Trade colours** under Test tools, or `--notradecolours`, gives the old palette.
- **Flags:** `--playtest=fishing` runs the scripted game through fishing.
- Picture: `screenshots/review/v1.59-fishing.jpg`.

## Coin and goals (v1.60)
The last chunk of the first playable. Brief: `claude/playable-plan.md`, chunk C1.
- **Rules:** `scripts/coin.gd` (`class_name Coin`), data `data/coin.json`, tests `tests/coin_test.gd` (20 checks). `Coin.purse`; `cost()`, `cannot_afford()`, `pay()`, `refund()`; `rent(families)` and `tick(seconds, families)` (rent day every `rent.every_seconds`, by wealth band); `goal_state()`, `check_goals()` (pays the reward and moves to the next goal); `panel()` writes the text.
- **Field:** `place_service()` refuses what the purse cannot pay and charges; `remove_service()` refunds `refund_share`; `_play_tick()` runs the rent clock at the same speed setting as arrivals (paused stops it); `_households_turn()` checks the goals; `coin_lines()` heads the bottom-left panel; `place_text()` puts the price on the Place button; `new_game()` resets.
- A goal with `needs` counts the families that have all of those needs met; use needs every level has (water, food, fuel), because level-2 families no longer ask for `faith`.
- **Flags:** `--playtest=clock` now runs 36 s and prints rent day.
- Picture: `screenshots/review/v1.60-coin.jpg`.

## Dockhouse levels 1–5 on display (v1.61)
- Adam's harbour idea (10 Dec, notes in `claude/harbour-dockhouse.md`): the warehouse at the end of a
  dock or pier. One kit piece, `kit/props/dockhouse/dockhouse.glb`, with child nodes `Level1`–`Level5`
  (`data/kit_dockhouse.json`; made by `tools/kit/props/dockhouse.py`, notes `tools/kit/props/DOCKHOUSE.md`).
- All five stand in the sea along the quay east of the breakwater (`_dockhouse_row()` in `main.gd`),
  labelled, **display only**: nothing loads or unloads and the cranes do not move.
- Pivot at sea level on the landward edge, so the decks land level with the quay; `prop_kit.gd` now
  reads `kit_dockhouse.json` and keeps its textured slots.
- Views `dockhouse` (from the sea), `dockhouse-sea` (from the quay), `dockhouse-5` (level 5 close up).
- Pictures: `screenshots/review/v1.61-dockhouse.jpg`, `v1.61-dockhouse-5.jpg`, and the Blender renders
  in `screenshots/kit-dockhouse/`.

## Harbour kit on display (v1.62)
- Adam asked for harbour and shore pieces, the wooden dock first with the "gozzo treatment" (10 Dec;
  notes in the project note `claude/harbour-kit-2026-12-10.md`). Made in Blender by
  `tools/kit/props/dock.py` and `shore.py` (previews: `dock_render.py`, `shore_render.py`; renders in
  `screenshots/kit-harbour/`), list `data/kit_dock.json` (groups `dock` and `shore`).
- **Dock pieces:** abutment, walkways 2.4 m and 4.8 m (variants A B C), head (Plain / Pergola), end cap,
  rope rail (Start / Run), lamp, mooring pile, and `dock_pile_shaft`. Origin = deck top at the shore-side
  joint; pieces chain along +Z at `join_out`; piles stop at y = -2.0 and a shaft is hung under each
  listed pile point down to the sea bed, which is where depth costs timber (`timber_m3` etc. per piece).
- **Shore pieces:** quay wall 2.4 m (A B C), quay corner, water steps, slipway (`slope_deg` and a rule
  for resting a boat on it), big sea rocks and sea boulders (smooth, Adam 10 Dec), pebble beach.
- Textured slots `Timber`, `QuayStone`, `Rock`, `Setts`, `Shingle` (library textures in `assets/textures`,
  greyed where needed); `prop_kit.gd` now reads `kit_dock.json` too.
- **Display only** (`_harbour_kit()` in `main.gd`): the dock in the basin between the pier and the
  breakwater, the shore pieces along the quay west of the moored gozzi, with a gozzo hauled up the
  slipway. Views `harbour-kit`, `harbour-kit-dock`, `harbour-kit-shore`.
- Pieces are `.gltf` files whose textures sit once in `kit/props/harbour_tex/` and are shared, with
  normal and roughness maps at 512 px (colour at 1024). Embedded in each `.glb`, Godot imported every
  piece's own copy and `index.pck` reached 150 MB, over GitHub's 100 MB file limit; shared, it is 99.4 MB.
- **Warning for the next build: `godot-web/index.pck` is now 99.4 MB, just under GitHub's 100 MiB limit
  per file.** Any new textures or models will push it over unless something is slimmed first.
- Pictures: `screenshots/review/v1.62-harbour-kit*.jpg`.

## v1.500 · Furniture maker
- A new house function in the menu of small pictures: **Furniture maker** (third group, violet front). Nothing stands outside the house: no planks, no bench, no chairs.
- **Who wants it:** families from level 3 up. Each wants one piece every 4 sunrises (about once a month). Levels 1 and 2 do not ask for it.
- **Without it** a family neither falls a level nor goes hungry. It pays 1 coin less rent a day, and it does not move up to the next level until it has a piece.
- **What it takes:** 2 timber a piece, carried from the stock to the maker's door like all other goods. One family makes 3 pieces a sunrise, enough for 12 families.
- **How it gets home:** from noon on, a grown-up of each family that is due walks to the maker's door and carries one home. There is no stall. In a town without a maker they fetch what a boat brought from the store house.
- It keeps for ever. The makers rest at the town's limit, or when 3 days' use lies there if no limit is set.
- **When timber is low** (under 60 in stock) they make only pieces that a family is due, none to keep or to sell. The card says "Waiting: the town's timber is low". The last 8 timber they never touch.
- What is over goes by boat, or with the trading ship at 3 coins a piece.
- In the production screen and its graph, on routes, limits, tracking, the house card and the house tips, like every other good.
- The scripted game makes one too. Beside the same game without it: level 4 on day 50 in both; on day 90, 118 families instead of 115, 178 coin of rent instead of 170, 399 timber in stock instead of 1026.
- In a first run the stock fell to 2. That was not the makers alone: a boat took 24 timber every day to the second town, where 700 lay unused. The scripted player now sends it every 4 days. A real player can make the same mistake.

## v1.501 · Needed per day in the top bar
- Pointing at **food** still shows each food with how much the town has. Under them it now says what a day takes: **"Needed per day: 104"**. (A day is one sunrise. The game says "week" for that in most of its words; this line keeps Adam's own word. `keep` in `godot/data/time.json` decides.)
- Pointing at **firewood** says the same of firewood.
- A new picture beside it (a pot) stands for **all other goods that families use up**: wine, clothing, pottery, oil, furniture, plain cloth, luxuries. Each has its picture, how much there is, and what a day needs. The small red number on the bar is of how many of them some families went without on the last day.
- The line is red when less than a day's worth is there.
- The number is the one the production screen calls wanted, from the same record, so the two cannot disagree.
- Building goods show only what is there, as before.
- To take the new picture off the bar: remove `goods` from `top_bar.left` in `godot/data/ui.json`.

## v1.502 · Who delivers where, and mixed loads
### Mixed loads (O6)
- Mules and carts carry several goods on one trip: 4 fish to the fish stall, 4 lemons to the lemon stall, 4 salted fish to a third, and home. People do it only where it costs them next to nothing.
- It works the other way too: on the way to a store house a town's mule or cart empties several makers' doors, or several boats.
- At most three stops. A stop joins only if it costs at most a third of a trip of its own, and the stops are taken in the order that makes the whole round shortest.
- Every stop first gets what it lacks at that moment; then what still fits is loaded.
- Click the carrier: "Carrying 3 clay, 2 firewood, 3 plain cloth", where from, where to, and then where.
- A stall that is taken away meanwhile: its crates ride on with the carrier and come home.
- Numbers: `data/real_carry.json`, `rounds`.
- A cart shows up to three of its goods lying in it.

### Who carries, and where to (O12)
- **"Deliver to"** on a house's card now opens on the map. The map goes grey; only the places this good can go keep their colour, each with its picture and a green, yellow or red mark for the trip.
- One click on a place chooses it. "Nearest" at the house itself goes back to the shortest trip. Right click or Esc leaves without a change.
- A stall you choose counts only for what it sells: a woodcutter sent to a wood store still brings his timber to the store house.
- A place that cannot be chosen is faint, with the reason: "Too far", "No way", "Closed".
- After the click only that house's arrow shows. Esc brings the rest back.
- **The pills beside the arrows:** show a good on the map, go near or point at an arrow: porter, mule, cart. Click one: star = prefer; again: red line = forbid; again: normal. Right click = normal.
- Hold Control: the click counts for every way of that good in the town.
- The last who could go cannot be forbidden; the pill shakes. A grey cart with a stair: there are steps on that way.
- From afar you see only the pills you have changed.
- What waits because of your choice says "you forbade it": on the map, on the card, and in the list "Cannot go on".
- The button that stepped through the names one by one is gone.
- A small thing mended with it: a tall card's + under the small sea map in the corner did nothing; the map now steps aside.

## v1.503 · New town page, with fleets
- The dock card's third page, **New town**, is new, and a new town is now founded by a fleet instead of by one boat (after the three approved pictures).
- First the place: the card steps aside, a small bar at the top lists the islands with the number of their free springs, and over each spring stands a sign with what the site needs and what grows there. Click a sign (or the ground by the spring); "Change place" does it again. An island with "?" has not been explored: a click there opens the Boats page to send a boat.
- Then what to take: Need, Have and Take for stone, coin, families, food and wood. What the site needs is filled in already; the food line says for how many days it lasts.
- The page works out the boats from their room and their seats and says it in pictures ("4 gozzi or 1 tartana + 1 gozzo"); any mix can be chosen by hand.
- Too few boats: order the missing ones, free a busy boat from a list, or send what fits now and the rest later.
- "Set sail" turns green when the boats are enough. All are loaded at the quay first, then they leave one after another, sail as a group and stay with the new town.
- While a founding boat is still at the quay it can be called off on the Boats page: boat, coin, families and load come back.
- Gone: loading one boat first and then going to Build, Well. Build, Well on a spring across the sea now opens this page with that spring; the building site's own card has "Send boats".

## v1.504 · Vegetables, wood, wicker and iron
- **Real vegetables in the vegetable plot:** chard with red stalks, tomatoes on canes with red and orange fruit, cabbages with a pale heart, beans climbing up three poles with their pods, lettuce and basil. Leaves and fruit are cut out of the pictures you made with Gemini.
- **Same places, same sizes** as before, and three of each kind so that no two rows look alike.
- **Lighter to draw:** each plant has a fifth to a half fewer triangles close up, and changes to two lighter versions farther off.
- Leeks, which are not in the game's plots, were not added.
- **Wood looks like wood:** crates, barrels, casks, handcarts, planks, market stalls, tubs and posts have grain along each plank, knots and patches bleached by the sun. Each plank has a slightly different shade.
- **Woven baskets:** grape, olive, chestnut and fruit baskets and the covers of the big bottles show their weave.
- **Iron** is dark and a little rusty: hoops, wheels, the small anchor, scales, the wine press.
- **The green bench** has cast iron ends with curled arms. **The table with chairs** is a round iron table with two folding chairs with green slats.
- **The vegetable crate** holds cabbages with leaves and tomatoes, and **the grape basket** is full of grapes.
- **No heavier:** no piece has more triangles or parts than before; the bench, table, crate and grape basket have fewer. Your card has not timed it yet.
- Left as they were: the pieces that already looked right (single barrel, stone bench, lemon basket, fish crate, rope), what people carry, and the furniture.
- Lighter, darker or duller: `data/prop_surfaces.json`.

## v1.505 · No stop a moment after a road or a building
- **After a shrine, a road or another change the town no longer stops a moment later.** One picture, about a second after the click, held up everything while it was looked for where the crews of boats at a buoy come ashore. In a town of 271 families that was 1.5 seconds each time. It is now worked out a little in each picture.
- **This fault was older than v1.496.** The stop first reported (600 to 880 ms) was real only in a check that did not play as the player does: with certain switches the game works everything out in one go. That check now plays as you do.
- **After a change the town follows sooner.** Every way was led round houses and terraces anew, also where nothing had changed. Those ways are kept now, until a lane, a building or the ground near them changes. (A way that had to go round a terrace or a salt pan is looked for again after any change.)
- **Carts' ways are looked for a few in each picture too,** no longer all at once with the plan.
- **The day's end:** the new day's plan is made in one picture and the day begins in the next.
- What people carry, buy and eat does not change.
- For checking: `tests/qa/stops.gd` times a day's end, a changed house, a shrine and a road, at 1x and 10x (`--check`: are the kept ways the same as found afresh?). `--playtimes` now plays with the work spread, whatever other switches it gets, so its numbers cannot be held against those of v1.497 and before.

## v1.506 · Smoother big towns at 10x
- **The slow moments at 10x in a big town are shorter.** In a town of 633 families there are about half as many pictures over a tenth of a second (cloud), and a usual one takes about a quarter less. In a small town you will hardly notice.
- Four questions were asked again and again in every picture (which quays, which steps at a piazza, which levelled places, which wells); each is asked once now.
- Nothing you see, count or do changes: the same towns end two days with the same numbers.
- **The C++ test is done** (`docs/reports/cpp-test.md`): the same game, but only about 2 thousandths of a second a picture in big towns. It is in no version; you decide.

## v1.507 · The ground round placed buildings
- **Where there is room, a placed building gets a level apron of its own** (FS1): paved, or trodden earth at the stables and the cart shed, between it and a lane, house, quay or piazza near by. No steps, nothing narrower than 2 m on a wall, no piece that lies by itself. Open country and slopes stay as they are, so many buildings on a terrace only get things to stand on it.
- **Things that suit stand there.** Store house: a handcart, crates, barrels, sacks. Church and chapel: a low dry-stone wall, stone benches, cypresses. Mule stables: a trough, hay, sacks, a barrel. Cart shed: a cart, a trough, hay, planks, a wheel. Cistern and lighthouse: a stone bench, jars or barrels, a coil of rope.
- **Buildings stand closer when you place them:** 25 cm from a lane's edge (it was 60), and a building slides up to 2.2 m along the lane to stand against a house, building or quay beside it. The ghost shows it before the click. Further than 6 m from a lane it still stands where you point. On a slope it keeps the room its terrace needs.
- **Doors, ways in, steps and lanes stay free.** Nothing stands within the sea's reach (the same rule as Fill a gap), nothing outside a furniture maker, and there are no pot plants.
- **It makes room by itself** for a lane, a house, a building or a filled gap that comes later. It costs nothing, changes no number of the game, and is not saved: it is worked out from the town, so the buildings in a town you load have it too.
- **A church's pale bare terrace is paved** in the same stone as the rest.
- It is worked out after the click, a little in each picture. On the late save the click that places a store house takes 91 to 130 ms and a church 98 to 118 (a shrine, which has no ground: 87 to 117); the longest picture after it 48 to 70 ms and 49 to 57 (shrine 49 to 58). Draw calls in `late`: 2,136 against 2,104 without it at the usual height, 678 against 649 close by, 2,591 against 2,584 from far.
- Not here: on a quay (that is paved already), the osteria and the trade post (they have their own things), stalls and kilns. On steep ground there is less room, so fewer things.
- Numbers: `data/place_ground.json`. Rules: `scripts/place_ground.gd`, with v1.495's `gap_ground.gd`, `suits.gd` and `gap_view.gd`. Checks: `tests/place_ground_test.gd`, `tests/qa/ground.gd` (also pictures and cost).
- Pictures: `docs/progress/adam-feedback-2026-12-28/fs1-ground-1.jpg` and `fs1-ground-2.jpg` (before and now).

## v1.508 · The new house card
- **The house card is new (UI3), as in the approved picture.** Dark, narrow, at the left of the screen; the view moves aside once if the house would lie under it. The house has a gold line round it in the town.
- From top to bottom: the kind of house and its town, its level, a picture of the house itself with the level in diamonds, its work, its families, its needs, the Upgrade bar, and the new needs of the next level.
- **Every family has a name that it keeps**, from a list of 131 Ligurian surnames (`data/surnames.json`), and a line saying what it is doing now: at sea, carrying lemons, shopping, at the osteria. The line says only what the game really does with that family.
- **Needs are round pictures.** Whole gold ring: met. Dashed red ring: not met. Amber with a 0: met, but none left at home.
- **Pointing at anything opens a box beside the card**, and the mouse may go into that box to use its buttons. A click keeps it open.
  - A need: where it comes from and how far, with an arc to that place in the town.
  - Upgrade: what it takes, Need and Have, with ticks and crosses; under a line what it brings, only where it brings something. At the foot the two boxes to let houses move up by themselves.
  - The picture of the house: tax, people, and the ways to work, piazza and well.
  - A family: where it works and shops, what it brought in, its larder, what it lacks.
  - The work: today's work, Deliver to, mules, carriers. A click on it opens the list of works; what cannot be chosen is dim and says why.
- The three tabs are gone; nothing they showed or did is lost.
- A house being built up shows what has come and the hours left, and can be called off, in the same place.
- Files: `scripts/cards/home_card.gd` (the card), `home_facts.gd` (families, what they do, needs, price), `side_card.gd` (a card with a box beside it, meant for the store house too), `data/cards.json` house and side. `house_card_new.gd` is gone. Tests: `tests/qa/house_card.gd`.
- **On v1.502:** "Deliver to" is in the box of the work and opens on the map. Families from level 3 up ask for furniture: the card says "Without it 1 coin less rent" and "Needed for Level 4". The furniture maker says when the town's timber is low.
- The card always fits: with four families and every need its rows are a little lower. With a long name the town stands beside the level.

## v1.509 · The stone pine with real needles
### The stone pines have real needles (TREE1)

- The needles of the stone pine now come from your own sheet of pine sprigs. The trunk, the limbs and the shape of the tree are the same as before.
- The crown has light tops and dark hollows, a few thin places, small differences in green, and now and then an old brown sprig.
- There are three different crowns, mixed through each wood. The number of pines and where they stand have not changed.
- From far off the pines keep their full crowns; the old ones went thin there.
- The other trees are not touched.
- To compare: Menu, Test tools, **Stone pines: new / old**. It changes them at once.
- To adjust: `pine` in `godot/data/trees.json` (how light, how green, how full).

## v1.510 · The store house: new rules and card
- A store house has room for 100 crates at level 1 and 200 at level 2. A crate of stone takes two places. What is already above that stays; such a store takes a good only when its maker has no room left, up to the first number of its range.
- Each good has a range. Below the first number it is fetched, up to the second. Then nobody sets out for it until it is low again. The usual ranges need no care.
- A good can be forbidden here. What is there stays until it is used.
- Whoever fills a store waits for a full load. Not when the store has none, the food would spoil that night, or the maker has no room left.
- **The new card:** the space at the top, every good as a picture with its amount and range, where goods come from, where they go, who works here, and the green bar for level 2.
- Click a good: two handles, minus and plus, "Never store it here", and its ways as arcs in the town. Blue comes in, gold goes out, red has no way there.
- Click the + behind "Supplied by" or "Deliver to": the town goes grey and every place you can pick lights up. Click as many as you like, then Done. Nothing picked: the nearest.
- Porters, mules and carts can be given to one store. They then work only for it. Level 2 has places for 5 porters, level 1 for 3.
- Over the store, while its card is open: "Requested" (still wanted, nobody bringing it) and "On the way".
- The "!" at the top is only there when something is wrong: "Full", "No supplier", "No way there".
- The dockhouse has the same card and the same rules: 100, 150, 200 and 300 places by its level.
- Numbers: `data/store_house.json`.
- When no store takes a good, it goes straight to the stalls that sell it, also to a stall nobody keeps.
- Only one card is open at a time: opening a house closes the store's card, and the other way round.
- There is always room for the first 3 crates of what the works use. A store full of timber can no longer keep the baker's flour out.
- Measured: in two test towns, over 8 and 10 days, about as many families get each good as before the change (a little less salted fish, a little more fresh food).

## v1.511 · Light sliders
- **You can set the light yourself (LOOK1).** Test tools, tab Look, first button: **Light sliders**. A small panel at the side with six sliders: how strong the sun is, how warm it is, how dark the shade is, how blue the shade is, how strong the colours are, how hazy it is. They work at once, on your own town.
- **Nothing has changed until you move one.**
- **F2 shows the old light, and F2 again yours**, with the panel closed too. The number behind a slider puts that one back; the round arrow puts all six back.
- **They are for noon** (about 9:15 to 14:45, fading out before and after). Move one at another hour and the sun is held at noon until you close the panel. The game's clock runs on as it was.
- **"Keep this"** writes down your six numbers with two pictures from the same spot, your light and the old one, and your town, packs them into one zip file (`light_...zip`) and opens its folder. Put that file in a chat. Nothing is sent by itself.
- The sliders stay where you leave them, also the next time you open the game, like the graphics settings. They are not part of a saved game: every town gets the same light.
- They work beside Menu, Graphics: neither changes the other. A fault report (F1) says where the sliders stand, and opens with the same light.
- To make his numbers the game's own: copy the `light` line of his report into `own` in `data/light.json`. Rules: `scripts/light_set.gd`; the panel: `scripts/light_sliders.gd`. Checks: `tests/light_set_test.gd`, `tests/qa/light_sliders.gd` (real clicks, pictures).
- Pictures: `docs/progress/adam-feedback-2026-12-28/look1-sliders.jpg` and `look1-old-and-moved.jpg`.

## v1.512 · The ground shows where people go
- **The ground shows where people go** (LOOK2). Bare earth lies before doors, where lanes meet, and on the short way from a building's door to the lane. Among the houses the grass is worn through in soft patches, and what is left is a little greener. It lies on the ground as it is: no walls, no steps, no hard edges.
- **Lanes differ now.** In town the strip of earth beside a lane is wide; out in the country, where few go, the grass comes nearly up to it.
- **Small plants stand in groups** near the town, with bare ground between them. There are none on earth where people walk, before doors, on lanes or on a piazza. The bare hills are as they were.
- **How busy a place is** comes from what stands there (houses, piazza, stables, store house, church), not from counting people. So it changes when you build, not from day to day.
- **Switch:** Test tools, "Worn ground" (on). To start without it: `--oldground`.
- **Cost:** no new draw calls and no more triangles than before (on the late save 5,023,764 triangles and 4,610 draw calls against 5,024,851 and 4,612 at the usual height; 4,557,110 and 5,057 against 4,553,318 and 5,058 close by). The graphics card looks into one more small picture for the ground: at the usual height a picture took 0 to 2% longer in the steadiest runs, close by no longer; that is about the noise (measured without a graphics card). Not yet timed on Adam's PC.
- **After a click** only the ground near the change is worked out again: about 3 to 6 ms for one house, in pieces of its own.
- Numbers: `data/ground.json`, `use`. Code: `scripts/ground_use.gd`, `shaders/field.gdshader`, `scripts/ground_cover.gd`. Check: `tests/qa/ground_use.gd` (also pictures and cost).
- Pictures, before and now: `docs/progress/adam-feedback-2026-12-28/look2-1-usual-height.jpg` and `look2-2-close-by.jpg`.

## v1.513 · Boats take the fish that would rot
- **A boat for fish no longer sails empty while fish rot.** The boat went by the day's sum, which said that all fish was sold, while up to half of it rotted on the stall. Now what really lies there counts: today's catch, less as much as the families bought on the best of the last three days.
- That fish is brought to the quay on the evening before the boat sails, the freshest first. Before, a boat that sails every second day got fish that was too old. The trading ship is served the same way, after your own routes.
- In a test town the boat took 0 before and is full now (24 each time). Rotten fish in five days: 241 before, 79 now. The salting house gets no less.
- If you chose a store house for the boat to load at, your choice stays: only what lies there goes. When there is none, the route now says "None at that store house".
- **Furniture:** families that found no food on a day never went for furniture either, though pieces lay ready. Now they still look for food first, but from 15:00 they go all the same. Nobody is out twice at once.
- In the late test town families went a second day without a piece 21 times in ten days, though pieces lay ready. Now it does not happen. A family that is out buying food until the evening goes the next day, and one that has just moved up to level 3 has its first piece within a day or two.
- **Mixed loads do not cost families.** The 5% fewer families came from one game each. Eight games with mixed loads and eight without, each with everybody walking a hair faster or slower, gave 114.2 families against 113.2 on day 90, and 41% cold against 42%. So it was chance; nothing was changed there. The number swings by about 5 families either way from one game to the next: one game proves nothing.
- Numbers: `data/real_carry.json` (`sells_days`, `piece_anyway_h`). Checks: `tests/qa/fish_boat.gd`, `tests/qa/furniture_day.gd`, `boats_live_test`, `furniture_test`.

## v1.514 · Furniture stops at 20
- **Furniture stops at 20.** A furniture maker works until 20 pieces lie in the town, and then rests until some are taken. The number is the same
  "Stop at" that other goods have on the Production screen: change it with − and +, or go below 10 to take it off. Every town starts with 20, and
  what you set is saved. When only one or two pieces are missing, the last maker makes just those, with less timber.
- **No more hidden timber rules for furniture.** The makers no longer slow down when the town has less than 60 timber, and no longer leave the last
  8 for building. If you want timber kept for houses, set "Keep back" on timber on the Production screen: only that holds the furniture makers back.
- Taken off, the limit is what it was for other goods: about three days of what the town uses.
- **Worth knowing:** with plenty of timber nothing changes for your houses. In a town that is almost out of timber and has several furniture makers,
  they now take each crate as it comes, and houses then wait for it. "Keep back" on timber, or fewer makers, leaves some for the houses.

## v1.515 · A road or a building shows at once
- **Roads and buildings follow the click at once, also in a big town.** In a town of 271 families the game stood still for 0.6 seconds when a road was finished and for over half a second when a shrine was placed. Now the road or the building stands there straight away, and the town follows over the next pictures: the plots, the ways, the cottages, who lives where.
- **Taking the road tool in hand no longer stops the game.** It took 0.8 seconds whenever something had changed in the town, for the colours along the lanes that show how far it is to water. They are kept now while nothing they hang on has changed. When something has, they come a second or two later, a little in each picture.
- **Deleting a road goes the same way.** Wells, quays, breakwalls and other things with a piazza, a building site or a harbour part still do it all in the click, as before.
- **The search for a place for cottages is three to five times quicker.** Most of the half second went into it. It looks only at what lies near each spot, and the cottages come up in the same places as before.
- **Doing the next thing at once, or saving, is safe.** Whatever is still to follow is finished first.
- Nothing that is counted changes.
- A new game started while the town still follows a click begins clean.
- For checking: `tests/qa/stops.gd` also times the road tool (`pick`), and no longer counts the time it takes to look for a place. `tests/qa/click.gd` saves, clicks and redraws in the middle of what follows a click.

## v1.516 · Easier placing of buildings
- **Choose the level while you place.** Dockhouse (5 levels), store house, boatyard and lighthouse (2 each). Click a number over the tool bar or press 1 to 5. Beside the building you see its level and the whole price; a thin frame shows how big it will be. The price is that of level 1 and all the steps together, as before.
- A number you cannot pay for is grey, and what is missing is red. Where the big one has no room, the frame is red and the bar says why.
- The game remembers the level for the next one of that kind, until you load a game or start a new one.
- **Right-click a button in the Build menu:** the camera goes to those buildings of this town, one after another. The button says "2 of 5" and the building glows for a moment. None: the button shakes and says 0.
- **Thin green arrows** run from the building in your hand to the nearest five of the same kind in the town. If one is out of view, its arrow stops at the edge and says how far it is. They fade while you move the mouse fast.
- While a building with levels is in your hand, the keys 1 to 5 choose the level; otherwise they are the camera's views, as before.
- Numbers: `godot/data/place_help.json`. Tests: `tests/place_rules_test.gd`, `tests/qa/place_help.gd` (real clicks).

## v1.517 · Calmer piazza stones
- **Calmer piazza stones (LOOK3).** The big slabs of the piazzas are a third smaller, and closer to each other in colour: fewer dark and reddish ones beside pale ones, and softer joints. The floor keeps its own colour, its worn tracks, its dirt and its weeds.
- The paved ground beside placed buildings is the same stone, so it changes along.
- **Not touched:** house walls (Gorgona's green stone too), lanes, stairs and quays.
- **Switch:** Test tools, "Piazza stones: new / old", at once. `--oldstones` starts with the old ones.
- **Cost:** the same shader, pictures and shapes with other numbers: no draw call and no triangle more.
- Numbers: `calmer` in `data/piazza_look.json` (`tile_m` = the size, `vary` = how different the stones are). Code: `scripts/stone_wall.gd`. Checks: `tests/piazza_stones_test.gd`, `tests/qa/piazza_stones.gd` (pictures).
- Picture: `docs/progress/adam-feedback-2026-12-28/look3-old-and-new.jpg`.

## v1.518 · A loaded town is calm much sooner
- **A loaded town is calm much sooner** (LD1). The ways people, carts and boats take are now saved with the game. Before, all of them were worked out anew after every load, although the town was just as it was saved.
- **Big town (630 families, 246 boats):** the boats' ways are there 1.3 seconds after they are begun, not 75. The first long stop is 0.4 seconds, not 3.1. Slow pictures last about 10 seconds, not 40 to 60. Town of 270: boats 0.8 seconds, not 38; slow for about 10 seconds, not 20.
- **The same ways come out.** Each kept way was compared with one worked out afresh, and three towns played two days from the same load, before and now: the same coin, goods, families and levels.
- **Nothing old is ever used.** The save notes what the ways hang on (ground, lanes, buildings, berths, boats, and the rules for finding ways). If anything differs, they are worked out as before. Build something right after a load and the ways follow it.
- **Boats' days come round again.** The last six kinds of day are remembered, so a morning like an earlier one needs no planning.
- **The save** is 48 to 300 kB bigger (big town: 1.9 to 2.2 MB) and is put together in 1 to 10 ms more; the packing is done beside the game.
- **The first load of a save made before this version is as slow as ever.** Save it once and the next load is quick.
- Still slow: the first 5 seconds of a very big town (about 80 ms a picture).
- To compare: start with `--nokept`. Code: `scripts/kept_ways.gd`, `boat_ways.gd`, `sea_traffic.gd`. Number: `ways_new_ms` in `data/live_view.json` (20, was 50). Test: `tests/kept_ways_test.gd`.

## v1.519 · The finder of the first cause (nothing to see yet)
- Nothing looks different. No screen, card or button changed. How it is shown is drawn with Adam first.
- The game can now follow a missing good back to where it is stuck. No focaccia at this house; the baker has no flour; the mill has no grain; no boat brings grain. The last one is the cause.
- It knows 46 causes: nobody makes it, the maker's house is empty, too few makers, no seller, too far, no lane, stairs that stop a cart, too few carriers, a full store, a good you forbade, "Stop at", "Keep back", winter, no coin, and more.
- When there are several faults, it names the one that explains all the families that go without. If none does, it names the biggest and says so.
- When it is not sure, it says only what it knows, such as "none left". It does not guess.
- It also knows when nothing needs mending: the family has bought it since, or has not lived here long enough.
- It works for one family, or for a whole town: which causes hold back the most families.
- Tried on the late town, five days on, beside the same town left alone. Four houses to woodcutting: 1 family without firewood, not 58. Three to furniture: 0 without, not 32. Two to clothing: 17 without, not 27. Hardly any more houses moved up in that time.
- It runs only when something asks for it, so it costs nothing while you play.
- For us: rules in `scripts/first_cause.gd`, causes and their order in `data/first_cause.json`, test towns in `tests/first_cause_test.gd`.

## v1.520 · Less painted that nobody sees
- With the soft dark in corners on, the game worked out the sea, the ground, the walls and the rock twice for every picture. Now it does so once. You should see no difference.
- Nearer than 30 metres from the eye it is still done twice, because there the shade between paving stones would have changed a little.
- The sea now only looks at boats that are in the picture.
- How much quicker this is on your PC is not known yet. The test waiting for your PC tells us.
- New, but switched off: what stands behind a house or a hill is not drawn at all. It helps most when you look from low down. It waits for the same test.
- To put the new savings off for comparing: `first_pass`, `boats` and `hidden` in `godot/data/less_painting.json` (true or false). The start word `--allpainting` puts them all off, together with the older ones.
- What else would make High quicker, with pictures to choose from: `docs/reports/late-town-frames.md`.

## v1.521 · Stairs and ramps go up stone by stone
- Click stairs, or **Steps into a ramp**: pegs with a rope and a small heap of stone stand there at once. Then it goes up stone by stone, from the foot to the head.
- It takes one minute at 1x, whatever the length: 12 seconds at 5x, 6 seconds at 10x. When the game is paused it stands still.
- People and carts use it when the last stone lies. Until then steps that become a ramp can still be used as steps.
- The stone is paid at the click. **Ctrl+Z** while it is being built gives all of it back. A click on it, or the Delete tool, gives half back, as for finished stairs.
- A second click on a ramp in the making stops it: the steps stay.
- No house, plot or lane can be put on the ground it takes. Several can be built at the same time.
- Saved and loaded half built, it goes on where it was.
- The click no longer makes the town stop and think. That work comes after the last stone, spread over many pictures.
- Turning a ramp back into steps, and taking stairs away, are still at once.
- There is no sound yet: the game has none for laying stone.
- How long it takes: `build.secs` in `godot/data/stairs.json` (0 = they stand at once, as before).

## v1.522 · Better advice on the production screen
- **"To fix it"** on the Production screen now looks further for the real cause.
- It no longer says "Add a potter family" or "Build a salting house" where enough is made already.
- Where nobody in the town makes a good, it says so: "Add a winemaker family", not "A family is missing here".
- When nothing that the screen can name would help, "To fix it" stays away.
- **"Keep back less …"** is only said when what you keep back is really the reason, not while hundreds lie in store.
- "Add a olive grower family" is now "Add an olive grower family".
- Same place, same kind of line, and the screen opens as fast as before.
- Nothing in the towns themselves changes.
- For us: rules in `scripts/cards/fix_facts.gd`; which line belongs to which cause is in `data/cards.json` (`mend_by`).

## v1.523 · Trodden earth between the doors
- **The worn ground shows better from high up** (second round of LOOK2). Bare earth is paler and dusty now, and the grass beside it darker. Before, the two were almost the same colour.
- **Short trodden tracks** run between the buildings: from the door of a store house, stable, kiln and the like to the lane and to the nearest other doors, fountains, shrines and piazzas, up to about 20 m. They bend round houses and leave out steep ground, vines and the beach. None runs over the open hill: a track is never farther than 8 m from a building, lane, piazza or yard. Its edge fades into the grass.
- **The edge is broken.** Clumps of grass reach into the earth and small patches of it stand alone. The earth itself is darker in the middle, paler at the rim, with small stones in places.
- It is all paint on the ground: nothing solid, no walls, no steps. The bare hills are as they were. No rule of the game knows of it; nobody walks differently.
- **Switch:** Test tools, "Worn ground: tracks" (on). Off gives the worn ground of v1.512; "Worn ground" off gives the oldest. To start without it: `--oldtracks`.
- **Cost:** none that can be measured: at the usual height a picture took 1523.1 ms with it and 1522.8 with the first round, taking turns (6 turns each, measured without a graphics card). No new draw calls or triangles (4,606 and 5,022,394 against 4,671 and 5,089,439). Not yet timed on Adam's PC.
- **After a click** tracks are looked for again only where something near them has changed, 3 to 4 ms in each picture as before. It takes 4 or 5 pictures where it took 3.
- Numbers: `data/ground.json`, `use`, `two`. Code: `scripts/ground_use.gd`, `shaders/field.gdshader`. Check: `tests/qa/ground_use.gd`.
- Pictures, the oldest, the first round and now: `docs/progress/adam-feedback-2026-12-28/look2b-1-usual-height.jpg` and `look2b-2-close-by.jpg`.

## v1.524 · Trees keep their leaves from high up
- From high up the trees keep their leaves. At As now, Medium and Low the cypresses had lost their foot, and the carobs, figs, olives and oleanders had gone thin or bare.
- The reason: Godot makes simpler copies of every model for far away, and for trees it threw leaves out. Those copies are no longer used for leaves.
- It costs your graphics card nothing: each leaf was stored twice, front and back. Now it is stored once and drawn from both sides, so the leaves of these trees need half the triangles.
- Very far off every other leaf is left out and the others are drawn larger, so that the tree stays just as full. When this starts, and how much larger: `thin` in `godot/data/trees.json`.
- Close by, and at High from your usual height, the trees look as before. They stand where they stood.
- The stone pine, the lemon, the bushes and the flowers in pots did not have this fault and are as they were.

## v1.525 · A piazza floor that people walk on
- **Piazza stones, second round (LOOK3).** In full sun the floor of a piazza was one pale even sheet. Now it looks used, and it is still calm.
- **Worn paler ways** run from stall to stall, and to the stairs and lanes. Build or remove a stall and they follow.
- **Darker and browner** under the stalls and in a broad uneven band along the walls. A little moss on the side that lies in shade.
- These are large soft differences. Single stones stay as alike as they were after the first round.
- **Not touched:** house walls (Gorgona's green stone too), lanes, stairs, quays, and the paving beside buildings.
- **Switch:** Test tools, "Piazza stones: new / old", at once. Old = as before v1.517.
- **Cost:** no draw call, triangle or picture more. Old against new in turns (on a machine without a graphics card): the same within the noise, at most 2% where the floor fills the picture. Not yet timed on your PC.
- Numbers: `calmer`, `life` in `data/piazza_look.json` (each explained there). Code: `shaders/paving.gdshader` (`life`), `scripts/stone_wall.gd`, `scripts/field/field_drawing.gd`. Checks: `tests/piazza_stones_test.gd`, `tests/qa/piazza_stones.gd` (pictures, and time with `--cost`).
- Pictures, oldest, round 1, round 2: `docs/progress/adam-feedback-2026-12-28/look3b-usual-height.jpg` and `look3b-close-by.jpg`.

## v1.526 · Curved breakwalls, and piers from them
- **Breakwalls can curve.** The Breakwall tool has the same two buttons as the quay: Curved and Straight (or press V while drawing). You can switch between corners, so one wall can have both. The stones follow the curve without gaps, and the big boulders stay on the sea side.
- **Piers can start anywhere on a breakwall:** from the harbour side, from the open sea side, and from its end. Choose the Pier tool, click on the wall, then click out over the water. A pier that is nearly square to the wall snaps to square; it may lean up to 40 degrees.
- A pier on a wall lies a little lower than the wall, so a short sloping boardwalk leads down to it. The boulders under it lie low.
- **People, mules and carts walk along the wall to the pier,** and goods that a boat lands there are carried back along the wall into town. The wall must join the land by a way people can use. If it does not, the pier is refused and the game says why.
- **Boats find their way round a curved wall.** They tie up at a pier on a wall as at any other. If a wall shuts the water in so that no boat can get to the pier, you are told.
- The end of a standing wall catches your click, so a second wall joins it neatly.
- **A wall with a pier on it cannot be deleted** until the pier is gone.
- Not allowed: a curve so tight that the stones would run into each other, and a wall that touches itself.
- Still to come: calm water behind the wall that looks and works the same (no breaking waves inside, boats unloaded faster).
- **Checks:** `breakwall_curve_test`, `tests/qa/bay.gd` (builds a curved wall with three piers in a saved town, sails boats, brings goods, saves and loads, deletes).
- Pictures: `docs/progress/adam-feedback-2026-12-28/bw1-curved-wall.jpg` and `bw1-piers.jpg`.

## v1.527 · Hand carts for the dockworkers
- **Every dockhouse worker has a hand cart** (HC1; free with the dockhouse). With it he brings 5 crates a trip where he brought 3, or 2 blocks of stone where he brought 1.
- The cart never goes up or down stairs. Where only stairs lead to the quay he goes by hand with 3, as before. So a way without steps from the dock to the store house is worth building.
- Where a cart's way and a way with steps both lead there, he takes the one that has all the goods there soonest: a few crates by the short steps, many crates by the longer lane. A cart's way up to a tenth longer counts as the same.
- He does not wait for a full cart: he sets off with as little as before.
- If stairs are built or a lane is deleted while he is out, he leaves the cart and carries what he has the rest of the way. Nothing is lost.
- The dockhouse's day allows as many trips as before; with the cart each brings more. Its card says how much.
- Mended with it: a landed good that was sent to another store house (the first was full or did not take it) still used the first one's answer about whether a cart can go there and how far that is.
- Numbers: `speed.handcart`, `loads.handcart` and `handcart` in `data/real_carry.json`; the load in the cart: `hand` in `data/cart_loads.json`. The rule is `sooner()` in `scripts/who_carries.gd`; the picture is `scripts/hand_carts.gd`.
- Tests: `tests/hand_cart_test.gd` (rules and whole days), `tests/qa/hand_carts.gd` (in a saved town: `--changes`, `--days=`, `--frames=`, `--keep=` and `--cartpics`).
- Pictures: `docs/progress/adam-feedback-2026-12-28/hc1-hand-carts.jpg` (in the town), `hc1-the-carts-close.jpg` (what they carry).

## v1.528 · Small faults mended
- **Dockhouse:** "Upgrade" on its card is only green where the bigger building has room. If not, the box says what is in the way, for example "No room: pier". Before, it was made bigger into whatever stood there.
- **Production screen:** where families go without a good and there is nothing to build for it, a short reason now stands beside "Short by 6 families": "They have it by now", "Other food was left over", "Enough is made", "Too little food is made". Before, there was nothing.
- **House card:** the box beside it (Upgrade and the others) no longer lies over the house. If the house stands there, the box moves a little up or down, or to the other side of the house. Your view of the town stays where it is.
- **Messages** no longer cover the title of the dock card, the New town page and the Production screen. They stand in the free strip between the top bar and the card.
- **Fill a gap:** the small pictures on its buttons are new and show the plants as they are now.
- **Looked at, and in order:** what comes back when you delete a building. It is half the coin of level 1, whether it was placed at a high level or raised later. The delete button says so before you click.
- **Looked at, and not found again:** a gap that once took 2 stone where the price said 1. All 27 fillings tried cost exactly what the button said, also with a quick second click.

## v1.529 · Calm water behind a breakwall
- **A breakwall makes a calm bay, and what looks calm is calm.** Before, two parts of the game each had their own idea: the boats counted how much open sea they could see in every direction, whatever side the waves came from, and the sea's picture had numbers of its own. Now there is one number for every spot: how much of the swell gets there. The water you see and the speed at which boats unload both use it.
- **Across the waves, not along them.** The waves always come from the same side. A wall that stands across them shelters the water behind it, a little less towards its ends, where the waves bend round. The same wall along the waves shelters nothing. Two walls work together, a wall over the mouth of a cove calms the whole cove, and straight and curved walls count the same.
- **In calm water:** no foam, no breaking waves and no white caps, only small ripples and a much softer swell; boats there rock less too. Coves and the lee of an island follow the same rule, so a few of them are calmer than they were.
- **Why there was foam behind walls:** the calm ended 30 to 58 m from land however good the wall was, some foam was always left round boulders and at the beach, white caps never asked, and the moving swell was not lessened at all.
- **Boats:** in calm water they unload twice as fast as in open water, in half sheltered water a third faster (the numbers of before). A boat that brings goods now goes by the water at its own berth; until now it went by the water at the town's first dock.
- **The cards say it:** a pier or dock in the bay: "Calm water: boats here unload twice as fast as in open water". A breakwall says what lies behind it, or that it does not stand across the waves.
- While you draw a wall, the coloured water is exactly the water that will be calm, and it is looked at further out than before (70 m). A wall calms the water once it is finished, not while it is being built. Deleted again, everything is as before.
- **Changed for present towns:** a harbour in a cove that faces the waves can be less calm than before, one on the sheltered side calmer.
- Numbers: `data/calm.json` (what counts as calm, how far a wall reaches, how fast boats unload, how soft the swell is). Rule: `scripts/calm.gd`. Tests: `tests/calm_test.gd`, `tests/shore_waves_test.gd`; in a saved town `tests/qa/calm_bay.gd`.
- Pictures: `docs/progress/adam-feedback-2026-12-28/bw1-calm-bay.jpg` (before and now) and `bw1-calm-boat.jpg` (two boats at a pier inside).

## v1.530 · No stop when a day ends
- **The game no longer stops for a moment when a day ends.** Since the store house's new rules (v1.510) one picture stood still for 0.2 to 0.3 s each evening, for as long as the town was still finding new ways for its goods.
- Why: at dawn a town plans who carries what where, and looks for each new way. All of that was done in one picture. Now it is done a little in each picture (25 thousandths of a second), while the clock waits at sunrise as before. The first moment of the new day and the look at the families (trades, needs, what follows) are spread out in the same way.
- The clock waits at sunrise up to 0.3 s longer than before (270 families: 0.6 to 1.1 s in all, before 0.6 to 0.9 s). Everything keeps moving meanwhile.

| The longest picture at the end of a day (thousandths of a second) | before (v1.520) | now |
|---|---|---|
| town of 270 families, day 1 after loading | 194 to 197 | 81 to 85 |
| day 2 | 95 to 104 | 68 to 74 |
| day 3 | 199 to 200 | 70 |
| day 4 | 61 to 63 | 61 to 63 |
| the same town on a slower machine, days 1 to 3 | 111 to 306 | 85 to 97 |
| town of 630 families, days 1 to 3 (before: v1.517) | 137 to 220 | 70 to 134 |
| the longest in the hours after, 270 families | 75 | 66 |

- **When a way opens** (the last stone of a stair, say) the town plans anew. That look at the plan is spread out in the same way. The 0.38 s measured there was from before v1.517; v1.517 had already taken most of it away.
- A click, a key, saving, New game and 10x in the middle of it are safe: a click or a save does the rest at once, New game throws a half made plan away.
- **Nothing that is counted has changed:** the same goods, coin, families and houses after every day as in v1.520 and v1.528, and the scripted game ends with the same word.
- Numbers: `spread.dawn_ms` in `data/play.json`.
- **Checks:** `tests/qa/day_end.gd` (new): `--what=times` measures the end of the day, `--what=same` gives one word a day for all a saved game holds; `--do=save`, `click`, `speed` or `new` does that in the middle, `--noon` does it at midday instead.
- Mended with it: right after loading the game wrote an error into its log, because the numbers of the store house had not been read yet.

## v1.531 · Big files split, part 1
Nothing changes in the game. The biggest script files are split by subject, so that a place is found sooner and jobs done side by side clash less.
- The file that drew the town is now four: the ground (lanes, back yards, the feet of houses), the piazzas, the buildings, and what is drawn over the town (plans, previews, marks).
- The town's main file is now four: walking and heights, placing and taking away, plots by the player's hand, and the rest (working the town out anew, the mouse and the keys).
- Every function was moved whole, with its comments. A new small check, `tools/run/split_check.py`, compares the old file with the new ones and finds anything lost, changed or doubled: 0 faults.
- The scripted game ends exactly as before, day by day and house by house.
- The check for a clean new game now looks at the shared values of these files too.

## v1.532 · Big files split, part 2
Nothing changes in the game. This is the second and last part of splitting the biggest script files by subject.
- The harbour's file is now three: the harbour itself (docks, piers, ramps, breakwalls and quays), the towns' boats, and boats to other places (outposts, founding, exploring, routes, the trading ship).
- The file of the daily rules is now two: the live goods with the ways that carriers go, and the rest of each day.
- The file of the screens is now two: the cards, and the top bar with buttons, hints and questions.
- The scene's file is now two: the land (islands, rocks, terraces, the signs on the map), and the rest (starting up, light and sky, the test switches).
- Every function was moved whole, with its comments, and `tools/run/split_check.py` finds nothing lost, changed or doubled.
- The largest file of the six was 276 KB; the largest of the new ones is 111 KB. The list of the town's files, in their order, stands at the top of `field_base.gd`.
- The scripted game ends exactly as before, day by day and house by house.

## v1.533 · The game moves to Godot 4.8
- **From v1.533 on, open the game with Godot 4.8** (you have it already). v1.532 is the last version for 4.7.2.
- The first time, Godot prepares all pictures and models again. That takes some minutes, once. The first start may stutter a little, also once.
- **What you will notice: hardly anything.** The same pictures to the eye, the same towns, the same rules. No script of the game was changed.
- **A little faster:** the rules (families, goods, people) need about 7% less computing, measured on our machines. The graphics card has a step less to do for smooth edges: the makers measured 5% in a scene of their own. What it brings on your PC is not measured yet.
- Your saved towns stay where they are.
- **If something is wrong with it:** the way back to 4.7.2 is in [the report](../docs/reports/godot-4.8.md), with your steps one by one.
- **Checked:** all rule tests, all stories, a whole game by script (the same result as before, day by day), the picture check, New game, and the late town in real frames. Three views of the late town [beside each other](../docs/progress/adam-feedback-2026-12-28/k6-godot-4.7.2-and-4.8.jpg).
- **Not checked:** Windows and a real graphics card. One person reported that on Windows 11 a game started from Godot is shown as "not responding". If you see that, tell me.

## v1.534 · Four faults between the new things
Nobody built anything new for this version. The new things of the last day (v1.505 to v1.532) were tried together, in a town that is played: about 2,500 acts in a chance order (building, deleting, stairs, piers, roads, trades, speeds, saving and loading in the middle, buttons and keys), in three towns: `late`, the town of day 270 and a new game. After every act the books were checked: no crate was lost or doubled, no load was on its way to nowhere.

Four faults lay between the new things. All four are mended:

- **A breakwall could be drawn through a boat ramp that was still being laid.** Now it is refused, as it is with a ramp that stands.
- **After a road was deleted, people and carts on other roads could stand up to 4 m too high or too low** until the town had caught up, and in a big town that takes some seconds.
- **"Map" at the top right was cut off** in a big town, when the bar at the top was full. The pictures now move closer together, and if that is not enough the plate with the town's name gets shorter.
- **"Enough is made" stood beside "Made 20, wanted 35".** Now it says "There are enough makers": it only takes them some days.

Measured again, v1.504 beside this one, on the same machine. In the town of day 270 a click that builds stopped the game for up to 2.1 s. Now it is 0.1 s for a shrine or a store house, 0.2 to 0.4 s for a road, and 0.6 s for deleting a store house or building a boatyard. In `late` it was up to 0.25 s and is 0.1 s, with a road 0.2 s as before. At 10x the game's clock still waits for the town after building, as it did before: in the town of day 270 often more than ten seconds. After a road in `late` it waits a little longer than in v1.504.

New check: `tests/qa/between.gd`, with one part for each fault that was mended.

## v1.535 · The dockworker's sack truck
- **The dockworker's cart is now an old wooden sack truck** (HC2). It has two small wheels with iron rims, a tall back of two bent rails with slats across, an iron plate at the foot and two handles. It is about half a metre wide. The big hand cart looked too big for 5 crates.
- He tips it back and walks behind it with both hands on the handles, with a load and empty. The wheels turn as he walks and stay on the ground, up and down hill and on piers.
- **The load tells you what he has, not how many.** Closed crates stand at the bottom and the good lies in an open crate or a basket on top. A small load is one crate, 3 are two crates high, 4 and 5 are three high. The stack ends at about his belt.
- What does not go in crates: one barrel of wine or one jar of oil by itself, one or two blocks of stone at the bottom, logs standing on end, sacks lying on each other with an open one on top, a table with a stool, tiles in layers. Most loads are tied with a rope.
- With two or three goods at once, the one he has most of is seen. Click on him for the rest.
- Only the look has changed: still 5 crates a trip (2 of stone), the same speed, and never over steps. The dockhouse's card now says "sack trucks".
- The old hand cart still stands at store houses, sheds and shops.
- To change it: `truck` in `data/cart_loads.json` (what stands on it for each good), `tools/kit/props/sack_truck.py` (the model), `push` in `tools/kit/people/new/holds.py` (his arms). Drawn by `scripts/hand_carts.gd`.
- Tests: `tests/hand_cart_test.gd` (now also: each load stands on the plate, wheels on the ground, handles in his hands), `tests/qa/hand_carts.gd`.
- Pictures: `docs/progress/adam-feedback-2026-12-28/hc2-sack-truck.jpg` (old beside new in the town), `hc2-loads.jpg` (what is on it for each good).

## v1.536 · Light: three hours, four more sliders
- **Three hours of light (LOOK4).** The panel "Light sliders" (Test tools, tab Look) now has three buttons at the top: **Morning**, **Noon** and **Late**. Each has its own sliders. A click holds the sun at that hour (7:20, 12:00, 16:40). Another click lets it go.
- As the day goes by, the light glides from one to the next, without a jump. The night stays as it is.
- **Four new sliders, so ten in all.**
  - **Sun height:** left is a lower sun with long shadows, right a higher sun with short ones. The clock does not change.
  - **Contrast:** how far light and dark lie apart.
  - **Brightness:** how bright the whole picture is.
  - **Corners:** how dark it is under eaves and at the foot of walls. You see it from close by only. It turns pale when it can do nothing: from high up, or with "Dark corners" off in Menu, Graphics.
- **Nothing has changed until you move one.**
- **What you had set before is now your Noon light.** Morning and Late begin as delivered.
- The button with two sheets copies the light you see to the other two hours. Click it again at once to take the copy back. The round arrow puts back the hour you see, not all three.
- F2 still shows old and new. **"Keep this"** now packs all three hours: six pictures, old and new, one sheet with all of them, your numbers and your town.
- Numbers: `data/light.json`. Rules: `scripts/light_set.gd`. Panel: `scripts/light_sliders.gd`. To make his numbers the game's own, copy the `light` line of his report into `own`.
- Checks: `tests/light_set_test.gd`, `tests/qa/light_sliders.gd` (real clicks).
- At rest it costs nothing. The lowest sun at noon draws more shadows: about 6% longer a picture on the cloud's machine, which is not your PC.
- Pictures: `docs/progress/adam-feedback-2026-12-28/look4-panel.jpg`, `look4-sliders.jpg` (each new slider at both ends), `look4-hours.jpg` (the three hours).

## v1.537 · Terraces in three heights
You choose how high a terrace is: 1.6, 2.4 or 3.2 metres. Draw the length as before. The wall then stays on the hill as a plan, and nothing is built or paid yet. Small round buttons stand over it: a cross, the three heights and the hammer from the plots. Click a height and the plan shows it, with its stone and its flat ground in numbers. You can turn the view meanwhile. The hammer (or Enter, or a right-click) builds it. The cross or Esc drops it. Backspace goes back to drawing its length.

A height that does not fit is grey. Point at it and it says why, for example that it would reach the terrace above.

A terrace that already stands can be changed too. In the terrace tool, click the new button Height, then the terrace. It becomes a plan again. The old wall stays and is worked until the new one is finished. The masons go along it once, taking the old stones away and laying the new ones. Higher costs only the extra stone. Lower gives back half the stone of the part that goes.

Trees stay where they are if there is still ground for them. If some have to go, you are told before you build. A terrace with a house, a lane or a cart road on it cannot be changed.

Height lines on the hill are now cream where any of the three heights fits, so there are more places for terraces, on gentle and on steep slopes.

## v1.538 · Stairs you shape
You can now choose the shape of stairs.

- Pick Stairs in Logistics and click an edge. Green stairs stay there, with small pictures beside them.
- Seven ways to go: straight, left, right, a landing and then left or right, or along the wall, a landing and back.
- Three widths: narrow, normal, grand. Three kinds of sides: open, a low wall, an iron rail.
- Click the hammer to build, or click the green stairs again. Esc drops the plan.
- What you picked stays for the next stairs. Where it has no room, the game shows a shape that fits.
- A picture that is grey has no room there. Point at it and it says why.
- Click stairs that stand and the same pictures open. Pick another shape and press the hammer: the new stairs are built while people go on using the old ones.
- The bin beside them takes them away. A single click no longer does.
- Wider stairs cost more stone, narrow ones less. Walls and rails cost nothing extra. A change costs only the difference.
- Stairs with a landing cannot be made into a ramp. Straight ones and those that turn at once can, where a ramp has room.
- People walk on every shape and find the shortest way over it. Nobody goes through a low wall or an iron rail, and nobody climbs the bank beside stairs that come down from a road. Carts never use them.
- Trees and bushes give way where stairs are built. Before, one could stand in the middle of the steps.
- Under the road beside such steps the low wall stays. Before, there was a dark gap.
- Stairs on a terrace go up and down with it when you change its height. Where a shape no longer reaches the ground, the stairs turn another way that fits, as wide and with the same sides. The terrace's plan tells you beforehand. When the height goes back, so does their shape.
- Only one plan is open at a time: picking the terrace tool drops the green stairs, and the other way round.
- Numbers: `data/stairs.json`, `shape`. Code: `scripts/stair_shape.gd`, `scripts/shaped_stone.gd`, `scripts/stair_plan.gd`, `scripts/stair_buttons.gd`. Checks: `tests/stair_shape_test.gd`, `tests/qa/stair_shapes.gd`, `tests/qa/stairs_terrace.gd` (with a terrace whose height changes).
- Pictures: `docs/progress/adam-feedback-2026-12-28/st2-1-shapes.jpg`, `st2-2-usual-height.jpg` and `st2-3-with-a-terrace.jpg` (2.4 m, half way to 3.2 m, 3.2 m, 1.6 m).

## v1.539 · Soft shadows for less
The softest shadow edges now ask less of the graphics card, and look the same.

- At High ("Shadow edges: Softest") each dot now looks at the shadows 16 times instead of 32. The edge is drawn just as wide as before.
- Reason: on Adam's card Godot 4.8 needs 4 to 6 ms a picture more than Godot 4.7.2 for the old 32 looks. With fewer looks both Godots were equally quick.
- Measured on his PC in the made town `late` (tests 041 and 042): at the usual height the card needs 37 ms instead of 44, close by 36 instead of 40, from high up 43 instead of 51. Godot 4.7.2 needed 38.5, 37.4 and 44.6 with the old looks, so 4.8 is no longer the slower one.
- Compared before and after, by day, late in the afternoon, at dusk and at night: on average a dot differs by less than 0.1 of 255, by 23 at the most. Pictures: `docs/progress/adam-feedback-2026-12-29/edges-usual.jpg` and `edges-close.jpg` (the first two of each).
- To go back: in `godot/data/quality.json`, "soft", "very": filter 5, wider 1.0.

## v1.540 · The old sea chart
- **Far out, the picture becomes an old sea chart** (your idea). From about 850 m it fades in within half a second: cream paper, inked coasts, hills in pen lines, a compass rose, thin wind lines, a title.
- It fades back at about 740 m, a little lower than it came, so it never flickers at the border.
- Each town is a small ink drawing. It grows in nine steps with its number of houses.
- Boats are small ink ships where they really are. Trade routes are dotted lines.
- An island nobody has explored is a faint dashed coast with "Terra incognita".
- Click a town: you fly there. Click a boat: a slip of paper tells its load, its way and when it arrives. Esc closes it.
- You can still turn, tilt and move. Names and towns turn towards you. By night it is dimmed as by lamplight.
- The chart stays away while you need the ground: with a tool in hand, a layer on the map, or the light sliders open.
- Under the chart the 3D town and sea are not drawn at all: 158 draw calls in place of 3,914 (measured in the cloud).
- Menu, Graphics, "Sea chart far out" turns it off.
- The heights and all other numbers are in `data/sea_chart.json`. After a change to an island's coast, run `tools/seachart/draw_chart.py`.

## v1.541 · An arch over your stairs
The pictures beside your stairs have a third row: flower pots, a lamp, a small shrine, and an arch over the stairs.
Each is on or off by itself. Click it once to add it, click again to take it away. You can do this while you plan stairs, and later on stairs that stand.
The arch is made after the archway in the Alassio watercolour: thick, rough brown stone, some patches of brick, and a ring of narrow stones on edge. It costs 2 stone. The pots, the lamp and the shrine cost nothing.
Straight stairs and stairs with a corner have the arch at their head. Stairs along a wall have it over the steps. Stairs that turn back have one wide arch over both flights.
Where a house with a blank wall stands close beside the stairs, the arch is built against it. It never goes near a window or a door.
The lamp hangs on the arch, or on the high wall beside the stairs, or on a stone post at the foot. It is lit at night with the lamps of the town.
The shrine needs a landing with a wall behind it. On a landing with low walls, the wall is built up a little to carry it.
Pots stand on the corner blocks, at the ends of steps and in the corners of landings. The middle of the stairs stays free, and everybody walks upright under the arch.
What has no room is grey, and its tip says why. It never stops you from building the stairs. If you then pick a shape that has room, it comes back by itself.
Everything is built stone by stone with the stairs. A timber frame holds the arch until it is closed.
Stairs with an arch cannot become a ramp: take the arch away first. Pots, lamp and shrine go while it is a ramp and come back with the steps.

## v1.542 · A lighter sea
The sea costs the graphics card less at High, and looks the same (SEA5).

- The surface of the sea was made of very small triangles, down to a few dots wide on the screen. A graphics card works out every dot along their edges two or three times. From about 55 m up the triangles now grow with the distance, as fast as the waves allow, and from about 640 m, where no wave is raised any more, the sea is a few big flat squares.
- Every dot of the sea asked up to 32 boats whether it lies under one of them. Now each triangle knows which boats are near, and that is almost always none.
- The land is painted before the sea, so the water under the island is hidden and not worked out. This was built on 25 December and measured on Adam's PC, but had been left switched off (`data/less_painting.json`, `order`).
- Close to the camera the sea is also worked out only once now, not twice.
- Waves too short to be seen from where the camera is are skipped, white caps read a smaller copy of their picture, the look down to the sea floor takes only as many steps as the floor's map has squares, and the floor is worked out down to 17 m of water, where the last of it fades out, not to 20.
- Pulling the camera back used to give the sea a small jolt at about 220 m. That is gone.
- The numbers are in `data/water.json`, `rolling`, `mesh`: `near_at`, `even_at`, `flat`.
- Measured on Adam's PC at High in the made town `late` (tests 046 and 050), the whole picture, before and after: usual height 43.4 to 41.1 ms, close by 36.4 to 32.1, beside the water 37.7 to 36.0, from 120 m 50.2 to 44.4, over open water 46.1 to 39.4, zoomed right out without the sea chart 53.8 to 26.3.

## v1.543 · The sea chart comes without a stop
- The first time you zoomed out to the sea chart, one picture took about 190 ms on your PC. The graphics card had to prepare the chart's drawing at that very moment.
- The chart is now drawn once, unseen, while the game opens or a save loads. The first zoom out is as smooth as the later ones.
- Nothing looks different, and nothing flashes when the game opens.
- The long picture on the first way back in was not the chart. It came at the hour when the first people set out with their loads, and it comes with the chart switched off too.
- Measured on Adam's PC (tests 043 and 051): the longest picture of the first zoom out went from 192 ms to 73 ms, as long as a zoom without the chart.

## v1.544 · Lighter ground close by
The ground costs the graphics card less at High, and looks the same (GROUND5).

- Paving, lanes and piazzas: the depth between the stones was looked for in 10 to 28 steps at every dot, though the shift is only one or two dots on the screen. Now it takes as many steps as the shift needs, mostly two to four.
- The paving is laid twice, turned against itself, so that it does not repeat. Every dot read the pictures of both. Now only the one that shows is read.
- Every dot of a piazza asked up to 24 walkways and 6 worn tracks how far away they are. Now they are painted once into a small picture from above, and painted again only when something on the piazza changes (`scripts/trodden.gd`).
- Open ground: the bumps of grass and of dry earth are read only where that kind shows, and what lies under a trodden way is not read at all. It saves only about a tenth of the reading, so little is to be expected from 60 m up.
- With the soft dark in corners on, every dot is painted twice. The ground is now worked out only once from 10 m on. Before, that was from 30 m on, so close by everything was done twice. The number is in `data/less_painting.json`, `first_pass`, `ground_near`.
- Measured on Adam's PC at High in the made town `late` (tests 048 and 049), the whole picture: close by 36.4 to 34.4 ms. From 60 m and 120 m up it brings nothing (42.8 and 42.9; 49.8 and 50.0).
- After loading a town, the game is slower for up to a minute. It works out the day's walks and the boats' ways. Since v1.538 most of that is kept in the save. A save made by an older version still needs it once.

## v1.545 · Spiral stairs, steep or gentle
Spiral stone stairs, and how steep any stairs are (ST3, and the steepness from ST4).

- **Two more ways to go beside the green stairs: round a stone post, turning left or turning right.** A level landing at the edge, a post of round stones, and worn blocks from the post outwards. Sides open, a low stone wall or an iron rail, all bent to the curve.
- **How far round follows from the height.** People need room for their heads under the upper turn, so low walls get part of a turn (0.7 to 2.5 m: a third to two thirds round) and from about 2.7 m it is a whole turn or more (4.7 m: about one and a half).
- **Little ground.** The usual width takes 7 m², however high; straight stairs of 18 steps take 10. Under the buttons it says so: "Ground: 7 m² (straight: 10)". For a low wall the straight ones take less.
- **People really walk round on the steps**, down and up, never through the post, and with the upper turn over their heads. It is slow: each metre counts double, for the way they choose, the time a trip takes and what you see: about a third more effort than straight stairs of the same height, so where both lead to the same place people take the straight ones. On foot only, and no ramp fits ("Stairs round a post: no ramp fits.").
- **Steepness: steep, usual, gentle**: three more buttons, for all stairs. Steep takes less ground, gentle more. It changes looks and ground only: people walk by metres and height, not by slope, so gentle stairs are a slightly longer walk and never a quicker one.
- Half built, change, Ctrl+Z, saving, New game and other terrace heights work as for the other shapes.
- Paths from the piers no longer run through your stairs to reach their foot: they go round.
- A click on an edge now tries every steepness before it says there is no room.
- Numbers: `data/stairs.json`, `shape`, `round` and `steep`. Rules: `scripts/stair_round.gd`; stones: `scripts/round_stone.gd`.
- With pots, a lamp, a shrine and an arch (v1.541): the arch fits over steep, usual and gentle steps, always with 2.3 m or more for people's heads; around a post none of the four has room, and their pictures say so.

## v1.546 · The town's book
- Each town now has a small book that writes itself. The first family, the first boat home with fish, a hungry week, the year's end: a line or two when something happens, and nothing when nothing does.
- Everything in it is true. Each line comes from something that really happened in your game. What the game cannot know for certain is left out.
- To read it: the small book beside the date, at the top right. When something new was written, a red ribbon hangs from the book. There is no message and no sound.
- One page for each year, the newest first. At the foot of the page you leaf to the year before or after. With more than one town, their names stand at the top of the page.
- A line with a small pin is about a place that still stands. Click it and the camera goes there.
- Esc, the cross or the same button close the book.
- It is saved with your game, and New game empties it. A game saved before this version gets a book that begins on the day you load it, and says so.
- It changes nothing in the game: there is nothing to manage and nothing to win.
- At most two lines a week (the first two weeks of a game share one name, so three can stand under "Spring, week 1"). What does not fit is not written later.
- In our test it cost about 2 thousandths of a second once a week, in a town of 270 families.

## v1.547 · The town's book, second version
- The town's book reads less like a list now. Only the very first thing a town makes for itself gets a line of its own.
- Everything that was new later in the year is told together in the year's last entry: "New this year: oil, lemons and cloth."
- What found no room in its week is told there too, one thing a year: "The osteria was finished in summer."
- The family that came first now runs through the book like a thread. After five years, and then every ten, it says that they are still here. It tells when their house grows. If they leave one day, it says so, alone in its week.
- This is told only as long as the game is certain that it is still the same family in the same house. If their house is taken down, the book says that and never names them again.
- A book begun in the version before goes on, with the new year's ends. The first family's thread is only in towns started from this version on.
- As before, the book only listens. It changes nothing in the game.

## v1.548 · More music by Italian composers
- Eight more pieces by Italian composers, ten in all now, about 32 minutes of music. New are a guitar piece by Carulli, a slow piece for two oboes by Albinoni, strings by Corelli, and five old records: Paganini on the violin (1914), "Torna a Surriento" for flute, violin and harp (1917), a serenade by Drigo (1914), "Nina" on the cello (1920) and the mandolin waltz "Speranze perdute" (1919).
- Each game now begins with a different piece, picked by chance. After that they go round in order, so none comes back before the others have had their turn. The 3 to 6 minutes of quiet between them stay.
- No two pieces of the same kind follow each other. All sound about equally loud, and none has singing.
- The five records crackle a little, as the Braga does. On two of them (Paganini and "Nina") the worst pops and the hiss were taken out.
- Every piece may be used in a game that is sold one day. Composer, players and licence are in the credits (© in the Menu), and in full beside each file in `godot/music/`.
- The Paganini sonata of the first plan is still not in: its site asks "are you human". The Paganini that is in is another piece, his Caprice No. 9 with piano.
- To take a piece out: delete its line in `godot/data/music.json`; the game then never plays it. (Its file and its credit can go too.)

## v1.549 · The sound of the place
- You now hear where you are. Until now there was music and nothing else. Each sound belongs to something that is really there, at that place, at that moment.
- **The sea:** small waves on stones in a sheltered cove, slower and heavier at an open cliff. The game looks how open each bit of coast is. The nearer you are, the clearer it gets.
- **From high up** there is only wind, and the sea far below as one soft breath. Zoom in and the town comes up to meet you.
- **Work:** hammer on stone, hammer on wood, a saw, only where a house, stairs or a quay is being built just then. A site that waits for its stone is silent. At night nobody works.
- **People:** a low murmur when many are on a piazza. No words. A mule's steps when one passes close by. A few gulls when a boat lands its fish.
- **The bell:** a chapel or church rings at dawn, noon and evening. A town without one has no bell. The first time a new one rings, you hear it wherever you look.
- **The seasons:** cicadas in summer where there are trees, crickets on warm nights. Winter has neither, and no gulls.
- In a pause and at 5x and 10x only the sea and the wind go on.
- It is soft: quieter than the music. When a piece of music begins, it steps back a little.
- **Menu:** a new row under the music, with a small picture of waves: how loud, and on or off.
- All recordings are free to use (CC0). Who made them is under © in the Menu and in `CREDITS.md`.
- Look first at: the harbour at dawn from close by, then zoom out slowly. Then a house being built.

## v1.550 · Big towns run almost twice as fast
- In a big harbour town the game was slow because of the processor, not the graphics card. This version takes a large part of that work away. Nothing looks different and every number of the game is the same.
- The sea under the boats is worked out for all of them at once. Boats far away and boats out of view get a simpler sum. Close boats ride as before.
- Which boats have to give way to each other is worked out on a second core, beside the picture.
- People, carts and the carriers with their fish and food are looked up quickly: the game notes where each of them is going and only asks again when something changes.
- People far away take their small steps a little less often. Such a step is about a dot and a half on the screen, so nobody can see it.
- The bars and panels are only drawn again when a word or number in them has changed.
- The load on a boat's deck is only laid out again when it changes.
- The time meter no longer looks for a Linux file on a Windows PC in every picture.
- On Adam's PC, at High and 1x: a town of 271 families went from 88 to 98 thousandths of a second a picture down to 47 to 63. His late town is as fast as before, because there the graphics card sets the pace, but its slowest pictures are shorter.
- After loading, the people in the lanes take about two seconds longer until all of them are there.

## v1.551 · One person's day
Click somebody who is walking, and the camera goes with them: at walking pace, a little behind and above.
One line at the foot of the picture says who it is and what they are doing: "One of the Poggi family, going home with fish." It changes when what they do changes.
Small above it stands their day so far, one row for each thing they did, with its hour. It is gone when you let them go.
When they go indoors, the camera waits before the door and the line says "At home." When they come out again, it goes along.
You can still turn and zoom. Moving the map, Esc, taking a tool or a click elsewhere lets them go.
The camera keeps out of walls, roofs and hills. Where the lane is narrow it goes up in good time and looks over the roofs.
Everything it says comes from the game's own rules. The game knows its carriers, shoppers and porters by name, so their whole day is followed. A walk for water, to a stall or to pick something belongs to a house, not to one person: there it follows that one errand, there and back, and then waits at the door.
Mules, carts and boats cannot be followed yet. A click on them, or on the number over somebody who carries, opens the small card as before.
The game itself is not changed by it: the scripted game gives the same words as before.
Also mended: a man with a rod now wears the same clothes on his way as at the shore.
Rather than climbing right over somebody's head, the camera now goes to the side sooner.
Also mended: the man and child of a fishing boat walk through the town in the clothes they wear aboard, and while their boat is out another of the family is seen carrying. Until now this never showed for houses on drawn plots. Families also keep to different sides of the lane again.

## v1.552 · No more long stops when you open a tool, a card or the Map
- **Cart road.** The first press of the Cart road tool stood still for more than 2 seconds on Adam's PC. The steepness of the hills is now worked out beside the game in the first seconds after a town opens, and the green and red ground is laid a little in each picture, from the middle of the screen outwards.
- **House cards.** A card is there at once. It used to wait for a walk that nobody had looked for yet (half a second for the first quarry or winemaker). Now that one number is left out and comes a moment later.
- **The store house's card** does the same with its distances.
- **The Map's "all food"** was the longest stop of all: 13 seconds in a big made town and 5 in a late one on Adam's PC. The numbers over the places are there almost at once; the arrows follow a little later, the nearest first. When something changes while the arrows are shown, the old ones stay until the new ones are ready.
- The small pills beside the arrows (porter, mule, cart) come the same way.
- In a pause the carriers' new plan is worked out a little in each picture too.
- A card is not made again while the mouse button is down, so a click on it is not lost.
- What is shown in the end is the same as before. Compared in two test towns: every house card, every store card, and the Map's numbers, arrows and pills for all food, fish and wood.
- In a big town the last arrows of "all food" come a few seconds after the press. The numbers come first.
- Not mended yet: the first press of the pier tool, the house boxes (function tool), the dock card and its New town page, the trade post's and the fountain's card, saving.
- Numbers: data/play.json "ahead", data/cart_roads.json "shade" picture_ms, data/track.json picture_ms.
- Checks: tests/qa/tool_stops.gd opens every tool, card and screen and times it; tests/qa/map_lines.gd compares the arrows.

Longest picture at the first press, on Adam's PC at High (a usual picture takes 45 ms), v1.550 and now:

| | late town | made town of 271 families |
|---|---|---|
| Map, "all food" | 5318 → 128 ms | 13167 → 143 ms |
| Cart road tool | 2309 → 99 | 3098 → 113 |
| Quarry card | 586 → 113 | 493 → 84 |
| Winemaker / lemon grower card | 513 → 123 | 764 → 162 |

A little slower than before: the second press of the Cart road tool in the big made town (97 → 161 ms).

## v1.553 · The game closes again when you close it early
- **The game closes again.** In v1.552 the game could stand still for ever when it was closed in the first seconds after a town had opened, and had to be ended by hand. It now closes within about 2 seconds at any moment.
- The reason: v1.552 works out the hills for the Cart road tool beside the game. If one of those jobs was still waiting for its turn, Godot 4.8 waited for ever while closing.
- Now those jobs are broken off when the town goes, and the game makes sure that nothing is left waiting in line. That covers other work too, such as files that are read ahead.
- Saves were never harmed: what was being saved is written down before the point where the game stood still.
- Check: tools/run/quit_check.sh late town270 closes the game in every way at six moments, and looks from outside how long it still lives.

## v1.554 · The credits page names Adam first
- The credits page (Menu, the © beside the music) opens with "Borgo, a game by Adam", then "Built with Claude" in the words Adam agreed to, then Claude's own ideas: the town's book, one person's day and the sound of the place.
- Everything else on the page is as it was.

## v1.555 · People walk side by side
- People who set out together no longer walk inside one another. Families out shopping, porters, a father and his child, and the sellers of one house each have their own place in the group: two side by side, the next ones a step behind.
- The fisherman and his child walk side by side down to their boat in the morning. Before, both were drawn in the same place for up to 37 seconds.
- The child on that walk is drawn walking again. Since v1.471 the child had come down half sunk in the ground, in a wrong pose.
- Nobody sets out sooner or later than before, and no number in the game has changed. Only where people are drawn has.
- The camera that goes along with one person now sees a wall or roof sooner and glides past it. In 34 test days it jumped in 9 before and in 2 now. It also looks straight down on people less often.
- When a house grows a floor while you follow somebody, the camera now notices and rises with it.
- Still to see: people of different houses who happen to walk the same way can overlap for a moment, and some people on their way to the well or a stall still cut through the corner of a house.
- Numbers to turn: `data/live_view.json` "abreast" (how far apart), `data/movers.json` "beside_m", `data/beach_haul.json` "morning", `data/one_day.json` "camera".

## v1.556 · The hills for the cart roads come with the game
- **The bare hills for the Cart road tool come with the game** (BAKE1, Adam's idea). How steep each spot of the four islands is was worked out on your PC each time a town opened. The hills never change, so this is now stored in four files (2.8 MB together) and only read. The answers are the same to the last bit.
- **It is there sooner.** Measured here, without your PC: the sums took about 220 to 280 ms, reading takes about 3 ms (5 to 7 from the disk), plus 8 ms to check that the files are right. In the late test town the hills were ready 6 to 9 seconds after the work began, because it stood in line behind other sums. Now it takes under 0.2 seconds. If you used the Cart road tool in that moment, the picture stood still for 4 to 7 seconds; now for 0.2 to 0.5.
- **What you build is still worked in on your PC**, over the stored hills and only round it: terraces, levelled piazzas, quays.
- **Your question, a terrace changes the ground, is now a test.** On each island a terrace is built, half built, made higher and lower, and taken away; a piazza is levelled, a quay laid, the town saved and loaded. After each step the colours, the slopes and what a cart road may do are held against the whole island worked out afresh.
- **The test found an old fault, now mended.** While a terrace was being made lower, a spot at the back of the old, wider flat could keep its old colour until the work was done.
- **Closing the game early stays quick:** with and without the files, 120 closings in the late and the big test town, none hung or took over 3 seconds.
- **Never a wrong answer:** each file carries a mark of the ground and the numbers it was made from. If the mark does not fit, or a file is missing or damaged, the game works the hill out as before and says so in the log. The marks do not depend on how Windows ends its lines, and `.gitattributes` tells git to leave the files alone.
- **After a change to an island's ground**, or to `smooth`, `land`, `grade` or `cross` in `data/cart_roads.json`: run `godot --headless --path godot -s res://tools/bake_hills.gd` and commit the files. `tests/cart_hills_test.gd` fails until that is done.
- Code: `scripts/cart_hills.gd`, `scripts/cart_roads.gd`. Files: `data/islands/<name>_hill.bin`. Check in a real town: `tests/qa/cart_hills.gd`. To start with the sums instead: `--nohills`.

## v1.557 · Families that make food eat other food too
- A family that fishes, gathers, bakes or grows lemons ate only its own food. It could never have "2 or 3 kinds of food". Now it goes to the stalls for other kinds, as other families do.
- **You will notice first:** open the card of a fishing house. Its food row now shows two or three kinds, not only its own. In a small town that takes two days. In an old, rich save it can take up to two weeks: the larders are still full of their own food and are eaten empty first.
- For each crate it fetches, it leaves one crate of its own to the town. When old crates of its food still lie about, it makes one less.
- It keeps its own crate when its larder is empty, so nobody goes hungry through this. A level 1 family lives as before: it asks for one kind only.
- Fishing houses now reach level 3 much sooner. Each then builds a tartana. That takes wood and brings tuna.
- Well-fed families pay more tax, so coin piles up sooner. This is what you chose (A). In the test game about 27 coin a day are left over from day 80 on; before, that came about three weeks later.
- **Delicacy** now counts when the family ate shellfish or salted fish at one of its last three sunrises. It used to be only the last one, so it came and went.
- For us: rules in `scripts/own_food.gd`. The scripted game also says how many families have 2 and 3 kinds of food, and where the coin comes from and goes. `--freshfoodold` plays the old food rule, `--freshon=30` plays 30 days longer, `--freshkeep` keeps wood back for its boat, `--freshtry=coin/upkeep/crowd_extra=0.6` tries one other number.
- **New check words of the scripted game:** `58293a1f5401488f25c62d0f34666ff2`, houses `ebd3939e641f066a46a5d52aa3f941d3`. With `--freshfoodold` they are still the old ones.
- Picture: `docs/progress/adam-feedback-2026-12-29/food1-fishing-house.jpg`.

## v1.558 · Borgo as a program of its own
- Borgo can now be started with a double click, without Godot: a folder `Borgo` with `Borgo.exe` in it, for Windows 10 and 11. About 480 MB as a zip, 700 MB unpacked.
- **Your towns are the same ones.** The program reads and writes the very folder the game uses today, so you can go back and forth between it and Godot.
- **Where it comes from:** v1.563 is on <https://github.com/adamglenwines-beep/Rio/actions/runs/52598217610>, under "Artifacts", until 29 March 2027. Later ones land on the Releases page, once the button is pressed. Extract the zip and the zip inside it, open the folder `Borgo`, double-click `Borgo`.
- The first time, Windows says "Windows protected your PC", because the maker is not registered with Microsoft: click "More info", then "Run anyway".
- **To make it again from any version:** on GitHub press Actions, Program, "Run workflow" (the button shows once the default branch is `main`: Settings, General). Or without that: double-click `make-borgo.cmd` in the Rio folder. It uses the Godot on the PC (or fetches it) and puts a link "Borgo" on the desktop.
- The window is called Borgo and has the game's own house as its picture. F1, the diary of freezes, the music and the settings work as before; reports and diary say when they come from the program.
- Nothing in the game itself changes: the scripted game played inside the exported program ends with exactly the same coin, goods, families and houses.
- A little quicker than from the editor, measured on a GitHub machine without a picture: an empty island is up in 9.5 seconds instead of 14, and playing two days of the late town took about 13% less computing. Not yet timed on your PC, where the graphics card decides most.
- For whoever works on it: `tools/program/make_program.sh` (Linux, GitHub), `make_program.ps1` (Windows), `check_pack.py` (is every file the game reads in the pack?), `.github/workflows/program.yml`. The project's name `Borgo Godot Test` must stay: the folder of the saves is called after it.

## v1.559 · New light by day, without the violet veil
- **The light by day is new.** It comes from your target picture of Porto Vecchio: a program compared the game's colours with it, and those numbers are now the morning's.
- **The violet veil in the shade is gone**, all day. White walls in shade are now stone-coloured, not lilac.
- **Morning:** stronger sun, darker shade. **Noon:** as bright as before; only the veil is gone. **Late afternoon:** stronger sun, but a lighter shade than in the morning, because the hill shades most towns by then.
- It glides from one to the next. From half past five in the evening until about half past six in the morning nothing changes: lamps and night are as they were.
- **The old light is one click away:** Test tools, Look, "Light: before 30 December". Moving a slider or pressing F2 brings the new light back.
- The sliders now start at the new numbers. F2 compares yours with the new light.
- **If you had kept slider numbers of your own, the game has forgotten them.** They were set on top of the old light and would be wrong on the new one.
- It costs the graphics card nothing: only numbers changed.
- What is less good: the open sea is a little greyer in the morning, and a town that lies in the hill's shade early in the day is darker than before. Tell me if either bothers you; each is one slider.

## v1.560 · The game says why, where you look
When something is wrong, the game now says the real cause in one short line, where you look. One click goes to what mends it.

- **The card of a house.** Under a need that is not met stands its cause: "Nobody brings in food yet", "No wood store yet", "No shrine yet". Click the line:
  - the missing building is in your hand, or
  - the camera goes to the place, or
  - a free home opens with the missing work marked.
- **A sign over the free plots.** When the next home cannot be built, a small sign stands there: "No new homes", with a picture of stone or wood and "0/1". You see it without pointing at anything. Click it: a free home opens with the missing work marked. Once somebody makes the goods, the sign turns calm: "Next home 0/1".
  - The number of free places at the top turns orange, and the list "Cannot go on" says it in the same moment. Before, only the approval's box said so, and the list came a day later.
- **When food, firewood, water or shrine suddenly falls,** the game says why, once: "Food 67% to 0%. The first fish is on its way."
- **"Approve more plots with the brush"** is gone from the approval's box. It now says "every approved plot has its house", with a button for the Plots tool.
- **The list tells of now.** It was yesterday's list. It said there was no wood store when one had just been built.
- **"14 firewood in town: enough" was not true.** The wood lay at the woodcutter's door, and nobody could buy it. Now it says "14 firewood lie here: no wood store yet", with a button.
- **Food that is bought but not eaten yet.** The card says so: "Bought: eaten at sunrise". The box beside it no longer says that they ate fish and also got nothing.
- **Families who came today.** They have no food until the next sunrise. The card now says "Moved in today: eats tomorrow". Before, one box said "No food stall to shop at" and the Production screen asked for another fisher family, while fish lay on the stall.
- **"14 houses are ready to upgrade."** It now says what is missing: "9 houses could move up, but lime is missing." It says so once, not again for every house. The dark Upgrade bar shows a small picture of each missing thing.
- **The boxes under the numbers at the top** say for how many families, and why. Lines with an arrow can be clicked.
- **The Production screen** shows what is in store now, the same as the bar at the top. "The stock falls" now speaks of the same week as the numbers beside it.
- **After paying for a bigger house** the game says "Paid. The goods are on their way to the house." The card says the same. Before, one said the builders had started and the other that it waited for goods.
- When the game is not sure of the cause, it says nothing.
- No rule, price or number has changed.

## v1.561 · Lights on the water
**The evening of lights on the water** (Claude's own idea)

Once a year, in high summer, a town with a church or a chapel sets small lights on the water.

- **When.** On one evening in the third week of summer. That is every 16th day of playing: week 7, 23, 39 and so on.
- **What happens.** In the morning paper lanterns are hung on lines along the houses at the harbour. They are lit one by one before the evening bell. After the bell people come down by their own lanes, some with a child, some with a lantern. They stand on the beach, at the stairs and on the quay.
- When the first light is on the water, the bell rings once more. The lights drift out and burn down. Boats that lie in the bay have a lantern too.
- Around midnight people go home. In the morning nothing is left.
- **The game does not announce it.** There is no message and no reward. The town's book writes one line the first time. After that it writes one again only after three years.
- **No rule, price or number has changed.** Only people who are at home that evening come. Whoever still works goes on working. The fishing boats go out at midnight as always.
- At 5x and 10x it goes by faster. The bell rings only at normal speed, as always.
- The town needs at least 4 families, and people need room to stand by the water.
- **To see it tonight in your own town:** Menu, Test tools, tab Look, "Lights on the water: this evening". Click it before the evening bell at 18:24, then wait for the evening at normal speed. After the bell it counts from the next evening. If your town has no church or chapel, too few families or no room by the water, the button says so. Click again to switch it off. The town's book does not write about these evenings.

## v1.562 · Scaffolding fits its house
Plain faults that were met while testing.

- **Scaffolding after a load.** A house that is being made bigger stood in scaffolding two floors high after a load, even when the house had four floors. It stayed so until something else was built. Now the scaffolding is as high as the house at once.
- **Test tools, "New stonework".** Pressing it could give a script error in a town without drawn plots, and part of the piazza was then not drawn. Mended.
- **Test tools and the light sliders.** The open panel of the light sliders lay over the button "Dusk". Now the panel steps aside while the Test tools are open, and is back when they close. Where the screen has room for both, both stay.
- **Production screen, "Plant a terrace nearby".** The game was right: in the saved town of the checks the olive grower really has no olive terrace. The check was wrong, and is mended.
- **Black strips under houses** in two test pictures: they are not in the game as you play it. Only the simple renderer that the cloud uses for quick pictures draws them. Nothing was changed.
- New checks: `tests/stone_switch_test.gd` (the stonework switch) and `tests/qa/works_load.gd` (scaffolding after a load).
- Picture: `docs/progress/adam-feedback-2026-12-30/faults4-scaffolding.jpg`.
- **Scaffolding round a cottage.** A low cottage that was being made bigger had scaffolding four floors high, far over its roof. Now it ends just above the eaves.
- Its height comes from the cottage's own storeys (`storey_m` in `data/cottages.json`). Picture: `docs/progress/adam-feedback-2026-12-30/faults4-cottage.jpg`.

## v1.563 · The town's book draws, and a town has a window
Two things in the town's book, both Claude's own ideas: it draws and can be printed, and a town can have a window.

**The book as a real book (BOOK3)**

- The town's book has drawings now, in ink. The well on the first day, the first house, the first boat, the first pier, piazza, terrace wall and stairs, each church or chapel, a new town, and the town at 25, 50, 100 families and on.
- Every year ends with a drawing of the whole town, always from the same place, so you can leaf through and watch it grow.
- At most four drawings a year, and the one at the year's end. The last place is kept for something rare. Hunger, a family that left, a house taken down and a quiet season are never drawn.
- You notice nothing of it: no sound, no message, no flash. It is drawn in daylight; what happened late in the day is drawn the next morning. If nothing can be seen well from any side, there is no drawing.
- In the open book there is a new button, "A copy to print". It writes the whole book as a PDF for small pages (A5), with its drawings, in the game's own folder "books". The book then says where it lies, and a click on that opens the folder. An older copy is never written over.
- The first page has the town's name and its first and last year. Each year begins on a new page. While the town lives, the last page says "The book goes on."
- A town you started before this version gets drawings from now on. What happened earlier stays without one.
- The drawings lie in small files beside your saved games. If one is missing or broken there is just no drawing, and nothing else happens.
- No number in the game has changed, and the words of the book are the same.
- Numbers to turn: `data/town_book.json`, "drawing" (what is drawn, how many a year, from where) and "printed" (the page, the letters, the words).
- Known: a town on an island far from where you look can be drawn without its terrace walls.

**One window, all the years (WINDOW1)**

- A town can have a window now. Open the town's book: at the top left of its page is a small window with shutters. Click it, move the map until you like what you see in the frame, and click "This is my window".
- From then on the game takes that same picture once every season, at the same hour of the day. No buttons, signs or outlines are in it.
- Later the small window opens the pictures. Leaf with the arrows, the arrow keys or the wheel. The frame stands still and the next picture comes softly over the last, so you see only what has changed. Below it stand the season and the year, nothing else.
- "Another window" chooses a new view. A new row begins, and the old one is kept.
- Nothing is announced: no sound, no message. The town starts with a picture on the day you choose the view. Earlier years have none.
- Each picture is taken in ten strips, one in each picture of the game, so that you should not feel it. If the hour is missed, it is taken on a later day of the same season.
- The pictures are plain .jpg files in the folder "windows" beside your saved games, about 0.3 MB each: about 25 MB for twenty years of one town. If one is lost there is an empty sheet in its place, and nothing else happens.
- No rule and no number of the game has changed.
- Numbers to turn: `data/town_window.json` (size of the picture, strips, how softly one follows the other, the words).
- Picture of the drawings: `docs/progress/adam-feedback-2026-12-29/book3-drawings.jpg`; six years in one window: `docs/progress/adam-feedback-2026-12-30/window-row.jpg`.

## v1.564 · More tools and cards without a stop
- **More tools and cards without a stop.** The Pier tool, the house boxes, the production screen, the cards of the town, the dock, the trade post and the store house, the New town page and saving no longer make the picture stand still.
- **Pier.** How deep the water is round the town is worked out beside the game before the tool is taken.
- **Boxes.** The houses wait unseen while the boxes are shown, so they are back at once. Before, all of them were built again.
- **Saving** is written down beside the game. "Saved" appears when it has really been written. A save that is broken off halfway never takes the place of a good one: it is written under another name first.
- Leaving for a new game or another save waits until the save is written, and stays in the town if it could not be written.
- **Production screen**: the list is there at once, the side of the chosen good one picture later. **House card**: the photo of the house comes two pictures after the card.
- **Picking places for a store on the map**: the map turns grey when the shapes of all places are ready, a few pictures after the click.
- What is shown in the end is the same as before (14 pictures of cards, boxes, town and pier compared with v1.550: only the version number and what moves by itself differ).
- Still longer than wished: the boxes, when the snap setting of the zone tool was changed just before. The plots are then planned again in one go.
- Checks: tests/save_safe_test.gd ends the game by force in the middle of saving; tests/qa/boxes_same.gd and tests/qa/depth_same.gd compare what is drawn.
- **On Adam's PC** (his timing test, late town, High): the Pier tool 1.0 s before, 0.08 s now; picking a place for a store 0.48 and 0.08; boxes 0.22 and 0.05; saving 0.22 and 0.05. Of 56 things tried, 21 stopped the picture for more than 0.1 s, now 1.

## v1.565 · The far island's walls in the book
- A drawing in the town's book of a town on another island shows its terrace walls too, wherever you are when it is made. Before, they were missing while you were far away.
- The drawing now borrows the way of the town's window (WINDOW1): the far island is shown whole for one picture, on a layer that your own view does not see. Both use the same few lines, and never at the same moment.
- Not timed on a real graphics card yet. The estimate for a GTX 1050 Ti is 8 to 15 thousandths of a second, once for each drawing.
- Checks: tests/book_drawings_test.gd, tests/town_window_test.gd, tests/town_book_test.gd; tests/qa/book_drawings.gd in a real town (45 checks).

## v1.566 · Loading a big town: up to speed sooner
- After you load a big town the game should run at its usual speed at once. Until now it could be slow for more than a minute, with the clock standing still. The likely cause was found: the game threw away all the ways of the people that were saved with the town, because Git on Windows changes the line ends of our files. It now looks only at the words in a file. **Put right on 30 Dec, after two more tests on your PC:** a town saved there keeps all its ways, but it did so before this version too: its clock stands for about 1 second after a load, with v1.550 and with this one. The ways are lost, and looked for again, when a town is loaded for the first time after a new version, or comes from another computer. That is the case this version makes quicker.
- After a new version the ways do have to be found again, once. That takes about half as long now.
- After a load the people are back on the lanes sooner.
- Fewer small stutters in big towns. The top bar, the list of who is on the road and the drawing after a change in town now do their work in small parts, spread over several pictures.
- Nothing looks different and every number of the game is the same.
- **On Adam's PC** (271 families, High, 1x, against v1.550): in the first 20 seconds after loading 62 and 60 ms a picture, in the next 25 seconds 61 and **48**, after that 47 and 47: there his graphics card sets the pace. The late town is the same as before. A town saved on his own PC gains nothing more: it was quick already.

## v1.567 · The light by day, two rounds further
- **The light by day, two rounds further.** Your target picture is still the aim, and the first new light (v1.559) is the start.
- **No rose in the shade any more.** After the violet was gone, shade still leaned to plum. Now it is a plain warm brown-grey, all day, on plaster, stone and grass.
- **The sea has its blue back in the morning.** Its own colours are set apart from the rest of the picture now, so the town can be softer without the sea turning grey.
- **A town in the hill's shade early in the day is lighter:** about halfway back to how light it was before v1.559, and colours are a little stronger again.
- **From about 14:00 to 16:30 the shade is lighter.** At 15:00 the hill already covers whole towns while the light was still set for noon. That was too dark; it now glides over.
- **Late afternoon:** the shade a little lighter once more, colours a little stronger; sunny walls as before.
- **Noon** keeps its brightness. From half past five in the evening to about half past six in the morning nothing changes.
- **Both older lights are one click away:** Test tools, Look: "Light: before 30 December" and "Light: v1.559". F2 or moving a slider brings today's light back.
- **If you had kept slider numbers of your own, the game has forgotten them once more**, because they were set on top of the light before.
- It costs the graphics card nothing: only numbers changed.

## v1.568 · A new land: the real Vernazza
- **You can begin a game on the real ground of Vernazza**, one of the five towns of the Cinque Terre. **Menu, "New game: Vernazza".** The game closes and opens again by itself, then you stand there. "New game: Capraia" brings you back.
- **Nothing you had has changed.** A new game still starts on Capraia, and all four islands are as they were, to the last number.
- **It is the real place, at its real size:** the harbour behind its hook of rock, the castle's rock (34 metres high), the flat ground behind the harbour, the valley where the main street runs, and the steep slopes on both sides.
- **Why Vernazza and not Riomaggiore:** of the three towns I measured it is the only one with a real harbour and flat ground right behind it, so boats, a piazza and the first houses have room.
- **What is made up:** the back. The real mountain goes on up to 800 metres; here it drops into the sea over a wall of rock, and a low ridge closes the valley. So it is an island. The two rocks out in the bay are left out.
- **It lies where Capraia lies**, with Giannutri, Palmaria and Gorgona around it as always. There is room for about a third more families than on Capraia.
- **It can really be played.** A town was played there from the first well: 52 families after 46 days, a trading ship in the harbour, a boat out to Palmaria.
- **I chose** the three springs, the woods, the quarries, the clay, the fishing grounds and where vines and lemons grow.
- **Each saved town knows its land.** Load a Capraia town while you are on Vernazza and the game opens again on Capraia, and the other way round.
- The heights come from the Region of Liguria's own height map (free to use, also in a game that is sold; the Region is named in the credits).
- **A little heavier to draw than Capraia**, because there is twice as much land: about 10% from the usual height, 20% when all of it is in view. Capraia itself costs what it did.
- Pictures: `docs/progress/adam-feedback-2026-12-30/vernazza-1-real-and-game.jpg` and `vernazza-2-town.jpg`.

## v1.569 · Sea monsters on the old chart
- **Sea monsters on the old sea chart.** Beside each island that nobody has been to yet lies a monster. Chart the island and its monster fades away.
- There are six, drawn as on the charts of about 1540 to 1600: a sea serpent, a whale with two spouts, a sea horse, a great octopus, a giant lobster and a sea hog.
- Two pictures are always there, also when everything is charted: a pair of dolphins and a crowned siren with two tails. In two corners a head blows the wind.
- Same pen, ink and paper as before, with a thin wash of colour. All of it is drawn as lines by the chart's own tool, nothing is copied.
- Which monsters you have, where they lie and which way they look belongs to your game: they stay the same and are kept in the save. Another game has others.
- Nothing lies under a name, a coast, a route or a ship. When a boat sails over a monster, it dives and comes up again behind it. A new route over its place sends it to another one.
- They stand towards you when you turn the chart, as the towns do.
- To change them: `data/sea_chart.json`, part `beasts` (size, how near to the island, how strong the ink). The drawings: `tools/seachart/beasts.py`. After a change to an island's coast run `tools/seachart/draw_chart.py`: it also works out anew where the sea is free.

## v1.570 · Decorations
- The Build menu has a new tab, Decorations, with a picture for each piece: bunting, pale bunting, a string of lights, two lamp posts, two wall lamps, a lemon and a bay in a pot, and eight kinds of tree.
- They are free, stand at once and change no number in the game. The piece stays in the hand for the next one. R turns it, or changes the colours of bunting and pots. Ctrl+Z takes it back; the bin at the end of the row (or the Delete tool) takes one away.
- Bunting and lights are hung with two clicks: on a wall, on a lamp post, or on open ground, where a wooden post comes by itself. They hang in a curve, and higher by themselves where they would touch heads or carts.
- Wall lamps look for a piece of plain wall near the pointer, clear of doors, windows and shutters. Pieces on the ground follow the slope and cannot stand on a lane, before a door, on steps, or where people, mules and carts walk today. Nothing goes into the sea.
- When a house or a wall goes or is made bigger, or a lane is drawn, the pieces there move to the nearest place that fits, or go with it.
- At dusk they light with the town's other lamps: glowing glass and bulbs and a soft pool on the ground. Only the ten lamps nearest to you are real lights.
- Saved with the town; a new game starts without them.
- Numbers and words: `godot/data/decorations.json`. Rules: `scripts/decor.gd`, the tool: `scripts/decor_tool.gd`, drawing: `scripts/decor_view.gd`, the row in the menu: `scripts/decor_bar.gd`.
- Two asset sheets for Gemini, with the text to paste, in `docs/mockups/decorations/`. They are laid by `tools/run/decor_sheets.py` from pictures of `tests/qa/decor_sheet.gd`.
- Checks: `tests/decor_test.gd` (rules), `tests/qa/decor.gd` (in a real town), pictures: `tests/qa/decor_shots.gd`.

## v1.571 · Buy from the ship what the town cannot make
**What a town cannot make yet, it can buy (TRADE1).**
- The trading ship now also sells lemons (2 coin), wine (3), pottery (4), oil (5), clothing (5) and furniture (9): about three times what it pays you for them. It helps a town through until its own vines bear; making it yourself pays.
- You choose at the trading post what the ship brings. Nothing is bought by itself.
- The trading post has a new card in pictures and numbers: when the ship calls, how full its hold will be, what that costs of the purse, and a line for each good: how much lies here, the button that sells it, and - and + to ask for it.
- A good is either sold or asked for, never both. Buying always costs more than selling brings, so no coin can be made by sending goods round in a circle.
- The ship brings no more than is missing: what still lies unsold in the town is left out, and once you have makers of your own it brings only what they fall short by. So the buying fades by itself and never takes their work.
- What is bought is carried like everything else: from the quay to a store house and from there to the stall. A stall nearer than the store gets what it needs first, and when no store has room it goes straight to the stall. Furniture is fetched by the families at the store house or, when there is none in their reach, at the quay.
- While the ship brings a good, only the families that ask for it buy it. (Before, families who had not asked for wine drank two crates of every three.)
- You can now ask for up to 40 of a good (30 before). The hold is 40 for all goods together and the ship calls every second day, so for 29 families that want wine it is enough every other day. A large town cannot live on the ship.
- Clay, lime and flour had a price already but could not be asked for; now they can.
- When a family goes without: "The ship brings too little wine", or "Buy wine from the ship" where nobody could make it; a click opens the trading post. The graph says it comes from the trading ship.
- Checks: `tests/trade_test.gd`; the late town without winemakers on the ship's wine alone, saved with crates under way: `tests/qa/trade_buy.gd`; the card with real clicks: `tests/qa/trade_card.gd`.

## v1.572 · The evening of lights: people who bend, turn and sit
**The evening of lights on the water: the people live, and the lights drift like lights** (Claude's own idea, second go)

- **Whoever sets a light goes to the water and bends down for it.** In a family with a child it is the child who does it.
- **They look about.** Each follows a light with their head. Now and then two who stand beside each other turn to each other. A child may point at its light.
- **Nobody stands like the next one.** Some hold their hands together. A few sit: on the beach with their arms round their knees, or on the quay with their legs over the edge. At most nine in a town.
- **The lights gather and part** in a light breeze, another one each year. They go round boats, and none drifts on to the land.
- **Some burn out early, and one burns longest,** alone on the dark water until just before dawn.
- It is still the same quiet evening: no message, no reward, and no rule, price or number has changed.
- **To see it tonight:** Menu, Test tools, tab Look, "Lights on the water: this evening", clicked before the evening bell at 18:24.
- On that evening the game works 0.6 to 0.7 thousandths of a second more for each picture (measured on a test machine, not on your graphics card). On other days nothing.
- Not yet good: whoever is still at work can walk through the people who stand there, and in the dark ends of a harbour people are hardly seen.

## v1.573 · The goal box leads the way
The box under the goal now says the next step in one short line with a picture. Click the line and the tool is in your hand, or the work is marked.

- **The first steps, one at a time:** a well, a road, plots, the tick, the red hammer. Before, the box told a newcomer to use the brush, and nobody was told about the Plots tool.
- **Afterwards: what the town lacks now,** at most two lines: "No fish stall yet", "No woodcutter family yet", "Every home is taken: draw more plots". The answer comes from the same place as the line on a house's card. The box speaks of a terrace on the hill only when nothing basic is missing.
- **The price of homes.** While you draw or approve plots, a row in the box shows how many homes are free and what the others take, as pictures: stone 0/1, wood 0/2. The same stands over the big red hammer. After approving, the game says "4 houses approved. 1 must wait for stone and wood."
- **Plots that no road reaches.** The hammer passes over them. The box now says so and hands you the road tool: "No road reaches these plots: draw one".
- **Wood.** A new town starts without wood and stone. Its first 6 homes are free, and one of them must stand near woods (80 m), or nobody can cut wood. The box now warns while there is still a free home left: "No home near the woods: nobody can cut wood".
- **If all six stand too far away,** the town is not lost, but the way out is slow: save rent for a second well near other woods (8 stone and 50 coin, about 14 days). The box says so. No price, stock or rule was changed.
- **The food number in the first days.** "~67%" with the wave means: a part of it is only promised, from the first catch. Fish that lies in a larder now counts in the number. So it no longer falls to 0% when the town grows on its first day. The approval and all rules count as before.
- **The brush for approving** now says when there is nothing to approve yet.
- New checks: `tests/goal_box_test.gd` (the prices), `tests/qa/goal_box.gd` (plays a new game with real clicks and does only what the box says), `tests/qa/no_wood.gd` (a town far from the woods), `tests/qa/first_food.gd` (the food number, hour by hour), `tests/qa/goal_time.gd` (how long the looking takes). Words and numbers: `data/goal_box.json`.

## v1.574 · Where the wells reach, and where a cistern goes
- **Cottages stop at level 2, for good** (COT2, Adam: "Cottages stop at level 2 yes"). Before, that held only while their water came from a cistern: a cottage that a later well reached went on to levels 3 and 4, the town paid, and nothing was seen, because the model has two levels. Now the house's card says "A country cottage goes no higher than level 2", it is never marked ready, and builders already at work on a third level are called off and paid back.
- **New cottages keep out of every well's reach with their front door**, not only with their middle. At the edge of the reach a cottage could count as a house by the well.
- **With the plots in hand (drawn or approved) the ground no well reaches is grey, with thin lines through it.** It is the plots' own rule, the walk along the lanes, asked of the ground every 4 metres. The legend says how far the walk to the well is from where the pointer rests ("Walk to the well: 37 of 140"). The coloured edges along the lanes are now only for the Roads tool, so there is one language at a time.
- **With a cistern in hand:** green with a full disc = homes can come up round it; yellow with a half disc = its homes would be too far from the market. No colour = a well reaches it, no home has room there, or something is in the way. These are the colours and discs of the fertility view.
- **"Too far from the market" is a warning, not a ban.** No rule ever stopped such a cistern. Its homes would stand further than a family walks to the food stalls (220 by the lanes, `households.json` needs.food.reach). The words beside the building in hand say so too, also when a well reaches the spot, no lane is near, or no home has room.
- A small legend at the left shows each look with its words.
- It is worked out in small pieces, only while one of these tools is in hand, and kept until a lane, a well, a stall or a house changes. Aimed at 5 thousandths of a second a picture; a few single pieces take 8 to 25 (GitHub's machine, no graphics card) when the tool is first taken: `late` half a second in all over 36 pictures, `town270` nearly a second over 73. Not timed on Adam's PC.
- Numbers and words: `data/water_line.json` "ground"; `data/cisterns.json` "worth_...". Code: `scripts/well_ground.gd` (sums), `scripts/well_ground_view.gd` and `shaders/field.gdshader` (drawing).
- Checks: `tests/cistern_test.gd`, `tests/cottages_test.gd`; `tests/qa/well_ground.gd` in a real town (the ground against the rules, spot by spot).

## v1.575 · Land ahoy!
**Land ahoy! (AHOY1)** When one of your exploring boats comes near its island, you are told, and the news waits for you.

- **When:** when the boat has 90 metres of its own course left, about three quarters of a minute before it is there at 1x. On a very short way not before it has 60 % of it behind it.
- **What:** two strokes of a ship's bell, and at the right edge of the screen a round green button with a telescope. The words "Land ahoy!" and the name of the island stand beside it for nine seconds; later they come back while the mouse is on it.
- **A click takes the camera there,** out of the old sea chart too, if that is showing. The button stays until it is clicked, or until the second sunrise. Once the boat is there, it says "Giannutri, charted".
- **The line of text of before is gone** when the button has told you: nothing is said twice.
- The button keeps clear of every box, sign and card. If one is in the way it moves down, or to the left edge; under a very big card (the dock's, Production) it waits until that is closed.
- The bell obeys the slider and the switch "Sound of the place" in the Menu, and rings at every speed. Two islands in the same moment: two buttons, one bell.
- It is saved with the town: a loaded game shows its button again, without the bell. A new game has none.
- **The bell** is a real recording, given to everybody by its maker (CC0): craigsmith, "S29-12 Ship's time bells", freesound.org.
- Numbers: `godot/data/news.json`. More good news can use the same button: a kind in that file, a white picture in `godot/ui/news/`, and one line where it happens: `News.tell("land", key, where, "second line")` (see `scripts/news.gd`).
- No price, hour, stock or rule changes.

## v1.576 · No long stop after a load
After a load the picture stood still about four seconds into play: two seconds on Adam's PC, nearly all of it the boats' courses for the whole day. In a big town ten shorter stops followed, from the carriers.

- **The boats.** Nothing is worked out in one go any more. In the first picture every boat takes the course it had when the town was saved. If the save has none, boats that share a course start side by side. The real courses follow a little in each picture, and no boat jumps: one that is at sea keeps to its course until it is home.
- **Why it took so long.** The courses were worked out twice: once at the load, and once more as soon as the plan of the day was there (10 to 20 seconds later). The first time was thrown away. It is left out now.
- **The carriers.** One long way round the terraces of a big town took up to a quarter of a second in one picture. Such a way is now looked for over several pictures. Until it is found, the carrier goes on along his old way, or comes into the picture a moment later. The same holds after a new lane or building.
- Nothing counted changes: no catch, load, price or trip.
- New checks: `tests/qa/after_load.gd` (the first minute after a load, picture by picture: no picture may do the boats' or the carriers' work in one go, and no boat may jump) and four in `tests/sea_traffic_test.gd` (one way at most in a picture, and the same answer as in one go).

- **On Adam's PC (test 080, late town, High, 1x):** the longest stop after the load fell from 2.47 to 0.48 seconds; the boats' share of it from 2.0 to 0.04. After the first minute neither version stood still for over 140 ms in seven minutes; the usual picture was 40.1 ms before and 41.0 after, one run each.

## v1.577 · Gulls behind the boats
- **Gulls follow the fishing boats.** Three to seven fly behind a boat that has fish aboard, more the fuller it is. They come one after the other, go with it to the quay, and when the fish is ashore they break off one by one and fly out over the sea.
- They fly as gulls do: long glides and a few beats, leaning into the turn. Now and then one hangs in the wind beside the mast, and now and then one drops to the water and is up again.
- Only the three boats nearest to what you look at have them. A boat that comes home with nothing has none. A man who lands fish on the beach has two.
- **A few sit about the harbour:** on the rail posts of docks and piers, on the outer edge of breakwalls, and on two or three ridges near the fish stall. They look round, take a turn in the air now and then, and fly up when somebody comes too close or a boat passes. If their house is changed, they are up and look for another place.
- None at night: the first are there soon after six in the morning, the last leave around six in the evening.
- They fly round sails, masts, houses and hills. In a pause they stand still with the water.
- **One old fault went with it:** gulls cried when bread, lemons or wine came ashore too. Now they cry only for fish, so where you hear them over a landing, there are gulls to see.
- All gulls are one drawing and their wings are moved on the graphics card. From high above there are none and nothing is worked out.
- Numbers: `data/gulls.json` (how many, how large, how fast, where they sit; "on": false takes them all away). `--nogulls` starts the game without them.
- Checks: `tests/gulls_test.gd`; in a saved town `tests/qa/gulls.gd` with `--check`, `--cost` or `--gullpics=<folder>`; the bird alone `tests/qa/gulls_bench.gd`.

## v1.578 · The map of light, to try
- **A map of light, to try: Test tools, Look, "Map of light".** It is off when the game opens; the light you know stays as it was.
- With it on, shade knows where it is. For every metre round the town the game works out how much sky can be seen from there, and how much sunlight comes back from the ground and the walls.
- Look for it in a lane at noon: the shaded wall across from a sunlit one gets warm light from it. Lanes the sun does not reach are a little darker than before, open shade a little lighter.
- The grey seams round windows, corner stones and arches are gone, because the "dark corners" are not drawn meanwhile. The price: close by, there is less shade under a balcony or a cornice.
- It comes with a slow fade, after a short wait. When something is built, only the part round it is worked out again; when the sun has moved, the sunlight part.
- By day only: evening, night, lamps and the sea are as before.
- It should be faster at High too, but that is still to be timed on your PC.
- It is not kept: the next time the game opens it is off again.
- For us: `scripts/shade_map.gd`, numbers in `data/shade_map.json`, rules in `tests/shade_map_test.gd`; `tests/qa/shade_map.gd` takes the pictures, `shade_map_ways.gd` goes through building, another town, a load and a new game, `shade_map_time.gd` measures.

## v1.579 · Unknown sea lies under a cover
**The unknown sea is covered (FOG1).** You no longer see where the islands are before a boat of yours has been there.

- **In the world:** a plain, calm grey-blue cover with a soft edge lies over all the sea nobody has seen, as in other strategy games. The islands under it are not drawn at all, so nothing pokes out, from any height. Your island and about 110 metres of water round it are open. At night the cover is dark like the rest.
- **Your boats open it.** Every boat of yours (exploring, on a route, fishing, founding) clears about 50 to 100 metres round it, so an exploring boat draws a track into the cover. When it gets there, the island and its waters open from the boat outward in about a quarter of a minute. What was seen once stays open and is saved with the town. The trading ship opens nothing: it comes out of the cover and goes back into it.
- **When every island is known** the whole cover goes, and it costs nothing more.
- **Nothing tells where they lie.** The old sea chart shows bare paper there, with "Terra incognita" written loosely and four sea monsters anywhere in the unknown (no longer beside the islands). The dock's map has the same cover. Until a boat arrives an island is called by its side of the sea: "the north-east". What grows there and when the boat will arrive are not told either; when it is home again is.
- **The small map** has no buttons for unknown islands, the number keys do not fly there, no surf is heard, and no sign stands there.
- A click on the cover says how to explore it. Prices, hours and what boats can do have not changed.
- **Switch:** Test tools, Look, "Cover over the unknown sea". Off = as in v1.567. Numbers: `godot/data/unknown_sea.json`.
- A town saved before this keeps its islands open, with a way to each.

## v1.580 · Chapel, store house and cottage on a plot of four corners
**Three placed buildings can lie on a plot of their own (YARD1, built in the project chat).** Adam: "id like a version of some placed buildings to test doing in 4 corner plot version".

- **How:** Build, then the chapel, the store house or the cistern. Two pictures stand over the bar: the building only, as always, or on a plot of four corners. Four clicks draw the plot; before the fourth you see the building, the walls, the steps, all that gets in, the size and the whole price.
- **The bigger the plot, the more gets in.** Chapel: a paved forecourt, benches, cypresses, urns, lemon trees. Store house: a wide gate, crates, barrels, logs, stacks. Cottage with its own cistern: rows of vegetables with basil next to the house, lemon, fig and olive trees.
- **The cottage** only goes where no well reaches; its cistern is for that home alone, and it stops at level 2.
- **On a slope** the plot is cut into terraces with steps between them. Very steep ground is refused, and it says so.
- A plot costs a little coin and stone for each square metre; half comes back when it is deleted, all of it with Ctrl+Z.
- **Mended:** a store house taken away while goods were on their way to it stopped the picture of the carriers.
- Numbers: `data/own_plots.json`. Notes: `claude/yard1-notes.md`.

## v1.581 · The game tells how smooth it runs
The game now writes down how smooth it runs. A published study found that the usual picture says little about that, and the slowest 5% of the pictures nearly all.

- **The counter** in Menu, Graphics shows both: `24 a second · slowest 5%: 18`. The second number is the one you feel. It is good when it is at least four fifths of the first.
- **The freeze log** (`freeze_logs` in the game's folder) writes down every stop from a tenth of a second on; it was a quarter. A stop that comes a few seconds after its cause now says what happened last ("0.3 s after: a building placed").
- Every minute it writes the usual picture, the slowest 5% and the number of stops. When another town is loaded, a new game begins or the game closes, a line `SUM` follows for each speed, and one that says what the stops were made of. So every evening of play becomes a measurement.
- What was "the rest" is now two things: work that had waited for the next picture (people looking for their ways, for one), and what is left.
- Loading is told apart, and pictures with another window in front are not counted. The counting costs two or three thousandths of a millisecond a picture (cloud).
- A fixed round of five and a half minutes for Adam's PC, always the same: `docs/reports/smooth.md` says what is in it.
- Nothing in the game itself changes. The stops are mended in the next step, longest first.
- New check: `tests/smooth_test.gd`.

## v1.582 · A new town begins with a small store
Every new town begins with a small store: 8 stone and 12 wood. You see it in the top bar on the first day.

- **The first town simply has it.** The well costs what it did, and the first six homes are still free. The store pays for six more homes, so twelve can stand before you need a woodcutter.
- **A later town gets it from the old town,** together with the well's stone, by lane or by boat. Founding now takes 16 stone, 12 wood and 50 coin in all, and more stone where the ground slopes. By lane it takes at least four days (before: two), because the carriers bring 4 stone and 4 wood a day.
- **By boat you usually need one gozzo more,** or one tartana. The page "New town" at the dock shows wood as a row of its own.
- **If the old town has no wood, the site waits and says so:** "The new town's site waits: Porto Vecchio has no wood." The trading ship sells wood.
- **Nothing is lost.** Take the site away and all that was brought comes back. Before, 15 coin came back on top, out of nowhere; that is mended.
- **The trading ship never buys the first store:** it always leaves 8 stone and 12 wood in a town (before: 6 and 6).
- **How much easier it gets,** in a test town near the woods: twelve families on day 5 instead of day 8. On Vernazza: 20 families on day 8 instead of 12.
- **Wood still matters.** If no home is near the woods, the town now stops at twelve families instead of six. The box under the goal warns until then, and says how many more homes the wood pays for.
- Your numbers: `store` and `wood_per_day` in `data/towns.json`.
- For checks: the game's flag `--nostore` begins without the store, as before. New: `tests/qa/start_store.gd` (the start, day by day) and `tests/qa/start_shots.gd` (the pictures).

## v1.583 · The decorations as on your sheet: lamps, bunting, lights, pots
- The ten decorations that are not trees are made anew after the sheet Adam had refined. What stands in a town stays where it is: names, sizes, places and hanging points are the same.
- Lamps: cast-iron posts with a stepped foot, a fluted lower part and collars; scroll work on the arms; lanterns with a curved roof, a finial and small feet. Their glass is pale amber by day and shows the bulb and the bars behind it. It burns only from dusk.
- The plain wall lamp has a riveted plate, a strut and a ring. (The houses' own wall lamps are the old ones still.)
- Bunting: woven cloth with a hem and a sewn sleeve round the line, a tassel at each tip, and a cord tied at both ends. The pale one has a scalloped edge.
- String of lights: dark sockets and thin glass bulbs with a wire inside.
- Lemon and bay: a thicker pot rim with lime stains, larger leaves, a softly bent stem, more lemons. The same two pots stand in yards and gaps, so they change there too.
- Wooden post: grain along the post, iron pins, wire round its head.
- Each lamp is one surface now (three before). From about 17 metres Godot takes a simpler copy, from about 45 metres a simpler one still (`kit/props/decor/decor_import.gd` says from where).
- Putting one more piece no longer stops the game. The search for a free spot asks the cheap questions first and looks at the heights last; lines, pools of light and shines are drawn anew only near the new piece; and the models are fetched when the tool is opened.
- At night the ten real lights reach 7 metres instead of 8: hardly to be seen, and less for the graphics card to do.
- Models: `tools/kit/props/decor.py` (the pots: `tools/kit/props/plants.py`), shaders `decor_iron`, `decor_flag`, `decor_glass`, `decor_bulb`, `decor_rope`, colours in `data/decorations.json`. No new textures.
- Checks: `tests/qa/decor_click.gd` (what a click costs), `tests/qa/decor_parts.gd` (what each part costs at night).

## v1.584 · A lighter roadside shrine, and two more to choose from
**The roadside shrine is lighter, and there are two more to choose from (SHR1, built in the project chat).** Adam: "The first version of the 3 shrines are all approved and okay to be put into the ground".

- **With a shrine in hand** three small pictures stand over the bar and beside the pointer: the stone one, the plastered one and the one with a gate. Click one, or press 1, 2 or 3. All cost the same as before.
- **Shrines that stand already** become the lighter stone one: 1,066 triangles where there were 20,584, and one piece to draw in place of 18.
- **Under each** lies a small footing of rubble; the white slab is gone.
- Which one it is, is saved with the town (`look`). The three are made by `tools/kit/props/shrines_placed.py`; more in `tools/kit/props/SHRINES.md`.

## v1.585 · The tuna come past in spring
- **The tuna run.** Off Liguria nearly all tuna come between April and June. So in spring weeks 2, 3 and 4 and in the first week of summer a tartana now brings 7, 10, 10 and 7 tuna a day. In every other week it brings 5, as before.
- It is a gift: no week brings less than it did. A town without a tartana plays exactly as before, and nothing else about the seasons has changed.
- **What you see:** a small tuna beside the season in the top bar in those weeks (the mouse on it says how many), more tuna aboard the tartanas and on the stall, a line in Production, and once a year a line in the town's book.
- **To make the most of it:** a salting house with salt in it before spring. Without salt most of what is too much spoils. One salting house takes 20 fish a day.
- To look at it without waiting for spring: Menu, Test tools, "Tuna run: in spring". One press: every week. The next: off.
- For us: numbers in `data/trades.json` (`fleet.run`), rules in `scripts/tuna_run.gd` and `tests/tuna_run_test.gd`. `tests/qa/tuna_year.gd` counts a year with it and one without (`--notunarun`), `tests/qa/tuna_shots.gd` takes the pictures.
- When they come is from a published count at the net of Camogli (`docs/research/README.md`, 4). How many a tartana brings is picked.
- A better fed town also gets richer. With 10, 15, 15 and 10 a day coin lay about in the scripted game for 36 days, where 12 are allowed; so the run was made smaller. Together with the new start (8 stone, 12 wood) it is 3 days now. With the tuna switched off it is the same game as before, to the last coin.
- The boat upgrade of a fishing house says what a tartana brings today, so in those weeks it says more than 5.
- A salting house that has salted its 20 fish says it was full, and no longer "no salt".

## v1.586 · Harbour works take long
**Harbour works take long.** A quay, a pier and a breakwall no longer stand the moment they are paid for.

- **The masons lay a fixed length a sunrise.** A short pier takes 1 sunrise, a quay of 40 m takes 4, a breakwall of 100 m takes 16. The tools say so while you draw ("4 sunrises of work"), and a work's card says how many are left.
- **A breakwall takes three times the stone:** 6 for every 2.4 m, it was 2.
- **They work by daylight, stone by stone, from the land outward.** Without stone they wait, and the card says so.
- **A finished stretch works at once:** the calm water grows with the wall. Boats tie up at a quay or pier when all of it is done.
- **The roped yard:** pegs and a rope on open ground beside the work. It appears by itself. Carriers and carts bring the stone and wood there, a boat that lands some close by puts it straight in, and the masons fetch it from there. It goes when the work is done.
- **Boats keep off the whole wall from the first day,** so none is caught by it half way.
- **Taken away half built:** half of what was laid comes back, and all of what was not laid yet.
- **The boat ramp and the dock are as quick as before,** so a new town can still be reached.
- Numbers: `data/harbour_site.json` (`masons`: metres a sunrise; `yard`: its sizes), `data/breakwall.json` (`stone_per`). `"on": false` in `masons` gives the old way back.
- Check: `tests/qa/harbour_works.gd` builds all three, saves and loads half way, and takes one away.
- Picture: `docs/progress/adam-feedback-2026-12-28/harb1-harbour-works.jpg`.
- The scripted game builds its pier on day 65 a little later now, because the masons need their time; where its houses stand is the same.

## v1.587 · The lighthouse brings boats in at night
- **The lighthouse does something.** Without a lit lighthouse a boat that would tie up after dark lies off the harbour, its lamp lit, until first light. With one it comes in at any hour.
- It holds for boats on routes, boats that found a town and boats home from exploring. The trading ship always comes by day, so it never has to wait. Fishing boats and the boats of outposts know their own harbour and come in as before.
- **Somebody keeps the light:** one grown-up of a house without a trade, at night only, so nobody is taken from other work. When that family gets a trade, another free one takes over. With nobody free the light is out, and a small sign over the tower says so. Its card names the family.
- One lighthouse is enough for a whole town. It costs 60 coin and 8 stone, and 1 coin each rent day. The second height is still free and for looks.
- At night the lantern is warm, with one slow, faint beam. A waiting boat has a lamp at its stern.
- On the dock card a boat that waits has a small moon at its picture: "Waits for daylight".
- Nothing is lost by waiting: every trip still sails, and the boat ties up a little after first light. Where it lies is part of the day's plan for all boats: clear of rocks, of the other boats' ways and of one another.
- To change it: `data/lie_off.json` (`on`, where they lie), `data/lighthouse.json` (light, beam, words), `data/coin.json` (price). For the code: a second reason to wait, such as rough water, is one more small function in `scripts/lie_off.gd`: a boat then waits until both are over.

## v1.588 · The evening of lights: people go round each other
**The evening of lights on the water: people go round each other** (Claude's own idea, third and fourth go)

- **Whoever is still at work goes round the people by the water,** and mules and carts do too. They begin to step aside a few metres before, never through a wall, off a quay or into the water. Their way, their hours and what they carry stay exactly as they were: only the figure steps aside.
- **The people of the evening find their places like people do.** Who comes first stands so that the others can still get past, and they keep off the lanes where there is room. Families no longer walk inside one another on the way down and home.
- **Counted through the whole evening** in two towns: walking through somebody who stands there happened 169 and 236 times before, now 5 and 11 times, nearly always only a brush.
- **Whoever is passed closely turns the head.**
- **Sitting down is softer:** the back stays up, and one hand goes to the ground first.
- **In the dark ends** those who have a lantern or small lights before them are a very little warmer in the face. Nothing else gets brighter.
- Mended: where a harbour ends in a wall, some went down through the wall to set their light.
- Still no message, no reward, and no rule, price or number has changed.
- **To see it tonight:** Menu, Test tools, tab Look, "Lights on the water: this evening", clicked before the evening bell at 18:24.
- Not yet good: in narrow lanes two can still brush each other, and in some harbours a few people fewer find a place (184 instead of 195 in the big test save).

## v1.589 · Trees that take years
What you plant on a terrace now has to grow. A year is 16 sunrises.

- **Lemons** bear after 1 year, **olives** after 2. **Vines** give nothing in their first year, a third in the second, two thirds in the third and all after that (about 3, 5 and 8 wine a day from one family).
- The plants start small and grow in steps. A vine's stake stands at its full height from the first day.
- Click the terrace, or the house that lives of it: a green bar fills up year by year, with the fruit at the end of each, and beside the little sun stands how many sunrises are still to go.
- Until then the family carries for the town, like one without a trade. The lines about what is missing say "First harvest in 9 sunrises" and offer to buy it from the trading ship.
- The age belongs to the ground. A wall made longer: the old piece bears on, the new one has to grow. Another height keeps the trees. Another crop starts from nothing, unless you put the old one back before the next sunrise. Pulled down and laid again starts from nothing; Ctrl+Z brings the old trees back.
- Terraces in older saves are full grown.
- Numbers: `godot/data/terraces.json`, under `crops`: `bears` of each crop has one number for each year (0 = nothing, 1 = all). Rules: `scripts/terraces.gd`; the bar: `scripts/growth_bar.gd`; check: `tests/grow_test.gd`.

## v1.590 · A camera button (F3)
**One click or F3, and only the town is left** (PHOTO1, from the six players; made in Claude Duet, joined here)

- **The small camera beside the date, or F3:** every panel, badge, ring, line and the word "Paused" go. The game stands still.
- **A slider for the light:** it moves the sun and nothing else; no time goes by. The view is turned, moved and zoomed as always.
- **Save picture, or Enter:** one large picture, 3840 dots wide, in a folder of its own (`photos`, beside `books`). The folder button opens it. No picture is ever written over or cleared away.
- **The book button** puts the last picture in the book of the nearest town, under this week. It takes no line's room and is left out of the printed copy.
- **Esc, or F3 again:** everything is back as it was: the hour, the speed, the camera, the open card, the lane half drawn.
- The strip fades three seconds after the mouse last moved. It does not open over a question or a fault report.
- Mended beside it: after loading a saved town, the plan of the boats' ways could break off with a script error when a boat came in from its night place (since v1.587).
- To change it: `data/photo.json` (`key`, `wide`, `rest_s`, `on`).
- **Not timed on Adam's PC.** Saving draws the town once at four times the usual size. If that stops the game too long: `wide` to 2880.

## v1.591 · Up to the sea: store houses and Fill a gap
Adam, 30 Dec 2026: "remove restriction of having storehouse too close to the sea, or fill in too close to the sea. shouldn't be able to go into water though."

- **Store house:** it may stand right by the water: its lowest corner 0.3 m above the sea is enough (0.8 before). The one with a working yard keeps 0.6 m from the water (2.5 before).
- **It no longer goes into the water:** building it out over the sea on a stone footing is switched off (`data/water_build.json`, `kinds`). The osteria and the trade post still can.
- **Fill a gap, by the sea:** ground beside the water is a gap of its own now, up to about a metre from the water, and takes only what suits a shore: **net yard** (a gozzo on land, nets, pots, oars), **benches by the sea**, **a bench by the sea** and the fishing gear. All made of things the game had already.
- Inland gaps end where they did, so no garden comes down to the beach.
- To change it: `data/gaps.json`, `water` (how near) and `sea` (where the shore begins); `where` in each filling.
- The paving round a placed building still keeps 6 m from the water, so a store house on the beach stands on bare ground.
- The scripted game now builds its store house by the cove on dry ground instead of over the water.

## v1.592 · What is coming, beside the clock
**Something to look forward to** (COMING1, made in Claude Duet, joined here; Adam, 30 Dec 2026: "Build it")

- Small pictures beside the clock: the trading ship, the tuna, a feast, an exploring boat on its way home. The nearest comes first, four at the most.
- A gold frame means today, a moon this evening. A click goes there.
- It only reads the rules and saves nothing. The tuna show only in a town with a tartana that fishes.
- To change it: `data/coming.json` (`on` switches it off). Rules `scripts/coming.gd`, drawing `scripts/coming_row.gd`.
- Left out for now, at Adam's word: the half-built breakwall.

## v1.593 · Rings only when they are wanted
**A cleaner map** (RINGS1, made in Claude Duet, joined here; Adam: "Fish never needs to display")

- **Fish is never marked**, near or far. Anchovies show only with Functions, or as a round icon from far off.
- Clay, stone, woods, springs and the rest show their rings only while a tool needs them, or a line of the goal box speaks of them. With a function's brush in hand only the spot of that work shows.
- Build asks the rules: a building that needs a spring shows the springs.
- The round icons from far off are as before, without the fish. Map layers still switches them.
- No rule changed. To change it: `data/map_layers.json`, `marked`: `never`, `tools`, `goals`.

## v1.594 · A neighbour town across the water
**What your town can become** (NEIGH1, the look; made in Claude Duet, joined here)

- A small town of tall houses on its own rock off Porto Vecchio, about 100 m across the water. A new game on Capraia opens with it in sight, and the unknown sea is open round it from the first day.
- **On by default** (Adam, 30 Dec 2026: "neighbour comes switched on by default, can switch off if wanted"). **To switch it off: Menu, Graphics, Neighbour town, Off.** It goes at once, the foam round its rock too, and the choice is remembered.
- It is a picture of a town: nobody lives there, nothing of it is saved, no trade yet. Boats steer round its rock, also while it is switched off.
- Lamps and windows are lit at night, and its moored boats ride the waves.
- **Not timed on Adam's PC.** From close by it draws 6 to 12 times as many triangles as the same view without it. If it is slow: switch it off, or make it lighter in `data/neighbour.json`, `draw`.
- Start words: `--noneighbour`, `--neighbour`. Making the town again: `tools/neighbour/`, `tests/qa/neighbour_make.gd`.

## v1.499 · Potted plants with real leaves and flowers
- **Potted plants with real leaves and flowers:** geraniums, petunias, daisies, marigolds, basil, rosemary, lavender, ivy, agave, and the lemon and bay trees in pots. The leaves and flowers are cut out of the pictures you made with Gemini.
- **Everywhere they stand:** single pots, groups of pots, urns, window boxes, balcony boxes, pots on sills, steps, balconies, walls and at doors. Same places and about the same sizes as before.
- **Pots of worn clay,** with a lighter, chalky rim and a little damp low down. Each town's clay still gives them its colour.
- **Each house still has its own flower colours.** Purple, white and yellow flowers and daisies keep theirs, as before.
- **The cactus is mended:** every pad grows out of the one below it.
- **Lighter to draw:** a third fewer triangles close up, and each piece is drawn in one go where it took 3 to 17. Farther off it changes to two lighter versions made for it. In streets full of flowers the whole picture has up to 9% fewer triangles; in one close view it had 1% more. Your card has not timed it yet.
- Notes: `tools/kit/props/PLANTS.md`. Views and timings: `tests/qa/plants_views.gd`.
- Still to come: the vegetables, and the wooden, wicker and iron things.

## v1.498 · The dock's Boats page
- **The dock card's Boats page is new** (UI5, after `docs/mockups/new-cards/dock-boats.png` and `dock-boats-order.png`): every boat of the town and its job, each with its picture, what it carries and when it is there or home. Boats that do the same share a row ("×3").
- **The map** shows each boat where it is now, with its hour. A click on a row or on a boat marks both. Several boats in one place are one picture with their number; another click picks the next of them.
- **Under the map:** "Take off route", "Explore" for a free boat, and "Show me", which closes the card and moves the camera there.
- **Exploring:** a click on an island with a "?" shows what the trip costs, what you have, when the boat is home, and what would grow there. One green button sends it. With no boat free a fishing one can go, as before; the button says so.
- **Order a boat:** which town, which boat, how many (4 on order at most), with Need and Have, and in how many days the last of them is ready. Wood and coin come from the town you pick.
- **A town without a boatyard is grey** and says "No boatyard" when you point at it. The same for "No free boatwright", "Boatyard still being built" and "4 orders: the most". If no town can build, the order button itself is grey with the reason.
- Pointing at a row tells more: the coin a route costs, a camp's workers and what it last brought, what a founding boat carries, how many days of work are left.
- **On the map a boat in harbour no longer covers the town's dot** (Routes page too). A land trip that goes part by cart, part by mule shows both.
- **Gone:** the old lines of text. Nothing the old page could do is lost.
- **A click is no longer lost** when the card happens to redraw between pressing and letting go (all pages of the dock card).
- **Opening the dock card is faster:** the top bar is only worked out again when the town changes.
- Decisions by Claude: exploring takes a free boat first, then a fishing one, never one from a route or a camp; without a free boatwright this card does not take an order (the boatyard's own card still does).

## v1.497 · New dock card and production screen
- **The dock has a new card, after your mock-up:** dark, in the middle of the screen, with the pages Boats, Routes and New town. Click the dock as before. The tools at the foot of the screen step aside while it is open; Esc or the
  round cross closes it. A town without a dock has the same card: its town card's Boats tab opens it.
- **Along the top: boats free and owned** of each kind, and the berths in use. Click the berths for the dock itself: how many berths are deep enough for which boat, how calm its water is, and Delete.
- **One row a route:** what it carries, where to, how often, its boats, and what is aboard (or came with the last trip) of what fits in. Point at a row for more: which store it loads from and lands in, when it is there, coin a day,
  what waits or stayed behind and why. A route that cannot sail is red with the reason ("No free berth", "Too shallow").
- **The map shows the routes** and where the picked route's boats are now. Click a town to pick its route. Islands nobody has charted are dim, with a question mark.
- **Under the map, the picked route:** boats − and +, how often − and +, pause, and delete.
- **New: more boats on one route.** They sail as one row and count as one of the town's four routes.
- **New: pause a route.** Its boat stays at home, takes nothing and costs nothing until you let it go on. A trip already begun is finished.
- **New route opens a box:** the town, the good (by its picture), the boat or by land, how often, and which store house at each end where there is a choice. What it takes, when it is there and what it costs stand below. What cannot be is
  grey; point at it for the reason.
- The Boats and New town pages have their old lines and buttons in the new card for now. With a boat loaded for a new town, "Choose a spring" closes the card and takes the well in hand.
- For developers: the parts of the card are in `scripts/cards/card_kit.gd`, for the production screen, the house card and the store house card to use too.
- **The production screen is new** (UI2, after your approved picture). Open it as before: its button, its key, or a good in the top bar.
- **Every good has two bars:** green is what was made, gold is what was wanted. Red with a warning sign means that families go without it, or that a maker stands idle. Point at the sign to see which. The last number is what is in store; point at it to see how long it lasts.
- **"Wanted" is one count for every good:** what was taken that week, and what families went without. So 98 fish taken and 6 families without is 104 wanted.
- **On the right, the good you picked:** its two lines over 1, 7, 30 or all weeks, how many families are short, and what would mend it. A click on "To fix it" takes you to the place, or opens the list of reasons. When the game does not know a cause, the box is not there.
- **Under it, small buttons:** who makes it and who uses it (click a line to go there), what spoiled, what is in store (the graph changes to that), and how it was carried.
- **Each town has its own name at the top.** You can look at another town without leaving the one you are in. With many towns, "+3" opens a list.
- "Stop at", "Keep back" and "Copy to" are where they belong, under the good. The chain and "Show on map" are the two big buttons.
- Esc closes it. The tools step aside while it is open.
- Mended on the way: timber no longer says that families are short of it. What they want is firewood, and that has its own line.
- **Menu, Graphics: the words light, medium and heavy are measured now** (GTX 1050 Ti, a late town, three views; the milliseconds stand in `data/quality.json`). The sea was called heavy and is light in views of the town.

## v1.496 · Every good is carried
**O11: every good is carried live.** Until now only food was; the rest changed place by a sum at the start of the day. Now a crate is always somewhere: at a maker's door, on the road, in a store house, on a quay, on a stall or at a building site.

**What you see**
- **Building sites are supplied before your eyes.** People, mules and carts bring stone, timber, tiles and lime. What has come lies there in small stacks until it is built in. A house goes on building only when its goods have come.
- **Any good on the map** (stone, timber, clay, lime, flour, salt and so on) shows what lies where at this moment, the quay too, and how much each carrier holds.
- **Boats load at the quay.** A boat takes what has been carried there. A founding boat says "loading" until its stone and timber have come, then it sails. Land routes go by people, mules and carts.
- **Cards, arrows, the graph and the top bar tell the same count.** "Waiting" comes with how many crates and why.

**What you do differently**
- **Carriers matter for building too.** A site far from the store house, or a town short of carriers, builds more slowly.
- **An empty stall may only be waiting for its next load:** its card says so.
- **When you delete the last stall or store house of a kind,** its food, firewood and clothing go to another store house or the dockhouse, and a message says what became of them.

**Rules**
- **The shortest suitable trip:** the store house is chosen by the real way there, and a stall that is nearer than the store house gets what it needs first.
- **Nobody walks through houses** to a store house behind a row, where there is a way round.
- **Food goes first, then firewood and building materials, then the rest.** Whoever keeps a stall fetches for it too, so a town without spare people still eats.
- A cart goes only where there are no steps.
- The morning's message has a line of its own for what goes by land.

**What falls short**
- **More families are cold.** In two scripted games 38% and 40% of all family-days were without firewood; with the balance accepted earlier it was 36% and 37%. The town grows faster (118 to 120 families instead of 111 to 112) with the same few woodcutters. One more woodcutter helps.
- **A few ways still lead through a building** where no way round was found: 4 of 424 in the late test town, 6 of 1,116 in a town of 271 families (there all of them carts).
- **When the last store house goes,** what fits nowhere else is lost (in the test 21 pottery and 14 firewood).
- **Finding all ways afresh takes twice as long as before** (2.2 s against 1.1 s in the late test town, in the cloud). In the game it is spread over many pictures.
- A boat route for fish can sail empty while fish rot in that town. That is an older fault and not mended yet.

**For the next session:** plan `claude/o11-plan.md`; numbers `data/real_carry.json`; rules `live_fish.gd`, `live_day.gd`, `stock_live.gd`, `works_live.gd`, `build_live.gd`, `boats_live.gd`, `who_carries.gd`; stacks at a site `site_piles.gd`; the way round houses `foot_ways.gd`. Checks: `tests/qa/carry_screens.gd`, `shortest.gd`, `through.gd`, `last_gone.gd`.
- Picture: `docs/progress/adam-feedback-2026-12-28/o11-9-site.jpg`.

## v1.495 · Fill a gap
- **The bottom bar has a new button, Fill a gap (key U).** Point at bare ground shut in by houses, walls, lanes or a piazza: the gap is outlined, with its size. Click, and choose from three small pictures with
  the price under them.
- **Small pockets (to 15 m²):** pots and a bench, fishing gear, or a lemon tree with a bench. **Larger gaps:** a cobbled court, a lemon garden, or a vegetable plot. The vegetables are only for their looks: no food,
  nobody works there.
- **Nothing near the sea** (Adam saw the vegetable plot on the shore rocks: "Nothing should appear there, it's too close to the ocean"): ground within 6 m of the water, or on the shore and so low that the waves wet
  it (1.6 m), is no part of a gap, for all six fillings, their walls, steps and pots. Point at it and the bar says "Too close to the sea." At a quay the water begins at the quay's edge. In the late test town 11 of 17
  gaps are left.
- **It stands there at once.** Filling, changing and deleting use v1.493's way: the click draws the filling, and the town (ways, lanes, plants) follows over the next pictures.
- **No wild grass on a filled floor.** Tufts, bushes and loose stones still stood in some filled gaps: the map of trodden ground was only right for shapes without hollow corners (`ground_cover.gd`), and the
  plants at lanes and steps did not know of filled gaps (`lane_stone.gd`, `steps_bank.gd`).
- **What suits the place comes first:** fishing gear by the harbour, pots and a bench by a piazza or an osteria, the lemon tree among gardens. You can still take any of the three. The things follow it too.
- **On a slope it makes the level floors, low walls and steps itself,** with the same stones as the terraces under buildings.
- **Doors, stairs, ramps, kiln mouths and stalls stay free,** and people can walk in where the paving meets the lane.
- **Click a filled gap to change it, or to take it away (the bin).** The Delete tool does that too. Half the price comes back; Ctrl+Z gives all of it back.
- **It gives way** when you draw a lane or a plot, or place a building over it: half the price comes back and the game says so.
- Filled gaps are saved with the game.
- Numbers, prices and words: `godot/data/gaps.json`. What suits where, and where things may stand: `godot/scripts/suits.gd` with `godot/data/suits.json` (made so that the ground round placed buildings can use it).
  The rest: `scripts/gap_ground.gd`, `gap_fills.gd`, `gap_tool.gd`, `gap_view.gd`. Checks: `tests/gaps_test.gd`, `tests/qa/gaps.gd` (real clicks), pictures `tests/qa/gaps_shots.gd`, cost `tests/qa/gaps_speed.gd`.
- Pictures: `docs/progress/adam-feedback-2026-12-28/n14-n15-six-fillings.jpg` and `n14-n15-the-tool.jpg`; five more places: `n14-more-1.jpg` to `-5.jpg`.
- **People fishing with a rod are there right after loading** (`angler_show.gd`): the numbers for the rod were read before they were loaded, so they were missing for a while, in any town with a fishing family without a boat.

## v1.494 · Graphics settings
- **Menu, Graphics: a page of settings,** in the place of the wide Menu, so that you see the town while you choose. It replaces the old button "Picture".
- **Nothing looks different until you pick something.** You start on "As now", which is the game exactly as it was. "Back to as now" is always there, and the panels and words are never affected.
- **Four ready-made levels:** Low, Medium, High and As now.
- **Single settings:** smooth edges, drawing size, shadows and their edges, dark corners, glow, cloud shadows, sea, how far off trees and plants are drawn, how far off small things and people are drawn, most pictures a second, and waiting for the screen.
- Each works at once. The word on the right says what the present choice costs the graphics card: light, medium or heavy. Where the card was timed on 19 December the word comes from that; the others are guesses until your PC has been timed.
- **Counter:** a small number of pictures a second in the bottom right corner, off at first.
- The settings are kept for the computer, not in the saved game. A broken settings file counts as "As now".
- If you had chosen "full" or "smoothest" under Picture before, that choice is carried over.
- For tests: `--graphics=sea:plain,size:half`, `--quality=low`. Numbers and words: `data/quality.json`; `scripts/quality.gd` sets everything. Checks: `tests/graphics_test.gd`, `tests/qa/graphics.gd`.

## v1.493 · Stairs and ramps stand at once
- **Stairs and ramps no longer stop the game.** A click used to work the whole town out again before the next picture. Now the click only builds: the stairs or the ramp stand there in the next pictures, with the sound and the message, and the town (who walks where, the day's plan, the drawing round it) follows over the next two seconds or so, a little in each picture. Longest single picture on one test machine, both versions in turns: 110 to 160 ms before, about 40 ms now.
- **The very first click after a load** also shows its stairs at once. One picture of about 80 ms (it was about 100) is left some two seconds after it, when it is worked out who walks where.
- **Nothing is lost in between.** Until the town has followed, everybody goes by the town as it was. Another click or key, Ctrl+Z, a save or a new day has the rest done first. The town ends exactly as before (25 cases compared: plan, trips and books the same).
- **Less is drawn again:** his stairs no longer have the cart shed, far quays and the ways of boat ramps worked out and drawn again. The piazza they stand at is (its walls and steps change).
- **Two faults mended:** Delete at a quay took nothing away when the same stairs had been built, taken back and built again. A click right after another could say "a building is in the way" where there was room.
- For checking: `tests/qa/stairs_stop.gd` (times; `--middle`: the next thing comes while the town still follows; `--wholeclick`: as before, to compare). The picture check now places stairs and makes a ramp too.

## v1.492 · Everybody takes the shortest way
- **People use new stairs at once.** The people who carry goods and those who shop kept to their old ways after you placed stairs or made a ramp, until a road was drawn or the next day began. Now they look for their ways anew straight after the click, a few in each picture.
- **Everybody takes the shortest way that suits them** (Adam: "This is a rule for all pathfinding"). Checked for every walk of a whole day in the test town, with ten flights of stairs placed: apart from a few metres round the steps at a door or to a place of their own at the well, all take the shortest way there is, and every trip that a flight makes shorter goes over it. A flight that shortens nobody's trip stays empty.
- **Carts keep off steps.** A cart was only sent where a way without steps exists, but it was then drawn on the shorter way of the people, up and down any steps on it. Now it goes its own way, and its time is that of its own way.
- The check can be run again: `tests/qa/stairs_walkers.gd`.

## v1.491 · Buildings on a quay
- 24 kinds of building from the Build menu can now stand on a quay (the few that cannot are listed below). It stands flat on the paving, wholly on it, with its door to the wider side.
- Point anywhere on the quay: the building goes to the nearest spot with room, at most 6 m away. The ghost shows that spot, with a bar at the door. R and T turn it.
- Kept free: 2.2 m along the water, steps, ramps, piers, the way to the lane, the spot where goods come and go, and the paving before every door. Where it does not fit, the ghost says why in a few words.
- Stalls and the osteria need no piazza there. A trade post still wants a dock within 45 m.
- People and carriers walk round what stands on the quay and stop at the door. Your own stairs and these buildings keep off each other, whichever comes first.
- A quay with a building on it cannot be taken away: delete the building first. Nothing is lost.
- **Not on a quay:** houses; wells (they stand on a spring); piazzettas, the boatyard, outposts and salt pans (they need their own ground); docks, piers, breakwalls, boat ramps and dockhouses (they start from the shore or the quay's edge).
- The two churches need a quay about 17 m deep, and the ghost says so on a smaller one.
- **Checks:** `on_quay_test`; `tests/qa/on_quay.gd` puts all of them on a straight, a curved and a cornered quay with real clicks, then saves and loads.

## v1.490 · Stairs you place yourself
- **Logistics in the bottom bar has a second button: Stairs.** Point at the edge of raised ground (a piazza, a quay, a road or a terrace) and the steps show before you click: green with the
  number of steps and the price in stone, or red with the reason ("A building is in the way.", "The sea is below."). A click builds them at once.
- **They cost 1 stone for each 4 steps.** Ctrl+Z gives all of it back; clicking them again, or the Delete tool, gives half.
- **Everybody uses them at once:** families, carriers, and the goods arrows. In the test town a load of shellfish went from 60 to 56 metres of effort over the first ones tried.
- **Where the hill falls away more steeply than steps can,** as below most terraces, you get a stone landing and the steps go down along the wall.
- **Steps into a ramp works on them too,** at all four kinds of edge, with the same rules as before (1 in 5, never steeper than 1 in 4, and level enough at the foot). Below a road or a terrace on
  a hillside it mostly says no: the ground is too steep.
- When the road, terrace, quay or piazza under them goes, they go too, with half their stone back.
- The game makes no steps of its own where yours stand, and yours are saved with the game.
- **Nothing can be built over them** (plots, lanes, placed buildings), and they keep off the terraces under buildings (v1.486).
- **They help only where they lie on a way that is really walked.** An arrow moves on to them when that is shorter for that load.
- **Also mended:** land routes between towns could stop with a script error after a road or steps were taken away (`scripts/haul.gd`; an old fault, not from the stairs).
- Numbers and words: `godot/data/stairs.json`. Rules: `scripts/own_stairs.gd`; the tool: `scripts/stairs_tool.gd`. Checks: `tests/own_stairs_test.gd`, story 14, `tests/qa/own_stairs.gd`
  (also `--carry`, `--ramps`, `--speed`), pictures `tests/qa/own_stairs_shots.gd`.
- Pictures: `docs/progress/adam-feedback-2026-12-28/n5-stairs-you-place.jpg` (all four edges, before the click and built) and `n5-stairs-close-by.jpg` (red, a ramp, close by).

## v1.489 · The top bar's tip says how to stop tracking
- **Right-click a good in the top bar** (food, firewood, stone, wood, lime, tiles) to show it on the map. Right-click it again to stop. The green line under it shows which one is on, as before.
- This was in the game already, but its tip only ever told you how to switch it on. Now the tip says what the next right-click does: "Right-click: show on map", or "Right-click: stop showing". It changes at once while you look at it.
- The left click is as it was: it opens the production graph.
- Checked with real mouse clicks on a late town: every good on and off, with ten tools in hand (a lane, breakwall, pier, piazzetta or plot half drawn stays as it was), and paused. A right-click on anything else in the bar, coin too, does nothing.

## v1.488 · F1 keeps a fault
- **See a fault? Press F1.** The game stands still and a small box opens with one line for a few words. **Enter** keeps the report, **Esc** keeps nothing. The line may stay empty. A short sign says "Kept", and the game goes on at the speed it had.
- It works at any moment: with a tool in hand, a card or a question open, the game paused, or while you type somewhere else. What you type in the box sets nothing off in the game.
- **What is kept**, in a folder of its own for each report: the picture as it was before the box opened, a save of the town, and a text with your words, the version, the day and hour, the speed, the camera, the tool, what the mouse pointed at, the switches you changed, the last freezes, and what you did in the last ten minutes (tools, buttons, clicks on the map, built, deleted, functions, routes, speed, trade settings). It is a list to read, not a replay.
- It takes none of your ten slots, leaves the autosave alone, and does not change where you saved last.
- **Handing over:** Menu, "Fault reports: 3 new". That puts the new ones into one zip file and opens its folder. Put that file in a chat. Nothing is sent by itself, and nothing is deleted.
- Pressing F1 stops the game for less time than a save by hand: in the cloud about 26 ms against 64 to 81 ms.
- **For Code, to open a report:** `godot --path godot -- "--report=<the zip file>"` opens the newest report in it; `"--report=<the zip file>/<name of a report>"` a certain one (their names are printed); a report's folder works too. The town is loaded, the camera stands where his did and the clock is stopped (the space bar lets it go on at his speed). The report's text is printed. The autosave is off for that run. With `--qa=<script>` a check or picture script runs on that town. **Reports hold his towns: they go to `Rio-reference` only, never into this repo and never to GitHub's machines** (`.gitignore` leaves them out).
- Files: `scripts/fault_report.gd`, `scripts/last_acts.gd` (the list: one line, `LastActs.did(...)`, where he does something), `data/fault_report.json` (the key, how many minutes, the words). Checks: `tests/fault_report_test.gd`, `tests/qa/fault_report.gd`.
- Picture: `docs/progress/adam-feedback-2026-12-28/fr1-fault-report.jpg`.

## v1.487 · Fewer stops
A measurement on Adam's own PC had shown more and longer stops than some versions ago. This version takes them away again. Nothing in the game's rules changes: the same
town played on for three days by the old and the new version ends exactly alike.

- **The one long stop soon after loading** came from the first look at who walks where: every way round the terrace walls was searched for at that one moment. These ways are now looked
  up beforehand, a few in each picture, and a long search can pause and go on in the next picture.
- **The plan of the day** is made the same way: first it is asked which ways it will need, those are found over several pictures, and only then is the plan made. The ways to houses
  being built are found ahead too.
- **"Houses" stopped more often** since the ground's goodness was brought in: for every house and every terrace wall all the fields were gathered anew. They are gathered once now.
- Houses that are drawn again, and the scaffolding round them, are built out of sight over several pictures. The old ones stand until the new ones are ready.
- A picture that has already had much to do is no longer given more: work that can wait goes into the next one, but it never waits longer than 20 pictures.
- The numbers are in `data/play.json`, block `spread`: `ways_ms`, `crowded_ms`, `crowded_most`.
- For testing: `tests/qa/frozen_minutes.gd` knows `--secs=` for a short look.

## v1.486 · Buildings sit in their slope, on a stone terrace
- **Placed buildings stand halfway up their slope** (N26). The floor lies halfway between the lowest and the highest ground under the building. Behind, the hill is cut away, with a low stone wall that holds it back. In front, the building stands on a walled terrace of stone. This goes for the chapel, store house, cistern, lighthouse, both mule stables and the cart shed. On nearly level ground (less than 30 cm of fall) nothing changes. No extra price.
- **A way in.** Steps lead from the terrace down to the ground, or from a higher lane down on to it. Stables and the cart shed first look for a level way in from the side, where the hill is as high as the floor. People, mules and carriers go that way.
- **You see it before you click:** the terrace, its walls, the edge of the cut and the steps.
- **Beside a lane on a slope** the building goes a little further back by itself, so that the terrace has room before the door. Where there is no room the terrace is narrower, or the floor lies nearer to the ground before the door.
- The terrace keeps off lanes, houses, other buildings, ramps and ground you have planted. Nothing grows on it.
- Left as they are: churches, trade post, outpost, lime kiln, wood store, osteria. They have their own ways of sitting on a slope.
- In the cloud, old and new in turns: a click that places a building takes about 10 to 30 ms more, the longest single picture is as long as before, and a redraw of the town takes the same time. Close to such buildings there is about a third more to draw.
- The scripted game puts its first mule stable 4 m further (`carry.off` in `data/fresh_start.json`). How many days its purse lies over 300 coin hangs on a few metres there, in the older version too.
- Numbers and colours: `data/stands.json`. Rules: `scripts/stands.gd`; drawing: `scripts/stand_view.gd`. Checks: `tests/stands_test.gd`, `tests/qa/stands.gd`.
- Pictures: `docs/progress/adam-feedback-2026-12-28/n26-buildings-on-slopes.jpg` (before and now), `n26-before-the-click.jpg`.

## v1.485 · Tufts of grass and flat stones beside steps
The last known fault of KA3's first try: the earth beside steps was too bare. It follows Adam's target picture now.
- **Tufts of grass** stand in the seam beside the treads, sometimes two or three together and then none for a while, with larger groups at the foot of the hill. It is the hill's own straw-coloured grass (oats, mixed and green grass from the hill plants); the thin blades that stood there before are gone.
- **Flat stones**, 10 to 50 cm across, lie sunk in the earth with small chips round them, and now and then a few stones lie in a heap. They have real rock on them, and so have the loose stones now, which were smooth as eggs.
- None on a tread, on paving, in a house's place or on a way that people walk, and none in the air: `tests/qa/bank_things.gd` looks at every one.
- **Distance:** the small chips are drawn up to 32 m from the eye, the rest up to 60 m.
- **Numbers:** `data/steps_bank.json` (`slabs`, `heaps`, `grass`, `stones`).
- **Pictures:** `docs/progress/adam-feedback-2026-12-28/o1c-earth-beside-steps.jpg` (before and now) and `o1-try-1-and-2.jpg` (all of O1: try 1, v1.464, beside try 2). Both are made-up towns.
- **Not perfect:** from his usual height one sees little of it. Beside steps with a wall, nothing changed: there is no bank of earth there.
- **Checked:** all rule tests, the 13 stories, the scripted game (the same days and houses as v1.481), the picture check on the late save, a clean new game, the late save in real frames. Drawing a lane, building a quay, raising a piazza: as long as before, within the run-to-run noise.

## v1.484 · The cart shed can be seen again
- The cart shed (90 coin) worked but could not be seen from v1.473 to v1.483: it used the old olive press's model, and that went out when the press became a house. It has its own entry again (`CART_SHED` in `scripts/main.gd`).
- Turned by hand away from a lane, the building now turns too, not only its footing.
- New rule test: `tests/named_buildings_test.gd`: every building that `data/households.json` places by name has a model.
- Picture: `docs/progress/adam-feedback-2026-12-28/cart-shed-back.jpg`.

## v1.483 · Salt pans, and imported salt costs more
- **Salt pans** (O14): a new button behind the terrace icon, beside the crops. Click a place by the sea on **Palmaria or Giannutri**: the game finds the shape by itself, about 600 m² of low stepped pools along the shore, round rocks and whatever stands there. Its outline is under the pointer before the click: green, amber when coin or stone is short, red where there is no room (with the reason).
- **Several side by side** go on in the same lines, with a path between them. They cost 60 coin and 20 stone each. Ctrl+Z takes the last one back.
- **Two families work one.** Give houses near by the new function **Salt worker** (mint, a heap of salt with a rake). A family makes 10 salt a day in summer, 5 in spring and autumn, none in winter.
- **The pools show the season:** full and still in winter and spring, white with salt in summer, with small heaps and wooden rakes, and a hut at the back.
- **The salt** goes to the town's stock. From there it goes to a salting house, by boat to your other towns, or to the trading ship (1 coin).
- **Imported salt now costs 3 coin** (it was 1). **Salted fish sells for 2** (it was 1).
- Nobody walks through a pool, and nothing can be built on one.
- Numbers, colours and words: `data/salt_pans.json`. Code: `scripts/salt_pans.gd` (where and what shape), `scripts/salt_tool.gd` (the pointer), `scripts/salt_look.gd` (what is seen). Checks: `tests/salt_pans_test.gd`, `tests/qa/salt_pans.gd`.
- Pictures: `docs/progress/adam-feedback-2026-12-28/salt-pans.jpg` (summer and winter), `salt-pans-tool.jpg` (the outline, the card, Giannutri).

## v1.482 · The live carriers cost a third of what they did
**O11, steps 1 and 2 of 9** (every good carried live; the plan is `claude/o11-plan.md`). Nothing in the game's rules changes: the scripted game and 60 made-up towns give exactly the same days as before.

- **The live carriers cost a third of what they did.** The rules now look only where something has changed since the last moment (`live_day.gd`). On the test town, in the cloud: one day 226 ms before, 70 ms now; the longest single moment 7.0 ms before, 3.5 ms now. A picture with 53 carriers under way: 10 ms before, 2.4 ms now. Not yet timed on Adam's PC.
- **One place decides who goes:** `who_carries.gd`. O12 (he decides who delivers where) will hang his choices there.
- **One door to the town's stock:** `stock_place.gd`. Every change of a stock goes through it, and a test fails on any that does not.
- **Mended:** since v1.478 whoever carried fish to a salting house was not drawn. They are seen now.
- Carriers well outside the picture are moved on every 8th picture only (`off_every` in `data/live_view.json`).

![The cost of a live day, before and now](../docs/progress/adam-feedback-2026-12-28/o11-1-faster-live-day.jpg)

## v1.481 · A road comes down to a quay in one flight, and the hole in the wall is closed
Two faults that KA3 left in the places where roads meet quays and piazzas.
- **One flight at a quay.** A road that came in at a slant ended in two flights turned against each other: its own, and the quay's, which stands square to the edge. Now the road comes down by its own steps, in its own line, and is level before it reaches the paving (`lane_heights.gd`). The road tool says and shows it before the click ("Joins the quay, 5 steps down").
- **The earth beside it** goes round the corner to the back of the quay's wall (`steps_bank.gd`); before, a stump of the hill would have stood there.
- **The hole in the outer wall** of the road round the piazza at Cala dello Spalmatoio was the gap that is left for people who come up from a pier. Where the road lies higher than the ground there, the wall now goes on and a step or two of its stone lie before it (`field_drawing.gd`, `foot_ways.gd`).
- **Numbers:** `data/meets.json` (`quay_flat`, `quay_moved`, `quay_room`), `data/foot_ways.json` (`step_half`, `step_deep`, `step_out`).
- **Picture:** `docs/progress/adam-feedback-2026-12-28/o1b-quay-and-wall.jpg` (test towns made by a script, old beside new).
- **Checked:** all 164 rule tests, the 13 stories, the scripted game (the same days and houses as v1.470), the picture check on the late save (28 changes, no fault), a clean new game, the late save in real frames. Looks from all sides find no new place where one sees in under the ground. Drawing a road or building a quay costs the same as before, within the run-to-run noise.
- **Not perfect:** where another road crosses or joins within the last metres before the quay, or the road is too short to come down in, the quay's own steps stay as they were, and there one can still see two flights. At one corner a small ledge of earth is left beside the quay's wall. Roads for carts keep their old way down.

## v1.480 · Fertility: each island has its own land for vines, lemons and olives
- **Each island grows its own things now** (O13), the same in every game. Capraia: lemons and vines in some places, no olives. Gorgona: vines everywhere, some olives. Palmaria: lemons everywhere, some olives, and salt. Giannutri: olives everywhere, some vines, and salt.
- **Green gives a full harvest, yellow half, red cannot be planted.** A sign lies on the ground beside the colour: a full disc, a half disc, a cross. The ground never tires.
- **Two ways to see it**, both behind the terrace button. Take Vines, Lemons or Olives there, and the land shows where that crop grows. Or click **Fertility** beside them: a layer that stays on with every tool and on every island. The small pictures at the left change the crop (salt too); the lit picture, the button or Esc puts it away.
- **Beside the pointer** a small picture says what the ground under it gives.
- **A terrace gives one answer:** green when at least half of what is planted stands on green. Red ground behind a wall stays bare. A grower goes to a green terrace before a yellow one.
- **On a terrace's card** the crops carry the same small sign; what cannot grow there is dimmed.
- **An island shows what grows on it before you found a town there:** small pictures over it, on the dock's Boats page (beside Explore) and where a new town can be founded. An island not yet charted shows only these.
- **The first town has no olive oil of its own any more.** It comes by boat from another island. Homes ask for it from level 4 on; level 3 needs nothing from another island.
- **Salt** only shows where salt pans may stand. The pans come later (O14).
- Numbers, colours and words: `data/fertility.json`; the maps: "fertile" in `data/islands/*.json`. Code: `scripts/fertility.gd` (the rule), `scripts/fertility_view.gd` (what is seen). Checks: `tests/fertility_test.gd`, `tests/qa/fertility.gd`.
- Pictures: `docs/progress/adam-feedback-2026-12-28/fertility.jpg`, `fertility-islands.jpg`.

## v1.479 · A lane no longer lies over steps, and the slits in the hill are closed
Adam's picture: a lane ended as a thin sheet of paving over the top of a flight of steps, with a dark gap under its edge.
- Where two lanes end on each other and a third one goes down in steps from the same spot, the two knew only their nearest neighbour. Now every lane that ends there leaves the steps under it open: the whole flight shows from its top step, with a low wall beside it where one would step off the edge.
- The small dark slits in the cobbles are paved: the three-cornered gaps between the paving before neighbouring houses, and the crack between two lanes that meet nearly in line. The paving before a house now takes its height from the lane that is really drawn there.
- The hill cut away for a house's yard has faces of earth on all its sides; one looked past them into nothing (or on to the sea). On the checks' late town 230 of 1167 looks into such cuts were open, now none.
- The earth beside steps goes over into the hill at both its ends; it broke off there with a ledge like a dark stick on the ground.
- Numbers: `data/meets.json` (`over_least`, `pave_gap`, `pave_hem`), `data/steps_bank.json` (`fade`). New check: `tests/qa/cut_slits.gd`; `tests/meets_test.gd` knows both kinds of place.
- Picture: `docs/progress/adam-feedback-2026-12-28/o1-road-over-steps.jpg` (a test town made by a script, old beside new).

## v1.478 · The salting house saves the fish that is left over
**The salting house saves the fish that would spoil (O7)**
- **Families shop first.** The salting house no longer takes its share of the catch before the stalls. It gets only what nobody has set out for.
- **From 15:00 the leftovers are carried to it**, from stalls, store houses and landing places, to the nearest salting house in reach. Fish, tuna and anchovies; not shellfish. Fish that has not arrived by 22:00 spoils, so a house close to the markets saves most.
- **Any amount counts**, up to 20 a night for each house. One salt saves two fish (it was 2 salt for 6 fish).
- **Who carries:** porters and mules that are free, and also the family that keeps the stall and a boat's own crew.
- In the morning it is salted fish and is carried to the store house first of all.
- It stops when the town holds 100 salted fish (or your own limit), or when the salt is used up.
- **The card is short, with pictures:** "Saved 20 last night", "24 spoiled: house was full", "45 salt in town". Other reasons: too far, too few to carry it, no salt, enough in town.
- **It needs more salt than before.** A town that saves 20 fish a night uses 10 salt a night: ask the trading ship for more.
- The map shows the way from the stall to the salting house when you follow fish.
- The scripted game changes: the same up to day 76. Then the script buys 15 salt a call (it was 5), gives four homes to fishing because its families leave almost no fish over, and stops selling pottery in the last days so that the ship has room for salted fish. Families and houses end the same (107 families).
- Numbers: `works.json` salting_house. Rules: `scripts/salting.gd`. Tests: `tests/salting_test.gd`, `tests/qa/salting.gd`, `tests/qa/salting_time.gd`.
- Picture: `docs/progress/adam-feedback-2026-12-28/o7-salting-old-new.jpg`.

## v1.477 · Lemons, bread, oil, wine, pottery and clothes keep; makers rest when there is enough
**What keeps, what spoils, and makers that rest (O8, O9)**
- **Never spoil now:** lemons, bread, olive oil, wine, pottery and clothing, as firewood and salted fish already did. What is not sold lies ready for the next day.
- **All seafood spoils at one moment:** fish, anchovies, tuna and shellfish at 22:00 on the day after landing. Salted fish on a stall used to go off after a day although its text said never; that is mended.
- **Nothing piles up without end.** When the town holds enough, the makers of that good rest: they make only what they eat or use at home, and a workshop uses up no flour, clay or fibre. Enough = about three days of what the town uses.
- **You can set your own number:** Production screen, "Stop making at", now for these six goods too. "auto 48" means it goes by itself. Below 10 it goes back to auto.
- The card of a house that rests says so (Function tab): a picture of the good and "248 lemons in town: enough". People: "Lemon grower, resting today".
- Potters whose pottery is enough go on making roof tiles, unless the tiles are at their limit too.
- For a good that keeps, the Production screen shows a second graph, "Kept".
- What is kept lies on all the stalls of that good, shared evenly (it was all put on one).
- Crates that keep lie in one heap for each good and place, so the live count does not grow with every day.
- The scripted game changes: the same up to day 23, then a little richer (day 91: 107 families, not 100; four houses at level 4, not two; rent 155 a day, not 142). The second town, Cala, fills up some days later. The game's own check on coin piling up now allows 12 days over 300 coin; it was 6.
- Numbers: `trades.json` keeping.rest and keeps_days, `real_carry.json` fish. Tests: `tests/rest_test.gd`, `tests/qa/what_keeps.gd`.
- Picture: `docs/progress/adam-feedback-2026-12-28/o8-o9-keeps-old-new.jpg`.

## v1.476 · A fishing family without a boat fishes with a rod
A fishing family without a boat no longer sits idle: somebody of the family fishes from the shore with a rod (plan, N1). Picture: `docs/progress/adam-feedback-2026-12-28/n1-rod.jpg`.
- **What it brings:** 2 fish a day, 1 for the family and 1 for the town, carried to the stall or store house its fish goes to. With a boat it rows again: 5 for the town. The number is in `data/trades.json` (`fishing.rod.feeds`).
- **His day:** he leaves home after dawn, walks to a spot at the water near his house, casts, waits, and lands a fish. He carries the town's fish himself, comes back and fishes on until about four. While he is away his rod lies on a forked stick.
- **Where he stands** (`angling.gd`, `data/rod.json`): within 90 m of his house, with a dry way there and open, deep enough water before him; not among moored boats, and not beside another man with a rod. He keeps his place from day to day while it is good.
- **Every fish is counted once,** also when a boat comes or goes in the middle of the day: who had fished that morning does not fish twice (`tests/rod_test.gd`).
- **The man** is the fisherman of the boats, with movements worked out for the rod (`rod_pose.gd`, `angler_man.gd`). He is drawn up to 220 m away: from higher up he would be a few pixels and cost about 5% of a frame (cloud machine).
- **The house card** says "Rods: 1, from the shore" beside what was landed today.
- **The scripted game** is the same as before up to day 49 (it has a boat for every fishing family until then). After that it goes a slightly different way: at the end 101 families in the main town in both, needs met 79% (was 78%), purse 55 coin (was 126), and the second town founded a day earlier. When the only spare boat is lent to explorers for a morning, its family now lands 2 fish that day where it used to land 6 at once when the boat came back.
- **Not in it:** families that fish for anchovies still need a boat. The salting works take no fish caught with a rod.
- **Off:** `--norod`. A whole day of a saved town with its boats taken away: `tests/qa/rod.gd`.

## v1.475 · Stone bases stay under buildings on a slope
- A building on a slope (your small mule stable) no longer hangs in the air. Its stone base was there all along,
  but it was drawn together with the blue spring rings, and went away with them when no building tool was in hand.
- The stonework now has a mesh of its own: always drawn, and it casts a shadow. Pads, stall legs and footings over
  water come back with it. The blue rings still show only when they did before.
- It is redrawn at the same moments as before, so nothing is added to the pauses.
- Picture: `docs/progress/adam-feedback-2026-12-28/item-25-stone-base.jpg`

## v1.474 · The production graph shows what spoiled
**What spoiled is on the production graph (O5)**
- The graph of every food has yellow-green bars: what spoiled each night. Under it stands "Spoiled last night: 9 fish", and how many in all over the time shown. "All food" adds every food up. It works for each town, the island and all towns.
- It said 0 before, because the records took the day from a sum made ahead of time, in which nearly everything was sold. Now they take what really happened to each crate: made, eaten at home, bought, salted, sent away, spoiled, or still there. For each food and each day this adds up to the last crate (`tests/spoiled_test.gd`; `tests/qa/spoiled.gd` plays a saved town on and checks it).
- So the blue line (supply) is true too: it can be lower than before, because it counts only what families really fetched.
- The first night after loading an older save, only what spoiled is new; from the next day on every number is.
- Salted fish is counted from the town's stock, as before. "All food" stood in the list twice; now once.
- On the resource chain, food that spoils while no family went short no longer turns the way to the market red.
- No rule and no number of the game changed: the scripted game has the same coin, goods, families, levels and houses, day by day.
- Picture: `docs/progress/adam-feedback-2026-12-28/o5-spoiled-old-new.jpg` (old left, new right; the boats catch five times as much here, for the picture only).

## v1.473 · The olive press is a house
- **The olive press is a house now** (O2): the big low building of 12 by 7 m is gone. Its button stays among the placed buildings. Click it, hover over the houses (the one under the mouse is coloured in) and click one: it becomes the press, with the footprint and the storeys it had.
- **Same price and use as before:** 40 coin, and one press serves three olive growers. The family living there works it, so it no longer carries goods or sells. Give the house another function and 20 coin come back.
- **You can tell it from the lane:** a board FRANTOIO over the wide work door, a stone mill with two wheels and an oak screw press beside the house where the ground is free, and at the wall jars of oil, a pile of pressing mats, a worn millstone or mats hung up to dry, as far as there is room. They keep clear of doors, steps and the lane.
- **Its walls are a soft violet**, as ripe olives are. New picture on the button.
- An old press building in a saved game is no longer there.
- Numbers, places and words: `data/press_yard.json`; colour: `data/trades.json` `colours.olive_press`. Code: `scripts/press_yard.gd`. Models: `tools/kit/props/press.py`. Checks: `tests/olive_press_test.gd`, `tests/qa/press.gd`.
- Picture: `docs/progress/adam-feedback-2026-12-28/olive-press.jpg`.

## v1.472 · A night sky with round stars and the Milky Way
The night sky (Adam's target picture of 27 December 2026; plan, N41). Pictures: `docs/progress/adam-feedback-2026-12-28/n41-night-sky.jpg` (old and new).
- **Stars:** small round ones of many sizes, from bluish to warm, that twinkle a little (`shaders/sky.gdshader`). They were few, large squares.
- **The Milky Way:** a band with dark lanes, bright over the sea to the south-east. It is a picture of our own, worked out by `tools/sky/make_milky_way.py`; no photo is in it. More faint stars where it is bright, fewer in its dark lanes.
- **They turn** slowly from evening to morning, about the same line as the sun: 12 degrees a night, for a night lasts only 25 seconds at 1x. In a pause they stand still.
- **They come out** from about 18:25 to 20:00 and go the same way before dawn. Near the horizon they are fainter; the clouds pass in front of them and are thinner at night than by day.
- **The night sky itself** is a lighter blue than the near-black before, so the far hills stand out against it. The town, the sea and the lamps are lit as before, and the windows stay the brightest thing.
- **Numbers:** `data/night_sky.json` (blue, stars, band, turning, clouds). Rules: `scripts/night_sky.gd`, checked by `tests/night_sky_test.gd`; pictures and times: `tests/qa/night_sky.gd`.
- **Speed:** a frame takes as long as before, within 1 % (cloud machine without a graphics card, two turns each, a view full of sky too). Not timed on a real card.

## v1.471 · The rope man's new clothes in everything he does
The fisherman has the solid legs, long trousers, boots and smooth shirt of the rope toss in his other movements too (plan, O3; Adam: "Good. Give the other movements the same clothes"). Picture, before above now: `docs/progress/adam-feedback-2026-12-28/o3-rope-man-clothes.jpg`.
- **Where:** at the oars, sitting in the boat, throwing and hauling the net, climbing out, pulling the boat up the beach, pushing it down, walking off with the fish, turning the winch.
- **The movements are the same.** Compared with where he was before, at 100 moments: head within 6 mm, boots within 4 mm, hands within 10 mm, except for a moment as he climbs out (3.5 cm). There the old head and arm were squashed for a moment; that is gone too.
- **How:** he is bent by bones now, as for the toss (`rope_man.gd`, `bones_rower.gdshader`, `bones_haul.gdshader`; made by `tools/kit/people/legs/more.py`, see `tools/kit/props/gozzo_new/README.md`). The old man is out of the three files: 68 MB became 33, and he takes about 32 MB less picture memory.
- **Speed:** a test scene with 24 of him and nothing else took 3 to 4 % longer for a picture (cloud machine; not timed on Adam's card). He has more triangles close by.
- **Not perfect:** as he swings a leg over the rail his trouser leg is crumpled for a moment. A fold of cloth can shift by up to 2 cm (4 cm at one spot) when he goes from the net to the oars. The child and the crews of the big boats keep the clothes they had.
- New rule test `rope_man_test` (limits in `data/toss.json`, `bones.others`). The scripted game's words are unchanged.

## v1.470 · The game stands still far less
The game stands still far less while a grown town plays by itself (plan, O4). Nothing looks or counts differently.
- **Measured first** (`tests/qa/frozen_minutes.gd`, new): it plays a saved town at 10x in real frames and adds up every picture that took over a quarter of a second. Old and new took turns on the same save. In one of Adam's own late towns, on the cloud machine: from 14.7 and 14.5 seconds of standing still in each minute played to 0.9 and 1.7, so about nine tenths of it is gone. On the test save `late`, which hardly stood still before, from 0.7 and 0.5 to 0.4 and 0.4. **On Adam's own PC**, the picture drawn, old and new taking turns: from 12.5 and 12.1 seconds of standing still in each minute to 0.54 and 0.55. About 96% is gone; the longest stop left is under 0.4 seconds. The town is the same at the end in all four runs. An ordinary picture there takes 64 ms instead of 62, as the work is now spread over them.
- **The hill was cut twice for every change, and all of it** (two thirds of the time): when one house grew, the ground under every lane and house was worked out again, and then once more. Now it is cut once, only where something is different, a little in each picture, and put in place when it is finished (`field_drawing.gd`, `cut_face.gd`, `steps_bank.gd`).
- **The day's work of the trades** is worked out ahead, a little in each picture, before the families have their turn (`trades.gd`, `field_daily.gd`). If anything has changed meanwhile it is done again as before, so the numbers are the same.
- **The carriers' ways:** after a change each of them had to find a new way in the same picture. Now a few do in each picture; the others go on along their old way for that moment (`live_view.gd`, `data/live_view.json`).
- **One stop made the next:** after a stop the game caught up with everything in one go, which was another stop. It now catches up bit by bit.
- **The freeze log names more:** the boats, the carriers, the people, the sea, the bars and the rules each have their own name instead of "other game scripts" (`data/freeze_log.json`).
- **Checked:** all rule tests, one of them new (`less_frozen_test`); the 13 stories; the scripted game, with the very same days and houses as v1.464; the picture check on the late save (28 changes, no fault); a clean new game.
- **Not perfect:** a second or so of standing still is left just after a game is loaded, when the first plan of the day for the fish is made. A redraw is spread over more pictures, so a new house's ground is ready a moment later. At dawn, when many carriers set off together, some come into the picture a few pictures later than the others.
- **Next to look at:** while the trading ship is in sight, each picture takes about 19 thousandths of a second longer (cloud machine), because its course is asked for anew in every picture.

## v1.469 · Boats come ashore like boats
Boats come ashore like boats (Adam's list of 27 December 2026, N35: "It looks like it runs along on tracks, or is driven like a car"). Picture: `docs/progress/adam-feedback-2026-12-28/n35-ashore.jpg`.
- **They lose their way.** A rowed boat used to keep its speed until 3 m from its place. Now it slows down over the last 15 m, a boat under sail over the last 30 or so. It is there at the same second as before, so no fish and no goods land sooner or later.
  A route boat goes a few per cent faster on the open sea to make up for it; a fishing boat sets out for home up to 8 seconds sooner and fishes that much less.
- **A wide bend, begun early** (`comes_in.gd`, `data/comes_in.json`). The last piece of the way is laid anew, clear of piers, shallow water and the boats at their places. Where there is room, a quarter turn that took about 3 seconds now takes 6 to 12. The stern slides outwards, the boat goes straight in,
  touches softly and rocks for a few seconds (not at 10x).
- **The oars:** in the bend the inner oar holds water while the other pulls, then one last pull, and the oars are laid in.
- **Fewer boats go through their neighbour.** The course into and out of berths 3 m apart led round the next boat and so right across it; that is mended. In the late save boats now touch 6 times a day (it was 9), 38 seconds in all (48).
- **No jump from the mooring:** a boat sent exploring or off to found a town leaves from the place where it lies, and an exploring boat comes home to it. One that lies on a beach still appears where it floats free, 9 m off.
- The trading ship and an outpost's boat swing round while they are under way, not in the moment they are there.
- **Checks:** `comes_in_test`, `tests/qa/ashore.gd` with `tools/run/ashore_plot.py` (writes down and draws how every boat comes in), `tests/qa/ashore_film.gd` (films).
- **Dearer:** moving all boats takes about a tenth longer (late save, cloud machine: 1.66 to 1.74, 1.79 to 2.07 and 1.70 to 1.99 ms a frame).
- **Not perfect:** where no bend fits between the other boats, a boat still turns in 2 to 3 seconds (an outpost's boat coming home, too), and the trading ship can brush a boat that lies beside its way. A fishing boat whose ground is only some 12 m from its berth has no room for a wide bend: it still turns in about 3 seconds, spins round where it fished, and two such neighbours still go into each other. Fishing boats meet each other a little more often than before (8 times in two days, it was 4), route boats much less.
  Two boats that land on the same beach can brush each other. The scripted game's words are the same as before.

## v1.468 · The boat ramp is built stone by stone
A boat ramp goes up stone by stone, as a quay does, and takes one game day from the moment it is paid for (plan, N11; Adam, 27 December 2026): `docs/progress/adam-feedback-2026-12-28/ramp-works.jpg`.
- **What you see:** stakes with a rope mark the place, a heap of stone lies on the shore, and over it stands how far it is ("slipway 45%"). First the side walls go out from the shore with earth and rubble between them, then the stones
  of the slope from its foot upwards, row by row, the big stones along its sides, the two timbers and their iron, the paving and steps behind it, and last the bollards, the rope and the winch (`ramp_laying.gd`).
- **It is the finished ramp from the start:** the stones that are laid are the very ones that stay, so nothing jumps when the last one lies.
- **Until it is finished** no boat lives on it, its winch is not there, nobody walks on it and nothing can be built over it. A click shows how far it is and gives it up for half its coin. When it is finished the game says so and the nearest fishing boat moves in.
- **The masons rest at night.** Begun at noon, it is finished at noon the next day.
- **The price is the same:** 40 coin, no stone, so there are no goods to wait for. Length of the work and the order: `data/boat_ramp.json` "build" (`days` 0 = it stands at once, as before).
- **Checked by** `tests/boat_ramp_test.gd` and `tests/qa/ramp_works.gd --check` (in a running town, with a save and a load half way).

## v1.467 · Long foam fronts on the beaches
**Long foam fronts on the beaches (N2).** Made after Adam's twelve pictures of the beach foam.
- On an open beach a wave now comes in as one long front. It turns white first beside the rocks, then the white runs sideways until it is one line along the beach. Before, it broke in short patches.
- The front is thick and lumpy, with a little blue shade in its creases, and it slows down as it nears the sand.
- Behind it the white tears into long holes that point the way the wave runs.
- A collar of foam opens round each rock as the wave passes, and a web of thin threads stays on the water after it.
- On the sand the wave leaves a thin white line, which slides back a little and breaks up before the next wave comes.
- Coves, harbours and the water behind breakwalls stay calm, as before. Looks only: boats, depths and building do not change.
- Test tools: "Sea: long foam fronts" switches between old and new, so the two can be compared and timed. Start word for the old foam: `--oldfronts`.
- Numbers: `data/water.json`, "fronts". The foam picture is made by `tools/sea/foam_front.py`.
- Old beside new: `docs/progress/adam-feedback-2026-12-28/n2-foam.jpg`, and as film `n2-foam-height.mp4` and `n2-foam-close.mp4`.

## v1.466 · House functions as small coloured squares, quicker goods arrows
- **The house functions take less room** (O17): small squares with only a picture on them, in two short rows in the middle: a little over a quarter of the screen wide, where the old row ran off both sides. There is room for five more.
- **Each square is in its function's own colour**, the one its houses are painted in. The pictures have a pale edge, so that they stay clear on light and dark. The potter, the baker, the clay digger and the olive grower have pictures of their own now (the potter's jug is new); on the house card too.
- **In order of level, left to right**, with one to four small house marks above each group. The order locks nothing.
- **The small number** says how many houses of this town have it. **The bright edge** marks the chosen one.
- **Hover** for a small card: the name, a picture of what it makes, and one short line.
- **With no house chosen, a square is a brush**, as before: click it and drag over houses. Click it again to put it down.
- **New: with a house chosen, the squares are for that house.** Its own function is lit; a click changes it. What it cannot be is dimmed, and hovering says why ("No stone near").
- **The goods arrows glide three times as fast** (O10). Only the look; the carriers walk as before.
- Numbers, order and words: `data/ui.json` `function_menu`; `data/track.json` `clear.move`. Code: `scripts/function_menu.gd`. Pictures: `tools/icons/make_function_icons.py`. Check: `tests/qa/function_menu.gd`.
- Picture: `docs/progress/adam-feedback-2026-12-28/house-functions.jpg`.

## v1.465 · Two old recordings, with minutes of quiet between
N12, music. Two old recordings play now and then: Vivaldi's "Winter" (the slow movement) and Braga's "Angel's Serenade" from a record of 1905, crackle and all.
- One piece, then 3 to 6 minutes of quiet, then the other. Soft beginnings and ends. Silent while the game is paused; it goes on where it stopped.
- Menu: a note, a volume slider, an on/off switch, and © which lists who plays what (and the other credits of the game). Slider and switch are remembered.
- Paganini's sonata is not in yet: the site that holds it asks a person to pass a "are you human" test. To add it, see below.
- Numbers: `godot/data/music.json`. Files and licences: `godot/music/`. Check: `tests/music_test.gd`.
- **To add the Paganini:** in a browser, download file 123663 (Andante, 2:27) from https://imslp.org/wiki/6_Sonatas%2C_Op.3_(Paganini%2C_Niccol%C3%B2) and hand it to Claude.

## v1.464 · Everything you walk on joins up, and softer earth beside steps
Everything you walk on joins up, and the earth beside steps lies like earth (plan, KA3 with KA8, N8 and N29; Adam's marked-up pictures of 26 and 27 December 2026). Judged beside his pictures in his own town; the picture here shows a test town: `docs/progress/adam-feedback-2026-12-27/ka3-joins.jpg`.
- **One record of every meeting place** (`meets.gd`, `data/meets.json`): lanes, piazzas, quays, piers, ramps and steps used to lay their own edge stones, each with its own list of where to leave them out. Now one place finds where two of them meet, before a stone is laid.
  At the same height nothing stands across and the slabs run out among the cobbles. A small difference becomes a slope. A drop gets one wall with a block at each end, or one flight with a wall on each side.
- **Lanes' heights** (`lane_heights.gd`): a lane comes to the height of what it meets, without the small steps that nobody asked for. A house that stands keeps its floor.
- **Pier and quay:** the pale slabs at a pier's landing are gone; the quay's own stone runs up to the boards.
- **Two flights that looked like one are one**, so the Logistics button can turn them into a ramp.
- **Beside the steps** (`steps_bank.gd`, `data/steps_bank.json`): the hill no longer lies over the ends of steps. It is cut back and a bank of the ground's own earth fills up to it, with an uneven edge, gravel and a few tufts. Every cut is closed with earth (`cut_face.gd`), so that nowhere one looks in under the ground.
- **The road tool** catches on the edges of piazzas and quays, and shows the opening and the steps before the click ("Joins the quay, 7 steps down").
- **KA8:** the odd bright square was a side lane's end that stood higher than the lane it met. It lies flush.
- **N8:** the walls of a back yard stop at the paving. **N29:** the narrow gap by the quay that was open to the sea at one end is paved, with a wall at its open end.
- **Counted in Adam's town** (`tests/qa/joins_count.gd`, stricter than the eye): faulty meeting places went from 60 to 44 before the last mends. New checks: `meets_test`, `tests/qa/joins_undo`, `road_edges`, `steps_bank`, `see_under` (looks from all sides for places where one sees in under the ground).
- **Dearer:** the redraw after a lane was changed takes about a tenth longer (his town 1.66 to 1.86 s, a late save 0.76 to 0.87 s; cloud machine, few runs). The longest frame is no longer than before.
- **Not perfect:** a road that comes down at a slant to a quay often ends in two flights turned a little against each other. The outer wall of the road round Spalmatoio's piazza had a hole of 1 to 2 m. The slope beside the steps has fewer tufts and flat stones than Adam's target. In the late save one house has a window
  where its wide door was, because the lane before it lies lower now. A road along the shore keeps its low wall.
- The scripted game's words are new.

## v1.463 · Boats at a real speed, and goods for a town being built
Boats at a real speed, and goods for a town that is being built (Adam's list of 27 December 2026; plan, Part N). Pictures: `docs/progress/adam-feedback-2026-12-27/`.
- **N34, N36:** every trip was counted in whole days. Now one table gives each boat its speed (`data/sea_speeds.json`: gozzo 2.5, tartana 3.2, leudo 4 metres a second at 1x; `sea_speed.gd`), for exploring, founding, routes and outposts.
  What a boat brings counts when it is there. To Gorgona by gozzo: 2.8 minutes of play (it was 24), home after 5.8; Palmaria 2.5; Giannutri 4.8. The words give the hour: "There today, about 15:20, home tonight, about 22:00."
  Exploring boats are seen at sea and keep clear of the others at the port.
- **N37:** a town that is being built can be sent goods, by a route or by a loaded boat ("Send it to ..." on the dock's New town page); a gozzo is run up its beach. Goods go on coming after it is founded, also while nobody lives there. If the well
  is deleted, the boats on their way turn round and sail home, and their load goes back to the town.
- **A mend beside it:** planning houses round a piazza that no lane reaches gave a script error (`plot_rows.gd`, `narrow_ends`), which can stop the game when it is run from Godot. Older than this list.
- **Slower than before:** boats on routes. They used to rush (about 4.8 m/s) and now sail at 2.5, so a gozzo to Cala dello Spalmatoio takes twice as long and is home at night. A route longer than about 800 m sails a little faster, to be home before dawn.
- **In the scripted game** the second town is founded 3 days sooner, coin is about the same and food is a little tighter; its words are new.
- **Not perfect:** a boat jumps from its mooring to where it sets sail, and back (N35, coming ashore). Boats at berths 3 m apart touch now and then (9 times a day on the late save, longest 7 s; before 7 times, 4 s). On a beach only 4 units a day can land. The morning line about routes is
  wider than the screen with four routes.

## v1.462 · Terraces built stone by stone, and cart roads that see them
Three points of Adam's list of 27 December 2026 (plan, Part N). Pictures: `docs/progress/adam-feedback-2026-12-27/`.
- **N20:** cart roads read the ground as it is now. Where a slope is too steep, a terrace makes room for the road: the red, amber and green, the reason given and the road's own height all know it. A terrace with a road on it cannot be deleted.
- **N19:** the grey rubble beside a terrace wall is gone. The wall's own stones run on until the lane's wall hides them; what little of the ground's steep face still shows has the wall's colour and rows (`shaders/terrace_face.gdshader`).
- **N17:** a terrace is built stone by stone: stakes and a rope, then the wall grows from the end it was begun at and the ground fills up behind it. It can be begun short of stone, and carriers bring the rest day by day by the quay's rules.
  Nothing is planted or built on it until it is finished; then the chosen crop is planted by itself, and the ground is free at once for houses, lanes and roads. Ctrl+Z gives all the stone back, Delete half of it.
- **The scripted game's words are new:** lemons come a day later, because their terrace has to be built first.
- **Not perfect:** no masons are seen at the wall; the ground behind its growing end is a short, straight-edged slope; where steps cut through a wall a small flat piece can still show; the lane's stones are a little browner than the terrace's.
  In a town where nobody lives yet nobody carries stone, so a wall begun too short of stone waits. After Esc, Ctrl+Z no longer takes back a wall that was begun (the card still gives half).
- **Open, older than this:** planning houses in a town with a well and no lane gives a script error (`plot_rows.gd`, line 828); the houses are planned all the same.

## v1.461 · Houses keep their floor, no sea in a new piazza, winch in the middle
Five faults of Adam's list of 27 December 2026 (plan, Part N, batch 2). Pictures: `docs/progress/adam-feedback-2026-12-27/`.
- **N43:** Gorgona's stone is grey with a breath of green (`stone.json`).
- **N13:** the winch stands in the middle of the boat ramp's top, its rope straight down to the bow. The boat stops short of it, people pass on both sides, and the man goes round the child on his way home.
- **N10:** the small outcrop behind the houses at Porto Vecchio is gone, and the ground under it is eased, so houses can stand there (`tools/cliffs/take_out.py`, `tools/island/ease_ground.py`). The big cliff is as it was.
- **N38:** a piazza that is being built shows bare levelled earth with a bank up to the hill until it is paved; before, the sea showed through the cut (`site_ground.gd`). In the boxes view (B) the paving stays.
- **N9:** a built house keeps its floor, whatever road is drawn behind it. Before, one house of a row went from 2.2 m to 8.3 m (`house_floor.gd`). Raising or lowering the piazza with its own buttons takes its houses along by the same step.
- **Not perfect:** around 11 in the morning the hill throws a saw-toothed shadow on the earth bank of a piazza being built; on a steep site near the sea some stakes stand away from its edge; the man's step round the child is quick.
- **Checks:** new rule tests `site_ground`, `house_floor`, `porto_vecchio_ground`; `tests/qa/behind_row.gd` draws the row and the road behind it with real clicks. Made towns only: his own Slot 3 has not come.

## v1.460 · Ten saves, Delete, upgrades with Shift, lime's limit and more
Eleven points of Adam's list of 27 December 2026 (plan, Part N, batch 1). Pictures: `docs/progress/adam-feedback-2026-12-27/`.
- **N4:** a fishing boat shows only the fish that is for the town. What the family keeps is on its card.
- **N6:** a house ready to move up shows its trade's picture beside the mark. The marks show while Shift is held (or always: Menu). Shift and a click on such a house moves it up at once; if the town is short of something the game
  only says what is missing, and the stock, the waiting list and the house's mark stay as they were. A second box on the card moves up every house of one level when ready.
- **N7:** "Net yesterday: +3 per day" in the coin's panel, and house upgrades by their own name in place of "new homes".
- **N16:** the limit for lime stands on the kiln's own card with - and +, and starts at 20 (it was 6; `keep_most` in `lime.json`). It is the one number for the limit there. The scripted game sets its kilns to 10, as a town short of
  stone would: with 20 it failed (too rich before v1.459, out of plain homes after it). No threshold was changed.
- **N23:** Boat House and Tall Boat House are gone, with their data.
- **N28:** ten save slots and the autosave.
- **N30:** coin takes no room in a boat that founds a town.
- **N32:** "Delete" in place of "Take it away" everywhere, and one question before a pier, dock, quay, breakwall, store house, church, fountain or second well goes (`ask_box.gd`). Loading and New game ask too, and offer to save first.
- **N33:** Tab goes only to charted islands.
- **N37c:** a new town's well says what the town wants, stone for levelling included, for the spot under the mouse and on the button "Found a new town here".
- **N42:** the goal card counts only the town it names.
- **Not perfect:** where two ready houses stand close together, the words "upgrade" overlap. Saving over a full slot still asks nothing. W A S D still moves the view while a question is open.
- **Checks:** `tests/qa/screens.gd` presses the real buttons for these. The scripted game's words are new (N16 and the coin line).

## v1.459 · The map starts without terraces
**The map starts without terraces (chunk K7, last part: "the map would start empty without any terraces, and you as the player would need to build them").**

- All islands start as bare hills. The old terraces are gone, and with them the vines, lemon trees and olive trees that came with the map. Wine, lemons and olive oil now come only from terraces you build and plant.
- The card at the top left leads you there: Terraces (key I), what to plant, two clicks on the hill, then a grower family within 70 m.
- If a terrace feeds nobody, the game says why (too small, built over, too few trees) and what to do, the same on every card. Planted terraces have a mark on the map.
- A new town has stone for a first small terrace after about four days. Without a store house it keeps only 6 stone, so a wall stays under about 24 m.
- **To judge:** do the hills look natural? Is it clear what to do first? In our test game the town grows more slowly in weeks two to four (21 families instead of 37 on day 25), because walls and houses want the same stone; by day 78 it has caught up.
- Not perfect: the cliffs still have the shape they had round the old terraces. The hills on Giannutri and Palmaria are rather plain close by.
- The scripted game now builds three terraces of its own, so its check words changed on purpose.
- Mended with it: after "New game" the walking ways round the old town's terraces were remembered.

To bring the old terraces back: `start_terraces` in `data/ground.json`. Tests: `tests/bare_map_test.gd`, `tests/qa/bare_map.gd`. Picture: `docs/progress/adam-answers-2026-12-26/k7-bare-map.jpg`.

## v1.458 · Plant the terraces you build
**Plant the terraces you build (chunk K7, second part: "planting whatever crops or trees or whatever you want").**

- The Terraces tool has four buttons: Bare, Vines, Lemons, Olives. Pick one, then draw the wall. The choice stays until you change it. Planting is free. Click a wall later to plant something else.
- A lemon grower, winemaker or olive grower whose house is within 70 m works on your terrace and sells as usual. A terrace needs 40 m² of free flat ground, and at least two trees where there is room for two, before a family can work there.
- If you clear, replant, build over or pull down a terrace somebody works on, he keeps his trade but stands idle, and his card says why.
- Pickers walk round the ends of your walls. Trees give way to houses and lanes.
- **Not there yet:** the map without its old terraces and fields. While they stand, a grower goes to whichever is nearer, so a new terrace can say "Work here now: 0".
- Not perfect: on a narrow terrace there is one row of rather small trees, and on a wall of 6 m often only one tree. Round a long wall the way is long. Every planted terrace gives the same; fertility is for later, as you said.

Numbers and words: `crops` in `data/terraces.json`. Tests: `tests/terrace_crops_test.gd`, `tests/qa/terrace_crops.gd`, story 13. Picture: `docs/progress/adam-answers-2026-12-26/k7-crops.jpg`.

## v1.457 · No stone through doors
**No stone through doors (chunk KA7: "stone going through doors").**

- The wall that holds back the hill round a sunken piazza stops at a house and goes on after it. The paving runs up to the house front. The hill no longer shows inside the doorways.
- The face of one of the map's old terraces also stood in the doorways of houses built into it. It is left out there.
- A narrow gap between two houses at a piazza has one level wall across it.
- Not perfect: if you lower a piazza a long way with its buttons, its wall can still come close beside a door. On steep streets, where a lane's steps meet a raised piazza, walls can still stand close in front of a door; that belongs to the big job on joins (KA3).

Numbers: `fronts` in `data/levelling.json`. Code: `scripts/pad_fronts.gd`. Test: `tests/pad_fronts_test.gd`. Picture: `docs/progress/adam-answers-2026-12-26/no-stone-through-doors.jpg`.

## v1.456 · Big doors stand on the ground
**Big doors stand on the ground (chunk KA6: "These big doors don't make sense if they're not touching").**

- A trade's wide arched door is only made where it meets the ground, or is one low stone step above it; then the step is there. Where the ground is lower, the house has an ordinary window there instead.
- Houses that stand already are mended too. Nothing else about them moves.
- **To judge:** in your town 12 of 25 trade houses now have no big door. They have a small hanging sign instead, which is still a plain white board that does not say which trade it is.

Test: `tests/big_doors_test.gd`, `tests/qa/big_doors.gd`. Picture: `docs/progress/adam-answers-2026-12-26/big-doors-on-the-ground.jpg`.

## v1.455 · The boat ramp stands further out
**The boat ramp stands further out (chunk KA5: "the boat ramp extends out into water more").**

- The top of the slope is 2.5 to 5 m out over the water. The flat part behind it, with the winch, ends about at the water's edge or up to 2.5 m behind it. A road along the water runs past behind the ramp in one piece; it is no longer paved over.
- The boat, its berth, the winch, the rope and the men's ways come with it. The ramp in your photo stands 3.25 m further out.
- Ramps in a town that is loaded move out once, their boat with them, if there is water and room. Ramps on a quay stay at the quay's edge.
- At the worn upper end people now walk at the height of the stones.
- Not perfect: in a narrow cove or beside a pier there may be no room, and the ramp stands closer in, as before. Two ramps can be placed so close that they overlap. The preview of a ramp costs 4 to 12 ms on the cloud machine.

Numbers: `slipway.out` in `data/harbour.json`. Test: `tests/ramp_out_test.gd`. Picture: `docs/progress/adam-answers-2026-12-26/boat-ramp-further-out.jpg`.

## v1.454 · Small gaps beside quays are paved
**Small gaps beside quays are paved (chunk KA4: "allow higher building elevation if it would fill in small gaps like this").**

- A scrap of ground shut in between a quay and the street, piazza, stairs or house beside it is paved with the quay, up to about 16 m². The ground there may stand up to 3 m above the quay. The three places in your photos are paved. A real bank and large open ground stay as they are, on purpose.
- Quays that already stand are mended when the town is loaded, at no cost. When you draw a street close behind a quay, the earth between them is paved in the same moment.
- Your steps and ramps on quays stay where they are.
- Not perfect: at the foot of the piazza stairs one edge stone lies askew where the filled paving meets the stairs, and by the pier the row of edge stones still makes a small bend at the lane. How they join is the next big job (KA3). The preview of a quay answers up to 6 ms slower at the first look on the cloud machine.

Numbers: `data/quay.json`. Tests: `tests/quay_gaps_test.gd`. Picture: `docs/progress/adam-answers-2026-12-26/quay-gaps.jpg`.

## v1.453 · You build the terraces yourself
**You build the terraces yourself (chunk K7, first playable version: "Draw one wall at a time").**

- **Terraces** is a new button beside Plots (key I). Lines appear on the hill, one for each height a wall can stand at. Cream: a wall can begin there. Red: it cannot (rock, too steep, too gentle, an old terrace, or no room for the shortest wall of 6 m).
- Click where the wall begins, move along the hill, click again. You see the wall in brown and its flat ground in grey, with its length, the depth of the flat, the stone it costs and what it is deep enough for. Orange means too little stone.
- Every wall is 2.4 m high. The ground behind it becomes flat. A wall costs 1 stone for 4 m. Start at the end of a wall to make it longer.
- Backspace takes the first click back, Esc gives up, Ctrl+Z takes the last wall away while the tool is in hand. Click on a wall later to pull it down: half the stone comes back and the hill is as it was.
- Lanes and houses can stand on the flat ground. Houses that stand already do not move.
- **Not there yet:** planting vines, lemons and olives on your terraces, and the map without its old terraces. Both are being built. Until the old ones go, much of the hill is red.
- Not perfect: the colours do not know about houses and lanes (the words do). Where a lane runs on the edge of a terrace, its own wall takes over and the change is abrupt. People may walk straight across a new wall until the next change in the town. A wall right beside a lane or house in a large town makes a short hitch (about 0.15 s on the cloud machine).

Numbers and words: `data/terraces.json`. Code: `scripts/terraces.gd`, `terrace_view.gd`, `terrace_tool.gd`. Tests: `tests/terraces_test.gd`, `tests/terrace_ground_test.gd`, story 13. Pictures and film: `k7-terraces-*.jpg`, `k7-terraces-drawing.mp4` in `docs/progress/adam-answers-2026-12-26/`.

## v1.452 · Goods arrows move and tell the truth
**The goods arrows move, and they show where the goods really go (chunk K3: "Moving goods arrows sounds great. Add that in").**

- Small arrows glide along each line the way the goods go, also where the line runs behind houses and roofs. A bright line has goods on it now. A pale, slow one is a way goods will go today or tomorrow, with nobody on it at this moment. In a pause they come to rest.
- **You were right to doubt them: the arrows did not follow "Deliver to".** They were drawn from the daily sum. Now they are drawn from the carriers' own rules. Change "Deliver to" and the new arrow is there at once, also in a pause; the old one stays until the last load on its way has arrived. The choice is now on the card of every house that makes a food, not on fishing houses only.
- **Are all goods live? All seven foods are now; before, only fish was.** Tuna, anchovies, shellfish, lemons, bread and salted fish are really carried, a few crates at a time. Wood, wine, clothes, pottery, oil, cloth and luxuries are still counted once a day, so their line from the maker to the store house is always pale. Making those live needs a new system. The whole table: `docs/progress/adam-answers-2026-12-26/goods.md`.
- **The game plays differently:** a new town grows faster (104 families instead of 76 after a hundred days played by script), because food no longer gets lost for want of a carrier. Nothing was rebalanced. More spoiled food is counted. In a town saved before this version some families go hungry on the first day after loading (22 of 58 in yours), and none from the second day.
- Not perfect: over bright roof tiles the arrows are fainter. With two store houses in one town, a boat may take crates from the other one than the one you chose.

Numbers: `data/track.json`, `data/real_carry.json`. Tests: `tests/goods_destination_test.gd`, `tests/live_arrows_test.gd`, `tests/qa/goods_moves.gd`. Pictures and films: `goods-arrows.*`, `goods-arrows-behind.*`, `goods-destination.jpg` in `docs/progress/adam-answers-2026-12-26/`.

## v1.451 · A soft edge at Level 1 stone houses
**Level 1 stone houses have the soft edge too (chunk KA1: "Soft edge level 1 is a go").**

- Where a bare stone wall meets a paved lane it now has a soft shade at the join, dirt between the stones, a few weeds and a faint, uneven damp on the stone. Doorways, steps and quays stay clean. On open ground the houses keep the strip they had.
- When a house goes up to Level 2 it changes over to the painted look cleanly.
- Not perfect: in full sun the damp on pale stone is very faint, and from the usual height the change is slight. Drawing a whole town from nothing takes about 0.02 s longer on the cloud machine. It works at piazzas too, but no Level 1 house in either town stands at one, so nobody has seen that.

Numbers: `bare` in `data/soft_foot.json`. Tests: `tests/soft_foot_test.gd`, `tests/qa/foot_upgrade.gd`. Pictures: `docs/progress/adam-answers-2026-12-26/ka1-stone-house-foot-close.jpg`, `ka1-stone-house-foot-your-town.jpg`, `ka1-stone-house-foot-usual-height.jpg`.

## v1.450 · A quay is built stone by stone
**A quay is built stone by stone (chunk K4: "Please do your best version of 3 and then move ahead with it").** Three ways were tried in the game (`quay-three-ways.jpg`); this one was picked.

- The front wall is laid course by course from one end to the other, the lower stones a little ahead. Earth and rubble come up behind it, then the paving piece by piece, then the edge stones, and the bollards last. The finished quay is exactly the one you know.
- When the town is short of stone, each day's load is laid from dawn to late afternoon, and the work stands still when nothing comes.
- **Different from before:** a quay whose stone is all in store used to stand there at once. Now you see it being laid in one to two and a half minutes at normal speed, and boats tie up when the last stone lies. `at_once` = false in the data brings the old way back. Costs and materials are the same.
- Not perfect: where a lane ends in the water beside the quay, its end looks torn until the paving reaches it. The last load goes in quickly. No masons are seen at work. When the first stone of a very long quay arrives there is one short hitch (about 0.16 s on the cloud machine).

Numbers: `data/quay_build.json`. Code: `scripts/quay_laying.gd`, `shaders/quay_fill.gdshader`. Check: `tests/qa/quay_stones.gd --laycheck`. Pictures: `docs/progress/adam-answers-2026-12-26/quay-stones.jpg`, `quay-stones.mp4`, `quay-three-ways.jpg`.

## v1.449 · The sunlight on the sea floor moves
**The net of sunlight on the sea floor moves (chunk KA10: "our sunlight lace doesn't move, it's static").**

- It travels over the sand and stones towards the shore, the way the waves go, on all four islands. Its lines bend, join and part within about half a second, as in your film.
- It goes about 0.45 m a second in the thinnest water and about a metre a second from a metre deep. It lies on the tops of the stones too.
- It goes equally fast at every game speed, and stands still in a pause.
- Not perfect: at Cala, close by, it is a little slower than in your film (about 0.65 of a mesh a second against 0.8 to 1.0) and runs straight at the beach, not slantwise, as the game's own waves come in that way. While one piece of net melts into the next, the meshes look a little crowded for about a second. The picture of the net is 3.7 MB, it was 0.4.
- Speed: no difference on the cloud machine; not measured on a real graphics card.

Numbers: `net_...`, `nets` and `ways` in `data/sea_beds.json`. Made by `tools/sea/caustics.py` and `tools/sea/lace_ways.py`. Tests: `tests/sea_beds_test.gd`, `tests/qa/lace_speeds.gd`. Films: `docs/progress/adam-answers-2026-12-26/lace-yours-and-ours.mp4`, `lace-before-and-now.mp4`.

## v1.448 · Rooms behind the windows from your two Gemini sheets
**The rooms behind the lit windows are made from your two Gemini sheets (chunk K8: "Use combo of these 2 gemini rooms images please").**

- Both sheets are used for every room: two kitchens, two fishing rooms, two osterias, two bedrooms, two dining rooms and two parlours. Which one a house gets differs from house to house, so neighbours look less alike.
- They are cut from the full-size sheets. Go close to a lit window in the evening and move sideways: the room shifts behind the glass, and you see the floor under the tables.
- What Gemini had wrong is mended: stairs on the ceilings, furniture painted on the floors, chairs and jars hanging in the air, electric lamps, leather booths, writing on the slates and daylight in a window.
- The same windows are lit at the same hours as before. The stone fishing rooms are a little darker than the old white one, on purpose.
- Not perfect: at the very closest zoom small things still look a little painted. The lamp often hangs just behind the middle bar of the window. Tables have chairs on the far side only, except in the dining rooms.
- It takes 17 MB more on the graphics card. The speed on a real graphics card was not measured; on the cloud machine there was no difference.

Made by `tools/windows/make_rooms.py`; which rooms go where: `data/window_lights.json`. Test: `tests/window_lights_test.gd`. Pictures: `docs/progress/adam-answers-2026-12-26/rooms-before-after.jpg`, `rooms-street.jpg`.

## v1.447 · A softer upper end for boat ramps
**The upper end of a boat ramp is softer and less straight (chunk K5: "make the boat ramp lip softer please").**

- The paving behind the slope no longer ends as a slab on a straight line. Its end runs in and out by up to 30 cm, the corners are worn, and it comes down to the ground.
- Sand and grass come in between the outer stones, and a few single stones lie half sunk before it.
- Where a ramp joins a quay, a lane or a piazza everything is as you approved it.
- Not perfect: on a hillside the end is still fairly even. The single stones are a little pale close by. At the very end people walk up to 14 cm above the worn stones, for the last half metre. A lane drawn close past the ramp's side can leave a stone or a tuft on it until the game is loaded again; a lane that stops just before the end brings the straight edge back.

Numbers: `lip` in `data/boat_ramp.json`. Code: `scripts/ramp_lip.gd`. Test: in `tests/boat_ramp_test.gd`. Picture: `docs/progress/adam-answers-2026-12-26/ramp-lip.jpg`.

## v1.446 · The rope man has solid legs, new trousers and boots
**The man who tosses the rope has solid legs, proper trousers and boots (chunk K1; you asked for this one first).** His legs were cut away inside loose tubes of cloth, so you could look into them.

- He has full thighs, knees and calves now. The trousers reach his boots, with turned-up cuffs, back pockets, seams and folds at the knee and hip.
- New brown lace-up boots, and a new shirt: the old one was torn at the armpits. The sleeves close round his arms.
- His movement, hands and rope are as they were.
- The same man tosses the rope on the leudo and the tartana, so he has the new clothes there too.
- **One version, for you to judge.** Only the rope toss is done. Rowing, the net, hauling and the winch still have the old clothes: where he lets go of the oars and gets up, close by you see rolled-up trousers and black slippers become long trousers and boots. From the usual height you do not see it.
- Not perfect: the jeans are a little bluer than in Gemini's picture in full sun, and the shirt is smoother.

He is made by `tools/kit/people/legs/build.py`. Pictures: `docs/progress/adam-answers-2026-12-26/rope-man.jpg`, `rope-man.mp4`, `rope-man-switch.jpg`, `rope-man-game.jpg`. Test: `tests/toss_bones_test.gd`. The man as he was: start with `--pointtoss`.

## v1.445 · Two groups of old switches are out
**Two groups of old switches are out, as you ticked (chunk K2d).** Nothing changes in play.

- Group L, looks that were turned down on 10 December: Lighting: new, Tone, PC water, Stains: fitted, See-through buildings.
- Group Q, the first test field: the first test town, Crooked, Game rules, Growth, Households and Fountains anywhere.
- About 5,500 lines and 13 pictures less. `main.gd` went from 4,622 to 2,921 lines.
- The scripted game of 110 days gives the same town, coin and goods to the last number as before.
- `tools/run/island_views.sh` now takes its pictures in the scripted game's first town; `fixed_views.sh` is gone.

What is left: groups M to P (`docs/reports/old-switches.md`). Test: `tests/switches_gone_test.gd`.

## v1.444 · Terrace walls that sit in the hill
**The terrace walls keep their new look, a little weaker, and sit in the hill (chunk K2c, from your document).**

- The stone is a little darker and browner, so it is closer to the soil. The heavy top row is hardly paler than the wall.
- The dark lines under the top row and along the foot are softer.
- Earth and grass come over the top and up the foot in places.
- From 60 m off the walls slowly take on the ground's colour.
- Shape, stones and places are the same.
- Not perfect: in the evening the walls look a little reddish beside the blue-grey ground, and the boulders at their ends now stand out more than the walls do.

Numbers: `blend`, `wall`, `top` and `shade` in `data/cliff_look.json`. Test: `tests/terrace_blend_test.gd`. Pictures: `docs/progress/judged-2026-12-26/terrace-walls-close.jpg`, `terrace-walls-far.jpg`.

## v1.443 · The leudo and the tartana toss a rope
**The leudo and the tartana, from your document (chunk K2b).**

- **They rock less at a berth.** Tied up, they lean and lift about a third less than before. They are not dead still.
- **Their men fade in and out** on deck, below and on the pier, instead of being there at once.
- **They toss a rope too.** Coming alongside a quay with a bollard within 7 m, one of the crew stands at the bow with the coil and tosses the loop over the bollard, with the same movement as the man of the gozzo. The rope stays as her bow rope.
- Not perfect: the man does not walk to the bow, he fades out at his post and in at the bow. Making fast on board is not really shown. The stern rope is simply there, as before. At piers, docks and buoys, and in a fast game, she is tied up as before.
- No rule changed: goods and times are the same with and without the toss.

Numbers: `rolling.bob.berth.big` in `data/water.json`, `big` in `data/toss.json`. Code: `scripts/big_toss.gd`. Tests: `tests/big_toss_test.gd`, `tests/hoist_fade_test.gd`. Pictures: `docs/progress/judged-2026-12-26/bigboats-toss-leudo.jpg`, `bigboats-toss-tartana.jpg`, `leudo-men-fade.jpg`.

## v1.442 · A pause stops everything; clearer cloud shadows; the coin in your words
Four small things you ticked in your document (chunk K2a).

- **A pause now stops everything.** Cloud shadows, grass and bushes, the smoke and fire of the lime kiln and the flicker of lamps stand still with the sea. They ease to a stop in under half a second and go on from where they stood.
- **Cloud shadows are clearly seen.** In full shade it is about 31 % darker than in the sun (it was 19 %). There are fewer of them, so that the day stays bright.
- **The coin in your words.** Hover over the coin: "Yesterday: +13.", then "+30 exports", "-35 building upkeep", "-51 town upkeep (lanes, wells, watch)" and so on. The sums are the same.
- **The crew fades ashore in about a second** at 1x (it was half a second), and the same when they go aboard in the morning. At 10x it is half a second as before.
- Not perfect: while a cloud covers the whole view, it is 7 to 10 % darker than before. Close by, people look a little like a sieve while they fade, now for twice as long.

Numbers: `v5` in `data/look.json`, `fade` in `data/berthing.json`. Pictures: `docs/progress/judged-2026-12-26/j1-pause.jpg`, `j2-cloud-shadows.jpg`, `j3-coin-hover.jpg`, `j4-fade-ashore.jpg`. Check that nothing moves in a pause: `tests/qa/pause_all.gd`.

## v1.441 · The rope man is drawn from bones
**The rope man is drawn from bones (Y9, now on).** Adam: "everything approved to put in game". It was the only thing of this run that was built and still switched off.
- He looks and moves as before, at the same seconds; a judge who did not know which was which could not tell the two apart.
- His movement takes 0.59 MB in place of 6.22 on the graphics card. In the cloud, where a processor stands in for the card, drawing him took about 8.5 ms in place of 6.5; not measured on Adam's PC. There is one such man at a time at most berths.
- Only the man who tosses the rope. The hauling, the net and the bigger boats' crews are as they were.
- Back to the old way: `"bones": {"on": true` to `false` in `godot/data/toss.json`.

## v1.440 · The winch turns without stopping
**The winch at a boat ramp turns without stopping (Y13).** Adam: "Make winching animation continuous instead of spurts, but slow winching so it takes same time overall".
- The man turns the crank evenly and the boat comes up in one steady pull, about 0.7 m a second; it only gets going and stops gently. Before, each turn was a quick pull and a pause.
- From the bow touching until the fish is out it takes 16 seconds, as before, and the fish is ashore at the same second.
- The child steps along beside the boat with his hands on its rail; his feet stand while he does not step.
- A beach keeps its heaves (there they pull by hand), and so does the morning, when they push the boat down.
- Numbers: `godot/data/beach_haul.json`, `winch`: `eases` (seconds to get going and to stop) and `steps` (how calm the child's steps are). `godot/scripts/beach_haul.gd` `_winds()`, `in_step()`.
- Falls short: the child plays the part in which he gets his balance back about twice as quickly as it was made. Looks only, no difference in speed expected; not timed on Adam's PC.

## v1.439 · A test, off: the rope toss kept as bones
**A test: the man who tosses his rope, kept as bones (Y9).** Nothing changes in the game by itself: he is drawn exactly as before (compared picture by picture: no difference).
- Until now his movement is kept as where each of his 4,500 points is at every moment: 6.2 MB for ten seconds of one man, about 110 MB for all such movements together. The test keeps how his bones turn and lets the graphics card bend him: 0.59 MB, a tenth.
- Side by side: `docs/progress/plots-checks-cliffs/y9-rope-toss-bones.jpg` and `.mp4`. A judge who did not know which was which could not tell them apart in 38 pairs, from 1.7 to 6 m.
- To see it: change `"bones": {"on": false` to `true` in `godot/data/toss.json`, and back again afterwards. (The start word `--bonetoss` alone opens the old test scene, not the game; from a command line use `-- --play --plotdraw --askplots --byhand --bonetoss`.)
- 99 of 100 points are within 11 mm of where they were, the worst 43 mm for a moment, his shut fists at most 5.5 mm (2 mm was hoped for).
- Falls short: drawing him takes about 8.5 ms in place of 6.5 on a machine without a graphics card (measured with forty of him); not measured on Adam's card. One such man shows at a time.
- If every crew went this way it could save about 90 of the 110 MB: an estimate, tried on this one man only. The net's own cloth cannot go this way.
- Seen on the way, in both ways and older than this test: at about 7.6 and 8.6 s some skin shows through the back of his shirt.

## v1.438 · Lower mountains on Gorgona
**Lower mountains on Gorgona (Y10).** Sail towards Gorgona and you see a mountain half as high as before:
the highest top is 46 m instead of 93 m, well below Capraia's 74 m. In place of one tall horn there is a broad,
uneven back with three tops (46, 46 and 35 m), lower ground between them, valleys down to the sea, cliffs over
the water, and grass, bushes and trees on top.
You still cannot cross. A wall of rock 20 to 30 m high stands along both plains from shore to shore. A lane over
it shows red ("A lane cannot climb a cliff"), no carrier, cart or walker finds a way, and a second town is founded
by boat. The plains, coast, springs, landing places, fishing grounds, woods and quarry rocks stay where they were.
One rule is stricter on every island: somebody on foot can no longer climb a rock wall slantwise in a zigzag.
There is no switch for the old mountain. Adam has seen the level lines: "looks fine, leave as is".
Falls short: there are brown, bare patches and notches in the grey rock that can look like holes, and thin level
lines run across some rock faces (the old mountain had those too). The times were not measured on your PC.

![Gorgona before and now](../docs/progress/plots-checks-cliffs/y10-gorgona.jpg)

## v1.437 · The crew fades from the boat on to the quay
**At a quay or a pier the crew of a fishing boat fades from the boat to the quay (Y8).** Watch a boat that has just tossed its rope on to a bollard, at 1x speed, from close by.
The man and child go in fine dots, for about a tenth of a second nobody is there, then they come the same way on the quay with crate and basket, and set off slowly.
- Before, they were gone in one picture and stood ashore in the next. The fade takes about half a second and is inside the berthing time: the fish is ashore at the same second as before.
- The same goes for the four people of a tartana, for the crew coming aboard in the morning and for the walkers who come back to the quay.
- The child now stands beside the man at first (before, he stood inside him). Beaches and boat ramps are as before.
- Times are in `data/berthing.json` under `fade`. The old way: start word `--sharpstep`.
- Falls short: the fade is made of dots, which show from very close; from his usual height (100 to 150 m) the people are so small that it is hardly to be seen at all.
- Where a house has two tartanas and the second is home 9 s before the first, its people fade away and nobody appears ashore for about 1.5 s (as before, when they were simply gone).

## v1.436 · A boat ramp like your picture, and new bollards
**A boat ramp like his picture, and new bollards (Y6)**

- The boat ramp is built of real stones now: uneven little paving stones, no two alike, between two rows of big worn blocks with
  chipped corners. Every ramp gets its own stones from the place it stands on, so two ramps are never twins and one looks the same after a load.
- Two old timbers with iron straps run down it. The boat's bottom slides on them; its keel hangs free in the groove that keels have worn between them.
- The lower part is wet and dark, with an olive film and green weed further down, about as high as the sea washes. The sea washing over it is clearer, so the stones show through.
- On the landing: a stone bollard and an iron ring at each side, and a coil of rope. The hand winch is a wooden trestle now, with a drum of rope and a crank at each end; the man turns the one on his side, as before.
- All stone bollards of the island (on quays too) are worn stone mushrooms on a square foot, some with rope about the waist. The rope tossed from a boat lies round the new waist.
- Nothing about how it works has changed: size, slope, price, where a ramp may stand, where the boat lies and where people walk.
- Switch: Test tools, "New boat ramp and bollards" (on). Old look from the start: `--oldramp`.
- Numbers: `data/boat_ramp.json` (and `new_stone` in `data/toss.json`). Drawing: `scripts/boat_ramp.gd`, `shaders/boat_ramp.gdshader`. His pictures: `docs/mockups/boat-ramp/`.
- Checks: `tests/boat_ramp_test.gd`; pictures and timing in a saved town: `tests/qa/boat_ramp.gd`.
- Also mended (Y11): a boat drawn up a ramp or a beach had sea water in its stern, because the sea was told only how the waves tip a boat, not how the slope does. `Sea.lies()` hands on the real tilt.
- Falls short: at dusk the ramp is darker than the old one; where a quay's edge runs aslant behind a ramp a short piece has no edge stones (as before); from 100 m and more it looks as before. Not timed on his graphics card.

## v1.435 · Dry boats, and the coin's sums on hover
**No water inside a moving boat (Y11).** Adam's picture showed a sailing gozzo with foam and pale water in it. The rowed gozzi had it too.
- Why: since v1.427 the small boats leave a strip of foam behind them. The strip begins at the bow and lies a little nearer the eye than the sea; a gozzo's floor
  lies lower than the water outside, so the strip was drawn inside the boat. The sea itself was kept out all along.
- Now the foam is left out wherever the hull is, by the same sum the sea uses, leaning and pitching with the boat (`aboard()` in `shaders/wake.gdshader`).
- Also gone: a pale bar across the foam just behind the stern, on every moving boat (the strip lay double there).
- `tests/qa/boat_dry.gd` looks down into boats under way, before and now (`--who=sail_gozzo`, `crew` or `sailing`). No switch: it was a fault.

**Hovering the coin shows the sums (Y12).** Point at the coin in the top bar: under yesterday's change it lists what came in and what went out:
rent from the families, running the buildings, running the town (lanes, wells, the watch), the trading ship, your boats, building, and so on.
- The lines add up to the change shown. A line with nothing in it is left out.
- If the purse was empty and not all the upkeep could be paid, buildings and town are one line, as nobody can say which was paid.
- Nothing else about coin has changed: not the rents, not the words on the bar. Words: `data/ui.json` -> `coin_by`. Rules: `TownBar.sums()`.

## v1.434 · Water stops in a pause
**Water that stops in a pause (Y7).** Press pause with water in view, best at a boat ramp or a beach: the swell, ripples, foam,
the net of light on the sea floor, the waves on beaches and rocks and the sea on a ramp all come to rest, and the boats lie quite still.
- It slows down over the first 0.4 seconds of a pause and gathers way again over the first 0.4 seconds after it, so nothing jumps.
- You can still move the camera in a pause. At 5x and 10x the water keeps its normal pace, as before.
- There is no switch. `data/water.json` -> `rolling` -> `pause` -> `eases` is how long it takes to stop (0 = at once).
- Falls short: the clouds' shadows still drift over the still water (the most noticeable), and smoke, grass, plants and the flicker of lamps
  in windows go on in a pause, as before.
- How: the sea has one clock (`Sea.tick()` in `scripts/sea.gd`) and everything that is water goes by it. Before, foam, ripples and ramps went
  by Godot's own time, which cannot be stopped and started again every hour (the foam then jumped once; that is gone too).
- Checks: `tests/sea_pause_test.gd` (rules); `tests/qa/sea_pause.gd` counts the dots of water that change in a pause.

## v1.433 · Dark gaps at the edge of the paving are closed
**Dark gaps at the edge of the paving are closed (Y3).** In v1.432 one could look through between the outermost stones of a lane into a black gap, where the ground lies lower right beside the paving (at the west side of Porto Vecchio, for one). Now the sand is measured at the stones as well as further out, and it ends inside the ground. The look is the same otherwise.
Numbers: `edge` in `data/soft_foot.json` (`gap`, `over`, `dip`). Code: `scripts/sand_edge.gd`. Picture: `docs/progress/plots-checks-cliffs/y3-gaps-closed.jpg`.

## v1.432 · The houses' foot, softer and uneven, with sand between the outer stones
**The houses' foot, softer and uneven, with sand between the outer stones (Y3).** Where a painted wall meets the ground there is no thin dark line any more. It was made by two layers of dirt that lay over each other by a finger's breadth; now each stops where the other begins.
The damp at the foot of the wall climbs unevenly: a hand high at most places, knee-high at some, hardly at all at others. It is olive and brown, darkest at the ground, and fades out upwards without an edge.
Weeds stand along the wall in small tufts, more of them in poor lanes, none before doors. Loose stones lie in small groups.
Where the paving of a lane, or the paving before a house, ends at open ground, there is no ruler's line any more: sand lies in the joints, then over the low stones, and the last stones lie singly in the ground. The sand is the trodden ground itself, with its colour and grain. Where the paving stands a hand over the ground, the sand makes a small bank down to it. Lanes with a row of edging stones keep it. Piazzas, quays and steps stay clean.
Numbers: `data/soft_foot.json` (`edge`: the sand; `wall`: the damp; `plants`, `chips`). Switch: Test tools "Soft foot at plastered houses", or the start word `--oldfoot`.
Code: `scripts/sand_edge.gd`, `scripts/soft_foot.gd`, `shaders/paving.gdshader`, `shaders/soft_foot.gdshader`. Tests: `tests/sand_edge_test.gd`, `tests/soft_foot_test.gd`. Pictures: `tests/qa/paving_edge.gd`.

## v1.431 · The game no longer closes by itself when lanes or piers change
**The game no longer closes by itself when lanes, piers or buildings change.** The fault came in with v1.394. When the walking map changes, all processors of the computer work out the ways side by side. One of their questions (how steep is the way from a door to the lane?) wrote every height down in one shared list, and two that write at the same moment break the game's memory. It was rare: nothing for dozens of long runs, then every time at the same day as soon as that list had to grow at the wrong moment.
Now these questions work the height out and write nothing. The answers are the same: the scripted game gives the same town, coin and goods to the last number.
Code: `height_afresh()` in `scripts/field/field_base.gd`, `scripts/foot_ways.gd`. Test: the last part of `tests/foot_ways_test.gd` fails if one of these questions ever writes again. What was measured: `claude/engine-facts.md`.

## v1.430 · A sea floor with depth
### The sea floor, with more depth (Y4)

You said the floor at Cala was good but not great, and could not say what was missing. We think it was depth: the deep stones were as sharp and dark as the shallow ones, so the water looked like a thin sheet of tinted glass.

- **The farther down, the softer.** Stones at the beach stay crisp. From about 3 m on they get softer, bluer and paler, and at 8 m a bed of stones is only a blue shadow. When you look low across the water you look through more of it, so they fade sooner.
- **The two dark clumps are opened up.** They lie in the same places, with sand between the stones, single stones and thin weed at their edges. The sandy way in for the boats is as it was. The beds along the other islands are broken up by sand in the same way.
- **The net of sunlight** has two sizes, each with its own pace and direction, and it comes in patches that wander with the wind. It is strongest in about 1 to 3 m of water, gone at 8 m, and gone far from the eye and at a low look.
- **At a low look** there is a touch more sky on the water, and the floor gives way under it.
- Looks only: depths, berths and boats' ways are as they were.
- To compare: Test tools, "Sea: a floor with depth". Off is the floor of v1.424. Start word: `--flatfloor`.
- Best seen at Cala del Ceppo around noon, from 40 to 100 m up. The numbers are in `data/sea_beds.json` under `depth` and `cala_deep`; the floor's pictures come from `python3 tools/sea/cala_beds.py --deep`.
- Speed in the cloud, old and new taking turns: no difference at most places, 2.6 % at the most (Cala's beach from 40 m).

## v1.429 · A good berth saves time
**How long a boat takes to berth (Y2).** A fishing boat's fish is no longer ashore the moment the boat arrives. It has to berth first, and where it does so matters:
- at a **pier** or a **dock**: at once, as before;
- at a **quay**: 9.5 seconds (the man tosses his rope on to the bollard and makes fast; without a bollard in reach they tidy up and step out);
- on a **slipway**: 16 seconds; on a **beach**: 20 seconds, steep or gentle.

These are seconds at the normal speed, counted from the bow touching or the boat gliding in. It is a rule of the town, not only a picture: the fish lands that much later at every game speed, also where nobody looks. On a
steep beach the two get their breath back between the heaves; on a very gentle one the boat runs up a little farther before it stops, so that they need fewer. In the morning nothing has changed.
The tips of Dock, Pier, Quay and Slipway in the Build menu, and of Fishing among the trades, say how long it takes.
A house with several boats lands its fish when the last of them has berthed. Boats at a buoy are as before: rowing the catch ashore already takes them longer than a beach.
Numbers: `data/berthing.json`, `data/beach_haul.json` ("fits"); rules: `scripts/berthing.gd`; checks: `tests/berthing_test.gd`, `tests/qa/berthing.gd`.

## v1.428 · Wind on the open sea
Wind on the open sea, and a camera that stays above it (Y5)
- From high up the open sea looked like soft cloth. Now the wind lies on it in large patches that drift slowly with it. Where it blows there are small sharp waves, white caps in groups and short streaks of sun along the crests.
  Between the patches the water is calmer, darker and smoother.
- The round white dots of sunlight ("confetti") are gone. The streaks sit on the tops of the small waves and move with them. They are thickest towards the sun.
- The waves are no higher than before and run the same way: boats ride them as they did.
- The camera no longer goes under the water when you zoom all the way in over the sea. It stays at least 1.6 m above the highest crest and does not bob. Zooming at sea now goes towards the water, not towards the sea floor.
- To compare: Test tools, "Sea: wind on the open water", or start with --oldopen. The camera has no switch, as that was a fault.
- For developers: numbers in data/water.json under "open", shader part shaders/open_sea.gdshaderinc, picture of the small waves made by tools/sea/wind_waves.py, tests open_sea_test and sea_camera_test.

## v1.427 · A living shore
**Sea, third part: a living shore (V14).** Near land the swell now comes in as single waves, one every 6.8 seconds.
- They turn to face the beach, because they run slower in shallow water. You see them as lines: lighter on top, darker before.
- They break in some stretches and not in others, and leave lace behind that wears away.
- On sand a thin sheet of water runs up one to three metres with a white edge, draws back and leaves the sand dark. On rock the wet band climbs with each wave. The wash on boat ramps keeps the same time.
- The water is calmer in coves and behind headlands, and behind breakwalls and quays you build (it reaches up to about 60 metres behind them, and also counts a half-built one as far as it stands).
- Small boats leave a wake too now, rowed or under sail: the same strip of foam as the big ones, smaller.
- Looks only: boats, depths, berths and where you can build are as before.
- Test tools: "Sea: waves run up the shore". Start word for the old shore: `--oldshore`.
- Numbers, each with a line in plain words: `data/water.json` -> `live`; the small boats' wake: `data/big_boats.json` -> `wake.kinds.gozzo`.
- When each wave arrives, and how much of the swell gets in, is worked out once per island by `tools/sea/shore_waves.py`. Run it again after changing the first wave in `rolling`; `tests/shore_waves_test.gd` says so if you forget.

## v1.426 · Boats lie quiet at a berth
- Boats that are tied up at a quay, pier, dock or buoy no longer rock as if they were out at sea. They still go gently up and down with the water, and lean
  by about one degree where it was up to seven or more. At sea they ride the waves as before.
- A boat settles in about four seconds as it ties up, and begins to rock again as it casts off, without a jump.
- The leudo's plank, the men on it and the load on the rope move with the boat, so they are quieter too.
- Numbers: `data/water.json`, block `bob`, `berth`: how much it goes up and down, how much it leans, how slowly, and how long it takes to settle.
- What falls short: a tied-up boat is equally quiet everywhere. Water that is calmer behind a breakwall comes with the living shore.

## v1.425 · A rope tossed on to a bollard
- A fishing gozzo that has its berth at a stone quay now comes in slowly, and its man ties it up himself. A few metres off he leaves the oars, steps to the
  bow and takes up a coil of rope with a loop in its end. He swings it twice and tosses it over the nearest bollard. The loop drops over the stone, he pulls
  the boat in hand over hand and makes the rope fast. The boat then lies on that very rope, with a real loop round the stone. The child stays in its seat.
- How to see it: lay a stone quay with a fishing house near it, about 4 metres out over the water (nearer in it is too shallow for a berth) and long enough,
  as tartane and leudi choose their berths first. Watch at the normal speed when the boat comes home. At the faster speeds it is simply tied up.
- The boat is home at the same second as before. Boats at docks, on beaches and on buoys are as before.
- Test tools has a switch "Rope tossed to the bollard" (on). Starting the game with `--notoss` leaves it out. Numbers: `data/toss.json`.
- What falls short: this is a first version for one kind of boat. Nothing is tossed in the morning: the rope simply goes when the boat leaves.

## v1.424 · Cloud shadows
- By day, large soft shadows of clouds drift over the islands and the sea. One shadow lies over everything at once: hills, terraces, roofs, trees, boats
  and water all go a little darker together (about a sixth), and brighten again as it passes.
- They drift the way the wind blows, the same wind that fills the sails, at about 5 metres a second. At 5x and 10x speed they do not hurry.
- The patches are 100 to 400 metres across and slowly change shape. About a quarter to a third of the map lies in shade; some minutes are clearer, some cloudier.
- They fade in after sunrise and are gone before sunset. There are none at night.
- The clouds in the sky now move the way the wind blows, too.
- The lines, arrows, numbers and badges of the game are never darkened.
- Test tools has a switch "Cloud shadows" (on). Starting the game with `--noclouds` leaves them out.
- For whoever tunes it: strength, size, speed and softness are in `data/look.json` under `v5`, each with a plain word on what it does. The picture the
  patches are cut from is made by `tools/clouds/make_cloud_shadow.py`.
- Seen best while you watch for half a minute, low along the waterfront or from 150 to 250 m. They are gentle: in a still picture you hardly notice them. From 150 m one patch is about as large as the picture, so the whole view just goes a little darker and brighter again.
- Rules and numbers: `scripts/cloud_shadows.gd`; drawing: `shaders/cloud_shadow.gdshader`, one sheet over the finished picture. Check: `tests/cloud_shadows_test.gd` (62 checks).
- **Speed in the cloud:** within 1% at 150 m and low by the water, by night nothing. On your card one to two per cent is a guess: it belongs to the speed check at the end.
- **Checked:** 130 rule tests, 12 stories, the scripted game day for day as before, the picture check on the late save, a clean new game.
- **Pictures:** `docs/progress/plots-checks-cliffs/v5-cloud-shadows.jpg`, `V5-clouds.mp4`.
- **Falls short:** very gentle (the number to raise is `dark` in `data/look.json`, `v5`); shade under a cloud gets darker too, which it hardly does in nature; the depth picture it needs could not be tried on a real graphics card: if tall house fronts stay bright under a cloud on yours, say so.

## v1.423 · A stony sea floor along every shore
**The sea: a floor for the other shores (V13, second part).** Dark beds of stone and weed, with plain sand between, now lie along the shores of all four islands, not only at Cala del Ceppo.
- Seen best off Palmaria, Gorgona and in Giannutri's bay. From 100 m up the difference is small in places; on Capraia outside Cala there is hardly any to see, because the shore drops away so fast.
- In front of every beach where a gozzo can land there is plain sand, and a lane of sand leads out to deep water. No stone comes nearer than 1.2 m to the surface. Cala keeps the floor it had. Looks only: depths, berths and building are unchanged.
- Test tools: "Sea: floors of all islands" switches the beds off (start word `--oldisles`); they are off too while "Sea floor at Cala: dark beds" is off. Numbers: `godot/data/sea_beds.json` (`isles`); `tools/sea/isle_beds.py` paints them again in seconds.
- Falls short: the beds are fainter and plainer than Cala's; some read as single dark blotches (Gorgona), as a dark ring along the shore (Palmaria's west); under steep cliffs there are none.

## v1.422 · A calmer sea with foam like lace
**The sea: calmer waves and foam like lace, and a floor for every shore (V13).** The open sea is calmer: about 1.2 m from dip to crest on an ordinary day instead of about 2 m. Boats still bob, about two thirds as much.
- From above the swell can be read now: broad dark, bluer dips and lighter tops that come and go in patches.
- Foam at the shore is a broken web with water in its holes, in patches, over milky water, no longer a solid white crust. It runs further up and down, also in coves.
- Round rocks, piers and walls the foam comes up with the wave, spreads and opens; it no longer appears all at once.
- Test tools: "Sea: calmer waves, lace foam" switches back to the waves and foam of before (start word `--oldwaves`). It is off too while "Sea: repairs" is off.
- The old wave height is one number away: `lace.height` in `godot/data/water.json` (1 = before). All other numbers stand beside it.
- The waves keep their direction and length, so the wind and the sails do too. Depths, berths and building are as they were.
- Dark beds of stone and weed now lie along every shore, on all four islands, not only at Cala: Giannutri's bays, Palmaria, Gorgona and the rest of Capraia. In front of every beach where a gozzo can land there is plain sand, and a lane of sand leads out to deep water. Where the floor falls away steeply the beds melt into the blue. Cala del Ceppo keeps the floor it had. No stone comes nearer than 1.2 m to the surface.
- Test tools: "Sea: floors of all islands" switches these beds off (start word `--oldisles`); they are off too while "Sea floor at Cala: dark beds" is off. The numbers are in `godot/data/sea_beds.json` (`isles`); `tools/sea/isle_beds.py` paints them again in 10 seconds.
- **Not in it yet:** boulders and weed on the sea floors of the other islands (the second part of V13).
- **Checked:** all 128 rule tests, the 12 stories, the scripted game day for day as before, the picture check on the late save. Pictures: `docs/progress/plots-checks-cliffs/v13-waves-foam.jpg`,
  film `V13-waves.mp4` (before and now side by side).

## v1.421 · Two small repairs: the net and the pulling up
(Two small faults left over from chunks H2 and P2 of `claude/plots-checks-and-cliffs-plan.md`.)

- **A throw when the game is made faster in the middle of it.** The man went on hauling at his own calm pace while the day ran on, so his boat came home late and he was aboard and
  ashore at once. Now he works as much faster as the day runs (`data/net.json` `flat_out`), and the boat is home at its hour.
- **The child at the fast speed.** While the gozzo goes up the beach in one long pull, the child walks back to the stern over two heaves instead of being there from one picture to the next.
- **Checked:** four mornings of the late save with the speed changed in the middle, 0 faults (1,871 before); two whole days at the fast speed, beach and ramp, 0 faults; all rule tests, the
  stories, the scripted game day for day as before.

## v1.420 · They pull the gozzo up the beach
(Chunk P2 of `claude/plots-checks-and-cliffs-plan.md`.)

A fishing boat that lives on a beach or on a boat ramp no longer glides up by itself.
- Coming home it runs up bow first. The man and the child get up while it still comes in, climb out on opposite sides into shallow water, the man takes the rope at the bow and
  pulls, the child pushes. The boat moves only while they heave: 7 to 10 heaves on a beach. On a gentle beach the child walks back to the stern as soon as it stands shallow.
- On a boat ramp there is a hand winch, in the place of the old capstan. The man takes the rope at the bow, walks up to the winch and winds the boat up, one turn of the crank for each heave; the child keeps
  hold of the boat. The rope goes slack when the boat lies there. In the morning both push, and the rope runs out from the drum.
- Then he lifts the crate out of the boat and they walk off with it from where they stood; on a ramp they go round the bow, past the winch. In the morning the two walk down from the door of their house, each takes his side of the boat, they push it down, climb in, and he backs off with the oars before they turn.
- Four round logs lie on the beach and roll along under the keel.
- It takes about 16 seconds at normal speed on a steep beach or on a ramp, and 20 on a gentle beach. At the faster speeds it is one long pull. On pause it stands still.
- Where a boat goes and where its fish comes ashore is the same as before. A rock that its hull would cross as it turns is not drawn while a boat lives at that place (7 rocks at 6 of 133 places in the late save). Boats also round the bends of their course instead of turning on the spot.
- The catch, and the second it lands, are the same as before. The boat leaves or fishes a little less long to make room.
- Test tools: "Pull the boats up", on by default. Start word for the old glide: `--nohaul`.
- Rules: `scripts/beach_haul.gd`; drawing: `scripts/beach_haul_show.gd`, `scripts/ramp_winch.gd`, `shaders/haul_man.gdshader`; numbers: `data/beach_haul.json`; the movement: `kit/props/gozzo/haul.res`,
  made by `tools/kit/props/gozzo_new/haul/` and `tools/bake_haul.gd` (make it again when the length of a heave, or the seconds before and after the heaves, change).
- Checks: `tests/beach_haul_test.gd`, `tests/qa/haul_day.gd` (a whole day of a saved town; `--qaramp` builds a ramp), `haul_rocks.gd`, `haul_switch.gd`, films `tests/qa/haul_town.gd`, `tests/qa/haul_bench.gd`.
- **Put in as it stands because Adam asked for it** (26 Dec); no judge has looked at the third try (the walk down in the morning, the child out of the man's way on a ramp, backing off with the oars).
- **Falls short:** 16 to 20 seconds where the plan said 10 to 15 (asked); at the fast speed the child changes from the bow to the stern in one step; at 10 beach places near one pier on Giannutri
  the hull swings over the pier's edge as it turns; sea water shows in the stern of a boat on a ramp (older); from 130 m it is a small boat with two dots.
- **Speed in the cloud:** a frame the same, a whole redraw +1.4%, 44 MB more for pictures (measured on the second try).
- **Pictures:** `docs/progress/plots-checks-cliffs/p2-haul.jpg`, `P2-haul.mp4`.

## v1.419 · The leudo unloads with its own mast
(Chunk T3 of `claude/plots-checks-and-cliffs-plan.md`: the leudo's hoist and the crews; the tartana's net came out as v1.415.)

- Where to look: come close to a leudo tied up at a pier, a quay or the dock's end. A sea route sails with a leudo only between two towns whose piers reach 3.5 m of water, and at both of these piers it uses the hoist. The late game as it is saved has no such route: draw a long pier in each of two towns and give a route a leudo.
- What you see: a rope from the leaning mast lifts one board of goods at a time, swings it over the side and sets it down. One man hauls, one hooks on, and one stands ashore and steers the load with a line. He crosses on a plank. From your usual height (150 m) you can hardly tell.
- The rope, the load, the plank and the men on deck move with the boat as the sea rocks it: the hook hangs straight down from the leaning mast, and the load leans with the deck until it is lifted off.
- By night nobody is on deck. At six in the morning the men come up from below, through the little cabin of the leudo or the hatch of the tartana, and the day's goods go aboard lift by lift. It is still almost dark then, so the men are hard to see at first; from about 7 on you see them well. When a boat comes home after dark they go below the same way.
- The loads stand on the closed hatch and are lifted from there; the hatch does not open. That was Claude's pick: you see the real load.
- The trading ship does the same when it lies at the end of the dock. With a dockhouse there it stays further out and nothing is lifted, because there is no deck in front of a dockhouse to put the goods on.
- Leudi and the trading ship have three men, tartane two. At 5x speed there are fewer lifts, at 10x none. The hours, the loads and the coin have not changed.
- Switch it off: Test tools, button "Leudo's hoist, crews", or start with --nohoist. Numbers: data/hoist.json.
- If a pier is too short for the plank beside the boat, there is no hoist at that pier. What was set down on a pier stays there as long as you look at it.
- What falls short: small from high up; the pier man's line crosses the rope of the pier's rail; at 10x the men still appear and vanish in the morning and evening; a tartana still draws a single tile or pot where it carries those.
- **Put in as it stands because Adam asked for it** (26 Dec); the last judge has not looked after the hoist's rope, load and men were made to move with the rocking boat.
- **Speed in the cloud** (before that last mend): close to two leudi at work 14% dearer with one of them filling the picture, elsewhere under 3%.
- **Checked:** 126 rule tests, 12 stories, the scripted game day for day as before, the picture check on the late save, a clean new game, one day counted picture by picture.
- **Pictures:** `docs/progress/plots-checks-cliffs/t3-leudo-hoist.jpg`, `t3-leudo-hoist.mp4`.

## v1.418 · The sea floor at Cala
(Chunk V12b of `claude/plots-checks-and-cliffs-plan.md`.)

**The sea floor at Cala: dark beds, a net of light, depth (V12b).** Under the clear water at Cala del Ceppo now lie large dark beds of stone and weed, with a winding lane of pale sand between them that leads from the landing beach to the open sea. Look at it from 60 to 150 m around midday.
- Sunlight moves over the sand as a net of soft, rounded cells, five or six to a gozzo's length. The lines part, meet and wander; they do not slide along as one sheet. The other bays have the same net, weaker.
- A few big boulders stand by themselves, with yellowish tops.
- The stones have a sunny and a dark side, and shadows that follow the sun through the day. The deeper they lie, the bluer and fainter they get.
- The sand is darker and turquoise instead of yellow, and a boat's shadow lies on the floor, away from its hull.
- The way in for the gozzi stays plain sand, and every new stone lies at least 1.2 m under the water. Depths, berths and where you can build are as they were.
- Test tools: "Sea floor at Cala: dark beds" switches back to the floor of before (start word `--oldfloor`). With "Sea: repairs" off, the old floor comes back too.
- Seen low along the shore the whole sea has a little more of the sky's blue in it (`mend.sky` in `data/water.json`), which stays with the switch off.
- The numbers are in `godot/data/sea_beds.json`; the pictures are painted by `tools/sea/cala_beds.py` and `tools/sea/caustics.py`.
- Falls short: the beds read as two dark clumps more than as a winding lane, the big single boulders are hard to pick out from 100 m, the net is very fine from that height, and late in the afternoon the low view along the shore is dark and flat.
- **Put in as it stands because Adam asked for it** (26 Dec); no judge has looked at it.
- **Speed in the cloud, old and new taking turns three times:** the same within 1%, at Cala, over open sea and over the harbour.
- **Pictures:** `docs/progress/plots-checks-cliffs/v12b-target-old-new.jpg`, `v12b-net-moments.jpg`, `v12b-other-bays.jpg`.

## v1.417 · Painted houses sit in the ground
(Chunk V10 of `claude/plots-checks-and-cliffs-plan.md`.)

- Painted walls used to end in a clean, sharp edge on the ground. Now they sit in it, after Adam's picture (`docs/mockups/house-foot/`).
- Seen first, close up: earth and fine gravel in the yards behind houses, in place of the flat sand, with a weed in the corners and small stones by the walls.
- On a lane: a low, uneven, greenish stain of damp on the wall, brown soil in the joints beside it, a little grass here and there.
- On a slope, where the honey-stone base meets open ground: darker soil, a few loose flat stones, pale tufts.
- From high up (100 m and more) there is hardly any difference. Nothing is laid on a quay.
- To switch it off: Test tools, "Soft foot at plastered houses" (or start with `--oldfoot`). The numbers are in `godot/data/soft_foot.json`.
- Falls short of his picture: far fewer loose stones at the slope's corner; fewer and fainter pebbles and weeds in the yard; the grass in lanes is
  hard to see; the yard's far wall is much darker at its foot than his (the game's own corner shade), and the stone foot on lanes in sun paler.
- **Put in as it stands because Adam asked for it** (26 Dec: "put into game. I'll try ... and provide feedback"); the last judge had not finished.
- **Speed in the cloud:** a frame in a lane +0.4%, low over the town +1.4%, from 100 m +1.1%; a whole redraw from nothing +4.6%, one changed house quicker than before.
- **Checked:** 124 rule tests, 12 stories, the scripted game day for day as before, the picture check on the late save, a clean new game.
- **Pictures:** `docs/progress/plots-checks-cliffs/v10-house-foot-target.jpg` (beside his picture), `v10-house-foot.jpg`.

## v1.416 · The town's shadows for less work
(Chunk V4 of `claude/plots-checks-and-cliffs-plan.md`, second round: the same shadows for less work.)

- **The same picture, less work.** V4 gave the whole town its shadows from 100 to 150 m; this makes them cheaper. From 44 m up each wall, roof, chimney and
  larger prop throws its shadow with one plain unseen shape, instead of one for every window and colour. From over 160 m small loose props throw none.
- **Drawings needed for the shadows:** from 47 to 58 m a quarter to 40% fewer than before V4 (at 58 m in the morning 3,023 instead of 4,295); at 100 m 640 instead of 2,238.
- **A new thing to see:** low along the waterfront the shadows now reach 240 m, so the hillside behind the town has some too.
- **Speed in the cloud, old against new taking turns:** 50 m +2%, 58 m +5%, 70 m 4% quicker, 100 m the same; late in the day 20 to 30% quicker at 70 to 100 m.
  In the morning 150 m is 5 to 10% and 250 m about 11% dearer: the old way drew hardly any shadows there. Only Adam's PC can say what it costs him.
- **Late in the day** the hill's own shadow lies over the town from high up too (since v1.410): the orange roofs of half past five are dusky from 100 to 150 m. A question for Adam.
- **Switch:** Test tools, "Sun shadows follow the zoom"; `--oldshadows`. Numbers: `data/sun_shadows.json`. Code: `scripts/sun_reach.gd`.
- **Checked:** 123 rule tests, 12 stories, the scripted game day for day as before, the picture check on the late save.
- **Pictures:** `docs/progress/plots-checks-cliffs/v4-from-150m.jpg`, `v4-zoom.jpg`, `v4-close-low-night.jpg`, `v4-zoom.mp4`.

## v1.415 · The tartana works a net from two poles
(Chunk T3 of `claude/plots-checks-and-cliffs-plan.md`, first half: the net. The cargo hoist follows.)

- At its fishing place a tartana now lies side-on to the wind and works a big net, about a minute at normal speed. It comes round in a curve under sail, the two men walk to the rail and put the net over the side, and a poled line of floats shows where it is.
- Then they haul it in hand over hand. The bag comes up last, dripping, with the silver fish in it. Each man takes one side of its neck, they heave it over the rail and hold it over the deck behind the hatch while the fish run out. The fish jump, tire, and go into the crates.
- Two men and two children are aboard, the same people who carry the catch ashore. The catch, the hours and the coin did not change.
- Come close to see it (10 to 25 metres). From 40 metres the poles and the round row of pale floats are small and faint; from your usual height you see only the boat lying still, side-on.
- If you make the game faster while the net is out, a piece of the work is left out, so that the boat is still home at its hour.
- A tartana with too little time or no room fishes without the net (one of the three in the late save). One that has rocks beside its place turns there on the spot before the net goes over.
- To switch off: Test tools, "Tartana's net" (on by default), or start with --notarnet. Numbers: data/tar_net.json.
- **Checked** on v1.414: 123 rule tests, 12 stories, the scripted game day for day as before, a whole fishing day without a fault. In the cloud the net costs about 0.2 ms a frame.
- **Pictures:** `docs/progress/plots-checks-cliffs/t3-tartana-net.jpg`, film `T3-tartana-net.mp4`.

## v1.414 · Ramps: a shorter walk at a lane's far end
(Chunk R2 of `claude/plots-checks-and-cliffs-plan.md`; the last judge passed it, these are its small points.)

- **Shorter walks:** where a lane from a ramp's foot runs right round the piazza and ends beside it on the other side, people step across there
  again instead of walking all the way back to the ramp (81 to 93 m before, about 9.5 m now). Only near the ramp do they always take the ramp.
- **A truer message:** when you raise a piazza and its ramp no longer fits, the game now says "The piazza has changed, and the ramp no longer fits
  just where it was, so its steps are back. There is room for another ramp: click them again." It used to say the wall had moved.
- **Numbers:** `led_near` in `data/ramps.json`.
- **Checked:** 122 rule tests, 12 stories, the scripted game day for day as before, the ramps' own two played tests (159 and 184 checks).
- **Still so:** at one narrow corner a few kerb stones at a ramp's foot lie half sunk, seen from close by; at one of 86 places people still hop 0.4 m off the piazza beside the ramp.

## v1.413 · Sea, first part: repairs
(Chunk V12 of `claude/plots-checks-and-cliffs-plan.md`.)

**The sea, first part: repairs** (V12, asked for by Adam on 25 December 2026; on by default)

- What you see first: the cream flecks and the blown-out white patches are gone. In their place are small round glints, most faint and a few dazzling, gold in the evening, pale and few at night.
- Glints show only where the sun or moon really falls, not in the shade of a house, pier or boat.
- The sand under shallow water is darker and less yellow, so Porto Vecchio and the small islands' bays look less milky. Cala's own sand is the next part (V12b).
- The smooth dark patches on the sea floor round Giannutri and Palmaria are now broken rock with sand between it.
- Mirrored clouds are soft now and no longer lie on the water as grey smears; low along the waterfront the sea is an even blue, morning to evening, with less sky in it than before. Cala's colours, the ripples and how boats and piers sit are as before.
- To switch it off: Test tools, "Sea: repairs", or start the game with `--oldsea`.
- What falls short: a soft-edged patch of sand can still be made out off Palmaria; at night the harbour is much darker than before; in the evening there are very few glints; the glints are all alike, like sprinkled white dots, close up; low views in the late afternoon look rather flat.
- Speed: the whole old game against the whole new one, eight turns each on two cloud machines, shows no extra cost. His PC has not been asked yet.
- Pictures: `docs/progress/plots-checks-cliffs/v12-repairs.jpg`, `v12-waterfront.jpg`, `v12-glints.jpg`, `v12-glints-moving.jpg` and `.mp4`.
- For the next one: both seas are in `shaders/water.gdshader` (`scripts/sea_mend.gd` sets `OLD_SEA`); numbers in `data/water.json`, block "mend"; test `tests/sea_mend_test.gd`; pictures `tests/qa/sea_repairs.gd` and `sea_bench.tscn`.

## v1.412 · Deleting a lane beside a ramp is safe
(Chunk R2 of `claude/plots-checks-and-cliffs-plan.md`, mended after its second judge.)

- **Deleting a lane that ends at a ramp is safe now.** In v1.405 and v1.408 it could give script errors (played from Godot with F5, the game stops at one), and now and then the ramp vanished with a false reason. Now the ramp simply stays, and the piazza's wall beside it stays with it. Played at fourteen places, with saving and loading: right every time.
- **People use the ramp.** From a lane led to a ramp's foot they walk up the ramp instead of stepping over the piazza's wall beside it.
- No mound of earth comes up through a ramp's paving any more. A place where that would happen refuses a ramp and says why.
- What falls short: at one almost level place of 42 people still step 0.29 m off the piazza's edge beside the ramp. The ramp stands out from the wall as a solid block, more so on a high piazza.
- Test: `tests/qa/ramps_lanes_away.gd`.

## v1.411 · Less painting where it cannot be seen
(Chunk V2 of `claude/plots-checks-and-cliffs-plan.md`.)

**Less painting where it cannot be seen (V2).** You should see no difference; there is nothing new to click or read.

- **What you may notice first:** one stop less when something is seen for the first time, for example when you zoom out over a town or first look at another one. Godot made its drawing programs ahead for a different edge smoothing from the one your "Picture" setting uses, so it made each of them again in the middle of a picture. In the cloud that was 155 of them at the first pictures of a late game, now none.
- **The soft dark in corners and under eaves** is as before up to 150 m, fades out from there, and is no longer worked out from about 200 m, over a hill from up to about 250 m. A low view with houses in front keeps it. From 300 m a picture took 17 % less time in the cloud; from 40 to 200 m and in a low view there was no change.
- **The first time that shade goes off** in a session, Godot also makes 40 quicker variants beside the game. Nothing waits for them, but in the cloud, which has no graphics card, that one picture took about 0.7 seconds longer.
- **The light the sky throws on the town** is worked out about once a second instead of four times, while no sky is in the picture and the sun is high (8 am to 4 pm, or deep night).
- **To compare with the old way:** start the game with the word `--allpainting` (it does not bring the double drawing programs back). Numbers are in `data/less_painting.json`.
- **Falls short:** at your usual height (100 to 150 m) it saves next to nothing in the cloud. Your PC has not been timed. A better painting order was built and is off (no proven gain). Ground, sea and paving were each tried without the holes cut in them; no gain that could be told from chance, so they stay as they were.
- Pictures: `docs/progress/plots-checks-cliffs/v2-zoom.jpg`, `v2-low.jpg` (old beside new), `v2-difference.jpg` (the difference, twenty times stronger).

## v1.410 · Sun shadows that follow the zoom
(Chunk V4 of `claude/plots-checks-and-cliffs-plan.md`.)

**Sun shadows that follow the zoom (V4).**

- **What you see:** zoomed out to 100 to 150 m, houses, trees, rocks and boats now have shadows, by sun and by moon, up to the top of the picture. Until now they ended 110 m from the camera.
- The shadows reach further as the camera goes up and shrink back as it comes down. Up to 30 m the lights keep the old settings.
- **Late in the day** (from about half past four) the hill's own shadow lies over the main town from high up too, as it already did from closer. The orange glowing roofs seen from 150 m are now dusky.
- **Switch:** Test tools, "Sun shadows follow the zoom". Start word for the old way: `--oldshadows`.
- To pay for it, from high up the game draws one shadow map instead of four, thin parts of houses (shutters, gutters, pipes) throw no shadow, and each wall throws its shadow with one plain unseen sheet.
- **Falls short:** from about 250 m the frame costs more than before (the old way drew almost no shadows from there). A nearly level view from high up keeps the four maps and saves less.
- Code: `scripts/sun_reach.gd`, numbers `data/sun_shadows.json`, test `tests/sun_reach_test.gd`; pictures and times `tests/qa/sun_shadows.gd`.
- Pictures: `docs/progress/plots-checks-cliffs/v4-from-150m.jpg`, `v4-zoom.jpg`, `v4-close-low-night.jpg`, `v4-zoom.mp4`.

## v1.409 · Windows at night: rooms inside
(Chunk V11 of `claude/plots-checks-and-cliffs-plan.md`.)

In the evening, close to a house, a lit window now shows a room behind the glass (kitchen, bedroom, parlour, dining room, nets for a fishing family, the osteria), and the room shifts as you move sideways.
It throws warm light on its own sill and sides, on the shutters and flowers beside it and, from the ground floor, on the paving in front.
The lamps come on window by window from about half past five, and families go to bed at different hours. At two in the morning only a window here and there is lit.
Some windows are never lit, fishing families are up before the sun, and a house where nobody lives stays dark. (Before, every window glowed alike all night.)
By day the panes are as dark as before.
Switch: Test tools, "Windows at night: rooms inside" (start word for the old way: `--oldwindows`). Numbers: `data/window_lights.json`.
Falls short: from far off (120 m) the town at night is darker than before, with fewer and dimmer windows.
The light round a window only shows up to about 60 m from the camera. Beside a door lamp the lamp is far brighter than the window.

## v1.408 · A finished ramp stays where it is when a lane reaches its foot
(Chunk R2 of `claude/plots-checks-and-cliffs-plan.md`, mended after its judge.)

- **A finished ramp stays just where it is.** In v1.405 a lane drawn to a ramp's foot could shift the ramp, make it jump or vanish, or add a second flight of steps beside it. Now the lane comes up to the ramp, and a second click gives back the very same steps. Tried with 28 ramps and lanes at many angles: right every time.
- **Nothing can be built or drawn over a ramp**, and the game says why. Raise or lower the piazza and the ramp follows on the same side; if its foot then lies off its lane, the game says so.
- The small deep pit between a ramp and the wall of a narrow piazza is paved over.
- What falls short: on a steep hillside the lane itself may be too steep for carts, so they go another way, and the game does not say that this is why. On a high piazza the ramp stands out from the wall as a solid block.
- Picture: `docs/progress/plots-checks-cliffs/r2-ramp-lane-and-back.jpg` (steps, ramp, a lane led to it, steps again).

## v1.407 · The sailing gozzo gets the new gozzo's hull
(Chunk T4 of `claude/plots-checks-and-cliffs-plan.md`.)

- **The sailing gozzo is the same boat as the rowing gozzo now, with a mast.** The boats that sail your trade routes, carry founders to a new town and serve outposts have the new gozzo's hull: worn paint, real planks, seats, ribs and wooden pins for the oars. The old one was a plainer boat, always white and blue.
- It has a mast that goes through the forward seat and is held there with an iron band, a long yard, a rudder hung on iron at the stern, a tiller over the after deck, and two oars laid along the sides. The sail has the shape it had; it is canvas sewn from strips now, with patches, and when the boat ties up it is rolled up along the yard as thick as it was, tied every half metre or so, and lies partly over the yard, so that you see pale cloth from every side.
- **Every boat has its own colours**, from the same list as the fishing boats: yellow, red, blue, green and white. It keeps them with the sail up, tied up and at the other end of its route.
- Goods stand on the floor boards between the seats, clear of the mast, the oars and the tiller: barrels upright, firewood in stacks across the boat.
- The ropes stay a thin line from far away instead of flickering.
- It is lighter to draw: 7,687 triangles in three parts, where the old one had about 28,000 in ten.
- Nothing about routes, loads, speed, berths or prices has changed, and the tartana is still 13.1 m long. Nobody sits in the boat yet, and the sail is simply up at sea and rolled up at a berth.
- Test tools: "New sailing gozzo" (on). Off, or `--oldsailgozzo`, gives the old boat.
- What falls short: from the usual height the boat is a few dots and its colours can hardly be told apart; crates and barrels are a little smaller than on the old boat; on a beach it stands upright with its stern clear of the ground, as before.
- Pictures: `docs/progress/plots-checks-cliffs/t4-sailing-gozzo.jpg` (before and now), `t4-side-by-side.jpg` (beside the rowing one), `t4-colours.jpg`.

## v1.406 · He throws the net
(Chunk H2 of `claude/plots-checks-and-cliffs-plan.md`. Adam saw try 5 and said "run with the net switched on - try 5 is a pass", so it is on when the game starts.)

**What it does.** The man in a fishing gozzo no longer just rests on his oars at the fishing place. He lays them in, stands up, gathers the round net in folds over his left arm, turns back and throws. The net opens into
a circle about 5 m across, lands with a ring of small splashes, sinks and leaves ripples. He waits with the line in his hand, hauls the net in hand over hand, lifts it over the side closed and dripping, and shakes the fish
into the crate, which fills with each throw. Then he throws again, or sits down and takes the oars. The boat rocks with him. The child sits low, leans out of the way and watches.
- On the late save seven boats made 13 throws in one fishing day. Neighbours never began within 3 seconds of each other.
- A boat does not leave with its net in the water. If you speed the game up in the middle of a throw, he ends it at a natural pace and the boat comes home a little later.
- **You see it at the normal speed only.** At "fast" and "fastest" a boat fishes for 14 and 7 seconds, and a throw needs about 35, so nobody begins one.
- The night anchovy boats do the same by their lamp (Claude's pick).
- It is only drawing. The catch, the landings and the coins are the same with it on and off.

**The switch.** Test tools, "Net throwing" (on). `--nonet` starts the game with it off, and then the boats rest on their oars as before. It can be pressed at any time.

Clip: `docs/progress/plots-checks-cliffs/H2-net.mp4` (close, then from 40 m, then from the usual height). Moment by moment: `h2-net-moments.jpg`. Also `h2-from-150m.jpg`, `h2-net-neighbours.jpg`, `h2-net-night.jpg`.
They were filmed before the last savings: from the usual height the splash on the ring's edge is now a little smoother for half a second, and small ripples fade sooner.

**What it costs** (late save, seven boats out and all throwing, on and off taking turns, 22 turns in three runs on the cloud's software graphics card; **not timed on the GTX 1050 Ti**)

| From | Whole frame longer by | Painting work more by (last run, 6 turns) |
|---|---|---|
| 14 m | 5.7% (3.2, 8.7 and 4.6% in the three runs) | 2.4% |
| 40 m | 2.1% | 4.0% |
| usual height, 150 m | 18.2%: every second turn about 0, the others 33 to 41% | 0.5% |

- **The usual height is over the 5% rule in the cloud, and the reason is not fully proven.** In the slow turns the graphics card's painting threads have no more to do than without the net. That is how a known fault of the cloud's
  software card looks: it runs out of room for its translated shaders and translates some again every frame. A real card does that once. If the game feels slower with boats out fishing, press "Net throwing" off and compare.
- Not drawing the drops from beyond 110 m took away one cause (345 ms a frame at that height in the cloud). At least one more is left.
- Draw calls: at most 2 more. Triangles: 5,400 more close by, 2,200 more from the usual height. Memory: about the same (490 MB; graphics card 909 MB). The processor's part: 0.17 ms a frame more.

**What was checked**
- With `--nonet` every boat, man and oar is where it was in v1.401, in every frame of a whole day, at the normal speed (7,604 frames) and at "fastest" (1,901).
- The scripted game gives the same words with the net on and off (every day's coin, goods, families and levels, and where the houses stand).
- Pause at eight moments of the throw: everything stops and goes on without a jump. Also tried in the middle of a throw: a faster speed, the switch, saving and loading, a boat taken away, a new town after an old one.
- Fishing days on the late save, in small steps: no fault at the normal speed (9,850 looks), at "fast" (3,284) and at "fastest" (2,463), nor with night boats and a ramp (9,850).
- All 112 rule tests. The net has one of its own (3,489 checks): the parts join, his hands stay within 1.2 cm of the net or line, neighbours do not throw together, no boat leaves with its net in the water.
- A new town after an old one: with the net on, 3 of the last 9 runs named one thing left over. Each time it was a stopwatch reading or a 0.4-second counter, nothing of the net. With it off there was none in 6 runs.
- Mended in this check, among others: oars and fishing time had changed with the net off too; rings stayed on the water after switching off; a late boat jumped up its beach.

**What still falls short**
- When he gathers the net the second time (about half a minute in), his right hand strokes down it with open fingers, partly beside the net.
- When he picks the net up, its top rises a hand's length towards his hands before they touch it.
- When he bends to lay it down, the net puffs up between his arms for a third of a second and then whips down.
- From the usual height you can see the circle and the ring on the water, but hardly the man.
- If you go to "fastest" in the middle of a throw, the boat is late, and its man can be seen ashore with the fish before it is home. After loading a game, whoever was throwing begins afresh.
- On the version it was joined to (v1.405): 117 rule tests, 12 stories, picture check 0 faults, clean start 0 left over, 13 throws in a fishing day without a fault, 9 with night boats, the scripted town the same.

## v1.405 · A ramp may end on open ground or a path
(Chunk R2 of `claude/plots-checks-and-cliffs-plan.md`; Adam, 25 Dec: "A ramp doesn't need a key floor at its base.")

- **A ramp may end on open ground, a lane or a path (R2).** Until now the Logistics button (key J) made a ramp of a piazza's steps only where
  they came down on a quay. Now it does so wherever they come down: on a beach, on a grassy slope, at the end of a lane.
- The ramp climbs 1 in 5 where there is room and never steeper than 1 in 4. It goes straight on where that fits, or turns along the piazza's wall,
  or at a slant towards the lane at the foot of the steps. Its foot lies on the ground as it slopes, and its walls go down to the ground.
- People use it at once. Carts use it as soon as a lane or a quay reaches its foot. Until then the game says: "The ramp is made. Carts will use it
  once a lane or path reaches its foot." Draw a lane to the foot (the lane jumps to it when you come near) and the two are joined.
- If a lane met the old steps but cannot meet the ramp, the ramp is made all the same and the game says so: "The ramp is made. Now draw the lane on
  to its foot: it does not reach it."
- A second click gives the same steps back in the same place, also when lanes have been drawn since. Raise or lower the piazza and the ramp follows.
- Where none fits, the game says what is in the way: water, a house, a door, a lane, ground too steep.
- The rule is in `scripts/ramp_ground.gd`, its numbers and words in `data/ramps.json` ("open"); test: `tests/ramps_ground_test.gd`, and played in the
  game: `tests/qa/ramps_ground.gd`.
- **What falls short:** where a lane meets the old steps at a slant, it reaches the ramp by itself in about four places in ten; else you draw it on. A tree in the ramp's way disappears. On steep ground above the sea there is often no room.
- Picture: `docs/progress/plots-checks-cliffs/r2-ramps-on-ground.jpg`.

## v1.404 · Resource icons when you zoom out
(Adam, in chat, 26 Dec: "make it so icons appear fade in to full when zoom out as far as your picture shows. fade in only start to come appear when about 200m zoomed out, regardless of what
tool selected". Made in that chat, beside the run.)

- **Zoom out and a round icon comes up at every resource spot**, whatever tool is chosen, or none. They begin at about 200 m of camera distance and are full at 430 m, and they come in smoothly
  with the wheel. Point at one for its name, as before.
- **Why they were gone:** since v1.282 (20 Dec) the clean view hid them together with the rings and signs while no building tool was chosen. Now it hides only the rings and signs, so close up
  the town is as clean as it was.
- **Four kinds had a blank disc: fish, vines, clay and olives** (21 of the 65 icons on the four islands). They have pictures now. Fish had one all along, under a name that fits no spot.
- With a tool chosen, the word signs go while the icons come (from 235 to 270 m), so the two are not read over each other. Beyond 430 m the icons get smaller with the island, down to a bit under
  half, so they do not pile up on it.
- **Map panel:** the last tick now reads "Rings and signs only while a tool is chosen", and the game remembers it for the next start.
- The discs are drawn twice as finely, with a smooth edge.
- Numbers: `data/map_layers.json`. Code: `_map_fade()` and `map_disc()` in `scripts/main.gd`, `scripts/map_layers.gd`. The three new pictures (`ui/icons/grapes.png`, `clay.png`, `olives.png`) come from
  `tools/kit/props/icons.py`. Check: `tests/map_icons_test.gd` (it also fails when a new kind of spot has no picture).
- **Speed (in the cloud, not your PC):** 0.18 ms a frame while you zoom between 200 and 430 m, nothing otherwise.
- Pictures: `docs/progress/map-icons/v1.404-zooming-out.jpg`.

## v1.403 · The big boats sail, with a wake behind them
(Chunk T2 of `claude/plots-checks-and-cliffs-plan.md`.)

- **What you see first:** a tartana or leudo leaves its berth with the sail rolled up; once clear, the yard is hoisted and the sail opens, and before the next berth it is gathered in again. About ten seconds each at normal speed.
- Tied up means rolled up and nobody aboard, for every one of them.
- When a turn takes the boat through the wind, the sail hangs slack and flaps, then fills on the other side. The ropes from the masthead to the rail on the sail's side are cast off for it, one after the other, and made fast at the mast.
- One wind for the whole game (`data/wind.json`), blowing the way the big waves run. The sail lies on the side away from it, and the boat leans a few degrees while the sail is full.
- Two men are aboard at sea: one at the tiller, one on the rope. A short wake of torn white foam follows the boat.
- Drawing only: courses, hours, loads and prices are as they were.
- **Look at:** a fishing tartana going out or coming home in the morning, a sea route with a tartana or leudo, or the trading ship.
- **Switch off:** Test tools "New big boats" (`--oldbigboats`: the boats from before T1, which do not sail) and "Wakes" (`--nowakes`: no foam). Numbers: `data/big_boats.json`, blocks `sailing` and `wake`.
- **Falls short:** close by the turn through the wind is clear; from 150 m one sees only the sail change its side. From there the rolled sail and the men are barely visible, and in the evening the wake is lost among the glitter of the sun.
- **Falls short:** at the faster speeds a sail goes up in about three seconds, and on a short trip at the fastest speed it opens only part of the way. A frame is about 5% dearer with five big boats out (measured without drawing on a cloud machine, not on your PC).
- **Seen, not mended:** as the trading ship comes in to the pier, its long bowsprit reaches over the pier's deck.
- Pictures: `docs/progress/plots-checks-cliffs/T2-sailing.mp4` (one minute, both boats leaving, turning and coming in), `t2-sails.jpg`, `t2-wake.jpg`.

## v1.402 · Real hill plants in place of the spiky clumps
(Chunk X3 of `claude/plots-checks-and-cliffs-plan.md`.)

- **The spiky clumps on the hills are gone.** Rounded green bushes, rock rose with white flowers, yellow spurge and broom, straw-coloured tufts and a pale agave here and there grow in their place;
  also mastic, myrtle, rosemary, everlasting, thyme and small weeds. The same kinds grow together. They cast shadows, stand still, and are in the same places every time a game is loaded.
- **Fewer than before:** on the late game 4,840 plants on the main island (7,491 before), 2,929 on Giannutri (4,207), 5,060 on Palmaria (7,262), 4,080 on Gorgona (5,883). None grows on a lane, in a yard or
  inside one of the boulders at the ends of terrace walls. Grass blades, stones, trees and vines are as they were.
- **Switch it off:** Test tools, "Real hill plants"; or start the game with `--oldplants`.
- **What falls short:** from your usual height they are small dark dots, and you do not see which plant is which; the broom is rare. They do not sway yet (the wind for plants, V7, is parked).
- **Speed (in the cloud, not your PC):** a frame takes 4.5% less to 2.7% more, depending on the place; finding all places anew when the town grows is about a fifth quicker than in v1.395.
- The leaves are one picture of our own, `textures/hill_leaves.webp`, drawn by `tools/textures/hill_leaves.py`. Numbers: `data/hill_plants.json`. Code: `scripts/hill_plants.gd`, `scripts/ground_cover.gd`,
  `shaders/hill_plant.gdshader`. Checks: `tests/hill_plants_test.gd`, `tests/qa/hill_plants.gd`.
- **Also mended: two small faults in v1.401's goods arrows.** The long white smear on the striped canopy beside the tavern is gone (a small white corner is left where the pergola touches it), and so is a white line three times too thick on the roof where a workshop meets its neighbour.
- Pictures: `docs/progress/plots-checks-cliffs/x3-hill-plants.jpg` (old beside new), `x3-hill-plants-close.jpg`, `x3-hill-plants-islands.jpg`.

## v1.401 · Clearer goods arrows
(Chunk X4 of `claude/plots-checks-and-cliffs-plan.md`.)

Show a good on the map (right-click fish, or the food picture, on the top bar) and look at the piazza.

- **Fish starts at the boat**, where it really lands, and no longer at the fisherman's house.
- **Trips that share a lane are one line.** Goods going both ways lie side by side; one way alone keeps to the middle. A round dot marks where a trip starts, a small head where the goods arrive, both outside the buildings.
- **The lines lie on the ground**, on stairs, piers and paving, and go up a wall as a ramp. Where a house stands in front they show through faintly. A trip between two neighbours is a short arrow.
- **The numbers no longer cover each other.** One that would is moved up. They follow the camera at once; only when two carriers pass each other do their numbers change places, in a quarter of a second or less.
- Under the words "Showing fish on the map" there is now a small key: **The carry is: easy, long, hard** (green, yellow, red, as before).
- A store house, workshop or tavern in use has one clean white line round it, in place of white patches on its roof. In a row of houses the line also runs where the house touches its neighbours.

Nothing about the trips themselves changed: the same loads, hours and amounts. To see the old look: Menu, Test tools, "Clearer goods arrows", or start the game with `--oldarrows`.

The white line goes round a simple shape of each building, kept in `godot/kit/outlines.res`. A new or changed building model works without it, but its line is then drawn round every tile and costs more. To make the shapes anew (about ten minutes): `godot --headless --path godot -s res://tools/bake_outlines.gd -- dump <folder>`, then `python3 tools/kit/outlines.py <folder>`, then the first line again with `pack` for `dump`.

What falls short: a line can only show the way people walk. In the small second town wood and fuel still go straight through a row of houses, and goods for the store above Porto Vecchio's back row go all the way round by the piazza. From very far away the numbers stand in tall stacks.

## v1.400 · Shorter freezes after a change
(Chunk V3 of `claude/plots-checks-and-cliffs-plan.md`.)

- **The short stops are much shorter.** After a change the game used to stand still while it worked out and drew all the towns again. The biggest ones are gone: finishing a lane, building a quay, a pier or a breakwater, and any building in a town with a full harbour stopped our test machine for 1.4 to 3.5 seconds; now for 0.1 to 0.2 (up to 0.4 in a very full harbour or with the clock at its fastest).
- The game knows on which island something changed and draws only that one again. Long pieces of work stop when their share of a picture is used up and go on in the next. So a new lane or quay is there within about half a second while the picture keeps moving, and a few things follow a second or two later: the boats look for their new places, and the wild plants are sown again. Bushes and trees that stand in a new lane go in the same picture as the lane appears.
- **The end of a day** no longer jerks: rent, trades, boats and the autosave are done one after the other over about a dozen pictures. A click or a key in the middle of it finishes the day first. The autosave is written to disk beside the game.
- **No rule, price or hour has changed, and the finished picture is the same.** Two small things went with it: a lane on one island no longer leaves a bush of the neighbour town standing in it, and boats keep the berths written in a save when it is loaded.
- Longest single stop in the cloud, old and new taking turns, middle of ten (thousandths of a second; 59 houses): a lane 1421 to 93, a quay 2648 to 176, a pier 2290 to 150, a breakwater 3435 to 180, a quay taken away 3582 to 185, a building placed 845 to 69, a building beside a full harbour 1572 to 108, the end of a day 201 to 44, a shape ticked 274 to 132, a piazza raised 292 to 178, a trade changed 120 to 60, a house bigger 90 to 58, a family arriving 75 to 54. Your PC will show other numbers.
- **What falls short:** the houses of a ticked shape or along a new lane are still planned in one go. In an old town whose plots were suggested along the lanes that is 0.8 s for a shape (1.2 before), 0.5 for a lane (2.0) and 0.6 for raising the piazza (1.0).
- To compare, start the game with `--wholetown`: every town is drawn whole again after each change. In `data/play.json`, "spread", `frame_ms` says how much of each picture the work may take; in `data/trees.json`, `clear_at_once` how close to a new lane a tree goes at once.
- For checking: `tests/pace_test.gd`, and in `tests/qa/`: `marks.gd` (every kind of change on every island, the harbour too, against a town drawn afresh), `coast_pieces.gd`, `freezes.gd` (the timing).

## v1.399 · A new tartana and leudo
(Chunk T1 of `claude/plots-checks-and-cliffs-plan.md`; asked for by Adam.)

**What you see.** The two bigger boats are new, and look like the same family as the new gozzo: painted planks with worn paint, wood grain, a stained waterline, rope and
iron. Hulls, deck gear and colours are the ones Adam approved on 25 December. They are as big as before.
- **Tartana** (fishing and outpost boat): slim and blue with cream, a flat grey deck, nets heaped at the back, two long poles along the side, an upright mast, tan sails.
- **Leudo** (trader): broad and white with green, red inside, a rounded pale deck, a big hatch, a mast that leans forward, pale sails.
- **The sails and ropes** are new too: canvas in panels with seams, patches and bleached places, a full belly in the wind, and tied up in a roll along the yard at a berth.
  Every rope ends on something.
- **Only real goods lie on deck.** The painted-in barrels, sacks and fish are gone. An empty boat is empty; a tartana that has caught fish shows crates of it until they are landed.
- Boats that are tied up have the sail rolled up now, outpost boats and the trading ship too. A tartana sets its sail on the way out and home. It still changes in one jump: that is the next chunk (T2).
- Also new: the half-built tartana at the boatyard, boats hauled out on rollers and props, blocks of stone as cargo, finer mooring lines (gozzi too), and the two little pictures on the buttons.

Pictures: `docs/progress/plots-checks-cliffs/t1-tartana.jpg`, `t1-leudo.jpg`, `t1-three-boats.jpg` (gozzo, tartana and leudo side by side) and `t1-beach.jpg` (hauled out, half built, loaded).

**The switch.** Test tools, "New big boats" (on). Start with `--oldbigboats` for the old ones.

**The numbers**

| | triangles before, at rest / under sail | now, at rest and under sail | things to draw, before | now |
|---|---|---|---|---|
| tartana | 31,108 / 33,634 | 9,398 | 13 | 2 (boat; yard, sails and ropes) |
| leudo | 31,220 / 33,650 | 9,943 | 11 | 2 |

Far off the game draws lighter versions by itself.

Speed, new and old boats taking turns in one run on a cloud machine without a graphics card (never Adam's PC):
- late town, 4 big boats near, from the usual height and from high up: no difference (6 turns each); 1 percent fewer things to draw, 3 percent fewer triangles;
- two boats at sea: from the usual height no difference (under 1 percent), from 40 m 4 percent longer (8 turns each), with a quarter fewer things to draw and 18 percent fewer triangles;
- late town, 40 m over the harbour: the painting itself takes the same (each of four painting threads, 2 percent apart at the most), but the whole frame took 30 percent longer. The cause is the cloud's
  make-believe graphics card: with one more kind of material in that crowded view it translates part of its programs anew in every frame. It was caught doing exactly that in 6 of 16 looks with the new rigs in view, and in none of 14
  without them. A real graphics card translates a program once, when it is first drawn, so this should not show on Adam's PC, but only his PC can prove it;
- 32 MB more video memory in the late town (963 instead of 931).

**Claude's picks, not settled by Adam**
- The sails: tan on the tartana, pale on the leudo. Adam was shown sails and ropes on 25 December; his answer is still to come.
- The big hatch of the leudo is in front of the mast, under its lean, so that goods can be lifted out of it later (T3).
- Fishing tartane keep the colours of the fishing boats' list; only the outpost boats wear the approved blue.
- A rope is never drawn thinner than about one dot, and pales with distance.

**What was checked**
- All 97 rule tests, the 12 stories, the picture check on the late save (25 changes, 0 faults), a new game after an old one (nothing left over), and the late save played in real time.
- The scripted game ends with exactly the same coin, goods, families, levels and houses as before: no rule has changed.
- Switched off and on, saved and loaded, and a saved town loaded into a new one: the same boats in the same places, with their ropes.
- A whole day of the late town: sails, loads and mooring ropes are right at sea, at a berth and after landing.

**Mended at the end**
- A glaring white ball on the sail when the sun stood right behind the viewer. The 48 views that showed it before are clean.
- The leudo's thin stripes broke up into little teeth from about 80 m. Now they run together there.

**What still falls short**
- The sail goes from set to rolled up in one jump, and nobody is aboard (T2).
- From about 80 m a few thin dark edges on deck still look a little rough.
- Very near (5 m), the top of a stone block looks slightly wavy.
- Not timed on Adam's PC.

## v1.398 · Pictures ready for the graphics card
**Pictures ready for the graphics card.** (Chunk V1 of `claude/plots-checks-and-cliffs-plan.md`.)

- **What you see first: stone that no longer breaks up into grains.** Look at the fountain on a piazza, the stone foot of the houses along the shore, or the stone edge and
  cross of the church, and move the view slowly: they used to sparkle, now they stay quiet and you see the blocks. Plaster, brick, painted wood and paving look as they did,
  and the colours of land, rock and sea are the same. The sea keeps its small ripples and white caps out to the horizon.
- **Why:** 69 pictures had no smaller copies of themselves for when they are far away. Now every picture used in the 3D scene has them.
- **The pictures take less room on the graphics card:** in a small town about 300 MB instead of about 650 MB (worked out for a card like yours, which holds 4 GB). That is room
  for the looks that come next. In the cloud, on a machine without a card, a frame takes 5 to 10% longer, because
  the processor has to unpack them; a graphics card does that by itself. Whether it is quicker on your PC shows only there.
- **The first time you open the project after this version, Godot makes about 230 pictures ready again.** That takes some minutes, once. Let it finish before you press F5.
- There is no switch: this is how the pictures are stored. If a wall or a ground looks worse to you, say which one; each picture can be left out by itself (one line in
  `godot/data/pictures.json`).
- **What falls short:** roof tiles, shutters and leaves still sparkle a little from far off, because those are shapes, not pictures; so does the far sea, as before. Pebbles
  under shallow water are a little softer from 40 m than they were (about four fifths of the fine detail), and sparkle less. The joints of rubble walls and of the piazza's
  paving are a touch darker and crisper. Pictures that hold numbers (heights, waves, foam) and the bumps of tiled roofs are not packed, because packing would show there.
- For whoever adds a picture: run `python3 tools/textures/set_imports.py`, then open the project once. `tests/pictures_test.gd` says when one was forgotten.
- Pictures, before and now: `docs/progress/plots-checks-cliffs/v1-close.jpg`, `v1-from-above.jpg`, `v1-sea.jpg`.

## v1.397 · The low step at a door faces the lane
**The low step faces the lane.** (Chunk X2 of `claude/plots-checks-and-cliffs-plan.md`; the look Adam picked from pictures.)

- A door that is only a little higher than its lane (5 to 62 cm), on whatever floor, now has one to three rows of worn honey stone that face the lane and go round both ends. The old smooth slab beside the door is gone.
- No pots stand on these steps. A door level with its lane looks as it did.
- People go up the step to the door; whoever passes goes round it. In a narrow lane the rows are shallower, so that the lane stays open.
- **To compare:** Test tools, "Low step at doors" (or start with `--oldlowstep`). Pictures: `docs/progress/plots-checks-cliffs/x2-low-step.jpg`.

## v1.396 · Outside stairs with an aged iron rail, in a mix
**Outside stairs with a rail, in a mix.** (Chunk X1 of `claude/plots-checks-and-cliffs-plan.md`; the look Adam picked from pictures.) For houses that stand higher than their lane.

- **About half** of the houses with outside stairs now have worn stone slabs on a solid stone side, with an iron rail: grey, a little rusty, on the open side and round the landing. The others keep the plain stairs. A door more than
  1.7 m up always has a rail, one under 80 cm never.
- **They keep clear** of the middle of the lane, other doors, windows, drainpipes and the neighbours' steps: they go down the other way, get a shorter landing or are made narrower where the usual stairs do not fit.
- **An extra door on an upper floor** is only made where its stairs have room; else the wall keeps its window. (Such stairs used to shut an alley.)
- **What a house was given stays** when a neighbour builds beside it, and after a save and a load.
- **Everybody who only passes**, mules and carts too, walks round the steps and not through them.
- **Where to look:** high stairs are rare in a real town, because most houses stand level with their lane. Look on steep lanes, where two lanes meet at a point, and at doors on an upper floor.
- **To compare:** Test tools, "Stairs with a rail" (or start with `--oldstairs`). Pictures: `docs/progress/plots-checks-cliffs/x1-stairs.jpg`. Numbers: `data/door_steps.json`; rules: `scripts/door_steps.gd`; drawing: `scripts/door_steps_view.gd`.
- **Falls short:** on pale stone in full sun the plain stairs hardly stand out from the wall, and from the usual height the rail is only a fine line. In a very narrow lane with high stairs on both sides somebody may still walk through a step.

## v1.395 · Logistics: steps into ramps for carts
**A Logistics button, with one tool: steps into a ramp for carts.** (Chunk R1 of `claude/plots-checks-and-cliffs-plan.md`; asked for by Adam.)

- **How:** the bottom tool bar has a new button, Logistics, with "Steps into a ramp". Point at a flight of public steps (from a quay, from a piazza down to a quay, or a stepped lane) and click:
  it becomes a stone ramp. Click the ramp to have the steps back. It costs nothing.
- **How steep:** 1 in 5 where there is room, which is what a cart takes anywhere. Where there is less room it may be as steep as 1 in 4: a cart takes that on these ramps only. Steeper than that the
  game says "No room for a ramp here" and why.
- **On a quay** a ramp may turn and run along the wall, so that it keeps off the middle of the paving. A stepped lane keeps its line and its slope and gets cross-ribs in place of the steps.
- Carts, mules and people use it at once. It is kept in a saved game.
- Numbers and words: `data/ramps.json`. Rules: `scripts/ramps.gd`; tool: `scripts/ramp_tool.gd`; stones: `scripts/ramp_stone.gd`.
- Pictures, before and now: `docs/progress/plots-checks-cliffs/r1-ramps.jpg`. Test: `tests/ramps_test.gd`.
- On a quay with a ramp, people and carts leave by its ways; nobody drops off its edge beside the ramp's head any more.
- Known and left: a small trench beside a ramp from a lane; where the steps are kept, a quay lying askew to its piazza still has an open wedge at their head.

## v1.394 · Crews step out on to the pier, and nobody wades through the sea
**Crews step out on to the pier, dock, quay or ramp their boat is tied up beside, and nobody walks through the sea.** (Chunk P1 of `claude/plots-checks-and-cliffs-plan.md`; found by Adam in a
clip of Porto Vecchio on v1.368.)

- **Piers and docks are part of the walking map** now, as lanes, piazzas, quays, ramps and breakwalls were. A crew steps out beside its own boat, walks along the planks (round the dockhouse and its
  goods, over branches and bends) to the pier's foot, and over the beach to the nearest lane, piazza or quay. They get back in at the same spot.
- **On a boat ramp** they walk up the ramp and round its building. **On a beach** they step out beside the hull and go round the houses. **From a mooring buoy** they come ashore at the water's edge
  near where they are going (the rowing ashore is not drawn).
- **Everybody else too:** water carriers, sellers, porters, shoppers, gatherers, mules and carts go round water deeper than 0.4 m, and through no railing. The way that is drawn is the way that is counted.
- A lane's low wall gets a small gap where the way from a pier's foot crosses it.
- **Counted over a whole day of the late town, by two people independently:** before, 16 people in water deeper than 0.4 m (to 1.73 m) and 71 through a railing; now none of either, the deepest foot at
  5 cm. All 2,880 trips that could be made between the boats, houses and stores of both islands were tried as well: none is deep, none crosses a rail.
- **One place is still not dry:** the late save's wood store at (102, -6) stands in the water itself (0.6 m), so its last few steps are waded. Carts no longer go there; mules and people do.
- **A new game goes a little differently from the day its first dock stands:** the crews' dry way along a dock is longer than the old straight line through the sea, so fish comes to the stalls at other
  minutes. In the scripted game that is day 28; it is not harder in general.
- Still odd: a boat at a pier may sail while its crew is still carrying (T3 will see to the crews' day), and on a beach a crew can step through the end of its own boat (P2).
- How the goods' arrows look and where they start is unchanged (X4 will do that).
- The scripted game's own check of a town's limits now counts what was used that day; it called a limit broken on a day when building had first made room.
- Numbers: `data/foot_ways.json`. Rules: `scripts/foot_ways.gd`. Test: `tests/foot_ways_test.gd`; the count: `tests/qa/dry_feet.gd`.
- Picture and clip: `docs/progress/plots-checks-cliffs/p1-from-the-boat.jpg` and `p1-from-the-boat.mp4`.

## v1.393 · Start a quay, pier or breakwall before the stone is there
**A quay, pier or breakwall can be started when the town is short of stone or wood.** (Chunk W1 of `claude/plots-checks-and-cliffs-plan.md`; asked for by Adam.)

- **How to start one:** draw it as always. When stone or wood is short the outline is amber (white: built at once; red: not allowed), and the tool says what is missing: "Needs 24 stone, Porto
  Vecchio has 5. You can start it: the rest is carried here as the town gets it." Enter, or the last click, starts it. Its coin is paid at the start and may not be short. With enough in store
  it is built at once, as before.
- **On the shore:** stakes and a rope round what is still to come, a heap of stone and a pile of logs beside it, and the part that is paid for standing. It goes up in ten steps from its land end.
- **Click it** for its card: how far it is, what was brought, what came yesterday, and if nothing came, why. "Take it away" gives back half of what was put in.
- **Who gets materials first:** houses, their upgrades, and whatever you told the town to keep in store. What it can spare after that goes to the sites, the first begun first, at most 20 stone and 20 wood
  a day for all of a town's sites together. A house you clicked "Upgrade" on while the town could not pay moves up by itself when it can: its stone was kept for it, so you need not click again.
- **Until it is finished it does nothing:** no boats, no people, no calm water behind it, nothing may start from it or within 3 m of it. The day the last load comes in it works.
- Saved and loaded with the game. The end of a day took 2.5% longer in the cloud on a day when a quay rises a step; other days cost nothing extra.
- Numbers and words: `data/harbour_site.json` (`"on": false` brings back the refusal). Rules: `scripts/harbour_site.gd`; drawing: `scripts/harbour_site_view.gd`.
- Picture: `docs/progress/plots-checks-cliffs/w1-started-short.jpg`. Tests: `tests/harbour_site_test.gd`, and by real mouse `tests/qa/harbour_sites.gd`.

## v1.392 · The game's speed on the screen: pause, 1x, 5x and 10x
**The game's speed is on the screen now: pause, 1x, 5x and 10x.** (Chunk U1 of `claude/plots-checks-and-cliffs-plan.md`; Adam, 24 Dec: "mostly clear buttons for it".)

- **Four buttons beside the clock**, on a small plate of their own under the right end of the top bar: pause, 1x, 5x and 10x. The one in use is lit. While the game is stopped
  it says "Paused" at the top. The space bar stops the game and sets it going again at the speed it had. (The clock moved down to that plate: in a big town the bar itself is
  full, and four more buttons pushed Menu and Map off the screen.)
- 1x is the normal speed as it always was; 5x takes the place of 4x. The old button "Families arrive" in the Menu is gone: it changed the speed of the whole game,
  which its name did not say.
- **The same town at every speed.** The game's rules (families arriving, builders, catches, rent day, trade) now go by the game's own clock in small equal steps. Before, some
  of them went by real seconds or by frames, so ten days at the fastest speed gave a slightly different town from ten days at 1x.
- If a computer cannot draw fast enough for the speed chosen, the clock goes slower; nothing is skipped.
([the buttons in their four states](../docs/progress/plots-checks-cliffs/u1-speed-buttons.jpg))

## v1.391 · Old switches out: ground, hills and plants (S1, group H)
- **Nothing new to see: old switches out, group H, ground, hills and plants** (chunk S1 of the plan, 11 of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- Fifteen earlier looks of the ground can no longer be brought back: painted ground and rock, the paler grass, beach without pebbles, flat or ruler-straight terrace walls, bare other islands, no trees or stick-and-blob trees, lemons that nobody walks to, islands far off drawn as an old chart, and hidden resource marks.
- 414 lines went, 88 came in.
- The even terraces stay on the valley test ground, which never had natural ones. The switches for low plants and cliff ledges stay; they were not on this list.
- The paler ground colours stay in the numbers file: today's ground still eases towards them at dusk.
- **Checked at this step:** all 102 rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went; Test tools opens and every button left in it works; none of the names that went is left. Eight pictures of ground, hills, pines and the other islands on the PC renderer are the same to the dot, but for 13 dots off by a hair.
- **This was the last of the eleven groups.** What stayed, and why, is in `docs/reports/old-switches.md`.

## v1.390 · Old switches out: people, the poorest houses and mooring (S1, group A)
- **Nothing new to see: old switches out, group A, people, poorest houses and mooring** (chunk S1 of the plan, 10 of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- Seven earlier looks can no longer be brought back: people as blocks, the first people, the first mule and cart, the poorest houses before the honey stone, their two older wall switches, and boats lying where they liked.
- 1.5 MB of models and pictures only the old looks used went too, with the tool that made them.
- 687 lines went, 116 came in.
- The older way boats lie stays on the valley test ground, which has no harbour master.
- One picture was first taken out and then put back: the valley's terrace walls still wear it.
- Found on the way: some house corners and window sides are dark in the sun, in v1.364 too. The bumps on plaster are worked out wrongly there. It was left as it is; taking three lines out of the plaster shader mends it, if Adam wants that.
- **Checked at this step:** all 102 rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went; Test tools opens and every button left in it works; none of the names that went is left.

## v1.389 · Old switches out: houses, yards, roofs and piazza stone (S1, group F)
- **Nothing new to see: old switches out, group F, houses, yards, roofs and piazza stone** (chunk S1 of the plan, 9 of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- Nineteen earlier looks of houses, yards, roofs and piazza stone can no longer be brought back: 13 buttons and their start words.
- 764 lines went, 214 came in.
- The painted roofs stay for houses far away, and the plain osteria front stays for a house with no wall towards the paving.
- "Local materials" no longer has a switch of its own. It follows "Stone origins", which stays.
- With no switch between them, two empty holders for the old drawn stone went out of the scene as well. Nothing seen hung on them.
- A second pair of eyes found two more slips, both mended: the tool that makes the stone pieces under hillside houses had lost three of its sizes, and the help text of the Lime button named a button that is gone.
- **Checked at this step:** all 102 rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went; Test tools opens and every button left in it works; none of the names that went is left.

## v1.388 · Old switches out: lanes, piazzas and where houses go (S1, group C)
- **Nothing new to see: old switches out, group C, lanes, piazzas and where houses go** (chunk S1 of the plan, 8 of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- Eighteen old rules for lanes, piazzas and where houses go can no longer be brought back. Four buttons and fourteen start words.
- Houses, lanes and piazzas are built as in v1.364: after each of 25 changes to the late town everything drawn was the same.
- 242 lines went, 85 came in.
- The round piazza itself stays: a spot where no other shape fits still gets one.
- Two of the rule tests lost a line that only looked at the old way, two lost their run of it. Four checks inside the game now look only at today's way.
- **Checked at this step:** all 102 rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went; Test tools opens and every button left in it works; none of the names that went is left.

## v1.387 · Old switches out: the sea's first looks (S1, group G)
- **Nothing new to see: old switches out, group G, the sea's first looks** (chunk S1 of the plan, 7 of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- Nine ways to turn the sea back to its first look are gone: the shore, waves, rolling, depth colour, painted floor, open-sea polish, soft shore, close-up water, and sea water showing inside the boats. Eight buttons and nine start words.
- The sea looks as it did in v1.364.
- 894 lines went and 550 came in; most of those 550 are the same lines moved one step to the left, now that nothing asks whether the new sea is on.
- The simpler colouring by distance from land stays: the valley and the first test town have no map of the sea's depth.
- Some foam laid by hand round the first test town's breakwater has not been seen since v1.39. Its drawing went, its rocks stay.
- Six pictures of the cove with the PC renderer, close, wide, low and at dusk, are the same dot for dot before and after.
- **Checked at this step:** all 102 rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went; Test tools opens and every button left in it works; none of the names that went is left.

## v1.386 · Old switches out: boats and harbour (S1, group D)
- **Nothing new to see: old switches out, group D, boats and harbour** (chunk S1 of the plan, 6 of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- The harbour as it was before v1.181 can no longer be brought back: the boat that lay on every ramp for show, a dockhouse at the shore, the boatyard as a dark box, fishing boats that never sail, boats that sail over land or through piers, empty decks, and the big second ship.
- 273 lines went, 99 came in their place (the remaining code joined up, and the checks that now look only at today's way).
- Old boat routes from before v1.199 now need deep enough water like any other route. That only matters for old saves.
- The small valley test ground still puts its dockhouse at the shore, as it always did.
- One line in the breakwall's data was never read by anything; it is gone too.
- **Checked at this step:** all 102 rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went; Test tools opens and every button left in it works; none of the names that went is left.

## v1.385 · Old switches out: paving and stalls (S1, group B)
- **Nothing new to see: old switches out, group B, paving and stalls** (chunk S1 of the plan, 5 of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- Paving and stalls as they were between v1.88 and v1.188 can no longer be brought back: paving that stops short, paving behind houses, whole blocks of cobbles with levelled courts, all lanes cobbled from the start, stalls on stone blocks or with hanging legs, and two boxes for one house in the boxes view.
- 453 lines went, 74 came in their place (the remaining code joined up, and the checks that now look only at today's way).
- A little work the game did at every new plan and then threw away (the squares of paving inside a ring of lanes) is no longer done.
- What a ring of lanes encloses is still worked out, because the moorings and the houses use it.
- **Checked at this step:** all 102 rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went and one empty holder in which nothing was ever drawn; Test tools opens and every button left in it works; none of the names that went is left.

## v1.384 · Old switches out: cards, top bar and panels (S1, group E)
- **Nothing new to see: old switches out, group E, cards, top bar and panels** (chunk S1 of the plan, 4 of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- The first house card (the narrow dark one), the top bar with words, the build bar with words on every button and the old row of test switches across the screen can no longer be brought back.
- Nothing on the screen changes: the words, places and pictures of every card, bar, tool and hover panel were compared with v1.364 in the late save (12,187 lines, 23 houses) and are the same.
- 997 lines went, 97 came in their place (the remaining code joined up, and the checks that now look only at today's way).
- The town card at the well keeps its own look, which came from the first house card.
- Four checks inside the game (`--l3test`, `--l5test`, `--u1test`, `--carrycheck`) still looked for the old card or the old bar and could not pass since the new ones came; they now read today's. `--carrycheck` passes again; `--u1test` still fails, as in v1.364, for another reason (it does not wait until the materials are carried).
- `--housecard` says of one fishing house that the People tab has not one block for each family; v1.364 says the same of the same house.
- **Checked at this step:** all 102 rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went; Test tools opens and every button left in it works; none of the names that went is left.

## v1.383 · The lamps by the doors light the ground at night (U3)
**The lamps beside house doors light the ground at night.** (Chunk U3 of `claude/plots-checks-and-cliffs-plan.md`; Adam, 24 Dec.)

- Before, the lamp by a door only glowed: the ground under it stayed as dark as the rest. Now each one throws a warm pool of light on the step, the lane and the
  wall around it, from dusk to dawn, as the lime kiln's fire does.
- The light is made together with the house, so a house you build later has its own at once, and it goes when the house goes. A house still being built has none.
- **Where to look:** any lane with houses, after 7 in the evening, close up and from 40 m. From his usual height the lanes show as a row of small warm spots.
- Real lights cost the graphics card something, so they throw no shadows of their own, and one that is more than about 190 to 250 m from the camera fades out (the
  lamp itself goes on glowing).
- Numbers (colour, strength, reach): `godot/data/door_lamps.json`. To play without: `--nodoorlights`.
- **Mended with it:** the cliffs of the three other islands glowed a little at night, as if lit from inside (an old fault, since v1.125: an extra light meant for the
  day stayed on at night). They now go dark with everything else. By day nothing changes.
- Picture, before and now: `docs/progress/plots-checks-cliffs/u3-door-lamps.jpg`.

## v1.382 · No tree stands where a boat is drawn up on the beach (U2)
**No tree stands where a boat is drawn up on the beach.** (Chunk U2 of `claude/plots-checks-and-cliffs-plan.md`; Adam, 24 Dec: a palm grew up through a beached boat.)

- **Why it happened:** the palms by the piazzas and landing places were planted without asking where boats may lie, and a boat was given its place on the beach without
  asking where trees stand.
- **Now:** no palm is planted on ground where a boat could be drawn up, or on a boat's way from there down to the water. When a boat is given a place on the beach, every
  tree on that ground gives way, whatever its kind, and comes back when the boat has gone.
- **Counted** in a new town and in a late save: 213 places on beaches where a boat could lie. Before, 4 palms stood on such places; now none, and a boat put in the very
  place of a palm has it to herself.
- A rule test (`tests/trees_and_boats_test.gd`) and a count (`tests/qa/trees_and_boats.gd`) hold it there. Drawing only.

## v1.381 · Nothing hangs in the air by the cliffs, no hatching on the cut banks, no logs at a woodcutter's door (D4, D5)
**No more plants and stones hanging in the air beside the cliffs, no cross-hatch on the steep bank, and no log pile in front of a woodcutter's house.** (Chunks D4 and D5 of
`claude/plots-checks-and-cliffs-plan.md`; both found by Adam while playing v1.368.)

- **Floating plants and small stones.** Beside a cliff the game lowers the ground so that the solid rock shows. Plants, grass, stones and trees were still set on the old, higher ground. They
  now stand on the ground as it is drawn, and where it falls away too steeply nothing grows. A count over the late town on all four islands finds none more than 5 cm off the ground.
- **The cross-hatch on the bank.** The lowered ground still caught the light as if it had not been lowered, and its stone was pulled out into long streaks. It now knows which way it faces, and the
  stone lies on it without stretching.
- The cliffs themselves, their stone, their colours and the dark grey broken blocks are as they were.
- **The woodcutter's house** no longer has a pile of logs at its front. The wood store keeps its own.
- Pictures, before and now: `docs/progress/plots-checks-cliffs/d4-floating.jpg` and `d4-hatch.jpg` (morning, midday, evening, moonlight).
- Rule test: `tests/on_the_ground_test.gd`. To count again: `tests/qa/on_the_ground.gd`.

## v1.380 · Old switches out: light and shade (S1, group I)
- **Nothing new to see: old switches out, group I, light and shade** (chunk S1 of the plan, 3 of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- The day's light can no longer be set back to the old haze, no colour grade, no soft dark edges, or the darker steps of shade that were tried and dropped. Two steps of shade stay under Test tools, "Shade": "deeper, less blue" of v1.377, which is on, and "softer (v1.282)", the way back you asked for. Their numbers are unchanged.
- 80 lines went, 14 came in their place (the remaining code joined up, and the checks that now look only at today's way).
- "Smoothest" under Picture in the menu still leaves the soft dark edges out.
- **Checked at this step:** all 100 rule tests; the scripted game with all nine remaining groups out together, with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went; Test tools opens and every button left in it works; none of the names that went is left.

## v1.379 · Quays can be drawn in many more places
**A quay can be drawn in far more places: further back on the land, further out, and over deeper water.** (Chunk G7 of
`claude/plots-checks-and-cliffs-plan.md`; Adam, 25 Dec: "Loosen restrictions around where a quay can be drawn, including further away from shore, and a
tiny bit more into shallow water please".)

- **How to use it:** pick Quay as before and click along the water. Nothing new to learn: the first click may now be up on the land, far out over the water or on a
  quay that already stands. A click in a place where a quay's edge cannot stand counts as the nearest place where it can, and the preview shows where that is.
- **The new limits** (all in `godot/data/quay.json`):

  | | before | now |
  |---|---|---|
  | how high the ground may be under the edge, on the land side | 0.7 m over the water | 1.65 m |
  | how far out over the water | 10 m | 16 m |
  | how deep the water may be there | 6 m | 8 m |
  | how sharp a corner | 120 degrees | 135 degrees |
  | a steep bank behind it | often refused | dug in, up to 4 m wide, with a wall that holds the bank back |

- **Along all the shores of the four islands**, a straight quay of 14 m can be drawn at 215 of 222 places (97 %); it was 124 (56 %). What is still refused: almost all of it is
  a cliff right behind the edge, or deep water.
- **What stays as it was:** a quay never runs over a house, an approved plot, a lane, a piazza or another building, never shuts a harbour in and never crosses itself.
  Straight quays drawn where one could be drawn before are the same to the millimetre.
- **A quay set back from the water** has a low wall down to the ground in front of it. No boats tie up on dry land, and such an
  edge gets no mooring posts; while it is drawn the game says so: "No boats can tie up here: this edge stands on the land."
- Where the ground leaves a part of the drawn edge without any paving behind it, that part is now left off (it could be left standing as a bare edge).

## v1.378 · Honey stone under houses of every level, and on their outside stairs
**Honey stone under houses of every level, and on their outside stairs.** (Chunk D7 of `claude/plots-checks-and-cliffs-plan.md`; Adam, 24 Dec: "honey stone for all
level of houses"; 25 Dec: "the stairs should be honey stone".)

- **The base** under every house is now the bare stone of a Level 1 house, whatever its level: no grey rubble and no grey band. Its corner stones, vents and base door too.
  So when a house moves up a level its base stays as it was. Each island keeps its own Level 1 colour (honey on Capraia).
- **The low foot** that some painted houses have round their walls is of the same stone, where it was a grey band.
- **The outside stairs** up to a door, their landing, and the low step at a door on the level: sides in the wall's stone, tops in its worked stone. Their shape is as it was.
- Painted walls stay painted, and the stone round doors and windows is as it was.
- Numbers in `godot/data/level1_look.json` (`painted_foot`, `stairs`). Drawing only: nothing moves. A redraw of the whole town asks one
  more question of every house: under 1% of its time.

## v1.377 · Deeper, less blue shade by day
**Deeper, less blue shade by day.** (Chunk D8 of `claude/plots-checks-and-cliffs-plan.md`; Adam, 25 Dec: the "shot 6, darker and less blue shade" light, dialled back 10 to 15 %
towards the gentler one.)

- The shade is darker and warmer by day, and the dark in corners and under eaves is stronger. It is full from about 9 am to 3 pm, and eases back to the light of before
  by about 4:40 pm (mornings the same way round). Evenings, nights and lamps are exactly as they were.
- **The way back:** Test tools, button "Shade": "deeper, less blue" is the one in use, "softer (v1.282)" is the one before it.
- It is the fifth step of `s1` in `godot/data/look.json`. New: `Look.shade_at()` in `scripts/look.gd`, which works out the shade for the height of the sun.
- New rule test `tests/shade_test.gd`: all of it at noon, on its way back at 4 pm, nothing of it in the evening and at night, no jump in between, no bluer than before.

## v1.376 · Roofs stay by their houses
- **The long strip of roof tiles across the town is gone** (chunk D6, Adam at Porto Vecchio on v1.372: "see this weird line of tiles?"). The cause was as Claude had read it: where a house has two walls almost in one line, one with an overhanging roof edge and one that touches a neighbour, the two roof edges only meet far away. Bent by a quarter of a degree they met 56 m past the house; by a hundredth of a degree, over a kilometre.
- Now the roof's edge steps back at the corner of the house itself. No corner of a roof may lie more than 1.2 m from its house (`corner_reach` in `data/roofs.json`). Every other roof is drawn exactly as before.
- Found beside it and mended: two walls in exactly one line, both with an overhang, had the same slope drawn twice, one in the other.
- New test: `tests/roof_corners_test.gd` (houses with a wall bent by 0 to 12 degrees, every mix of open and touching walls: the roof stays by the house, and its slopes cover it exactly once). New count: `tests/qa/roofs.gd` (every roof of a save, on every island).
- **The debugger's long list ("Errors (329)") is empty now** (the last point of A10). A late town was played for five days with the debugger on: no errors at all, only 391 pieces of Godot's advice about coding style, which it puts in the same list. They are switched off in `godot/project.godot` (`[debug]`), so from now on anything in that list is a real fault.

## v1.375 · Starting a breakwall no longer stops the game
**Starting to draw a breakwall no longer stops the game with an error.** (Chunk A10 of `claude/plots-checks-and-cliffs-plan.md`.)

- **What went wrong:** right after the first click the wall that is being drawn has no length yet. The game worked out the way people walk
  on to it all the same, found no spot to walk to, and asked for the first one: "Out of bounds get index '0'". It came in with v1.364's
  slope on to a breakwall.
- **Now** a wall that has no length has no way on to it, and a wall that has only just been begun has two spots at least. Nothing else about
  breakwalls has changed.
- **Checked:** a new rule test (`godot/tests/breakwall_start_test.gd`) begins a wall at 75 places on the test hillside, ten lengths from nothing to
  9 m and two directions at each (1,500 walls; 9,150 in the first run), and from a quay, a lane and another wall at 1.0, 1.1, 1.2, 1.25 and 1.3 m. With the code of v1.374 it
  stops at the first of them. With the real mouse (`godot/tests/qa/breakwater.gd`): the pointer held still on the first click, from the shore and
  from a quay, then 0.1 m, 1.2 m and 1.3 m from it: 68 checks, no error.

## v1.374 · Old switches out: rules only a data file could switch off
- **Nothing new to see: old switches out, group J, rules only a data file could switch off** (chunk S1 of the plan, 2 of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- Fourteen rules of the game could be switched off, but only by editing a data file. Those fourteen lines are gone; the rules stay exactly as they are.
- They are: food keeps for days, families come once a sunrise's worth, calm water behind breakwalls, work camps on other islands, the trade post, materials carried to a house first, families leave an unhappy town, a new town's well is free, a home costs stone and wood, the town is counted every day, a house has one storey more than its level, one level for the whole house, town levels, and town levels that count houses.
- 212 lines went, 111 came in their place (the remaining code joined up, and the checks that now look only at today's way).
- Two rule tests changed: one check of the old way went from the test for keeping food, and the test for families now counts a small town by today's rule.
- **Checked at this step:** all 96 rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went; Test tools opens and every button left in it works; none of the names that went is left.

## v1.373 · Old switches out: start words that did nothing
- **Nothing new to see: old switches out, group K, start words that did nothing any more** (chunk S1 of the plan, first of eleven groups; the list is in `docs/reports/old-switches.md`). The game plays and looks as it did.
- Nineteen words a script could add when starting the game are gone. Each asked for something that has long been on by itself, so nothing changes.
- The words that switch those things **off** still work where they belong to a group that stays.
- 67 lines went, 27 came in their place (the remaining code joined up, and the checks that now look only at today's way).
- One more leftover inside the walking rules went as well (nothing could set it). Its sister stayed: a check compares the kept walking map with a fresh one through it.
- **Checked at this step:** all 96 rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, with the same pictures after each of its 25 changes; everything drawn, by day, from afar and by night, the same but for the buttons that went; Test tools opens and every button left in it works; none of the names that went is left.

## v1.372 · The field in pieces: the drawing
- **Nothing new to see: the inside of the code** (chunk F3, last of four pieces). The drawing (lanes, walls, piazzas, house feet, yards, building sites, and the colours and lines of a drawn plan) moved out of `godot/scripts/plot_field.gd` into `godot/scripts/field/field_drawing.gd` (4,408
  lines). What is left in `plot_field.gd` is 5,140 lines; it was 18,134. Moved, not rewritten: all 1,103 pieces of the old file are word for word in the new ones.
- **Where things are now:** `field_base` (what several files share, and the list of what a lower file asks of a higher one), `field_harbour`, `field_screens`, `field_daily`, `field_drawing`, and `plot_field.gd` on top. It is still one object, class `PlotField`.
- **Checked:** 96 of 96 rule tests, the scripted game with the same coin, goods, families and levels as before to the last number, and the picture check on the late save (25 changes, 3,217 houses, no fault).

## v1.371 · The field in pieces: the daily rules
- **Nothing new to see: the inside of the code** (chunk F3, third of four pieces). The daily rules (families, needs, trade, carrying, building works, day by day) moved out of `godot/scripts/plot_field.gd` into `godot/scripts/field/field_daily.gd` (1,763 lines). Moved, not rewritten: all
  1,103 pieces of the old file are word for word in the new ones.
- **Checked:** 96 of 96 rule tests, the scripted game with the same coin, goods, families and levels as before to the last number, and the picture check on the late save (25 changes, 3,217 houses, no fault).

## v1.370 · The field in pieces: the screens
- **Nothing new to see: the inside of the code** (chunk F3, second of four pieces). The screens (panels, cards, buttons, hints and words) moved out of `godot/scripts/plot_field.gd` into `godot/scripts/field/field_screens.gd` (3,113 lines). Moved, not rewritten: all 1,103 pieces of the
  old file are word for word in the new ones.
- **Checked:** 96 of 96 rule tests, the scripted game with the same coin, goods, families and levels as before to the last number, and the picture check on the late save (25 changes, 3,217 houses, no fault).

## v1.369 · The field in pieces: boats and harbour
- **Nothing new to see: the inside of the code** (chunk F3, first of four pieces). `godot/scripts/plot_field.gd`, the game's biggest file by now with 18,134 lines, is being split up. Boats and harbour (piers, dockhouses, boat ramps, breakwaters, quays, where boats lie, sail
  and land, voyages and outposts) now stand in a file of their own, `godot/scripts/field/field_harbour.gd` (3,202 lines); what more than one of the files uses stands in `field/field_base.gd`.
- **Moved, not rewritten.** The field is still one object: each file builds on the one below it, and `plot_field.gd` stands on top, so anything may call anything as before. A checker found every one of the 1,103 pieces of the old file word for word in the new ones, and nothing else.
- **Checked:** 96 of 96 rule tests, the scripted game with the same coin, goods, families and levels as before to the last number, and the picture check on the late save (25 changes, 3,217 houses, no fault).

## v1.368 · A new gozzo, rowed by a man and a child
- **The small fishing boat (gozzo) is new, and it is rowed** (chunk H1, Adam's mockup and tick boxes of 24 Dec). A man takes the oars, a child sits in the stern. They row out, he rests on his oars at their fishing
  place, and they row home. The same two, in the same clothes, then carry the fish ashore, and the boat lies empty with its oars laid inside. The anchovy boats do the same at night, by their lamp. While the two are
  at sea, anybody else who walks for that house is drawn as a woman or another child, so nobody is in two places.
- **Each boat has its own hours.** It is home in the very second its own fish lands, and everything else is counted back from there, so the boats come in one after another. The catch, the hour the fish lands, what it
  earns and who eats it are as before.
- Pictures: `docs/progress/plots-checks-cliffs/h1-new-gozzo.jpg`, `h1-landing.jpg`; film: `h1-rowing.mp4` beside them (12 seconds, in a small new town that was given 18 boats for it).
- **The switch:** Test tools, "New gozzo" (on). Start flag `--oldgozzo`: the old boat, the old hours and nobody aboard.
- **The numbers** (`godot/data/gozzo.json`, "trip"): he rows about 1.4 m a second, walking pace; a way of 55 m takes 40 seconds, most ways in the late save are 60 to 80 m and take 44 to 54. They fish for about a
  minute (38 to 65 seconds there). Boats on a beach or a ramp slide 15 seconds down and 15 up with nobody in them.
- **Claude's picks:** the pace and the minute of fishing; a family's second boat is home 9 to 24 seconds before the first; a woman or another child walks for the house while the man is out; the tartane keep the new
  hours too, but still sail with nobody seen aboard; when the boats are drawn again in the middle of the morning, those at sea finish the trip they were on.
- **Mended on the way:** when a house got or lost a boat in the morning, every other boat at sea jumped, some by 90 m. The game did that before, too. Now they row on. Only a boat that gets another berth still jumps.
- **Checked:** a whole day of the late save, read from what is drawn (4,104 looks): nobody in two places, every family's first boat home at most 0.2 seconds before its fish lands. The same with anchovy boats, a ramp and
  a pause, and at the fastest speed. The day's fish is the same with the new and the old boats, and so is the scripted game. 96 rule tests, the picture check on the late save, a clean start.
- **Speed** (cloud, late save, all 10 boats at sea, new and old taking turns five times): the same draw calls, about 1% fewer triangles, 1 to 4% more work a frame, which is less than the swing from turn to turn. Not timed
  on Adam's PC.
- **What still falls short:** from 150 m the two aboard are hard to make out, from 40 m they are clear. One gozzo brushes a tartana at its buoy for 3.5 seconds each morning in the late save. Nobody is seen while a boat
  slides down or is hauled up, and a second boat's crew is not seen ashore. With `--norealcarry` the day is short: trips are cut, and nobody carries the fish on foot.

## v1.367 · Terrace walls you notice
- **The walls that hold the farm terraces are built anew** (chunk D2), so that you notice them before the vines. **Adam has not judged them yet: he wants to see them while he plays** (24 Dec). They are a version of their own, so that they
  can be rolled back alone.
- **What you see:** walls of single stones in level rows, about twice as light as the soil, each a little different, with patches of older, browner stone and a little lichen. A heavier top row: thick pale slabs that stand out over the
  face; from far off a wall is a pale line over a darker one. More depth: big stones along the foot, and the shade on the ground now takes away a share of whatever light there is, so it still shows in the evening. A wall no longer runs
  out into a point: it turns up the slope and ends at a boulder or two. The hard diamonds and saw teeth in the ground beside the terraces are gone.
- **What did not change:** the vines (each on its old spot), the soil, the height of every step, and which ground is terraced. Gorgona has no terraces.
- **What there is less of:** short scraps of wall and walls that faded to nothing are left out (651 stretches of two metres instead of 846 over three islands; the bank there is plain hill), and there are 5 flights of steps instead of 12.
- **Beside what you build:** walls, boulders and shade keep out of lanes, plots, yards, houses, quays and piazzas as before. New: a wall now also stops at a placed building (a mill, a lighthouse, a stable); it used to run through it.
- **Where to look:** the terraces above Cala, close by and from about 150 m, at midday and in the evening. Pictures: `docs/progress/plots-checks-cliffs/d2-terrace-walls.jpg` (before beside now; the cliffs in it are still the old ones),
  `d2-with-the-new-cliffs.jpg`, `d2-beside-target.jpg` (beside the target picture).
- **Going back:** roll back this version. The start flag `--oldcliffs` also brings back the old terraces, together with the old ledges. There is no new button.
- **To turn it up or down:** `godot/data/cliff_look.json`: `wall.colour` (lower all three for a darker wall), `top.light`, `top.height`, `top.out` (how pale and heavy the top row is), `shade.dark`, `shade.out` (the shade at the foot),
  `wall.dusk` (how light the walls are in the evening), `wall.end.rocks` (the boulders at the ends).
- **Checked:** heights, terraced ground and vines are the same number for number; in the late save no wall, boulder or shade lies in anything built; 94 rule tests, the picture check on the late save, a clean start, the late save in real
  frames.
- **Speed:** the same as before within the noise. Late save, PC renderer on the cloud machine, thousandths of a second of the processor for a picture, before and now: terraces from 60 m 1,253 and 1,261, from 25 m 1,146 and 1,109, the
  hill from 150 m 1,634 and 1,640, the town 2,051 and 2,039. A few drawing orders fewer. **Not timed on Adam's GTX 1050 Ti.**
- **What still falls short of the target picture:** its walls are browner, and lower beside taller vines; the side walls and long stairs that close a block of terraces are missing; the ends look alike (two kinds of boulder); a piazza laid
  over terraces still shows the ground's bare steps, as before.

## v1.366 · Cliffs of solid rock
- **The sea cliffs are solid rock now, not heaps of boulders** (chunk D1; Adam, 24 Dec: "Cliffs approved, great work"). Big slabs that lean, parted by long slanted cracks that run side by side over a whole cliff; broad
  smooth faces beside rougher ones; warm grey with streaks that run down it; bushes in the cracks and hanging over the top edge; broken rock only at the foot. On all four islands.
- The "organ pipes" are gone: the rock's points now lie evenly over the face itself, where they used to stand on a flat grid seen from above.
- **Where rock ends it goes over into grass, soil and a few stones.** The plain grey strip beside the terraces is gone.
- **Looks only.** The height map and every rule are as before. Rock, bushes and stones keep out of lanes, plots, yards, houses, piazzas, quays, piers, boats' ways, and (new) out of the buildings you place, such as a mill or a
  lime kiln. Where a tree would have hung in the air because the rock had cut away the ground under it, it is not drawn.
- Pictures: `docs/progress/plots-checks-cliffs/cliffs-try4-before-after.jpg` (v1.339 beside now).
- **Going back:** start with `--blockcliffs` for the rock of v1.339, or `--oldcliffs` for the ledges before that. There is no new button.
- **To turn it up or down:** `godot/data/cliff_look.json`, "solid"; every number is explained there. The shapes are made beforehand by `tools/cliffs/bake.sh` (five minutes for all four islands). The close grain of the stone comes
  from photographs of real rock (Poly Haven, free to use; named in `ASSETS.md`).
- **Checked:** 94 rule tests, the scripted game with the same words, the picture check on the late save, a clean start, the late save in real frames. The late save of three towns was searched for rock, bushes and stones that
  reach into anything built or into a boat's way, and what was found was mended.
- **Speed:** cloud machine without a graphics card, PC renderer, old (v1.339) and new taking turns five times in one run, seconds of the processor for a picture: the opening view 2.85 before and 2.82 now, the coast by Cala from 40 m 2.42 and
  2.37, the west cliff from 40 m 2.36 and 2.35. The swing from turn to turn is bigger than that. (Measured with the bushes a little thinner than they are now.) From 40 m there are a seventh to a quarter fewer triangles and about as
  many drawing orders. **Not timed on Adam's GTX 1050 Ti**; the stone's pictures take about 70 MB more of its memory.
- **What still falls short:** the face right at the west cape is one large flat plane; at 20 m the stone's picture is smeared a little inside deep cracks; the broken rock at the foot is a busy net of lines; in the evening the west
  face is a little pink and the coast by Cala a little dull; a few thin slabs stand on Gorgona's tops. The old rock (5.9 MB) stays in the project for `--blockcliffs`; the new one adds 16.5 MB.

## v1.365 · Breakwaters from a quay: rocks to the sea, and five small mends
- **Five faults that a second look at v1.364 found, mended** (chunk G5):
  - On a breakwall that starts from a quay, the boulders could lie on the harbour side and the upright wall towards the open sea. Now the boulders lie to the sea and the upright side to
    the quay. Picture: `docs/progress/plots-checks-cliffs/g5-breakwater-rocks-side.jpg`.
  - It could not start within about 5 m of a quay's first point. Now it may start anywhere along the quay's edge, but not run close along it.
  - The words beside the mouse said that people and carts can go out on it when no lane touches the quay it starts from. Now they say: draw a lane to the quay (`quay_alone` in
    `godot/data/breakwall.json`).
  - Whether a quay with a breakwall on it could be taken away was a matter of luck. Now the quay stays if the wall would then begin out in the water, and may go if the wall stands on the shore
    without it.
  - **A click on a quay could open the card of a breakwall beside it**, and "Take it away" then took the wrong thing. Now the click counts for what it falls on.
- A new quay's paving also keeps off the slope of a breakwall.
- Checked: all rule tests, the 12 stories, the scripted game with the same words, `tests/qa/breakwater.gd` (56 checks) and `tests/qa/quays.gd` (45) with the real mouse, 296 odd quays and 24
  breakwalls in the late save.

## v1.364 · The breakwater's land end comes down to the ground
- **A breakwall no longer ends in a step at the land** (Adam, on v1.339). It meets the lane, the open ground or the quay at that place's own height and slopes gently to its own height, 1.5 m over the sea. People, mules and carts can go out to its end, and their height follows the slope.
- The slope is 0.13 to 0.185, the gentlest that fits (a cart takes 0.2). It stays level in the bends. If a lane or piazza is close behind the land end, the slope runs on to it (up to 12 m); if not, it ends on the ground, with a way over the grass to a lane up to 16 m off.
- **A breakwall can now start from a quay:** click on the quay's paving, or within 3 m of it, and it starts at the quay's edge, level with it. It may not run on over a quay.
- **The game says who can go out on it** while you draw, after building and on the wall's card, and why not if not: no lane near, only steps lead to the quay, land too steep for a cart, or the wall too short for a slope.
- New: `godot/scripts/breakwall_way.gd` (the rules). The walking height (`PlotField.walk_y`) and the lane network (`_hh_lanes`) know the slope. When a lane is drawn or taken away later, the slope follows.
- To tune: the `land` block in `godot/data/breakwall.json` (slopes, reach, words); What the wall does for the sea and its price are as they were.
- Checked: `godot/tests/qa/breakwater.gd` plays it with the real mouse (49 checks, 0 failed): one wall from the shore, one from a quay, a person and a cart to the end of both, saving and loading, taking away. All 94 rule tests, the 12 stories, the quay check (45) and the redraw check on the late save passed. Picture: `docs/progress/plots-checks-cliffs/g5-breakwater-land-end.jpg`.
- Falls short: nobody walks out there by themselves yet. A cart reaches a wall on a quay only if the quay has a way without steps. Below a cliff there is no slope, and the game says so.

## v1.363 · The breakwater's rocks close round its outer end
- **The rocks go all the way round the outer end of a breakwall** (Adam, on v1.339). They left a hole at one corner of the end, where the dressed wall and the water showed through. The rows of boulders now follow the outline of the end round both corners and run back a little along the harbour side.
- **A second fault, found on the way and mended:** a breakwall with a corner could shoot a long brown beam out over the sea. The plain sheet behind its stones folded back on itself on the inner side of the bend. It was there in v1.339 too.
- Where the boulders lie is now worked out apart from the drawing (`BreakwallStone.boulders`), so a rule test can look at it. The end of the sheet in `godot/scripts/stone_wall.gd` is limited too, for every wall that uses it.
- To tune, in `godot/data/breakwall_look.json`: `head_back` (1.8 m: how far the rocks run back along the harbour side) and `head_close` (0.62: how close they lie round the end; smaller is closer).
- Checked: `godot/tests/breakwall_test.gd` lays 288 walls (many angles, with corners, either side out): the widest gap round the end stays under 12 cm, no rock on the paving, none where boats go. Seven views in the PC renderer in a new town at Porto Vecchio. Picture: `docs/progress/plots-checks-cliffs/g4-breakwater-head.jpg`.
- Falls short: from straight above, small chinks of water still show between the rocks along the sea side. What the wall does for the sea, its price and its keep-off distance are as they were.

## v1.362 · Boats keep out of each other's way
- **Boats pass through each other much less (E3).** In the late save (three towns, 10 fishing boats, 4 route boats, an outpost boat, a trading
  ship) two hulls overlapped 20 times a day; now 4 times. The longest lasted 11 seconds and now 1.9; the deepest was 4.4 m and now 1.3 m.
- **How:** before they sail, the boats' ways for the day are laid out one after the other. Each boat tries keeping 4 m, 8 m or more to the
  right of its course (or a little to the left), and leaving a little later or being home a little sooner. It takes the first way that meets
  nobody. Boats that still meet somebody look again, up to four rounds. Lying at a berth counts too.
- **Not changed:** the catch, loads, prices and trips. A fishing boat may wait before it leaves and be home sooner, but the hours it fishes, by
  which the catch is counted, are as they were. The same town always gets the same ways. If a berth or a route changes during the day, a boat
  takes its new way only when it is not at sea on the old one.
- **Files:** `scripts/sea_traffic.gd` (the rules), `scripts/boat_ways.gd` (the town's boats), `data/sea_traffic.json` (all numbers;
  `"on": false` switches it off). The start flag `--oldways` starts the game as before, for comparing; there is no button.
- **Checked:** all rule tests, `tests/sea_traffic_test.gd` (new) among them; the scripted game, the same to the last number; the picture check
  on the late save. `tests/qa/meetings.gd` (new) sails whole days without pictures and counts every overlap. With two founding boats as well:
  29 a day before, 3 after.
- **Speed:** a whole-town redraw is the same (508 against 510 ms, old and new taking turns). Moving all boats takes about 0.1 ms more a frame.
  Laying out the ways takes about half a second to a second in the cloud, once after a load; later changes are spread over many frames.
- **Falls short:** the 4 that are left are all at Porto Vecchio's crowded berths, where a boat backs out close past another. Boats rounding the
  headland at Cala weave a little near the shore. Counted by the numbers and looked at in pictures, not watched as a film.
- **Also mended:** after "New game" the last loads people had carried (v1.360) stayed in the game's memory, unseen. `tests/qa/new_game.gd` found
  it: 0 things left over now.
- Pictures: `docs/progress/plots-checks-cliffs/E3-boats-in-the-harbour.jpg` (the same moments before and now), and as a map
  `E3-boats-meeting-before-after.jpg`.

## v1.361 · The piazza's grass and its lowest level
Two more faults of raised and lowered piazzas, found while the well was looked at again with a real mouse (chunk G3).

- **"Enlarge the piazza" left the hill lying over the new paving.** Up to 16 m² of grass, with a gap at the wall, until you next changed the
  level. Now the hill is cut away at once.
- **The sea came up through a piazza lowered by the shore.** Wave crests there reach 1.0 to 1.3 m, and a piazza could go down to 0.26 m. The
  Lower button now stops at 1.3 m over the sea and says why. A piazza whose ground is lower than that on average may still go down to that
  average. Number: `above_sea` in `data/levelling.json` (0 = as before).
- **The well again:** a new town's first well, a second well, a drawn piazzetta, a stall, a piazza made bigger twice (283, 415, 572 m²),
  raised, lowered, saved and loaded, all with real clicks. The well's foot is always 2 cm under the top of the paving, and people walk within
  3 cm of it. (In v1.339 it was 1.5 m down in the paving after three presses of Raise, and 3.5 m up in the air at the lowest level.)
- **Checked:** `tests/qa/piazza_clicks.gd` (new, real mouse): 63 looks, 0 wrong; the same check in v1.339 finds 14 wrong.
  `tests/qa/piazza_level.gd` on the late save: 126 looks, 0 wrong. All rule tests, the scripted game and the picture check on the late save.
- **Falls short:** a very long flight of steps, from a piazzetta high on a steep slope, can come down across another piazza below it. In a few
  spots wave crests reach 1.5 m, so a rare splash is still possible.
- Picture: `docs/progress/plots-checks-cliffs/g3-piazza-bigger-and-lowest.jpg`.

## v1.360 · People carry what they carry, in their hands
- **People on foot now show what they carry (E2)**: a bucket for water (empty on the way to the well, full on the way home), one to three
  crates of fish, sacks and poles on the shoulder, baskets of what has been picked so far. Twenty-five loads in all, small versions of the
  models the carts and boats use. Empty hands mean that the rules give that person nothing to carry.
- **The people themselves are the same.** Only the arms bend round a load. 60 people with empty hands, near and far, gave the same picture to
  the last dot with and without this change.
- Who carries what is a rule (`Movers.carries` in `movers.gd`, and the live fish carriers). The drawing is `scripts/hand_loads.gd`, with the
  arms in `kit/people/holds.res` and `shaders/people.gdshader`.
- **To tune or switch off:** `data/hand_loads.json`. `"on": false` gives empty hands again; `near_m` (45) is how far off the real models are
  drawn, beyond it one simple shape; each good has its place, size and number of pieces.
- Mended beside it: after a new game the last people out no longer stay standing about.
- **Checked:** a whole day of the late save, saved and loaded in the middle: in 8,331 looks the hands never differed from the rules. The cards
  of 3,441 live carriers said the same as their hands. 93 rule tests, `tests/hand_loads_test.gd` among them (67 checks).
- **Speed:** at the well at its busiest about 10 more draw calls in 4,500, and no difference in frame time beyond the noise (cloud machine,
  not Adam's PC). The people's own share of the work grew by about 0.2 to 0.35 thousandths of a second a frame.
- **Falls short:** from the usual height (150 m) the loads can hardly be seen; from 60 m they are small darkish shapes. Three crates of fish
  hide much of the woman who carries them.
- Pictures: `docs/progress/plots-checks-cliffs/e2-before-after.jpg`, `e2-two-sides.jpg`, `e2-walk.jpg`.

## v1.359 · The tests moved out of the game's biggest file (F2)
Part F, step 2 (F2). **You see nothing new.** This only makes the code easier and safer to work on.

- **The biggest file of the game was half tests.** `scripts/main.gd` had 18,380 lines; the tests and picture-taking in it are now in 14 files of their own in `tests/play/`, by subject. What is
  left in `main.gd` is 4,830 lines, all of it the game.
- **Moving only.** A script did the move and a second one compared: all 457 pieces, and the 2,000 lines that read the start flags, are the same word for word.
- **Every start flag stays as it was.** They are loaded only when the game is started with a flag, so a normal game does not even read them.
- Where to find and add tests: `tests/README.md`.
- **Checked:** 92 of 92 rule tests; 12 of 12 stories of the Plots tool; the scripted game, your way and the old way, ends with the same coin, goods, families, levels and houses as before, to
  the last number; the scripts that click quays and half-drawn things pass. All 198 start flags are being run in the old and the new version side by side in the background; the handoff says
  how that ended.
- **Also in here, left over from the steps (G1):** the number behind the treads is in data now (`tread_every` in `data/movers.json`).

## v1.358 · People walk on a piazza's steps, up and down (G1)
Part G, step 1 (G1), your note on v1.339: people drop at a piazza's steps and walk through the stairs.

- **The cause was what you suspected:** the height people walk at knew lanes, quays, ramps and piazzas, but not the flights of steps between them. So everybody on a flight stood on the
  ground under it.
- **Now** people go down and up tread by tread: from a raised piazza to the shore, from a piazza on to a quay, on a quay's own steps, and where a lane is steps. The camera that follows
  somebody goes with them. Mules and carts use the same heights.
- **The first step** of a flight now starts right at the paving's edge. It stood up to a metre out from it, with a gap in between.
- **Measured in your late save:** 13 ways go over the flight by the slipway. The height people walk at and the step that is drawn differ by 0.00 m; before, people were up to 1.0 m
  under the steps.
- **Quicker, not slower:** working out the height of one spot takes about half the time it did.
- **Feet stand on the paving.** They were 5 cm sunk into lanes and piazzas.
- **To tune it:** `tread_every` in `data/movers.json`: more makes the steps feel more like a ramp.
- **Falls short:** walkers use their usual walk on steps, so a foot can hover or sink a few centimetres at the edge of a step; a mule tilts as one stiff piece.
- Picture, before and after: `docs/progress/plots-checks-cliffs/g1-piazza-steps.jpg`. New checks: `tests/steps_test.gd` and `tests/qa/steps.gd`.

## v1.357 · Quays straight or curved, and a little out over the water
Part D step 3 and Part G step 6 (D3, G6): your request to draw quays straight or curved, and a little out into the water.

**How to draw a curved quay**
1. Build menu, Harbour, Quay.
2. Click along the water's edge. The line bends smoothly through your clicks. **Enter** or a **right-click** builds it.
3. The buttons **Curved** and **Straight** above the tool bar, or the key **V**, choose how the next stretch runs. You can mix both in one quay.
4. For a sharp corner in a curve, just turn sharply: a bend of about 60° or more stays a corner.
5. **Out over the water:** click at the shore, then out on the water (up to 10 m from the land), along, and back to the shore. The game fills it with stone.
6. If the game says no lane or piazza touches it yet, draw a lane to its edge. Steps appear if they are needed.

**What follows the curve:** stone, edge blocks, bollards, paving, steps and foam. Small boats nose in all along it. A big boat needs a stretch that is nearly straight. Piers,
ramps and dockhouses can stand on a curve too. The price per metre has not changed.

- **Also mended:** the panel's button said "0 coin back" where part of the price comes back, and a quay's panel could take away a pier that starts from it.
- **Quicker:** building a quay in your late save took 7.5 s of work here, now 2 to 3 s. (Times from the cloud, not your PC.)
- **What still falls short:** steps from a lane that meets the quay at a slant fan out unevenly. The wide ramp and the lane curving round the houses in the target picture are not part of
  this.
- **Checked** with real clicks on your late save at Porto Vecchio: a curved quay with boats, a pier and a dockhouse, saved and loaded.
- Pictures: `docs/progress/plots-checks-cliffs/d3-quays-before-after.jpg` and `d3-quay-beside-target.jpg`. Numbers: `data/quay.json`, blocks `curve` and `out_about`.

## v1.356 · The well goes up and down with its piazza
Part G, step 3 (G3). You thought the well gets buried when a piazza is raised. **You were right.**

- **What was wrong:** a well kept the height it was placed at. One press of "Raise the piazza" put it 0.5 m down in the paving, three presses 1.5 m, and you could
  no longer see it. Lowering left it in the air. A shrine on the piazza did the same. Stalls were right.
- **Also wrong:** a new well on a slope stood off its own paving from the start, by 0.7 to 1.4 m in three spots I tried.
- Only the look was wrong. The walk to water was right at every level.
- **Now** the well always stands on its piazza, and whatever stands on the paving goes up and down with it.
- **Checked** in your late save: every level from the lowest to the highest in both towns, a save and a load, and three new wells on slopes. Before, 26 of 135 looks were
  wrong; now none. The check is `tests/qa/piazza_level.gd`; the rule has its own lines in `tests/levelling_test.gd`.
- Picture, before and after three presses: `docs/progress/plots-checks-cliffs/g3-well-on-raised-piazza.jpg`. Number: `data/levelling.json` `stands_within`.

## v1.355 · No pot plants on piazzas
Part G, step 2 (G2), your note on v1.339: pot plants on the piazza are clutter.

- **Gone:** the pots round the piazza's edge, on its steps and round its well. In your late save that is 25 pots.
- **Left alone:** pots against house walls, on sills and balconies, and at shop fronts. They still take the colour of the town's clay.
- The three rules are out of `scripts/dressing.gd` and `data/dressing.json`, not switched off. Only the clay colour is left there.
- **The button "Pots by rule" is gone from Test tools**, as it had nothing left to do.
- Picture, before and after: `docs/progress/plots-checks-cliffs/g2-no-pots.jpg`.

## v1.354 · The scripted game plays your way
Part C, step 1 (C1). The scripted game now plays the way you play, and it found two faults, both mended.

- **Mended: pausing no longer starts the wait for the next family again.** Every pause set it back to nothing. Whoever paused every few minutes, to draw plots,
  got hardly any families.
- **Mended: a shape that carries on a row from its last house follows the lane round a bend.** Before, its edge went straight across, and where the lane bent away
  the game said "No houses fit here".
- **Mended: the "Freeze log" button in Test tools shows on or off again.** It did switch, but its words never changed.
- **`tools/run/fresh_start.sh` plays a whole game of about 100 days your way**: every plot is drawn with the Plots tool, ticked, and approved with the hammer,
  with real clicks and keys. Two runs give the same coin, goods, families and levels to the last number. It takes 4 to 7 minutes.
- **It fails when your way is broken.** Tried on purpose: a hammer, a tick, a button, a click or a planner that does nothing, and an approved house that moves. Each
  time it stops and says at which step and why.
- In that game: 14 shapes with 63 clicks, 59 houses, and every goal of the plan reached in 104 days.
- The old way is kept for now and then: `tools/run/fresh_start.sh --old`. From v1.351 it no longer sold salted fish to the trading ship in time, because stone and
  tiles filled the ship. The script now stops selling those two at the end of the game.
- `--drawtest` starts the stories (now 12). The old draw test, about 1,100 lines, is gone from `main.gd`.

## v1.353 · One walking map
First step of Part F (F1). Nothing looks different; walks are no longer worked out from old facts.

- **Everything that needs a way on foot now asks one map** (`PlotField.walk_map()`), made from one list of facts (`walk_facts()`: lanes, boat ramps, quays,
  piazzas and their steps, what stands in the way). Before, at least seven places made their own, and not all from the same facts: the one that decides
  which town a plot belongs to left out piazzas and boat ramps.
- **One list says what makes the map out of date** (`_walk_marks()`). In the late save, raising a piazza used to leave 45 of 80 ways out of date; now none of
  80 is, after each of ten different changes (`tests/qa/one_map.gd`).
- Houses in the late save that gain or lose water, market or church by it: none of 52 (more than 1 in 50 would have been a fault). No walk moved by more than half a metre.
- Two Claude's picks: only houses that stand are in a walker's way, not plots that are only suggested; and a walk may cross any town's piazza.
- A whole-town redraw takes the same time as before (late save, old and new side by side, in the cloud: 707 to 843 ms before, 688 to 948 ms now).
- No switch: the old way was a fault.
- **Also mended, found while making the list of old switches (F4):** in a game just started, five buttons in Test tools said "off" while the thing was on
  (Real carrying, New time, Tiled roofs, Clear sea at Cala, Sea floor at Cala), so the first press switched it off. They now say what is on. The help text of
  "Live fish" said that off is the game's rule; it is on.

## v1.352 · Small loops keep their ring of houses
Fifth step of Part B (B5): Adam's answer 4 of the layout review.

- **Small loops keep their ring of houses along the road, with as many homes as before.** Each scrap in the middle goes to the house that can best
  take it in, so the houses are less alike.
- Thin gaps between them close where that is easy. What is left in the middle stays open ground or paving.
- Homes inside the loop, before -> now: small loop on the shore road 7 -> 7, 12 m across 2 -> 2, 14 m 4 -> 5, 15 m 5 -> 6, 18 m 8 -> 8, 24 m 14 -> 14. Scraps in all six: 8 -> 0.
- This step alone: `data/plots.json` -> `rows.loops.on`.
- Picture: `docs/progress/plots-checks-cliffs/b5-small-loops.jpg`.

## v1.351 · Rows share one straight back
Fourth step of Part B (B4): Adam's purple lines (`docs/mockups/plots/1-crossing-adam-purple-lines-MAIN.jpg`).

- **Along a straight stretch of lane the backs of the houses stand on one straight line.** Three to six houses share a line; where the ground or
  the lane changes, a new line begins. Widths stay different.
- **Where the rows of two lanes come near each other, they run back until their back lines meet**, and share walls there.
- **What is left in the middle goes to the house that can reach it.** What touches no lane and no house can take in stays open ground.
- On a bend the back line bends with the lane. Inside bends, large loops and houses round a piazza stay as they were.
- Every rule on size, depth and slope still holds, so on steep ground some steps stay.
- Over 96 made-up layouts, drawn both ways: 1,544 houses (1,539 with the rows of v1.346), 44 scraps of ground added to a house (107), 253 plots under 24 m² (267),
  no overlaps (6). With v1.350: 1,542 houses, 69 scraps.
- Mended on the way: paving that lies round the dead end of a lane went away when the houses beside it were approved (it counted as lying on the lane).
- Checked: the plot tests, all eleven stories, 312 approved houses of which none moved or changed. The test for stored paving uses a sharper junction now
  (14 degrees), because at its old one (27 degrees) the two rows meet and nothing is left to pave.
- Falls short: Capraia has hardly any flat ground, so "flat" in the pictures is its gentlest (about 1 in 4). Where the ground is steep some backs still step.
- This step alone: `data/plots.json` -> `rows.backs.on`.
- Pictures: `docs/progress/plots-checks-cliffs/b4-adams-ground.jpg` (his picture beside the game), `b4-six-places-1.jpg` and `-2.jpg` (six more places, planned and built, before and now).

## v1.350 · Lanes that come together end in paving
Third step of Part B (B3): Adam's answer 5 of the layout review.

- **Where two lanes come together slowly, the row ends with one last house about as wide as its neighbours. From there to the point it is paving.**
  Before, the houses got thinner and thinner, or one very long thin one filled the point.
- The last house ends where the ground between the lanes is still 3.7 m deep (Claude's pick).
- It costs a home only on a strip as narrow as the one in the picture: four thin houses are three now.
- Over 96 made-up layouts, both ways of drawing: 1,542 houses (1,543 in v1.349, 1,539 with the old rows), 69 scraps, no two houses that overlap.
- Checked: the 8 plot tests, all 11 stories, and 310 approved houses with new shapes drawn round them: none moved.
- This step alone: `data/plots.json` -> `rows.converge.on`.
- Picture: `docs/progress/plots-checks-cliffs/b3-lanes-that-converge.jpg`.

## v1.349 · Corner houses that fill the point
Second step of Part B (B2): Adam's answer 1 of the layout review.

- **At a sharp junction the corner house grows until it meets the rows on both sides**, with walls square to both lanes. 60 m² at most.
- **Where two lanes cross, both sharp corners get one now.** Before, only a lane that ended at another had a corner house.
- The tip of the junction in front of it is paved, as before. Right-angled corners stay as they were.
- **No changed house gets a wall shorter than 2.4 m**, the least that "Change plots" can still take hold of. This also holds for the houses of v1.347 now.
- A leftover piece that becomes a house of its own keeps six corners at most (one of 1,500 had nine).
- Over 96 made-up layouts, both ways of drawing: 1,543 houses (1,539 with the old rows, 1,542 in v1.347), 69 scraps (107, 76) and no two houses that overlap (6 places before).
- Checked: the 8 plot tests, all 11 stories, and 310 approved houses with new shapes drawn round them: none moved.
- Switch: "Tidier rows" as in v1.347; this step alone: `data/plots.json` -> `rows.corners.on`.
- Picture: `docs/progress/plots-checks-cliffs/b2-corner-houses.jpg`.

## v1.348 · Half-drawn things go away
- **A half-drawn breakwall goes away when another tool is picked** (E1), or a card of the Build menu, the same card again too. Before, it was back
  on the water when the breakwall was picked again, and the next click added a corner to it.
- **The same for everything else that is drawn or placed in steps.** A pier begun and left was built, and paid for, by the first click on coming
  back; a piazzetta too. The question "a new town or a second well?" stayed on the screen. The outline of the last building stayed at its old spot
  when another building's card was picked. And one click could give approved plots up, because the warning from before the other tool still counted.
- **Backspace on a breakwall** now also takes away the pale mark of calmer water that belonged to the stretch taken back.
- One list: `drop_half_done()` in `scripts/plot_field.gd`, called by `set_tool()`. A new tool that is drawn in steps adds its points there. A lane,
  a quay and a drawn plot shape were dropped before too, and still are (Undo brings the plot shape back). How a building is turned (R, T) is kept.
- Checked: `tests/qa/half_drawn.gd` does it all with the real mouse and keys: 32 of 32 right, 11 of 31 on v1.339. A breakwall, a pier and a
  piazzetta drawn to the end are still built. New rule test `tests/half_drawn_test.gd`.
- Picture: `docs/progress/plots-checks-cliffs/e1-half-drawn-breakwall.jpg`.

## v1.347 · Row ends take in the scraps
Part B of the plots, checks and cliffs run: how houses fit together. This is its first step (B1): Adam's answers 2, 3 and 6 of the layout review.

- **The last house of a row takes in the triangle or scrap beside it.** It gets four plain walls, or five where four would leave much ground out.
- **Where that would make it too wide, or much larger than the house beside it, the last two share the ground**, cut square to the lane.
- **Small gaps in the middle of a straight row close.**
- It works in drawn shapes and in Suggest plots.
- **Only planned houses change. Approved and built ones never do.** A test approves every second house of a shape, draws the ground round them
  again and lays a lane beside them: none of 310 moved (`tests/qa/keeps.gd`).
- No two planned houses overlap any more: an added piece or a house on a leftover is now cut back to its neighbours' walls.
- Where the lane is steep, a longer front would climb more than the 1.30 m a front may. There the scrap stays, as before.
- Over 96 made-up layouts on Capraia: added scraps 107 -> 76, houses 1,539 -> 1,542, plots under 24 m² 267 -> 254, overlaps 6 -> 0. Ticking a
  shape takes as long as before.
- **Switch:** Test tools "Tidier rows", or the start flag `--oldrows`. It holds for the whole of Part B. Shapes not approved yet are planned
  again at once. Each step also has its own on/off line in `data/plots.json` -> `rows`.
- Code: `scripts/plot_rows.gd` (new), called by `Plots.generate()`. Numbers: `data/plots.json` -> `rows`.
- For whoever works on it: `tests/qa/rows.gd` plans the review's places by name with the old and the new rows, `tests/qa/layouts.gd --both` does
  that for made-up ones, `tools/run/draw_plans.py` draws the plans, `tests/qa/rows_shot.gd` takes the pictures in the game.
- Picture: `docs/progress/plots-checks-cliffs/b1-row-ends.jpg`.

## v1.346 · Small things in the Plots tool
**Small things in the Plots tool (A9).**

- **Points catch a lane from 2.5 m, at any zoom.** Before, zoomed in close, you had to be within a few centimetres. House walls and corners
  catch from 1.1 m, so a point can still go close beside a house. X turns catching off, as before.
- **The round buttons keep out of the way.** They come with the third point, not with the first, and stand on the side you have already drawn,
  clear of your lines and of the pointer. They no longer move about. For a third of a second after they appear a click goes to the ground,
  not to them. Before the third point: right-click takes a point back, Esc drops the shape.
- **Minus brings added pieces back.** Plus used to take the small added pieces away for good. Now the leftover ground is worked out afresh after
  every plus and minus.
- **The message after plus counts both:** "11 houses planned in this part of the shape, 14 in the whole shape."

**Tests:** story 11 (real clicks) fails on v1.339 and passes now, and so do the ten stories before it. Picture (four points clicked at the
same four spots; on v1.339 the third click landed on a button): `docs/progress/plots-checks-cliffs/a9-plots-tool.jpg`.

## v1.345 · Three plot faults mended
**Three faults mended (A8).**

- **Two houses on one spot.** Where a house stood free in the middle of a block, the planner forgot it was there when it filled the ground
  round it, and planned a second house on top of the first. In the test shape two pairs of houses shared 28 and 25 m² of ground. Now none do.
- **Plus and minus on a row that turns a corner.** The game put the houses of a row in order along the front of the first one. Once a row had
  turned a quarter circle that order was wrong, and plus did nothing or left houses out. Now a row is followed from wall to wall.
- **The bin on a shape with no houses.** A shape on ground where no house can stand could not be binned. The big bin now takes such shapes
  too, and a small bin takes its own shape when its last house goes.

**Tests:** stories 6, 7 and 8 (real clicks). All three fail on v1.339 and pass now. The 216 made-up layouts give the same number of houses as
v1.343 (3,450), so nothing else changed. Picture: `docs/progress/plots-checks-cliffs/a8-three-faults.jpg`.

## v1.344 · Added pieces and paving stay
**What was wrong (A7).** The planner closes odd corners in two ways: a small piece added to a house, and a strip of paving between two houses.
Both were in the plan you approved and gone at the next redraw, because approving a drawn shape stored only the houses. In the test town all
3 added pieces were lost, and 44 strips of the 394 that lay in the plans.

**Now both stay.** An approved house is stored with its added pieces and with the paving that lies against it, so they are there after a new
lane, a new day, a save and a load. Ctrl+Z and Ctrl+Y bring back the same pieces and the same paving. Binning a shape takes its paving with it,
and taking one house back takes the paving between it and its neighbour. If a new lane makes a house turn round, a piece that would stand in
front of its new door goes. The step an undo keeps costs half a thousandth of a second more on a late town.

**Tests:** story 9 (real clicks: approve, undo, redo, a new lane, bin another shape, four days, save and load, another lane), 8 new rule checks
in `fixed_plots_test.gd`, and the picture check on a late save (25 changes, 3,217 houses looked at, none wrong). Picture:
`docs/progress/plots-checks-cliffs/a7-added-pieces.jpg`.

## v1.343 · The same houses, whichever way a lane is drawn
**What was wrong (A6).** The same lane gave a different number of houses depending on which end it was drawn from, and a loop drawn before
its road gave far fewer than one drawn after it. A shape on both sides of a side lane: 10 houses with the lane drawn inwards from the main
road, 4 with it drawn outwards. Two reasons: the lanes were cut out of the shape in the order they were drawn, so a lane that did not yet
touch the edge left a row of holes; and a house at the rim of a hole had 0.3 m less room than one at the edge.

**Now** the ground is cut from the edge inwards, whatever was drawn first, and a hole's rim gives the same room as an edge. That lane gives
10 and 9, and a loop 21 and 23 (before 11 and 13). In 216 made-up layouts, each drawn three ways, the count differed by five or more in
31 of them; now in 1 (a grid of lanes, 22 against 27). There are also more houses: 3,450 where there were 3,159, most of them round loops
(11 a loop before, 22 now) and along lanes that touch nothing (4 before, 9 now). A tick of a shape takes about 4% longer, for 9% more houses.

**Ctrl+Z on a bend.** While testing this I found that approving a plan and taking it back lost a house or two where the row lies on a bend: "something
else has its ground now", though nothing had changed. Undo and Redo now only ask about what came since that step.

**The game no longer crashes as it closes.** Every version since v1.216 stopped with an error after the window had gone (you would not have
seen it, unless Windows wrote a crash report). Found by the new test runner (A4).

**Tests:** stories 1 and 2 of the drawn plots review are in the game (`tools/run/stories.sh`), and `godot/tests/qa/layouts.gd` measures any
number of made-up layouts. Pictures: `docs/progress/plots-checks-cliffs/a6-lane-direction.jpg`.

## v1.342 · New game starts clean
**Menu, New game now gives a clean island.** (Plots, checks and cliffs plan, A3.)

![A late town, then New game before and now](../docs/progress/plots-checks-cliffs/a3-new-game.jpg)

- **What used to stay from the old town:** the garden walls, the date palms, the scaffold of houses being built, ground cleared with
  Change plots, a half-drawn breakwall or lane, the levels of a raised piazza, sea rocks taken away for a quay, and the boats' map
  with the old piers in it.
- **One list.** What a new game puts back stands in one file, `scripts/new_game.gd`. Loading a saved game uses the same list first.
  Whoever adds something the game remembers adds it there: to `forget()` for the rules, to `FIELD` for the town, to `strip()` for
  things that stand on the map.
- **Also in ordinary play:** when a house goes while it is still being built, its scaffold now goes with it. Before, it stood there
  by itself until its time was up.
- **The test:** `tests/qa/new_game.gd` plays a town for 106 days, uses every other building tool on it, starts a new game and compares
  1,357 things with a first new game: every remembered value, every drawn thing. Before the change about 20 real things were left
  over. Now none.

## v1.341 · A house always takes its new trade colour
Plots, checks and cliffs run, A2.
- **A house that changes its trade always changes its colour.** The label that decides whether a house is drawn again held only the first letter of the trade,
  so woodcutter to winemaker, fishing to fibre gatherer, clay digger to cloth worker and shop to shellfish looked like no change. It holds the whole word now.
- The other cut-short parts of that label (wealth, stone, roof) never shared letters. They are whole words now too, so that a new one cannot.
- What a house is built from is worked out in one place, `house_spec` in `plot_field.gd`, and kept beside it (`house_drawn`), for the picture check of A5.
- **Checked:** `tests/qa/house_colours.gd` changes six houses between every pair of trades with the same first letter, and between poor, middle and rich: all are
  drawn anew in the right colour. With the old label 48 of them are not. Picture: `docs/progress/plots-checks-cliffs/a2-trade-colour.jpg`.

## v1.340 · Ctrl+Z keeps homes with families
Plots, checks and cliffs run, A1. In the Plots tool:
- **Ctrl+Z never takes a home with a family in it**, and never a cottage that came up by a cistern. It takes back only the houses that very step approved, and
  only the empty ones: they are planned again. It used to put the whole list of approved houses back as it was, so everything that came since went.
- **A house comes back, with Ctrl+Z or Ctrl+Y, only where its ground is still free:** no lane, piazza, building (one still going up counts) or other house
  on it. An added piece or a strip of paving whose ground is taken goes on its own; the house stays.
- The game says what happened: "Undone. 2 homes have families, so they stay.", "1 house does not come back: something else has its ground now."
- A new shape never gets the number of an old one whose homes stayed.
- `plot_draw.gd` (`undo_step`, `redo_step`, `told`), `plot_field.gd` (`zd_ground_free`), words in `data/plot_draw.json`.
- **Checked:** new rule test `tests/plot_draw_test.gd` (32 checks), and stories 3, 4, 5 and 10 of the drawn plots review played in the game with real clicks
  (`bash tools/run/stories.sh 3,4,5,10`): all four fail on v1.339 and pass now. Picture: `docs/progress/plots-checks-cliffs/a1-undo-keeps-homes.jpg`.

## v1.339 · Carts show their load
- **What a cart carries is seen in it**, and roughly how much: empty, small (up to a third of a full cart), medium (up to two thirds) or full. 23 goods, each
  with a look of its own: barrels for wine, jars for oil, tubs for salt, open sacks of grain, and so on. It goes out loaded, is emptied half way through its stop
  and comes home empty. One cart in three still has its cover; the load is seen at the ends (Adam's pick). Mules are left as they were (his pick).
- Drawing only: `scripts/cart_loads.gd`, numbers in `data/cart_loads.json`. The pieces are the kit's own props, one MultiMesh for each kind, made when first wanted.
  The two loads painted into `cart.res` are gone (8,807 triangles near, from 13,266).
- Carts to a house going up, or to a new town's site, are told only "materials" by the rules: they show stone or wood (always the same one for one house).
- **Checked:** `tests/cart_loads_test.gd`; in the game with carts put on the lanes by hand (the test town has none of its own), with the simpler renderer. **Not** checked
  on a late save. Picture: `docs/progress/people/v1339-cart-loads.jpg`.

## v1.338 · The new carts
- **New mule carts**, in place of the angular ones, at the same size: grey weathered planks with curved sides, spoked wheels with iron tyres, tool box and
  chain, and the new mule in a collar and harness. The wheels turn with the ground (a third of a turn a stride).
- **Three kinds from one model**, picked at random: open with sacks and lemons, open with barrels and crates, and covered with patched canvas. What a
  cart does not have is folded away in `shaders/cart.gdshader`. The load shown is not yet what the rules say it carries.
- 13,266 triangles near (all three kinds together), 3,163 far (the old one had 1,314). `kit/people/cart.res`, `cart_c/_n.webp` (3072 wide). `--oldmule` brings
  the old mule and cart back.
- **Checked** in the PC renderer in a small scene (walking, standing, near and light versions), and in the game on Porto Vecchio's piazza with the simpler renderer
  only: the cloud machine ran out of memory with the full one. **Not timed** on a late save, and not looked at on a slope.
- How they were made: `tools/kit/people/new/README.md`. Picture: `docs/progress/people/v1338-carts.jpg`.

## v1.337 · The new mules
- **New mules**, in place of the angular ones: a modelled animal with a painted coat, upright mane, harness, saddle cloth, canvas bags, a
  roll on top and a lead rope. Four coats and four canvases. A four-beat walk in 16 moments, blended as the people's is.
- Drawn as the people are (`near_m`, light figure beyond it, light figure's shadow): 7,281 triangles near, 1,593 far (the old one had 786).
  `kit/people/mule.res`, `mule_c/_n.webp`, `shaders/mule.gdshader`. `--oldmule` brings the old one back. Trips and rules unchanged.
- **Checked** in the PC renderer on Porto Vecchio's piazza, standing and walking, near and at 18 m. **Not timed** on a late save.
- **What falls short:** his muzzle is a little long and plain close up (Adam: fine zoomed out); he carries the same full load both ways.
- How he was made: `tools/kit/people/new/README.md`. Picture: `docs/progress/people/v1337-mules.jpg`.

## v1.63 · Lateen boats: leudo, tartana, sailing gozzo (11 Dec 2026)
- Three new Blender boats from branch `kit-boats` (notes `tools/kit/props/BOATS.md`, list
  `data/kit_boats.json`, read by `prop_kit.gd`), on display in the harbour; nothing in the game uses them yet:
  a **leudo** (15.1 m coastal trader, barrels and sacks) moored along the quay west of the gozzi, a
  **tartana** (13.5 m fishing boat, nets heaped aft) at anchor offshore, a **sailing gozzo** under sail
  out on the water, and one sailing gozzo hauled out on the quay with its sail furled.
- Each `.glb` has the nodes `Afloat` (sail furled), `Sailing` (sail set) and `Beached`. New material slot `Sail`.
- The sailing gozzo is in the sea's boat list so the water is cut out inside its open hull; the
  decked boats need no cut-out. All three afloat boats ride the waves like the gozzi.
- Views `boats-lateen`, `boats-leudo`, `boats-tartana`, `boats-sailing`; pictures in
  `screenshots/review/v1.63-boats-*.jpg`.
- **Size: `godot-web/index.pck` is now 102.7 MB = 97.98 MiB, under GitHub's 100 MiB per-file limit with
  about 2 MB to spare.** (The 99.4 MB noted for v1.62 was 94.8 MiB; the limit is in MiB.)

## v1.64 · Smaller download (same game) (11 Dec 2026, island run chunk S0)
- **Textures import lossy.** Every texture outside `screenshots/` (95 files: `textures/`, and the extracted
  textures of the dockhouse, harbour kit, boats and textured props) now has `compress/mode=1` (lossy WebP) and
  `compress/lossy_quality=0.85` in its `.import` file. Before, all 95 were lossless (`mode=0`); 11 ground textures already were lossy.
- **Left out of the export** (`exclude_filter` in `export_presets.cfg`): `kit/props/textured/*_far*` (unused, see
  `claude/engine-facts.md`) and `tests/*`.
- **Size:** `godot-web/index.pck` 102,736,556 → 51,566,464 bytes. `index.wasm` is 39.5 MB and does not change.
- **New checking tools:** `tools/run/tests.sh` runs every rule test; `node tools/run/web_check.cjs OUT.png [seconds] [w] [h]`
  serves `godot-web/` and opens it in headless Chromium (software WebGL; allow about 200 s) and saves a picture.
- **Any new texture** must get the same two import lines, or it goes in lossless.

## v1.65 · The island: Capraia (11 Dec 2026, island run chunk I1)
- **Ground file:** `data/islands/capraia.bin` = three float32 grids of 385 x 385 points (1 m apart, +-192 m): height
  before terraces (under 0 at sea), how terraced (0 to 1), metres to the coast (+ on land). Made by
  `python3 tools/island/make_island.py tools/island/capraia_source.json` (needs numpy, scipy, Pillow), which also
  writes the map picture `docs/progress/island-capraia-map.png`. Change the source numbers and run it again to
  reshape the island; `scale` there is the one number for its size.
- **`scripts/island.gd`** (`class_name Island`): reads the file; `parts(x, z)`, `coast(x, z)`, `seaward(x, z)`,
  `resources(kind)`. `data/islands/capraia.json`: start view, tiles, crag and boulder tries, sites, resources, signs.
- **A fourth ground, `island`** (`PlotField.LANDS`). `PlotField.valley_parts` hands over to `Island.parts`, so
  everything written for the valley (terraces, walls, vines, crags, ground cover, shore map, sea) runs on the island.
  `PlotField.CUT_HALF` is now a variable (192 on the island, 140 elsewhere); `ground_cover.gd` uses it too.
- **`main.gd`:** `_island_ground` (48 m tiles; each has a far copy of 4 m squares swapped in beyond 560 m by Godot's
  visibility range; open-sea tiles are skipped; one flat sea bed), `_island_boulders`, `_island_marks` (signs, rings,
  woods tint). Crags are tried all over the island. The camera's furthest zoom is `camera_far` (620 m).
- **The game opens on the island** (no flags, or `--play`). `--valley` keeps the valley; `--island` picks the island in
  the test field. Springs: `households.json` → `springs.island`. Scripted game on the island: `play.json` → `test_island`.
- **Ready-made town:** layout `island_town` in `plots.json` (Test tools → Island town).
- **Flags:** `--island`, `--nomarks`, `--coarse=N` (far tiles from N metres, to check them). `--timing` now also
  prints `Start-up:` and `Island ground:`.
- **Fixed views:** `tools/run/island_views.sh OUT [browser|pc]` (ten views, with the test town and four services).
  Others: `tools/run/shot.sh OUT flags...` (any pictures), `tools/run/sheet.py` (contact sheet).

## v1.66 · New screen layout (11 Dec 2026, island run chunk U1)
- **What:** the game's screen is now `scripts/game_ui.gd` (class `GameUI`, a CanvasLayer above the old one), built by code from `data/ui.json` (colours, sizes, names, help text, need groups, tools).
- **Layout:** top bar (version, Coin, Families, Water, Food, Fuel, Faith with hover detail, clock, Menu, Test tools); goal card top left; tool bar bottom centre (Roads, Approve plots, Build, Functions, Boxes view) with a strip above it for the chosen tool; a message line above the strip; the house and service pop-up is placed beside what was clicked (`PlotField.popup_at`).
- **Old controls:** still built by `main.gd` `_ui()` and `plot_field.gd` `_ui()`, hidden in the game until **Test tools** is pressed (`GameUI.set_test`). With game rules off they show as before.
- **New in the rules' UI:** clicking a placed service with Functions chosen opens a pop-up with "Take it away" (refunds the coin).
- **Flags:** `--testtools` (start with test tools open), `--tool=draw|approve|place|use`, `--hover=coin|families|water|food|fuel|faith` (for pictures), `--uicheck` (prints `UI check at W x H: N parts looked at, F faults`), `--ui` with `--shots` keeps the screen in pictures.
- **Checks:** `tools/run/ui_shots.sh OUT` takes four states at three window sizes; `tests/ui_test.gd` checks contrast and data. Because the project stretches a 1600x900 canvas, the screen is laid out the same at every window size and only scales.

## v1.67 · Icons and build cards (11 Dec 2026, island run chunk U2)
- **Icons:** `ui/icons/*.png` (8 top-bar icons 96x96, 13 cards 256x192), listed in `data/icons.json`; rendered by `tools/kit/props/icons.py` (models for icon-only things in `icon_models.py`; notes in `tools/kit/props/ICONS.md`; contact sheets in `screenshots/icons/`). `ui/icons/master/` holds see-through masters and is skipped by Godot (`.gdignore`).
- **In the game:** `GameUI.icon(name)` and `GameUI.set_icon(button, name, width, top)`. `data/ui.json` `icons`: `on`, sizes (`bar`, `bar_item`, `card`, `card_text`, `job`), and which picture goes with which placeable thing (`cards`) and house function (`jobs`).
- **Import:** the icons are stored lossless (they are 1.25 MB in all and UI pictures show lossy marks); this is the one exception to the lossy rule for new textures.
- **Flag:** `--noicons`.

## v1.68 · The well founds a town (11 Dec 2026, island run chunk W1)
- **Rules:** `scripts/towns.gd` (class `Towns`, no drawing), numbers in `data/towns.json`. The service named there as `well` (still `fountain` in `households.json`, shown as "well") founds a town. `Towns.stall_check` (stalls only on a piazza), `remove_check`, `town_at`, `town_of`, `families`, `look_for`, `looks`, `piazza` (the keep-out outline).
- **Placing:** `PlotField.place_service` asks `Towns.stall_check`; `service_keep` gives the ground kept free of houses (the piazza for a well); `ground_cover.gd` wears the piazza bare.
- **Drawing:** `PlotField._draw_well` instances `kit/props/wells/well_N.glb`, swaps the apron surface (material name `Paving_*`) for the piazza paving material, and lays the piazza as rings on the ground. `_paving_mat` builds the paving from `shaders/ground.gdshader` (new uniform `vertex_shade` multiplies baked vertex shading in); `paving_hook` lets `main.gd` keep the parallax mode in step.
- **Models:** five wells with their notes in `tools/kit/props/WELLS.md`, built by `tools/kit/props/wells.py`, manifest `data/kit_wells.json`, renders in `screenshots/wells/`.
- **Flags:** `--notowns`, `--welllook=0..5`. Test tools: **Well look**.
- **Tests:** `tests/towns_test.gd`. The scripted game (`--playtest`) now places the well first.

## v1.69 · Woodcutters and quarries (11 Dec 2026, island run chunk A1)
- **Rules:** `scripts/trades.gd` is now general over goods. `Trades.can(trade, shore, near)`; `near` = metres to the edge of the nearest woods / stone area (`PlotField.near_dists`, from the island's resources). `Trades.supplies(trade, near)` = families one family of the trade supplies. `Trades.work` returns, besides the old fish fields, `supplied` ({need: {family: from}}), `goods` (counts per good) and `made` (stored goods per day). `Trades.stock`, `Trades.day(work)`, `Trades.reset()` keep the town's stone.
- **Data:** `trades.json` (`woodcutter`, `quarry`, `wood_store` as a stall for `wood`, colours, door props), `uses.json` (the two functions), `play.json` (`functions`, and `test_island.trades` for the scripted game).
- **Game:** fuel comes from `supplied.fuel` only where the ground has woods (`PlotField.wood_rules()`); stone joins the stock on rent day; **Stone** on the top bar; `wood_lines()` / `stone_lines()` feed the hover panels; `_draw_trade_props()` puts a log pile or stone stack by the door.

## v1.70 · The store house (11 Dec 2026, island run chunk A2)
- **Rules:** `trades.json` `stores` (`store_house.supply_reach`, `loose_stone`). `Trades.work` builds `out.stores` ([{service, stock, passed, links: [{stall, effort, on}], carriers}]); producers prefer a store in carry reach; step 2b shares each store's goods among its switched-on stalls. A service dict may carry `off`: the positions of stalls the player switched off for that store (kept in `saved_services`).
- **Game:** service `store_house` in `households.json` (prop kind `hut`, drawn by code in `services_changed`), cost in `coin.json`, card icon in `ui.json`. `_fill_service_popup` lists the store's stalls with switches (`Supply_<n>` buttons). `--pick=x,z` opens a placed thing's pop-up when one stands there.
- **Scripted game:** places a store house; the script adds the coin when the purse is short and says so.

## v1.71 · Needs that bite (11 Dec 2026, island run chunk A3)
- **Coin:** `coin.json` gains `stone_costs` and `upkeep`. `Coin.cost_stone`, `Coin.price` ("120 coin + 6 stone"), `Coin.upkeep(kinds)`, `Coin.rent_day(fams)` (rent in, upkeep out, never below 0); `Coin.kept` = kinds of the placed things, set by the game before each tick. `cannot_afford` / `pay` also look at the stone in `Trades.stock`.
- **Chapel:** service `chapel` in `households.json` (stand-in drawn with the `hut` prop), in `play.json` `services`, card icon in `ui.json`.
- **Test:** `tests/coin_tuning_test.gd` plays a plain game by sums and prints one line a rent day.

## v1.75 · A second town (11 Dec 2026, island run chunk T2)
- **Rules:** `scripts/founding.gd` (`Founding`: `new_site`, `wants`, `deliver`, `done`, `settlers`, `found`, `move`, `eat`); numbers in `towns.json` `founding`. `Towns.wells` skips a service that has `site`. `Play.origins` and `Play.blocked` make later towns fill from their own wells and keep families off a site's plots. Tests: `tests/founding_test.gd`.
- **Separate towns:** `PlotField.households_town` marks houses and services with `town` when there are two wells; `Households.house_efforts` and `Trades.work` then let a family use only its own town's services.
- **Game:** `PlotField.place_service` gives a later well a `site`; `sites_day` (each rent day) carries and founds; `site_connected` asks the lane graph; `jobless_homes`, `_move_settlers`; `_draw_town_site`; `town_lines` for the well's pop-up.
- **Scripted game:** `--town2` (and `--town2=site` to stop while it is a site); `play.json` `test_island.town2`.

## v1.74 · Boats and building sites (11 Dec 2026, island run chunk C1)
- **Rules:** `scripts/boat_routes.gd` (`BoatRoutes.plan`, `clear`, `state`, `at`): where a boat is at each part of the day; no drawing. Numbers in `trades.json` `boats.sail`. Tests: `tests/boat_routes_test.gd`.
- **Drawing:** `PlotField._draw_boats` gives each boat a mooring and a spot; `_sail_boats` moves them every frame by `day_phase()` (`Coin.clock` over the rent day); `Sea.set_float_base` lets a moved boat keep riding the sea. `_start_site`, `_show_site`, `_build_sites` draw a building site over a house built on a family's arrival (`play.json` `building`); the finished house is hidden until the site is done.
- **Clock:** with the game rules on the top bar shows `PlotField.day_hour()`.
- **Flags:** `--nosail`, `--nostages`, `--dayphase=0..1` (sets the part of the day for pictures), `--stagedemo` (three houses part built), with `--frames=N` for pictures a second apart.

## v1.73 · Harbour pieces (11 Dec 2026, island run chunk B1)
- **Data:** `data/harbour.json` (snap distance, deck height, the dock's chain of pieces, dockhouse level prices, `landing_within`). Services `dock`, `slipway`, `dockhouse` in `households.json` carry `shore: true` and `harbour`; `boat_house_tall`, `boat_house`, `olive_press` carry `building` (a name in `main.gd` `EXTRA`) and `half` (footprint). `services.building_drop` and `building_min_y` limit where a building may stand. `trades.json` fishing `feeds_no_dock`; `stores.dockhouse`.
- **Rules:** `Trades.supplies` reads `near.landing` (a dock or slipway within `landing_within`); `PlotField._near_with_landing` fills it. A dockhouse is a store (`Trades` stores step).
- **Drawing:** `PlotField.shore_snap`, `_draw_harbour` (kit pieces from `kit_dock.json` and `kit_dockhouse.json`); `building_hook` lets `main.gd` build an `EXTRA` building with `_extra_one` on a stone footing.
- **Screen:** build cards wrap to two rows over `ui.json` `icons.cards_per_row`. The three buildings borrow the home and store-house pictures.
- **Scripted game:** `play.json` `test_island.harbour` and `.buildings`; for a building the script looks round for the nearest spot that is allowed.

## v1.72 · The function brush (11 Dec 2026, island run chunk A4)
- **Rule:** `Uses.brush(houses, at, radius, use)` → `{set, skipped, why}`; uses `Uses.choose`, so each trade's ground rule applies.
- **Game:** tool `paint` with `PlotField.brush_use`; `paint_use()` on drag, `end_stroke()` on release (one `refresh()`); the preview ring takes the function's colour. `GameUI` Functions strip: `One house` and `Brush_<function>` buttons (names from `uses.json` `brush`).
- **Flag:** `--fnbrush=<function>` with `--playtest` drags the brush along every lane at the end of the scripted game.
- **Tests:** `tests/brush_test.gd`.

## v1.76 · Towns truly separate (11 Dec 2026, weekend run chunk F1)
- **Books:** `Towns.books` (`scripts/towns.gd`): one Dictionary per town, by town id: `purse`, `stock`, `goal`, `goals` (which list), `last_rent`, `last_upkeep`, `kept`, `rent_days`, `grow_t` (arrival clock), `due` / `food` / `moved` (settlers), `founded`, `from`, `name`, `at`. `Towns.book(id)` (-1 = the town shown), `open_book`, `close_book`, `ids(founded_only)`, `next_active`, `name_for`, `nearest_id`, `well_of`, `looks_by`. `Towns.active` = the town the top bar shows.
- **Old names still work:** `Coin.purse`, `Coin.goal`, `Coin.kept`, `Trades.stock` and friends are now properties that read the shown town's book, so one-town code and the old tests are unchanged. Functions take a town id where it matters: `Coin.pay(kind, tid)`, `cannot_afford`, `refund`, `rent_day(fams, tid)`, `check_goals(fams, tid)`, `goals_of(tid)`, `Trades.day(w, tid)`. `Coin.day_due(seconds)` is the island's one day clock.
- **Belonging:** a plot's town is recorded when it is approved (`Play.approved_town`, `Play.plot_town`) by `PlotField.owner_town(at, with_sites)`: least walking effort along the lanes from each well, else the nearest well. It never changes. Houses carry `town`; so does every placed thing (set in `place_service`, which also decides who pays).
- **Per-town days:** `PlotField._households_turn` runs `Trades.work` once per town with that town's houses and buildings (`trade_by`), and `Trades.merge` puts them together for drawing (`trade`). `fams_by`, `town_sum` (a `Households.summary` per town). `Households.house_efforts` filters services by town whenever a house has one.
- **Arrivals:** `Play.settle` takes `{town id: families}`; waiting and room are per town (`Play.waiting_by`, `room_by`; `Play.waiting` / `room` are the sums). `PlotField._play_tick` gives each town its own wait from its own needs; `PlotField.arrive({tid: n})`.
- **Founding:** `Founding.found(book, jobless)`, `move(book, ...)`, `eat(book, ...)`; a site records `from` (the founding town = the town shown when the well was placed); `sites_day` takes stone and coin from that town's own book.
- **Screen:** `GameUI.town_btn` (`Bar_town`) shows the town and switches to the next (`PlotField.show_town(tid, jump)`; `main.gd` supplies `jump_to`). `PlotField._follow_camera` changes the shown town when the middle of the view comes nearer another well; a click on a house or building shows its town. `PlotField.shown()`, `shown_fams()`, `shown_trade()` feed the bar and hover panels.
- **Data:** `coin.json` `goals_later`; `towns.json` `name_within`, `founding.start_purse`; `islands/capraia.json` `sites.*.town_name`.
- **Tests:** `tests/separate_towns_test.gd` (32 checks); `founding_test.gd` updated to the book form. Scripted game: `--playtest --town2` now prints each town's purse, stone and goal, checks no first-town house changed town, and runs a rent day in both.

## v1.77 · Time and coin (11 Dec 2026, weekend run chunk F2)
- **A day is 210 seconds at "slow"** (three and a half minutes; it was 30). One number, `coin.json`
  `rent.every_seconds`, is the day for everything: rent day, the top bar's clock, the boats and now the sun.
  "Fast" is still 4 times quicker, "paused" stops it.
- **The sun follows the day clock in the game.** `Coin.hour(phase)` gives the hour for a part of the day: the
  working day runs 07:00 to 18:12 over the first 88% of the day, then a quick night (25 s at slow) that ends at
  dawn exactly as rent comes in, so the sun never jumps. `main.gd` moves the sun when the hour has moved by
  about a minute. Pictures (`--shots`) keep the fixed afternoon sun unless `--sunclock` or `--dayphase=0.4` is
  given; `--fixedsun` or `day.sun_follows` false turns it off in the game; the test tools have a tick box.
- **Boats** sail by parts of the day, so with the longer day a gozzo takes about 46 s for its 55 m run out
  (about 1.2 m a second, a rowing pace); it was under 7 s.
- **Families and houses** are slower to match: 40 s between families at the plain pace (20 s when every need is
  met), 40 s for a house to go up.
- **Coin:** a town now costs coin to run: 0.6 coin a family each day, and 0.7 more for each family past 12
  (`Coin.upkeep_town`). It is taken with the buildings' upkeep on rent day and shown apart in the coin hover.
- `tests/coin_tuning_test.gd` now plays 8 more days after the third goal and fails if the best of them brings
  more than a fifth of the dearest building's price.
- The scripted game takes `--coindays=N`: it lets the game's own clock run N days and prints the coin curve.

## v1.78 · A slimmer Build strip (11 Dec 2026, weekend run chunk F3)
- **Build is one slim row of groups** (`ui.json` `build_groups`): Town and water, Food and market, Work and
  stores, Faith, Harbour. Clicking a group opens only its cards, above the row; clicking it again closes them.
  Picking a card closes the cards, so while you place there is only the slim row and the hint line.
  `GameUI.build_groups()` gives the groups with this game's placeable things; a thing no group names goes to the
  group marked `rest`.
- **Approved plots are never taken silently.** `PlotField.place_service` now looks for approved plots with no
  house yet under the building's kept-clear square (`approved_under`). If there are any, nothing is placed and the
  hint says how many plots it would take. A second click within 3 m of the same spot agrees: the building goes up
  and those plots lose their approval (`Play.unapprove`). Plots that are only outlined, not approved, are taken
  as before; a plot with a house was already refused.
- Pictures: `--group=work` opens a group's cards; `--plotcheck` (with `--playtest`) tries a store house on an
  approved plot, beside it, and on it again with the player's say-so, and prints the approved count each time.

## v1.79 · Blender buildings (12 Dec 2026, weekend run chunk F4)
- The store house, the chapel, the stages of a building site and the staked-out site of a new town are now
  Blender-made models in `godot/kit/props/buildings/` (list: `data/kit_buildings.json`; how they were made and how to
  place each piece: `tools/kit/props/BUILDINGS.md`; script `tools/kit/props/buildings.py`). `prop_kit.gd` reads the
  list like the other kits.
- **Building sites** (`plot_field.gd _kit_site`): footing pieces along each wall, wall courses 1 m high added as the
  walls rise, scaffolding with a ladder on the front, roof timbers, and builders' props. `play.json building.kit` =
  false gives the code-drawn boxes back.
- **Town site** (`_draw_town_site`): sixteen stakes with rope round the ring, the well shaft, a stone heap that grows
  in three steps with the stone carried, and a coin chest once coin has come. `towns.json founding.kit` = false gives
  the old one back.
- **Two churches are placeable**: the rustic church and the church (Build → Faith). They are whole buildings with
  their own stone base (`own_base`), kept clear of houses by `half`. No rule uses them yet beyond what a chapel does
  (G5 makes the church a level-3 need).
- **A church stands on a terrace.** A 20 m church found no ground level enough near the cove, so the churches accept
  a 6 m fall (`drop`), are set with the door end at ground level, and get a plain code-drawn stone terrace under the
  low side (`terrace`). The terrace is the one code-drawn part left.
- Measured while wiring (also in `claude/engine-facts.md`): Godot's glTF import leaves "vertex colour as albedo" off
  for the material on a mesh's first surface; `prop_kit.gd` sets it on every material after loading.

## v1.80 · Shellfish (12 Dec 2026, weekend run chunk G1)
- A second catch: **shellfish** (mussels and scallops). `trades.json` has a `shellfish` trade and good; a house within
  45 m of the sea and of a marked shellfish spot can be made a shellfish family (teal in the boxes view, a lobster pot
  by the door). It feeds 4 families through a **shellfish stall** (Build → Food and market).
- Shellfish is a food of its own. `Trades.work` now keeps, per family, which goods it had that day (`had`), and sells
  food in two passes: first every family in reach gets one food, then what is left goes round as a second kind. G7
  uses this for "two kinds of food".
- The stall shows Blender-made trays of mussels and scallops (`display_shellfish`, from the second model pack,
  `data/kit_buildings2.json`), one tray from 1 in stock and a second from 5.
- Three shellfish beds are marked on Capraia. Tests: `trades_test.gd` (shellfish made, sold, counted apart from fish).

## v1.81 · Lemons (12 Dec 2026, weekend run chunk G2)
- **Lemon terraces** are a marked resource on the sunny east slopes (two on Capraia). A house within 70 m can be made
  a **lemon grower** family (`trades.json`): it feeds 6 families beside the terraces, down to 3 at 70 m, through a
  **lemon stall** (Build → Food and market). Lemons are a third food, counted apart from fish and shellfish.
- **The lemon trees are PLACEHOLDERS**, as asked: a plain brown stick with a small green blob, drawn by
  `_placeholder_lemon_trees()` in `main.gd` as two batches named `PLACEHOLDER_LemonTreeSticks` and
  `PLACEHOLDER_LemonTreeBlobs`. Their numbers are in the `placeholder_lemon_trees` block of the data;
  `--nolemontrees` leaves them out. They are the only trees in the game.
- The stall's fruit baskets fill with its stock (the market pack's `display_fruit`, Fill0 to Fill2).

## v1.82 · Wine and the osteria (12 Dec 2026, weekend run chunk G3)
- A house within 70 m of worked vine terraces can be made a **winemaker** (`trades.json`): its ground floor is the
  cellar, shown by a Blender-made **cellar door** with casks and demijohns on the house front (`props.winemaker`,
  `face` = true turns a piece to look straight out from the wall).
- Wine is a good that meets a need of its own, `osteria` (a level-3 need from G7 on). It is sold at the **osteria**,
  a placeable building (Build → Food and market) that **fronts the piazza**: it stands just outside the paved ring
  and is turned to face the well (`Towns.fronts`, `front_town`, `front_check`; `towns.json fronting`). A plain home in
  reach gives the innkeeper, as a stall's seller.
- The osteria is a Blender model from the second pack (`data/kit_buildings2.json`, notes in
  `tools/kit/props/BUILDINGS2.md`): ochre plaster, a vine pergola over a terrace in front, its own stone base.
- `Trades.work` now supplies needs other than food from goods (`supplied`), and `other_goods_lines` words them.

## v1.83 · Clothing, a placeholder chain (12 Dec 2026, weekend run chunk G4)
- The first two-step chain. A **fibre gatherer** family near the marked fibre field adds 3 **fibre** a day to the
  town's stock; a **clothing workshop** family (any house) uses 1 fibre a day to make **clothing** for 5 families,
  sold at a **clothing stall**. With no fibre in stock the workshop stands idle and its pop-up says so.
- `Trades.work` gained `uses` (a trade takes a stored good from the town's stock), `used` and `idle`;
  `Trades.day` takes what was used off the stock.
- **Everything is marked placeholder**: the names say "(placeholder)", each data entry has `"placeholder": true`, and
  `trades.json placeholders` lists every key and file to change to rename the chain. The keys themselves (`fibre`,
  `clothing`) are only labels inside the game.
- Clothing meets the need `clothing`, which no house asks for until level 3 (G7). J6's trade post can import fibre.

## v1.84 · Church ladder (12 Dec 2026, weekend run chunk G5)
- Faith climbs in three steps: a **shrine** meets it for level-1 families, a **chapel** for levels 1 and 2, a
  **church** (the rustic church or the parish church, both placeable since v1.79) for every level.
- `households.json` gained the need `church` and a level 3 that asks for it; the top bar's Faith number counts
  each family against its own step (`ui.json need_groups.faith`).
- A level-2 house whose needs are all met moves up to level 3 and then asks for a church. For now level 3 asks
  for nothing else new; v1.86 (G7) adds a third food, clothing and the osteria, and the cost of moving up.
- `tests/households_test.gd` checks each step against each level.

## v1.85 · Approval (12 Dec 2026, weekend run chunk G6)
- Each town has an **approval** score, 0 to 100 (`scripts/approval.gd`, numbers in `data/approval.json`), shown in
  the top bar; hovering it lists the parts: needs met, variety of food, the best faith building, wine at the
  osteria, families waiting for a plot, a town that cannot pay its upkeep.
- Approval sets the pace of arrivals: under 35% nobody new comes; from 35% to 100% families come from a quarter
  of the plain pace to twice it. The first families of a town come at the plain pace whatever the score.
- **Leaving is included, gently:** a town under 25% for two rent days running loses one family a day (a family
  with no job first; the first families never leave). `leaving: false` switches it off.
- `tests/approval_test.gd` covers the score, the pace and leaving.

## v1.86 · House levels: homes from stone and wood (12 Dec 2026, weekend run chunk G7)
- **A new home costs the town stone and wood** (`play.json home_cost`: 1 stone and 2 wood; the first 6 families of a
  town build for nothing). The goods come out of the town's own stock when the family arrives. With too little, nobody
  new is housed and the Families and Wood panels say what is missing. Rules in `Play.home_cost`, `home_short`,
  `pay_goods`; the woodcutter now also puts wood in the stock (`trades.json`).
- **Families without work carry the materials.** With fewer than `carriers_wanted` of them a site goes up more slowly
  (`Play.carry_speed`).
- **Houses have three levels** (`households.json levels`). A family moves up when every need of its level is met and
  the town can pay the upgrade in stone and wood (`Households.upgrade_cost`, paid through the `pay_upgrade` call so
  the rules stay apart from the town's books). "food2" and "food3" mean the family ate two or three different foods
  that day (`trade.had`). A house gains a storey per level (`play.json levels_show`).
- The house pop-up says the house's level, what moving up takes, and what the next level asks for. The top bar has a
  Wood number; stone, wood and the four needs show as picture and number only so the bar fits.
- Scripted game: `--play --island --playtest --levels` (works with `--headless`). It prints lines starting `Levels:`.
- **Where this differs from `claude/game-framework.md`:** the framework's level 2 wants bread as one of its two foods,
  pottery and wine, and a market in reach; level 3 wants pottery, linen, olive oil and a piazza. Here level 2 asks for
  any two foods and a chapel; level 3 for three foods, clothing (placeholder for linen), wine at the osteria and a
  church. No bread, pottery, olive oil, market or piazza yet. The framework gives a level-1 house one floor; here
  houses keep the heights the plots give them and add a storey per level. Ground-floor uses and terrace extensions
  by level are not in.

## v1.87 · Town levels: levels, points and perks (12 Dec 2026, weekend run chunk G8)
- **A town has a level, 1 to 5**: Landing, Hamlet, Village, Parish, Borgo (`towns.json town_levels`, from the draft in
  `claude/town-levels.md`). A level asks for a number of families, some of them at house level 2 or 3, and a
  landmark (shrine, chapel, church, dock). Rules: `Towns.level_for`, `level_missing`, `raise`. A town never drops.
- **Each new level gives one development point**, spent on one of six perks (`towns.json perks`). Perks belong to
  the town that took them. Rules: `Towns.take_perk`, `effect`, `yields`, `trim`. Where they bite: `Coin.cost_stone`
  and `Coin.rent_day` (stone cost, running cost), `Trades.work` (`town.yields`), the arrival wait and the cost of a
  home or an upgrade in `plot_field.gd`.
- **The well's look is the town's level** (`plot_field._well_looks`), replacing the stand-in rule by family count
  (which is kept for when `town_levels.on` is false and for the old test switch).
- **The panel is the well's pop-up** (Functions, click the well): the level, what the next one still needs, the perks
  held, and a button for each perk while there is a point to spend. A message appears when a town gains a level.
- Scripted game: `--play --island --playtest --levels --townlevel` prints lines starting `Town level:`.
- **Not from the draft:** piazza size is not a requirement (the piazza is a fixed round one); levels do not unlock
  buildings; the draft's Landing starts with a fishing house and a mooring, here it is simply the start.
- Tests: `tests/town_levels_test.gd` (35 checks).

## v1.88 · Tidy-up (12 Dec 2026, weekend run chunk G9)
- Market stalls stand straight on the piazza's cobbles (`households.json services.stall_pads`); the pad stuck out of
  a sloping piazza as a white block.
- No vine rows inside a lemon area (`ground.json vines.skip_in`), so the placeholder lemon trees have terraces of
  their own.
- Ten new icons rendered from the models (`tools/kit/props/ICONS.md`): shellfish stall, lemon stall, clothing stall,
  osteria, church, and the jobs shellfish, lemon grower, winemaker, fibre gatherer, clothing workshop.
- The town button in the top bar shows unspent development points ("Porto Vecchio +1"); the well's pop-up names
  needs in plain words ("Two kinds of food 0 of 1").
- Earlier in the run, for the same reason: the goal card steps aside under a pop-up (v1.87), short top-bar items
  (v1.86), function buttons without the word "Brush" (v1.83).

## v1.89 · Three islands, one sea (12 Dec 2026, weekend run chunk J1)
- `godot/data/sea.json` places several islands in one sea; `Island` (`scripts/island.gd`) holds one height field per
  island and answers in sea metres. Capraia stays at 0, 0, so everything that was there is where it was.
- Islands other than the one the camera is near are drawn as one coarse piece each (built from the same ground file,
  not a hand-made copy), swapped by `main.gd _far_islands`.
- Tab jumps to the next island, Shift+Tab back, M shows the whole sea; a small map bottom right has a button per island.
- Flags: `--oneisland`, `--isle=NAME`, views `sea`, `isle-<name>`; `tools/run/sea_views.sh OUT`.
- Tests: `tests/islands_test.gd`. Measured facts in `claude/engine-facts.md`.

## v1.90 · Giannutri and Palmaria (12 Dec 2026, weekend run chunk J2)
- Two new ground files, `data/islands/giannutri.bin` and `palmaria.bin`, made by `tools/island/make_island.py` from
  `tools/island/*_source.json`. **Palmaria is a stand-in**: its outline and heights are invented, not traced.
- Each has springs and resources of its own; a first town can be founded on either by building a well on a spring
  while no town exists yet.
- `--playisland=giannutri` / `=palmaria` play the first steps on that island and print PASS.
- Ground maps for the shaders are packed per island (`shaders/isles.gdshaderinc`); plants and wear follow a town on
  any island.

## v1.91 · Founding by boat (12 Dec 2026, weekend run chunk J3)
- `Voyages` (`scripts/voyages.gd`, numbers in `data/boats.json`, tests `tests/voyages_test.gd`): a boat type, a chosen
  cargo of stone, wood, coin and food, and settler families with no job.
- A dock's pop-up has a **Found a town by boat** panel. With a boat loaded, a well built on a spring becomes a site
  supplied by sea (`site.boat`); the cargo leaves the town when the boat sails, and counts toward the site when it lands.
- A well across the sea with no boat loaded is refused with the reason.
- The boat is drawn sailing from the dock's end to the shore by the site (`PlotField._sail_voyages`).
- `--play --island --playtest --playisland=giannutri` founds Giannutri's town by boat from Porto Vecchio and prints
  PASS; `--boatstop` stops it with the boat half way, for pictures.

## v1.92 · Boat routes (12 Dec 2026, weekend run chunk J4)
- `Routes` (`scripts/routes.gd`, numbers in `data/routes.json`, tests `tests/routes_test.gd`): a route is a boat type,
  one good (or coin), a sending town and a receiving town, both with a dock.
- Each rent day a route takes what the sending town has left unsold (or from its stock, above what it keeps) and
  puts it on the receiving town's stall for that good (`Trades` step 2c, `stalls[k].brought`).
- The dock's pop-up lists the town's routes (click one to take it away) and sets up a new one with three buttons.
- The boat is drawn under sail: out from its dock, across, and in to the other (`PlotField._sail_route_boats`).
- `--play --island --playtest --town2 --routes` sets up a fish route between the two Capraia towns and prints PASS.

## v1.93 · Trade post (12 Dec 2026, weekend run chunk J6)
- `TradePost` (`scripts/trade_post.gd`, numbers in `data/trade_post.json`, tests `tests/trade_post_test.gd`).
- A building in Build → Harbour that must stand within 45 m of a dock of its town. Its pop-up has a switch per
  export good and less / more per import.
- Each rent day the town's unsold goods of the kinds switched on are put by at the post; every second day a ship
  calls, buys them and the stored goods above what the town keeps, and sells the imports ordered.
- The ship (the leudo under sail) comes in from the open sea, lies across the end of the dock and leaves.
- `--play --island --playtest --trade` plays four days and prints PASS; `--tradedays=3` stops on a ship day.

## v1.94 · Outposts (12 Dec 2026, weekend run chunk J5)
- `Outposts` (`scripts/outposts.gd`, numbers in `data/outposts.json`, tests `tests/outposts_test.gd`).
- Build → Harbour → Outpost camp, placed at a quarry rock or a wood on an island other than the town's own. It
  belongs to the town shown in the top bar, which needs a dock. Nobody lives there.
- Each rent day a boat ferries families with no job out in the morning and home in the evening; the day's stone or
  wood goes into the home town's stock, and the boat is paid from its purse.
- The camp's pop-up sets the boat and the number of worker families and says what came home yesterday.
- The camp uses the wood store's model for now. `--play --island --playtest --outpost` plays two days: PASS.

## v1.95 · A game you can start (12 Dec 2026, depth run chunk K1)
- `FreshStart` (`scripts/fresh_start.gd`, the plan in `data/fresh_start.json`): a scripted player that starts a new
  game and plays it day by day on the game's own clock. It can only do what a player can do; it has no way to add
  coin, stone, wood or families. `godot --headless --path godot -- --play --freshstart` (or
  `tools/run/fresh_start.sh`) prints each step, one line a town a day, what was reached, the coin curve and PASS or
  FAIL, then quits. `--freshdays=N` stops after N days; `--freshquiet` prints the steps only.
- It writes its curve to `user://fresh_start_curve.json`; `tools/run/fresh_chart.py` draws it.
- **It is the yardstick of the depth run**: every later chunk adds its step to the plan and must leave it passing.
- Rules changed so the game can be played from nothing:
  - Every rent day the town is worked out again (`play.json day_turn`). Before, families were only re-counted when
    someone arrived or something was placed, so a full town stood still and a workshop never noticed new material.
  - Upkeep roughly halved and the town's own cost per family cut (`coin.json upkeep`).
  - Trade post prices are parts of a coin (`trade_post.json goods.<good>.sell`); the ship pays whole coin for the lot.
  - The trade post and the boat routes also take goods that found no stall or sit in a store house.

## v1.138 · Mule stable (13 Dec 2026)
- The mule stable is a Blender model now (was the code-drawn press box): `tools/kit/props/buildings3.py`, list
  `data/kit_buildings3.json` (loaded by `prop_kit.gd`), file `kit/props/buildings/mule_stable.glb` (14,707 triangles,
  1.1 MB, no new textures). From Adam's reference picture cut to his marked footprint: two storeys, three open stalls
  under a timber lintel, plastered hay loft with a hoist, a lean-to on -X with bales and pack saddles. No mules drawn.
- `households.json` mule_stable: `props` = the model, `half` [4.7, 2.7], `own_base` true (the code box is gone).
- Pictures: `screenshots/buildings/mule_stable.jpg`; renders: `python3 tools/kit/props/buildings3_render.py OUT`.

## v1.169 · Plots round the piazza (14 Dec 2026; Adam's item 3, issue 5)
- House plots now show round each well's piazza as they do along a lane. Each edge of the piazza (its natural
  outline, or the round one cut into 16 straight edges) is a frontage: the planner lays a strip of plots facing it,
  0.75 m out, by the same rules as along one side of a lane (widths, depths, shared walls, slopes, the corner
  filling). The frontage is not a lane: nobody walks it and it is not drawn; its plots carry `front`.
- Left without plots: the edges that open to the sea or fall away (6 m out the ground is below the sea or more than
  1.2 m below the piazza: in practice the downhill side), and wherever a lane enters (no plot stands on a lane).
- No plot may cover a piazza, and (new) plots are fitted round every placed building instead of being laid and then
  set aside because a stall or shrine touched them, which left gaps (`fit_round_buildings`). Numbers in
  `plots.json piazza_front`; flag `--nopiazzaplots` = as before.
- `--piazzaplots` checks each piazza: how many edges are open, how many plots face it, none on a piazza or a lane,
  no two plots overlapping; then a brush stroke over them through the mouse's way in approves them. With
  `--piazzanudge` it raises the piazza first. Results: day 12, 3 plots facing Porto Vecchio's piazza (3 of 6 edges
  open, to the sea); after raising it 0.5 m, the same; day 110, 2 and 4 on the two towns' piazzas; the round piazza
  too. Plan views and PC pictures (young and grown town) in `docs/progress/v1.169/`.

## v1.168 · Steeper plots inland, the shore as it was (14 Dec 2026; Adam's item 2)
- The slope rule is split. A plot whose lane edge stands more than 6 m above the sea is inland and may be built on
  ground up to 0.55 m up per metre (narrower, shallower houses from 0.42); nearer the water the limits stay v1.150's
  0.46 / 0.36. Numbers in `plots.json slope.inland` (from_height, steep, too_steep). A plot beside a lane along the
  shore is a shore plot however steep the hill behind it: the hillside gets its houses along lanes that climb it.
- Tall stone bases that face away from every lane (the valley side of a house on a steep hillside) now get a small
  barred vent every 3 m near their top where more than 2.2 m shows, so a tall blank wall reads as a store under the
  house (`plots.json hill.base.back_vent_*`; cellar doors on lanes as before).
- The scripted game draws its lanes along the shore, so its towns do not change (53 houses, all 2.9 to 4.9 m above
  the sea; fresh start PASS with the same purse). `--hilllane[=town]` draws a lane up from a town's well to about
  15 m and along the hillside (`--hillhouses` approves its plots with a family in each, `--hillshots=folder` takes an
  aerial and a close picture): Porto Vecchio's gets 17 plots (6 before), Cala dello Spalmatoio's 37 (37 before: the
  freed spots there did not make room for a whole plot). Flag `--noinland` = as before. Pictures in
  `docs/progress/v1.168/`.

## v1.167 · No sea inside the boats (14 Dec 2026; Adam's item 1)
- Adam saw the sea in the bottom of his gozzo. The water shader could already leave the sea out inside a hull, but only
  the old test scene told it where boats were; the game told it nothing. Now every boat the game floats (fishing
  gozzi, idle moored boats, route boats, exploring/founding/outpost boats, the trading ship: everything that rides
  the sea in `sea.gd`) tells the sea each frame where it is, which way it points, how it rolls and pitches and how
  high it rides; the 32 nearest the camera are used (the shader held 12 before).
- Each boat model gets its own waterline outline, measured once when its first boat is floated: the gozzo's
  watermask (as before), and for the others the widest point of the hull at each step along its length, between
  0.12 m below and 0.18 m above the waterline (up to six models; 29 steps each, spaced to the boat's length).
- On a swell the sea beside and inside a boat is not at the boat's waterline. Each bit of sea is compared with the
  boat's tilted waterline above it: where it stands higher the outline widens (the hull is wider there), where it
  stands lower it narrows, and where it is more than 0.25 m lower the hull is above it and nothing is cut. Numbers in
  `water.json rolling.hulls` (on, most, band_low, band_high, flare, draft, edge_grow; tilt_shift, pitch_shift and
  tilt_grow are kept at 0: moving the outline by the tilt left a wedge of sea cut away beside a rocking stern).
- `--hullshow=folder` puts a gozzo in the harbour, a tartana, a leudo and a gozzo in open water on the sea, the way the
  game floats its boats, and takes a close picture of each; `--nohulls` = the sea as before. Pictures (PC renderer)
  in `docs/progress/v1.167/`: before, the gozzo is full of sea, calm or rolling; after, its floorboards show. The
  tartana and leudo are decked, so no sea showed in them before either.

## v1.166 · Carriers for building sites and boats (14 Dec 2026)
- The placeholder movers (v1.154; Menu: Movers, off by default) now also show the carrying that was not drawn:
  materials from the town's store (its first store house, else the heap at the well) to every house going up; what
  the town's boats landed that day from the dock (or the trading post, for the trading ship's goods) to the store,
  and what they loaded the other way (from the records' route_in/route_out, ship_in/ship_out, founding_in/out); and
  stone and coin carried overland to a new town's site. Each goes by cart, mule or porter like a store's delivery.
  Numbers in `movers.json hauls` (each kind can be switched off).
- `--moverscheck` now counts trips by what they are for. Scripted game, day 130: 103 water/seller, 32 store, 91 to
  the 53 houses going up, 9 boat; 0.27 to 0.44 ms a frame to move them (was 0.25 to 0.46 at v1.154 with fewer).
  Working the day's trips out takes 173 ms when the town changes (128 ms at day 80): a short hitch, once a day.

## v1.165 · Lanes meet the piazza at its corners (14 Dec 2026)
- A natural piazza's outline (v1.151) now knows the lanes. Where a lane crosses its edge, the nearer corner of that
  edge moves along the outline to the crossing; if neither corner can move, a new corner is made there, 1 m out.
  Never a change that leaves it not convex, puts the well within 3.5 m of an edge, or loses more than 12% of the
  ground-made area. A lane that ends just outside and, carried straight on, would reach the edge within 6 m arrives
  there too and is drawn on to the corner (the path as drawn is kept); a lane passing alongside is left alone.
- The ground-made outline is kept (`piazza_base`) and the corners are worked out again from it whenever the lanes
  change, so drawing and removing lanes never wears the piazza down. Saves from before keep their outline as the base.
- The piazza's flight of steps goes down where a lane arrives, if the drop there wants steps; otherwise down the
  steepest side as before.
- Numbers in `towns.json natural_piazza` (meet_lanes, entry_reach, entry_merge, max_loss, entry_bump, lane_corners).
  Flag `--nomeet` = as before. `--cornercheck` (with `--cornerlane=degrees` to draw a lane out from the well, as a
  player would) checks every crossing is at a corner, the outline convex and the area kept.
- Plan views from the game's own data in `docs/progress/v1.165/`: lanes drawn at 0, 60 and 200 degrees (96%, 100%
  and 103% of the area). The scripted town's own lane runs alongside its piazza, so its piazza does not change.

## v1.164 · Town card, store lines, carrying (13 Dec 2026, overnight run, item 10)
- **The well's card (issue 17)** in the house card's style: the town's picture with its level badge, its name, level
  and families; a banner for the next level (amber with how many things it still wants, green when everything is
  there); tiles for its houses at L2+, L3+, L4+ and L5, its families, coin and stone, each edged red until it meets what
  the next level wants; the missing things as short red lines; and a bar per need (the share of families who have it,
  green from 80%, amber from 50%, red below). A second tab, **Piazza and perks**, holds the piazza's height, its Raise,
  Lower and Enlarge buttons and the perks (two to a row; the perk's text is in its tooltip). "Take it away" and "Close"
  share a row. Words in `ui.json house_card.well_words`.
- **The coin tooltip (issue 17)** now says first: "Poor families pay 0 rent: n of your N families are poor", then the
  other bands' rent.
- **Store house lines (issue 15):** each stall in a store's reach says what it got today ("got fish for 30 families
  today"), or why nothing ("nothing today: no plain cloth came into this store"), or that it is switched off, and how
  much more waited for a carrier. Words in `ui.json store_words`.
- **Carrying per good (issue 13):** the carrying tally now counts each good by how it went (its makers' own hands,
  porters, mules, carts) and how much waited; the production screen shows that line for the chosen good under the
  day's summary. Words in `ui.json carry_words`.
- Checks through the clicks: `--wellclick` (the tiles match the town's counts, the second tab opens by a click, the
  card is on screen), `--storeclick` (places a store house, reads each stall's line, switches the first off by a click),
  `--carrycheck` (opens Production by its button, clicks the most-carried good, compares the line with the tally; reads
  the coin tooltip).

## v1.163 · The house card (13 Dec 2026, overnight run, item 9, first round)
- Clicking a house opens a new card, laid out after Adam's mockup ("Borgo house card"): a gold-framed panel with the
  job's picture and a level badge (L1-L5), the house's name, town, level, floors and families, and a banner saying how
  far it is from the next level (amber), that it is ready (green) or that it is at the top.
- Three tabs. **Needs**: the needs of the top family's level, split into *in reach* (water, faith, piazza) and *from
  the market* (foods, fuel, cloth...), each with its picture, a green line saying where it comes from or a red line
  saying why not (issue 10's reasons), and a gold diamond pip; then the families below, only for what they lack; then
  what the next level brings. **Families**: each family's rung, band and pips, what it has and lacks, and the house's
  job, stone and distances. **Function**: the jobs the house can take, two to a row.
- Under the tabs: the next level's cost once, as tiles (amount wanted / held, green edge if the town has enough, red
  if not, with the builders' coin), an L1-L5 ladder (filled up to the house's level, the next edged, later ones
  padlocked), the "upgrade every house automatically" tick box (the game-wide setting, now kept in saves) and one
  Upgrade button, locked with "n needs missing" until the house is ready.
- The card's body scrolls when the screen is short, so the card always stays between the top bar and the toasts.
  Every colour, size and word is in `data/ui.json` `house_card`; the drawing is `scripts/house_card.gd`.
- `--housecard[=folder]`: clicks a house, checks the badge, a row per need, the banner and the Upgrade button's
  state, clicks each tab, checks the card is on screen with no cut text, then clicks Upgrade on a ready house and
  checks it moved up one level; pictures of each tab go to the folder. Pictures in `docs/progress/v1.163/`.

## v1.162 · Cloth, clothes and luxuries on the stalls (13 Dec 2026, overnight run, item 8)
- Three new table displays in Blender with the textured-cloth method of `linen_bolts_tex` (v1.46; one woven texture,
  colour multiplied into the baked shading), in `tools/kit/props/textured.py`, listed in `kit_textured.json`, files in
  `kit/props/textured/`:
  - `cloth_bolts_tex` (cloth stall): bolts in madder red, saffron, woad green, indigo, walnut, natural and bleached,
    with the weave showing, tied with twine; the top one unrolled over the table's front edge, its folded end hanging.
    580 / 1,452 / 2,256 triangles at Fill0-2.
  - `garments_tex` (clothing stall): folded shirts, skirts and shawls in coloured stacks; a striped shawl over the edge
    at Fill2. 128 / 296 / 986 triangles.
  - `luxury_display` (luxury stall): an open spice chest with a brass band and six spices (saffron, pepper, cinnamon,
    clove, nutmeg, turmeric), green and blue glass bottles with corks, two blue goblets, and lace on a dark board.
    632 / 1,232 / 1,952 triangles. Glass and brass get a little shine (`prop_kit.gd ROUGH`).
- The stalls use them by stock (`households.json services.*_stall.props`), replacing the plain `linen_bolts`.
- `python3 tools/kit/props/textured_render.py stallgoods OUT` renders them from the exported files. Contact sheet and
  close-ups (Blender) and the stalls in the game (PC renderer) in `docs/progress/v1.162/`.
- Honest read: the bolts read best; the garment stacks look a little like books from above (flat folds, dark edges);
  the lace is a plain scalloped mat (no openwork). Picture flags added: `--placelater=kind:x:z,...` (after the scripted
  game, looking round the well for a free spot), `--fullstalls` (every stall drawn full).

## v1.161 · Props put to use (13 Dec 2026, overnight run, item 7)
- Goods props made earlier and never placed now stand by the buildings that use them (`households.json`
  `services.<kind>.props`; `props_about_overnight7`): the **bread stall** shows bread at last (the focaccia display
  with painted textures and the bread display on its table, by stock, and a baker's board beside it); an **oil jar** at
  the oil stall; the **olive mill** in front of the olive press (code-built buildings can now carry props, set on the
  ground); a **wine press** and **amphorae** at the osteria; a **lime bin** at the lime kiln; a **salt tub** at the
  salting house; a **vegetable crate** and a **chestnut basket** at the market stall (no market stall in the scripted
  game, so not pictured). The **charcoal heap** is kept for later (no charcoal burner yet).
- Not placed, and why: the **street steps** pieces have 3 or 6 fixed risers, while the lanes' steps are built by code
  to fit each slope; the **dock end cap** is for a walkway with no head, and every dock ends in a head; the **quay
  corner** needs a built quay, which the island does not have yet.
- `--propcheck` lists the props each such building carries (all present); `--camat=kind,...` (with `--camyaw`,
  `--camdist`) gives one close view per kind for pictures. Before/after in `docs/progress/v1.161/`: the bread, oil and
  wine props read well; the mill, lime bin and salt tub are small from these angles.

## v1.160 · Test tools in one window (13 Dec 2026, overnight run, item 6)
- Adam: the Test tools were "stupidly busy" (a row of look switches across the top, a time strip at the bottom, a
  long right-hand panel mixing game tools and test switches). In the game they are now **one window**, closed by
  default (Test tools button), centred, with a **filter box** and tabs **Look, Sea, Rules, Time, Debug**. Nothing else
  is spread over the game view. The game's own tools (roads, approve, build, functions) are only on the bottom bar.
- `GameUI.build_test_window(sources, exclude)` moves every switch (button or slider) from the old row, the time strip
  and the old panel into the window, so each keeps its handler; the tab is chosen by words in its name, then its tip
  (`ui.json test_window.words`); anything else goes on Debug. `--oldtesttools` keeps the old layout. The test
  scenes (not the game) are unchanged.
- `--switchtest` now opens the window with its button, checks the filter ("sea" leaves 14 switches, all matching) and
  presses every switch in it on and back off: 63 switches, 0 script errors (four rebuild the scene; the test carries on).
- Honest read: some tab choices are by keyword and will be imperfect (a "6" view button sits on Look); the filter
  finds anything.

## v1.159 · Map layers (13 Dec 2026, overnight run, item 5)
- A **Map** button in the top bar (next to Menu) opens tick boxes, like Manor Lords' overlay menu: resource spots,
  springs, reach rings (the old Reach view, all needs), boat courses and sea lanes. State: `MapLayers`
  (`scripts/map_layers.gd`), defaults and names in `data/map_layers.json`. The Test tools switches for reach and
  courses still work; the Map boxes drive the same things.
- **Resources by zoom:** zoomed out beyond `icons_from` (160 m camera distance; fully at `icons_full` 230 m) every
  resource spot shows as a round map icon (the game's own icons from `ui/icons/` where one fits, cut into a disc;
  else a disc in the spot's colour), and the letter signs fade; zoomed in, the icons go and the spot's own look and
  sign carry it. Hover an icon for its name (a crown for a rich spot such as Portoro).
- `--layersclick` presses Map, unticks/ticks each box and checks each layer follows, then zooms out and hovers an
  icon: PASS ("21 icons shown, hover reads 'Stone'").
- Honest read of `docs/progress/v1.159/zoomed-out-icons.png`: reads as a map. Fish, clay, vines and olives have no icon
  of their own yet (plain discs).
- Sea lanes are shown as the boats' courses (the lane grid itself is not drawn).

## v1.158 · How to found a town (13 Dec 2026, overnight run, item 4)
- Adam could not work out how to found a town (he expected to click the boat or the island). Now:
  - **Click a boat of the town's at its dock** (`moored_under`, within 60 px of it on screen): the dock's pop-up opens
    on that boat's page (New town if it is loaded, Boats otherwise).
  - **While a boat is loaded**, a gold "found a town here" sign stands over every free spring of a charted island
    other than the loading town's (`_draw_found_hints`). With the well tool, the ghost over a spring says
    "Click to build here: free: founds a new town." (the ghost now names the price wherever a thing can go).
  - **Click an uncharted island** (the old chart): "Not charted: send a boat from a dock to explore it", and the
    dock's Boats page opens (where the explorers are sent from).
  - The dock's **New town** page starts with a "How:" line. Words in `towns.json founding.how`.
- `--foundclick` goes through the clicks: click the dock, open New town (how-to line there), choose the tartana,
  press Load; count the signs (as many as free springs on charted islands); click the loaded boat (New town page);
  hover a spring with the well tool (the price); click an uncharted island (the message): PASS at day 70 and day 40.
  It found a crash on the way: the mooring code read the boats' list before any voyage had loaded it; fixed.

## v1.157 · Your boats at the dock (13 Dec 2026, overnight run, item 3)
- A boat a town owns but is not using (not fishing, on a route, at a camp, exploring) is now drawn: moored alongside
  the town's dock, the biggest first, alternate sides, from the dock's end towards the shore; what does not fit lies
  at anchor just beyond the dock's end; with no dock, off the boatyard's shore. A boat loaded to found a town is
  moored first with its cargo on deck. They ride the sea like the other boats. Numbers: `boatyard.json moored`.
  Rules: `PlotField.moored_boats()` (owned minus in use, per town); drawing `_draw_moored()` (redrawn only when what is
  moored changes, looked at twice a second).
- Adam's case, `--mooredcheck` (a tartana built and loaded for founding): PASS, the loaded tartana shows at the dock
  with its cargo. Honest read of the picture: the first dock is about 10 m long, so the 18 m tartanas lie at anchor
  off its end rather than alongside.

## v1.156 · Town levels count houses (13 Dec 2026, overnight run, item 2; Adam)
- `towns.json town_levels.count_houses`: a town level's "level 2" to "level 5" numbers count **houses** at that
  level or more (a house's level is its top family's), as Manor Lords counts burgage plots; the total of families
  is still counted. Retuned for the ladder: Village 4 houses at 2+ (as before), Parish 8 at 2+ and 4 at 3+ (was 10
  and 5 families), Borgo 10 at 3+ and 4 at 4+ (was 15 and 5), Città 12 at 4+ and 4 at 5 (was 20 and 5).
- Fresh start: Hamlet day 9, Village day 53, the second town Hamlet day 90: the same days as with families. Parish and
  above are not reached in the scripted game (it is held by the piazza's size), so their numbers are a reasoned
  guess, not measured.
- The town pop-up (the well) says "Houses at level 2 or more: 16; level 3+: 2 ... Families: 48" and the next level's
  needs in houses. `--wellclick` clicks the well as the mouse does and reads its pop-up: PASS.
- Goals by band ("half of them prosperous"): under the ladder the lower rungs meet their easier needs more often, so
  such goals come a little easier; left as they are.

## v1.155 · House levels on a ladder (13 Dec 2026, overnight run, item 1; Adam's rule)
- `Households.house_levels`: a house has one level (its top family's). Its families stand on a ladder below it
  (`Households.rung(level, floor)`: the top family at the house's level, each one below one less, never below 1; a
  level 3 house holds 3, 2, 1), each judged at its own level. `Households.step`: the house is ready when every
  family meets its own level's needs; the player approves (Upgrade on the card, or the well's "every ready house");
  the house pays the next level's goods **once** and moves up; every family moves up one rung; the new storey's floor
  takes a newcomer at level 1. A family that leaves is replaced on its rung. Rent unchanged (by wealth band).
- **Coin for the builders:** under the ladder the lower rungs meet their easier needs, families are better off, and
  the fresh-start town's purse piled up (over 300 coin on 10 days; 6 allowed). Rent stays as it is; instead the house
  also pays its builders once per step: `households.json ladder.coin` 15/30/50/80 coin for levels 2 to 5.
  Fresh start PASS; first level 3 house on day 54 (was 59), first level 4 on day 60 (was 66).
- **Old saves** (v1.141 to v1.154) load: a house with no stored level takes its highest family's level and the ladder
  is rebuilt below it (`Households.house_level_of`). House levels are saved and follow plots that move.
- Production "wanted" lines follow the ladder by themselves (they count each family's own level's needs).
- `ladder.on: false` = each family its own level, as before.
- Checks: household tests (7 new: 1 -> 2 -> 3 gives 3, 2, 1 with one payment a step; one rung short = not ready, no
  payment; a leaver is replaced on its rung; an old save's level), `--laddertest` through the clicks (click a ready
  house, its card shows one level and one Upgrade button, press it: the house moves up one level and the town pays the
  cost once, plus the builders' coin): PASS. Save test and level test PASS (the level test now matches each house with
  its nearest, since ground-shaped piazzas really move plots).

## v1.154 · Placeholder movers (13 Dec 2026, follow-on run, item D)
- Adam's idea, "just to get a bit of a visual": the trips the rules already work out, drawn as plain blocks moving
  along the real lanes. People (water carriers, sellers, porters) brown 0.5 x 0.5 x 1.7 m, mules red 0.6 x 1.8 x
  1.4 m, carts black 1.4 x 2.5 x 1.2 m (`data/movers.json`).
- `Movers` (`scripts/movers.gd`, rules only): the day's trips from the town as the rules left it: each house whose
  water is met sends one person to its well twice a day (`water_hours`); each stall's seller walks from home in the
  morning, stands at the stall and walks home at dusk; each store house's delivery to a stall goes in loads (`per_trip`)
  by cart (only on a way with no steps, and only if the town has a cart shed), else by mule (if it has a stable), else
  a porter, spread over `carry_hours`, at most `most_trips` loads. Each trip follows the least-effort way over the lane
  points (`Movers.route`, the same graph the reach rules use). `Movers.where(trip, hour)`: out, wait, back.
- `MoversView` (`scripts/movers_view.gd`): three MultiMeshes, one draw each; the trips are worked out again after each
  refresh; heights along each way are worked out once.
- **Off by default.** Menu: **Movers (placeholder): on/off**; flag `--movers`. `--dayphase=0.4` sets the hour for
  pictures. `--moverscheck [--moverstress=N]` prints the movers out at six hours and the update's cost.
- **Cost** (`docs/progress/v1.154/movers-cost.txt`): the scripted town at day 80 has 77 trips, 7 to 19 movers out at
  once, 0.25 to 0.46 ms a frame of script. Stressed to 2,310 trips (about 250 out at once): about 2.5 ms a frame in this
  cloud shell's slow CPU. The draw is 3 calls whatever the number. **Frame rate on the PC renderer was not measured**:
  the cloud shell draws in software, so its frame time says nothing about Adam's machine (engine-facts.md).
- Not modelled: sellers stand at the middle of their stall, not behind it; mules and carts carry only store-to-stall
  deliveries (building sites and boats are not drawn yet).

## v1.153 · Dirt first, paving later (13 Dec 2026, follow-on run, item C)
- `LaneSurface` (`scripts/lane_surface.gd`, rules only; numbers in `play.json lane_surface`): each half metre of lane
  takes the average level of the houses on that lane whose fronts are within 14 m, turned into one of the piazza's
  five paving looks (`towns.json levels`: beaten earth, rough paving, stone paving, cobbles, marble) by
  `looks` (house level 1 -> earth, 2 -> rough, 3 -> paving, 4 and 5 -> cobbles). Stretches with no house near are
  beaten earth. Lanes below `kerb_from` (3) lose the pale kerb stones. Steps stay stone. The piazza follows the town
  level as before (unchanged).
- Test tools: **Lanes: as the houses rise / all cobbled**; flag `--plainlanes`.
- Pictures (`docs/progress/v1.153/`): a young (day 12) and an older (day 80) town, old rule left, new right. Honest
  read: the difference shows most where a lane runs past empty plots (earth, no kerb); in a built-up street the
  houses hide most of the lane from above.

## v1.152 · Three bugs fixed (13 Dec 2026, Adam's bugs from playing v1.141)
- **Wells on Palmaria and Giannutri:** `_ground_under()` threw away every click more than 380 m from Capraia's
  middle, so a spring on another island showed no ring, no message and placed nothing. It now accepts any island's
  ground (`Island.which(x, z) >= 0`). Check through the mouse path: `--play --freshstart --freshdays=70 --isleclick`
  aims the camera at a spring on a charted other island, loads a boat at the dock, and sends mouse motion, press and
  release to the game's input handler: PASS ("Placed a well." on Giannutri); with the old line, hover off and no
  message, as Adam saw.
- **Test tools switches crashing:** 31 switches in `plot_field.gd` (and Ground plants in `ground_cover.gd`) updated a
  local button variable that their handler had captured while it was still empty. They are members now.
  `--switchtest` (headless is quickest: `godot --headless --path godot -- --play --freshstart --freshdays=12
  --freshquiet --switchtest`) opens Test tools and presses every switch ("Name: state" buttons) on and back off,
  carrying on through the four that rebuild the scene: 66 switches, 0 script errors. It also found the piazza drawing
  asking for rubble stone on flat ground (after Ground: flat); fixed.
- **House looks straight after a load:** a house's storeys and look come from the household summary, which used to
  be worked out after the houses were drawn; the first redraw after a load used the all-level-1 summary. The summary
  is now worked out with the restored levels before that redraw. The save test now also compares the level each
  house is drawn at: it failed before ("13 at level 2" became "all at level 1") and passes now.

## v1.151 · Piazzas follow the ground (13 Dec 2026, follow-on run, item B)
- `PiazzaShape` (`scripts/piazza_shape.gd`, rules only; numbers in `towns.json natural_piazza`). A well's piazza
  keeps the round one's area but grows from the well over 1 m cells, cheapest first: metres of levelling the cell
  needs + its distance (in piazza radii) - a little where it lies downhill (the open side). It stops at 80% of the
  area, becomes a convex outline of at most 6 corners (fewest-area corners dropped first) and is scaled back to the
  exact area. On a slope it stretches along the contours; on flat ground it comes out near round. If the well
  would be nearer than 3.5 m to an edge it stays round.
- Kept with the well (`piazza_poly`, `piazza_area`; so it is saved) and worked out again when the piazza is
  enlarged. `Towns.rim(at, angle)` (distance to the edge in a direction), `Towns.on_piazza`, `Towns.shape_of` are
  what everything else asks: paving, kerb, retaining walls and steps (`_draw_pad`, 48 directions), the cut
  (`_cut_pads`), the flat platform (`Levelling` pads carry the 48-sided outline that is drawn), the height samples,
  plots kept clear (`Towns.piazza`), stalls on the piazza, pots round the rim, and the water reach from its edge.
- Test tools: **Piazza shape: from the ground / round**; flag `--roundpiazza`. On by default: no view was worse
  (PC renderer, day 60, both towns built with `--sitesdone`).
- Not done: lanes meeting the piazza at its corners and ends (the outline does not know the lanes); the fronting
  ring of the osteria and the "built round" share still measure a circle.
- Checks: `--cutcheck` PASS with the new shape (the first version left 47 cells at a sharp corner: the flat area used
  a mitred outline, the walls the drawn one; now both use the drawn one); save test PASS at 30 days; fresh start PASS.

## v1.150 · Steeper ground (13 Dec 2026, follow-on run, item A)
- **Buildings:** a whole building (the code-built ones: boat houses, cart shed, olive press) may stand on ground as
  steep as houses were allowed: `households.json services.slope_rule.too_steep` 0.42 m up per metre, measured
  between the highest and lowest of its corners and side middles, in place of the old 2.4 m `building_drop`.
  Its floor is level with the highest ground under it and a rubble stone base fills down to the ground
  (`base_from` 0.3 m, never taller than `base_most` 4.5 m); the base uses the piazza walls' rubble stone. Churches
  keep their terrace, the camp its own base, the osteria its own. `slope_rule.on: false` = the old rule.
  `--slopetest` counts the spots each kind may take round the town: cart shed and olive press 9 -> 32 of 240,
  steepest newly allowed 4.4 m of fall (`docs/progress/v1.150/`).
- **Houses one notch steeper:** `plots.json slope.steep` 0.3 -> 0.36, `too_steep` 0.42 -> **0.46**. Adam asked for
  about 0.5; at 0.5 the fresh-start town grew rich enough that its purse was over 300 coin on 11 days (at most 6),
  failing that check; at 0.46 it passes (0 days). The shore row of Porto Vecchio, empty before, is now built
  (`close-before-after-pc.png`). No silly bases seen in the aerial and close PC views.
- Ghost, R/T and snap are from v1.147.

## v1.149 · Boats ride the drawn sea (13 Dec 2026, unattended run, item 9: issue 4)
- `Sea.height_at(p, t, drawn = true)` now gives the surface as the shader draws it: each wave scaled by the same
  `fit` as the shader (waves shorter than 4 to 8 of the grid's squares at that spot are left out, and the squares
  grow away from the camera: `Sea.drawn_square`), and the moving surface faded out between `wave_far_from` and
  `wave_far_to` from the camera. The wave sets were already in both. Before, a boat far off rocked to waves that
  were not drawn there.
- Every floating boat uses its own hull: `main.gd _hull_half` measures the drawn meshes below 1.5 m (not masts or
  sails). Gozzo 2.7 x 1.0 m (half length x half beam; the old fixed value was 2.6 x 0.9 for every boat), tartana
  7.3 x 2.0, leudo 7.7 x 2.4. Big boats no longer pitch and roll like a small one on short waves.
- `--floatcheck` prints each floating boat's hull and the difference between the old and the drawn height over 10 s:
  0 near the camera, up to 0.11 m (rms) at 70 to 120 m (`docs/progress/v1.149/float-check.txt`).

## v1.148 · Why not, in words (13 Dec 2026, unattended run, item 8: issues 10 and 9)
- **Issue 10, house card:** after each "NO" a short reason, from `Households.why_not(need, entry, ctx)` (rules) with
  the words in `households.json why_not`; `PlotField.need_context` gathers what the game knows (what serves the
  need, whether one stands in the town, how far in a straight line, the town's level, the stalls' sellers and what
  they had left). Examples from the scripted game (`docs/progress/v1.148/why-no-day60.txt`): "water NO: the well
  is 143 effort away (limit 140): too far", "fuel NO: nothing left at the wood store: it sold out to nearer
  families", "two kinds of food NO: it needs 2 kinds of food; the stalls in reach gave fewer". An effort more than
  `climb_ratio` (2) times the straight distance is put down to "too much climbing or a long way round".
- **Issue 9, production screen:** a first line "Wanted by families: N a day (need)" (families whose level asks for
  what the good gives), led by "Short: N families got no (need) today." when some went without
  (`PlotField.need_tally`). "Used or sent away" now reads "Used (makers' own use too) or sent away". A good that
  never spoils says so under its "Lost" chart.
- `--whyno` (with `--play --freshstart --freshdays=N`) prints every reason the house cards give, counted.
- Not done (left for a later run, as asked): the house card redesign (8), carrying view (13), store house lines (15),
  the pop-up restyle (17).

## v1.147 · Build ghost, turn and snap (13 Dec 2026, unattended run, item 7: issue 14)
- **Ghost:** with Build chosen, the footprint of the building follows the mouse, green where it can go and red where
  it cannot; the reason ("There is a house there.", "The ground is too steep...") is in the hint above the tool bar.
  It is a dry run of `place_service(kind, at, false, true)`: every check, nothing changed (`dry` returns just before
  anything is paid or placed). Worked out again when the mouse has moved `play.json place.ghost_step` (0.4 m).
  Drawn on top of houses and roofs (`ghost_mat`, no depth test) so it is never hidden.
- **Snap to roads:** a whole building within `place.snap_m` (6 m) of a lane goes against it, its side
  `place.snap_gap` (0.6 m) from the lane's edge (`place_spot`). Wells, harbour pieces and stalls are placed as before.
- **Turn:** R and T turn a whole building a quarter turn either way (`place_turn`; saved as the service's `turn`).
  Width and depth swap, so every footprint stays square to the map and all the overlap rules hold
  (`service_keep(kind, at, extra, turn)`); the drawn building, its terrace and its footing over water turn with it.
  Buildings that already face something by rule (osteria, trade post, harbour pieces, camps) are not turned.
- **Not done here:** steeper ground for buildings: that is item A of the follow-on run (`claude/follow-on-run-plan.md`).
- Checks: `--play --freshstart --freshdays=15 --ghosttest` (a dry run changes nothing; snapped next to the lane at
  both turns; placed for real with the turn kept; a quarter turn swaps width and depth; a dry run on a house says
  no): PASS. Pictures: `--ghost=kind:x:z:turn` (or `kind:lane:0:turn` for the first good spot by the first lane);
  previews now show in pictures taken with it (`docs/progress/v1.147/`).

## v1.146 · No tool until you pick one (13 Dec 2026, unattended run, item 7: issue 2)
- The game opens on a neutral tool, `select`: a click on a house or building opens it (as Functions does), and
  nothing is drawn or placed. Roads, Approve plots, Build and Functions are chosen from the tool bar as before;
  clicking the chosen tool's button again, or **Esc** from any tool, comes back to `select` (Esc also gives up a
  lane being drawn and closes a pop-up, as before).
- `--play --esctest` checks it: opens on select, and Esc from draw (with a lane begun), approve, place, functions
  and delete each comes back to select with the lane given up. PASS.
- Not changed: the old `--brushtest` approves 0 plots on the island (it was written for the valley); the same
  before this version.

## v1.145 · Piazza walls on the uphill side (13 Dec 2026, unattended run, item 6: issue 1)
- Adam's repro: a new game, the first well on Porto Vecchio's spring; on the uphill back edge the ground is cut
  away but no wall is drawn and the sea shows through. Reproduced (`docs/progress/v1.145/before-*.png`; with the sea
  hidden the patch shows the sky: `--hidesea`).
- Cause, in `_draw_pad()`: `Levelling.wants_wall` takes the height difference without its sign, so on the uphill
  side (where the ground **rises** above the piazza) the code took the "land falls away" branch: a wall from the
  pad up to 0.4 m *under* the ground, facing outwards, with no wall top and no bank; only 2 of 48 rim segments got
  the proper "cut into the hill" wall. Seen from the piazza that wall's back face had the outward normal, so it was
  lit from behind and shone like water. `_cut_pads()` was right all along.
- Fixed: the "falls away" wall only where the land falls (`drop > rise`); the back face of every two-sided piece of
  piazza stonework faces its own way; on a levelled piazza the paving's rim is neither tucked down nor wobbly (both
  left a sliver of cut ground showing between paving and kerb).
- `--play --cutcheck` places that well through the game's rules and fails if any cut ground cell is left with
  nothing over it: inside a metre of the rim where the hill stands a wall's height above the paving, it must have
  the wall up to the hill. Old rule: 374 such cells, FAIL; now 0, PASS. `--cutdebug` prints the ground round it.

## v1.144 · Goods keep for different times (13 Dec 2026, unattended run, item 5: issue 19)
- `Keeping` (`scripts/keeping.gd`, rules only, tests `tests/keeping_test.gd`). Each day good has
  `trades.json goods.<good>.keeps_days`: 1 = only the day it is made (as before), 7 = a week, -1 = never spoils.
  Adam's numbers: fish 1 (to be dried later so it keeps), shellfish 1, lemons 7, firewood never. Every other day
  good (wine, oil, bread, pottery, clothing) is left at 1 for Adam to choose. Stone, timber, salted fish and cloth
  were already kept in the stock and are not touched.
- What is left at the end of a day (after the boats and the trade post have taken theirs) goes back on its stall
  the next morning, the oldest sold first, until it spoils (`book.carry`: batches with their age; saved with the
  game). `keeping.most_units` (200) caps how much of one good a town carries, so firewood cannot pile up forever.
  `keeping.on: false` = everything lost each evening, as before.
- Records: new reasons `kept_in` / `kept_out` (kept from earlier days / for tomorrow) and `spoiled` (the only
  "lost" now). The production screen leaves kept units out of "made" and "used", its second chart is "Lost:
  spoiled", and its verdict says how long the good keeps. `Records.series` can also give one reason's numbers.
- Seen in the scripted game: 13 lemons a day were carried from day 34 and all sold on day 38 when more families
  could reach the stall (`docs/progress/v1.144/production-lemons.png`).

## v1.143 · A new town's well is free (13 Dec 2026, unattended run, item 4: issue 21)
- The well that founds a second or later town costs nothing (`coin.json founding_well_free`, default true). Before,
  its price came out of the purse of the town shown in the top bar, though towns share no gold. The founding
  town still sends what it chooses: the boat's load and the levelling stone the site asks for.
- The Build card shows "free: founds a new town" once the first town stands (`Coin.price`).
- Fresh start: Porto Vecchio's purse after the founding boat is 202, not 172.

## v1.142 · Water from the piazza's edge (13 Dec 2026, unattended run, item 3: issue 20)
- Adam: a house right beside the well had "water NO". Two causes in `Households` (rules):
  - The well joined the lanes at the **nearest** lane point, even one up a slope, and every metre of climb costs 8
    (`households.json effort.climb`). `_attach` now takes the lane point that is **least effort** to walk to, for
    wells and doors alike.
  - The well's height was the ground under it, not its levelled piazza: wells now count at `pad_y`.
- And a direct rule: a door within `effort.piazza_edge` (3 m) of a piazza's edge walks straight across to the well
  (metres plus climb, no lane needed). `-1` turns it off. Plain wells in tests without a piazza (no `edge_r`) keep
  the old "only along the lanes" rule; the woods' straight-line reach is unchanged.
- `--waterdebug` prints, for each well, where it joins the lanes, and for each house near it the water effort.
- Test: `households_test.gd` 3b (a door at the edge of a 7 m piazza, on a lane that never joins the well's: reached).

## v1.141 · Saving; house levels kept (13 Dec 2026, unattended run, items 1 and 2)
- **Saving** (`scripts/save_game.gd`, class `SaveGame`): Menu → Save to slot 1, 2 or 3; Menu → Load lists the
  slots in use and the Autosave (written every rent day; `play.json autosave`). **Ctrl+S** saves to slot 1
  (`play.json quick_save_slot`) and shows "Saved to Slot 1." A load shows "Loaded ...".
- A save is one text file, `user://saves/<slot>.save` (Godot's `var_to_str`). In the browser `user://` is the
  browser's own storage for the site: it survives closing the tab and the browser, not clearing the site's data.
- Loading puts the saved values back into the static state and rebuilds the scene from it, as the game already does
  for a reload. Houses under construction come back finished (they were only a picture: the families already live
  there). Towns still being founded (sites) and boats at sea are saved and carry on.
- **Fixed on the way:** a scene reload (a load, or a Test tools switch such as Crooked or Colours) kept only five
  details of each placed thing, so a piazza's height and size, footings over water and camps were lost; now every
  detail is kept. The chart of explored islands was reset by every reload; now only when the game first opens.
- **Issue 12, house levels lost:** a plot is known by where the middle of its front is. A plan worked out again
  (a piazza raised, lowered or enlarged, a lane added) can move a front a little, and every family on a moved plot
  lost its home and level. Now `Play.match_ids` pairs each old plot with the nearest new one within
  `play.json replan_match_m` (3 m), closest first, and the families, their levels, roof, stone and approvals go
  with it (`PlotField.follow_plots`). A load uses the same matching (the save holds the plan's plot places). A scene
  rebuild from Test tools (Crooked, Colours) also lost every level; it now keeps them (`SaveGame.keep_for_reload`).
- Tests (flags, with `--play --freshstart --freshdays=N --freshquiet`):
  `--savetest` saves, plays 5 days, loads, checks the town is exactly as saved (level of every family, wells'
  height and size, purses, stock, boats, routes, voyages, chart), plays the same 5 days and compares: PASS at 15, 70
  (after the chart fix), 80 with `--freshturn` (a founding voyage at sea and a site) and 130 days (two towns, four
  routes). `--play --loadtest=test` loads in a newly opened game: matches. `--leveltest` raises and lowers the
  piazza, enlarges it, pretends every plot moved 0.4 m, and rebuilds the scene: levels kept (with the matching
  off, every step loses levels). Browser: `node tools/run/web_save.cjs` saves, closes the browser, opens it again
  and finds the save; Ctrl+S does not open the browser's own "save page".
- `--menu` opens the menu (for pictures); `--freshturn` stops the scripted game after the player's last turn.

## v1.140 · Market stall, trimmed (13 Dec 2026)
- Adam: the stall keeps the old stall's footprint (2.9 x 1.45 m). Tub, stool and rope coil gone; a basket and a sack
  under the table; the scale hangs inside the front-right post. 3,006 triangles, 235 KB.

## v1.139 · Market stall (13 Dec 2026)
- New stall model after Adam's target picture: `market_stall` in `tools/kit/props/buildings3.py` (written to
  `kit/props/buildings/market_stall.glb`, listed in `data/kit_buildings3.json`). Planked trestle table 2.4 x 0.9 m, top
  0.84 m (the displays sit on it as before), red and cream striped linen awning on four poles with a scalloped hem,
  poles and rails kept under the fabric (Adam), rope ties, a brass hanging scale, tub, basket, stool, sack, rope coil.
  Stripe slots `BldStripeRed` and `BldLinen` (can be recoloured per stall later). 4,290 triangles, 324 KB.
- Every stall in `data/households.json` now uses `market_stall` in place of `stall_canopy`.
- The ground props reach about 0.6 m past the old stall's footprint (tub on the left, rope coil in front).

## v1.137 · Easier building clicks (13 Dec 2026)
- With Functions on, a click anywhere on a placed building opens it: `plot_field.gd service_under()` tests the line of
  sight against each building's drawn box (grown 0.4 m); where boxes nest (stalls on a piazza) the smallest wins; a
  well uses a 5 m box round the well itself, so the piazza's paving does not swallow its stalls. The old ground test
  (within 3.5 m of the building's centre) stays as the fallback. Adam: the boatyard was almost impossible to click.
- Check flag `--svcclick`: clicks the top of every building in view and prints what it found (16 of 17 in the
  two-town play test; the one miss is the check aiming at the piazza's middle, where a stall stands nearer).
- Picture flags (for reproducing): `--services=kind:x:z:pad` (and `pad-2` = 2 m lower) gives a levelled piazza;
  `--placeat=kind:x:z` places through the game's own rules.

## v1.136 · Boxes view fix (13 Dec 2026)
- The boxes view crashed in the game (`plot_field.gd _status`): five services had no `box_name` (boat houses, olive
  press, mule stable, cart shed). Names added in `data/households.json`; the label now uses `.get()` so a missing
  name shows "grey" instead of stopping the game.

## v1.135 · Close-up water (13 Dec 2026, built in a chat)
- `shaders/water.gdshader`, painted-floor path, behind `close_on` (`main.gd close_water`, button **Sea: close-up
  water**, flag `--noclosewater`, numbers `data/water.json -> close`).
- Parallax occlusion on the pebbles under water: 12 steps along `ray_m` (the bent line of sight's sideways move per
  metre down, from W2) through a layer `peb_depth` deep, height map `textures/pebbles_h.jpg` (1024, from
  `assets/textures/ganges_river_pebbles`), fading by `peb_fade`; gaps darkened by `peb_gap_dark`.
- Blur with depth: mip bias `fdep x blur_rate` (max `blur_max`) on all floor pictures and the caustics.
- Caustics: edge `close_caus`, strength `close_caus_amount` in place of `floor.caustic_amount`.
- Land (`field.gdshader`): `pebble_mix`, a second turned copy of the beach pebbles mixed in by noise patches.
- Views: `tools/run/close_views.sh` (c-edge, c-pebbles, c-bank, s-near).

## v1.134 · Soft shore (13 Dec 2026, built in a chat)
- `shaders/water.gdshader`, rolling sea branch, behind `soft_on` (`main.gd soft_shore`, button **Sea: soft shore**,
  flag `--nosoftshore`, numbers `data/water.json -> soft`, loaded with the floor's numbers).
- `sfar` = smoothstep(`soft_far`) of the metres one screen dot covers: far off, the lace foam is replaced by a smooth
  band (`soft_far_width`, `soft_far_foam`), breaking lines fade, whitecaps calm, and the floor pictures' grain is
  flattened (`soft_flat`). Broad sand patches (`soft_patch`, `soft_patch_size`) near and far.
- `expo` (exposure): the shore distance `soft_reach` metres round a spot, averaged, minus its own: low in coves,
  high on points; scales foam amount and width (`soft_cove`, `soft_expose`, `soft_width`). Foam colour
  `soft_foam_colour`, at most `soft_foam_max`.
- Wet edge: floor darkened over `soft_edge_depth` (`soft_edge_dark`) and the colour mixed to `soft_wet_colour` by
  `soft_wet_mix` in the thinnest water. On land (`field.gdshader`): `wet_height` from `soft` (1.6 m) and
  `pebble_far_flat`.
- Views: `tools/run/shore_views.sh` (s-high, s-mid, s-low, s-near, o-cove, o-far).

## v1.133 · Open sea (13 Dec 2026, ocean run chunk W3)
- **Wave sets:** every wave at least `set_from` (25 m) long is raised and lowered by `1 + set_amount x sin(set_k x
  (dir . spot) - set_w x time)`: groups `waves_per_set` (7) of the longest wave long, moving its way at half its
  speed (a wave group's speed). Only the height is scaled, not the sideways slide, so crests never fold.
  `sea.gd` sets the numbers on the material and `height_at` does the same sums (boats ride the sets). Test
  `tests/sea_sets_test.gd` (4 checks).
- **Three ripple layers** in place of v1.132's two copies of one picture 3.4 times apart: the broad swell (slope of
  the soft noise, 200 m a copy), the chop (the ripple picture, 7 m, as before) and fine glitter (the ripple picture
  5.6 times smaller and turned 37 degrees; it fades out where too small to see).
- **Sun glitter:** `reflect(view, normal) . sun` to a high power, as light added to the water, masked by a fine
  noise into separate sparkles close by and widening to a soft path far off (`sparkle_power`, `sparkle_far_power`).
- **Far sea:** from `haze_from` to `haze_to` metres from the camera the colour drifts to a soft grey-blue and the
  waves' shape leaves the light (`haze_flatten`); the game's own fog then takes it into the horizon. The surface
  stops moving between `wave_far_from` and `wave_far_to` (the boats near the camera are unaffected; `sea.gd` does
  not do this part, as nothing it carries is that far out and seen).
- **Fix (W2's floor):** the search down the line of sight read the depth map at a wrong place when it stepped off
  an island's mapped square, painting a sliver of shallow floor in open water near the squares' edges (seen in
  v1.132's far view). `floor_depth()` now gives the open sea's depth there.
- Numbers: `water.json` -> `rolling` -> `polish`. Switch: Test tools, **Sea: open-sea polish / open sea as
  v1.132**; flag `--nopolish`. The town scene's harbour is not changed.

## v1.132 · Painted sea floor (13 Dec 2026, ocean run chunk W2)
- `water.gdshader`, inside W1's depth path, `floor_on`: the floor seen at a spot is found **along the line of sight
  bent at the surface** (Snell's law with `refract_index` 1.33; two steps: depth at the surface, then at the first
  guess), shifted by the ripples (`ripple_shift` m per m of depth). Its colour comes from ground pictures:
  `Ground081_c` (gravel sand, tinted to `depth.floor_sand`), the pebble picture until `pebble_depth`, `rock_pebble`
  (rock, tinted olive), `Ground063_c` (sea grass, tinted dark green), made more contrasty (`floor_contrast`). The
  rock and grass masks are broken up by the pictures. The light's path in the water follows the slant
  (`0.5 x (1 + 1 / cos)`), so the floor fades sooner at a low angle.
- **Boat shadows on the floor:** for each floor spot, the sun's ray up to the surface (`sun_dir`); if it meets a
  hull (a pointed ellipse from the float's half length and half width), the floor is darker by `shadow_amount`,
  softer with depth. `main.gd` `_floor_light()` sends the sun's direction and the 16 floats nearest the camera
  (from `valley_sea.floats`: fishing, route, outpost and voyage boats all ride the sea there) every frame.
- **Caustics:** two layers of the foam-net picture (`foam_lace.png`, a Voronoi net) drifting across each other,
  brightening the floor, strongest between `caustic_depth` 0.5 and 3 m, none in a boat's shadow or at night.
- Numbers: `water.json` -> `floor`. Switch: Test tools, **Sea: painted floor / plain floor**; flag
  `--nopaintedfloor`. Picture flag `--floorshow`: three gozzi moored in the shallows by the first dock.
  `tools/run/ocean_views.sh` now also takes `o-dock` and `o-boats` with them (`BOATS=0` skips).
- Three more textures in the water material (nine in all), all already in the game: no download change from them.

## v1.131 · Sea by depth (13 Dec 2026, ocean run chunk W1)
- **The sea floor** (`tools/island/sea_floor.py`, used by `make_island.py` and `make_island2.py` when the source file
  has a `sea_floor` block): a shelf about 6 m wide (wider in the coves, narrower under the west cliffs) sloping to
  about 2.2 m, then a drop over about 14 m to a floor that wanders between 15 and 30 m, with rocky lumps (never
  above 1.2 m under the surface), settling on a flat bed at 24 m (`sea_depth`, was 4) from about 34 m out. Its noise
  has its own seed, so **land is unchanged bit for bit** (checked) and the coast stays where it was.
- **Depth files** `data/islands/<name>_floor.bin`: the floor's height at the middle of every 1 m square of the
  island's square plus `shore_margin` (32 m) of sea round it, as half floats (Capraia 448 x 448, 401 KB). The grid
  itself ends 4 m past Capraia's tips, which is why the floor is worked out on the wider square.
- `main.gd` `_depth_bake(w, h)`: blits each island's depth file into one image laid out exactly like the shore map
  (same size, `shore_rect`, `Island.pack(1)`); a stand-in island uses its own grid. 2 to 4 ms. Passed to the water
  as `depth_tex`.
- Ground tiles stop where the floor is deeper than `mesh_floor` (6 m, island json): the water is solid, so nothing
  below is seen. Island ground 121,976 triangles (was 119,702).
- `water.gdshader`, rolling path, `depth_on`: the colour is the floor seen through the water, `floor x
  exp(-absorb x depth x path) + water colour x (1 - that)`, per colour (red fades first, so pale floor reads
  turquoise). The floor is sand and pebbles, sea grass meadows (noise, between two depths) and rock (where a lump
  stands up from the floor round it, or the floor is steep: four extra reads of the depth map, 2.5 m apart). The
  water's own colour goes from the palette's shallow to its deep (richer) by depth. The break zone is where the
  waves' height (twice the root of their heights squared, x `break_scale`) is over `break_ratio` (0.78) x depth.
  The flat sea and the colour by distance are untouched below it.
- Numbers: `water.json` -> `depth`. Switch: Test tools, **Sea: depth colour / colour by distance**; flag
  `--nodepthsea` (`--depthsea` forces it on). The town scene's harbour (piazza test) has no depth map and keeps
  the colour by distance.
- Test `tests/sea_floor_test.gd` (23 checks): depth files the right size, no floor above the surface, no land
  sunk, shelf under 3 m at 2 m out, over 12 m deep at 20 m out, the port cove still shallow enough to build over
  (X4), deep water near it (K2).
- New fixed views `tools/run/ocean_views.sh` (harbour, cove, open sea, cliff foot, far view; browser or pc).

## v1.130 · Tidy-up (13 Dec 2026, depth run chunk X5)
- `plot_field.gd`: `_group_test_switches()` (called once the Test tools are built) moves the depth run's switches
  to the end of `more_box` under headings from `ui.json` `test_groups`; prints how many it grouped.
- `main.gd`: `sea_map_panel`, shifted left by the Test tools panel's width while that panel is visible.
- `TUNING.md`: a table of every switch of the depth run.
- Checks: rule tests 0 failed in 38 files; fresh start PASS in 99 days (in a separate copy, on v1.129's commit;
  this version changes no rules); UI pictures 0 faults. Download: index.pck 62501200 bytes.

## v1.129 · Over the water (13 Dec 2026, depth run chunk X4)
- New `scripts/water_build.gd` (`WaterBuild`): `allows(kind)`, `check(kind, lo, hi, min_y)`, `stone(lo, floor)`.
  Data `data/water_build.json`. Test `tests/water_build_test.gd` (9 checks).
- `plot_field.gd` `place_service`: whole buildings ask `WaterBuild.check` before the "too close to the water" and
  "too steep" checks; an over-water building gets `placed.over_water` {depth, stone, bed} and its floor height;
  the footing's stone is checked and paid with the price (origins too). Drawn as a stone box down to the sea bed.
  Test tools "Building over water".
- `fresh_start.gd`: step `place_over_water`. Download: index.pck 62,498,800 bytes (59.6 MiB).

## v1.128 · Sea chart (13 Dec 2026, depth run chunk X3)
- New `scripts/chart.gd` (`Chart`): `seen`, `trips`, `version`, `reset(home)`, `known`, `see`, `cannot`, `send`,
  `day`, `at`, `boats_away`. Data `data/chart.json`. Test `tests/chart_test.gd` (17 checks). No drawing in it.
- `plot_field.gd`: `isle_name_at`, `charted_at`, `uncharted`, `explore(tid, isle, boat)`, `charts_day()` (rent day;
  also marks islands with towns or outposts); `boats_held` counts boats away exploring; wells and outposts refused
  on uncharted islands; spring rings hidden there; dock Boats page has Explore buttons; Test tools "Sea chart".
- `main.gd`: `_chart_look()` (run when `Chart.version` changes): chart shader as material override on the island's
  ground pieces, its nodes in `chart_hide` hidden (boulders now one mesh per island, marks one root mesh per island,
  terrace walls), a sign, "?" on the small map; `_crags_rehide` hides crag instances on uncharted islands.
  `--playtest` (without `--chart`) and `--nochart` turn the chart off.
- New `shaders/chart.gdshader`.
- `fresh_start.gd`: steps `explore` and `charted`. Download: index.pck 62,493,212 bytes (59.6 MiB).

## v1.127 · Portoro (12 Dec 2026, depth run chunk X2)
- `origins.gd`: `luxury_on()`, `luxury_for(kind)`, `luxury_held(book)`, `take_of(book, origin, n)`.
- `coin.gd`: price text, `cannot_afford` and `pay` know the church's Portoro. `towns.gd`: `level_missing` reads
  `levels[].portoro` against `counts.portoro`; `level_portoro(from, to)`. `plot_field.gd`: `town_counts` adds
  `portoro`; the Portoro is taken when the level is reached; Test tools switch.
- Carried onto godot-v1 on 13 Dec without Fable's X1 (v1.126 there is this session's own). Download: index.pck
  62,478,136 bytes (59.6 MiB).

## v1.126 · Docks matter (13 Dec 2026, depth run chunk X1)
- `haul.gd`: `docks_on` (Test tools "Docks matter"), `crane(level)`, `dock_speed(level)`, `heavy(good)`;
  `side`/`through` take the dockhouse levels; `by_sea` takes the levels and the good (heavy to a beach: can=false);
  `words` says so. Data `haul.json` `dockhouse`.
- `routes.gd`: `cannot` refuses a heavy good without a dock at both ends; `day` passes dockhouse levels
  (`docks` values may be true or a level; `_level`), sets `r.no_dock`.
- `plot_field.gd`: `docks_by_town()` gives {town: dockhouse level}; `dockhouse_level(tid)`; `raise_dockhouse(s)`
  (shared by the pop-up button and the fresh-start script; also spends the stone's origins); records "no dock".
- Download: index.pck 62,474,232 bytes (59.6 MiB).
- `fresh_start.gd`: step `dockhouse_level`; report lines. Test `tests/docks_test.gd` (18 checks). `haul_test` runs
  with the dock rules off (it tests C3 alone).

## v1.125 · Islands dressed (12 Dec 2026, depth run chunk V3)
- `sea.json`: `decoration: true` for Giannutri and Palmaria; `Island.dress_others` (Test tools "Other islands
  dressed", `--bareislands`) turns it off.
- `main.gd`: `_valley_crags` and `_island_boulders` also try spots on every dressed island; a `TerraceWalls`
  per dressed island (`origin` = its place in the sea), parented to its near ground.
- `field.gdshader`: `rock_fill_other` (own light on cliff rock outside the home island's square).
- Palmaria is still a stand-in outline (no map in Rio-reference; one web try refused).

## v1.124 · Pots by rule (12 Dec 2026, depth run chunk V2)
- New `scripts/dressing.gd` (`Dressing`): `piazza()`, `flight()`, `well()`, `blocked()`, `clay_slots()`; data
  `data/dressing.json`; test `tests/dressing_test.gd` (17 checks). No drawing in it.
- `plot_field.gd`: `draw_pots()` (called from `services_changed`, redrawn only when its inputs change),
  `pot_slots(at)`, `pad_flights` (the flight `_draw_pad` drew), Test tools "Pots by rule".
- `house_plants.gd`: `spec.pot_slots` and `doorstep(..., pot_slots)` tint the terracotta with the town's clay.

## v1.123 · Trade colours finished (12 Dec 2026, depth run chunk V1)
- `Trades.colour(function, seed, avoid)` returns `shade` and avoids a neighbour's; `Trades.key_colour(function)`.
- `plot_field.gd`: the nearest same-trade house within `colours.neighbour_m` sets `avoid`; a bare house's
  shutters take the trade colour. `game_ui.gd`: a `TradeColour` bar under each function button.
- Data: baker and potter shades changed.

## v1.122 · Natural terraces (12 Dec 2026, depth run chunk L3)
- `island.gd`: `_bake_natural` reworks each island's height and terrace grids once as its file is read
  (`Island.natural`, `Island.NT` = `ground.json terraces_natural`). Everything downstream is unchanged and reads
  the reworked grids. `--ruledterraces` gives the file's own terraces (before pictures).
- `terrace_walls.gd`: in natural mode steps and vines accept lower walls (`steps_tw`, `steps_height`,
  `steps_run`, `vines_tw`, `steps_every`).
- `plot_field.rebuild_hook` (set by main.gd to `_rebuild`) for the Test tools switch.

## v1.121 · Piazza size (12 Dec 2026, depth run chunk L2)
- `towns.gd`: `well_r`, `radius_at(at)`, `set_radii(services)`, `area_of`, `next_size`, `fronted`, `piazza_counts`;
  `level_missing` and `level_lines` read `counts.piazza_area` / `piazza_front`; `town_at`, `stall_check`,
  `front_town`, `piazza()` use the well's own radius. A well keeps `piazza_r` once enlarged.
- `plot_field.gd`: `enlarge_piazza(s)`, `town_counts` adds the piazza; drawing and levelling use `radius_at`.
- `main.gd`: `--growpiazza=R` forces the first piazza's radius for pictures.

## v1.120 · Piazza levelling (12 Dec 2026, depth run chunk L1)
- New rule class `scripts/levelling.gd` + `data/levelling.json` + `tests/levelling_test.gd`: `spots`, `spread`,
  `default_y`, `clamp_y`, `cost`, `apply`, `wants_wall`, `wants_steps`; `Levelling.pads` = the platforms.
- `PlotField.height()` now = `height_raw()` (the land) with the platforms applied. A well keeps `pad_y`;
  `sync_pads()` rebuilds the list at each refresh; `level_heights`, `level_cost`, `nudge_piazza`.
- `Founding.wants` adds `site.level_stone`. `_draw_pad` (kerb, walls, bank, apron, steps) and `_cut_pads`
  (the hill is not drawn where it stands above a platform).
- Fresh start: the founding boat also carries the levelling stone (cargo food 2, coin 140).

## v1.119 · House levels 4 and 5 (12 Dec 2026, depth run chunk H1)
- `households.json`: levels 4 and 5, needs `delicacy` (goods list), `piazza` (`town_level`), `luxury`;
  `levels_most`; `shows.grand_from`. `Households.top_level()`, `Households.delicacy(had)`; `evaluate` reads
  `town.town_levels` for needs with `town_level`.
- `play.gd` / `plot_field.gd`: `levels_show.level_is_storeys`: families per house = its level, floors = level + 1.
- `towns.gd`: counts `l4`, `l5`; `towns.json`: Borgo asks `level4`, new sixth level Città.
- Goods `luxuries` (trade post import, kept, `serves` 4), stall `luxury_stall`.
- `main.gd`: `--alllevels=N|mix` forces house levels for pictures.
- Fresh start: second fibre gatherer; step and mark `level4`; the house-level wait now says which needs are missing.

## v1.118 · Needs rebalanced (12 Dec 2026, depth run chunk S5)
- `households.json`: levels 2 and 3 rewritten (cloth; tiles in level 3's upgrade); `levels_before` holds the old
  ones; `Households.needs_new()` / `set_needs_new()` swap them (Test tools).
- `trades.gd` step 2d: `goods[g].serves` (families one stock unit supplies; whole units leave the stock).
  Fibre is now a need good (`need: cloth`, `kept`, `serves: 8`) sold at `cloth_stall`.
- `plot_field.upgrade_cost_in(tid, level)`: the upgrade cost with lime, without tiles where `Origins.roof_for`
  says slate. `main.gd`: `--popup=level_house,N` for pictures.
- Fresh start: fibre gatherer, cloth stall and the fibre reserve come before the store house; north lane one
  stretch longer; mark `cloth`.

## v1.117 · Salted fish (12 Dec 2026, depth run chunk S4)
- `works.gd`: `takes_spare` (day goods set aside for the works) and `Works.wants(stock, kept, limits, reserves)`;
  `trades.gd`: `town.set_aside` {good: wanted} takes one share from each maker family before the stalls
  (`goods[g].set_aside`); goods with `kept: true` are sold from the town's stock (step 2d, `stall_share`,
  `kept_back`), their sales go through `out.used` and are noted as `bought`.
- `records.gd`: kept goods are skipped in the day-goods ledger; fish set aside is noted as `salting`.
- Data: works `salting_house`; goods `salt`, `salted_fish`; stall `salted_fish_stall`.
- Fresh start: salting house, salt import, stall, export; marks `salted_fish`, `salted_fish_shipped`.

## v1.116 · Boatyard (12 Dec 2026, depth run chunk S3)
- `scripts/boatyard.gd` (`Boatyard`, rules only) + `data/boatyard.json`: a town's `book.boats` and
  `book.boat_orders`; `cannot_take`, `order`, `day(book, staffed_yards)`, `sail_away`, `found`.
- `trades.gd`: `town.hulls` {kind: boats left for fishing} caps fishing families (reason `no_hull`).
- `PlotField`: `boat_book`, `boats_held`, `boats_used`, `hulls_for_fishing`, `boat_free_why`, `town_boatyards`,
  `boatwrights`, `boatyard_day`, `order_boat`; route set-up, `load_boat`, `send_boat`, `voyages_day` and the camps'
  day check the town's boats. `_draw_harbour` draws the placeholder (`PLACEHOLDER_BoatyardBox`, `...Ramp`).
- Service `boatyard` (shore piece). Test tools: "Boats free". Tests: `tests/boatyard_test.gd` (23).
- Fresh start: `_want_boat(tid, kind)` orders boats; boatyards in both towns; exports stone; mark `boat`.

## v1.115 · Olive oil (12 Dec 2026, depth run chunk S2)
- `trades.gd`: a trade with `press` {kind, each, name} works only if its town has that building (finished), `each`
  families per building; reason `no_press`; switch `cfg.press_on`.
- Data: trade `olive_grower` (good `oil`), stall `oil_stall`, need `oil` (no level asks for it yet), resource kind
  `olives` on Capraia; `olive_press` now has a rule and a pop-up. `main._placeholder_lemon_trees("olives")` draws
  the stand-in olive trees.
- Fresh start: lane north with plots, olive press, grower, oil stall, export oil and bread; mark `oil`.

## v1.114 · Bread (12 Dec 2026, depth run chunk S1)
- `scripts/works.gd` (`Works`, rules only) + `data/works.json`: placed buildings that turn stored goods into others
  each rent day (`Works.day(stock, kept, limits, reserves)`); the mill is the first. `PlotField.works_day(tid)` runs
  it after the kilns and writes records (`mill_made`, `mill`); `book.works_last` feeds the pop-up.
- Data only: trade `baker`, stall `bread_stall`, goods `bread` (food), `grain`, `flour`; trade post imports grain.
- Test tools: "Mills and works". Tests: `tests/works_test.gd` (16). Fresh start: mill, bread stall, baker, grain
  import after the second town settles; mark `bread`.

## v1.113 · Upgrades by hand (12 Dec 2026, depth run chunk M6)
- `scripts/upgrades.gd` (`Upgrades`, rules only) + `data/upgrades.json`: `may(house, level)`, `approve`, `begin`/`end`
  around `households.step`, `ready` (house id → level, families), `auto`.
- `PlotField.approve_upgrade(id)`, `approve_all_upgrades(tid)`, `ready_houses(tid)`, `_draw_ready_marks()`; buttons
  `UpgradeHouse` (house pop-up) and `UpgradeAll` (well pop-up).
- main.gd: any scripted run without `--freshstart` (or `--byhand`) sets `Upgrades.auto = true`.
- Picture flags: `--popup=ready_house`, `--noapprove`. Tests: `tests/upgrades_test.gd`.

## v1.112 · Wealth on houses (12 Dec 2026, depth run chunk M5)
- `households.json` → `shows.wealth_on`; `PlotField` sets `h.wealth` to "middle" when it is off.
- Picture flag `--wealthdemo` (poor, middle, rich house after house). No rules changed.

## v1.111 · Lime and bare stone (12 Dec 2026, depth run chunk M4)
- `scripts/lime.gd` (`Lime`, rules only) + `data/lime.json`: `burn(stock, kilns, limits, reserves)`,
  `with_lime(cost, level)`, `upgrade_extra`, `bare(level)`. `PlotField.lime_day(tid)` after `Trades.day`
  (book.kiln_last), `house_bare(h)`.
- Look: `spec.bare_tint` → `main._house_wall_mat` sets the plaster shader's new `bare` and `bare_tint` and puts
  `textures/stone_wall_c.jpg` in `brick_tex`. The house key gains "b".
- Placeable `lime_kiln` (stand-in: a `hut` prop). Records reasons `kiln_made`, `kiln`. Tests: `tests/lime_test.gd`.

## v1.110 · Clay and pottery (12 Dec 2026, depth run chunk M3)
- All data: trades `clay_digger`, `potter` (`also` = by-product into the stock, new in `Trades.work`), stall
  `pottery_stall`, good `pottery`, stored goods `clay` and `tiles`, need `pottery` at level 3, island resources of
  kind `clay` with a `colour`.
- `PlotField.town_clay(tid)`, `clay_colour(tid)`; a service prop with `"clay": true` is painted that colour.
- Icons are stand-ins (ui.json → icons.cards / jobs).
- Fresh start: steps for the digger, two potters, the stall and exports; mark `pottery`.

## v1.109 · Local materials (12 Dec 2026, depth run chunk M2)
- `Origins.looks` (switch), `Origins.tint(origin, mix)`, `Origins.roof_for(book)`; numbers in `stone.json` → `looks`.
- `PlotField.look_stone(h)`, `house_roof(h)` (`Play.roof_of`), `building_colours(s)` (a service keeps `roof`);
  the house key gains "m<stone><roof>" so a house is rebuilt when either changes. `spec.stone_tint` →
  `main._stone_mat`; `spec.mat_roof = "roof_slate"` (`mats["roof_slate"]`, made in main.gd from `looks.slate_roof`).
- Hillside bases are batched per stone (`_kit_bases` key "piece/node/origin", `_stone_km`).
- `PropKit.add` colours may carry `_tint` + `_slots` (multiply those slots) and `_slate` (slots given the slate texture).
- Picture flags: `--sitesdone` (houses shown finished), `--allslate`, and a `--cam` view named `town` follows `--showtown=N`.

## v1.108 · Stone origins (12 Dec 2026, depth run chunk M1)
- `scripts/origins.gd` (`Origins`, rules only) + `data/stone.json`. A "heap" is {origin: pieces}:
  `book.stone_from`, `site.stone_from`, `voyage.stone_from`, `route.stone_from` (the last load).
  `take` (by share), `pour`, `move`, `settle` (make a heap add up to a stock), `spend(book, n)`,
  `gain(book, origin, n)`, `gain_parts`, `settle_book`, `quarried(spot, island, count)`, `main`, `roofing`,
  `words`, `name_of`, `colour`.
- Stone is spent or gained with its origin in `Routes.day`, `Outposts.day` (o.origin, o.island, o.pieces),
  `Voyages.sail`/`unload`, `Coin.pay` (`Coin.last_stone`), `TradePost`, and in `PlotField` (`stone_day` before
  `Trades.day`, `sites_day`, `arrive`, `_pay_upgrade`, a site taken away). Anything else that changes a stock is
  caught by `Origins.settle_book`.
- `PlotField.isle_name`, `stone_spot_origin`, `house_stone(h)` (`Play.stone_of`), a service's `stone`.
- Island files: a stone resource may carry `origin`. Tests: `tests/origins_test.gd`.

## v1.107 · Land and sea (12 Dec 2026, depth run chunk C3)
- `scripts/haul.gd` (`Haul`, rules only) + `data/haul.json`: `side`/`through` (what carriers load and land),
  `overland`, `land_map`/`land_effort` (a search over dry ground on a grid), `by_land`, `by_sea`, `cheaper`,
  `words`.
- `Routes.day(books, left, store_left, opts)`: `opts.carry` = each town's tally, `opts.docks`; a route keeps
  `short` (what stayed behind). `Routes.add(..., {"land": true, "land_effort": e})` makes a land route
  (`Routes.is_land`); `cannot` lets a boat go to a town with no dock while `Haul.on`.
- `PlotField`: `haul_spot`, `land_effort_between` (kept once worked out), `town_has_mules`, `route_compare`;
  the Routes page shows the compare line and "Goes by"; land routes are not drawn or given a course.
- Tests: `tests/haul_test.gd`; the fresh-start report measures two hauls and fails if the sea is not at least
  three times cheaper across the island or the short hop is not cheaper by land.

## v1.106 · Carts and ramps (12 Dec 2026, depth run chunk C2)
- `Households.set_lanes` keeps each lane link's slope for a cart (taken over `effort.cart_span` metres; -1 at a
  junction). `effort_map(kinds, services, max_grade)` leaves out links steeper than `max_grade` (-1 = all).
- `Carrying.start(porters, mules, carts)`, `move(..., cart_effort)`: INF = steps close every way (counted in
  `cart_blocked`), -1 = no cart. `Trades.work` works out the cart maps only when the town has a cart.
- New placeable `cart_shed` (stand-in building and picture). Tests: `tests/carts_test.gd`.

## v1.105 · Porters and mules (12 Dec 2026, depth run chunk C1)
- `scripts/carrying.gd` (`Carrying`, rules only) + `data/carrying.json`: `start(porters, mules)` makes a town's
  tally for the day, `move(tally, units, good, effort, own)` carries what it can and takes the work off,
  `site_speed`, `site_units`, `queue_most`, `words`.
- `Trades.work` reads `town.carry = {"mules", "queue"}` (absent = free): counts porters after the sellers are
  chosen, and asks `Carrying.move` for stored goods to the stock, spare goods to a store or stall, and store to
  stall. It returns `carry` (the tally, with `queue` = what waits at each maker's, by "house id/good").
  `Trades.day` writes the queue into the book (`carry_queue`).
- `PlotField`: `carry_for`, `carry_tally`, `site_carry_speed` (houses going up), the founding site's stone in
  `sites_day`, the stable's pop-up, Test tools "Carrying free".
- New placeable `mule_stable` (play.json, households.json, coin.json, ui.json): stand-in building and picture.
- Tests: `tests/carrying_test.gd`. Fresh start: `reflex.carry` builds stables; the report has a carrying line.

## v1.104 · Limits and reserves (12 Dec 2026, depth run chunk P4)
- `scripts/limits.gd` (`Limits`, rules only) + `data/limits.json`. A town book carries `limits` and `reserves`
  (good → number). `Limits.room(book, good, stock)` = how much may still be added; `Limits.usable(book, good,
  stock)` = what workshops may take; `change_limit`, `change_reserve`, `copy(from, books)`.
- `Trades.work` takes the limits and reserves: a maker's amount is capped by the room (soft reason
  `store_full`), a workshop sees only the usable stock (reason "keeps a reserve of N").
- `Outposts`: when the home town is at its limit the boat stays in: nothing made, no upkeep.
- `ProductionUI._fill_limits`: the row under the graphs. Lines for the same reason at several houses are joined.
- Tests: `tests/limits_test.gd`. Fresh start: step kind `limit`, and a check that nothing is added over it.

## v1.103 · Who and why (12 Dec 2026, depth run chunk P3)
- `Trades.work` returns `makers` and `users` (who made or used what, where, how much); a reason for a maker that
  works but makes less is marked `soft`.
- `Records.close` keeps `makers` and `users` with each entry (as long as the idle lists), gives every reason a
  `key` (the good it is listed under), and lists a good that has only a reason. `latest_who(towns, key, side)`
  groups by trade with places; `latest_idle_for(towns, key)` = reasons of the good or of goods waiting for it.
- `PlotField.records_day` adds the outposts that brought something home to the makers.
- `ProductionUI`: the column on the right (`_fill_who`), `jump(at, words)` (camera via `field.jump_to`, a toast,
  the screen closes), the ! in the goods list.
- Tests: `tests/why_test.gd` (scripted shortages). The fresh-start game tallies the reasons it met.

## v1.102 · Production graph (12 Dec 2026, depth run chunk P2)
- `ProductionUI` (`scripts/production_ui.gd`): the screen. It reads `Records.series`, `keys` and `latest_by`; no
  rule lives in it. `open(good)`, `refresh()` (called by `GameUI.update` while open; rebuilds only when the day, the
  town or a choice changed), `towns()` (this town / this island by `Island.which` / all).
- `LineChart` (`scripts/line_chart.gd`): a small chart control: any number of series on one scale from zero, round
  level lines (`scale_for`), bars when there is one day, a read-out of the day under the mouse.
- `GameUI`: a sixth tool, Production (`ui.json` `tools`); the top bar's Coin, Stone, Wood, Food and Fuel open the
  screen (`production.bar_goods`).
- `Records.series` no longer starts before the oldest of the chosen towns' first days. `records.json` `spans`.
- `--production=good,span,scope,days_back` opens the screen for pictures; `tools/run/ui_shots.sh` takes it at each
  size, three weeks into the fresh-start game. Tests: `tests/production_test.gd`.

## v1.101 · Town books (12 Dec 2026, depth run chunk P1)
- `Records` (`scripts/records.gd`, numbers and words in `data/records.json`, tests `tests/records_test.gd`), rules
  only. `note(town, good, reason, n)` is called wherever a rule changes a stock or a purse (`Coin.pay`, `refund`,
  `rent_day`, `check_goals`; `Trades.day`; `Routes.day`; `TradePost.visit`; `Voyages.sail` and `unload`;
  `Outposts.day`; `Founding`'s starting purse; and in `plot_field.gd` the homes' materials, the dockhouse's levels,
  the site deliveries and what comes back when something is taken away). `close(town, day, stock, purse, work,
  idle, shipped)` writes the day's entry and keeps what no note explains as "other". `fault(entry)` says if an
  entry does not add up. `series`, `keys`, `latest_by`, `latest_idle`, `idle_words` are for the screens to come.
- Day goods come from the day's work: `Trades.work` now also returns `why` (idle makers, stalls and stores with a
  reason, a place and plain words) and counts goods a route landed in a store (`goods[g].brought_store`).
- `Routes.took` and the trade post's `took` say what the boats put by from the day's leftovers; a route that sailed
  with nothing sets `empty`.
- `PlotField.records_day()` runs at the end of each rent day: it adds the outposts', routes' and building sites'
  reasons and closes every town's day. `Records.today` is the island's day number.
- The fresh-start game checks every entry and writes the records into its curve file;
  `tools/run/production_chart.py` draws them.

## v1.100 · Frame time (12 Dec 2026, depth run chunk K6)
- `play.json` `services` gains `trade_post` and `outpost` (left out since v1.93); `ui_test.gd` checks that the
  fresh-start game builds only what a player can, and that every card has a picture.
- `church_big` card picture (`tools/kit/props/icons.py`); `ui.json` points the church at it.
- `tools/island/add_terraces.py` patches only the terrace grid of `data/islands/capraia.bin` from
  `capraia_source.json` `terraces.add` (`make_island.py` applies the same list on a full rebuild).
- `PlotField._build_sites` keeps each town's carrying speed for half a second instead of counting jobless families
  per site per frame (1.59 to 0.23 ms a call).
- `PlotField.show_frame_time()` (Test tools; `--frametime` for pictures); `--scripttime` (headless: per-part script
  timings); `tools/run/web_bench.cjs` (the exported build in headless Chromium, with game flags).
- Findings are in `claude/engine-facts.md` ("Frame time: where it goes").

## v1.99 · Stand-ins replaced (12 Dec 2026, depth run chunk K5)
- `tools/kit/props/camp.py` builds `kit/props/buildings/outpost_camp.glb` (10,188 triangles, 809 KB, no new
  textures) and `data/kit_camp.json`; `PropKit` reads that list too.
- `Sit` (`scripts/sit.gd`, tests `tests/sit_test.gd`), rules only: `place` (floor height and facing on a slope for a
  model with its own deep base), `best` (the flattest spot near a click), `legs` (a stall level at its highest foot,
  and each foot's gap to the ground). Numbers in `households.json`: `services.outpost.sit`, `services.stall_legs`.
- Service props may carry `only_outpost` (shown for that kind of camp only) and `scale`.
- Build cards: `icons.py` has `trade_post` and `outpost_camp`; `ui.json` points both cards at them.
- Flags: `--popup=<kind>` also prints where the thing stands; `--nostalllegs` for comparison pictures.

## v1.98 · Cargo on deck (12 Dec 2026, depth run chunk K4)
- `Cargo` (`scripts/cargo.gd`, numbers in `data/cargo.json`, tests `tests/cargo_test.gd`): rules only; `pieces(model,
  cargo)` gives the props and deck places for a load, `signature` changes when the picture must.
- `PlotField._show_cargo(boat, model, cargo)` hangs a "Cargo" node of kit props on the boat, rebuilt only when the
  signature changes. Called for voyage, route and outpost boats and the trading ship.
- Deck places were measured with a downward ray on each boat model (heights in `cargo.json`).
- `--cargoshow` lines up each boat loaded and empty off the first dock (for pictures). Switch: Test tools, "Cargo on
  deck" (`cargo.json on`).

## v1.97 · One boat panel (12 Dec 2026, depth run chunk K3)
- The dock's pop-up is one panel with three pages (`PlotField.dock_tab`: boats / routes / found). `town_boat_lines`,
  `route_lines`, `town_stores`, `store_name` in `plot_field.gd`.
- `Routes.add(from, to, good, boat, docks, opts)`: `opts.from_store` / `opts.to_store` (a store house's place as text)
  and `opts.every` (days between sailings). `Routes.every`, `change_every`, `route_upkeep`. `Routes.day(books, left,
  store_left)`: a route with a sending store takes only that store's leftovers; one with a receiving store lands its
  load in `book.brought_store[store][good]`.
- `Trades.work`: each store gets `key` (its place), `left` (per good: what it holds with no stall, plus what its stalls
  did not sell of its share) and takes `town.brought_store` into its stock.
- Switches (Test tools): "Boat routes" (`routes.json on`), "Routes from store houses, at a set frequency"
  (`routes.json store_routes`).
- `--popup=dock,routes` opens the first dock's panel on a page (for pictures); `tools/run/dock_shots.sh OUT` takes the
  three pages at three sizes with the screen check.

## v1.96 · Sea lanes (12 Dec 2026, depth run chunk K2)
- `SeaLanes` (`scripts/sea_lanes.gd`, numbers in `data/sea_lanes.json`, tests `tests/sea_lanes_test.gd`): a grid of
  5 m squares over the whole sea; a square can be sailed where the sea bed is 0.7 m or more under water with 4 m
  to spare each side. A course is the shortest way over such squares (A*), then straightened by line of sight.
- `PlotField.sea_path(a, b)` gives the course; founding boats (`Voyages`), outpost boats (`Outposts.at`), route
  boats and the trading ship all follow it. A founding voyage's days and an outpost boat's reach now use the
  distance sailed, not the straight line.
- Test tools: **Boats steer round land: on/off** and **Show boat courses** (a pale line on the water).
  Flags `--nosealanes`, `--showlanes`. `sea_lanes.json on: false` gives straight lines back.
- The fresh-start game lists every course and fails if one crosses land.

## v1.170 · Supply, demand and the chain (14 Dec 2026; Adam's two mock-ups)
Two screens from the Design canvas "Borgo production screens" (chat session, 14 Dec 2026), put on the game's own
dark panels.
- **The production graph (Production button, or a click on a top-bar number).** A good that families ask for is
  now drawn as **Supply (delivered)** against **Demand** (dashed), both in families a day, with the **shortage**
  shaded. Demand is new in the records: every rent day each town writes down, per good, how many families wanted
  what it gives and how many got it (`wanted`, `got`; `plot_field.gd` after `Records.close`). Saves from before
  v1.170 have no demand for their old days, so the graph starts at the first day that has it. Goods no family asks
  for (stone, lime, coin) keep the old two lines (made or brought in / used or sent away) and the stock graph.
- **The goods list** is grouped by the housing level that first asks for each good, A to Z inside a group, with
  **Sort by: Level / A to Z** above it. Beside each good: a stored good says how many days its stock lasts at the
  last week's use ("3 days", "20+ days", "None left"); a day good says "Enough" or "Short today". A good in
  trouble is red (it used to end in "!").
- **Why** (right): every cause has a number, and the same number stands on the graph above the day it began: a
  rise in demand, then each reason from the records' idle list (click one to go and look, as before). "Who makes
  it" and "Who uses it" stay underneath: they are the only way to jump to a maker's house.
- **Two cards under the graph:** "Short by" (families without it today) and "To fix it" (get the idle families
  working, add so many more, or "enough is made, it does not reach the families").
- **Open ... chain** (bottom right) opens the new **resource chain screen** (`chain_ui.gd` draws it, `chain.gd`
  has the numbers, both read only the records, the works and trades data and the day's carrying tally). After
  Adam's template: a yellow box per maker with its resource box joined under it, a blue box for a storage stop
  (the town's stock) and for the **town's carriers** (porters, mules, carts, each "X of Y busy"; what was lost or
  is waiting; "Carts idle: steps block the way"), the works with its recipe and "Can make N / day", and the
  market at the end with Supply and Demand. Every arrow has a word above and the amount a day below. An arrow on
  which goods were left behind is red and thicker; a market line where families went short is red with a "!".
  A good made from nothing (fish) is one row to the market. A good made at a works or workshop (salted fish,
  flour, bread, clothing, pottery) has a row per input.
- **Where the game differs from the mock-up, on purpose (the rules were not changed):** fresh food cannot wait
  in a store, so there is no "fish in storage": the carriers' box says what was lost. Fish for salting is "Set
  aside from the catch", not a carried trip; stored inputs are "From the town's stock". Carriers belong to the
  whole town, so there is one carriers box, not one per store. Several goods meet one need (fish, bread and
  shellfish are all food): "Demand" is the families who want food, and a line is only marked short when families
  went without food. Figures are the last full day, not a 7-day average.
- Flags for pictures: `--production=good,span` as before; new `--chain=good`. `tools/run/ui_shots.sh` takes both.
- Tests: `chain_test.gd` (new: the chain's numbers on scripted days, the supply and demand view, the cards, the
  sort, the chain button); `production_test.gd` and `why_test.gd` follow the new list and the Why heading.
- Numbers and every word of both screens: `data/ui.json` `production` (`words`, `shortage`, `days_most`) and
  `chain` (`colours`, `words`). Pictures in `docs/progress/v1.170/`.

## v1.171 · The chain draws every place (14 Dec 2026; Adam: "it needs to draw anywhere the goods go")
The chain screen is laid out anew (`chain_ui.gd` `_layout`, numbers in `chain.gd` `row` and `build`).
- **One row per good**, the inputs first and the good itself last (salted fish: a fish row, a salt row, then the
  salting house's own row with its recipe and "Can make N / day"). A long chain scrolls.
- **Every place a good went on the last day gets its own box and arrow**, with the amount: each works or
  workshop that takes it (shown whenever the town has one, red if it got less than it asks), the market (with
  Supply and Demand), the makers' own homes, your boats to other towns, the trading ship, a new town's site,
  buildings going up, new homes, upkeep, the boatyard, kept for tomorrow, and what was lost (spoiled, left unsold,
  no room in the heap; a red box). The list and its words are `ui.json` `chain.ends`, by the records' reason; a
  new reason in `records.json` needs a line there to be drawn. The amounts on a row's arrows add up to what was
  made (a test checks it for fish).
- **Store houses are drawn** (blue, "Store house x N", with what waits there for a carrier) on the way from the
  makers to the market. They are read from the day's work as the game holds it (`trade_by[town].stores`), so they
  show for the last day only. What is set aside for a works or kept at home parts from the line before the store
  houses, as in the rules. A stored good's row passes through "Town stock" first.
- The market's Demand on a day good's row is the families who want it less those fed at the makers' own homes,
  so Supply and the arrow into the market are the same number.
- The works no longer stands once on the right with the inputs meeting in it (v1.170, Adam's template): it is an
  end box on each input's row and the maker on the last row. That is the price of drawing every place.
- Test: `chain_test.gd` rewritten for rows and ends (with a stand-in field for the store houses). Pictures in
  `docs/progress/v1.171/`.

## v1.172 · The chain template, over time (14 Dec 2026; Adam's option A)
v1.171 broke the template Adam had locked, to fit every destination in. This version puts it back and answers
his two other points (one day is useless; the store house must be drawn).
- **The locked template again:** makers on the left with the resource joined under them, storage in the middle,
  the works on the right where the inputs meet, the market at the end. The row whose good also goes to the
  market on its own (fish, in the salted fish chain) is drawn last, so that line crosses nothing.
- **Store houses** stand on a day good's way to the market (blue, "Store house x N", "Fish waiting for a
  carrier"). What is set aside for the works parts from the line before them, as in the rules.
- **Time spans:** Day, Week, Month, All (the production records' spans), opening on **Week**
  (`ui.json` `chain.span`). Every figure is the average per day over the span; the line beside the title says
  how many days that really is. Figures show one decimal when they are not whole.
- **Each day now keeps its store houses and its carrying** in the records (`entry.stores`, `entry.carry`;
  `Chain.stores_today`, `Chain.carry_today`, written in `plot_field.gd` after `Records.close`). Days from before
  v1.172 have neither: over a span with none, today's are shown as the game holds them.
- **The other places a good went are one quiet line** under its box (Adam chose this over small boxes):
  "Also, a day: 10 kept at the makers' own homes, 2 spoiled." Words per records reason: `ui.json` `chain.also`.
- The market's Supply on a row is what families bought there; Demand is the families who want it less those fed
  at the makers' own homes. Still by need: "76" beside salted fish means 76 families want food.
- Makers, the works' count and its reason for stopping are the last day's, whatever the span.
- `chain_test.gd`: the template's model again, plus averages over days, kept store houses and carrying, the Also
  line and the span buttons. Picture in `docs/progress/v1.172/`.

## v1.173 · Built houses stay put (14 Dec 2026; carrying and markets plan, R1)
Adam's major issue from playing v1.170: a lane drawn round the back of a built row planned the row again
(families 6 to 4, trades lost). Houses were not stored: every plot was worked out again from the lanes at each
change and known only by where its front's middle fell.
- **Approved plots are stored** (`Play.fixed`: plot id -> the plot exactly as planned when approved: outline,
  front, facing, looks, and the pieces added to it in `annexes`). Saved with the game (`play.fixed`).
- **Each carries its own id** (`pid`), given once (the middle of its front on the day it was approved) and never
  worked out again. `Play.plot_id` and `PlotField.house_id` return it, so families, levels, trade, roof, stone,
  upgrades and records all hang off it. The 3 m matching of issue 12 is no longer used for stored plots.
- **The planner lays out only the rest** (`Plots.fixed`, `_put_fixed`): stored plots go on the plan first, as
  stored; new plots keep clear of them (`_fits`); back-stretching, pocket pieces and the strip-to-edge change
  skip them; a pocket plot's outline is cut back from any stored plot (`_pocket_part`).
- **An approval belongs to one plot** (`Play.fix_plots`): a stored plot it lies in, else the nearest plot it lies
  in. An approval lying in no plot is dropped, so ground planned afresh is never approved by an old spot. A plot
  with families is never dropped (its approval is put back if anything takes it).
- A stored plot is never removed for standing near a placed building (`_keep_clear`). Placing on, or growing a
  piazza over, approved plots with no house still asks first and takes their approval back, as before (F3).
- Deleting the lane a row faces leaves the row standing (its plots get lane -1, like plots facing a piazza).
- **Old saves:** they have no `play.fixed`; their approved plots are stored after the first plan on loading (the
  issue 12 matching runs for that one step). Checked with a real v1.172 save: same houses, families and levels.
- **Off switch:** flag `--nofixed` (as before v1.173). No button: it is a fault put right, not a look.
- **Tests:** `--play --freshstart --freshdays=N --fixedtest` (lane 2.5 m behind the longest built row, a lane
  beside it, the row's own lane deleted and redrawn, the piazza enlarged, raised and lowered, save and load;
  after each, every stored plot's outline, facing, town, families, levels, trade, roof and stone compared);
  `--fixedonly=a` stops after the first step for pictures; `tests/fixed_plots_test.gd` (17 checks);
  `--loadtest=` now also says how many plots are stored.
- Not done here (R2): a lane can still be drawn through a built house; the house stays, the lane is drawn over it.

## v1.174 · Lanes go round what is there (14 Dec 2026; carrying and markets plan, R2)
Adam chose this over refusing the lane: where a lane being drawn would run through an approved or built plot or
a placed building, it wraps round it and hugs its outline. The preview shows the lane as it will really run.
- **Rules:** `scripts/lane_route.gd` (`LaneRoute`, no drawing). `obstacles()` grows every outline by half a lane
  plus `gap`, joins outlines that then touch (so a row is one thing to go round, and a gap narrower than a lane
  is closed) and takes the ground of the lanes already drawn out again (a new lane can always join an old one).
  `route()` takes the clicked points and, for each stretch that crosses something, walks its outline both ways
  and keeps the shorter way that is open; it pulls the line taut, and where the way round comes on to an old lane
  it stops at that junction. `relax()` then tries the smoothed curve and pushes it off any wall it still clips.
- **No way round** (Claude's pick): where neither way is open (dry land at least `min_height` above the sea, no
  steeper than `max_grade`), the stretch is shown red and the path cannot be finished; the game says so.
- **What counts:** stored plots and the pieces added to them; placed buildings except wells and stalls (the
  piazza is R4's) and shore pieces (a lane may run up to a dock, slipway or boatyard).
- **Where:** `PlotField.route_round` (used by the preview, by finishing a path and by closing a loop). A click
  inside a house ends the lane at its outline. Lanes drawn by scripts (`plots.add_path`) are not routed.
- **Numbers:** `data/plots.json` `lane.round` (`on`, `gap` 0.6 m, `min_height` 0, `max_grade` 1.2).
- **Off switch:** flag `--noround`, or `lane.round.on` false.
- **Tests:** `tests/lane_route_test.gd` (19 checks); `--play --freshstart --freshdays=N --roundtest` (through the
  click path: two clicks either side of a built row; the same with no way round; a path over open ground;
  `--roundonly` stays open for pictures, `--rounddebug` prints the route).

## v1.175 · The piazza is open ground (14 Dec 2026; carrying and markets plan, R3)
Adam chose "open ground": for people and for carrying, the whole piazza is ground to walk across, like a lane.
- **The paving joins the lane network** (`Households.set_lanes(lanes, piazzas)`): each piazza adds places to
  stand (its middle and `piazza_points` 16 round its edge), joined to each other straight across (metres plus
  climb, the lane rate) and to every lane point within `piazza_edge` (3 m) of its edge. Outlines are convex
  (`PiazzaShape` builds a convex hull and `meet` refuses a change that is not), so a straight line stays on the
  paving. It is not a lane: no plots are planned from it, it costs nothing, the paving looks the same.
- **A door or a building hooks on to every lane network in reach** (`Households.hooks`): for each separate
  network within `max_off_lane` (30 m), the point that is least effort to step on to. `_attach` (one point) is
  kept for old callers. A spot on a piazza or at its edge walks the paving at the lane rate.
  `Households.over(map, hooks)` gives the least effort over an effort map; `effort_map` starts from every hook
  of each building.
- **Everything that walks or carries uses it**, because it is in the network itself: needs (`house_efforts`),
  buying and carrying (`Trades.work`: stalls, store house links, carts), which town a spot belongs to
  (`owner_town`), movers (`Movers.route`, `MoversView`). The issue 20 walk straight to the well stays.
- **Carts** (Claude's pick; question for Adam at the end): a cart may cross the paving; it gets on and off only
  by a lane it can use, since a stepped lane's own stretch is still closed to it.
- **Why Adam's lane across the paving did not join the quarry house** (reproduced in
  `tests/piazza_open_test.gd` on a layout like his; his own save was not available): a house hooked on to one
  lane point only, the cheapest to reach. For the quarry house at the right end of the row that point was on
  the right-hand lane. His new lane ended at the row, more than 3.5 m (`effort.join`) from any point of the
  right-hand lane, so the two were still separate networks, and the house stayed on the wrong one.
- **Numbers:** `data/households.json` `effort.piazza_open` (true), `piazza_points` (16).
- **Off switches:** flags `--nopiazzaopen` and `--onehook`; `effort.piazza_open` false.
- **Tests:** `tests/piazza_open_test.gd` (23 checks: before, his lane, after, each half alone, a house really
  cut off); `households_test.gd` check 3 rewritten (a lane within 30 m that does not join yours is now walked to
  over open ground at the off-lane rate; one further than 30 m is still out of reach).

## v1.229 · Arrows like the agreed picture (16 Dec 2026; live goods plan, L1c)
Adam saw the v1.218 arrows and said they differ from what was agreed (`docs/progress/live-goods/arrow-look-green.jpg`;
what he saw: `arrow-wrong-adam-16dec.jpg`). Drawing only; the routes, colours and joining rules are as before.
- **Thinner** lines (a maker's own about 0.2 m, a joined one up to 0.42 m) with a **pale edge you can see** and a faint
  dark outline, and a clear gap of ground between the two ways.
- **Smooth corners:** each bend is rounded with a small curve inside the lane (at most 1.2 m back, never more than 45% of
  either stretch); the line still follows the lane.
- **Chevrons** small and dark, every 1.5 m along each whole way, not restarted on each stretch.
- **One straight head** that stops 0.35 m outside the building or stall it points into, on the ground; the line stops at
  the back of the head; the head is shorter when the last stretch is short.
- **No stubs:** the stubs were the short links from a door to the lane at either end of a way (most of them 1.3 to 3.5 m);
  a link of 3.5 m or less is no longer drawn. No trip is left out: it starts or ends where it meets the lane.
- **The white outline** is now round the building's own shape (an outline shell on its model), not a box on the ground;
  a building with no model keeps the ground outline.
- **From high up** every size grows with the camera's distance (from 60 m, at most 2.2 times), so the lines are still seen,
  and the two ways never touch. The lines are made again when the zoom changes a step.
- **Rules:** `Track.round_corners`, `drop_door_links`, `cut`, `chevrons_along` in `scripts/track.gd`; drawing in
  `scripts/track_view.gd`; numbers in `data/track.json`.
- **Pictures:** `docs/progress/live-goods/L1c-side-by-side.jpg` (the target, what Adam saw, the same view now, from high up,
  and a slow trip).

## v1.228 · Live fish on (16 Dec 2026; live goods plan, L6)
- **Live fish is switched on** (`data/live_fish.json` "on": true; Test tools "Live fish" or `--nolivefish` turns it off).
  The same scripted games with it off and on, 30 days each: two towns and three towns, 89 of 89 families fed in both,
  no fish spoiled, the same approval and coin. Fish first on a stall at about 13:00. Costs here: a game step about 0.25 ms
  longer, the end of the day 2 to 5% longer; 250 loads and shoppers out at once take 0.29 ms a step. Full table in
  `claude/handoff-2026-12-16-live-goods-run.md`.
- **Mended:** carriers and loads out at the turn of the day kept the old day's times, so a carrier out late stayed busy
  all the next day and fish piled up where the boats landed (in every version from v1.223, but only with the switch on).
- **Tuned:** families the daily sum would give fish (those with no other food) shop first; others only from 18:00
  (`others_from_h`).
- **Test:** `tests/live_fish_test.gd` (30 checks, with the turn of the day and a badly laid out town); `--play
  --freshstart --freshquiet --l6test=two-towns` or `=three-towns` (`=diag` for 10 days and where it goes wrong).

## v1.227 · Materials carried to the house (16 Dec 2026; live goods plan, U2)
Adam: "the required resources must be transported to it."
- **What you see:** approve an upgrade: the scaffolding goes up, and the card says "Waiting for its materials: 0 of 2
  stone, 0 of 2 wood, 0 of 1 lime carried". Show stone (or wood, lime, tiles) on the map: arrows run from the store house
  (or the heap at the well) to each house being made bigger, and the loads walk there with their picture and number. When
  everything has come, the building time of U1 (about a day) starts.
- **Paying:** the goods are set aside when you approve (taken from the stock, so nothing else spends them), as are the
  builders' coin. **Call it off** on the card gives them all back until the building starts; a house removed does the same.
- **Real loads:** a person 3, a mule 8, a cart 20; stone takes 2 places (1, 4, 10). The town's carts, mules and two
  porters carry them. This is the only live load for stone, wood, lime and tiles; their making, storing and selling stay
  as they are, and new houses keep their present way. Real whether live fish is on or off.
- **No way there:** the card and the map say so (a red 0), and nothing is lost.
- **Rules:** `scripts/building_works.gd` (`carry`, `wanting`, `supplied`, `call_off`); `PlotField._works_carry`.
  `building_works.json` carried = false: the builders start at once, as in v1.222.
- **Also (live fish, L6 tuning):** families the daily sum would have given fish shop first.
- **Test:** `tests/works_carry_test.gd` (13 checks: every piece over 30 days, no lane, a lane deleted in the middle,
  called off, a save with loads on the road); `--play --freshstart --freshquiet --u2test` under xvfb.

## v1.226 · See live fish happen (16 Dec 2026; live goods plan, L5; behind the live fish switch)
- **What you see (with Live fish on, Test tools):** show fish on the map (right-click it on the top bar). Each load on its
  way is a plain block with the fish picture and its number on the same badge as the marks, just above and beside it,
  moving along the lane; someone walking back empty has none. Loads close together going the same way share one badge
  with the sum. A shopper walking a fish home shows a 1 only when the camera is close or the mouse is on them.
- **The marks say what is true now:** where each boat landed, each store house and each stall show the fish there at
  this moment, every five game minutes; the food panel's fish number is live too. The same fish never shows in two places.
- **A family's card** says how many meals of fish are in its larder and where its last meal came from.
- **Drawing:** `scripts/live_view.gd` (class `LiveView`), numbers in `data/live_view.json`.
- **Test:** `--play --freshstart --freshquiet --l5test` under xvfb (185 looks through a day: the marks always matched the
  fish truly there; pictures of a load leaving the boat, a load leaving for the stall, and the stall going up).
- **Not done:** the Production screen's fish graph still shows the daily sum; carriers are plain blocks.

## v1.225 · Calm water behind breakwalls (16 Dec 2026; live goods plan, W1)
Adam chose it: water behind a breakwall is calm, and boats in calm water unload faster, so a breakwall is worth its stone.
- **What counts as calm:** from a boat's spot the game looks out in 24 directions as far as 90 m. A direction that meets
  no land and no breakwall looks out to open sea (piers on posts do not block it). The share open gives three steps:
  open, half sheltered (45% or less open), calm (15% or less). A natural cove is partly calm already.
- **What it changes:** a dock's crane and the hands on the quay load and land 1.33 times as much a day in half sheltered
  water and twice as much in calm water; a beached boat the same. Open water is the time the game had before, so no
  present town loses. With live fish on, a fishing boat unloads in 30, 23 or 15 minutes before its catch is ashore, and
  the choice of parking spot counts it.
- **Shown:** while a breakwall is drawn, the water it would make calmer is tinted, as each corner is clicked. The cards
  of docks, piers and breakwalls (and fishing houses with live fish) say "Calm water: boats unload quickly" or "Open
  water: slow to unload". The water itself is not drawn flatter (the sea shader has no cheap way to do it here).
- **Cost:** worked out only when a wall, dock or pier changes (about 5 ms a spot here), never every frame.
- **Rules:** `scripts/calm.gd` (class `Calm`), numbers in `data/calm.json`.
- **Test:** `tests/calm_test.gd` (7 checks); `--play --freshstart --freshquiet --w1test` under xvfb.

## v1.224 · The harbour matters (16 Dec 2026; live goods plan, L3; behind the live fish switch)
Adam's idea: where you park boats and how you build the harbour decides how much walking there is.
- **With live fish on, each fishing boat parks** at the quickest spot to its drop-off: **at anchor** off the house (the
  catch is rowed ashore first, 45 minutes, in data), **on a boat ramp** in landing reach (one boat a ramp), or **at a berth**
  on a dock or pier of its town (carried along the deck). Route and outpost boats keep first claim on the berths; a berth
  must be deep enough for a gozzo. Worked out again whenever the lanes or buildings change, from the next trip on.
- **The fishing house's card** says where its boat parks and how long the catch takes to reach the drop-off.
- **No loss for a house with no dock near** while live fish is on (`feeds_no_dock`): the longer carry is the cost.
- **Boats never through a deck** (switch on or off): since v1.221 fishing and anchovy boats keep off drawn piers as route
  boats already did, and go round with bends where they must. The dockhouse is a drop-off, as it already was.
- **Rules:** `LiveFish.pick_parking`, `PlotField._live_park`; numbers in `live_fish.json` "parking".
- **Test:** `tests/live_fish_test.gd` (27 checks: the same three fishing houses anchored, on ramps and at berths beside
  the store house; the last fish reaches the store at 15:40, 14:55 and 14:40); `--l3test` (a second pier beside the
  first, 10 days with live fish on: 110 courses, none across a deck). Since this version a fishing boat's mooring is never under a
  deck, its straight course is checked every metre, and a course with bends is kept only if every metre is clear; where
  none is clear the boat stays moored (in the test 3 of 9; its catch still counts).
- **Not done:** the boat is still drawn at its old mooring, not at the berth it uses; a house whose boat has no way out
  does not say so on its card yet.

## v1.223 · Live fish: the rules, switched off (16 Dec 2026; live goods plan, L2)
Adam: goods that are truly live, starting with fish. Built and tested behind a switch that stays **off** until L6.
- **Switch:** `data/live_fish.json` "on" (false), Test tools "Live fish", flag `--livefish` (`--nolivefish` off). Off is
  the game exactly as before.
- **With it on:** a fish is in one place at a time. Boats land where they park (a ramp, dock or pier near the house,
  else ashore by it), home between 12:00 and 14:30. The fishing family keeps its own share. Person 1 of the fishing house
  carries 3 at a time to the store house in reach, else straight to the stall. Mules (8) and carts (20) take it on from
  the store house to its stalls, and wait for a fuller load unless they are full, nothing more is coming, they have
  waited an hour, or the stall is empty with families waiting. Person 2 of every other family walks to its stall once a
  day when its larder has room and fish is there not spoken for (set aside when they set out), and walks it home. Each
  home keeps one meal of fish; a family eats from its larder at 19:00 and has fish when it did. Fish stays fresh until
  the end of the day after it is landed. A new family starts with a full larder.
- **The daily sum still decides the ways** (which store or stall each house sends to, which stalls a store serves); the
  live rules act them out hour by hour, in fixed 5-minute steps, so slow and fast give the same. The other foods stay on
  the daily sum; a family fed by live fish is not fed again by fish from the sum. Tuna stays on the daily sum.
- **Changes in the day:** a load on its way finishes along the way it set out on; loads not yet left use the new lanes at
  once; with no way the fish waits where it is, marked stuck; a removed stall's loads go to the nearest other one, else
  back; a shopper whose home has gone puts the fish back on the stall.
- **Saved:** loads on the road, fish in each place and larders. An old save starts with full larders and no loads out.
- **Loads in data:** a person 3, a mule 8, a cart 20; stone takes 2 places (1, 4, 10).
- **Rules:** `scripts/live_fish.gd` (class `LiveFish`); joined to the daily sum in `plot_field.gd` (`live_plan`,
  `live_tick`, `_live_join`); `Trades` skips the day's carrying sum for a live good.
- **Test:** `tests/live_fish_test.gd` (24 checks); `--play --freshstart --freshquiet --l2check` (live fish on for some
  days in the scripted town, every fish counted, a save in the middle of the day).

## v1.222 · Scaffolding on upgrades (16 Dec 2026; live goods plan, U1)
Adam: "when a house is clicked approved, it gets scaffolding and the required resources must be transported to it."
This chunk is the scaffolding and the building time; carrying the materials is U2.
- **What you see:** approve an upgrade and scaffolding goes up round the house at once, on the walls open to the air
  (not on a wall shared with a neighbour). The house keeps its look inside it. About a game day later the scaffolding
  comes down and the house shows its new level and height straight away, in the same redraw (before, the new height
  often showed only a redraw later).
- **The family** goes on living and working there and counts as its old level until the work is done.
- **Paying:** as before, when you approve; refused with the reason if the town is short. Approving again while the work
  stands does nothing.
- **The card** says "Being made bigger: about 5 hours left".
- **Rules:** `scripts/building_works.gd` (class `BuildingWorks`), numbers in `data/building_works.json` (on = false: a
  house moves up at once, as before). Saved; a plot that moves a little keeps its work.
- **Cost:** ten houses' scaffolding put up at once took about 10 ms here (189 pieces).
- **Test:** `--play --freshstart --freshquiet --u1test` under xvfb.

## v1.221 · Stone breakwalls (16 Dec 2026; live goods plan, L4)
Adam: "add drawing stone breakwalls into game, this will be just grey box placeholder for now".
- **What you see:** Build menu, Harbour, **Breakwall**. Click a start on the shore (or on the end of a breakwall), then
  click each corner, so it can have several straight runs such as an L. Enter or a right-click finishes, Backspace takes a
  point back, Esc gives up. The preview is white where it may go and red where it may not, with the reason. Plain grey
  boxes, from the sea bed to 1.5 m above the water, 4 m wide.
- **Cost:** 2 stone for every 2.4 m (rounded up). Taking it away (Roads, Delete a path, click it) gives half back.
- **Refused:** across land, in water deeper than 12 m, runs under 4 m, through a pier, dock, ramp or building, and
  anything that would shut a harbour in (every dock's, pier's and ramp's way to the open sea, and every course sailed
  today, must stay open).
- **Boats go round it:** route, outpost and trading boats steer round it (the same blocks as piers); fishing, anchovy and
  ramp boats keep their courses clear of it, and of drawn piers, taking a course with bends round it when no straight
  one is clear (`BoatRoutes.plan` with a way round; `BoatRoutes.along`). L3 can use the same.
- **Not yet:** no berths on it, nobody walks on it, no calm water behind it (W1).
- **Rules:** `scripts/breakwall.gd`, numbers and words in `data/breakwall.json`; the tool and drawing in `plot_field.gd`.
- **Test:** `tests/breakwall_test.gd` (15 checks); `--play --freshstart --freshquiet --l4test` under xvfb.

## v1.220 · Plots suggested only when asked (15 Dec 2026; live goods plan, P1)
Adam: "this sounds good. Can we add this in as a toggle?"
- **What you see:** drawing a road suggests no plots. Open Change plots and press **Suggest plots**, then drag along one
  side of a lane or a piazza's edge: the stretch lights up on the side the mouse is on, and when you let go plots are
  suggested there only. A plain click asks for that whole side between the two nearest junctions or lane ends. Esc
  gives up. **Clear suggestions** removes every suggestion of the town that is not approved. If nothing fits the game says
  why: too far from water, too steep, or no room.
- **What stays:** every rule of the planner (water line, steepness, sizes, shared walls, deleted ground); approved, built
  and hand-changed plots are never touched. Asked stretches are kept with the town and in the save; a lane moved or added
  nearby plans only those stretches again.
- **Setting:** Test tools, "Suggest plots: when asked / along every road" (when asked is the game's rule). An old save
  keeps its suggestions until you clear them. Scripted games and tests use "along every road" unless they pass `--askplots`.
- **Faster:** lanes far from every asked stretch are not planned at all.
- **Rules:** `scripts/suggest.gd` (class `Suggest`), numbers and words in `data/suggest.json`; the planner skips lanes by
  `Plots.want_line`; `PlotField.asked_only` keeps only asked suggestions.
- **Test:** `--play --freshstart --freshquiet --p1test` under xvfb (real clicks: a road, the drag, Approve, a second road,
  save and load).

## v1.219 · One picture, one number (15 Dec 2026; live goods plan, L1b)
Adam: marks on the map as Foundation does them, the good's picture and one number; and a simpler food panel.
- **Marks:** a shown good's mark is its picture on a pale tile and one bold white number on a dark box: how many are
  there now. No words on the map. Places close together of one kind share one badge with their numbers added. A red
  number means something is wrong (a fisher with no boat, goods waiting for a carrier); a plain 0 is normal (sold out,
  waiting). Red takes over from orange as the trouble colour. Stored goods show their real count; goods still on the
  daily sum show what was left when the day was settled, often 0.
- **Cards:** the words that were on the marks (makes a day, sold today, held by the town) and the trip words are on the
  building's card while the good is shown (house cards and building cards).
- **Food panel** (hover food on the top bar; the bar itself is unchanged): "Food", "N families have", "N families need"
  in red (left out at 0), then each food as its picture and the number the town has now, two columns, the name on hover.
  A food shows once any of your towns has made it or brought it in, then always, at 0 too. Saved; an old save works it
  out from its records and stock. The production graph button and the right-click line stay.
- **New pictures:** tuna and bread (rendered like the others); anchovies use the anchovy picture.
- **Rules:** `Track.marks` (n, red, places), `Track.words_at`; `TownBar.food_lines`; `Records.foods_seen`,
  `note_seen`, `seen_from_past`. Drawing in `track_view.gd` and `game_ui.gd`. Numbers in `track.json` (badge) and
  `ui.json` (top_bar food_cols, food_icon).
- **Test:** `tests/track_test.gd` (46 checks), `tests/food_panel_test.gd` (11 checks); pictures by `--arrowshots`.

## v1.218 · Arrows you can read (15 Dec 2026; live goods plan, L1)
Adam: arrows along the lanes really used, joined like streams into a river, the two ways side by side, no numbers on
them, coloured by how quick the trip is; and a fish picture that only means fish.
- **What you see:** show a good on the map (right-click it on the top bar). Each load's way is a thin bright line with a
  pale edge and a faint dark outline, small dark chevrons along it, and one large head where it arrives. Lines along the
  same stretch the same way join into one a little thicker; opposite ways sit side by side, each on the left of its own
  way, inside the 3 m lane. Green is a quick trip, yellow slow (effort 120 to 180), red very slow (over 180), measured on
  the way walked, one way, metres plus climb. The store houses, stalls and workshops the lines go to get a soft white outline.
- **New lines:** each maker's house to the store house (or straight to the stall), starting at the house that made the
  goods, not the seller's; the store to each workshop for what it used (clay to the potter).
- **Cards:** while a good is shown, a building's card lists its trips in words, such as "Fish to the store house: slow,
  a long walk with steps".
- **Pictures:** fish has its own picture, used only for fish; food on the top bar has fish, lemon and wine together;
  salted fish has its own. The Map panel's good buttons carry the pictures too.
- **Rules:** `Track.flows`, `ribbons`, `chevrons`, `heads`, `effort_of`, `pace_of`, `trip_words` in `scripts/track.gd`;
  each trip is kept by `Trades.work` (`trips`); drawing in `scripts/track_view.gd`. Numbers in `data/track.json`.
- **Test:** `tests/live_arrows_test.gd` (27 checks); pictures `--play --freshstart --freshquiet --arrowshots=<folder>/`
  under xvfb.

## v1.217 · Country cottages (15 Dec 2026)
Adam: houses for "areas that are serviced by a cistern ... standardized assets that just pop up on their own, not ones
that auto fit to plot sizes". His choice: place a cistern and cottages appear round it by themselves as families arrive.
- **What you see:** build a cistern beyond the wells, near a lane. Green outlines show where cottages will stand. Families
  move in as they arrive. Three models, each at level 1 and level 2 (`tools/kit/props/COTTAGES.md`), on a level yard with
  a rubble base, retaining walls where it is dug into the hill, and steps down.
- **Rules:** `scripts/cottages.gd` (class `Cottages`), numbers in `data/cottages.json`. A cottage is an ordinary stored,
  approved plot with a `cottage` key and id `cot:N`, so needs, levels, functions, saving and upgrades are the same as any
  house. Up to what the cistern feeds (8), within 60 m of it, its yard within 20 m of a lane, only where the cistern (not
  a well) gives the water. On steeper ground the yard is smaller and the loose things round the house are left out.
- **Plots along the lane are no longer suggested on a cistern's ground.** Approved plots and houses there stay.
- **Taking one away:** Approve plots, hold Shift, drag over an empty one. None comes back on that spot. Taking the
  cistern away takes its empty cottages; lived-in ones stay.
- **When it looks for spots:** only when the lanes or buildings near a cistern change (about 0.1 to 0.2 s here).
- **Off switch:** Test tools, "Cottages round cisterns", or the flag `--nocottages`.
- **Test:** `tests/cottages_test.gd` (55 checks); `--play --freshstart --freshdays=20 --cottagetest` (headless = rules
  only; under xvfb at 1600x900 = the Build menu and a click, pictures with `--cottageshots=<prefix>`). `--cisterntest` now
  switches cottages off, as it tests plots along the lane.

## v1.216 · A freeze log (15 Dec 2026; carrying and markets plan, Q1)

- **Measuring only: nothing in the game changed speed.**
- **Every frame longer than a quarter of a second (250 ms, in `data/freeze_log.json`) writes one line** to a log file
  on this computer: the time, the version, the game day and speed, how long the freeze lasted, **what set it off**
  (end of day, a ship or route's news, a family arriving, a plot approved, an upgrade approved, a lane being drawn, a
  lane drawn (finished), a lane deleted, a building placed, a save, a load, or "not known"), how many whole redraws
  ran and how many planned the plots again, the time in each part (planning plots, the families' day, the uphill
  map, lanes, finding a lane's way round, yards, buildings, houses, town life, autosave, other game scripts, drawing
  the picture, and the rest), and counts: towns, families, houses, building sites, lanes, boats, routes, voyages,
  scene nodes, draw calls, memory and whether Movers is on.
- **Every minute a plain line** as well: average and worst frame, script time, the same counts, and minutes since the
  game was opened or a save was loaded.
- **Where it is:** Test tools +, "Freeze log: on" and "Open the freeze log folder". The newest file is the last by name;
  the last 8 sessions are kept. Nothing is sent anywhere. The browser build has no log.
- **What it costs:** about 0.2 ms a frame (measured over 240 frames); the lines are kept in memory and written out
  every 5 seconds and on quitting. The script time of an empty new game is 6.90 ms a frame, as before.
- **What the test saw on the cloud machine** (no graphics card, so not the same as a PC): almost all of each slow
  frame is drawing the picture (1.6 to 2.4 s). A finished lane in a 30-day town: planning the plots 198 ms, finding
  the way round 1 ms, the rest of the redraw about 600 ms, drawing the picture 1,591 ms. While a lane is being drawn
  (the mouse moving) the game's work is tiny (1 to 2 ms); the time is the picture.
- Tests: window test `--freezetest` (with `--freshstart --freshdays=30`): freezes from the end of a day, a plot
  approved (Approve tool and a click), a lane drawn (Roads tool, two clicks and Enter), a building placed (Build,
  its card and a click) and a save, each with a line naming the right cause and parts that account for 98 to 99% of
  the freeze. The test lowers the limit to 40 ms so each step is caught. All rule tests pass.
- **The save test fails, and did before this run's last chunks:** straight after loading, two houses are drawn one
  level apart from how they were drawn before saving (for example 11 at level 1 and 10 at level 2, then 9 and 12).
  The next five days match exactly, so the game itself is the same; only that first drawing differs. The same failure
  is there at v1.209, so it is older than Gorgona, the fishing chunks, the osteria and the freeze log. Not fixed here.
- Off: the Test tools switch, `on` in `data/freeze_log.json`, or the flag `--nofreezelog`.
- `godot-web/index.pck` is 70121460 bytes of the 104,857,600 allowed.

## v1.215 · An osteria house on the piazza (15 Dec 2026; carrying and markets plan, O1)

- **An osteria can now be a house function,** picked on the house's Function tab like any trade. The
  placeable osteria building stays as it was.
- **Only a house that touches a piazza or a piazzetta** (within 1.5 m of its edge) is offered it. Any
  other house has the button held down, and its card says in red "Osteria: it must touch a piazza or
  piazzetta."
- **Its colour is lime green,** which no other trade uses (Claude's pick).
- **Out the front, on the paving:** a striped awning on the house wall (a new model), two café tables with
  chairs (the kit's `cafe_set`), a planter and pot plants.
- **It works like the placeable osteria** (Claude's pick): it pours the winemakers' wine and serves the
  level 3 "osteria in reach" need with the same reach (260). The difference is that the house's own
  family keeps the inn, so it needs no plain home nearby for an innkeeper. (In the game this is an
  invisible osteria kept at the piazza's edge in front of the house; it comes and goes with the function.)
- **How it looks** (PC renderer, `docs/progress/v1.215/pc/`): on the piazzetta it looks right, a lime
  house with its striped awning and two tables with green chairs on the paving below its windows. On the
  main piazza the house was a bare stone one at level 1, so the awning hangs over a window rather than a
  door, and the tables sit a step away beyond the piazza's low edge wall. From above both read clearly.
- In the scripted town only one built house touches the main piazza (a fishing house); the test turned
  it into an osteria house. No family there was at level 3 yet on day 40, so it poured no wine that day;
  the rule test shows it pouring and its own family as innkeeper.
- Fixed while testing: after loading a save, the piazza check pointed at the old game field.
- Off switch: take `osteria_house` out of `play.json` functions.
- Tests: `tests/osteria_house_test.gd` (11 checks). Window test `--o1test`: the Function tab and the
  osteria button by real clicks on a piazza house and a piazzetta house, and on a far house (button held
  down, the reason shown). The piazzetta was placed by the game's own piazzetta function (B1's tool).
- `godot-web/index.pck` is 70105892 bytes of the 104,857,600 allowed.

## v1.214 · Anchovies and the lampara (15 Dec 2026; carrying and markets plan, F4)

- **Anchovy grounds** are new spots in the sea, marked on the map in magenta like the shellfish beds
  (Claude's pick, five in all): two off Capraia (off Porto Vecchio at [111, -48] and off Cala del Ceppo at
  [101, 46], island metres), one each off Giannutri [77, -61], Palmaria [59, 58] and Gorgona [-39, -87].
- **The anchovy family** is a new house function, picked on a house's Function tab like the shellfish
  family: only on a shore plot within 45 m of a ground. Its colour is magenta, which no other trade uses
  (Claude's pick). It feeds four families, itself included, and its gozzo is one of the town's.
- **Anchovies are their own food** (Claude's pick), separate from fish, so a family with fish and
  anchovies has two kinds of food. They are sold at the new **anchovy stall** (30 coin, in Build, Food
  and market): trays of anchovies on salt and in a heap, a new model. Anchovies can also go by sea route
  and to the trade post.
- **Night fishing:** the anchovy gozzo lies at its mooring by day, goes out at sunset, sits on its ground
  through the night with its lamp lit, and is home at dawn. The lamp is a new model, a lampara on a pole
  at the bow, with a warm glow, a soft halo and a real light on the water.
- **How it looks** (PC renderer pictures in `docs/progress/v1.214/pc/`): from the town and from the sea
  the lit boat reads well, a small warm light with its reflection running across the dark water, and it is
  a little cute. Close up the lamp lights the inside of the boat and picks out the hull. The halo is a
  plain soft disc, and at 9 m it is a big orange blob behind the boat; at 5 m and from the town it looks
  right. The browser renderer shows the same, a little flatter.
- **Off switches:** `--nonightboats` (the boat goes out by day, with no lamp); the trade itself by taking
  `anchovy` out of `play.json` functions.
- Tests: `tests/anchovy_test.gd` (22 checks). Window test `--f4test`: the house's Function tab opened by
  real clicks and the anchovy button clicked; the stall placed through Build, its group and its card, with a
  click on the piazza; a day played; the boat checked at midday (at its mooring, lamp dark) and at night
  (49 m out, lamp lit). The test lent the town 30 coin for the stall and two gozzos for the boats, and says so.
- `godot-web/index.pck` is 70085372 bytes of the 104,857,600 allowed.

## v1.213 · A fishing house's boats on its card (15 Dec 2026; carrying and markets plan, F3)

- **Level 1 to 2 needs a free gozzo** of the town's (no boatyard needed). With none free the card shows
  "✗ Needs a free gozzo (the town has 0 free)" in red, the banner says the boats are not ready, and the
  Upgrade button cannot be pressed.
- **Level 2 to 3 and 3 to 4 need a boatyard in the town and a berth deep enough for a leudo** (3.5 m of
  water, Part H's depth rule). The boatyard builds the leudo as part of the upgrade: 10 wood and 20 coin
  on top of the level's cost. The lines go green when met.
- **The house's boats follow its level,** not its families: a level 3 house has a gozzo and a leudo even
  while its third family has yet to come (the leudo sails once two families can crew it).
- **Old boats vanish on upgrade:** at level 3 and 4 one of the town's gozzos is broken up, not given back.
- **If a house drops a level, its boats drop with it:** a leudo turns back into a gozzo of the town's,
  for free (tested: 5 gozzos -> 6). Nothing in the game lowers a house's level yet; the rule waits for
  that (a question for Adam).
- Free boats already show on the top bar (each kind as free of total, since Part T).
- The third food a level 3 house needs is left to come from another town or from trade: no rule gives
  it one.
- **What it changes:** in the scripted town every fishing house now stops at level 2 by day 60, because
  its deepest berth has 3.1 m of water. Before this version it had houses at level 3 and 4. A town needs a
  pier or a deeper dock for leudos.
- Off switch: `fleet.upgrade` in `data/trades.json` (remove a level's entry), or `--nofleet` for all of
  Part F's fleet.
- Window test `--f3test`: the card opened by real clicks on the house, the held-down button clicked (the
  house stays at level 1). The families' readiness was set by the test, and the payment was asked of the
  game's own upgrade rule. Pictures: `docs/progress/v1.213/`.
- `godot-web/index.pck` is 69835996 bytes of the 104,857,600 allowed.

## v1.212 · Leudos and tuna (15 Dec 2026; carrying and markets plan, F2)

- **Fishing houses stop at level 4.** Other houses keep level 5. The card of a level 4 fishing house says
  "This fishing house is at level 4, the highest a fishing house reaches".
- **The boats change with the level:** 1 family: 1 gozzo; 2: 2 gozzos; 3: 1 gozzo and 1 leudo (two
  families crew the leudo); 4: 2 leudos. The card shows the house's boats ("Its boats: 1 gozzo and 1 leudo.
  Each leudo also brings 5 tuna a day."), and the leudos lie off the shore beside the gozzos.
- **Tuna is a new food,** sold at the fish stall by the same seller. A gozzo catches 5 fish, a leudo 10
  fish and 5 tuna: level 1 gives 5 fish, 2 gives 10, 3 gives 15 fish and 5 tuna, 4 gives 20 fish and 10
  tuna. The house's own families eat of its own fish and tuna quietly and never buy them back.
- Only the house's gozzos are taken from the town's boats. A leudo belongs to the house (how it is paid
  for and built is F3, next); for now a house simply has one when it reaches level 3.
- Tuna can go by sea route and to the trade post (sells for 1 coin).
- In the scripted game on day 60: one fishing house at level 4 and two at level 3; the leudos brought 30
  tuna, of which the crews ate 10 and 20 were sold.
- **Off switch:** `fleet.on` in `data/trades.json` (fishing), or the flag `--nofleet`.
- Tests: `tests/fleet_test.gd` (47 checks); the old boatyard checks are pinned to the off switch. Window
  test `--f2test`: the fishing house's card opened by a click. Picture: `docs/progress/v1.212/`.
- `godot-web/index.pck` is 69824684 bytes of the 104,857,600 allowed.

## v1.211 · The fish graph shows what is left over (15 Dec 2026; carrying and markets plan, F1)

- **A fishing family now feeds itself first, quietly, on top of its catch.** A gozzo's 5 fish are all left
  over for the stall. Before, the family's own meal came out of the 5, so the chain screen said 5 a day
  made and 4 carried. Now it says 5 and 5 (in the scripted town on day 14: "Fisher families x 3, Fish
  15 / day, Transport 15 / day, Market supply 15, demand 15").
- **The same at every level:** a fishing house of N families feeds its N quietly and leaves N x 5. A
  beached boat (no slipway or dock) leaves its 4 whole.
- **Crew families eat their own catch** and never buy it back: none of what is sold goes to them.
- **The chain screen shows what is left over, for every good:** the number in a maker's box is what was
  made less what the makers' own families used at home. For fish the line "kept at the makers' own homes"
  is gone, since that share is quiet now. Other goods (shellfish, bread, wood) keep that line and their
  rule: their makers' own share still comes out of what they make.
- **This is a balance change:** each fishing family now feeds one more family than before (25% more fish
  to the stalls). In the scripted game the town runs about three days ahead by day 30 and has 62 families
  on day 60 against 58 under the old rule; its records still add up.
- **Off switch:** `own_quiet` in `data/trades.json` (fishing), or the flag `--noquietown`.
- Tests: `tests/quiet_own_test.gd` (35 checks). The older fish checks in five test files are pinned to the
  off switch, so they still prove the old rule works. Window test `--f1test`: the chain screen was opened
  as a player does (Production on the tool bar, the Fish row, the chain button, the Day span), by input
  events. Picture: `docs/progress/v1.211/`.
- Tuna (F2) is not in yet, so "tuna included" is not tested here; the rule is written per trade and will
  cover it.
- `godot-web/index.pck` is 69814700 bytes of the 104,857,600 allowed.

## v1.210 · Gorgona in the sea (15 Dec 2026; carrying and markets plan, N2)

- **Gorgona is in the game.** It lies north-west of Capraia at (-40, -560) in the sea's metres: its middle
  is 561 m from Capraia's middle and 615 m from Palmaria's (920 m from Giannutri's).
  The whole-sea view and the camera's furthest zoom were widened to take it in
  (`data/sea.json`). It has its own stone, "Gorgona green stone" (`data/stone.json`).
- **It starts uncharted,** in new games and in old saves alike. A gozzo sent from a dock charts it
  (392 m by its course, 2 days out), then a town is founded on either spring by a loaded boat, as on
  Giannutri.
- **New rule: no lane over a cliff.** Where the ground under a path is steeper than 1.2 m up per metre
  for 4 m or more, that stretch shows red and Enter makes no lane; the panel says "A lane cannot climb a
  cliff (the red stretch)...". This holds on every island. Off switches: the flag `--nocliffrule`, or
  `lane.cliff.on` in `data/plots.json`.
- **New rule: no way by land over a cliff.** The search for a way between two towns (land routes,
  carriers, mules) no longer steps across ground that steep (`cliff_grade` in `data/haul.json`; 0 = off).
  Before it, the coarse search found a "way" straight over Gorgona's mountains (effort 1,125). Capraia's
  two springs are joined exactly as before.
- **New rule: a spring beyond the mountains is founded by boat.** From a town on one plain, a well on the
  other plain's spring is refused with "That spring is beyond the mountains: no lane can reach it. Load a
  boat first...". Before this the game would have started a site there that carriers could never reach.
- **Played by script** (`--play --playtest --chart --playisland=gorgona --playisland=gorgona_west
  --gorgonatest`, in a window): the gozzo charts the island; a tartana founds **Cala Scirocco** on the
  south-east spring and another founds **Cala Martina** on the north-west one (each site wanted a little
  more stone than one boat brought, because its piazza is levelled on sloping ground, so a second boat
  went); 16 and 12 houses go up, of which 3 and 1 were made a floor taller by a bank; a land route
  between the two is refused ("There is no way by land between these towns."); a gozzo route beach to
  beach delivers stone the next day; a lane across the mountains drawn with the Roads tool by clicks is
  refused; no plot of either town lies across the mountains from its well, and neither well gives water
  on the other plain.
- **The water line** (Part W) covers 69% of the ground a house could stand on on the south-east side
  and 84% on the north-west side. Most of the rest is ledges up in the mountains that nothing reaches;
  leaving those out it is 86% and 97%.
- **Old saves load:** a save from v1.207 loads as before, with "not yet charted: gorgona".
- **Speed and size:** the game's own work each frame is 6.90 ms before and 6.90 ms after (measured
  without drawing; drawing speed cannot be measured fairly on the build machine, which has no graphics
  card). `godot-web/index.pck` is 69,809,532 bytes of the 104,857,600 allowed.
- **Not done:** the long scripted game (`data/fresh_start.json`) does not go to Gorgona. Adding steps to
  it would move the numbers every other town test is compared against; Gorgona has its own script
  instead (`data/play.json`, `gorgona` and `gorgona_west`).
- Tests: `tests/gorgona_test.gd` (17 checks). Pictures: `docs/progress/v1.210/`.

## v1.209 · Gorgona's ground (15 Dec 2026; carrying and markets plan, N1)

- **The fourth island's ground is made, from Adam's sketch. It is not in the game yet** (that is N2, next);
  nothing a player sees changed in this version except the label.
- **Gorgona** (Claude's pick of name): about 234 m by 164 m, land 26,020 m2. High mountains nobody can cross
  run from the south-west coast to the north-east arm (crests 42 to 70 m, highest point 93 m), with a small
  plain in the north-west and a big one in the south-east, each with one spring, joined only by sea.
- **The plains are not flat:** they fall to the sea at about 13 cm a metre with low banks along Adam's blue
  lines. 82% of the ground a family can reach is "sloping" (houses shrink a little and may gain a floor),
  11% gentle, 7% steep but buildable.
- **Size:** by the size measure it holds 474 families against Capraia's 702: **67%** (Adam asked for 50 to
  75%).
- **Level 1 resources:** three fishing grounds, two woods, two quarry rocks with knolls.
- **Checks:** `check_island.py gorgona`: all checks pass, both springs "fit for a well and piazza".
  `island_size.py capraia gorgona`: 67%; the second spring cannot be walked to from the first, even if
  walkers managed ground half as steep again as the game's cliff limit.
- **Maps:** `docs/progress/island4/four-islands.png` (all four islands at one scale) and
  `docs/progress/island4/gorgona-slopes.png` (the plains by slope).
- **How it was made, every number, and what is a guess:** `tools/island/ISLAND4.md`.
- **What is weak (honest):** nothing has been seen in Godot yet; the mountains are near-vertical walls on a
  height grid and may look stretched; the springs were moved 4 and 8 m inland from the sketch so a well
  fits; the banks are 1.2 m, lower than first meant; there is almost no ground for cisterns.

## v1.208 · Cisterns (15 Dec 2026; carrying and markets plan, W2)

- **A new building, the cistern**: a rainwater tank that needs no spring. Build menu, "Town and water".
  It opens hill ground beyond the wells' water line (v1.207) for homes.
- **Cistern houses.** A house that no well reaches, but a cistern does, lives on rainwater: it counts as
  having water, and it **stops at level 2**. A house in reach of both a well and a cistern is a well house
  and takes no place at the cistern.
- **A cistern feeds at most 8 houses** (Claude's pick, for Adam to tune), the nearest by walking effort
  first, none further than a well's own reach (effort 140). Houses that stand or are approved choose before
  suggested plots do. Each cistern belongs to the town whose ground it stands on and feeds that town only.
- **The water line follows it.** Round a cistern with room, plots are suggested again: exactly as many as
  it can still feed. The lane marking turns blue there, and the hover says "In reach of a cistern with room
  ... Homes here live on rainwater and stop at level 2." When the cistern is full the ground goes red again.
- **What the cards say.** The house card's water row: "rainwater from the cistern 18 m away". A house in
  reach of a full cistern: "this cistern is full". A cistern house at level 2 has the banner "Rainwater
  only: this home cannot go past level 2; it would need a well in reach.", shows no cost to move up and no
  Upgrade button, and is never counted as ready or waiting on the top bar. The cistern's own card: "Rainwater
  for 5 of 8 homes; it can take 3 more." and its homes by level.
- **Cost (Claude's picks, in `data/coin.json`):** 25 coin, 4 stone and 2 lime to build; 1 coin upkeep each
  rent day. Lime is asked only while lime is switched on; a town with no lime is told "It needs 2 lime and
  the town has 0. A lime kiln burns stone and wood into lime."
- **The model** (`tools/kit/props/buildings6.py`, made like the other small buildings; 4,236 triangles,
  335 KB, no new textures): a low rubble-stone tank 4.0 x 3.2 m and 1.3 m high with dressed corner stones, a
  flat top paved with big slabs inside a low kerb that holds the rain, an iron grate over the drain, a
  round stone well-head with a timber frame, pulley, rope and bucket, four stone steps, an overflow spout
  over a small trough, and a terracotta rain funnel. It stands on a 4 x 4 m base, may stand on a hillside
  (steepness up to 0.6, Claude's pick), on the game's own rubble footing, and turns to face the lane.
- **Not in this chunk** (as the plan says): cisterns running dry, seasons.
- **Off switch:** Test tools, "Cisterns: on/off"; flag `--nocisterns` (a cistern feeds nobody).
- **Old saves load unchanged**: nothing in the save changed (a cistern is saved as any building is). A
  save made in v1.207 was loaded with cisterns on and with them off: the same town, line for line.
- **How it is built:** rules and words in `scripts/cisterns.gd` (no drawing, no mouse), numbers in
  `data/cisterns.json`. The household rules (`households.gd`) share the cisterns out right after they
  measure the wells, with the same walking measure, and remember where each house's water comes from
  (`water_from`, `cistern_fed`); `step()` holds a cistern house at level 2 before any cost is asked.
- **Checked:**
  - `tests/cistern_test.gd`: 40 checks, 0 failed (the sharing: eight fed and a ninth not, houses before
    plots, the nearer of two cisterns, a second cistern takes the ninth; along a lane: well house, cistern
    houses, a house beyond both; a cistern house rises to level 2 and no further while the same house beside
    the well goes on to level 3; own town only; switched off; a town with no cistern measured exactly as
    before; the water line lets through only as many plots as the cistern has room for; price and words).
  - **Reached through the real menu by input events** (`--cisterntest`, a 45-day town on Capraia, real
    window: Build, "Town and water", the cistern's card, a click on the hillside; the Roads tool; the
    Approve brush; clicks on the cistern and on houses to read their cards):
    - a 208 m lane drawn by the test from the well straight up the hill: 4 plots suggested along it, 25 stopped by the water line, the first 23 m up the lane
    - Build, Town and water, 'cistern' (menu ok; its card says 'NO CARD'), a click 52 m up the lane, 25 m above the well, 268 effort from the well, with no lime in the town: nothing built; the game says 'It needs 2 lime and the town has 0. A lime kiln burns stone and wood into lime.'
    - with 5 lime in the town, the same click: a cistern built 0.0 m from the click, in town 0; the ground falls 2.6 m under it; paid 25 coin, 4 stone, 2 lime
    - the plan again: 12 plots suggested along the lane (4 before), 8 of them beyond the old line, round the cistern (one cistern feeds 8)
    - Roads on the tool bar: along the lane 26 stretches are in reach of the cistern, 82 are still red; the mouse over the lane by the cistern: 'Click the ground to start a path; click a lane to branch off it. / In reach of a cistern with room (57 effort; the limit is 140). Homes here live on rainwater and stop at level 2.'
    - the 8 plots approved by the Approve brush and clicks; after 2 days 8 houses draw from the cistern, 8 of them with families living in them; plots still suggested beyond the old line: 0
    - 1 more plots approved one at a time with the water line switched off: the cistern now feeds 8 houses; house 17.4,-0.1 stands in its reach and is NOT fed
    - a click on the cistern: its card says 'Cistern | Rainwater for 8 of 8 homes: this cistern is full. Homes on rainwater alone stop at level 2. / Its homes: 8 at level 1. | '
    - a click on the unfed house: its card says ' L1  | A Plain Home | Porto Vecchio · Level 1 · 2 floors · 1 family | 4 needs missing before level 2 | Needs at level 1 | 0 / 4  | IN REACH | Water | this cistern is full | A shrine | the shrine is 343 effort away (limit 180): too much climbing or a long way round | FROM THE MARKET | Food | the fish stall is 383 effort away (limit 220): too much climbing or a long way round | Fuel | the wood store is 369 effort away '
    - a click on a house the cistern feeds (16.7,-4.2, level 1): ' L1  | A Plain Home | Porto Vecchio · Level 1 · 2 floors · 1 family | 3 needs missing before level 2 | Needs at level 1 | 1 / 4  | IN REACH | Water | rainwater from the cistern 18 m away | A shrine | the shrine is 319 effort away (limit 180): too much climbing or a long way round | FROM THE MARKET | Food | the fish stall is 359 effort away (limit 220): too much climbing or a long way round | Fuel | the wood store is '
    - that house set to level 2 by the test, then 3 days with coin, stone, wood and lime to spare: it is at level 2, ready to move up no; its card says ' L2  | A Plain Home | Porto Vecchio · Level 2 · 3 floors · 2 families | Rainwater only: this home cannot go past level 2; it would need a well in reach. | Needs at level 2 | 1 / 6  | IN REACH | Water '; the town's highest well house is at level 2; the town's 'waiting to move up' line: ''
    - a house on the cistern made a woodcutter family's (the game's own rule for it, called by the test): house 16.7,-4.2; two days later it is a woodcutter's, lived in, on rainwater: yes
    - before the save: cistern 0 m from the test's spot, 8 houses: 16.7,-4.2 level 2, 2 home floor(s); 20.4,-4.2 level 1, 1 home floor(s); 20.4,-9.0 level 1, 1 home floor(s); 22.9,-7.4 level 1, 1 home floor(s); 23.1,-12.5 level 1, 1 home floor(s); 35.2,-23.4 level 1, 1 home floor(s); 37.8,-26.7 level 1, 1 home floor(s); 40.6,-30.4 level 1, 1 home floor(s)
    - after a save and a load: the same (cistern 0 m from the test's spot, 8 houses: 16.7,-4.2 level )
  - All 65 rule test files: 0 failed.
- **What got worse, and what is weak (honest).**
  - **A cistern pocket has water and nothing else.** In the test the eight houses 25 m above the well had
    rainwater, but the shrine, the fish stall and the wood store in the town below were all out of their
    reach (about 320 to 380 effort against limits of 180 to 220). So they sat at level 1 with 1 need of 4
    met. A hill pocket will need its own shrine, stall and wood store, or the player will find its homes
    poor. This is the old reach rule, not a fault of the cistern, but it is what a player will meet first.
  - **Rising to level 2 in a real pocket was not seen**: the rule test shows it (level 2 and no further,
    the well house on to level 3); in the window the test set a cistern house to level 2 by hand and then
    checked it stayed there for 3 days with everything in stock, and read its card.
  - **The woodcutter family** was made by calling the game's own rule for choosing a function, not by
    clicking through the Functions tool.
  - **Lime is needed to build one**, so a town with no lime kiln cannot open its hill. That is the cost the
    plan asked for; it may be too hard early in a game.
  - Homes on a full cistern's ground that were approved by hand before (or with the water line off) stand
    without water and say "this cistern is full"; nothing moves them to another cistern unless one is built.
  - A second cistern beside a full one takes the houses the first could not; nothing shows on the map which
    cistern feeds which house, only the distance on the house's card.
  - The footing under the cistern on a steep spot shows as a pale plain block in one picture (9), not rubble.
  - The full fresh-start game was not replayed in a window for this version (it builds no cistern; the
    rule tests that drive it pass).

## v1.207 · No plots beyond the water line (15 Dec 2026; carrying and markets plan, W1)

- **A plot is suggested, and so can be approved, only where a family living there would have water in
  reach.** The measure is the water need's own (`households.json` `needs.water`: effort 140 along the lanes,
  climbing costs extra, the piazza as open ground), from a well or second well of the plot's town. The
  field asks the same code the water need uses (`households.gd` `house_efforts`, now able to work out one
  need alone); no second measure was written.
- **A lane beyond the line can still be drawn; it just gets no plots.** Placed buildings are not limited.
- **Houses built or approved beyond the line stay**, and are never removed. Old saves load unchanged: nothing
  in the save changed. A town with no well yet (a founding site) is not limited.
- **The line is shown** while the Roads, Cart road or Approve plots tool is picked: a ribbon along both edges
  of every lane, **blue** where plots may come, **amber** in the last part before the limit, **red** beyond.
  The hint under the tool says what the colours mean, and with the mouse near a lane what that stretch says:
  "No plots here: the well is 214 effort away by the lanes, and a family fetches water up to 140."
- **When it is worked out:** with the plan (when lanes, a piazza, a well or any building change), not every
  frame. Measured in the scripted town: 17 to 19 ms for the rule; 96 ms for the marking, worked out only
  when a tool that shows it is picked and only again after the plan changed.
- **Off switch:** Test tools, "Water line: on/off"; flag `--nowaterline` (plots anywhere, as before).
- **The fresh-start game still passes** with the rule on. Played to the end both ways: with the rule 53
  houses stand, without it 55, so the rule stopped 2 houses of the scripted game's own town (Porto Vecchio);
  Cala dello Spalmatoio on Giannutri lost none.
- **Against the map** (`docs/progress/water-line/capraia-well-and-cistern.png`): the map draws the edge of
  the wells' reach from the ground alone (metres + 8 x climb in a straight line) and says a house more than
  about 17 m above its well is out of reach whatever the lane. The game measures along real lanes, so its
  line is inside the map's: on a lane drawn straight up the hill from Porto Vecchio's well, plots stop 19 m
  up the lane, 12.5 m above the well (effort 136 of 140); the next plot, 13.5 m above, is out (154). A lane
  that keeps level along the hillside reaches much further out than one that climbs. The map is the furthest
  any lane could bring water; a real lane gets less.
- **W1 is published alone**, not with W2: the fresh-start game works with it. What it costs until the
  cistern comes (W2, next): new woodcutter or quarry homes cannot be started more than about 13 to 17 m
  above the well; those that stand stay.
- **How it is built:** rules and words in `scripts/water_line.gd` (no drawing, no mouse), numbers in
  `data/water_line.json`; the field's part in `plot_field.gd` (`_keep_watered` beside the rule that keeps
  plots clear of buildings; `water_marks_now`, `_draw_water`, `water_hint`).
- **Checked:**
  - `tests/water_line_test.gd`: 13 checks, 0 failed (the need's own reach and buildings, in and out, the
    three colours, the words, towns with and without a well, the same efforts as the water need, a lane up a
    hill against a level one).
  - **Reached through the real screen by input events** (`--waterlinetest`, the whole scripted game, real
    window: the tool bar clicked, the mouse moved over the lane, the Approve brush clicked on a plot):
__TEST__
  - All 64 rule test files: 0 failed. Fresh start: PASS with the rule on and with it off.
- **What got worse, and what is weak (honest).**
  - **The hill is closed to new homes until W2.** On Capraia a lane straight up from the well gets 4 plots
    where it got 30. That is the rule doing what was asked, but it bites hard.
  - **The marking is on the lanes only**, not a tint over the open ground: away from any lane there is
    nothing to measure, since the measure walks the lanes. A lane being drawn is not marked until it is
    finished.
  - **The hover reads the worse end of a 3 m stretch**, so right at the line it can say "no plots" a step
    before the last plot.
  - **A plot's effort is measured from the middle of its front at lane height**; a built house is measured
    from its door at floor height. A plot right at the limit can therefore be allowed and its family a few
    points over once built (or the other way round).
  - **Hand-made plots (Change plots) beyond the line are not suggested either**, and stay stored unseen
    until a well brings them back into reach.
  - The lane up the hill in the test was drawn by the rules, not by the mouse (the Roads tool itself was
    picked by clicks for the marking).
- **Pictures:** `docs/progress/v1.207/` (1 to 3 the lane up the hill on Capraia, 4 Porto Vecchio, 5 Cala
  dello Spalmatoio on Giannutri, 6 the house built beyond the line that stays).

## v1.206 · A small mule stable (15 Dec 2026; carrying and markets plan, M1)

- **A second stable in the Build menu, "small mule stable"** (Work and stores, beside the big one, which is
  unchanged). It is for steep ground.
- **About half the footprint** (Adam): the model is 4.6 x 5.6 m all in, against the big one's 9.3 x 5.7 m
  (49%). The stone block itself is 3.9 x 4.3 m. No lean-to. The lime kiln's foot is 3 x 3 m, so it is a
  little bigger than the kiln.
- **One mule** (Adam). **23 coin**, a third of the big stable's 70 (Adam). **Upkeep a third of a coin** a rent
  day (the big one's is 1): upkeep can now be a part of a coin, and a town's upkeep is summed and then
  rounded, so one small stable costs 0, two or three cost 1. Both numbers are data (`coin.json`).
- **The model** is made the way the big one was (`tools/kit/props/buildings5.py`, same conventions, the shared
  outside textures, no new texture file): the same family of building, rubble stone below with one open
  stall under a timber lintel, a small plastered hay loft over it with a hoist, tiled roof. 7,018
  triangles, 546 KB.
- **It counts as a mule stable everywhere:** the day's carrying, the mule locks, the stable's card ("1 mule
  lives here"), the top bar's mules, and the fresh-start town (which now builds the small one when the big
  one finds no place). Mules are read from each stable's own number (`carrying.json`, `stables`), not one
  number for every stable.
- **How steep each will take.** The big stable wants nearly level ground: at most 2.4 m of fall under its
  9.4 x 5.4 m. The small one follows the slope rule the other buildings follow, with its own limit: ground up
  to **0.70 m up per metre** (other buildings 0.42), and never a base taller than 4.5 m. Its floor is level
  with the highest ground under it and the game's rubble base fills down the slope. The 0.70 is Claude's pick.
- **It turns to its lane** with the door towards it, as every building with a door does (R8).
- **Old saves:** nothing in the save changed. A save written by an earlier version this morning (two big
  stables) was loaded by this version: "stables [mule_stable, mule_stable]; mules 6".
- **A fault found on the way:** the lime kiln and any other building that is not a "whole building" is not
  tested for steepness at all when placed (the small stable at first stood on an 8 m fall). The small
  stable is now tested; the kiln is left as it was and noted for Adam.
- **Checked:**
  - `tests/small_stable_test.gd`: 15 checks, 0 failed (mules 1, 4 with one of each, price, upkeep and its
    rounding, footprint about half, steepness limit, model file, menu).
  - **Reached through the real menu by input events** (`--smallstabletest`, a 45-day scripted town, real
    window: Build, the group, the card, a click on the ground; the card by a click on the building):
__TEST__
  - All 63 rule test files: 0 failed.
- **What got worse, and what is weak (honest).**
  - **On a steep lane the door ends up well above the lane.** The floor is level with the highest ground
    under the building, so on the downhill side of a lane the door stands on a wall of rubble base with no
    steps down to the lane (picture 3). That is the rule every building follows; steps to the door would be
    new work.
  - **The town's own lanes were not steep enough**, so the test drew one more lane (by the rules) along a
    hillside of 0.54 m up per metre and built there by clicks.
  - **"Carries what 1 mule should" is shown as a sum** (1 mule = 40 work a day in the day's carrying start),
    not as a whole town played with one small stable only.
  - **One small stable alone costs no upkeep** (0.33 rounds to 0). If that is not wanted, make it 1 or 0.5.
  - The fresh-start game was not played through again in a window after this change; its rule tests pass.
- **Pictures:** `docs/progress/v1.206/` (0 the model, 1 the big stable refused, 2 and 3 the small one on the
  steep lane, 4 and 5 other sides, 6 its card, 7 beside the big stable with houses behind, 8 from above).

## v1.205 · Fewer plots, more plots (14 Dec 2026; carrying and markets plan, G2)

- **Two buttons of the Change plots tool now work: "Fewer plots" and "More plots".** Pick two or more
  suggested plots that stand side by side. **Fewer plots** takes the land of the whole pick and cuts it
  again into one plot fewer, of even width; press again for one fewer still (12, then 11, then 10).
  **More plots** goes the other way. This is not Merge: Merge always ends with one plot.
- **The new plots stay picked**, so you can press again, then Approve or Undo. Undo steps back one press
  at a time, to what the game first suggested.
- **How the land is cut.** The front of the run is divided evenly along its length. Each new shared wall
  runs square to the front, the way the planner cuts its own strips; where that would give a bad shape
  next to a slanted end wall, the back is divided in the same proportion instead. The four outer corners
  of the run stay where they are. On the outside of a lane's bend the new front corners step back a
  little (at most 1.5 m) so that no front reaches into the lane.
- **Limits.** Fewer plots is greyed when one fewer would make each plot wider than 9.6 m; More plots when
  one more would make each narrower than 4.0 m. The hover says why ("each plot would be 11.0 m wide, the
  most is 9.6 m"). The new plots also keep every other limit of a hand-made plot (depth, shortest wall,
  sharpest corner, no dent) and may not cross a lane, a piazza, a building or another plot.
- **"Side by side" is read more kindly than in v1.204, for Merge too.** Neighbours the planner makes are
  often not equally deep, so their back corners do not meet. v1.204 asked for both corners to meet and so
  refused most runs as "not side by side". Now two plots are neighbours when their fronts meet and their
  walls run along each other; the backs may step.
- **A fault found on the way and mended:** a click with the plain pointer on a house whose function had
  not been set yet raised an error in the house card. The card now reads such a house as a home.
- **How it is built:** the rule is `recut_plan` and `keep_recut` in `scripts/plot_edit.gd` (no mouse, no
  drawing); the buttons in `game_ui.gd`; the tool's side in `plot_field.gd` (`edit_recut`). The new plots
  are hand-made plots like the ones of v1.204, so the planner, the house maker, saving and the new-lane
  rule treat them the same. Numbers in `data/plot_edit.json` (`front_pull_max`, `recut_slack`). The off
  switch is the tool's own (`"on": false`, or `--noplotedit`).
- **Checked:**
  - `tests/plot_recut_test.gd`: 183 checks, 0 failed. On a straight lane, a bent lane and a lane on a slope:
    a run taken down by one three times and up by one, then on to both limits; after every press the
    planner keeps all the new plots, the widths are even and inside the limits, the four outer corners are
    in place, neighbours share their walls; both refusals with their words; Undo back to the start.
  - **Reached through the real screen by input events** (`--plotedittest`, a 45-day scripted town, real
    window: plots clicked, the bar's buttons clicked):
    - a run of 4 suggested neighbours clicked (widths 6.96 6.00 4.50 4.54 m): Fewer plots is live ('Cut the land of the picked plots again into 3 plots, of even width. This is not Merge.'), More plots is live ('Cut the land of the picked plots again into 5 plots, of even width. This is not Merge.')
    - Fewer plots clicked: 3 plots, still picked, widths 7.33 7.33 7.33 m, even and inside 4.0 to 9.6 m yes, outer corners in place yes (re-plan 232 ms; the bar says 'Cut again into 3 plots.')
    - More plots clicked: 4 plots, still picked, widths 5.50 5.50 5.50 5.50 m, even and inside 4.0 to 9.6 m yes, outer corners in place yes (re-plan 232 ms; the bar says 'Cut again into 4 plots.')
    - More plots clicked: 5 plots, still picked, widths 4.40 4.40 4.40 4.40 4.40 m, even and inside 4.0 to 9.6 m yes, outer corners in place yes (re-plan 231 ms; the bar says 'Cut again into 5 plots.')
    - More plots pressed until greyed: 5 plots ('Not changed: each plot would be 3.7 m wide, the least is 4.0 m.'), a click on it greyed changes nothing yes; Fewer plots pressed until greyed: 3 plots of 7.33 7.33 7.33 m ('Not changed: each plot would be 11.0 m wide, the most is 9.6 m.'), a click on it greyed changes nothing yes
    - Undo pressed 5 times: the 4 plots first suggested are back yes
  - The rest of that test (drag, merge, delete, approve, new lane, rent days, save and load) passed again.
  - All 62 rule test files: 0 failed.
- **What got worse, and what is weak (honest).**
  - **"The same outer outline" holds for the four outer corners, not for every step of the back.** When
    the old plots were not equally deep, the old back was a staircase; the new plots have straight backs
    between the new walls, so a little land is gained or lost at the steps (the rule test allows 6% of the
    run's land; the outer corners never move).
  - **On the outside of a bend the new fronts stand back a little from the lane** (up to 1.5 m), leaving
    a thin strip of plain ground. Without that the straight front would reach into the lane.
  - **The looks of the new plots** (floors, colour) are taken from the old plot nearest in the run, so two
    new neighbours can start from the same old plot (their random seed is made different).
  - Each press plans the plots again: 232 to 244 ms in the test town, as in v1.204.
  - The window test's run was on a straight lane; the bent lane and the slope are covered by the rule test
    only.
- **Pictures:** `docs/progress/v1.205/` (1 a run of four picked, 2 Fewer: three, 3 More twice: five, and
  the three side by side in `four-three-five.jpg`).

## v1.204 · Change plots by hand (14 Dec 2026; carrying and markets plan, G1)

- **A new tool on the tool bar, "Change plots"**, beside Approve plots. The game suggests plots as before;
  this lets you change a suggestion before you approve it. **Only suggested plots can be picked**: a plot
  that is approved or has a house is never touched.
- **Pick first, then choose.** Click a suggested plot: it turns yellow. Click another to add it; click a
  picked one to drop it; click empty ground or press Esc to clear the pick. A small bar says "1 plot
  picked" or "4 plots picked" and shows the buttons that fit.
- **One plot picked:** white handles on its corners. Drag a handle to reshape the plot. While the shape
  may be kept it is white; past a limit or a clash it turns red and the reason is written below, and when
  you let go the plot stops at the last shape that may be kept. Buttons: Delete, Undo, Approve.
- **Two or more picked:** Merge into 1, Fewer plots and More plots (greyed: they come with G2), Delete,
  Undo, Approve. **Merge** joins the picked plots into one. They must be four-cornered and stand side by
  side with shared walls, and the joined plot must keep the limits; otherwise the button is greyed and
  its hover says why ("too wide: 13.0 m, the most is 9.6 m").
- **Delete** leaves plain ground. The game suggests no plot there again until you ask: click the bare
  ground (it is outlined while the tool is on) and press "Suggest plots here again", or use Undo.
- **Undo** steps back one change at a time, back to what the game first suggested. It does not undo an
  approval, and the steps are forgotten when you put the tool down or approve.
- **Approve** approves the picked plots in the shape they have, the same way the approve brush does.
  From then on they are fixed for good like any approved plot.
- **Limits.** A hand-made plot keeps the same limits as the planner's own: 4.0 to 9.6 m wide, 4.2 to 24 m
  deep, no wall under 2.4 m, no corner sharper than 35 degrees, no dent. They are their own numbers in
  `data/plot_edit.json`, set equal to the planner's (a test checks this), so bigger plots can be allowed
  later by changing one file.
- **What a shape may not cross:** a lane, a piazza, a placed building, any other plot. Its front must
  still have a lane to put the door on. Neighbouring suggestions are not moved by a drag; the planner
  re-suggests the gap as it would any leftover.
- **The house** (floors, door, steps, paving) is worked out from the hand-made shape by the same code as
  for a suggested plot.
- **They last.** Changed, merged and deleted plots stay through a new lane nearby, rent days, and save
  and load. A hand-made shape that is not yet approved and that a new lane cuts goes back to the planner,
  and the game says so.
- **Speed.** A change plans the plots again and redraws only the plot outlines: no house, lane or town is
  drawn again. Measured in the test town: 223 to 235 ms a change. Nothing is planned while a corner is
  being dragged (only the outline under the mouse is checked).
- **How it is built:** rules and state in `scripts/plot_edit.gd` (no mouse, no drawing: a test calls
  them), the tool's input and drawing in `plot_field.gd`, the buttons in `game_ui.gd`. Hand-made plots and
  bare ground are handed to the planner with the stored plots, so every step of the planner works round
  them. Off switch: `"on": false` in `data/plot_edit.json`, or `--noplotedit`.
- **Checked:**
  - `tests/plot_edit_test.gd`: 59 checks, 0 failed (limits, clashes, reshape, a dragged wedge, merge and
    its refusals, delete, "suggest again", undo step by step, approve, a lane that cuts, save and load).
  - **Reached through the real screen by input events** (`--plotedittest`, a 45-day scripted town, real
    window: clicks on plots, a corner dragged with the mouse, the bar's buttons pressed):
    - set up by the test, by the rules: a 40 m lane from (78.0, -23.0) to (88.0, 16.0) (the ground rises 5.8 m round it), and a 16 m lane into it at a slant; the town is given 40 stone and 80 wood for the homes to come
    - 'Change plots' on the tool bar: pressed yes, the tool is edit
    - suggested plots that can be picked: 10 ({ "strip": 9, "cut": 1 }); approved or built plots: 28
    - a click on a built house's plot: 0 picked (must be 0)
    - a click on a suggested strip plot (4 corners, front 5.5 m): 1 picked, the bar says '1 plot picked', buttons: Delete yes, Undo yes, Approve yes, Merge not shown
    - corner 3 dragged 2.0 m: the plot is now hand-made yes, its corner is 0.00 m from where the mouse let go, still picked yes, limits kept yes; the plots were planned again in 223 ms with no town redraw
    - dragged 14 m past: shown red with 'the outline may not have a dent or cross itself'; let go, the plot stopped at a legal shape yes (its corner 10.6 m short of the mouse)
    - Undo pressed 2 times: hand-made plots left 0; the first suggestion is back yes
    - 4 suggested plots clicked (3 of them neighbours in a run): the bar says '4 plots picked'; Merge into 1 is greyed ('Not changed: too wide: 22.0 m, the most is 9.6 m.'; together 22.0 m wide); Fewer plots and More plots are greyed yes
    - a click on a picked plot drops it (3 left); Esc clears the pick (0 left) and the tool stays edit
    - two neighbours clicked (the planner's two were 13.0 m together, over the 9.6 m limit, so the test first narrowed each to 4.5 m by calling the reshape rule: ok / ok): Merge into 1 is live yes, pressed yes: one plot 9.0 m wide, hand-made yes, still picked yes
    - a plot picked and Delete pressed: bare pieces 1, plots on that ground now 0 (must be 0)
    - a click on the bare ground offers 'Suggest plots here again' yes; pressed: a plot is suggested there yes; Undo: bare again yes
    - the merged plot picked and Approve pressed yes: approved yes, stored for good under 'hand:4' yes, no longer a suggestion yes, Undo is greyed yes
    - a new lane drawn 18 m behind the merged plot: the same shapes
    - rent days played: the same shapes; a family has built on the merged plot yes (1 families there)
    - what is carried into the save: hand:6[80.3,-7.0 81.3,-3.0 74.4,-1.1 74.3,-5.4] | bare:5[81.3,-3.0 82.4,1.2 76.7,2.7 75.6,-1.5] | stored hand:4[76.8,-19.8 79.2,-11.0 72.6,-9.3 69.9,-17.9]
    - after a save and a load: the same shapes
  - All 61 rule test files: 0 failed. Fresh start: PASS. Save and load (`--savetest`, 30 days): PASS.
- **What got worse, and what is weak (honest).**
  - **Merge is greyed most of the time.** Two of the planner's plots are usually over 9.6 m together (13.0 m
    in the test), so the test first narrowed both by calling the reshape rule, then merged them by clicks.
    To merge freely the width limit for hand-made plots has to go up (a question for Adam).
  - **The wedge was dragged by the mouse in an earlier run of the same test** (a 5-cornered wedge on a
    steep lane, corner moved 2.0 m, kept). In the final run the test's lane was on flatter ground and got
    no wedge, so there the dragged plot was a plain one. The rule test drags a wedge every time.
  - **The scripted game approves nearly every plot**, so the test drew one more lane (by the rules, not the
    mouse) to have suggestions to change, and gave the town 40 stone and 80 wood so a family could build.
  - **After a change the planner may re-suggest the neighbours differently** (it plans the unapproved
    plots afresh round the hand-made one).
  - **Taking an approval back with the brush gives a hand-made plot back to the planner**: its shape is
    lost.
  - In the last picture the house on the merged plot is still going up (foundations and first walls).
- **Pictures:** `docs/progress/v1.204/` (1 pick one, 2 corner dragged, 3 past the limit in red, 4 pick
  four, 5 and 6 merge, 7 deleted, 8 approved, 9 and 10 built on).

## v1.203 · Show a good on the map (14 Dec 2026; carrying and markets plan, T3)

- **Right-click a good on the top bar** (stone, wood, lime, tiles, food for fish, fuel for firewood) and
  the good's picture stands on the map over every place that has it or handles it. Right-click it again,
  or press Esc, and it is gone. One good at a time: another good takes the first one's place.
- **Two more ways in, for goods that are not on the bar:** the **Map** panel has a button for every good
  the towns have records of (20 in the test game), and the **Production** screen has a "Show on the map"
  button for the good it is showing.
- **While a good is shown** its bar item is underlined in green and a line under the bar says "Showing
  stone on the map. Right-click it again, or Esc, to stop."
- **What stands over each place, in words under the picture:**
  - a house that makes it: "makes 10 a day";
  - a workshop that uses it: "uses 4 a day";
  - a stall: "9 sold, 2 left"; a store house: "6 in store"; a house selling at its door: "3 sold at the
    door";
  - for stone, wood and the other stored goods, the town's stock once, at its first store house (or at the
    well when it has none): "24 held by the town". The game keeps one stock a town, not one a store house;
  - a house approved to move up, or a town being founded, that the good is promised to: "10 promised
    here", in pale blue.
- **Houses in a row that say the same share one mark:** "3 side by side, each: makes 18 a day", so the
  marks do not pile on each other (within 14 m; `merge_m` in `data/track.json`).
- **Loads on the move are yellow lines** along the way they go, with an arrow head and the amount: from a
  maker's house to its stall or to the town's store along the lanes and paving, from a store house to the
  stalls it fed, and a route's boat load along its course over the sea (or along the land road for a land
  route). The amounts are the ones the day's rules already worked out.
- **Anything stuck is orange, with the reason first:** "3 left here: waiting for a carrier", "3 left here:
  out of reach", "no boat", "nothing to sell", "5 waiting for a carrier". They are the Production screen's
  reasons, and the amount is the goods lying there. **Adam's case** (a fishing house whose 3 spare fish
  never leave it) reads "3 left here: waiting for a carrier / makes 8 a day" in orange with no line
  leaving the house; this is in the rule test, and seen in the game with shellfish (below).
- **Cheap to run.** The marks are made from the latest day's records and the day's trade, which the rules
  have worked out already; nothing is worked out each frame. They are made again only when the good, the
  day or the town changes, and then at most twice a second. Measured with no window: making all three
  towns' marks takes 1 to 2 ms; each frame after that costs 2 millionths of a second (one comparison).
- **Off switch:** `"on": false` in `data/track.json`, or the flag `--notrack`. `--track=stone` starts with
  a good shown.
- **Checked:**
  - `tests/track_test.gd`: 40 checks, 0 failed (switching on and off, one good at a time, Adam's case, a
    stored good with a site, a queue, a sea load, nothing said twice).
  - **Reached through the real screen by input events** (`--tracktest`, the whole scripted game with a
    third town founded, in a real window):
  - three towns: Porto Vecchio (77 families), Cala dello Spalmatoio (20 families), Cala del Ceppo (0 families)
  - right-click on stone in the bar: tracking stone, the bar item is underlined yes, the banner says 'Showing stone on the map. Right-click it again, or Esc, to stop.', the Production screen stayed shut yes
  - stone on the map: 5 marks (3 makers, 2 holders, 0 users, 0 sites, 0 stuck) and 3 loads on the move, made in 24 ms; 14 things drawn for it
  - stone marks by town: { 0: 4, 1: 1 }
  -   Porto Vecchio: makes 10 a day
  -   Porto Vecchio: makes 4 a day
  -   Porto Vecchio: makes 6 a day
  -   Porto Vecchio: 24 held by the town
  -   Cala dello Spalmatoio: 50 held by the town
  - a boat's load of 8 stone is a line on its course over the sea (7 points)
  - right-click on stone again: tracking is off, 0 things left drawn, underline gone, banner gone
  - right-click on food in the bar: tracking fish: 9 marks (6 makers, 2 holders, 1 stuck) and 2 loads on the move
  - fish that is stuck: Porto Vecchio, at (86.0, -73.0): nothing to sell
  - Esc: tracking is off
  - left click on stone opens Production yes; its 'Show on the map' button pressed yes: tracking stone, the screen closed yes
  - Map opens yes and offers 20 goods (clay, plain cloth, flour, grain, lime, salt, salted fish, stone, tiles, wood, focaccia, clothing, fish, food, firewood, lemons, olive oil, pottery, shellfish, wine); a click on shellfish: tracking shellfish, 6 marks; 0 layout faults in the panel
  - Adam's case, with shellfish: a house at (562.0, 107.0) reads '3 side by side, each: / 3 left here: out of reach / makes 4 a day', in orange, with 0 lines leaving it
  - frame time in this window (software drawing): nothing tracked 1900 ms a frame (scripts 1899.77 ms); stone tracked 1951 ms a frame (scripts 1950.51 ms)
  - All 60 rule test files: 0 failed. Fresh start: PASS. Save and load (`--savetest`, 30 days): PASS.
- **What got worse, and what is weak (honest).**
  - **Marks can still pile on each other** where neighbours say different things: the words keep one
    size on screen at any zoom. Neighbours that say exactly the same are joined into one mark.
  - **The frame time in a window could not be told apart**: this machine draws in software at about 2
    seconds a frame with tracking on or off. The cost above is measured from the scripts.
  - **The stuck fish in the test game is a route with nothing to sell**, not a house with fish left over:
    no fishing house had spare fish that day. The house case was seen with shellfish in the second town.
  - **A stored good's lines are sums, not single trips:** one line from each maker's house to the town's
    store with what it sent that day. The trading ship's and the outposts' loads are not drawn.
  - The third town (Cala del Ceppo) has no families in the test game, so it shows nothing.
  - "food" is in the Map panel's list beside fish because the records keep it as a good of its own.
- **Pictures:** `docs/progress/v1.203/`.

## v1.202 · The top bar's pictures (14 Dec 2026; carrying and markets plan, T2)

- **Eight new pictures**, so nothing on the top bar is letters any more: **porters** (a man bent under a
  big sack, with a staff), **mules** (a pack mule from the side, long ears, two panniers), **tartana**
  (under sail: one white sail on a slab of sea), **leudo** (hauled out on rollers, sail furled: a big dark
  hull with the foot of its mast), **approval** (a green laurel wreath tied with a red ribbon), **lime** (a
  wooden bin heaped with white lime), **tiles** (a stack of curved clay roof tiles), **stuck** (an orange
  three-cornered sign with a black mark).
- **Made the way the others were:** rendered in Blender by `tools/kit/props/icons.py` on the same plate,
  with the same light and camera, a see-through `master` (256 x 256) and the small one on its plate
  (96 x 96). Tartana, leudo, lime and tiles are the game's own models; porter, mule, wreath and sign are new
  simple models in `tools/kit/props/icon_models.py`, in the style of the family picture. Blender here is
  the `bpy` Python module (`pip install bpy`, version 5.3.1); a re-render of the old coin and family
  pictures with it came out the same as the stored ones.
- **The gozzo is the existing `fishing` picture and room for more is `home`**, as the plan says.
- **The full set side by side**, big, at bar size (24 points) and at bar size enlarged twice:
  `docs/progress/v1.202/top-bar-pictures-side-by-side.png`. In the game: `bar-with-every-picture.png`.
- **Told apart by shape, not colour:** the three boats are a low open hull (gozzo), a white triangle on
  blue (tartana) and a tall dark hull with a mast stump (leudo). Porters is one bent figure under a round
  sack; families is three upright figures. Lime is a white heap in a box; stone is a stepped grey stack;
  tiles is a ribbed red block; fuel is a tall tied bundle; wood is a low pile of logs. Approval is the only
  ring; stuck is the only triangle.
- **Measured as well as looked at:** every pair of pictures compared pixel by pixel at bar size. The
  closest pairs: porters / faith 11, tartana / leudo 15, leudo / coin 15, tartana / faith 16 (the mean difference in colour for each pixel:
  0 = the same picture, 255 = opposite). No pair is at 0, but the number is low for every pair, because
  most of each small picture is the same plate: it shows which pairs to look at, and the eye has to judge.
- **Checked:** `tests/town_bar_test.gd` now also checks that every bar item has a picture, that no two
  items share one and that no letters stand in (63 checks, 0 failed); `--barpeek` in a real window: 18
  items, 0 with letters, 0 layout faults; UI tests 149 checks.
- **What got worse, and what is weak (honest).**
  - **Leudo and gozzo are the closest pair to the eye**: both are a hull on the sand. The leudo is taller,
    dark red and has a mast stump; the gozzo is wide, pale and open. The leudo's mast is cut off at 8 m so
    the hull is big enough to read; with the whole mast the hull was a few pixels.
  - **Lime** can read as a sheet on a frame until you know it is a bin of lime.
  - **The mule** is a box-built toy animal, like the peg people.
  - The gozzo's picture is a wide build card, so it is drawn a little smaller than the square ones.
  - Nobody but the tests has seen these on a real screen yet.
- **Pictures:** `docs/progress/v1.202/`.

## v1.201 · The new top bar (14 Dec 2026; carrying and markets plan, T1)

- **One thin row of pictures with numbers, no words.** The town's name is on a plate in the middle with its
  level beside it. The bar shows the town you are in; a click on the name plate goes to the next town, as
  before.
- **Left of the name, in this order:**
  - **Families**: the total, and beside it in green how many are **free** (no trade, and not at the
    boatyard or in an outpost crew).
  - **Room for more** (house picture): how many more families the approved plots and houses can take.
    Orange at 0.
  - **Porters** and **mules**: free of total today ("4/6").
  - **Boats by kind**: gozzo, tartana, leudo, each free of total. A kind the town has none of is left out.
  - **Approval**, then **water, food, fuel, faith** as percentages.
- **Right of the name:**
  - **Coin**, with yesterday's change beside it, green if up and orange if down.
  - **Stone, wood, lime, tiles**: what is **spare** = held, less what is promised. Promised = the goods
    for houses you have approved to move up, and the stone still owed to a town being founded. (Everything
    else in the game is paid at once, so nothing else is ever owed.)
  - **Stuck**: a count of things that cannot go on (a route with no free berth, families waiting with no
    room, a house short of a material, goods waiting for a carrier, and the rest of the day's reasons).
    Hidden at zero.
  - The clock, Menu and Map.
- **Colours:** a free count is green; a number that is short or missing is orange (`ui.json` colours `good`
  and `short`, both checked for contrast).
- **Hover panels**, plain and short. Families: the count by trade, the free ones, room for more. Boats:
  each kind by what it is doing (fishing, on which route, serving an outpost, free) and the berths in use.
  Materials: held, promised and spare for each. The name: its level and each thing the next level still
  asks for with how far along it is. Stuck: one line for each thing.
- **The panel stays open while the mouse is on it**, so its lines can be clicked. A line with a place takes
  the camera there; a material's line opens the Production screen at that good.
- **A click on a number:** families goes to a free family's house (click again for the next); a boat goes
  to the dock; coin, stone, wood, lime, tiles, food and fuel open the Production screen; stuck goes to the
  first cause, then the next.
- **Claude's picks (questions for Adam):** no headings over the groups; **Test tools moved into the Menu**;
  no day number on the bar. The version label on the bar is cut to its number ("v1.201"); hover it, or open
  the Menu, for the full name.
- **Stand-ins until T2:** porter, mule, tartana, leudo, lime, tiles, approval and stuck have no picture
  yet, so a few letters stand in ("Por", "Mul", "Tar", "Leu", "Lim", "Til", "App", "!"). The gozzo uses the
  `fishing` picture and room uses `home`. T2 (next) makes the pictures.
- **Where it is in the code:** the numbers are rules with no drawing in `scripts/town_bar.gd`;
  `PlotField.bar_facts(town)` gathers the facts; `game_ui.gd` draws them. Every size, order and word is in
  `data/ui.json` `top_bar`.
- **Tested through the real screen by input events:** `--bartest`, in a real window after the whole
  scripted game: **PASS**. It checks the bar at four window sizes (1280 x 720,
  1600 x 900, 1908 x 1000, 1920 x 1080): one row, nothing cut off, room to spare. It counts the free
  families, the carriers and the boats another way and compares them with the bar. It opens every hover
  panel with the mouse, clicks a stuck line and the stuck number (the camera moves to the cause), clicks
  stone (the Production screen opens at stone), clicks families (the camera goes to a free family's house),
  opens the Menu and clicks Test tools, and clicks the name plate (the bar changes to the next town).
- **What that run did not prove (honest).** Porto Vecchio had no free family at the end of the scripted game
  (77 families, 4 with no trade, all 4 at a post), so the click on families had nowhere to go there; the
  second town showed 9 free. Nothing was promised in that game, so spare equalled held on the screen; spare
  = held less promised with real amounts is checked in the rule test.
- **Also checked.** `tests/town_bar_test.gd` 26 checks (free families, free of total, boats by kind, spare
  = held less promised, the stuck list, every hover panel's words, the two colours' contrast); every rule
  test 0 failed (59 files); fresh-start game PASS. Working the bar's numbers out takes about 1 ms for a
  town of 77 families (`--bartime`), twice a second.
- **Off switch:** `--oldbar`, or `ui.json` `top_bar.on` false: the bar from before v1.201.
- **Also in this version:** the scripted game's side pier is 19.2 m (was 12 m). Since v1.200 the dockhouse
  takes the berth at the dock's head, which left Porto Vecchio one berth short and one route waiting every
  day. The dock panel no longer says "5 of 4 berths in use"; it says at most "4 of 4".
- **What got worse, and what is not done (honest).**
  - Letters stand in for eight pictures until T2.
  - "Promised" is small in this game: only approved upgrades and founding sites. A new house's goods are
    paid when the family arrives, so they are never shown as promised.
  - Porters and mules "free" is today's count from the carrying rules (total less those whose day is used),
    so it changes once a day, not as carriers walk.
  - The free count takes off boatyard families and outpost crews. Porters are the same families as the
    free ones: a family with no trade carries goods and is still counted as free.
  - "Stuck" lists every reason the day's records hold, so it also counts milder things such as "the boat
    sailed empty: no spare fish".
  - Room for more, porters, mules and approval have no click action; water and faith neither.
  - The hover panel covers the goal card while it is open.
  - The name plate cuts a long name short when the plate is full ("Cala dello Spalmatoio").
- **Pictures:** `docs/progress/v1.201/` (`bar-at-four-window-sizes.png`, `window-*.jpg`, `hover-*.jpg`,
  `after-stuck-click.jpg`, `menu.jpg`, `second-town.jpg`).

## v1.200 · The dockhouse stands on a pier (14 Dec 2026; carrying and markets plan, H3)

- **Where it goes.** The dockhouse is no longer placed on the shore. It stands on a dock or a pier: click
  just beyond the end and it stands on the head, running straight on; click beside the deck and it stands
  against that side, running out at a right angle. It snaps to the nearest of these places within 4 m of the
  click (`harbour.json` `dockhouse.snap`). The turning keys and the "door to the lane" rule (R8) do not apply
  to it.
- **A click anywhere else is refused with the reason:** "A dockhouse stands on a dock or pier, not on the
  shore: click one (its end or its side)." Also refused: part of it over land, or no room (it would run into
  a pier, a dock, another dockhouse or a building).
- **Its footprint is its real size** at each level (`dockhouse.size`, read off the kit models: 6.7 by 7.8 m
  at level 1 up to 17.4 by 15.8 m at level 5). The ghost while aiming shows that outline at deck height.
- **It is the harbour's fixed point.** When a town has a dockhouse, its boats come and go from just beyond
  the dockhouse's far edge: boats on routes, founding boats, the outpost boat, and the trade post's ship.
  Carriers bring the boats' goods to where the dockhouse's own dock or pier meets the shore.
- **A harbour with no dockhouse still runs** (Claude's reading, a question for Adam): boats use the far end
  of the town's first dock or pier, exactly as before.
- **Old saves.** A dockhouse already standing at the shore, or on a dock's end, stays where it is, still
  counts (its level, its crane, its storage) and is the fixed point. It can still be raised and taken away.
- **Berths.** A dockhouse takes the berths its footprint covers (one at a head; one or two on a side).
- **A click on a dockhouse opens the dockhouse's panel**, not the pier's under it. (Found by the window
  test: from level 3 up the click opened the pier's panel instead. Fixed.)
- **A dock or pier cannot be taken away while a dockhouse stands on it:** "Take away the dockhouse that
  stands on it first."
- **Tested through the real menu by input events** (the standing rule since B5): `--dockhousetest`, in a
  real window, after the whole scripted game: **PASS**. Build, Harbour, Dockhouse card. A click on the shore:
  nothing built, with the reason. A 12 m pier drawn by clicks from the second town's dock; a click just
  beyond its head: the dockhouse stood on the head (80 coin). The town's 4 sea routes then left from beyond
  the dockhouse (29 m from where they did), found their way by sea and none stopped in 2 days. A click on
  the dockhouse and "Raise to level N" pressed four times: levels 2, 3, 4 and 5, each with a picture. A
  click beside the dock's walkway: a second dockhouse against its side at a right angle; the same spot again
  refused ("no room"). Remove tool: the pier under the dockhouse was kept with the reason; the dockhouse was
  taken away. The panel had 0 layout faults.
- **Also checked.** `tests/dockhouse_test.gd` 18 checks; `--dockhouserules` in the real game (no window): no
  dockhouse = boats use the dock's end; an old save's shore dockhouse saved and read back the same, is the
  fixed point, counts as level 1, can be raised and taken away; with a dockhouse on a second pier 60 m off,
  the boats' goods go to that pier's landing: PASS. Every rule test 0 failed (58 files); fresh-start game
  PASS (its own dockhouse is placed by the new rule, on its dock's end as before); save test PASS.
- **Off switch:** Test tools, "Dockhouse on a pier: on/off", or `--olddockhouse`, or `harbour.json`
  `dockhouse.on_pier` false: it is placed as before v1.200 and boats use the dock's end.
- **What got worse, and what is not done (honest).**
  - **Raising a dockhouse is not checked for room.** It grows from 6.7 by 7.8 m to 17.4 by 15.8 m. In the
    test's small bay the level 5 house ended up partly over the beach and close to the boatyard box (see
    `level-5.jpg`). Placing checks room; raising does not.
  - The kit's piles are 2.6 m long: in deeper water a dockhouse's piles do not reach the sea bed.
  - A town may have more than one dockhouse; the one of the highest level is the fixed point.
  - Moving the fixed point moves where routes start, so a route's length and days can change a little when
    a dockhouse is built.
  - The carriers' landing follows the dockhouse only for one placed by the new rule; with an old-save
    dockhouse it stays at the town's first dock.
  - No quays (left out on purpose by the plan).
- **Pictures:** `docs/progress/v1.200/` (`scripted-dockhouse-on-its-dock.jpg`, `level-1-on-a-pier-head.jpg`,
  `its-panel.jpg`, `level-2.jpg` to `level-5.jpg`, `level-5-from-above.jpg`, `on-a-dock-side.jpg`).

## v1.199 · Berths and water depth (14 Dec 2026; carrying and markets plan, H2)

- **Berths.** A town's docks and piers have one berth for every 4.8 m of free deck side and one at the head
  (`harbour.json` `berths`). A stretch where another pier joins, or with less than 0.3 m of water, is no
  berth. The fixed dock has 5 at most (4 at Porto Vecchio: one spot is nearly dry). A longer pier holds more.
- **Who takes a berth.** On a day it sails, a route's boat takes one berth at each end that has a dock or
  pier. An outpost's boat holds one berth of its home town all day. Fishing families' own boats do not count.
- **No free berth = the boat waits a day.** Its load stays on the quay; nothing is lost. A boat that waited
  goes first the next day. The route's lines say "WAITING: no free berth at ... A longer pier holds more
  boats", and the town's idle list says the same.
- **Water depth.** Each boat needs so much water at its berth (`routes.json` `boats.<kind>.depth`, Claude's
  picks for Adam to tune): **gozzo any water a pier stands in, tartana 2 m, leudo 3.5 m**. A berth's depth is
  the sea bed 2 m off the deck's edge. A boat takes the shallowest free berth that is deep enough.
- **A route is refused where the harbour is too shallow**, with the reason on the set-up button: "Porto
  Vecchio's pier does not reach deep enough water for a leudo (it needs 3.5 m and the deepest berth has
  3.1 m): build it further out." The boat button still cycles through all three boats; the reason shows
  which cannot be used (Claude's reading of "offered only the boats it can berth").
- **The water is shaded by depth while the Pier tool is picked**, round the town in hand: yellow where only a
  gozzo can lie, green where a tartana can, blue where any boat can; beyond 9 m it is left clear. While you
  aim a pier the panel also says "The water at its end is 5.3 m deep: any boat can lie there."
- **The dock's panel and a pier's panel** say "Berths: 5 of 11 in use. Deep enough for: gozzo 11, tartana 2,
  leudo 1. The deepest berth has 5.4 m of water." It is on all three pages of the dock's panel (boats,
  routes, new town).
- **A town with only a pier now has a harbour.** A pier built out from the shore counts as the town's dock
  when it has no fixed dock: routes, founding boats, the outpost boat and the trade post use it, and a click
  on it opens the dock's pages. A town with no dock or pier is still reached by gozzo only, beached (A3),
  and needs no berth.
- **Old saves (Claude's pick, a question for Adam).** A route set up before this version is never stopped by
  depth: its dock counts as deep enough. It still takes a berth. New routes follow the depth rule.
- **The scripted game** now builds a 12 m pier from the side of Porto Vecchio's dock before it sets its
  routes (new plan step `pier`), because its four routes and its outpost boat need five berths and the dock
  alone has four. Without it one route waited every day.
- **Tested through the real menu by input events:** `--berthtest` (a real window, the whole scripted game):
  **PASS**. A click on the dock: the panel says its berths. Routes page, boat leudo: the button says the
  harbour is too shallow, and why. Build, Harbour, Pier: the water is shaded (272 squares gozzo only, 148
  tartana, 143 any boat). A 21.6 m pier drawn by clicks from the shore beside the dock (straight on from the
  dock's head was refused: a dockhouse stands there) reached 5.3 m; at the second town 7.2 m more reached
  15.3 m. Then the same button said "Set up this route"; a click set a leudo route up and it sailed. With
  all berths but one held and four boats due, one sailed and three waited; next day all had sailed.
- **Also checked.** `tests/berths_test.gd` 21 checks (berths counted, filling, a boat waiting and going
  first next day, a leudo refused then accepted, an old route still sailing); `--oldroutetest` in the real
  game: a leudo route as an old save holds it carried 128 wood in 4 days between harbours 2.1 m deep, and
  the same route marked as new stopped with the reason: PASS; every rule test 0 failed (57 files);
  fresh-start game PASS; save test PASS.
- **Off switch:** Test tools, "Berths and water depth: on/off", or `--noberths`, or `routes.json`
  `berths.on` false.
- **What limited boats at a dock before this** (for the handoff): nothing counted them. Any number of boats
  could use one dock. The limits were the carriers' time to load and land (C3), the dockhouse crane (X1),
  the boats the town owns (S3) and four routes sent by a town.
- **What got worse, and what is not done (honest).**
  - A harbour in a shallow bay needs a long pier before a leudo can call, and that costs wood and stone the
    town may not have early on. The scripted game's two harbours take a tartana at one berth each and no
    leudo.
  - A pier cannot go straight on from a dock's head when a dockhouse stands on it; it must start beside it.
    H3 moves the dockhouse onto piers.
  - The shading is flat 2 m squares, looks blocky at the edges and washes the pale beach yellow.
    It covers 280 m each way from the town's well, not the whole coast.
  - Berths are counted, not drawn: boats are not shown lying at their own berth.
  - Explorer and founding boats, and the trade post's ship, take no berth.
  - Movers still looks for the fixed dock only.
- **Pictures:** `docs/progress/v1.199/dock-panel-berths.jpg`, `leudo-refused.jpg`, `depth-shading.jpg`,
  `pier-further-out.jpg`, `leudo-accepted.jpg`.

## v1.198 · Piers drawn like paths (14 Dec 2026; carrying and markets plan, H1)

- **A new Build tool: Pier** (Build, Harbour). It is drawn with two clicks, in one straight line: first where
  it starts, then how far out it goes. The game lays 4.8 m and 2.4 m walkway pieces along the line and a head
  at the end. The length snaps to whole pieces, so nothing is cut short: 7.2 m at the shortest, 100.8 m at the
  longest. While you aim, a white outline shows the deck and the panel says its length and price; red, with
  the reason, when it cannot be built. A right-click or Esc starts again.
- **Where it can start.** At the shore (found as for a dock; it gets the stone landing) and then in any
  direction out to sea; or from a dock or pier already there. A click within 2.5 m of a deck leaves from it.
- **Branches: straight on or at a right angle, nothing else.** The kit's pieces are square-ended and have no
  angled joint, so a pier leaves another straight on from the far end of its head, or at a right angle from
  the side of the walkway (from the middle of a 2.4 m bay) or of the head. That gives L and T shapes. The rope
  rail is left out where a pier joins.
- **The old fixed dock** is still on the Build menu, unchanged, and can be extended from its head or branched
  from its side in the same way.
- **Cost: wood and stone by length** (Claude's pick, `harbour.json` `pier.cost`): 2 wood and 1 stone for each
  2.4 m, 4 wood for the head, and 4 stone for the stone landing of a pier that starts at the shore. No coin.
  A 16.8 m pier (the fixed dock's size) is 14 wood + 9 stone; the fixed dock is still 60 coin. Taking a pier
  away gives half back (`coin.json` `refund_share`), as other buildings.
- **Refused, in red with a reason:** any part over land (the first 2.4 m from the shore may stand over the
  beach); through another pier, a dock or a building; where it would shut boats in with no way round to the
  open sea; when the town has not enough wood or stone. A dock or pier cannot be taken away while a pier
  leaves from it.
- **Boats steer round piers.** The sea lanes now treat a pier (and 3.75 m each side of it) as closed water,
  so courses go round. The fixed dock is not treated this way, so no course in an old game changes.
- **One harbour.** Docks and piers joined to each other count as one harbour of their town (`harbours()`,
  `harbour_of()`); a pier's panel says how many metres of deck its harbour has. H2 hangs berths on this.
- **Piles reach the sea bed** however deep (the kit's stretched pile shaft), and every deck is at the
  harbour's one deck height.
- **Rules in `scripts/piers.gd`** (no drawing), numbers in `harbour.json` `pier`. The sea-lane change is in
  `sea_lanes.gd` (`set_blocks`, `reaches`).
- **Tested through the real menu by input events** (the standing rule since B5): `--piertest`, in a real
  window with `--freshstart`: **PASS**. It opened Build and the Harbour group, found the Pier card with its
  picture and price words, and drew by clicks: straight on from the old dock's head (14.4 m, 12 wood + 4
  stone), a T from the dock's side (7.2 m, 6 wood + 1 stone), an L from the new pier's head (19.2 m, 16 wood
  + 6 stone); a 24 m pier from a gentle shore (sea bed 1.2 m down, 10 m out) with a T and an L of its own;
  a 24 m pier from a steep shore (sea bed 19.2 m down, 10 m out); each 20 wood + 12 stone. Refused by clicks:
  a branch across another pier, a pier drawn inland, and one the town could not pay for. A right-click
  started again. Taking the T away gave 3 wood back. A click on a pier opened its panel, 0 layout faults.
- **Also checked.** `tests/piers_test.gd` 36 checks; `--pierrules` (no window: three piers by the rules,
  saved and read back the same) PASS; every rule test 0 failed (56 files); fresh-start game PASS; save test
  unchanged.
- **Off switch:** Test tools, "Pier tool: on/off", or `--nopiers`, or `pier.on` false. Piers already built
  stay. `pier.steer` false = boats ignore piers.
- **What got worse, and what is not done (honest).**
  - **A pier alone is not yet a place boats call.** Routes, founding and outposts still ask for the fixed
    dock. A pier does land fishing catch like a dock. Boats at piers come with H2 and H3.
  - **The Pier card's picture is a stand-in**: the dock's picture mirrored.
  - **A pier can start under a cliff** with no way down to it by land (see the steep-shore picture). Nothing
    checks that people can reach it.
  - On a gentle beach the first pieces stand over very shallow water or sand, and the stone landing can sit
    a little proud of the beach.
  - Where a pier leaves the side of a head, the head's corner fender piles stay, and the two decks simply
    butt together: there is no special joint piece.
  - A pier has no upkeep (the dock costs 1 coin a day). Its price has no coin in it.
  - The "would shut boats in" check looks at today's courses and each dock's way out; it was tested by the
    rule test (a closed pen) and not met in the game test.
  - Not looked at in the browser build.
- **Pictures:** `docs/progress/v1.198/old-dock-straight-T-L.jpg`, `old-dock-from-above.jpg`,
  `gentle-shore.jpg`, `gentle-shore-T-L.jpg`, `steep-shore.jpg`, `pier-panel.jpg`.

## v1.197 · Lime kiln and its smoke (14 Dec 2026; carrying and markets plan, E1)

- **Merged branch `kit-limekiln`:** the lime kiln has its own model (a round rubble drum with iron hoops, a
  dome, a chimney, an arched stoking mouth) in place of the stand-in box, and it smokes and glows on the days
  it burns lime. The branch's own notes are in the section "Lime kiln model and its smoke" at the end of this
  file.
- **The merge.** Three files clashed: this file (both sections kept), `main.gd` (one line: the list of tests
  that keep the window open; both kept) and `plot_field.gd` (the stone pad and terrace under a building: this
  run's turned pads and the branch's smaller rubble pad for the kiln; both kept). New model and script
  imported.
- **Checked.** `--play --freshstart --smokecheck`: "Smoke check: PASS" and "Fresh start: PASS". In that game
  the kiln was idle on the last day (the town held enough lime), as on the branch.
- **A real burn day** (new check `--freshdays=12 --smokeburn`): the script only uses up the town's lime, as
  house upgrades would; nothing forces the smoke. Next day the rules burn lime themselves: **day 13, the
  kilns made 3 lime from 1 stone and 1 wood, and the kiln's smoke was on**. On day 15 the town held 6 lime
  again, the kiln stood idle and the smoke was off. PASS, headless and in a real window.
- **How the puffs look on the PC renderer (honest).** Seen for the first time here, close, from nearby and
  from across the town (pictures below, taken on the burn day, not with `--kilnsmoke`). They read clearly as
  smoke: a column of round puffs that starts darker and pinkish-grey at the chimney, pales to off-white as it
  climbs and bends with the wind. The mouth glows orange and throws a warm patch on the ground, which looks
  good. Weaker points: the puffs are hard-edged round blobs, so close up the column looks a little like
  stacked cotton-wool balls, and the kink where the wind takes it is abrupt; from across the town the plume is
  small and thin, visible if you look for it but not a landmark; the smoke casts no shadow. No puff clipped
  through the model or flickered in the pictures. The kiln itself sits well on the slope and its stonework
  matches the houses; it is small next to them (the stand-in's size was kept on purpose).
- **Every rule test** 0 failed (55 files).
- **Not done.** The puffs were not looked at in the browser build here (it cannot be opened from this
  machine); the branch says it uses the kind of particles the browser draws.
- **Pictures:** `docs/progress/v1.197/kiln-burning-close.jpg`, `kiln-burning-near.jpg`,
  `kiln-burning-town.jpg`; the branch's own are in `docs/progress/limekiln/`.

## v1.196 · Land routes use roads and carts (14 Dec 2026; carrying and markets plan, D3)

- **Before.** A route by land between two towns on one island was worked out over open ground on a 25 m grid,
  every metre counted 2.5 times as rough going. It took no notice of lanes or cart roads, and only mules and
  porters carried it.
- **Now the way follows the drawn lanes and cart roads** wherever they join the two ends (store house to
  store house when the route names stores, otherwise dock to dock, or the well where a town has no dock). A
  metre of road counts as one metre, plus the climb. Open ground is still allowed at the old rough rate where
  there is no road, and one way may use both: a break in a road is crossed straight over the ground between
  the two ends (up to 60 m, never through the sea).
- **By cart.** Where a way with no steps (a cart road, or a lane that happens to have none) joins the two
  ends without a break and the sending town has a cart, the load goes by cart first, then by mule, then by
  porter, as inside a town. If no cart can go all the way, the load may change over at a store house of
  either town part-way (the v1.195 rule), when that does not make the whole way more than half as long again.
- **The way is found afresh** whenever a lane or building changes, so a road drawn later helps a route that
  was set up earlier, and a broken road stops the carts the same day.
- **The panel is honest about it.** The "By land" line names who carries ("2 cart trips", "4 mule trips", or
  "6 mule trips to store house 1, then 2 cart trips") and uses the same way the day's carrying uses. The
  "Goes by" button and each land route's line say the same, and the route's line says how yesterday's load
  went ("last day 75 (19 by cart, 36 by mule, 20 by porter)").
- **Where it is.** `Haul.land_way` (lanes and grid in one search), `Haul.with_change`, `Haul.overland` and
  `Haul.by_land` (both take the way); `Routes._overland`; `PlotField.land_way_between / land_way_at /
  route_end / land_who`; numbers in `data/haul.json` `roads` and `cart_pack` (what a cart takes a trip: 12).
- **Off switch.** Test tools, "Land routes use roads and carts", or `--nolandroads`: open ground, mules and
  porters only, the effort fixed when the route was set up, as before.
- **Also fixed: twelve Test tools switches did nothing when clicked.** Their handlers kept an empty copy of
  their own button (a fact about Godot now in `claude/engine-facts.md`), so a click changed the setting's
  number, then stopped with an error before the game was redrawn or the label changed. This run's own
  switches (Carrying order, Cart changeover) and ten older ones (gozzo, the piazza and piazzetta ones, mule
  locks, cart road tool, doors, caps and others) were all affected. All are fixed the same way.
- **Checked.** New `tests/land_roads_test.gd` (24 checks): 300 m with no road 750 effort, along a road 300;
  a 20 m break: 330 and no cart; a flight of steps: mules; a store house at the foot of the steps: mule down,
  cart on; 12 stone before the road 6 mule trips and 3.8 carrier-hours, along it 2 cart trips and 0.5; a
  route's day by cart; a route with no way given runs over its old effort. In the fresh-start game at day 20
  (`--landroadtest`, real window): the script founds Cala del Ceppo and gives Porto Vecchio a cart shed, a
  mule stable and a store house. Then **by input events** the route panel is opened from Porto Vecchio's
  well, stone to Cala del Ceppo is picked, and the "By land" line is read three times. **No road: 4 mule
  trips, 0.9 carrier-hours. A 144 m cart road with a 39 m gap: 4 mule trips, 0.8. The road whole: 2 cart
  trips, 0.4.** A click on Goes by, a click on Set up this route; a day played: **75 stone went, 19 by cart,
  36 by mule, 20 by porter.** The road broken again and a day played: 52 went, none by cart. PASS, no layout
  fault. Every rule test 0 failed (55 files); fresh-start game PASS; save test with a land route in the save
  (`--landrouteonly --savetest`) PASS: the route, set up the old way with its old fixed effort (401), loads
  and carries the same 136 stone in the next 5 days in the kept and the loaded game.
- **Reached through the real menu by input events: yes** for the route panel (card, tab, Carry, To, Goes by,
  Set up). The second town, the three buildings and the cart road itself were put in by the script (the Cart
  road tool was drawn by clicks in v1.194).
- **Readings taken (Adam to confirm).** A cart takes 12 units of weight a trip in the panel's sums (a mule 4,
  a porter 1). A changeover is used only if it adds no more than half to the straight way. A road must come
  within 30 m of each end for a cart to count as joined. The cart only took 19 of the 75 stone because one
  cart's day is 120 work and it had other jobs; mules and porters took the rest.
- **Not done / honest notes.** The "old save" checked was written by this version with a route in the old
  shape; no save file from before v1.196 that holds a land route was at hand. The Movers view does not draw
  land routes at all, so carts are not yet seen on the road. Before the cart road was drawn the way already
  used the two towns' own lanes, so "no road" (0.9) and "broken road" (0.8) are close. A land route sends
  everything above the town's keep that the carriers can lift, which can take every spare mule and porter of
  the day (as before). **Found, not caused:** a town with no store house keeps only 6 stone, and a route
  leaves 6, so a land or sea route for stone from such a town carries nothing and the panel does not say why.
- **Picture:** `docs/progress/v1.196/route-by-land-by-cart.jpg`.

## v1.195 · Carts take over at the store house (14 Dec 2026; carrying and markets plan, D2)

- **What was already there.** Goods come to a store house from the makers in its reach, by cart where a way
  with no steps joins them and otherwise by mule, porter or the makers' own hands. From the store house they go
  on to the stalls, again by cart where a way with no steps joins the two (since v1.154). So for goods sold at
  stalls a delivery could already change carrier at a store house.
- **What was missing: building sites.** A house going up takes its materials from what the day's carrying has
  left over. Until now the carts' spare work counted for every site, steps or not, and nothing said where the
  materials came from.
- **Now.** A cart takes a site's materials **on from a store house**, and only where a way with no steps (a
  step-free lane, or a cart road from v1.194) joins that store house to the site. So stone can come down the
  steps from the quarry to the store house by mule, and go on along the shore to the houses by cart. A site
  behind steps, or a town with no store house, gets no cart: mules and porters carry for it.
- **The cart shed's card counts the trips:** "Houses going up: 2. A cart takes their materials on from a store
  house, where a way with no steps joins the two: it reaches 1 of them. By cart to building sites today: 2 of
  the 4 loads they wanted. The others are behind steps (or the town has no store house): mules and porters
  carry for those." The same line is on the mule stable's card when the town has a cart.
- **Also fixed:** the cart shed's and the mule stable's cards ran off the screen when their text was long
  (6 layout faults, found by this chunk's test). Their text now wraps, as the store house's does since v1.191.
- **Where it is.** `Trades._work` counts the sites a cart reaches (`carry.sites_cart`) from the list of houses
  going up that `PlotField.carry_for` now passes (`carry.sites`); `Carrying.site_cart / left_for_sites /
  site_by_cart / site_speed`; `data/carrying.json` `changeover`.
- **Off switch.** Test tools, "Cart changeover at store houses", or `--nochangeover`: the carts' spare work
  counts for every site, as before.
- **Checked.** New `tests/changeover_test.gd` (14 checks): the quarry is at the top of a flight of steps, the
  store house at the bottom, a level street leads on to a house going up. **Quarry to store house: 7 stone by
  mule, 5 by the quarrymen's own hands, 0 by cart (the steps stop it). Store house to site: the cart carries
  the site's 2 loads** and the house goes up at full speed. A site at the top of the steps gets no cart (with
  no mule it goes up at 25% speed while the cart stands idle); a stepped lane stops the cart where the same
  way drawn as a cart road lets it through; with no store house no site is reached. In the scripted town at
  day 20 (`--changeovertest`, real window, input events): a cart shed was built by Build > its group > its
  card > a click on the ground; a click on it opened its card, which showed the new line (19 houses going up,
  a cart reaches 0: that town has no store house yet) with no layout fault. Every rule test 0 failed
  (54 files); fresh-start game PASS; save test PASS.
- **Reached through the real menu by input events: yes** (no new tool; the cart shed was built and its card
  opened by clicks).
- **Readings taken (Adam to confirm).** The changeover point is a store house only (not a wood store or a
  stall). A town with a cart shed but no store house now gets no cart work for its houses going up; before, it
  did. The count is by site ("it reaches 1 of 2"), and the cart's loads are counted in the same units the
  sites want (2 a house a day).
- **Not done / honest notes.** The game check could not show a cart reaching a site, because the scripted
  town has no store house at day 20 and no cart road; that is shown only in the rule test. Stone is not moved
  load by load from the store house to each site: the cart's spare work is counted, as the mules' and
  porters' always was. A maker out of reach of every store house still sends straight to a stall, all the way
  by one kind of carrier. The Movers view does not yet show a cart on the second leg.
- **Picture:** `docs/progress/v1.195/cart-shed-card.jpg`.

## v1.194 · Cart roads (14 Dec 2026; carrying and markets plan, D1)

- **A second road tool.** The tool bar has **Cart road** beside Roads. It draws a lane that **never gets
  steps**, so a cart can always use it. Same width as a lane, free like a lane, and plots appear beside it
  like a lane. Ordinary lanes keep their automatic steps; a lane that happens to have none still carries carts.
- **Where it may go: two checks**, made on the island's own ground smoothed over 5 m:
  the road's own climb may not be more than 1 m in 5 m, and the hillside it sits on may not be steeper than
  0.35. So on gentle ground it runs any way; on middling ground only across the slope; on steep ground not at
  all. No ledge is cut into a hillside.
- **The ground is shaded while the tool is picked:** green (any way), amber (only across the slope), red (too
  steep). The shading goes when the tool is put away.
- **While drawing,** the part of a stretch that breaks a check turns **red**, the panel says why ("Too steep
  for a cart: this stretch climbs 1 m in 1.3 m ... Go across the slope instead of up it."), and a click
  there adds no point. Otherwise the panel gives the road's length and steepest climb so far. Cart roads
  already drawn are marked with a pale line while the tool is picked.
- **The method and numbers are those of `tools/island/cart_road_map.py`**, which made Adam's maps; they are in
  `data/cart_roads.json` (`grade` 0.2, `cross` 0.35, `smooth` 5). The rules are in the new
  `scripts/cart_roads.gd` (no drawing in it): `map`, `shares`, `klass`, `check`, `check_line`, `route`, `thin`.
- **How it is kept.** A path has a `cart` mark (`Plots.add_path(pts, closed, cart)`), kept in a save. A cart
  road's surface follows the ground along its middle, smoothed over 5 m; `Households.set_lanes` counts every
  piece of it as passable for a cart.
- **Reached through the real menu by input events: yes.** `--cartroadtest`, in a real window, sends only
  mouse and key events. On a bare new game: the Cart road button was clicked and picked the tool; the shading
  drawn was green / amber / red 10.5 / 13.9 / 75.6 per cent on Capraia (the script: 10 / 14 / 76), 34.1 / 13.9 /
  52.0 on Giannutri (34 / 14 / 53) and 29.1 / 18.4 / 52.4 on Palmaria (29 / 19 / 53); a road straight up the
  hill behind Porto Vecchio (40 m along, 14 m up) was refused with no point added; then the Capraia road from
  Porto Vecchio to Cala del Ceppo was drawn with 8 clicks and Enter: **155 m as built (the script: about
  152 m), never above 4.6 m, steepest 1 m in 6 m, no piece a cart cannot pass.** Esc put the tool away and the
  shading went. The same test in the scripted town at day 20 also passes: there the road starts 53 m along the route, clear of the piazza (no lane may cross its paving), and 98 m of cart road were drawn with 5 clicks.
- **Rule test** `tests/cart_roads_test.gd` (19 checks): by the script's own rule the Capraia road is 152 m
  (top 5.3 m) and the Giannutri road 78 m; on Palmaria no road joins Terrizzo and Pozzale; by the tool's
  rule they are 156 m and 80 m, and every stretch passes the tool's check.
- **Off switch.** Test tools, "Cart road tool", or `--nocartroads`: the button is gone; cart roads already
  drawn stay and still carry carts.
- **Checked.** Every rule test 0 failed (53 files; the interface test now expects seven tools); fresh-start
  game PASS; save test with a cart road PASS (the road is there after loading and the next five days match).
- **Readings taken (Adam to confirm).** The tool is its own button in the tool bar, not a choice inside Roads.
  The checks are made every metre along a stretch, on ground values read between the grid points; the map
  script checked whole grid steps, so the tool is a touch stricter (156 m against 152 m). The road is checked
  where it is clicked; the gentle curve the game then draws through the clicks is not checked again. A cart
  road may not cross a piazza's paving, like any lane. The tool works only on the islands, not on the old test
  grounds.
- **Not done / honest notes.** A cart road looks exactly like a lane once the tool is put away (the pale line
  shows only while the tool is picked). The shading is squares of 2 m, so its edges are stepped. The best road
  on Capraia sits right at the limit, so a click a few centimetres off can be refused: the test's clicks were
  worked out a little inside the limits. Carts do not yet change over to mules at a store house (D2), and
  routes between towns do not yet use the road (D3), so this road carries carts only for deliveries that start
  and end on it or on step-free lanes joined to it. Houses still get plots along a cart road.
- **Pictures:** `docs/progress/v1.194/` (1 the shading on Capraia, 2 the road refused straight uphill, 3 while
  drawing, 4 the finished road, 5 drawing in the scripted town).

## v1.193 · Food is carried first (14 Dec 2026; carrying and markets plan, C2)

- **The rule.** On a day with too little carrying, the shared carriers (carts, roaming mules, porters) take jobs
  in a fixed order: **1 food on its way to the stalls**, from the maker or from a store house; **2 building
  materials** to the town's stock (stone, wood, clay, tiles, lime) **and the work houses going up want**;
  **3 everything else** (firewood for the wood store, pottery, clothing, wine, oil, fibre). There is no setting
  for the player.
- **What it replaces.** Before, carrying went first come, first carried, house by house in the order the houses
  were built, and store houses passed goods to the stalls last of all. So a town's wood could take the whole
  day's carrying and its fish sat in the store house (Adam's Porto Vecchio). Yesterday's waiting stone and wood
  also went before today's food. Both are gone.
- **A day with enough carrying is untouched.** The day is worked out once, as before. Only when something
  waited for a carrier, or the building sites did not get their work, is it worked out again in order.
- **Outside the order:** a family's own hands and a locked mule (v1.191). They carry only their own goods.
- **The words.** On such a day the mule stable's and cart shed's cards add: "Too little carrying today, so it
  went in order: food for the stalls 73 of 73; building materials 2 of 2; everything else 0 of 79."
- **How it is done.** `Trades.work` now wraps the old day (`Trades._work`). On a short day it works the day out
  with food alone (to measure the carrying food takes), then with food and building materials, then in full;
  in the full run each class leaves alone what the earlier ones were measured to need, and class 3 also leaves
  the building sites' work. `Carrying.move` takes the load's class; `Carrying.klass / set_order / ordered`.
  Data: `data/carrying.json` `order` (`food_needs`, `materials`).
- **Readings taken (Adam to confirm).** "Food" = goods that meet the food need (fish, shellfish, lemons,
  focaccia, salted fish); wine and olive oil are "everything else". "Building materials" = stone, wood, clay,
  tiles and lime going to the town's stock. Firewood going to the wood store is "everything else" even though
  it is the same wood. Houses going up share second place with the materials.
- **Off switch.** Test tools, "Carrying order (food first)", or `--nocarryorder`: first come, first carried.
- **Checked.** New `tests/carry_order_test.gd` (21 checks): with one mule and no order 1 of 4 fish families
  are fed; in order all 4, then 11 wood to the stock with 26 waiting, and the rest waits (the shared carriers
  gave it 5 units from scraps of work too small for one more load of wood); with five mules food and materials
  are all carried and some firewood waits; six houses going up keep their work; 180 wood waiting since
  yesterday does not go before today's food. In the scripted game at day 60 with every carrier cut to a quarter
  (`--carryordertest`, in a real window): **no order: 72 units of food waited and food stalls sold to 1 family;
  in order: no food waited and they sold to 73 families**, building materials 2 of 2, the rest 0 of 79. The
  stable's card was opened by a real mouse click and showed the line with no layout fault. `mule_locks_test`
  18 checks. Every rule test 0 failed (52 files); fresh-start game PASS; save test PASS.
- **No new player tool**, so nothing new to reach in the menu; the stable's card was opened by input events.
- **Not done / honest notes.** A short day is now worked out four times instead of once (measured: about 10 ms
  a time for a town of 28 houses, so about 40 ms on such a day). The speed review (S1) should look at it.
  A scrap of carrying too small for one more load of an earlier class goes to a later class rather than
  standing idle. With food first, the locked mule of v1.191 is needed less: its own example (fish in Porto
  Vecchio) is now cured by the order alone. On a short day firewood is last, so a town short of carriers
  now runs short of fuel rather than food.
- **Found, not fixed (older than this chunk).** The save test at day 40 passes, but five days after loading the
  purse is 3 coin apart (254 in the kept game, 257 in the loaded one); stocks, houses and families match. It is
  the same with the carrying order switched off, so it was there before. At day 30 the two games match. Something
  small that earns or costs coin after about day 37 (the first mule stable is built then) is not kept in a save.
- **Picture:** `docs/progress/v1.193/stable-card-short-day.jpg` (its last sentence was reworded after the picture was taken: it now reads 'Houses going up get their carrying before the last group.').

## v1.192 · The Piazzetta card is in the Build menu (14 Dec 2026; carrying and markets plan, B5)

- **The fault.** Since v1.186 a piazzetta could be drawn only by a test script. The Build menu lists a thing
  only if `data/play.json` `services` names it, and `piazzetta` was missing from that list. So B1, B2 and B3
  were out of the player's reach.
- **The fix.** `piazzetta` is in `play.json` `services`. Build > **Town and water** now shows a **Piazzetta**
  card beside the Well, with its price (20 coin) and its own picture (a small paved square with two stalls;
  drawn by `tools/icons/make_piazzetta_icon.py`, because a piazzetta has no model to photograph).
- **Drawing it.** Three clicks: one corner, the other end of that side, then how deep. The panel above the
  tool bar now says what to do at each step and follows the pointer: the length of the side, then
  "Piazzetta: 12 by 10 m (120 m²). Click to build: 20 coin + 7 stone", or in red the reason it cannot go there.
- **Starting again.** A right-click, or Esc, gives up the corners clicked so far and keeps the tool
  ("Started again. Piazzetta: click one corner."). A second Esc puts the tool away, as for every tool.
  Before, a right-click did nothing and Esc dropped the tool at once.
- **A refused spot says why, and keeps saying it.** The reason stays in the panel after the click (before, the
  next pointer move wiped it), and it also shows as the pop-up message.
- **Tested the way the game is played.** New `--b5test` (run in a real window, with `--freshstart`): it sends
  only pointer moves, mouse-button presses and key presses, as a mouse and keyboard do. It never calls a game
  function to do the work. The script's only other acts: it moves the camera, gives the town coin and stone,
  and reads the result. Result at day 40: **PASS**. Build, the group and the card opened by clicks; three
  clicks built a 120 m² piazzetta for 20 coin; the words followed the pointer (12 by 6 m, then 12 by 10 m);
  right-click and Esc started again; over a house nothing was built and the panel said "A house or an approved
  plot stands there: a piazzetta goes beside houses, never over them."; a wood store was then placed on the
  paving by Build > its card > one click, and belongs to the piazzetta's market.
- **Every tool this run added, and how to reach it** (the same test reached each one marked Yes by input events):

| Tool | Chunk | How the player gets to it | Reached by input events in `--b5test`? |
|---|---|---|---|
| Piazzetta | B1 | Build > Town and water > Piazzetta, then three clicks on the ground | Yes |
| Stall on a piazzetta | B2 | Build > Food and market (or Work and stores) > the stall's card, one click on the piazzetta's paving | Yes (wood store) |
| A piazzetta's own selling list | B2 | Click the piazzetta's paving; the list with - + x is on its card | Yes |
| Selling caps of the main market | A1 | Click the town's well > MARKET tab > - + x beside each good | Yes |
| Piazza total for the town level | B3 | Click the town's well > TOWN tab; the line "Piazza: main + piazzettas" (words only, nothing to press) | Card opened by click; the line was read by `--pzleveltest`, not here |
| Second well or new town | B4 | Build > Town and water > Well, click a spring within 80 m of a town's well; a box asks, click an answer | Yes, on Giannutri (see note) |
| Mule lock | C1 | Click a store house, a stall or a maker's house; "Mules locked here" with - and + | Yes (store house) |
| Boat ramp | R9 | Build > Harbour > Slipway, one click on the shore | Yes |
| Boats from a beach | A3 | In a town with no dock, with a second town on the map: click its well > BOATS tab | No: needs two towns; reached only by script so far |
| Direct selling from the door | A2 | No tool: it happens by itself at town level 1 | - |
| Lanes that go round houses, snapping to the road | R2, R8 | The old Roads and Build tools; nothing new to press | Not in this test |

- **Note on B4.** On Capraia the springs are at least 126 m apart, so the question never comes up there. It
  comes up on Giannutri, whose two closest springs are 37 m apart. The test's script founded the first town
  on Giannutri (in the real game that needs a founding boat); the well on the second spring, the question box
  and the answer were all by clicks.
- **Rule from here on (Adam, in the plan).** No chunk with a player tool is done until it has been reached
  through the real menu by input events, and the review entry says so. `main.gd` now has helpers for it:
  `_in_move`, `_in_click`, `_in_key`, `_in_press` (a named button), `_in_build` (Build > group > card).
- **Off switch.** Test tools, "Piazzettas" (or `--nopiazzettas`), as before: with it off the tool refuses.
- **Checked.** `--b5test` PASS (twice); every rule test 0 failed (51 files); fresh-start game PASS; save
  test with piazzettas PASS.
- **Not done / honest notes.** The test takes about 15 minutes, because a real window on this machine draws
  about one picture a second. The Boats tab of a dockless town (A3) has still not been reached by input
  events. The Slipway's card picture still shows a boat fixed on it, which v1.181 took off the ramp itself.
  The paved wedges beside a flat piazzetta (known since v1.186) are still there; see picture 4. The card for
  the Well stays chosen when Build opens, so the hint under the cards speaks of the well until a card is clicked.
- **Pictures:** `docs/progress/v1.192/` (1 the card in the menu, 2 the rectangle while drawing, 3 a refused
  spot, 4 the stall and its market list, 5 the second-well question, 6 the slipway).

## v1.191 · Lock a mule to a building (14 Dec 2026; carrying and markets plan, C1)

- **The rule.** Mules roam to any job, as before. A mule can now be **locked to one building**. A locked mule
  carries only goods going into or out of that building and nothing else, even when it has nothing to do. Its
  building's loads go to it first, before any cart, roaming mule or porter.
- **Where to lock.** On the card of a store house, any stall (the wood store included) or a maker's house
  (fisher, woodcutter, quarryman and so on): "Mules locked here: 1 (5 of 6 roam)" with - and +. + is greyed
  out when no mule roams free. One building per mule; no locking to a whole chain.
- **On the stable's card.** "Locked: 1 to the store house. The rest roam.", and the day's line says how much
  the locked mules carried.
- **The production chain screen** still shows mules as "X of Y busy"; locked mules are counted.
- **Kept safe.** A lock on a building that is taken away is dropped; if a stable goes, locks shrink to the
  mules left. Locks are kept in the town's book (`mule_locks`) and so in a save.
- **Also fixed: the store house's card ran off the screen.** A busy store's "Brought by ..." line was one long
  unwrapped line (the card was 2,119 pixels wide on a 1,600 screen). It now wraps. Found by this chunk's test.
- **Where it is.** `Carrying.start` (locks), `Carrying.move` (`at`: the building at each end of the load),
  `Carrying.lock / locks_live / key_house / key_service`; `Trades.work` passes the two ends of every load;
  `PlotField.mule_lock_row / mule_lock_lines / town_mules`; `data/carrying.json` `locks`.
- **Off switch.** Test tools, "Mule locks", or `--nomulelocks`: every lock is ignored and all mules roam.
- **Checked.** New `tests/mule_locks_test.gd` (17 checks). It repeats Adam's shortage: 14 woodcutter houses
  far from the store take the day's carrying, and with 3 roaming mules only 3 of 8 fish reach the stall while 5
  wait in the store house for a carrier; with one mule locked to the store house all 8 reach the stall. In
  the scripted game at day 60 (`--mulelocktest`): + on the store house's card locked one of 6 mules, which
  carried 23 units that day; the stable's card named it; - freed it; no layout fault. Every rule test 0 failed
  (51 files); fresh-start game PASS; save test PASS.
- **Not done / honest notes.** The shortage was repeated in the rule test, not in the scripted game, where
  nothing waited for a carrier on the day tested. Loading and unloading boats at a dock does not use locked
  mules. A locked mule with a light day does not help anywhere else: that is the rule, and it can waste a
  mule. The lock row sits at the foot of the house card, below its tabs.
- **Picture:** `docs/progress/v1.191/store-house-mule-lock.jpg`.

## v1.190 · A second well, or a new town (14 Dec 2026; carrying and markets plan, B4)

- **The question.** Place a well on a free spring within 80 m of a founded town's well (on the same island)
  and a box asks: "A second well for <town>", "Found a new town here", or "Cancel". It is asked every time;
  nothing is remembered. Esc closes it.
- **A second well** belongs to the town nearby. It has its own levelled, walled and paved piazza and a well on
  it. It gives water (and the piazza need) from where it stands, and its piazza's area is added to the town's
  total for the town level (B3). It makes no new town, name, purse or book. The town pays 30 coin and the
  stone to level the piazza, at once.
- **A new town** is founded exactly as any later well founds one.
- **"Near" is 80 m** (`towns.json` `second_well.near`). Springs are 31 to 54 m apart on Giannutri and Palmaria
  and 126 m apart on Capraia, so the two small islands get the question and Capraia never does.
- **Where it is.** A second well is its own kind of placed thing, `second_well` (`households.json` services,
  `coin.json`), so nothing that counts towns counts it. `Towns.is_second / second_for`; `PlotField.second_town /
  second_question / answer_second / _ask_second`; `Towns.has_piazza` now covers it.
- **Off switch.** Test tools, "Second wells (asked each time)", or `--nosecondwells`: never asked.
- **Checked.** `tests/towns_test.gd` (9 new checks, 69 in all). In the scripted game (`--secondwelltest`) a town
  was put on one of Giannutri's two closest springs (37 m apart): a well on the other brought the question;
  "a second well" built one for that town (towns still 2; its piazza space went from 284 to 568 m²; 30 coin);
  taken away and asked again, "a new town" founded a third town. Capraia's springs (126 m) brought no
  question. Each answer was saved and loaded and came back the same (save test PASS twice). Every rule test 0
  failed (50 files); fresh-start game PASS.
- **Not done / honest notes.** The test's first Giannutri town was founded at once with the founding boat rule
  switched off for the test; in a real game it comes by boat. Stalls cannot stand on a second well's piazza
  (only on the main piazza and piazzettas). The second well's piazza cannot be enlarged or raised and lowered
  from a card. Two towns founded on springs this close get the same name (the nearest named place), which was
  so before. Palmaria was not tried, only its distances read from the plan.
- **Pictures:** `docs/progress/v1.190/second-well-question.jpg`, `second-well-built.jpg`.

## v1.189 · Piazzettas count for town level (14 Dec 2026; carrying and markets plan, B3)

- **The rule.** Where a town level asks for a piazza of so many square metres, the game now counts the
  **total** of the town's main piazza and all its piazzettas, not the main piazza alone.
- **On the town card** (click the well), under the count tiles: "Piazzas: 364 m² in all (main piazza 284 m²,
  1 piazzetta 80 m²) · the next level asks 344 m²". With no piazzetta it reads "Piazza: 284 m²".
- **Built round.** The rule that buildings must stand round part of the piazza's edge is still checked on the
  main piazza only. A piazzetta adds its area whatever stands round it.
- **Where it is.** `Towns.piazza_total`, `Towns.piazza_words`, `PlotField.town_counts` (`piazza_area` is now
  the total; `piazza_main`, `piazzettas`, `piazzetta_area` are new); `data/towns.json` `piazza.total`.
- **Off switch.** Test tools, "Piazzettas count for town level", or `--mainpiazzaonly`.
- **Checked.** `tests/towns_test.gd` (6 new checks, 60 in all). In the scripted game at day 40
  (`--pzleveltest`), with the next level's threshold set for the test to 344 m², 60 above the main piazza's
  284: the piazza was on the list of what the town lacked; an 80 m² piazzetta made the total 364 and took it
  off the list; switched off, the count went back to 284; the town card showed the total with no layout fault.
  Every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Not done / honest notes.** The threshold was set for the test, and the town still lacked a chapel, so the
  test shows the piazza requirement being met, not the town level number going up. `claude/town-levels.md`
  and `DESIGN.md` are updated. A piazzetta with nothing round it counts in full; that makes paving a cheap way
  to meet the area (20 coin and a few stone for 80 m²). A question for Adam is in `PROGRESS.md`.
- **Picture:** `docs/progress/v1.189/town-card-piazza-total.jpg`.

## v1.188 · No paving behind houses (14 Dec 2026; carrying and markets plan, A4)

- **The fault (Adam, 14 Dec).** A lane drawn behind a built row paved all the ground between the backs of the
  houses and the new lane.
- **Two causes, both fixed.** (1) Since v1.179 paving ran out to a lane from every wall that faced one, the
  back wall included. (2) The thin strip of ground left between the backs and the new lane counted as a
  "leftover pocket", and leftover pockets that touch a lane are paved. The plan named only the first; the
  second did most of the paving in the test.
- **The rule now.** The back is the wall opposite the front. A back wall gets no paving and no second front,
  whatever lane is later drawn behind it, and leftover ground that lies along house backs is left as the
  island's ground. Fronts and side walls are paved out to their lane as in v1.179. A plot that was planned to
  run through from lane to lane (kind "through") still has a front on both lanes. A stored plot keeps the
  front and the kind it was stored with.
- **Where it is.** `Plots._faces` (`is_back`), `Plots._fill_pockets` (`back_len`, `at_backs`).
- **Off switch.** Test tools, "No paving behind houses", or `--backpaving` (as v1.179 to v1.187).
- **Checked.** In the scripted game at day 30 (`--backlanetest`): a lane 0.9 m behind a straight row of 5 built
  houses. By the old rule 110 of 113 spots behind their backs were paved; now 0. No bare spot before any
  house front, before or after. Every built house kept its outline. Every rule test 0 failed; fresh-start
  game PASS; save test PASS; the R7 test (`--aprontest`) still PASS.
- **Not done / honest notes.** Where a row bends, a lane behind it can come close to a neighbour's side wall,
  and that side wall is paved out to the lane (sides are allowed): in a 12-house row round a bend 7 of 429
  spots behind backs were still paved for that reason. With the lane 3 m behind, neither the old rule nor the
  new paved anything. The pictures are of low houses on sandy ground, so the paved band is pale on pale.
- **Pictures:** `docs/progress/v1.188/lane-behind-row-before.jpg` and `lane-behind-row-after.jpg`.

## v1.187 · Markets on piazzettas (14 Dec 2026; carrying and markets plan, B2)

- **Stalls on a piazzetta.** A stall can be placed on a piazzetta's paving (not at its very edge), by hand as on
  the main piazza. It belongs to the piazzetta's town, which pays for it.
- **Each piazzetta is a market of its own.** Click the piazzetta: its card lists the goods its own stalls sell,
  how many each sold today, and the most it may sell in a day (the A1 list, with - + x). That list is the
  piazzetta's alone; the main piazza's Market tab now lists only the main piazza's stalls.
- **Its own reach.** A stall serves the houses in reach of the stall itself, so houses too far from the main
  piazza are fed from a piazzetta near them. A family in reach of both buys at the nearer.
- **Fed like any stall.** Makers in reach carry to it and store houses in reach supply it. A store house that
  supplies stalls on two markets passes over a market whose cap is full and sends the rest to the other.
- **Where it is.** `Towns.piazzetta_at / market_of`, `Towns.stall_check`; `Trades.work` (`caps_at`, each
  stall's `market`, `market_sold` in the result); `Market.holder / at_all` (a piazzetta's caps are kept in its
  town's book under `markets`); `HouseCard.market` (now takes the market).
- **Off switch.** Test tools, "Markets on piazzettas", or `--nopzstalls` (`towns.json` `piazzetta.stalls`).
- **Checked.** New `tests/piazzetta_market_test.gd` (16 checks). In the scripted game at day 60
  (`--pzmarkettest`), with the walk for fuel shortened from 220 to 93 for the test so that some homes fall out
  of reach: 11 of 40 families lost their wood; a piazzetta was drawn 20 m from them and a wood store placed on
  it; 6 of the 11 were fed again (the piazzetta sold 16, the main piazza 16); "not sold" on the piazzetta's
  card stopped only the piazzetta. Every rule test 0 failed (50 files); fresh-start game PASS; save test PASS; the A1 market test still PASS.
- **Not done / honest notes.** The reach was shortened for the test: the scripted town has no houses truly out
  of reach, so a real hilltop case has not been played. 5 of the 11 stayed unfed: they are beyond reach of the
  piazzetta too. The Production screen names a capped good once for the town, not once for each market. A
  wood store may stand anywhere (it always could), so it is a market of the piazzetta only when it is on its
  paving. Stalls are not placed for you.
- **Picture:** `docs/progress/v1.187/piazzetta-market-card.jpg`.

## v1.186 · Draw a piazzetta (14 Dec 2026; carrying and markets plan, B1)

- **The tool.** Build menu, Town group, "Piazzetta". Three clicks: the two ends of one side, then how deep it
  goes. A rectangle follows the pointer and the panel shows the price, or the reason it cannot go there.
  Right-click or Escape starts again.
- **What the game does.** It levels the ground inside to one height, builds retaining walls wherever the ground
  was cut or filled, and paves it in the look of its town's main piazza. No well stands on it.
- **What it costs.** 20 coin, 4 stone for each 100 square metres of paving, and stone for the levelling by the
  same rule as the main piazza. Paid from the purse and stock of the town it belongs to (the town placed things
  already go to).
- **Limits (all in `data/towns.json` `piazzetta`).** Each side 6 to 22 m, no more than 320 square metres, no
  longer than 2.5 times its width, not in the sea, and not on ground that falls more than 7 m across it.
- **Houses are never touched.** A piazzetta is refused if it would cover a built house, an approved plot,
  another building, or cut across a lane. Houses beside it keep their outline and their level.
- **Plots line its edges** as they do the main piazza (v1.169), except an edge that looks out over a drop or
  the sea.
- **Removing it** is refused while a stall stands on it (stalls on piazzettas come with B2).
- **Where it is.** `PlotField.piazzetta_rect / piazzetta_plan / piazzetta_price / place_piazzetta`;
  `Towns.is_piazzetta`, `Towns.has_piazza` (a well or a piazzetta: everything that has paving).
- **Off switch.** Test tools, "Piazzettas", or `--nopiazzettas`: no new one can be drawn; built ones stay.
- **Checked.** In the scripted game at day 30 (`--piazzettatest`): one on flat ground (0.8 m fall) cost 20 coin
  and 7 stone, level, 5 plots face it; one on a slope (4.3 m fall), 11 m from a house, cost 20 coin and 14 stone
  (9 of it levelling), level, 21 stretches of wall, 6 plots face it; all 25 built houses kept their outlines and
  all 40 families their levels; one drawn over a house was refused. Save test with both built PASS. Every rule
  test 0 failed; fresh-start game PASS.
- **Not done / honest notes.** The tool was tested by calling it from a script, not by mouse clicks, so the
  three-click drawing itself has not been seen working by eye. Beside the flat piazzetta the picture shows two
  wedge-shaped paved patches where the plots meet at a corner; they look odd. The piazzetta does not count for
  the town level yet (B3) and cannot hold a stall yet (B2). It is always a rectangle.
- **Pictures:** `docs/progress/v1.186/piazzetta-flat.jpg`, `piazzetta-slope.jpg`.

## v1.185 · A town with no dock is reached by gozzo (14 Dec 2026; carrying and markets plan, A3)

- **The rule.** Where either end of a boat route has no dock, the boat must be a gozzo. It is run up the beach
  and porters load or unload it, 4 units a day (`haul.json` `beach_most`). A tartana or a leudo needs a dock at
  both ends.
- **Stone and timber no longer need a dock.** A gozzo may carry them to or from a town with no dock like any
  other good, so a town can never be stuck with no stone and no way to bring any. (`haul.json`
  `dockhouse.heavy` is now empty; a dockhouse still loads faster.)
- **A town with no dock can send too.** It has no dock to click, so its town card (click the well) has a new
  BOATS tab with the same route panel. It appears only while the town has no dock and there is a second town.
- **The route panel** offers only the gozzo for such a route and says why: "Porto Nuovo has no dock: only a gozzo
  can be beached there. It loads and lands 4 units a day, by porters."
- **A route already set with a bigger boat** to a town with no dock stops. Its line says "STOPPED: ... has no
  dock: only a gozzo can be beached there", the Production screen says the same, and nothing is taken from the
  quay. It sails again when the town has a dock; or take it away and set it up with a gozzo.
- **Where it is.** `Routes.beach_rule / beachable / no_dock_end / no_dock_words`, `Routes.cannot`, `Routes.day`;
  numbers and words in `data/routes.json` `beach`; `PlotField._routes_ui` (the route panel, now one function).
- **Off switch.** Test tools, "Dockless towns by gozzo only", or `--anybeach` (as before v1.185: any boat may be
  beached at the far end, and the sending town needs a dock).
- **Checked.** `tests/docks_test.gd` rewritten (27 checks), `routes_test.gd` (39), `haul_test.gd` (29). In the
  scripted game at day 90 (`--gozzotest`): the second town loses its dock and its stone; a tartana is refused
  with the reason; a gozzo lands 16 stone and 10 timber in 5 days; a tartana route added as an old save would
  hold it stops with the reason and no error; the town card's Boats tab offers only the gozzo, with no layout
  fault. Every rule test 0 failed; fresh-start game PASS (its own check of the old stone rule was changed to the
  new one); save test PASS.
- **Not done / honest notes.** A gozzo sailing to or from a town with no dock is still not drawn on the sea (that
  was so before for a boat beached at the far end). The Boats tab makes the town card wider (525 pixels, not
  400). Founding boats, outposts, the trading ship and land routes are unchanged. Readings to ask Adam about are
  in `PROGRESS.md`.
- **Picture:** `docs/progress/v1.185/boats-tab-no-dock.jpg`.

## v1.184 · A new town buys at the door (14 Dec 2026; carrying and markets plan, A2)

- **What it is.** In a town at the lowest town level (level 1, "Landing"), families take a good straight from the
  house that makes it: fish from the fishing house, firewood from the woodcutter, lemons from the grower. No
  stall is needed and nobody has to be a seller. Once the town reaches level 2, goods are sold at market exactly
  as before.
- **Reach** is measured from the maker's house, with the same limit as the need has for a stall (food, fuel).
  The nearest families are served first. A family that makes the good still eats its own.
- **What the neighbours do not take** is carried to the store house or the stall as before, so a stall built at
  level 1 still sells to houses out of the door's reach, and boats still get the rest.
- **The market's cap (v1.183) counts door sales too.**
- **Warning on the town card.** While families take a good from the door and the town has no stall for it, the
  town card says so in amber and names the stall to build before the next town level.
- **The rule.** `Trades.work` with `town.direct`; `PlotField.sells_direct(town)`; numbers in `data/trades.json`
  `direct` (on, level, the words for the house card: "a fisher's door").
- **Off switch.** Test tools, "Selling from the door", or `--nodoors`.
- **Checked.** `tests/direct_test.gd` (20 checks): a one-well town with a fishing house and no fish stall feeds
  its neighbours; the same town one level up does not, and needs the stall and a seller again. In the scripted
  game (`--directtest`), Porto Vecchio with every stall and store house taken away: 9 families got fish from a
  door at the lowest level, none one level up. Every rule test 0 failed; fresh-start game PASS.
- **Not done / honest notes.** The moment a town reaches level 2, families fed from the door lose that good
  unless the stall is there: the card warns, but nothing stops the level rising. A family that goes without at
  level 1 is still told "no fish stall yet", not "no fishing house in reach". The picture is of day 2 of the
  scripted game (firewood from the door, no wood store yet); no before picture.
- **Picture:** `docs/progress/v1.184/door-selling-town-card.jpg`.

## v1.183 · A market can hold goods back for the boats (14 Dec 2026; carrying and markets plan, A1)

- **What it is.** Each town's market has a list: the most it may sell of each good in a day. No number means no
  limit, as before. Zero means that good is not sold there at all. What is not sold stays in the store house (or
  on the stall if the town has no store house), so a boat route or the trade post can take it.
- **Where to set it.** Click the town's well. The town card has a third tab, MARKET. It lists every good the town
  has a stall for, with its picture, how many were sold today, and - and + buttons. From "no limit", + gives 5 and
  - gives "not sold". The x button takes the cap away.
- **The rule.** `scripts/market.gd`; numbers in `data/market.json` (first click, step, highest cap). The caps are
  kept in the town's book (`caps`) and so in the save. `Trades.work` stops selling a good once the day's cap is
  reached, and a store house passes no more than the cap on to the stalls. A family that makes the good still
  eats its own. A good kept in the town's stock (salted fish, plain cloth, luxuries) simply stays in the stock.
- **Off switch.** Test tools, "Market selling caps", or `--nocaps`.
- **Checked.** `tests/market_test.gd` (29 checks): a capped good sells no more than its cap, a zero good does not
  sell, a blank good sells as before, and the held lemons leave on a boat route. In the scripted game
  (`--markettest`): fish in Porto Vecchio sold 24 with no cap, 0 with a cap of 0, 2 with a cap of 2 (22 left for
  the boats), the cap was found in the save, and 24 again once cleared. Fresh-start game PASS, save test PASS.
- **Not done / honest notes.** One list per town for now; part B gives each piazzetta its own. The test presses
  the card's buttons directly, not with the mouse: mouse clicks on the town card's tabs do not land in a headless
  run, and the older `--wellclick` test fails for the same reason (it failed before this version too). Lemons kept
  under a cap for more than a week still spoil if no boat comes.
- **Picture:** `docs/progress/v1.183/market-tab.jpg`.

## v1.182 · A house and its annex are one box (14 Dec 2026; carrying and markets plan, R10)
Adam: a small triangle beside a house "seems to show a tiny little triangle house, but I think it's actually part
of the other one ... drawing these two as one box would be good."
- In the boxes view a house and the pieces added to it (its annexes) are drawn as one box: one outline, the
  house's colour and height, no line between. The yellow highlight round a clicked house goes round the house
  and its annexes together. Nothing in the rules changes.
- `PlotField.whole_outline(h)` joins the outlines; `_draw_plots` and the highlight in `_draw_preview` use it.
- **Off switch:** flag `--splitannex`.
- **Test:** `--play --freshstart --freshdays=30 --annextest`. The scripted town has no annex at 30 days, so the
  test lays a fork of two lanes 35 degrees apart, which leaves two; it checks the joined outline holds the house
  and both annexes (72.9 m² against 71.9 m² for the three shapes; the 1 m² is the sliver that closes the join).
- **Picture:** `docs/progress/v1.182/annex-one-box-before-after.jpg`.

## v1.181 · Boats use the boat ramp (14 Dec 2026; carrying and markets plan, R9)
Adam: "boat ramps don't work. They should have the boats arriving and leaving from them"; and the ramp "floats"
and "just ends in a flat line at the top".
- **Boats.** The boat that was drawn as part of every ramp is gone. One ramp holds one boat: a fishing house
  within landing reach (`harbour.json` `landing_within`, 120 m) takes the nearest free ramp for its first
  boat. That boat rests on the ramp at night, 3 m down from the top, pitched along the slope (16.7 degrees) with
  its keel on the skids; slides down and floats free in the first quarter of its morning leg; sails and fishes
  as any boat; and is hauled back up in the last quarter of its afternoon leg. Other boats moor off the shore
  as before, keeping clear of the ramp's foot. A ramp with no fishing house in reach stands empty. No people.
  The landing rule and its numbers are not changed.
- **Rules:** `BoatRoutes.ramp` (which part of the day is slide, sail and haul) and `BoatRoutes.ramp_pose` (how
  the boat lies at each point of the slide). `PlotField._ramp_boat`, `_pose_ramp_boat`, `_sail_boats`. The sea
  leaves a boat alone while it is on the stone (`Sea.set_float_dry`).
- **The ramp's look** (`PlotField._ramp_stone`): rubble stone from under the slab down to the beach and the sea
  bed on both sides and at the foot, leaning out a little, with a pale stone band, as under the houses. Behind
  the top, a paved landing level with it runs back until the ground comes up to meet it (at most 8 m), built up
  in the same rubble where the ground is lower; if the ground is not met in 8 m it ends in steps down.
- **Numbers:** `harbour.json` `slipway` (rest, launch, keel, solid_half, batter, landing_half, landing_max,
  steps); `trades.json` `boats.sail.ramp_share` 0.25.
- **Off switch:** flag `--noramps` (the old fixed boat, no base, no landing).
- **Tests:** `tests/ramp_test.gd` (16 checks); `--play --freshstart --freshdays=30 --ramptest` (a ramp by a
  fishing house and one 120 m from any: one boat lives on the first, five moor beside it, the second is empty;
  the boat is on the stone before dawn, part way down in the slide, away at sea by day, part way up in the haul).
- **Pictures:** `docs/progress/v1.181/boat-leaving-and-returning.jpg` (top row: at rest, then three moments of
  the morning slide; bottom: away, then two moments of the evening haul) and `ramp-solid-and-landing.jpg` (the
  town's ramp from the side and the sea; the empty ramp on a steeper shore from the side and the sea).

## v1.180 · Buildings face the road (14 Dec 2026; carrying and markets plan, R8)
Adam: "Every placed building should snap to road, with door facing road."
- **The rule:** a building chosen from Build, with the mouse within `place.snap_m` (6 m) of a lane, goes
  against the lane, turned to the lane's own angle there (any angle), with its door side towards the lane. The
  ghost shows it that way, with the white bar on the door side. R / T add quarter turns to the facing the game
  chose. Away from any lane it is placed as before.
- **Which buildings:** every one with a `door` entry in `data/households.json`: shrine, wood store, store
  house, chapel, both churches, mule stable, both boat houses, cart shed, olive press, lime kiln, mill, salting
  house. All are entered as `[0, 1]`: the door is on the model's front (+z).
- **Not changed:** a well; harbour pieces (they face the sea); the osteria (faces its well); the trade post
  (faces its dock); stalls (they stand on the paving); the outpost camp (faces downhill by its own rule).
  Buildings already placed in a save keep the way they stand.
- **How it is kept:** a placed building gets `face` (radians, the turn the game chose) beside `turn` (quarter
  turns by hand); both are in the save. `PlotField.service_shape(s)` gives the turned footprint and is used by
  every check: overlap with other buildings, plots kept clear, approved plots taken, lanes going round (R2),
  the slope under it, the stone base, the terrace under a church and a footing in the water.
- **Now turnable by hand too:** chapel, churches, store house, mule stable, shrine, wood store, lime kiln, mill
  and salting house (before, only the boat houses, cart shed and olive press).
- **Off switch:** flag `--noface`, or `play.json` `place.face` false.
- **Test:** `--play --freshstart --freshdays=12 --facetest` lays a lane slanting across the map and places a
  chapel, store house, mule stable, shrine and wood store through the Build tool's own steps; each stands
  square to the lane, door towards it; a second store house with R pressed once has its door along the lane;
  the facings read back from a save. The island is steep, so the test slants the lane 60 degrees from the
  map's x (30 from its z), the most level it could find, and runs the mouse along it until each building fits.
- **Pictures:** `docs/progress/v1.180/facing-the-lane.jpg` (from above; the chapel from two sides; the two
  store houses).

## v1.179 · Paving from the front to the lane (14 Dec 2026; carrying and markets plan, R7)
- **Before:** `Plots._apron` paved a fixed 1.4 m out from a wall that faces a lane, always in plain grey cobbles.
- **Now:** the paving runs out from the wall until it meets the lane's edge, up to `fill.apron_max` (4 m);
  further than that the ground is left and the front keeps the plain 1.4 m. It is drawn in the surface of the
  lane it lies by (earth by an earth lane, setts by a paved one), and is redrawn whenever the lane's surface
  changes. It is built as short four-sided pieces along the wall, each trimmed by the lane's outline, and
  stops at any built or approved neighbour; a plot that is only planned does not stop it.
- **What the dark strip was:** not the house base. It was the old apron itself: grey cobbles 1.4 m deep beside
  a lane of pale beaten earth, with the thin leftover paving (`_pave`) in the same grey. Both now take the
  lane's surface.
- **When the gap happens:** the planner's own plots hug even a tight bend (widest gap measured 1.5 m). The wide
  gap comes when houses are already built and the lane is redrawn away from them, which v1.173 made possible
  (built houses stay put).
- **Number:** `data/plots.json` `fill.apron_max` 4.0. **Off switch:** flag `--shortapron`, or 0.
- **Test:** `--play --freshstart --freshdays=30 --aprontest`: builds 12 houses on one side of a bent lane, then
  moves the lane up to 2.6 m away. Of 196 spots between a front and its lane: 24 bare before, 0 now.
- **Pictures:** `docs/progress/v1.179/front-to-lane-before-after.jpg` (left before, right after).

## v1.178 · No stone fill inside a block (14 Dec 2026; carrying and markets plan, R6)
Adam: "remove [the] function that game fills inside of roads with stone ... so it just leaves it as normal ground".
- **What drew the slab:** three things, all switched off together by `PlotField.block_paved()`:
  the cobble rows over every enclosed square (`plots.yard_rows`, drawn in `_draw_yards`); the levelled
  courtyards with their court walls, which also stopped the hill being drawn there (`_courtyards`,
  `_draw_courts`); and the bare trodden-earth tint inside a block (`ground.json` `wear.block`).
- **What stays:** the stone base under each house; the cut and retaining wall behind a house whose back is dug
  into the hill (the house needs it for its windows), but its floor is now earth, not cobbles; the thin paving
  along a lane's edge (`_pave`, `_apron`; R7 is about those).
- **Number:** `data/plots.json` `fill.block_paving` false. **Off switch (the old look):** flag `--blockpaving`,
  or that number true.
- **Test:** `--play --freshstart --freshdays=30 --blocktest` closes a block of lanes beside the first town and
  counts, with the old rule and the new: old, 60 of 76 spots inside levelled, 1 courtyard; new, 0 and 0.
- **Pictures:** `docs/progress/v1.178/closed-block-before-after.jpg` (top: normal view, bottom: boxes view;
  left before, right after).

## v1.177 · Chapel and church reach further (14 Dec 2026; carrying and markets plan, R5)
Adam's numbers: a family walks further to a chapel (300, was 260) and to a church (400, was 300). The shrine
stays at 180.
- **Numbers:** `data/households.json` `needs.chapel.reach` 300, `needs.church.reach` 400. `TUNING.md` updated.
- **The two houses that said "too far"** (Porto Vecchio, v1.170: the plain home at the east end of the row by
  the chapel, and the house on the piazza's west edge beside the stalls). Cause: before v1.175 a house or a
  stall joined one lane only, and the paving joined nothing, so the stalls (on the west lane) and the chapel
  (on the east lane) were on two networks that never met. That was not a distance at all; v1.175 (R3) fixed it.
- **Test:** `tests/reach_test.gd` builds that layout on the level and with the east lane climbing 6 m and 12 m,
  and prints each house's effort with R3 off and on:

  | Lane climbs | East home to the stalls, before R3 | after R3 | West house to the chapel, before R3 | after R3 |
  |---|---|---|---|---|
  | 0 m | cut off | 56 | cut off | 65 |
  | 6 m | cut off | 84 | cut off | 96 |
  | 12 m | cut off | 110 | cut off | 126 |

  The limits are 220 (food stalls), 260 (market) and 300 (chapel, was 260). Both houses are well inside them
  after R3, at the old numbers as much as the new, so the new numbers were not what cured these two houses.

## v1.176 · No lane across the paving (14 Dec 2026; carrying and markets plan, R4)
Adam: refuse it, "because it's just not needed" (the piazza is open ground since v1.175).
- `PlotField._no_paving` (run on every route, after `_route_round`): the stretch of a path being drawn that lies
  over a piazza's paving, further in than `edge` metres, is added to the route's red stretches and the path is
  not kept; the game says "A lane cannot cross the piazza ...". A path may start or end at the edge.
- Lanes already there are never looked at, so a lane across a piazza in an old save is left alone. Scripted
  lanes (`plots.add_path`) are not checked either.
- **Numbers:** `data/plots.json` `lane.paving` (`on`, `edge` 1.0 m, `least` 1.0 m).
- **Off switch:** flag `--pavinglanes`, or `lane.paving.on` false.
- **Test:** `--play --freshstart --freshdays=N --pavingtest` (through the click path: across, refused with its
  reason; to the edge, kept; rule off, no red).

## Lime kiln model and its smoke (14 Dec 2026, branch `kit-limekiln`; merged in v1.197)
- **Model** `kit/props/buildings/lime_kiln.glb` (`tools/kit/props/buildings4.py`, manifest `data/kit_buildings4.json`),
  at the stand-in's size (3.0 x 3.0 m, 4.6 m to the chimney cap): battered round rubble drum with iron hoops, a low
  dome and a round chimney with soot at the top; a projecting front with an arched stoking mouth, a fire door leant
  beside it, a hearth, lumps of burnt lime; brushwood faggots, a ladder, a basket of stone and a shovel. 4,692 triangles.
- **Smoke** `scripts/kiln_smoke.gd`, numbers in `data/smoke.json`: toon-style particle puffs from the chimney (dark
  near the fire, paling as they climb, lit in steps by the sun, eaten away at the edge as they age, drifting with
  the wind), plus embers and a flickering warm light in the mouth. **Only on days the kiln burned lime**
  (`book.kiln_last`: kilns minus idle ones), updated each rent day. CPUParticles3D, so the browser draws it too.
- The kiln faces downhill (mouth on the low side) unless the player turned it; its pad is tucked under it in rubble
  stone (was a light grey 3.2 m slab). Switch **Kiln smoke** in Test tools; flags `--nosmoke`, `--kilnsmoke` (every kiln
  smokes, for pictures), `--smokecheck` (with `--freshstart`), `--camfront` (with `--camat`).

## Trees (v1.230)

Adam: "please put all in now". Five Blender trees (`tools/kit/props/TREES.md`), placed by `scripts/island_trees.gd` from
`data/trees.json`: olives on the olive terraces (in place of the stick-and-blob stand-ins), pines with some carobs and
cypresses in the marked woods, and single pines, cypresses, figs and carobs on the open slopes of every island. 221 trees.
Drawing only: no rule reads them. A tree that would stand on a lane, house, yard or placed building is left out, and comes
back if that is removed. Trees on an uncharted island are hidden. Button **Trees: on / off** beside Ground plants; flag
`--notrees` (brings the stand-in olives back). The lemon trees are still stand-ins.

## v1.231 · Draw plots: drawing a zone (16 Dec 2026; plot drawing plan, D1; the switch is off)
Adam: draw house plots by hand, as in Manor Lords, with as many points as he likes, feeling like the mockup
(`docs/mockups/plot-drawing/`).
- **How to try it:** Test tools, "Draw plots: off" so it says on. A new tool button **Plots** appears. Click points
  round a piece of ground; the tick (or Enter, or a click on the first point) finishes. At least three points.
- **Snapping** to lane edges, piazza edges (the piazza's plot line) and house corners, corners first, within 15 screen
  points (never under 1.1 m or over 3 m: the mockup's numbers, `data/plot_draw.json`). Two points on the same lane edge
  follow its curve. **X** switches snapping off and on, even mid-shape.
- **Pulling:** over a dot or a line the pointer is a hand; pulling a dot moves it, pulling a line adds a dot.
- **Right-click** takes back the last point (with one or none it puts the tool away; a right-drag still moves the
  camera). **Esc** drops the drawing. **Ctrl+Z / Ctrl+Y** undo and redo every step (also on the strip).
- **The tick** cuts the shape to the free ground for good: round lanes, piazzas, every plot and every placed building.
  Cut in two, it becomes two zones. No houses yet in this version (D2), only the outline and lightly tinted ground.
- **Round buttons** beside the shape while drawing: take back a point, drop the drawing, the big tick. They sit round
  the shape where they are furthest from its lines and the pointer, and hold still once the pointer comes near.
- **Lines** are drawn without a depth test, a set number of screen points wide, so they lie on the ground on slopes,
  never sink into a terrace and look the same at every zoom.
- **The switch:** Test tools "Draw plots", `"on"` in `data/plot_draw.json`, flag `--noplotdraw` (and `--plotdraw` to try
  it in a scripted run). Off = the game as v1.230. Scripted games and tests keep it off unless they pass `--plotdraw`.
- **Rules:** `scripts/plot_draw.gd` (class `PlotDraw`: zones, snapping, outlines, cutting, undo, the save); input and
  drawing in `plot_field.gd` ("plot drawing" section), buttons in `game_ui.gd`. Icons in `ui/plot_draw/`.
- **Also mended:** a game loaded on opening with an outpost's boat out stopped with a script error (`outpost_ends`).
- **Test:** `--play --pdload=<slot> --drawupto=D1 --drawtest=<folder>/` under xvfb (a saved scripted town: make it with
  `--play --freshstart --freshquiet --pdsave=<slot>`, headless). Real clicks: a bending road, five points along the bend,
  X off and on, a line pulled into a dot, a dot pulled, the tick button, Ctrl+Z and Ctrl+Y, right-click and Esc, a square
  half over a house. Pictures in `docs/progress/plot-drawing/`.

## v1.232 · Draw plots: houses in the zone (16 Dec 2026; plot drawing plan, D2; the switch is off)
- **The game's own planner fills a zone after the tick.** A zone is a limit handed to the planner before it plans:
  `Plots.zones`, checked in `_fits` (and for wedge houses, stretched backs and pocket fillers), so a row starts and ends
  inside it. Lanes that do not reach the zone are not planned at all. Every present rule holds (water line, steepness,
  sizes, shared walls, depth, piazzas, placed buildings, built and approved plots never moved); a corner of a house by the
  shore may still stand in the sea. Houses face the lane or piazza edge along the zone; at a corner the planner's own
  corner rules apply (both lanes' rows, wedge houses at sharp corners).
- **The planned houses are stored with their zone** (`PlotDraw.zones[...].houses`, ids `zone:<zone>:<n>`) and handed to
  the planner as fixed plots, as hand-changed plots are, so nothing else moves them and the paving between them is
  kept with them. Nothing is planned and hidden.
- **Shown** as plain filled plots with a thin edge and a white bar inside the front. No stripes, no middle line.
- **Nothing fits:** the hint says why in plain words (too steep, too far from water, no room).
- **Several zones** can be planned; a new one is cut round the planned houses of the others.
- **Faster:** a planning run whose back yards are not used (filling a zone, and the cheap re-plan with the switch on)
  skips `_yards()`, which took about half a second. With the switch off nothing changes.
- **Test:** as v1.231 with `--drawfrom=D2` (or the whole `--drawtest`). One whole side of a 90 m lane: Suggest plots
  gives 7 houses, the drawn zone the same 7 at the same spots, all inside. A bend (3 houses), a piazza edge (1) and a 44%
  slope (5): all inside their zones. Pictures `docs/progress/plot-drawing/D2-*.jpg`.
- **Tick time** (cloud, headless): 0.31 s for a five-point zone with three houses (0.5 to 0.7 s inside the picture runs).

## v1.233 · Draw plots: the buttons by a zone (16 Dec 2026; plot drawing plan, D3; the switch is off)
- **Round buttons beside a ticked zone** (never on it): the big **hammer** approves every planned house in every zone,
  the big **bin** takes every planned house away; **plus** and **minus** cut the longest run of the picked zone into one
  house more or fewer (Change plots' limits: 4.0 to 9.6 m wide), **rotate** makes its houses face the next side (every road
  first, then each lane side or piazza edge along it in turn; greyed out when there is only one).
- **On each planned house** a small hammer with a small bin under it. The bin gives the ground back as if no plot had been
  there: it can be drawn on again. The small buttons hide when a house is under 34 screen points wide (zoomed far out).
- **Locked:** once one house of a zone is approved or taken away on its own, the rest of that zone is fixed as it stands
  (plus, minus, rotate and pulling its dots are refused, and the hint says so).
- **Pulling a ticked zone's dots** cuts its ground again; every house stays exactly where it is unless more of it would
  lie outside the new outline than before; only the free ground left is planned afresh.
- **Clicking an older zone** (one of its houses, or the ground of a zone with no houses) picks it up again.
- **Undo and redo** cover every step, approvals too (Ctrl+Z after the hammer takes the approval back). Undo steps are not
  saved with the game (Claude's pick): after a load, undo goes back as far as the load.
- **Saved:** zones and their planned houses are saved and come back the same.
- **Test:** `--drawtest` (from D2 with `--drawfrom=D2`): two zones by real clicks: minus, plus, a corner pulled outwards,
  Ctrl+Z back to the start and Ctrl+Y again, a save and a load, the small hammer, the small bin, the locked zone's greyed
  plus, the big bin and Ctrl+Z, the big hammer, Ctrl+Z back to just after the load. Rotate is tested in D4's zone (the
  first zones face one lane side only). Pictures `docs/progress/plot-drawing/D3-*.jpg`.

## v1.234 · Draw plots: houses before the road (16 Dec 2026; plot drawing plan, D4; the switch is off)
- **A zone away from every road** faces one of its own sides: its outline's straight runs, longest first (rotate takes
  the next). The planner treats that side as a front line, as it does a piazza edge (`Plots._free_front`). The front is
  marked **yellow** until a road reaches it.
- **The hammer skips** a house until a lane's edge or a piazza edge is within 2.5 m of some part of its front
  (`reach_m` in `data/plot_draw.json`), and says how many it skipped and why. Nobody can be given a house they cannot
  walk to.
- **A new road bends round planned houses** (Adam, 16 Dec; it replaces the older rule that only approved and built
  houses count): their outlines join the shapes the router goes round (`_route_round`). DESIGN.md updated.
- **When a road arrives** the planned houses stay where they are; one whose back now faces the road turns its door to it
  (its outline is turned round, front to back). Its front turns white.
- **Test:** `--drawtest --drawfrom=D4`: a zone on open ground away from the roads (5 houses, all with no road), rotate
  (4 sides to face; the fronts change), the big hammer skips them all, a road drawn by clicks from the main road past
  the zone bends round them and runs over none, the big hammer approves the reached ones and families move in.
  Pictures `docs/progress/plot-drawing/D4-*.jpg`.

## v1.235 · Draw plots: on (16 Dec 2026; plot drawing plan, D5)
- **The switch is on** (`"on": true` in `data/plot_draw.json`): the plot button **Plots** is on the tool bar, Suggest plots
  is hidden, and no plots appear by themselves. Test tools, "Draw plots: on" turns it off (the game as v1.230);
  `--noplotdraw` does the same for a run. Scripted games and tests keep it off unless they pass `--plotdraw`.
- **Mended:** a click on a shape's first point now finishes it (since v1.231 it was taken as a grab of that dot).
- **Checked:** see PROGRESS.md (v1.235): rule tests with the switch off and on, the old Suggest plots and Change plots
  scripted tests with it off, the drawing test by real clicks, and the times in the three-town game (the tick about 0.3 s
  in the cloud).

## v1.236 · Lemon trees, date palms and oleanders (16 to 17 Dec 2026; plot drawing plan, T2)
- The three trees of T1 (`kit/props/trees_new/`) are placed the way the five are (`scripts/island_trees.gd`, numbers in
  `data/trees.json`, all Claude's picks): **lemons** on every lemon terrace (5 m apart; 41 on the islands), in place of the
  stick-and-blob stand-ins; **date palms** just outside each piazza's edge and by each fixed dock (3 and 2 tries; 8 in the
  three-town game), never within 1.2 m of a lane's edge, added once the town is there; **oleanders** on sunny,
  south-facing open slopes (34 tried for on Capraia; 70 on the islands). The five stand exactly where they did.
- **Drawn lighter:** the new trees change to their far leaves at 45 m (35 m in the browser; the five at 85 / 60 m).
  Godot's own reduced versions of their leaves were tried first (Adam's hint): they deleted the leaf cards and the trees
  went bare, so the leaves stay whole, as the five's (`new_draw` in `data/trees.json`).
- **Switch:** `"new_on": false` in `data/trees.json`, or `--nonewtrees`: the five only, as v1.230. Trees: off (Test tools)
  still hides all of them.
- **Not done:** lemons "in sheltered walled pockets near villages" and oleanders "along walls and lane edges" (only the
  terraces and open slopes); palms are placed once a game is opened or loaded, not when a new piazza is built later.

## v1.237 · Shade under the roof edges (17 Dec 2026; plot drawing plan, E1)
- **The old band** (the top 1.1 m darkened by up to 26%, plain grey, put on before brick and stone, by height only) is
  replaced, when the switch is on, by **two parts**: a narrow dark line close under the roof (0.22 m, strength 0.6) and a
  softer fade to 0.8 m (strength 0.28), multiplied by a warm dark brown (0.42, 0.29, 0.21). It goes on **last, once**, over
  plaster, brick, bare stone and stains alike (`shaders/plaster.gdshader`).
- **Gables:** the band follows the roof's slope. `kit_house.gd` (`roof_polygon`) now builds each gable in upright strips
  whose corners carry their distance below the roof in the vertex colour's alpha (metres / 16), which the shader reads;
  the strips cover exactly what the old fan of triangles did. Code-drawn houses (`house.gd`) keep the band by height only.
- **Numbers** in `data/kit.json` (`rules.roof_shade`), copied into three global shader values at start-up. **Switch:**
  Test tools, "Roof edge shade: on / off" (on); `--noroofshade`. Off = as before.
- **Pictures** (Cala del Ceppo test town, `test/cala-town`, browser renderer): `docs/progress/e1/E1-*.jpg`, off left, on right.

## v1.238 · Speed: quick fixes (17 Dec 2026; speed plan F1)
- **A function change** (the card's list and the function brush) no longer plans every plot again: planning never looks
  at functions. It plans again only if something the planner reads has changed since the last plan (lanes, stored plots,
  placed things, asked stretches, cottages, approvals), so the game plays exactly as before (30 scripted days compared,
  every byte of the save the same).
- **The approve brush**: with a family waiting, dragging it over plots rebuilt the town for every plot caught; now the
  plots are marked during the drag and the town is rebuilt once, when the mouse is let go (also when let go outside the
  window, or when the tool changes mid-drag). A single click still works at once.
- **The families' needs** were worked out twice every turn; now a second time only if somebody moved up (a test proves
  the answer is the same).
- **Finishing a road with fewer than two points** only clears the drawing (it rebuilt the whole town).
- **The test towns** (`test/cala-town`, `test/cala-look`, `test/cala-look-2`) have their own project name, "Borgo Test
  Town", so they no longer share (and write over) the real game's save folder.
- **`--speedtest=<slot>`** (with `--play`): loads that save and times an ordinary end of day (one normal step across rent
  day), a function change, approving a plot with and without a family waiting, the approve brush dragged over three
  plots, a one-point road, placing a building and finishing a road; prints a table with each one's biggest parts; turns
  autosave off and writes no save. On Adam's PC, from the Godot folder:
  `<godot> --headless --path godot -- --play --speedtest=1` (slot 1; `<godot>` as in `claude/pc-speed-test-brief.md`).

## v1.239 · Speed: draw only what changed (17 Dec 2026; speed plan F2)
- **Each drawing step decides for itself.** After a rebuild the uphill map (with its back yards, buried walls and doors),
  the yards, the yard life, the buildings and the ground (plants, worn earth, terrace walls, crags, trees) each keep a
  key of everything they were last drawn from and skip themselves when it is the same (`_f2_skip` in `plot_field.gd`).
  No single "did anything change?" test. The families' day and settling always run.
- **Keys:** the houses' shapes, floors, faces and (for the yard life and ground) their function, seed and look; the
  lanes and their heights; where each placed thing stands and how big (the buildings step: their whole state, the stalls'
  stock levels, the wells' looks, the towns' levels, which islands are charted, kiln smoke); the cut and dug maps; what is
  shown. When the uphill map is skipped, the doors and buried walls it writes on each house are put back by house.
  When the buildings are skipped, what they also do every day still runs (kiln smoke, pots, the reach view, the status).
- **Switch:** Test tools, "Draw only what changed: on" (data/play.json `redraw_skip`); `--noredrawskip` for a run.
- **`--redrawcheck`:** after every rebuild, every step is drawn again with nothing skipped, at once, and the two results
  (meshes, every child's place, the maps, the houses' doors) compared; any difference is printed.

## v1.240 · Speed: the families' day, faster (17 Dec 2026; speed plan F3)
- **Measured first** (`--f3time`, the two-town scripted game at day 100, one rebuild, cloud): getting the town's data
  2 ms, the first town's trades 55 ms, the second's 10 ms, the families' needs (`Households.step`) 37 ms, the rest 3 ms:
  about 110 ms a rebuild (an end of day has two rebuilds). Before the families' turn: clearing plots and the water line
  17 to 24 ms, settling 4 ms.
- **The lane graph is kept:** every town's trades and the needs built the whole walking graph of the lanes again each
  time (three times a rebuild with two towns). `Households.set_lanes` now keeps the last six graphs it built, by the
  lanes, piazzas and walking numbers they came from, and uses one again when they are the same (a graph is never changed
  once built). `Households.graph_keep = false` builds them every time, as before.
- **Not needed:** "one town a frame" (L in `claude/speed-review.md`): a day is well under half a second in the cloud now.

## v1.241 · Speed: a new road plans only its own island (17 Dec 2026; speed plan F4)
- **The easy half:** finishing or deleting a road plans the plots again only on the island the road is on. The plots
  the last plan gave every other island are handed to the planner as they were (with their added pieces), and their
  paving and back yards are kept exactly as they were. Built, approved, hand-made and drawn plots are stored plots, as
  always. `_generate_near` in `plot_field.gd`; `plan_isle` in `plots.gd` keeps piazza fronts on other islands out.
  Switch: `data/play.json` -> `plan_near` (on); flag `--noplannear`.
- **Placing a building** does not plan the plots again at all (it redraws only), so it needed nothing here.
- **Compared on 20 roads** (`--nearplantest=<slot>`, the three-town save on two islands, roads out from every lane end
  at nine angles): the houses come out the same as with the whole plan on all 20, and every other island is left
  exactly as it was before the road on all 20. The paving does not all match: the whole plan itself moves about nine
  pieces of paving on the *other* island by about 0.3 m every time a road is built (the near plan leaves them where they
  were), and about 18 pieces on the road's own island differ. Three tries did not make them match (kept paving doubled;
  the lane grid snapped to whole metres, taken back as it did not help; drawn-zone paving), so only the easy half is
  kept, as the plan says.
- **Gain (cloud, headless):** small. Planning plots on a road 865 ms with the whole plan, 746 ms with the near plan
  (three-town save); the 20-road average for the whole road action 2.74 s to 2.55 s. The planner still lays the lane
  map, the back yards and the house faces for every island; most of a road's time is outside planning (fish, town
  life, the families' day, the uphill map).

## v1.242 · Tiled roofs, built (switched off) (17 Dec 2026; roofs and shadows plan R1)
- **What:** the 3D tiled clay roof from the Cala mock-up (roof 2, "real 3D ridges") on every planner house with a clay
  roof: a round ridge for each column of tiles, painted rows, open tile ends at the gutter, round tiles along the top and
  down the hips, mortar under them. `scripts/roof_tiles.gd`, `shaders/roof_tiles.gdshader`, numbers in `data/roofs.json`.
- **Switched off** (as the plan says, until R2): Test tools "Tiled roofs", or start with `--tiledroofs`. Off = v1.241.
- **How it is built:** the roof's shape is unchanged (`KitHouse.roof_polygon`, `House._roof`); only the clay slopes and
  ridge tiles go to two new meshes per house: `RoofTilesFar` (flat, painted, built at once) and `RoofTilesNear` (the
  ridged one, built a few a frame, `per_frame_ms` 4; the flat one shows until it is ready). A palette change only sets the
  five colours (worked out from the palette's three roof colours; the default palette gives the mock-up's five).
- **Building time:** an L-shaped near roof 3.2 ms in the cloud (the mock-up: about 17 ms a house), so about 10 ms on
  Adam's PC, and never in the frame that approves a house.
- **Check:** `godot --headless --path godot --script tools/roof_check.gd` builds 28 roof shapes (square, long, L, corner,
  wedge, triangle, skew, pentagon; hipped, one gable, terrace; and the plain rectangles) and finds no hole and no stray tile.

## v1.243 · Tiled roofs on: near and far (17 Dec 2026; roofs and shadows plan R2)
- **What:** the ridged tiled roof close up, the flat painted roof (same colours and tile rows) from 90 m, swapped by
  Godot's visibility range with a 10 m margin, the way the trees swap their leaves. Both roofs cast their own shadow in
  their own range. The chimney, gable walls, eave boards and soffits stay in the house's ordinary roof mesh, built once.
  Godot's own reduced versions are not used for these roofs (they only exist for imported models).
- **Switched on.** Test tools "Tiled roofs" turns both off (every house is drawn again); flag `--notiledroofs`; data
  `data/roofs.json` `on`. `--roofswap=N` takes pictures with the swap at N metres.
- **Distance:** near and far were pictured at 50, 70 and 100 m (`docs/progress/roofs/r2-near-vs-far-50-70-100m.jpg`):
  at 50 m the ridges are clearly seen, at 70 m a little, at 100 m not at all; 90 m was chosen. A row of stills from 70 to
  110 m (`r2-flight-70-110m.jpg`) shows no pop.
- **Triangles drawn** (browser renderer, scripted town of 14 houses): town view 3.62 M (v1.241), 3.70 M (R1, near roof
  everywhere), 3.70 M (R2); whole island 1.04 M, 1.08 M, 1.04 M. Close up the same in all three (3.53 M).

## v1.244 · Tiled roofs on the other buildings (17 Dec 2026; roofs and shadows plan R3)
- **What else shows clay tiles, and how each is made:**
  - Planner houses (`KitHouse`): the new roof since v1.242/v1.243.
  - The hand-placed show houses (the tall red harbour houses and the others in `HOUSES`, drawn by `House.build`, some
    slightly bent by `crook.gd`): **now the new roof too**, near and far, its tiles bent with the house.
  - Blender models with a clay roof picture (material `BldCoppo`: store house, mule stables and the small stable, rustic
    church, chapel, cottages, osteria, trade post, cistern, building site props; `DockRoof`: the dockhouse): **colour
    only**, moved to the tiled roofs' average (`roofs.json` `models`; never a multiplier above 1). Claude's pick.
  - The spring hut (code-drawn, picture `roof_tiles_c.jpg`): colour only, the same way.
  - Slate roofs (`roof_slate`) are untouched and keep their flat slates and the terracotta ridge.
- **Look:** the models' roofs now sit in the same clay colour as the houses but stay flat pictures, so close up they look
  flatter than the houses beside them (`docs/progress/roofs/r3-town.jpg`, `r3-town_w.jpg`).
- Picture runs now build every waiting near roof before each picture.
- Switch: Test tools "Tiled roofs" (houses at once; the models' colour after the next start), `--notiledroofs`.

## v1.245 · No haze by day (17 Dec 2026; roofs and shadows plan A1)
- **What:** by day the haze is thinned to an eighth (`data/look.json` `a1.day_keep` 0.12), and the PC renderer's
  volumetric fog goes by day (`vol_keep` 0). It comes back as before at dusk and night. A trace is kept so the far islands
  and the sea's edge still read as far away. Only the haze changed (the grey shade light and the longer shadows belong
  to S1).
- **Switch:** Test tools "Haze: thin by day / as before"; flags `--nohaze` (this) and `--haze` (as before).
- **Pictures** (browser renderer, left as before, right new; rows 10:00, 13:00, 17:30):
  `docs/progress/cala-look-game/a1-town_c.jpg` (close), `a1-town_170.jpg` (170 m), `a1-town_isle.jpg` (whole island and
  the far islands). Colours are clearer; the horizon stays soft, with no hard edge.
- `scripts/look.gd` and `data/look.json` are new: they will hold G1, B1 and S1 too (G1 and B1 are already in the code,
  switched off until their own versions).

## v1.246 · Darker, grassier ground (17 Dec 2026; roofs and shadows plan G1)
- **What:** the painted ground colours in `shaders/field.gdshader` (grass, dry grass, earth, scrub, terrace soil and its
  green, cliff rock, sand, trodden ground, and slow light and dark patches) are now data (`data/look.json` `g1`, with the
  old values under `old`). The new ones are the Cala test's (`test/cala-look`), raised a little (1.3, 1.2, 0.9) because
  the game's violet shade light made the same numbers darker and bluer on screen than in the test. Everywhere, all islands.
  The piazza's floor (`ground.gdshader`) is not touched.
- **Dusk and night:** the ground eases halfway back to the old colours as the light goes (`dusk_keep` 0.5), so it does
  not go black. Lanes, plot outlines and map rings stay readable (pictures).
- **Switch:** Test tools "Ground: darker / as before"; flags `--newground` / `--oldground`.
- **Pictures** (left before, right after; rows 10:00, 13:00, 17:30, 20:10): `docs/progress/cala-look-game/g1-town_c.jpg`,
  `g1-town_170.jpg`, `g1-town_isle.jpg`.

## v1.247 · Bushes on the hillsides (17 Dec 2026; roofs and shadows plan B1)
- **What:** low, rounded Mediterranean scrub (lentisk and myrtle shapes: five to seven flattened lumps run together,
  darker inside, four shapes used again and again, turned and scaled) in loose patches on the open hillsides round each
  town, out to 240 m, thicker where steeper, none on rock, worked terraces, the shore, lanes, plots, piazzas or anything
  built: they go when something is built, as the ground plants do. **No more trees:** `trees.json` is unchanged.
- Numbers: `data/look.json` `b1` (0.3 tries a square metre, about one in five becomes a bush; drawn to 260 m on the PC,
  180 m in the browser; 0.6 as many in the browser). Far below the Cala test's numbers (which also raised the trees).
- **Switch:** Test tools "Hill bushes"; flags `--bushes` / `--nobushes`.
- **Cost (cloud, browser renderer):** about 2,060 bushes round the scripted town; triangles at 170 m 2.10 M to 2.28 M (+8%),
  close to the town 3.27 M to 3.43 M (+5%); frame time within the cloud's noise. Ground cover rebuild after a change:
  about +15 ms (cloud), so about +50 ms on Adam's PC.
- Picture: `docs/progress/cala-look-game/b1-bushes.jpg` (left off, right on; 170 m and a hillside view).

## v1.248 · Darker shade (17 Dec 2026; roofs and shadows plan S1)
- **What:** by day, on the old lighting (Adam's default, not the "full" PC lighting), the soft extra light that filled
  every shaded place is turned down: flat light times 0.74, the two fill lights times 0.55, the sun times 1.04, shadow
  edges a little sharper (blur 1.4 to 1.0). Night and lamps are untouched; the shade keeps its blue.
- **Shade, three steps** in Test tools: "as now", "darker" (default), "darkest" (0.62, 0.45, 1.06, 0.9). Flag
  `--shade=0/1/2`. Numbers in `data/look.json` `s1`.
- **Soft dark edges in corners** (SSAO's light affect 0.25, PC renderer only; the browser has no SSAO): its own switch,
  Test tools "Soft dark edges", flags `--edges` / `--noedges`. Cloud cost: frame time 4.04 to 4.16 s at the town view
  (+3%, software renderer; only Adam's PC can say).
- **Darkest parts** (PC renderer, 13:00, street level; the darkest 2% of the picture on a 0-255 scale): 43 as now, 37
  darker, 33 darkest. The test copy went 34 to 26 (his picture 23): ours starts lighter (violet flat light at 0.62 and the
  game's other lights), so "darker" is a smaller step there. In the high views the darkest parts are deep sea, so they
  hardly move (40, 38, 37).
- **Pictures** (PC renderer; left as now, right darker): `docs/progress/cala-look-game/s1-shade.jpg` (10:00 high, 13:00
  high from the other side, 13:00 street, 16:00 street); `s1-three-steps.jpg` (13:00 street: as now, darker, darkest).

## v1.249 · Fishing houses upgrade to a tartana (17 Dec 2026; Adam's correction)
- **What:** a fishing house's bigger boat at levels 3 and 4 is now a **tartana** (13.5 m fishing boat), not a leudo.
  Adam: "I meant they upgraded from a gozzo to a tartana fishing boat." Changed in `data/trades.json` (`fishing.fleet`:
  boats by families, crew, catch, the upgrade's berth and build, the words, the drop back to a gozzo, the boat shown
  off the shore, tuna "eaten by the tartana crews"), `scripts/trades.gd`, `scripts/plot_field.gd` (the boat drawn) and
  the F3 test. Numbers kept: 2 families crew it, 10 fish and 5 tuna a day.
- **What it changes:** the berth it needs is a tartana's (2 m of water, not 3.5 m), and the boatyard's tartana price
  (6 wood, less than a leudo's 10). The leudo stays the big trading boat on boat routes.
- **Tests:** the F3 test ends FAIL exactly as it already did at v1.241 (its upgrade steps are refused with no reason,
  before the boat comes into it): an older fault, noted for a later run. The berth test also failed the same way at v1.241.

## v1.250 · Clear sea at Cala (17 Dec 2026; roofs and shadows plan SEA1)
- **What:** at Cala del Ceppo only, the test copy's clear green-blue water, its net of light kept from higher up, and its
  slower fade into deep blue (`data/water.json` `sea1`, shader `sea1_*` in `shaders/water.gdshader`; full within 100 m
  of the cove, gone by 480 m, so there is no border in the open sea). And gentler shallows: the sea floor round Cala
  slopes out over about 60 m and is back to the old floor by about 90 m: half the test's 120 m and 180 m (Claude's pick).
- **Floor:** in the island's source file (`tools/island/capraia_source.json` -> `sea_floor` -> `shelf_spots`, worked out
  by `tools/island/sea_floor.py`), saved as `data/islands/capraia_sea1.bin` and `capraia_sea1_floor.bin`; the old files
  stay for `--nosea1`. **Land check:** all 45,433 land squares, terraces and distances to the coast are bit for bit the
  same; 9,671 sea squares changed.
- **Switches:** Test tools "Clear sea at Cala" (the water's look, any time); the floor is read at start: flags
  `--sea1` / `--nosea1`, data `water.json` `sea1.on`.
- **Harbour table** (from the middle of the Cala harbour, (75, 57); 0° east, 90° south; where the water first reaches each
  depth, before / after). A gozzo needs no depth, a tartana 2 m, a leudo (the biggest boat) 3.5 m; a breakwall may stand
  in at most 12 m:

| direction | 2 m (tartana) | 3.5 m (leudo) | 12 m (breakwall limit) |
|---|---|---|---|
| -10° | 17 / 20 m | 22 / 27 m | 29 / 42 m |
| 0° | 15 / 17 m | 20 / 24 m | 26 / 42 m |
| 10° | 14 / 14 m | 19 / 21 m | 22 / 42 m |
| 20° | 14 / 14 m | 18 / 19 m | 21 / 41 m |
| 30° to 70° | 12 to 15 m, the same | 17 to 18 m, the same | 21 to 22 / 37 to 41 m |
| 80° | 13 / 13 m | 20 / 20 m | 24 / 44 m |
| 90° | 14 / 14 m | 24 / 24 m | 28 / 52 m |
| 100° | 32 / 32 m | 32 / 32 m | 33 / 59 m |

  - A pier for a tartana is at most 3 m longer, for a leudo at most 7 m (only towards east and east-south-east); in most
    directions nothing changes. No deep berth is lost: the deep water still starts within 17 to 32 m. A breakwall can
    stand 13 to 26 m further out than before.
- **Harbours already built in a save:** berth depths are read from the floor every time, so a pier whose end is now
  shallower simply has fewer berths deep enough; a boat route that needs more depth stops and says why on its card
  ("does not reach deep enough water for a ..."), never silently and with no crash. Boats are drawn at the water's
  surface, and no berth lost more than about a metre of water, so no hull sits on the floor. The pier rule test passes
  with and without the new floor.
- **Pictures** (browser renderer; left before, right after; rows 10:00, 13:00, 17:30): `docs/progress/cala-look-game/
  sea1-tgt.jpg`, `sea1-m80.jpg`, `sea1-m170.jpg`, `sea1-close.jpg`. The hard line from turquoise to navy is gone close up
  and at 80 m; from 170 m the outer edge of the gentler shelf shows as a soft, faint curve in the deep water.
- **Cost:** two more texture reads a pixel near Cala (the far nets); not measured on a graphics card.

## v1.251 · Rocks in the sea at Cala (17 Dec 2026; roofs and shadows plan K1)
- **What:** rocks standing in the sea at Cala del Ceppo, made the same way as the test town's (`rock()` in
  `tools/look_test/asset3.py`), but as **eight small models** of 432 triangles each (`kit/props/rocks/sea_rock_1..8.glb`,
  `tools/kit/rocks/sea_rocks.py`), used again and again, turned and scaled (one MultiMesh per model; Godot makes their
  far versions itself). 47 rocks in about 24 loose groups, placed by the real sea floor after SEA1, 0.25 to 2.4 m of
  water, most sized to stand out of it, a channel of open water left from the cove to the open sea. **Only in the sea:**
  every rock has water all round its foot. At Cala they replace the code-made boulders; the rest of Capraia and the
  other islands keep theirs. Numbers: `data/sea_rocks.json` (more coves can be added as `spots`).
- **When something is built:** rocks stay; only those in the way go: through a pier's or dock's deck, where boats tie
  up (a pier's keep-off band), on a boat ramp, through a breakwall's top. Boats steer round the big ones (outlines
  given to `SeaLanes` with the piers', at least a lane square across). The checks that refuse a pier or wall for
  shutting a harbour in leave rocks out, and if rocks alone would shut a way out to sea, the nearest big rocks go.
- **Test** `--play --island --freshstart --freshquiet --k1test`: PASS. 47 rocks, none on ground at or above the water; a
  21 m pier through the biggest group: 7 cleared (all where boats tie up), 5 still within 10 m of it, none through the
  deck, none where boats tie up, none through the breakwall across it; a course that would run over a 5 m rock passes
  5.5 m from its middle with the rocks (60.0 to 61.7 m long); no way out to sea shut.
- **Triangles** (browser renderer, 10:00): close view 3.462 M to 3.474 M (+12,000), 80 m +6,600, 170 m +700.
- **Switch:** Test tools "Sea rocks at Cala" (the old boulders come back only after a restart); flags `--searocks` /
  `--nosearocks`. Picture: `docs/progress/cala-look-game/k1-rocks.jpg`.

## v1.252 · Boulders and weed under the sea at Cala (17 Dec 2026; roofs and shadows plan SEA2)
- **What:** the test's way, remade for SEA1's narrower shallows: a modelled piece of floor at Cala (boulders 1 to 4 m,
  smaller stones, pale gravel, weed patches) as two pictures from straight above, colour and height, shown by the solid
  water shader with its bending, fading, sun shading and net of light (the net now lies on the boulders: it is worked
  out after the boulder is found). `tools/sea/cala_floor.py` makes `kit/sea/cala_floor_c.png`, `_h.png` and
  `cala_floor.json`; numbers in `data/water.json` `sea2`.
- **Crisper than the test:** 7.5 cm a dot instead of 10 (2048 x 2048 over 153.6 m), steeper boulder sides, a tighter
  dark edge where a boulder meets the floor, brighter sunlit tops (bright 1.2, sun 0.9). Memory: about 16 MB for the
  colour picture (lossy in the download) and 4 MB for the height; the download grew by about 1.1 MB.
- **K1's rocks carry on below the water** in the height picture (`kit/sea/cala_rocks.json`, written by the game with
  `--dumprocks`), so there is no cut-off line at the surface. A rock cleared for something built leaves only a low mound
  at least 0.8 m under the water (`sea2_cut` in the shader).
- **Boats:** every boulder's top stays at least 0.8 m under the water (and so under every pier deck and breakwall top);
  only K1's rocks reach the surface, and boats already steer round them.
- It fades into the ordinary floor at the square's edges (14 m) and between 9 and 14 m of water. Cala only.
- **Switch:** Test tools "Sea floor at Cala"; flags `--sea2` / `--nosea2`. Cloud cost: +2% frame time at the target
  view, within noise elsewhere.
- **Pictures:** `docs/progress/cala-look-game/sea2-target-sea1-sea2.jpg` (target, SEA1, SEA1 with SEA2) and
  `sea2-views.jpg` (80 m, close, at a slant; left SEA1, right with SEA2).

## v1.253 · Bumps and damp on stone houses (17 Dec 2026; roofs and shadows plan W1)
- **What:** bare stone house walls (level 1) get the bump picture already in the files (`stone_wall_n.jpg`), roughness
  that varies, a damp darker foot, faint streaks under the sills, and a slightly different stone size and colour from
  house to house (from `test/cala-look-2`, copied by hand into `shaders/plaster.gdshader`). House walls only: steps,
  bases, retaining walls and terraces are as before.
- Works with E1's roof edge shade and S1's darker shade: no wall goes black (pictures at 13:00, sun and shade sides).
- **Switch:** Test tools "Stone walls: bumps"; flags `--stonebumps` / `--nostonebumps`; `data/look.json` `w1`.
- **Picture** (PC renderer, 13:00; left before, right after; the bottom row is a close crop):
  `docs/progress/cala-look-game/w1-stone.jpg`. Sparkle while the camera moves can only be judged on Adam's PC.

## v1.254 · A mix of wall stones (17 Dec 2026; roofs and shadows plan W2)
- **What:** each bare stone house takes one of three stones, always in its own island's colour (each picture is brought
  to the island stone's brightness and tinted by `Origins.tint` as before), and keeps it (chosen from the house's own
  height, base and colour, so it never changes): the present stone, also the country cottage's (half the houses),
  `wall_stone_c` (three in ten) and, in place of `rock_face_03` (too rough for a wall, the report said), the calmer
  **stone_wall_04** from Poly Haven (**CC0**; two in ten). `data/look.json` `w2`.
- **Switch:** Test tools "Stone walls: mix"; flags `--stonemix` / `--nostonemix`.
- **Picture:** `docs/progress/cala-look-game/w2-stone-mix.jpg` (PC renderer, 13:00; left before, right after). In the
  scripted town only two houses are bare stone, so the mix shows little; it still reads as one town.
- **Question for Adam:** which stones to keep: all three, or only the first two?

## v1.255 · New time: walking per real second (17 Dec 2026; roofs and shadows plan T1; switched off)
- **The switch for the whole T section:** Test tools "New time"; flags `--newtime` / `--nonewtime`; `data/time.json`
  `on`. **Off** (as published) = the game exactly as before.
- **What T1 does with it on:** a trip of E effort takes E ÷ speed real seconds at normal speed, whatever the hour
  (person 4, mule 4.3, cart 5 effort a second: the old ratios, about three times a real walk; Claude's pick). Game speed
  scales it as it scales the clock. The rules turn real seconds into clock hours through the day's own clock
  (`scripts/new_time.gd`: 16.5 s an hour by day, about 2 s by night), so live fish keeps its 5-minute steps.
- Loads on the map move at an even pace in real time (`live_view.gd`). The arrows' green, yellow and red are by effort,
  so they still match. A trip may now run into the next day: whoever is still out at sunrise stays out (a shopper does
  not set out twice); carriers and loads keep their times across the day's turn (the L6 fault stays mended).
- **Check:** `godot --headless --path godot --script tools/t1_check.gd`: PASS. With the new time on, 400 effort from a
  landing to a stall takes 100 real seconds at 10:00 (6.1 clock hours) and at 22:00 (14.0 clock hours); off, 10 clock
  minutes either way, as before.
- T2's code (sunrise meals, the larder of two, no trips at night) is in this build too, behind the same switch.

## v1.256 · New time: the day's rhythm and the larder (17 Dec 2026; plan T2; switched off)
With "New time" on (Test tools; `--newtime`), for fish:
- Fishing boats go out at dawn and **land 9:00 to 10:30**, spread over the fishing houses (`time.json` `landing`;
  live_fish.json's `out_h` was never used). Anchovy boats keep their night trip (they are not live yet).
- **No new trip of any kind starts after dusk** (coin.json `dusk_hour`) or before dawn; a trip under way finishes.
- **No meal hour:** at sunrise each family eats 1 crate from its larder, which holds 2 (this sunrise's and a spare). A
  shopper still walking home at sunrise counts as home. A family that ate its spare shows **"Eating the spare"** on its
  house card and a **yellow** mark over its house; a hungry one "Hungry: the larder is empty" and a **red** mark (one
  MultiMesh for all marks).
- **Who shops first:** an empty larder, then those on their spare, then the rest (replaces `others_from_h`).
- Fresh food left in a store house or on a stall spoils at the end of the sunrise after it landed (`fresh_days` 1).
- Also (T3's mend, in this build): a store house sends first to the stall that needs fish most.
- **Checks:** with the switch off, the L2 check passes; with it on, every crate is counted over 30 sunrises in all
  seven test towns (`tools/t_towns.gd -- --newtime`, table in PROGRESS.md).

## v1.257 · New time: fish at the new speed, tested and tuned (17 Dec 2026; plan T3; switched off)
- **Two mends to the rules** (only with the new time on): a store house sends first to the stall that needs fish most
  (with trips 30 times longer, serving the first stall in its list starved the others); and a family that still has a
  crate at home leaves the stall's crates to families whose larder is empty ("who shops first" made strict). Among
  equals, the family that ate the fewest different kinds lately goes first.
- **Speeds, load sizes, wait and landing hours: unchanged** (the start values worked once the two mends were in).
- Results in PROGRESS.md (v1.257): every sensible test town fully fed, the badly laid out town shows "eating the spare"
  before anyone goes hungry; the L6 game with the new time: 96 of 98 fed (the second town's fish is two crates short of
  its families; shellfish fed them with the old daily sum, and it is carried live only from T5).

## v1.258 · New time: a sunrise is a week (17 Dec 2026; plan T4; switched off)
With "New time" on:
- **The top bar** shows the month half and the clock, "early June 10:30", not a date: 4 sunrises a month, 2 to each
  half, starting in early April (Claude's pick). `time.json` `calendar`; `NewTime.month()` is where seasons could read
  the month later.
- **Words that mean a sunrise say week** in the game's panels and top bar (rent day becomes rent week, "for 2 days"
  becomes "for 2 weeks", daily becomes weekly; "today" and "midday" stay). Numbers stay as they are.
- **Keeping:** lemons keep 2 sunrises (they kept 7, which would now be 7 weeks; Claude's pick). Salted fish and wood
  never spoil, as before (`time.json` `keeps`).
- **Check:** `godot --headless --path godot --script tools/t4_check.gd`: PASS (day 9, after 8 sunrises, is early June).
  Pictures with the new time on: `docs/progress/time/t4-top-bar-and-house-card.jpg` (also showing T2's "Eating the
  spare" and the yellow marks) and `t4-top-bar-month.jpg`.

## v1.259 · New time: every food carried live (17 Dec 2026; plan T5; switched off)
With "New time" on:
- **Anchovies, tuna, shellfish, lemons, bread and salted fish** go through the same rules as fish, as crates
  (`time.json` `foods`). Each starts where the daily sum's carrying trips start it: the maker's house, at an hour of its
  own (`ready_at`: anchovies 6:30, bread 7:30, shellfish and tuna 9:00, lemons 9:30, salted fish 8:00; fish lands 9:00 to
  10:30). How much is made stays the daily sum; only its carrying is live. A food that has no carrying trip in a town
  (sold where it is made) stays on the daily sum there, so no family loses it.
- Crates carry their food (`[n, day, food]`); a store house sends each stall only the foods it sells; each food keeps as
  long as it keeps (lemons 2 sunrises; salted fish never spoils). Food taken by boat routes and the trade post now leaves
  the live store houses and stalls.
- **One plan for all foods:** the way from a home to a stall is found once and kept until the lanes change, shared by
  every food, and only to the nearest stall of each food (`ways_tried` 1).
- **Families fetch one crate a trip**, choosing the kind their variety needs most (T6), else the nearest; whoever has the
  least variety lately shops first among equals.
- **Drawing:** every carrier's block is one MultiMesh; a number badge only where a number shows (joined loads share one,
  at most 40); any live food can be shown on the map (F1 will let a right-click pick it).
- **Checks:** every crate of every food counted over 30 sunrises in the test towns and the scripted game; L6 10-day game
  (two towns): 96 of 97 fed. Times in PROGRESS.md.

## v1.260 · New time: food variety for levels 2 and up (17 Dec 2026; plan T6; switched off)
- With "New time" on, a level 2 family's "two kinds of food" means 2 different kinds eaten over its last 2 sunrises, and
  level 3 and up's "three kinds" 3 kinds over its last 3 (`plot_field.gd`, from the larder's short record of what was
  eaten, `LiveFish ... ate_log`, `time.json` `variety_keep` 3). Still 1 crate a sunrise at every level. At sunrise a
  family eats from its larder the kind its variety needs most.
- In this build too (F1's code, switched in with the next versions): a right-click on a food in the top bar's food panel.

## v1.261 · New time tested; left switched off (17 Dec 2026; plan T7)
- Everything run again; the new time **stays off** (the end of a sunrise is up to 13% slower than before in the speed
  test, one family goes short in the 30-day game, and no house reached level 5 with it). Table and reasons in
  PROGRESS.md (T7). Try it with Test tools "New time" or `--newtime`.
- The house card's larder lines with the new time on: "In the larder: 2 crates of food", "At sunrise it ate: lemons".
- DESIGN.md has a section on how the new time works.

## v1.262 · The end of a sunrise measured; night work behind a switch (17 Dec 2026; plan T8)
- **Measured** (README and PROGRESS.md T8): the families' day is still over 150 ms in the cloud (250 to 320 ms on the
  day-100 save, 472 ms on Adam's own day-905 save), so the plan's step was tried.
- **Tried: the night's work, one town a frame** (`time.json` `spread_night`, flags `--spreadnight` / `--nospreadnight`;
  **off**): during the night each town's trades are worked out ahead, one town a frame; at sunrise they are used only if
  everything they were made from is exactly the same, else worked out again. **30 sunrises play exactly the same** with
  it on and off (coin, stock, families, levels and every crate; `--spreadtest=speed`). But the night's own jobs move the
  stock before sunrise, so the work could be used at only 17 of 60 town-sunrises, and the longest frame fell only from
  840 to 792 ms (cloud). Left off: it costs night frames for little gain.

## v1.263 · Right-click a food to show it on the map (17 Dec 2026; plan F1)
- **What:** in the panel that drops down from Food on the top bar, each food's picture and number takes a right-click
  and shows that food on the map (`Track.toggle`); a second right-click turns it off. The tracked one is marked with a
  bar beside it, and the banner names it ("Showing lemons on the map"). A line in the panel says so: "Right-click a food
  to show it on the map (again to stop)." The panel stays open while the mouse is on it. Right-clicking the Food heading
  itself still shows fish (Claude's pick).
- **Moving loads:** with the new time on (every food live) the tracked food's loads move on the map; a food still on
  the daily sum shows what the game knows (who makes it, where it is kept and sold, how much), as before. No moving
  loads are made up.
- **Test:** `--play --freshstart --freshquiet --freshdays=30 --foodpicktest` under xvfb: PASS: the panel opens by moving
  the mouse onto Food; fish, shellfish and lemons each tracked by a right-click (marked, banner named) and off again.

**v1.319 · The breakwall** (stone and quay run, S4; 23 Dec 2026)
- A breakwall is no longer a grey box. Its harbour side is an upright wall of separate stones with caps, its top is flat paving,
  and its sea side and rounded outer end are piled boulders of mixed sizes that go on down under the water.
- The game works out which side is the harbour by itself: it looks from both sides and takes the more sheltered one.
- Stones and rocks near the water are darker and wet, with a little green weed. The foam forms round it as before.
- Placing, cost, calm water and where boats may go have not changed. No boulder reaches further out than boats already keep off.
- A wall is laid once and then copied: a redraw takes under 1 ms for it (70 ms when it is new or changed; cloud times).
- Drawn by `scripts/breakwall_stone.gd`; numbers in `data/breakwall_look.json`. Off with "New stonework" (`--oldstone`).
- Falls short: the boulders all share one rock picture, so close up they look related; the end of the paving is square under its
  rounded heap. Pictures: `docs/progress/stone-and-quay/S4-breakwall-before-left-after-right.jpg`.

**v1.320 · Open ground walking** (stone and quay run, W1; 23 Dec 2026)
- People cross a piazza in any direction by the shortest clear way. They go round the well, stalls, buildings and houses, with a
  little room to spare, in smooth lines. Before, they went by way of the middle and 16 places round the edge, straight through
  whatever stood there.
- They get on to the paving where a lane meets it level, or by its steps, or straight from a door beside it. **Nobody walks
  through a piazza's wall any more.** People coming up from the shore use the stone steps.
- Each house has its own place at the well and faces it. Sellers stand at their counters, not in them.
- When a stall is added or taken away the ways are found again. A stall or building may not shut in a door, the well, another stall or
  a lane: the game says so and refuses. If something is shut in anyway, people go the old way and the log names the place.
- What a trip counts is what is walked: the rules and the figures use the same ways.
- **Some walks count longer now**, because they used to cut through a wall. In the late test town 4 of 53 houses no longer reach
  the well (their walk went from about 125 to 141 or more; the limit is 140). No other need changed.
- Test (`tests/open_ground_test.gd`): a well, eight stalls and a building, 200 walks: none enters anything, none fails, the
  longest is 2% over the shortest clear way. Redraw and end-of-day times are the same within the noise.
- Rules in `scripts/open_ground.gd` and `households.gd`; numbers in `data/open_ground.json`. Off: "Open ground walking"
  (`--oldwalk`). Pictures: `docs/progress/stone-and-quay/W1-…jpg` (ways drawn in pink, old left, new right).

## v1.336 · Walks to the well mended, run finished (stone and quay run, Z1)
- **Fault mended (v1.320 to v1.335):** with open ground walking on, drawing a second lane on to a piazza could make a whole street's walk to the well about 17 m longer. The first lane lost its
  own low step down to the paving as soon as another lane led in. Now a lane beside the paving, no more than `low_join` (1 m) higher or lower, always keeps it (`data/open_ground.json`,
  `households.gd _join_far`). In the late save 1 of 53 houses loses its water with the switch on, where it was 4. New check in `tests/open_ground_test.gd`.
- **The scripted game** (`--play --freshstart`) got stuck on that fault. It passes again: 92 of 92 steps in 106 days; with `--oldwalk` 113 days, as v1.312. The scripted player now frees a
  family when a boat has waited more than three days for hands (`free_hands` in `data/fresh_start.json`).
- **Checks of the whole run:** rule tests, a late save in real frames against v1.312, a save and a load, and every switch off and on. Results, picks, open points and questions:
  `claude/handoff-2026-12-23-stone-and-quay-run.md`.
- **What falls short:** no step is drawn where such a lane is joined, so people step over a low wall there.

## v1.335 · The new man and woman (stone and quay run, P1)
- **Adam's new villagers are in the game**, in place of the plain ones: bodies, faces, cloth and moving skirts, with six colours of shirt, skirt, trousers and cap. The figures were not
  changed. Mules, carts and every trip stay as they were. `--oldpeople` brings the old ones back.
- **Checked:** by the well, behind a stall, on steps, on a sloping lane, and children (drawn as small adults) from 6, 20 and 60 m, beside the old ones.
- **Two savings, the models uncut:** a person nearer than `near_m` is drawn in full, but the light figure throws their shadow; and `near_m` went from 30 to 20 m (`data/movers.json`).
  At 20 m the full and the light figure cannot be told apart in the pictures.
- **Timing** (cloud machine, late save, busiest moment with 48 people out and 26 of them on one corner, old and new taking turns). Close to that corner: 1106 against 1033 ms a frame,
  7% more; it was 33% before the two savings. From 45 m and from 150 m: no difference. Placing everybody takes 1.2 against 0.7 ms.
- **What falls short:** children are small adults; the walking hands are empty; from 60 m the softer clothes are harder to spot than the old bright red ones.
- MakeHuman (CC0) is named in `CREDITS.md` and in the game's credits list.
- Pictures: `docs/progress/stone-and-quay/P1-*.jpg`.

## v1.334 · Cracked grey cliffs (stone and quay run, C2)
- **Steep ground is now broken rock**: blocks with flat faces, upright splits with deep shade in them, level ledges with dry grass and shrubs, and fallen stones at the foot. All four
  islands have it.
- **How:** the plan's two steps in one. A finer skin (a point every half metre) lies over the steep ground and is pushed out of it in blocks of two sizes, so no block looks stuck on.
  The skin and the ground beside it are painted with the same grey rock. The old streaked picture and the pale blocks are gone while the switch is on.
- **Drawing only.** The ground's heights and every rule are untouched. The rock sinks out of sight where a lane, house, yard or dug-out cellar is. Checked on the late save: of 157,000
  rock points above the ground, none is in a house or lane, one is 1.6 m from the mill, and four are on the very edge of a terrace.
- The skin is made beforehand by `godot/tools/bake_cliffs.gd` into `godot/kit/cliffs/` (5.7 MB). **Run it again if the ground of an island or `rock.shape` in `data/cliff_look.json` changes.**
- Same switch as the terraces: "New cliffs and terraces", or `--oldcliffs`.
- **Cost** (cloud machine, old and new taking turns; C1 and C2 together): wide view the same or a little faster, with half as many triangles, as the old blocks were heavy. Close to a rock
  face about 13% slower. Whole-town redraw the same within the noise.
- **What falls short:** close up (under 20 m) single flat triangles can be seen; the sheer west cliff falls in narrow upright strips like organ pipes; where rock meets the terraces there
  is a plain grey strip; in evening shade the rock is bluer and flatter than picture 18.
- Pictures: `docs/progress/stone-and-quay/C2-*.jpg`.

## v1.333 · Terraces that read as terraces (stone and quay run, C1)
- **Why the old walls and vines did not show from Adam's height** (looked at first, as the plan asks):
  1. walls and soil were the same warm brown, so a wall read as a bank of earth;
  2. the pale top stones, the one thing that marks a wall's edge, were not drawn beyond 120 m, and he looks from about 150 m;
  3. nothing darkened the foot of a wall, as the wall pieces throw no shadow;
  4. each vine row was one closed green skin 0.6 m wide with rows 1.25 m apart, so on a narrow strip it hid the soil and most of the wall behind.
- **Walls** are grey stone, paler than the soil, leaning a little to each island's own stone; every piece differs a little. **Tops are uneven** and are drawn as far as the walls are.
  A soft dark line lies at the foot. Where a wall stops at rock or open hill, it drops to 62% and ends in a few loose stones.
- **Vines** are single leafy plants on stakes, about 1 m apart with gaps, on dry soil with grass in patches. From far off they read as broken rows.
- **Steps** up the walls are laid of worn blocks like the lanes' stairs (S3).
- Which ground is terraced, and every rule, is unchanged. Switch "New cliffs and terraces" in Test tools; `--oldcliffs` starts without it. Numbers: `data/cliff_look.json`.
- **Cost** (cloud machine, old and new taking turns, so only the difference counts): wide view no slower; close to a terrace about 6% more, within the run-to-run noise.
  Whole-town redraw about the same.
- **What falls short of picture 18:** the hillside still falls in many low walls, not the picture's few bold ones; vines are rounder and brighter at midday than real ones; there is no
  long flight of steps climbing the whole hill; the shade at the foot is weak in evening light.
- Pictures: `docs/progress/stone-and-quay/C1-*.jpg`.

## v1.332 · The new lemon tree (stone and quay run, T1)
- **The lemon tree Adam approved on 22 December stands on every lemon terrace**, in place of the old one: whole round lemons, darker leaves and a more open crown that shows its limbs.
- The old lemon is gone: its nine files, and its part of the scripts that make the trees. The other trees, how many there are and where they stand are unchanged (41 lemon trees, as before).
- It has 3,178 triangles near and 512 far, about as many as the old one, so it costs no more. The model and its colours were not touched.
- **What falls short:** right up close a lemon has six flat sides. From 60 m its fruit hardly shows, as in the approved picture's far trees.
- Before and after at 22, 60 and 11 m: `docs/progress/stone-and-quay/T1-lemon-before-after.jpg`. Notes: `tools/kit/props/TREES.md`.

## v1.331 · The sea washes up the ramps (stone and quay run, R1)
- **A thin sheet of water slides up each boat ramp and drains back**, with a ragged line of foam at its front. It leaves dark, wet stone that dries over about nine seconds, so the last
  few waves' marks show.
- **It keeps the sea's time**: a wave starts up the ramp when a breaking line of the sea reaches the shore there. No two waves are the same size or shape. Calmer water gives smaller ones.
- **The ramp's own stones are lighter and warmer**, to go with the paving they join. Dark grey stone could not show wet. This also closes a gap left by W2 ("greyer stones").
- **What falls short:** the timbers on the ramp do not get wet, and a boat resting there does not part the water. The ramp is still the narrow kit piece, not picture 6's broad slabs.
- Visuals only; one flat sheet a ramp, so the cost is too small to measure. Numbers: `data/harbour.json` slipway.wash. `--norampwash` starts without it. A row of nine frames of a wave:
  `docs/progress/stone-and-quay/R1-one-wave-up-and-back.jpg`.

## v1.330 · Boats at the quay (stone and quay run, Q3)
- **Boats tie up at a quay.** Gozzi lie nose in, side by side. Tartane and leudi lie alongside. Each only where the water is deep enough, at the spacing piers use. Ropes go to the nearest
  bollard. The preview and the quay's panel say how many would find room.
- **A dockhouse may stand against a quay**, out over the water, as against a pier. It is the harbour's fixed point: goods come and go there.
- **A quay is a harbour by itself.** A town with no dock or pier uses its quay for routes, for boats to found towns and for outposts. Clicking it opens the dock's pages.
- **Catches come up on the quay** where the boat lies.
- **When a new big boat finds gozzi in all the deep berths, the gozzi choose again** after it. Before, it lay on a buoy. This holds at docks and piers too.
- **Two beached gozzi no longer get places whose ways out cross**: at Porto Vecchio two sailed through each other.
- **A fault fixed (since v1.323):** after loading a second game, people could for a moment be told their height by the closed game, which filled the log with errors. The older "slot" error at every
  load came from the same thing. Both are gone: the log of a load, a save and a load again now has none.
- **Checked:** `tests/quay_berth_test.gd` (new, 56 checks): a gozzo, a tartana and a leudo each berth where the depth allows and are refused where it does not. At Cala, with the old dock taken
  away and a dockhouse on a 48 m quay, three routes ran ten days; the fourth, a leudo's, was refused because Porto Vecchio has no water that deep. Every boat followed for a whole day: none
  crossed a quay, pier, breakwall, rock or land. The same after a save and a load.
- **What falls short:** boats out at sea still pass through each other now and then, about ten moments in a day over all boats. A tight inner corner of a quay takes few boats, as they need room to
  back out.
- Numbers in `data/quay.json` (berths) and `data/mooring.json`. Pictures: `docs/progress/stone-and-quay/Q3-*.jpg`.

## v1.329 · Walking on the quay (stone and quay run, Q2)
- **People and carriers cross a quay in any direction**, as they do a piazza, by the shortest clear way round what stands on it.
- **It joins what it touches.** A lane or piazza at its height is walked straight on to. A higher one gets a flight of steps, up to 3 m of it. A piazza's own stairs come down on to the
  quay. Piers and boat ramps that start from it are part of the way.
- **A lane close by that does not touch it gets a short stone way**, up to 7 m, as wide as there is room for. At Porto Vecchio it is a cobbled alley up between the osteria and the bell
  tower.
- **Things on it:** stone bollards along the water, some with a rope, and heaps of gear along the back: nets, rope coils, fish crates, lobster pots, a barrel. Always the same for the same
  quay, and never where they would block a way.
- **Checked:** one catch followed from its boat, over the quay, up the piazza steps to its store, then a family's fish from its stall to their house, feet on the ground all the way.
  `tests/quay_walk_test.gd` (new): 200 walks on a quay, none into anything, the worst 1.6% longer than the shortest. The same after a save and a load; taken away, the beach is as it was.
- **What falls short:** finding the way to a nearby lane takes about 0.17 of a second in the cloud, once, when something is built there. The gear is for looks only: nobody works at it.
- The numbers are in `data/quay.json` (walk, things). No boat lies on the paving itself. Pictures: `docs/progress/stone-and-quay/Q2-*.jpg`.

## v1.328 · The quay (stone and quay run, Q1)
- **New in Build, Harbour: Quay.** Click along the water's edge, corner by corner. Enter or a right-click builds it, Backspace takes a point back, Esc gives up. White shows the paving
  you would get, with its size and price; red means no, and the line says why.
- **You draw the sea edge, the game paves the rest:** back to the nearest lane, piazza, building or rising ground, 12 m at most. It goes round houses and approved plots.
- **How it looks:** one flat deck at the height of docks and piers, cobbles as on the lanes, the run's own stone for the face down to the sea bed, big cap stones along the edge and a wet
  band at the water. A low stone wall holds back higher ground behind. Waves and foam meet its face. No grass grows through it.
- **Piers and boat ramps can start from it.** A ramp's top runs straight into the paving. While something stands on it or starts from it, the quay cannot be taken away.
- **Price (Claude's pick):** 1 stone for every 10 m² and 3 coin for every 10 m². The test quay at Porto Vecchio is 256 m²: 26 stone and 77 coin. Half comes back.
- **Refused, in words:** cliffs, water over 5 m deep, too far inland, only water behind it, runs under 3 m, over 90 m in all, very sharp corners, and shutting a harbour's way to the sea.
- **Checked:** a quay with one bend at Porto Vecchio, joined to the piazza's steps, a ramp and a pier; the same to the centimetre after a save and a load; taken away again, the beach is
  as it was. `tests/quay_test.gd` is new (29 checks). A redraw with a quay standing took about 100 thousandths of a second in the cloud, as without one.
- **What falls short of picture 6:** the edge is straight runs, not a curve; no coils, crates or posts on it yet (Q2); the boat ramp is still the narrow one with greyer stones, not the
  broad one in the picture. **People do not use the quay as open ground yet (Q2), and boats do not tie up to it yet (Q3).**
- Off: Test tools "Quay", or `--noquay` (the tool goes away; quays already built stay). Pictures: `docs/progress/stone-and-quay/Q1-*.jpg`.

## v1.327 · One harbour master (stone and quay run, M1)
- **Every boat of a town now gets its place from one set of rules** (`scripts/harbour_master.gd`, numbers in `data/mooring.json`): fishing boats, idle boats, cargo boats,
  outpost boats and boats loading for a new town. The rules (how long the catch takes ashore) and the drawing both ask it, so they cannot disagree. No two places overlap.
- **Gozzi** lie side by side, bow in to a dock or pier, about 3 m apart, each with a line to the deck. **Tartane and leudi** lie alongside in the deeper part.
- **When a pier is full:** any other dock or pier of the town in reach, nearest to where the boat's catch goes first; then a row on an empty beach, clear of the waves; then rows of buoys in the
  calmest deep enough water, all swinging the same way. If something is built on the beach later, those boats move on by the same order.
- **Boats keep their place** until something is built or removed. A new boat never makes the others shuffle, and places are saved with the game.
- **Going out:** each boat has its own course round decks, walls, rocks and the other boats' places. Neighbours do not leave in the same minute, and cargo boats follow one another
  down the lane. Cargo boats furl their sails at a berth.
- **The Pier tool** says how many gozzi, or how many tartane, would fit where you are pointing.
- **Fish over ten days** (the late save, old and new): the same 97 families fed, 2 hungry, 1110 fish spoiled. The catch reaches the shop sooner at Cala (62 to 65 minutes, was 74 to 113)
  and a little later at Porto Vecchio (126 to 163, was 101 to 149), because more boats now lie on the beach, further from the piazza.
- **Checked:** `tests/mooring_test.gd` (new, 45 boats on two piers, a ramp, a beach and buoys), and one whole day followed for every boat in the late save. Speed in the cloud: a whole
  redraw 692 before, 710 after; the picture the same.
- **What falls short:** two pairs of Porto Vecchio gozzi still brush past each other for a moment at sea at dawn. A cargo boat clips the corner of a deck for one moment in the day at Cala.
  Where two piers stand close together a boat can be shut in and then stays at its berth all day. 
- Off: Test tools "New mooring", or `--oldmooring`. Pictures: `docs/progress/stone-and-quay/M1-*.jpg`.

## v1.326 · Weathered plaster
Stone and quay run, L2.
- **Chapel** (and the big church, both lighthouses and the small mule stable, more lightly): stains washed down from under the eaves, grime at
  the foot, faint patches, and small places where the plaster has gone and stone shows. `scripts/weathering.gd`,
  `shaders/weathered_plaster.gdshader`, numbers in `data/hill_look.json` `plaster`.
- **Houses:** missing plaster has a ragged edge, a thin shade under its upper lip and light on its lower one, a sandy undercoat left on the
  brick near the edge, and a narrow ring of paler plaster outside. How much is missing still follows wear, so the rich house stays clean.
  House colours and models are unchanged. `shaders/plaster_break.gdshaderinc`.
- Same switch as v1.325, "New hillside and plaster" (`--oldhill`). It works at once; nothing is built again.
- Cost: none that shows above the noise (cloud, taking turns: 789 old, 797 new close to three houses; 1265 old, 1240 new wide; ms a frame).
- The rustic church has only patches of limewash on bare stone, so it is left as it was.

## v1.325 · The hill: dry grass, spiky shrubs, half-buried stones
Stone and quay run, L1. Picture 8 is the target.
- **Real dry grass near the camera** (`scripts/hill_grass.gd`): clumps of blades laid in 8 m squares as the camera moves, all of them up to 32 m,
  fewer and lower out to 95 m, none beyond. The foot of each blade has the colour the ground has at that spot, so there is no line where the
  grass stops. None on lanes, trodden ground, piazzas, yards, terraces, rock or the beach. The same clump is always in the same place.
- **The ground further off** has a picture of dry grass from above (our own drawing, `tools/textures/hill_grass.py`), leans more to straw, and
  has patches of brown earth, where the drawn grass is thin too.
- **Low, spiky, grey-green shrubs** in place of the round green blobs, in the same places.
- **Half-buried pale stones** in loose drifts, never within 5 m of a placed building; grit and small stones along the trodden edges of lanes
  and stairs.
- **It follows the Picture setting:** full = all of it; smooth = 70% of the clumps and 90% of the distance; smoothest = 35% and 65%.
- Numbers in `data/hill_look.json`. New switch "New hillside and plaster" (`--oldhill`).
- Cost, in the cloud, old and new taking turns (not his PC's times): the wide view 1421 ms old, 1459 new a frame; 34 m from a grassy hill 1210
  old, 1270 new. Whole-town redraw the same within the noise.
- Falls short of picture 8: the grass is finer and more even than the shaggy clumps there, and from above 95 m only the painted ground shows.

## v1.324 · Level 1 houses: chimneys and roof edge
Stone and quay run, H3. Small.
- **Poor Level 1 houses** have a plain square brick chimney with an open top, a few timber ends under an open gable, and fewer plants (row
  `poor_level1` in `data/plants.json`). In a row of houses only the end one has an open gable, so the timbers show there only.
- **Prosperous houses:** the row of small blocks under the roof edge was checked; it shows. Nothing rebuilt. Roof tiles left alone.
- **Two old faults mended, on every house:** a slate roof's ridges and edges are slate grey, no longer bright orange, and its clay chimney top is
  the quieter clay of the other roofs; the two iron straps that floated above the cellar door's arch are on the door's leaves.
- The slate and door fixes have no switch. The rest goes with "Level 1 stone houses" (`--oldlevel1`).
- The door was mended in the file itself (`kit/base_door.glb`) and in the tool that makes it (`tools/kit/parts.py`).

## v1.323 · Level 1 houses: corners, surrounds and the foot
Stone and quay run, H2. Same houses, same sizes; the stone round the edges.
- **The flat grey band and the dark base are gone.** On a slope the wall's own stones carry on down into the ground, with no change of colour and no
  ledge at the floor line. Vents and cellar doors sit in the same stone.
- **Corner stones on every Level 1 house,** set in turn left and right: nearly the wall's colour on poor and getting by houses, clearly paler and
  worn on prosperous ones. They also cover the joint where one house in a row meets the next.
- **Surrounds, sills, cornices and string courses are worn stone** a little paler than the wall (`shaders/dressed_stone.gdshader`), not cream paint.
  Only prosperous houses have a string course.
- **The foot:** poor and prosperous walls run straight into the ground; getting by houses on level ground have a low foot of rough greyer
  stones with a little moss. Where more than 0.6 m of base shows, the foot is left out, as it would hang halfway up the wall (Claude's pick).
- **Grass and dirt** along the walls, thin and uneven, from the lane walls' set. None within 1.15 m of a door, on paving, or on a piazza.
- Shutters and doors keep their colours. Numbers in `data/level1_look.json`. Same switch as H1 ("Level 1 stone houses", `--oldlevel1`).
- Cost: a close view of a row at Cala del Ceppo has about 6% more drawing jobs (the corner stones); the wide view at most 3% more. Frame and redraw
  times old and new were within the noise in the cloud.
- Falls short of pictures 10 to 12: ours are sunnier (they follow picture 9, as asked), and the grass at the foot is thinner than in the pictures.

## v1.322 · Level 1 houses in honey stone
Stone and quay run, H1. The walls of the bare stone houses; windows, doors, plants and sizes are as they were.
- **Capraia's Level 1 houses are honey stone** instead of the dark volcanic colour. The house wall has a colour of its own in
  `data/level1_look.json` (`colour`), so piazzas, lanes, placed buildings, stone goods and the words in the game are unchanged. Palmaria,
  Giannutri and Gorgona keep their colours (a house takes the colour of the stone it was built of, as before).
- **Pale filled joints:** sandy mortar nearly level with the stones, with a thin shadow line. No dark gaps.
- **Two real walls, each with its own bumps,** made by `tools/textures/level1_walls.py` from two photos already in the project (both CC0,
  Poly Haven): one of field stones, one laid in courses. The cliff photo and the old shared bumps are no longer used on these houses. The other
  islands' houses get the new walls too, in their own colours (Claude's pick).
- Each stone has its own light and warmth, different on every house, so a row does not look copied. A house keeps its look.
- Larger stones in the lowest 0.75 m; small patches of old plaster, more on poorer houses; a darker, damper foot.
- **A building site's bare walls** are the wall the finished house will have.
- Switch "Level 1 stone houses" (`--oldlevel1`). No more triangles or drawing jobs; frame times old and new were within the noise in the cloud.
- Falls short of picture 9: colour and stones are close from the usual height, but the grey foot band, dark base and cream trims are still the old
  ones (H2), and there is no grass at the foot yet.

## v1.321 · Ramps that join
Stone and quay run, W2. A boat ramp near a piazza or a lane is now built as one piece with it.
- **How it looks:** from the ramp's top a cobbled way about 5 m wide runs back to the piazza's wall or the lane's edge, with side walls and caps
  in the same stone as the piazza. Where the two are at different heights it slopes a little and climbs the rest by steps. The piazza's caps (or the
  lane's wall) open where it comes in. The timber runners stay.
- **When:** the ramp's top must be within 7 m of the wall or lane. The plain landing is itself about 3 m deep, so that is Adam's "about 4 m"
  beyond it (Claude's pick; `within` in `data/harbour.json slipway.join`). Not if a house stands between, the turn would be too
  sharp, or the climb too steep. Otherwise the ramp keeps a plain cobbled landing with stone edges.
- **It follows changes:** it is worked out again when a piazza is enlarged or changes height, and when a lane, house or building is added or removed.
  If the piazza had a flight of steps down to the beach in the same place, the ramp's way takes its place.
- **People use it:** the way is a short lane to the walking rules. A fisher was followed from the boat up the steps and over the paving with a catch
  (in this save it goes to the store house, which supplies the stall).
- **While placing:** the ramp and its way are drawn in green, and the line of text says whether it joins a piazza, a lane or nothing.
- Follows the switches "New stonework" (`--oldstone`: the old landing) and "Open ground walking" (`--oldwalk`: not walked as a lane).
- Falls short of picture 6: the ramp is still the 3.2 m kit piece, not the broad one in the picture; its own sloping stones are the old greyer ones.
- Files: `scripts/ramp_join.gd` (rules only), `plot_field.gd` (`ramp_joins`, `_ramp_run`, `_lay_ramp`). Test: `tests/ramp_join_test.gd`.

## v1.318 · Lane stairs of separate stones (23 Dec 2026; stone and quay plan S3)
- Each step is a row of worn blocks with uneven lengths, front edges and tops, dark joints and its own colour stone by stone. The stripes (every
  third step darker) are gone. Steep stretches get more steps, none higher than 20 cm.
- On a bend each block is as deep as the step is at its place, so a curved flight fans out with no wedges or gaps.
- Capped stone sides where the ground falls away; where a flight lies in the ground, dirt, weeds and grass at its sides. Stone lip where a
  lane meets the first step.
- **Also fixed:** paving before plots with no house yet hung in the air beside a steep lane (left pictures). It is left out where it would hang
  more than 35 cm above the ground.
- Heights people walk at and the rule that carts keep off stairs are untouched. Numbers: `data/lane_look.json` `stairs`.
- Shown with a villager on a straight and a curved flight drawn at Cala for the picture (the test saves have only one short flight).
- Cost in the cloud with both flights added: everyday redraw 674 to 720 ms against 678 to 719 ms with the switch off.
- **Falls short of picture 8:** the blocks are crisper and lighter than the painted, more worn ones.

## v1.317 · Lanes in the same stonework (23 Dec 2026; stone and quay plan S2)
- **Walls and edges:** where the ground falls away beside a lane its side is now the piazza's wall of separate stones with flat caps; a paved
  lane on level ground has a row of flat edging stones; an earth lane has none. No white kerbs. The walls round yards cut into the hill too.
- **Round the corner:** rows are counted from the nearest piazza's height, so a lane's wall and the piazza's wall have their rows at the same
  heights and carry on into each other.
- **Paving:** worn cobbles with earth in the joints, in the piazza's colours; still rough at first and better as the houses rise. A lane is no
  longer painted across a levelled piazza (the sandy patch round the well).
- **Foot of walls:** a frayed strip of dirt, loose stones, leafy weeds and grass, at lane walls and piazza walls.
- **Piazza floor:** stones differ more from each other and keep it further off (from 70 to 240 m, was 22 to 85 m).
- New: `scripts/lane_stone.gd`, `data/lane_look.json`, `shaders/wall_foot.gdshader`. Each lane is kept until something about it changes.
- Cost in the cloud, taking turns with the old in one late game: everyday redraw 743 against 738 ms; everything laid afresh (on loading or by
  the switch) 1265 against 819 ms; wide view 1136 against 1155 ms a frame; near view 1051 against 1014 ms, 8% more triangles.
- **Falls short of pictures 3 and 6:** the grass at the wall's foot is thinner than painted. Lane stairs are still the old striped ones (S3).

## v1.316 · The piazza wall fits, and three faults (23 Dec 2026; stone and quay plan S1)
- **The wall:** a sheet of sandy mortar and earth now lies just behind the stone faces, so no hole reads as empty space. Stones are squarer,
  closer and flatter, vary more in length, are cut to fit under a sloping top, and small wedge stones fill the bigger holes. Thin dark joints kept.
- **Caps:** level and flat with a slight overhang. The gaps in the sloping caps beside the steps came from laying them out by their length
  seen from above, not along the slope.
- **Shadows:** stones within 45 m of the camera throw their own shadows. Past 110 m the separate stones stop and the sheet behind shows a
  picture of the same rows and colours (`shaders/wall_mortar.gdshader`).
- **White slabs, two causes fixed:** the pale outline of a plot waiting to be built stood up as a white sheet wherever it crossed a wall (the
  outline now lies on the ground in short pieces and stops at a step), and the boatyard's ramp was painted in light in place of paint. Slabs by a
  stall post were not seen again in two saves; if one is still there, a picture of it will find it.
- **Blue cobbles:** ramps, landings and the grey paving are turned to the town's warm stone (`fit.paving_warm`). Rocks keep off a boatyard's water.
- Numbers: `data/piazza_look.json` `fit`. Switch "New stonework" (`--oldstone`), names in `data/stone_run.json`.
- Cost in the cloud, old and new taking turns in one late game (three rounds): whole-town redraw 858 against 909 ms, wide view 1274 against
  1269 ms a frame, near view 1135 against 1173 ms. Rule tests for berths, routes, boatyard, dock house and ramps: 0 failed.
- **Falls short of picture 3:** the stones' colours run darker and greyer than the painting. Lanes and stairs beside it are still the old kind (S2, S3).

## v1.315 · Rocks along the coast from Cala to Porto Vecchio and on (23 Dec 2026; stone and quay plan F3)
- 72 more sea rocks, the same eight models as at Cala, from Cala del Ceppo past Porto Vecchio to the north point. `data/sea_rocks.json`:
  a spot may now be a stretch of coast (`box`) in place of a round place. Groups fall most at points of land and under high ground, few along
  a low shore, with bare patches between (`share`, `gap_size`). Porto Vecchio's cove and its way out to sea are left clear.
- They take the place of the small boulders there. Boats steer round the big ones, and rocks in the way of a pier, ramp or breakwall go.
- Checked: the K1 rock test passes with the new rocks; in a late save with three towns all 8 ways between docks and out to sea are open,
  with rocks and without. Script: `tests/qa/coast.gd` (`--ways` with a save). Picture: `docs/progress/stone-and-quay/F3-*.jpg`.

## v1.314 · The sea no longer looks woven (23 Dec 2026; stone and quay plan F2)
- **The fault:** the ripple picture (`ripple_n.png`) is nearly all straight rows, and v1.307 laid two copies of it across each other, both
  strong. Shown by switching parts off in turn: without the ripples no weave, without the crossing swell the weave was still there.
- **Now** (`scripts/stone_run.gd` switch "Sea: small waves", `--oldweave`): a new picture of short, uneven crests (`ripple_short_n.png`, made by
  `tools/sea/ripple_short.py`), the ground under it bent by slow noise, and two sizes that take turns from patch to patch, 14 degrees apart.
  Numbers: `data/water.json` `sea3` `ripples`, `warp`, `warp_size`, `patch`. One more texture read than before at each spot of sea.
- Tried and dropped: waves from many sides (a faint diamond), and rows bent hard (swirls like a fingerprint).
- Pictures: `docs/progress/stone-and-quay/F2-sea-old-left-new-right.jpg`. Test script: `tests/qa/sea.gd`.
- **Use v1.314, not v1.313:** v1.313 on its own does not start (one new file was left out of that commit).
- `data/stone_run.json` holds the switches of this whole run; each has a button in Test tools.

## v1.313 · No sea floor beside the boats (23 Dec 2026; stone and quay plan F1)
- **The fault:** the hole left in the sea for each boat was measured without the size the boat is drawn at, so the tartana (0.72 of its model)
  had the hole of the full-size one. For every boat the outline was also the widest point in a band, then widened again where a wave stood high.
- **Now** each kind of boat is cut into 16 level slices from its own hull skin, at the size it is drawn (`scripts/sea.gd` `hull_shape`,
  `data/water.json` `rolling.hulls`). The sea turns every spot into the boat's own tipped frame and is left out 1.5 cm inside the skin.
- **Check:** `--play --qa=res://tests/qa/hulls.gd --out=<dir>` hides the ground and paints the sky magenta, then counts magenta dots: 7 boats
  (gozzo, sailing gozzo, tartana, leudo; moored and under sail), in the bay and on the swell, from bow, side and above, 126 pictures.
  v1.312: holes beside every kind, up to 10,700 dots in one picture. v1.313: none over 6 dots. No water inside any boat in the pictures looked at.
- New: `--qa=<script>` runs a check or picture script kept in its own file (`godot/tests/qa/`); `--qasave=<slot>` loads a save first.
- Picture: `docs/progress/stone-and-quay/F1-hulls-old-left-new-right.jpg`.

## v1.312 · The old house pieces are back (22 Dec 2026)
- Adam found almost all of v1.311's new house pieces worse than the old ones. All of its files are as they were in v1.310: windows, shutters, doors,
  balconies, trims, pipes, washing, plants and outside steps, with their lists, scripts and shaders. The other v1.311 material is out of the repo.
- Kept: the props of v1.306 and the osteria pieces and four buildings of v1.308.
- **v1.311** (new house pieces) is only in the history: commit `94f42c4`. Do not bring it back unless Adam asks.

## v1.310 · Moving plot corners no longer crashes (22 Dec 2026)
- Adam's crash: `_kit_bases` (`plot_field.gd` 9502), no `floor_y`, after pulling a plot corner.
- **Cause:** `plots.generate()` emptied `houses`, `wedges` and `yard_rows` in place. `replan_plots()`, `_zd_plan_zone()` and `refresh()` (by parts)
  put those lists aside before planning and back after it, but held the same list, so they got the raw plan back: planned plots counted as
  houses, none with a floor height. A drawing step still waiting from the last change then stopped the game.
- **Fix:** `generate()` makes new lists; `_zd_plan_zone()` puts the town's houses and yards back.
- **Test:** `--play --freshstart --freshquiet --freshdays=12 --cornertest` under xvfb: a zone's corner pulled while 11 steps wait. Before: 15 houses
  became 20, none with a floor height, and the same error on the same line. After: 15 and 15, PASS. Plus, minus, rotate, undo, redo, bin and
  approve, each followed by a whole redraw, give the same plan, houses and paving line for line as v1.309; so does the 12-day fresh start.
- `--plotedittest` no longer runs (it stops at the "Change plots" tool, in v1.309 too). `--drawtest` was not finished: too slow in the cloud.

## v1.309 · Piazza stones no longer twinkle (22 Dec 2026)
- Adam: the piazza's steps and stones "twinkle a little or have tiny black dots" when the camera moves.
- **Cause:** `rock_face_03_c.jpg` and `_n.jpg` (the surface of every stone laid by `stone_wall.gd`: walls, caps, step blocks) were imported
  with `mipmaps/generate=false`, so from any distance the game picked single dots out of the full-size picture. Now `true`. Nothing else changed.
- **Checked:** a test wall (`StoneWall`, PC renderer in software, 77% scale with FSR and 2x MSAA as in the "smooth" picture setting), camera
  creeping sideways, old and new in one run. Dots that jump by more than 30 of 255 in a frame: 65,629 to 8,628 at 12 m; 16,742 to 4,132 at 30 m.
  What is left is mostly stone edges and the gaps between them. Not seen on Adam's PC, nor on a piazza in the game.
- **Same setting still off** in other pictures drawn in 3D, not touched: `cobble*`, `Paving_Earth/Flags/Marble`, `QuayStone`, `pebbles`, `brick`.
- Picture: `docs/progress/piazza-look/v1.309/`.

## v1.308 · New osteria pieces and four rebuilt buildings (22 Dec 2026)
- Adam approved these Opus 5.6 models. **Replaced under the same names:** the osteria, store house, trade post and mule stable, and the
  osteria's door, hanging signs, signboards, table, barrel table and extras.
- **New front pieces:** a vine pergola, a woodshed, strings of chilli, garlic and onion, and five more of Claude's choosing: a lemon
  tree in a pot, a climbing bougainvillea, a hand cart, a painted dresser and a bench with cushions.
- **Placing** (`data/shop_fronts.json`, `shop_fronts.gd`): two new ways. `against`: on the paving with its back to the wall (`w`, `d`, `ground_w`,
  `off`, `layers`). `over_door` with `legs`: the pergola; its posts need clear paving and a wall level with it, and it takes the awning's place.
  Fronts are picked afresh, so existing osterias look different from v1.307.
- **Faults put right:** the signboard ran through the door's arch (the "raise the sign" number was never used when drawing; now `up`); the
  house's pale foot band showed through an open door (the room picture now stands 0.10 m out); two packs with one material name and colour
  but different pictures shared the first one's picture (`prop_kit.gd` key).
- **Triangles, old to new:** osteria 12,745 to 22,195; trade post 11,614 to 19,489; store house 9,792 to 11,926; mule stable 14,707 to
  13,858; door set 7,304 to 1,604; signs 2,950 to 1,080; signboards 2,595 to 550; table 724 to 1,588; barrel table 676 to 2,030;
  extras 2,668 to 7,154. New: pergola 2,076, woodshed 4,800, strings 116, lemon 710, bougainvillea 540, cart 3,318, dresser 3,010, bench 956.
- Pictures are shared files in `kit/props/buildings/tex/` (18 new, about 9 MB), imported in the graphics card's own packed form.
- **Checks:** a 110-day fresh start: PASS. `--ostest` on that town: 30 fronts, 0 faults, 28 looks, PASS (on one house: only one there faces a
  piazza); after a load: PASS. `tools/os_check.gd`: none without a door or sign. `tools/front_show.gd` draws nine fronts and the four buildings.
- **Not checked:** speed on the GTX 1050 Ti, and the PC renderer. The pergola and furniture were seen on test walls, not yet on a real piazza.
- **Do not re-run** the old scripts for these. The new ones are in `tools/kit/opus56/` (working copies; paths point at the cloud folder).
- `--osteria=N` lays piazzettas if too few houses face paving; `--loadtest` stays open when `--shots` is given.
- Pictures: `docs/progress/osteria-v1.308/`.

## v1.306 · Ten new goods and harbour models (22 Dec 2026)
- Adam approved these ten Opus 5.6 models. They replace the old ones under the same names, versions and nodes: sack pile,
  barrel, crate, lemon basket, amphora, stone bollard, net heap, rope coil, stone bench, bread display.
- Picture textures, kept through `textured_slots` in `kit_props.json`, `kit_goods.json` and `kit_market.json`. No script change
  but the version label.
- Triangles, old to new (fullest version): sack pile 6,288 to 11,544; barrel 5,212 to 1,102; crate 576 to 728; lemon basket 5,268
  to 2,646; amphora 748 to 912; bollard 938 to 1,426; net heap 1,640 to 2,728; rope coil 1,676 to 1,732; bench 276 to 476;
  bread 4,812 to 3,872.
- **`index.pck` went from 97.1 to 102.8 MB; the limit is 104.9.** Room must be made before the next textured pack goes in.
- Checked: pictures in the test scene; an 8-day fresh start gives the same results line for line as v1.305 (8 days is too short to
  reach its goals, so it prints FAIL in both). Speed was not timed.
- The barrel group, crate stack and amphora group are still the old plain kind, so they look different beside the new ones.
- **Do not re-run** the old scripts for these ten. The new ones are in `tools/kit/props/textured_goods/`.
- Pictures: `docs/progress/new-props/`.

## v1.307 · New foam and open sea (22 Dec 2026; sea round one, PC only)
- Looks only (Adam): no depth, island shape, shore map, landing or pier rule is changed. Numbers: `data/water.json` `sea3`; shader `sea3_*`.
- **Foam that ages:** `textures/foam_age.png` (`tools/sea/foam_age.py`) holds how long each dot of foam lasts, so a rising threshold wears it
  from thick white through lace to nothing. Used by the shore's wash, the wash round things in the water, and a few whitecaps.
- **Foam round rocks, pier legs and breakwalls:** `scripts/sea_wash.gd` makes a half-metre map of how far each spot is from them. It looks
  every 20 frames whether anything was built, and makes the map again only then.
- **Open sea:** a softer blue, crests that bend (`rolling.bend`; the same sums in `sea.gd` and the shader, so boats still ride the drawn sea),
  waves from more directions (preset `mixed`; `--sea=middle` is the old one), small waves seen as light and dark, wind patches, sun glitter
  (none at night). The old dashed stripes were `crest_glint`, now off.
- **Turquoise to blue:** the colour follows a smoothed copy of the depth (`_spread` 14 m). True depths are untouched, so some water looks a
  little shallower than it is; the Pier tool's depth shading still shows the truth.
- **Cala:** 20 rocks (was 47), none within 34 m of the landing beach (`sea_rocks.json` `clear`); 766 boulders on the floor picture (`cala_floor.py`).
- **Old fault mended:** Cala's clear water and sea floor (SEA1, SEA2) came on only once a pier had cleared a rock. They now come on at start.
- **Switch:** Test tools "Sea: new foam and open sea", flag `--nosea3`. It does not bring back the old wave directions or Cala's old rocks.
- **Speed:** cloud only (no graphics card), old and new in turns, three rounds: about 7% slower over the town and shore, 2% over open sea.
  Not timed on Adam's GTX 1050 Ti.
- Checked: 16 sea, boat, pier and island rule tests pass; `sea_sets_test` fails 2 of 4 as before; `--k1test` passes. Pictures: `docs/progress/sea-round-1/`.

## v1.305 · New sack, fish crate and stone trough (22 Dec 2026)
- Adam chose the Opus 5.6 versions after comparing them with Opus 5.5's and Fable 5.2's. They replace the old models under
  the same names, so everywhere that shows a sack, a fish crate or a trough (carriers, boats, houses, stalls) has the new one.
- They carry picture textures. Their material names are in `textured_slots` in `data/kit_props.json`, which `PropKit` now
  reads, so the game keeps their own colours and shine instead of repainting them.
- Triangles, old to new: sack 524 to 2,535; crate full 1,681 to 4,930, empty 372 to 432; trough 348 to 982. Godot makes the
  far versions itself. `index.pck` went from 94.8 to 97.1 MB (limit 104.9). Speed with many carriers was not timed.
- The sack pile, and the sacks built into other models, are still the old plain kind.
- **Do not re-run** `resources.py` (sack), `harbour.py` (fish_crate) or `street.py` (trough) for these three: they would
  write the old models back.
- Pictures: `docs/progress/new-props/`.

## v1.304 · Real carrying, finished: fish only, mules on a leg, a card for each carrier (RC2 to RC6)
Mended, in what v1.298 to v1.303 had wrong:
- **Fish only.** Real carrying had switched every food to live crates; Adam asked for fish only. Now fish alone is live
  (`real_carry.json` live_foods); lemons, shellfish, bread, anchovies, tuna and salted fish are on the daily sum as in
  v1.297, and a family fed by them is not called hungry.
- **One trip, one figure.** The movers also acted out the daily sum's fish runs from the store house: a second copy, and
  the mules Adam saw with no number. They no longer carry fish. The live carriers are now the game's own walking people,
  mules and carts, not plain blocks; the walk back empty-handed is seen.
- **One rule for who goes, on every leg** (`LiveFish._who`): family, porters, mules, carts. It had covered the boat only.
- **Everyone is home at night:** water, sellers and store runs had hours for the old dusk. At 02:00 nobody is out; the
  last of the other trips is home at 20:11.
New:
- **RC4, a mule on a leg:** a mule locked to a fishing house carries the catch (the family does not); one locked to a
  store house carries its runs to the stalls; otherwise the family and the porters. Never from a stall to a home. A
  store house sends fish to every stall in reach that its card leaves on, also when it is only the player's choice. The
  dockhouse counts as a drop-off. A town's carts take a store leg where the lane has no steps, by the same rule.
- **RC5:** click a carrier (or its number) for a small card that walks with it ("The fishing family's mule. Carrying 5 of
  12 (fish). From: the boat. To: the store house"); one hidden behind a house is not clicked through the house.
  Right-click the bar's food picture, or Map layers "All food": every food at once, one number a place; the fish picture
  still means fish. Production has "All food": the foods' supply added up against the families that want food (counted
  once, not once a food). The fish left at a landing has its number, and so have the acted-out runs of other goods.
- **RC3:** the rules run only when something happens, at that moment (`_advance_events`), not every five game minutes.
- **RC6, balance:** families arrive on a clock of real seconds, so the 12 minute day brought 3.4 times as many a
  sunrise. After the first four, the wait is now longer by the same 3.4 (`arrivals.by_day`).
- **From an independent review before publishing:** free carriers leave together (the second used to stand idle until the first
  arrived); a mule given or a stall switched on a card counts at once, not at the next sunrise; the switch in mid-game keeps
  the hour; "Night: looks only" no longer starts the day at midnight, and now holds for everyone, not only the fish carriers;
  dock and trading-post runs show numbers and can be clicked too; x10 is offered only with Real carrying on.
**Checks** (all with Real carrying on unless said):

| what | result |
|---|---|
| fresh start | **PASS**, 92 of 92 steps in 113 days (it failed in v1.298 to v1.303); off: PASS, the same milestones and coin as before |
| three test towns, 30 sunrises (`tools/t_towns.gd`) | small 600 of 600, big 1800 of 1800, hilly 900 of 900 fed, nothing spoiled; the badly laid out town 260 of 750 (the old rules hid it: 750) |
| three-town game, 30 sunrises (`--l6test=three`) | 97 of 99 families fed (daily sum 99), 0 spoiled, every fish counted; the two are last in line where the catch just equals the need |
| first fish at a stall (`--rc4test`) | by the store house 13:23, with mules 12:59; straight to the stall 10:35, with mules 10:19 |
| end of a sunrise, same save, in turns | on **344 and 396 ms**, off 416 and 427 (v1.302: on 412, off 308; the machine was busier this time) |
| the card and its choices (`--rc4card`), the map and graph by real clicks (`--rc5test`, `--rc5graph`) | PASS |
| one landing and 02:00 (`--rc3shots`) | PASS |
| the faults an independent review found, played again (`tools/rc_review_check.gd`) | PASS |
| the project's rule tests | all pass but `sea_sets_test`, which fails the same way at v1.297 |

Pictures: `docs/progress/rc/`.

## v1.303 · A x10 speed step, and stone takes 2 spaces in boats (22 Dec 2026; RC1 and RC2, finished)
- **Speed "fastest" (x10)**: the "Families arrive" button now steps slow (x1), fast (x4), fastest (x10), paused
  (`play.json` arrivals.speeds, `growth.json` speeds and speed_order). Timed first (`--pdload=late --speedsteps`, the
  cloud with no drawing, 40 real s at each): x1 6.9 ms a frame on average, longest 21 ms; x4 6.9 and 19; **x10 7.0 and
  23**, none over 100 ms, 0.56 game days in 40 s. So it was kept. Your PC draws much more slowly than it thinks; if x10
  stutters, tell me.
- **Stone takes 2 spaces in every boat** (with Real carrying on): routes, founding voyages and outposts. A gozzo
  carries 12 stone or 24 of anything else; tartana 36 or 72; leudo 72 or 144. The route panel's "up to N a trip"
  and the land-or-sea comparison use the same room. Check: `tools/rc2_check.gd`; off = 8 stone a gozzo, as v1.297.

## v1.302 · Real carrying 5: map marks (21 Dec 2026; RC5)
- With Real carrying on: **no white 0** on the map (a place with nothing shows no mark); **a red 0 stays**.
- **Tracking stops at the point of sale:** a shopper carrying food home has no number, and there are no marks for
  food in larders (the house card still tells the larder).
- Every carrier holding fish has its number while fish is shown (mules included: their loads are the live loads now).
- Picture: `docs/progress/rc/rc5-off-left-on-right-fish-shown.jpg`.
- **Not done:** clicking a carrier for its card ("carrying 1 of 1"); right-clicking the generic food icon to show all
  food; the all-food line in the production graphs. Whether mules now show their number was not seen in a picture
  (no mule run in the scripted town at that hour).

## v1.301 · Real carrying 4: "Deliver to" on fishing houses (21 Dec 2026; RC4)
- A fishing house's card has **"Deliver to: ... ›"**: click through its town's store houses and fish stalls, nearest
  first, then back to "the nearest (as the town chooses)". The live plan sends that family's catch there. Kept in the
  saved game (with live fish). Written for any trade's drop-off (`deliver_key`, `deliver_options`); only fish uses it.
- **Check** (`--rc4test=store|stall`, the scripted town): every fishing house to a store house: first fish at a stall
  at **13:32**; straight to the stall: **10:41**.
- **Not done:** a mule given to a leg (boat to drop-off, store house to stall), the store house's choice of stalls
  (the town's own links are kept), carts on a leg, and the dockhouse as a drop-off. So only two of the plan's four
  ways could be timed.

## v1.300 · Real carrying 3: the figure you see is the rule (21 Dec 2026; RC3)
- With Real carrying on, every fish carrier the rules send is drawn, whether or not fish is shown on the map (one
  MultiMesh of blocks, cheap far off); its number shows while fish is shown. Fish leaves the landing when the carrier
  picks it up and reaches the store house only when the carrier arrives, at RC1's one speed.
- A child is a smaller block 0.9 m behind its adult (`data/live_view.json` blocks.child, child_behind_m).
- The rule for who goes runs inside LiveFish's fixed steps; ways along the lanes are found once and kept.
- **Check** (`--rc3shots=<dir>`, the scripted town, 6 real seconds a step): the catch lands at 09:52; the fisher (3) and
  child (1) leave; the store house holds 0 until they arrive at 12:00, then 1, 5, 9 as each town carrier comes in; at
  02:00 nobody is on a lane: **PASS**. Numbers in `docs/progress/rc/rc3-landing-numbers.txt`, pictures beside them.
- **Not done:** the walk back with empty hands is not drawn (the carrier is busy but unseen until it sets out again);
  the fish waiting at a landing shows no number of its own.

## v1.299 · Real carrying 2: loads, and who carries (21 Dec 2026; RC2)
- **Loads** (`data/real_carry.json` loads): a child 1, an adult 3, a mule 12, a cart 36. Stone takes 2 spaces, so an
  adult carries 1 stone and a child none.
- **Boats:** one table (`boats`) for routes, founding voyages and outposts alike: gozzo 24, tartana 72, leudo 144.
- **Who carries the catch:** the fisher (3) and one child (1) (Claude's pick: the other child helps with the shopping).
  *The free carrier who would leave fullest goes first; one leaves part full only when nothing more is coming and no
  lighter carrier could take the rest full.* Nobody starts after dusk.
- **Check** (`tools/rc2_check.gd`): two families landing 10 fish: 3, 1, 3, 1 at 09:00, then each child 1 at 10:18;
  one family: 3+1, 3+1, then the child twice. Every boat type holds the same on all three kinds of trip.
- **Not done:** stone taking 2 spaces in boats (the boats count units, not goods, in three places; left for later).
  The free adult stays free, as the plan says.

## v1.298 · Real carrying 1: one walking speed and a 12 minute day (21 Dec 2026; real carrying plan, RC1)
- **New switch for the whole run:** Test tools "Real carrying" (on by default), `--norealcarry`. Off = v1.297.
  Numbers in `data/real_carry.json`; `scripts/real_carry.gd` writes them into the clock (`coin.json` day), New time
  (switched on with it) and the drawn people (`movers.json`), so they cannot disagree.
- **One speed:** 1.4 m a real second at x1 for everyone, day and night (mules 2.1, carts 2.45: Claude's pick, the old
  ratio). Measured (`--rc1table`): 60 m takes 42.9 s by the rules and 42.9 s drawn; 150 m 107.1 s both; 300 m 214.3 s.
- **A 12 minute day:** daylight 06:00 to 18:00 in 540 s (45 s an hour), night in 180 s (15 s an hour). Claude's pick;
  the other way would be even hours with dawn 04:30 and dusk 22:30.
- **Seasons:** a sunrise is a week, four make a season; the top bar says e.g. "Autumn, week 1".
- **Night:** no new trip after dusk (New time already did this); Test tools "Night: looks only" (off) lets work go on.
  Anchovy boats leave halfway through the night (0.875 of the day). Fish spoils at 22:00 the day after landing (one
  check a day per place). Shoppers already set out from dawn for whatever fish the stall holds.
- **Speeds:** the present steps are kept (x1, x4); no x10 step was added (not timed yet).
- **Checks:** walk table above; noon, 19:00 and 02:00 pictures (`docs/progress/rc/`); a real late save played in real
  frames: no new building works, a new house in stages. **The fresh start FAILS with it on** (81 of 92 steps in its 127
  days: no route, dockhouse, over-water building or salted fish shipped); it passes with it off. To tune at RC6.

## v1.297 · Piazza look, checked and a cheaper floor (20 Dec 2026; piazza look plan, chunk PL6)
- **Checks:** the full rule tests (78 of 80 files pass; the two that fail, `fleet_test.gd` and `sea_sets_test.gd`,
  are about boats' catch names and wave sets, which this plan never touched), the redraw check, a late save played in
  real frames with the new and the old piazza taking turns, frame time in the 30 m and 170 m views, and the size of
  the game file. Numbers in `claude/handoff-2026-12-20-piazza-look-run.md`.
- **A cheaper floor:** timed first, the new floor cost about 11% of a frame in the 30 m view on the cloud's software
  renderer (nothing above the noise at 170 m). The picture that says where stones and joints are is now read with
  plain filtering: a frame of nothing but floor went from about 98 to 78 ms there, taking turns, with no change to be
  seen, and the 30 m view's extra cost fell from 11% to 4% (measured again in the game; 4% at 170 m too, at the edge
  of the noise). A second idea (reading only the laying that shows) was measured slower and was not kept.
- The piazza look's switches (`--oldpiazza`, `--floor=`, `--wallstyle=`, `--nopiazzawear`) may now ride along with
  `--playtimes` without changing how that test draws.
- `tools/paving_show.gd --time` prints how long a frame of floor takes.
- The handoff, with seven questions for Adam as tick boxes: `claude/handoff-2026-12-20-piazza-look-run.md`.

## v1.296 · The new piazza stone, checked everywhere (20 Dec 2026; piazza look plan, chunk PL5)
- **Checked, with pictures in `docs/progress/piazza-look/pl5/`:** a piazzetta on flat ground and one on a slope; a piazza
  lying on the ground with levelling off (PL4's pictures); a piazza after enlarging (9.5 m to 11.5 m: walls, kerb, floor
  and edge all redrawn at the new size); and a second town, on Giannutri, whose stone is pale where Capraia's is dark.
- **Mended: the floor now takes a share of its island's stone,** as the walls do (`piazza_look.json` `floors`
  `town_mix`, three parts in ten, at the floor's own lightness). Before, the floor was the same sand colour on every island.
- **Mended: the well's own apron** (the ring of paving that is part of the well model) could pick up the edge wear of
  v1.295 by mistake. It now never does.
- **Stonework that now looks plain beside the new walls** (listed, not changed, as the plan asked):
  1. lane retaining walls and lane steps: a flat stone picture with a straight top (`out-of-place-1`);
  2. the walls and bases of stone houses, most of all half-built ones beside the piazza (`out-of-place-2`, `-3`);
  3. terrace walls: fine from afar, flat pictures close up (`out-of-place-4`);
  4. boat ramps and the quay: no ramp stood in the test towns, so no picture; they use the same flat stone picture.
- New test flag `--piazzaall=<folder>` photographs every piazza and piazzetta in the game (`--piazzagrow` enlarges each
  first; `--stonework` adds views from four sides); `--piazzaflat` with `--piazzashots` shows the piazza lying on the ground.

## v1.295 · Piazza edges and wear (20 Dec 2026; piazza look plan, chunk PL4)
- **Dirt at the edge:** within about 1.3 m of the piazza's edge (its kerb, its walls and the house fronts that stand on
  it) the floor is darker, with more earth in the joints.
- **Worn tracks:** a paler, smoother track about 2 m wide runs from each entrance to the well. Entrances are the head of
  the flight of steps and every place a lane crosses or ends at the piazza's edge (`piazza_gates`), six at most. The
  tracks follow the lanes as they are drawn and wander a little.
- **Weeds:** green in the joints near the edge, thinning toward the middle, none on the tracks.
- **A ragged edge on a piazza that lies on the ground:** the drawing reaches 45 cm past the rules' edge. The outermost
  stones lie whole or cut short over the ground, with a strip of earth and weeds between and beyond them that frays out,
  and a few small loose stones. Within 2.2 m of an entrance the floor ends on a clean line so a lane meets it. A
  levelled piazza ends at its kerb as before. **Only the drawing moves:** the edge that houses, lanes and stalls use is
  untouched, and the drawing only ever reaches further out, never in, so no house wall can show a gap.
- **Loose stones at the foot of the retaining wall:** about seven for every ten metres of wall, 8 to 26 cm across, the
  same stones as the wall.
- All by rule from the piazza's own place (the same every time it is drawn; `--piazzacheck` passes), on every piazza and
  piazzetta, with the amounts in `data/piazza_look.json` `wear`. Flag `--nopiazzawear` draws the floor as v1.294.
  **Piazza stonework: old** still draws the old piazza exactly.
- `tools/paving_show.gd --edge` shows the edge and a track on all five town levels in two seconds.
- Pictures: `docs/progress/piazza-look/pl4/` (before and after in the four views, levelled and lying on the ground).

## v1.294 · Piazza floors of slabs or cobbles (20 Dec 2026; piazza look plan, chunk PL3)
- **Why the old floor read as flat (found first, as the plan asked).** Four causes together, none of them the bump
  pictures being missing: (1) the floor's shader pulled the picture toward one even "calm" colour, a fifth of the way
  even close up and wholly from 85 m, so stones and joints had almost the same colour; (2) the height trick faded out
  between 18 and 45 m and the bumps weakened with it; (3) one picture about 3 m across repeated with nothing to break
  it, and no stone differed in colour from the next; (4) the level 2 floor used a wall's picture lying down. Adam,
  20 Dec: "piazza floor still looks very flat, plasticky".
- **Two new floors** (`data/piazza_look.json` `floors`; `shaders/paving.gdshader`): **slabs**, large uneven flat stones
  of about 0.3 to 0.7 m, and **cobbles**, small rounded stones. Slabs are the default. Test tools **Piazza floor: slabs /
  cobbles** flips it (flag `--floor=cobbles`). Step treads are cobbles either way. With **Piazza stonework: old** the
  floor is the old one, exactly.
- **Each stone differs from the next** in lightness and a little in tint. The pictures come with a third picture made by
  `tools/paving/make_paving.py` that knows where each stone and each joint is.
- **The repeat is hidden:** the floor is laid twice, the second time turned and shifted, and patches a few metres across
  take one laying or the other; where two patches meet the higher stone wins, so the change-over runs along stone edges.
  Stones stay readable at 80 m (the old floor had melted into one colour by then).
- **Town levels still mean something, with one stone set** (Claude's pick, as the plan offered): level 1 has earth over
  the lower stones, joints full of earth and a stone missing here and there; each level up has less earth, slightly
  paler stone and smoother bumps; level 5 has clean joints. Step treads carry under half the level's earth.
- **A fault in v1.292 and v1.293 mended:** in the browser version the wall stones were drawn far too pale and washed
  out (the browser renderer read one of the shader's numbers differently from the PC renderer). Both renderers now agree.
- The pictures are CC0 photo scans from Poly Haven: `monastery_stone_floor` (Amal Kumar) and `cobblestone_floor_08`
  (Rob Tuytel); in `ASSETS.md` and `data/credits.json`. `tools/paving_show.gd` shows all five levels of both floors in
  two seconds without the game.
- Lanes, the quay and the parked Cala piazza model keep their old floors.
- Pictures: `docs/progress/piazza-look/pl3/` (old, slabs, cobbles in the four views; the five levels side by side).

## v1.293 · Piazza steps that look built (20 Dec 2026; piazza look plan, chunk PL2)
- **The levelled piazza's flight of steps:** each step has a row of block stones along its front edge (19 cm deep,
  40 to 78 cm long, the same stones as the walls) and a tread behind it. Rows are a little uneven: each row's edge sits
  up to 2.5 cm in or out and its top up to 8 mm up or down, each stone a little more. Adam, 20 Dec: "Steps don't look
  as good and don't flow like real steps (eg bits sticking through them)".
- **The sides of the flight are the same stone wall** as the piazza's, with a sloping row of cap stones standing 10 cm
  above the treads. They start at the retaining wall's face, so the flight meets the wall with no gap and no flat edge.
  The kerb's cap stones stop at the flight's sides, not across its head.
- **The "bits sticking through" were the pots, confirmed:** `dressing.json` `steps` puts a pot on every second tread;
  the pots are 35 to 39 cm across and a tread is 32 cm deep, so the step above cut through each pot (see the old half of
  the close picture). Now a pot is shrunk until it stands wholly on its own tread with 5 cm to spare (about 0.73 of its
  size), at that tread's height, 38 cm in from the side so it clears the stone side.
- Numbers in `data/piazza_look.json` `steps`. `StoneWall.row()` lays one row of blocks.
- **Nothing a walker uses moved:** the rise (18 cm), tread (32 cm) and width (2.4 m) are still `levelling.json`'s, and
  `pad_flights` is as before. With the stonework old the flight is exactly as v1.291.
- **The treads still carry the piazza's own paving** in the strip behind the blocks; PL3 gives them cobbles.
- **Lane steps (`_draw_steps`) are not changed**, as the plan says.
- Pictures (PC renderer in software): `docs/progress/piazza-look/pl2/`, the four views old and new, and the flight close
  up with a villager standing on it. `--piazzashots` now stands a villager on the fourth step.

## v1.292 · Piazza walls of real stones (20 Dec 2026; piazza look plan, chunk PL1)
- **A levelled piazza's retaining wall, the wall up to the cut hill and the kerb are built of separate stones**
  (`scripts/stone_wall.gd`, `class_name StoneWall`; numbers in the new `data/piazza_look.json`). Adam, 20 Dec: "This stone
  too flat and too perfectly square"; of the Cala model's sea wall, "These stones look better".
- **How a wall is laid:** in level rows from the top down. Each stone has its own length, height, depth, tilt and colour;
  joints are kept off the joints of the row below; at a corner sharper than 22 degrees the rows of the two faces lock
  into each other with bigger stones; the wall leans back 7 cm for each metre of height (the top stays on the piazza's
  edge, the foot stands out). The cream kerb block is gone: a row of flat cap stones lies on top, overhanging a little,
  and the paving runs out to it. Behind the stones the old flat wall stays, dark, so no gap shows daylight.
- **The stones** are ten rounded block shapes made by code at the first use (48 triangles each, every face nearly flat
  with crisp edges; an earlier try with smooth corners looked like pillows). One draw batch for each shape for each
  piazza (MultiMesh). The surface is `rock_face_03` laid from three sides, shifted for every stone
  (`shaders/stone_wall.gdshader`); the edges of every stone are shaded darker, which draws the joints.
- **Two styles from the same code, one number each** (`wall.styles`, `roughness` 0 to 1): `in_between` 0.5 (the default,
  Claude's pick) and `dry_stone` 0.95. Rougher = rows wander, stones vary more in size, tilt more and stand prouder.
- **Colour:** a warm base mixed a quarter with the town's own stone (`stone.json`, by the island the piazza stands on),
  each stone a little lighter, darker, warmer or cooler, one in ten of a darker kind.
- **The same every time:** every random choice is seeded from the piazza's place, the stretch of wall, the row and
  the stone's turn in it. Nothing reads the clock.
- **Rules untouched:** the outline, height, entrances, enlarge, raise and lower are as before; only `_draw_pad` and the
  new `_pad_stones` in `plot_field.gd` changed. The flight of steps is still the old one (PL2).
- **Going back:** Test tools, "Piazza stonework: new / old"; `piazza_look.json` `on`; flag `--oldpiazza`. Old = exactly as
  v1.291. "Piazza wall: in between / dry-stone" flips the style (`--wallstyle=dry_stone`).
- **Past 170 m** the stones are not drawn and the flat wall stands in (`wall.range_m`). Stones cast no shadows.
- **Checks.** `--piazzashots=<dir>` (with `--freshstart --freshdays=6`) takes the four views; with `--piazzacheck`: the
  same piazza drawn twice gives the same 721 stones, raised it gives 816, lowered again 721: PASS. Enlarging was refused
  by the game's own rule in that town (a house stands in the way), so the enlarged wall is checked in PL5.
  `--piazzatime`: old and new taking turns in the 30 m view, 1.41 to 1.55 s a frame old, 1.40 to 1.49 s new, on this
  cloud machine's software renderer: no difference above the noise. Porto Vecchio's wall is 721 stones, about 35,000
  triangles in 10 batches. **Not measured on a graphics card, and not on Adam's late save** (it is not in the repository).
- Pictures (PC renderer, run in software in the cloud): `docs/progress/piazza-look/pl1/`: each of the four views old, in
  between and dry-stone; and a bare test wall in both styles (`tools/stone_wall_show.gd`, a two-second look at the wall
  code without the game).

## v1.291 · A smaller tartana (20 Dec 2026; piazza look plan, chunk B1; Adam: the second ship looks too much like the third)
- **The tartana is drawn at 0.72 of its model: 13.1 m long**, halfway between the gozzo (7.06 m) and the leudo (19.19 m). The
  whole model is shrunk evenly; nothing was rebuilt in Blender.
- **One number, worked out from the three models' lengths** (`data/boats.json` `sizes`; `scripts/boat_sizes.gd`,
  `BoatSizes.scale(model)`), so it stays halfway if a model changes. `PropKit.add` multiplies every boat it draws by it, so
  it holds afloat, sailing, beached, moored at a dock, at a fishing house, on a route, on a founding voyage and at a camp.
  `PropKit.size` gives the shrunk size too.
- **What goes with its size follows the same number:** the room a moored tartana takes at a dock (`boatyard.json` `moored`
  length and beam), how far out and how far apart a fishing house's tartanas lie and the water they float in (`trades.json`
  `boats.tartana`, never less than a gozzo's), and **the water a tartana needs at a berth: 1.44 m, it was 2 m**
  (`Routes.depth_need`). So a tartana can now use a slightly shallower pier. The Pier tool's hint says 1.4 m.
- Cargo on its deck is a child of the boat, so the deck spots shrink with it; the crates and barrels shrink too (they would
  overlap on the narrower deck at full size).
- **Not changed:** what it carries, who may own one, its price. The half-built hull at the level 2 boatyard is a different
  model, already 9 m, and was left alone: shrunk by the same number it would be 6.5 m, the same as the half-built gozzo beside it.
- `--oldtartana` draws it at full size (for pictures). `--tartanashow=<dir>` (with `--freshstart --freshdays=40`) puts the
  three boats at the first dock and a tartana on the shore, and saves pictures.
- **Checks:** `tests/berths_test.gd` 22 checks (2 changed or new). Docks, routes, boatyard, voyages, cargo, haul, origins,
  outposts and boat route tests pass. `tests/fleet_test.gd` stops with a script error at its line 51 (it still asks
  `trades.json` for a "leudo" catch, renamed "tartana" on 17 Dec): there before this version, not mended here.
- Pictures (browser renderer): `docs/progress/piazza-look/b1/`.

## v1.290 · Half the walking pace (20 Dec 2026; Adam: "Go ahead with that now please but also halve the walking speed of carts and mules"; roadmap item 5)
- **On screen people walk at 0.7 m/s, mules at 0.75, carts at 0.875** (were 1.4, 1.5, 1.75; `data/movers.json` `speed`). **Looks only:**
  the rules, trip times and what gets carried are unchanged.
- **How a slower walker still fits its trip:** a day is 210 s on screen, so a round trip of more than about 70 m does not fit at
  this pace. Such a trip is walked just fast enough to be home by dawn (`least_stay`, 6 s at the far end). On the copy of Adam's late
  save 12 of 271 trips do this, the fastest at 0.96 m/s; the other 259 go at the pace above. The ways there are 31 m on average.
- **Worse:** more walkers are out at once (up to about 126 people at a time on that save), and moving them takes 1.5 to 3.4 ms a
  frame there. The same figure at the old pace was not measured in this run. Menu "Slower" still goes below this pace (0.5 m/s).
- `--moverscheck` now also prints the length of the ways and how many hurry. Checked by that print and two rule tests; not watched by hand.

## v1.289 · Cala piazza model: three ways in (20 Dec 2026; Adam: "work on 3d asset piazza at cala"; plan P2 in `claude/roofs-and-shadows-plan.md`)
- **Still behind its switch, which is off** (Test tools "Cala piazza model", `--piazzamodel`). With it off nothing changes.
- **Three entrances** (Claude's picks, in `data/piazza_models.json` `entrances`): the **back way** on the land side, level with the ground,
  for carts; the **south steps** and the **east steps** at the two ends of the sea wall's arc, where the ground is about a metre lower. The
  steps are built with the piazza (six steps each).
- **Roads.** A road point clicked on the piazza or within 5 m of its edge is led to the nearest entrance within 9 m and the road ends
  there; the status line says which. Anywhere else on the edge it is refused with the reason. A cart road may only use the level back
  way. While the Roads tool is open the entrances show: green for the level way, yellow for the steps (grey for a cart road).
- **Houses.** No plot or house may stand in the 7 m in front of an entrance.
- **Test:** `--play --freshstart --freshquiet --freshdays=2 --piazzamodel --entrancetest[=folder]` founds a well at Cala's spring and
  draws, by real clicks, a cart road and a plain road to each entrance and a road to a closed part of the edge: PASS. Every road ends
  at its entrance and the far end reaches the well on foot. `--piazzaedge` prints the ground heights round the model's edge.
- **Not done / honest:** people, mules and carts were not *watched* walking on and off: the test checks that a way on foot exists, and
  that a cart road is accepted at the level way and refused at the steps. Roads already drawn to another part of the edge in a saved
  game stay where they are. The ground dips by up to 0.3 m in the first metre outside the level way. Looked at in pictures only
  (`docs/progress/p2/`), not played by hand. P3 (the town round it: doors facing the piazza, room for all nine stalls, the 700 m² rule)
  and P4 (a picture marking where the slipway, dock stairs and walkway could go) are still to do.

## v1.288 · Eat what spoils soonest (20 Dec 2026; house card run HC5, Adam's decision 12)
- **The rule.** Old time: one food (fish), oldest first; that already ate what spoils soonest, so nothing changed. New time: a family
  used to eat the kind its variety wanted most; now it eats the crate that will spoil soonest and keeps the longest lasting as its
  spare (`live_fish.gd` `soonest_food`). Equal: the kind its variety wants, then the older crate. The shopper still buys for variety.
- **Checked.** `live_fish_test` 44 checks (7 new). Every rule test: 80 of 81 files pass; `sea_sets_test` fails 2 of 4 checks on the
  waves, which this run did not touch. Adam's late save (a copy) played in real frames (`--playtimes`): no script errors, five ends of
  day 590 to 860 ms longest frame, building works 12 at the load and 13 after (one house moved up by itself).
- Handoff: `claude/handoff-2026-12-20-house-card-run.md`.

## v1.287 · House card: People and Function (20 Dec 2026; house card run HC4)
- **People.** A block for each family, lowest floor first: "Floor 1 family, level 1", its band, "2 adults, 2 children"; **Works**: the job,
  where, the walk there in its colour, and for a fishing house what the boats brought in today; **Shops**: the stall the family shops at
  with the walk, and whether it has shopped today (or "Fed from the house's own catch", "No food stall to shop at"); its larder squares
  and last meal; "Has / Lacks" for its needs.
- **Function.** What the house does now: workplace with the walk, its boats (how many, which kind, where they lie), what it landed today and
  where that goes with the walk; for a woodcutter and a quarry the line the old card had. Below, "Change function": the same buttons in
  the light style, the present one dark, and the reason under the grid for every one that is greyed out.
- **Left out, because the game does not hold it:** what a worker who is not a fisher brought in today; what a house that is not a
  fishing house made today and where it goes (the game sums these for the town, not the house); where the shopper went *last* and what
  they carried home (it holds only "has shopped today" and the larder's count); who in the family does which job (the two people are a
  manner of speaking: the game has families, not persons).
- **How.** `plot_field.gd` `card_tabs(h)` gathers plain data; `house_card_new.gd` `_people`, `_function` draw it; words in `ui.json`
  `house_card.new.words.people_tab` and `function_tab`.
- **Checked.** `--housecard` opens both tabs for a fishing house and a lemon grower, counts a block for each family, and runs the
  on-screen check. Pictures: `docs/progress/house-card/hc4-*.png`. At the right edge of the screen the card can lap over the small map.

## v1.286 · House card: hover boxes, upgrade under way (20 Dec 2026; house card run HC3)
- **Hover boxes.** Point at a need row: a dark box under it says in plain words why it is met or not ("They ate fish today, so the need
  is met. Nothing is stored as backup."). It stays inside the screen.
- **Upgrade under way.** While the builders are at a house the upgrade box shows what has arrived as tiles with a bar ("Wood 4 of 10",
  green when full) and the building time left, or "Building starts when everything has arrived". Call off stays.
- **Height.** The card now uses the room it is allowed (to just above the toasts), so a level 1 house shows everything with no scrolling;
  the well and shrine distances are one short line ("Well 27 away, limit 140"); the full sentence is in the hover box.
- **Checked.** `house_facts_test` 53 checks; `--housecard` opens the hover box on a met, an amber and an unmet row and checks its words and
  place, and the under-way box. The amber and under-way states are laid over the test town by the test (`HouseFacts.stage`), as a 30-day
  town has neither. One window size this time (1600x900). Pictures: `docs/progress/house-card/hc3-*.png`.

## v1.285 · The new house card: Needs (20 Dec 2026; house card run HC1 and HC2, `claude/house-card-plan.md`)
- **What you see.** Click a house: a wider, light card after the approved mockup. Header: the function's name, "Level 1 of 4", tabs
  Needs / People / Function, close. Left: the house's picture, **Tax** (what the house pays a day), **Population**, and three walks
  from the house (workplace, piazza, well) as effort with the tracking arrows' bands (quick, fair, slow, too far). Right: the needs
  table with a tick or cross for each need (green, amber, red), what the family last ate, the larder as squares, how far the well
  and shrine are against their limits, the key, a short line for each family on another floor, "Level 2 will also need" with
  whether the town has each, the upgrade's costs as tiles (a short one tinted red, a fishing house's boat as a tile too), the
  Upgrade button (greyed when blocked, with every reason in one line under it) and what the upgrade gives.
- **Switch.** Test tools, "New house card: on/off"; `data/ui.json` `house_card.new_card`; flag `--oldhousecard`. Off = the card as v1.282.
- **How.** `scripts/house_facts.gd` (rules only) turns what the game holds into one dictionary; `plot_field.gd` `card_facts(h)` gathers
  it; `scripts/house_card_new.gd` only draws it. Words, colours and sizes: `data/ui.json` `house_card.new`. The card is 760 wide; when
  it fits on neither side of the house the view slides across once so the house stands clear.
- **Checked.** `tests/house_facts_test.gd` 51 checks (two families, no free gozzo, too far from the well, larder marks, text contrast
  4.5 or more). `--housecard` clicks houses open and checks every part against the facts at 1280x720, 1600x900 and 1920x1080.
  Pictures: `docs/progress/house-card/`.
- **Not yet.** The People and Function tabs still show the old lists on a dark inset (HC4). Hover boxes are plain tooltips (HC3).
  A house with many needs scrolls inside the card. The header says "A fishing family's house" (the game's name for the function),
  not "Fishing House".

## v1.284 · A roof colour for each island (20 Dec 2026; Adam: "towns on different islands can have different roof colour, but uniform ... not a mix in the same town")

`data/roofs.json` `by_island`: every tiled house roof on an island is the same, and islands differ. Capraia and
Giannutri keep the orange clay; Palmaria and Gorgona are grey (Claude's pick which; `grey` per island, `amount` how
grey). Placed buildings' model roofs (church, stables, store house) keep the clay colour for now. Flag `--oneroof` =
every island orange. Checked on Adam's save: Porto Vecchio and Cala del Ceppo orange, Terrizzo (Palmaria) all grey
(`docs/progress/cleaner-softer-town/grey-roofs-terrizzo.png`). `--looktown=<n>` points the look-round tool at the n-th town.

## v1.283 · Roofs one colour again (20 Dec 2026; Adam: "go back to the prior roof view - with all the same colour")

`data/roofs.json` `house_vary` is 0 again: every clay roof has the same colours, as up to v1.281. The switch stays
(`--roofvary=<number>`). The softer trade colours and the rest of v1.282 are unchanged. Checked: nothing but the number changed.

## v1.282 · A cleaner, softer town (20 Dec 2026; Adam, after a look round his 105-family Porto Vecchio: "2,3,4, Shadows", then "as for colours/roofs, go with B")

Looks only; no rule of the game changed. Each part has its own switch in a data file.

- **Clean view** (`data/map_layers.json` `clean`). While no building tool is chosen, the resource and spring rings, their
  signs and the round map icons are not drawn, and neither are the "not yet charted" signs. Choose any tool and they are
  back. The Map layers menu has a tick, "Only while a building tool is chosen". Flags `--cleanview` / `--nocleanview`.
- **Softer trade colours** (`data/trades.json` `colours.soften`; mock-up B). Every trade keeps its hue, at 0.58 of its
  strength and pulled half-way to one brightness. The keys under the function buttons follow. Softened, the potter and
  the quarry, and the olive grower and the clay digger, came too close to tell apart (the trade test's rule), so the
  potter's shades are redder and the olive grower's a little greener. Flags `--softcolours` / `--strongcolours`.
- **Roofs differ** (`data/roofs.json` `house_vary`, 1.0): whole roofs are darker or paler than their neighbours and about
  one in four is greyed with age. Flag `--roofvary=<number>`; 0 = as before.
- **Pebbles on the dry beach** (`data/ground.json` `rock.beach`; Adam's picture, `docs/reference/pebbles-for-grey-ground-2026-12-20.webp`):
  the coloured pebbles of the sea bed (`textures/pebbles_c.jpg`) are drawn on the beach above the water as well. Flag `--nobeachpebbles`.
- **An uncharted island is plain far-off land** (`data/chart.json` `look.far_land`): grass, rock on steep ground, sand at
  the shore, a little haze, in place of the parchment chart drawing. Nothing is marked on it, as before. Flag `--oldchart`.
- **Softer shade by day** (`data/look.json` `s1`, a fourth step "softer (v1.282)", now the default): between "as now" and
  "darker", and the flat light is a neutral blue-grey instead of violet. The Test tools Shade button steps through all four.
- **A look-round tool**: `--play --looktour=<save slot>` loads a save and takes pictures of its biggest town from set
  views and hours into `BORGO_OUT`; `--lookonly=<views>`, `--lookname=<tag>`, `--lookfacts` (boats and buildings printed).

Not done: the plain slabs (the slipways from above, the church's apron) and the flat tan of the lanes. Checks: trade tests
141, track 47, gather 13, live fish 37, all passing; the same views of the same save ran at 17 to 19 frames a second
before and after on the PC. Not played by hand. Pictures: `docs/progress/cleaner-softer-town/`.

## v1.281 · Lemons from the trees (20 Dec 2026; Adam: "lemons next")
- A lemon grower no longer only appears at the house: in the morning (07:12 to 07:48) one of the family walks to the nearest lemon
  ground, picks there for two and a half hours, and walks the day's lemons home. Each house has its own spot among the trees.
- With lemons shown on the map, the lemon badge stands over the picker with the number picked so far (one more at a time at the
  trees, all of them on the walk home), and a line runs from the trees to the house; from the house the lines go on as before.
- **Looks only.** How many lemons are made, and when they are on the stall, is still the day's sum; a long walk to the trees costs
  nothing yet. Making the walk count needs every food followed hour by hour (the new time, switched off): see the roadmap.
- Rules: `scripts/gather.gd` (`Gather.spot`, `Gather.count`), data `data/gather.json` (other goods are added there: resource, hours,
  how far into the ground); flags `--gather` / `--nogather`. The trip is one of the walkers' (`Movers.day`, why = "gather";
  `PlotField.gatherers`), so it needs "People and carts" on. Where no lane goes to the trees the picker walks straight over the ground.
- Tests: `tests/gather_test.gd` (13 checks); `--gathertest` with `--freshstart` PASS on the PC (2 pickers, 12 lemons). Speed: the
  day's trips took 281 ms to work out with it and 277 ms without (163 and 161 trips). Pictures: `docs/progress/lemons-from-trees/`.
- Weak: the picker carries nothing you can see without the badge; two neighbours' spots are close together; the picker and the
  family's seller are two different people on the lanes.

## v1.280 · The catch counts up on the boat (20 Dec 2026; Adam: "I want this to slower increase as the fishing boats harvest it")
- With fish shown on the map, each fishing boat carries the fish badge with the catch aboard. It goes up a fish at a time while the boat
  is at its fishing spot (08:30 to 11:00), stays whole on the sail home, and comes ashore when the boat lands, as before. A house with
  several boats shares its catch between them; each boat ticks at its own moments.
- Rules: `LiveFish.fishing_hours()` (data `live_fish.json` `fishing`; the boats on the sea read the same hours) and `LiveFish.aboard()`.
  Only a number for showing: the fish is still counted as caught when it lands, so the day's sums are unchanged. Drawing:
  `PlotField.boats_catch()` and `live_view.gd`. Each boat now knows its house (`house` on the boat).
- Tests: `tests/live_fish_test.gd` (37 checks); `--l5test` PASS on the PC (set `BORGO_OUT` to a folder for its pictures). Picture:
  `docs/progress/catch-aboard/fish-aboard-the-boats.png`.
- Not done: the other goods (plan and roadmap in `claude/roadmap-2026-12-20.md`); no line on the fishing house's card yet.

## v1.279 · Boatyards always build (20 Dec 2026; Adam: "cant build boats at boatyards")
- With the Test tools switch "Boats free" on, the yards did no work, orders already paid for stood still, and the yard's card hid its Build
  buttons. Now a yard takes orders and builds with the switch on or off; on only means that nobody needs a boat to work.
- The card says in plain sight why a boat cannot be ordered (queue full, wood, coin), not only in the button's tooltip, and what to do
  when there is no boatwright. Its old "PLACEHOLDER MODEL" line is gone.

## v1.278 · People on the lanes, roads without the wait (20 Dec 2026; Adam: "please work through these - 1.4m/s looks good")
- **People, mules and carts** instead of blocks, on from the start of a game (Menu: People and carts; `--nomovers`,
  `--moverblocks`). `tools/bake_walkers.gd` makes `kit/people/walkers.res`: the villager's walk, a woman made from him (skirt,
  headscarf), a pack mule and a mule cart, each as 12 plain meshes round one stride and one standing. `movers_view.gd` draws
  them with one MultiMesh per moment; `shaders/walkers.gdshader` gives each their own clothes or coat. They walk on what is drawn
  (`PlotField.walk_y`: lane, courtyard, boat ramp, dock, pier), keep to one side and off house walls, turn corners, and stop a
  step or two before the well. The trips are worked out a town a frame, once the town itself has been drawn.
- **1.4 m/s** for people, 1.5 mules, 1.75 carts (`data/movers.json`). Looks only. The rules' own speeds (`data/time.json`, used only
  with New time, which is off) stay at 4: at 1.4 Adam's town fed 65 to 94 of 129 families a day instead of 100 to 108.
- **Finishing a road** on Adam's town stopped the game for about 3 s; now about 0.4 s, with the rest spread over the next moments
  (several stops of 0.25 to 0.45 s). Lanes joined once for all towns, the planner's questions about lanes kept, the new ones
  asked on all threads, drawing after planning. Same plots and same town as before (24 planner cases, two towns).
- **Houses without roofs**: the near and far roofs each waited 10 m before showing, so a house first seen from about 80 to 100 m
  showed neither. Now the far roof shows until the near one is there. The same fault in the ground's near and far tiles is mended.

## v1.277 · Movers at a walking pace (20 Dec 2026; Adam's yes)
- **The placeholder movers walk at the new time's speeds** at the slow game speed: people 4, mules 4.3, carts 5 metres a
  second (they went at about 16, 13 and 11). `data/movers.json` `speed` is now metres a second.
- **Menu, Movers on: Slower and Faster** beside it, 1.4 to 16 metres a second for people (`paces`). Looks only; not
  remembered when the game closes.
- Trips are timed in seconds, not hours, so nobody runs at night; everyone is home before dawn.
- **Two old faults while loading mended:** a save with a breakwall asked for its numbers before they were read, and the
  osteria rule could ask the town that had just been closed.

## v1.276 · Scaffolding comes down (20 Dec 2026; Adam: "ALL my buildings have scaffolding")
- **Loading a save no longer starts building works.** With houses upgrading by themselves, the first look at the families
  after a load took every house as level 1 and paid again for level 2 (15 coin and goods a house). The house was level 2
  already, so the work never ended and its scaffolding stayed. Such works in a save are called off and paid back.
- A house whose building work is paid for and done moves up even if one of its needs has gone short meanwhile.
- **Mended from v1.274:** a new family's house goes up in stages again (it popped up finished).
- `--playtimes=<slot>` also prints the building works and building sites.

## v1.275 · Textured shrines (19 Dec 2026; Adam's ask, a chat session)
- **The wall shrine on house fronts** is remade with image textures and baked contact shading, in four kinds: gable
  (blue niche, tiled roof, candles), round arch with a mosaic icon, green-and-white marble with an open iron door, and
  old brick. Same rules as before (front walls only, a blank ground-floor bay); `Facade` picks the kind from the
  house's seed (`kit.json` piece `shrine`, `wall_kinds`).
- **The shrine the player places** (a basic town's) is now a freestanding roadside shrine from Adam's photo: sandy
  stone pillar, arched niche with a brick arch, painted saints, statue, brick cornice, stone gable, iron cross
  (`households.json` `shrine.props`: `ShrineRoadside`). The code-drawn box is gone. About 2.95 m tall.
- Made by `tools/kit/props/shrines.py`; notes and pictures in `tools/kit/props/SHRINES.md`,
  `godot/screenshots/shrines/` and `docs/progress/shrines/`. `Kit.add` now keeps the textures of pack materials
  (`Shr*`, `Bld*`, `LampGlow`) through `PropKit._mat`, so candle flames glow at night.

## v1.274 · Shorter freezes (19 Dec 2026; Adam's ask)
- **What was slow, and the numbers:** `docs/progress/freezes/report.md`. On Adam's PC, on the late save: an end of day
  2.8 s of work to 0.9, a family arriving on a new plot 6.7 to 1.8, a shrine 6.3 to 1.8, a road 13.9 to 7.1.
- **Most of it was the same sum done again and again.** Walking distances, hooks on to lanes, ground heights, the planner's
  yards, the plants of each island and each building's drawing are now remembered until what they read changes.
- **The drawing is spread over frames** (`plot_field.gd`, `_steps`; `data/play.json`, `spread`). The rules are worked out at
  once; lanes, yards, houses, people, buildings and plants follow one step at a time while the picture keeps moving. A new
  change takes the place of drawing still waiting. Scripted tests draw at once.
- `--playtimes=<slot>` plays a save in real frames and prints the longest ones; `--speedtest=<slot> --spdigest` prints
  digests of every result, to compare two versions.

## v1.273 · A smoother game: lighter sea, steadier frames (19 Dec 2026; Adam's ask)
- **What was slow, measured one layer at a time:** `docs/progress/smooth/report.md`. On Adam's PC a frame at the usual
  height went from 59 to 36 ms, over the whole island from 66 to 29 ms.
- **The sea and the ground** (`water.gdshader`, `field.gdshader`) only work out what can show at each dot. The floor is
  left out from `floor_gone` (20) metres of water; it fades away from 14 m. Same look otherwise.
- **A fault mended:** the sea rocks were built again every frame since v1.249 (`SeaRocks.changed` read as Godot's own signal).
- **Menu, Picture: full / smooth / smoothest** (`data/quality.json`, `scripts/quality.gd`; `--quality=full`). Starts on
  smooth; kept in `user://picture.json`. PC version only.
- **Test tools, Layers drawn:** builds the picture up one layer at a time, with the frame time beside it.
  `--layertest=<slot>` prints the whole table; `--layerstill` the full picture only (`scripts/layer_test.gd`).
- Boats more than 30 m outside the picture do not bob. The walk to water and the trodden ground are only worked out again
  when something they read has changed. Who can carry to building works is counted twice a second.
- **Another fault mended:** finishing a road could stop the planner half way when another island had suggested plots with
  added pieces (`plots.gd`, `_put_fixed`).

## v1.272 · A new build bar: picture buttons, keys and tall cards (19 Dec 2026; `claude/build-bar-plan.md` B1 to B5; Adam's ask)
- **Keys:** L roads, K cart road, P plots, O approve plots, N change plots, C build, H functions, B boxes view, G production.
  The same key again puts the tool away. Hovering a button names it and its key. (W A S D Q E R F move the camera, 1 to 9
  and M are views, T turns a building, so those letters were not free.) `data/ui.json` `tools[].key`.
- **Square picture buttons** (48 x 48) with line pictures drawn for the game (`godot/ui/tools/*.svg`); the chosen one is lit.
- **One joined block:** the Build groups are picture tabs sitting right on the tool bar, with the open group's cards above.
- **Tall cards** (104 x 148): picture, name, and the cost as small coin, stone and lime badges; what is short is red. Each group
  is split into sets (`build_groups[].gaps`). Harbour's 11 cards used to run off both edges at 1600 x 900; now they fit.
- **Drawing a road:** quiet key caps (Enter, Right-click, Backspace, Esc; they can be clicked too) in place of big buttons.
- **Off switch:** `icons.on=false` in `data/ui.json` or `--noicons` gives the text bar back. Sizes: `data/ui.json` `bar`.
- **Differs from the plan:** names stay on the cards, because many buildings still share a stand-in picture; the tool pictures
  are line drawings, not Blender renders (no Blender on this PC); snap and undo for plots were left as they were.
- **Check:** `--play --freshstart --freshquiet --freshdays=30 --buildbartest` in a window: PASS.  The small stable, pier and B5 tests (30 days) give the same results as v1.271, line for line, including their fails. The Plots key was not tried
  (Draw plots was off). Pictures: `docs/progress/build-bar/`.
- **Browser version not rebuilt** (no export templates on Adam's PC): the website still shows v1.271.

## v1.271 · Paler roofs on by default (19 Dec 2026; Adam's ask)
- RC1's paler, softer clay is now on from the start (`data/roofs.json` `pale.on`). Test tools "Roof colour" still
  switches it back for the session; `--nopaleroofs` starts without it.

## v1.270 · Free boatyard upgrade to level 2 (18 Dec 2026; Adam's ask)
- The boatyard's card has an "Upgrade to level 2 (free)" button, like the lighthouse: the bigger workshop and the
  half-built tartana (Z3). No cost, no way back, kept in the saved game (the service's `level`). Looks only: boats
  are built as before. Check: `--boatyardplace --boatyardup`: PASS (a second upgrade is refused). Picture:
  `docs/progress/z2/z3-after-free-upgrade.png`.

## v1.269 · Paler, softer roofs, behind a switch that is off (17 Dec 2026; plan RC1)
- `data/roofs.json` `colours_pale`: the five clay colours with the same hue, lightness + 0.045 and saturation x 0.86
  (`pale`). Every palette follows (its five are worked out from its three, as before); the models' clay (R3) and the
  spring huts follow too.
- **Switch:** Test tools "Roof colour: as now / paler", `--paleroofs`, `pale.on` in data. **Off** (Claude's pick, until
  you have seen it). Off = the roofs exactly as before.
- Measured (PC renderer, 1 pm, the town from above, every sunlit clay-coloured pixel): as now lightness 55, saturation
  35; paler 57, 34. That measure also catches some dry ground, so the roofs alone move more than that: your picture
  had lightness 53 to 57 and saturation 38 to 44. Pictures: `docs/progress/rc1/`.

## v1.268 · Placeholder boatyards (17 Dec 2026; plans Z2 and Z3)
- **Looks only**, from Adam's pictures. Buildings pack 10 (`tools/kit/props/buildings10.py`, `data/kit_buildings10.json`):
  `boatyard_shed` (Small: an open stone shed with a tiled roof on timber posts, a workbench, tools and a ladder;
  Big: an 8 x 5 m workshop with a timber rack), `boat_frame` (Gozzo: a half-built 6 m gozzo on props, keel, posts,
  bare ribs and the lower planks; Tartana: a 9 m open tartana, no deck house, no mast) and `boatyard_props` (timber
  stack, sawhorses with a saw, barrels, a coil of rope, a winch, wood shavings). Each under 3,200 triangles.
- The black placeholder box is gone: the boatyard draws these behind its shore point (households.json
  `boatyard.props`), and the **ramp and two launch rails are laid by code** down the real ground into the water
  (`boatyard.slip`). The models bring no ground, ramp or water of their own.
- Level 1 shows Z2, level 2 shows Z3 (the boatyard's `level`; `--boatyard2` for pictures). There is no rule yet that
  raises a boatyard: no upgrade rules, as the plan says. `--boatyardbox` gives the old box back.
- The ribs came out clean enough to keep (the plan's fallback, a finished hull, was not needed; the game's finished
  hulls carry masts).
- Pictures (browser renderer, 13:00, the game camera beside the houses): `docs/progress/z2/`. Beside the houses the
  detail does **not** look too busy: plain stone, tiles and timber, the same as the houses. Fresh start: see PROGRESS.

## v1.267 · Cala del Ceppo's piazza as a 3D model, behind a switch that is off (17 Dec 2026; plan P1)
- The test model from `test/cala-town` (copied by hand, not merged): `kit/piazzas/piazza_ceppo.glb` (built by
  `tools/piazza/asset2.py`), its outline `data/ceppo_outline.json`, 2.3 m up. Numbers in `data/piazza_models.json`
  (the spot, how near the well must be, the file, the outline, the height, the stone and back colours, the card's
  words). A well within 2 m of Cala's spring gets it; every other spring stays as before.
- No pots on it; the raise, lower and enlarge buttons go and its card says why.
- **Switch:** Test tools "Cala piazza model" (takes effect on a load or a new game), `--piazzamodel`, `on` in data.
  **Off by default.** Off = the game exactly as before (the code is not reached).
- Pictures (late.save, 13:00): `docs/progress/p1/` (off left, on right).
- **Not done / honest:** turning it on in an existing town lays the plots round the piazza out again, so the houses
  move; placing, saving, loading and removing a well with it on were not tested by script; the ground meeting the
  sea wall and K1/SEA1/SEA2 beside it were only looked at from above. P2 (fixed entrances), P3 (the town round it)
  and P4 are still to do.

## v1.266 · Osterias that each look different (17 Dec 2026; plan OS1 to OS3)
- **New pieces** (buildings pack 9, `tools/kit/props/buildings9.py`, `data/kit_buildings9.json`), from Adam's asset sheet
  and scene (`docs/reference/osteria/`): arched tavern doors in a dressed stone surround, shut or standing open, 1.2 m
  and 1.5 m (`osteria_door`); a hanging sign on a scrolled iron bracket, as a shield with grapes, an oval or a square
  board (`osteria_sign`); the long signboard over the door with real raised lettering (`osteria_board`: "OSTERIA con
  CUCINA / VINO · CUCINA · RISTORO", "OSTERIA", "VINO e CUCINA", "OSTERIA del PORTO"); a wooden table with two
  benches (`osteria_table`); a barrel table with two stools (`osteria_barrel`); and a chalkboard, wicker wine jars,
  a bottle crate, a light stack of barrels and an iron wall lantern (`osteria_extras`). Every piece is under 2,000
  triangles and uses the game's own materials. The awning gets four stripe colours (red, green, blue, ochre).
- **The game chooses** (`scripts/shop_fronts.gd`, `data/shop_fronts.json`): a general "shop front" rule, so a Sali e
  Tabacchi can use it later. Each osteria always gets a door people can use and a sign; then the pieces that fit, the
  most important first: the wall facing the paving, the space in front of it and the house's level decide, and then
  chance. A narrow house gets a hanging sign and a barrel table; a wide one the signboard, tables and barrels. Level
  1 is rough (door, plain sign, barrel table); level 2 adds an awning or a table and a pot; level 3 the signboard,
  more tables, barrels, the chalkboard; levels 4 and 5 the grape sign, lamps by the door, planters and geraniums.
  Nothing stands off the paving, near the well, on a stall, in a house or on a lane, and a path is kept clear in
  front of the door. If the floor is above the paving, stone steps lead up to the door; if a wall cannot take a door
  (more than 1.45 m up) the next wall facing the paving is tried.
- **It stays the same**: the choice comes from the house's place and level, so a redraw, a load or a new day do not
  change it; moving up a level may. The town's osterias avoid each other's signs, awning colours and main furniture.
- **Switch:** Test tools "Osteria fronts" (on), `--noshopfronts`, `on` in data. Off = the v1.215 front. Test tools
  "Osteria: try another look" picks again for the osteria house whose card was opened last (kept with the game).
- **Checks:** `--ostest` with a big town (`--loadtest=late`): 30 fronts over 11 houses and the five levels, every one
  with a door and a sign, nothing on its paving overlapping or where it may not stand, **26 different looks**, the
  same after a redraw: **PASS**; then `--loadtest=ostest --ostestafter`: the same after a save and a load: **PASS**.
  `tools/os_check.gd` runs the rule alone on made-up walls (47 looks, none without a door or a sign). Fresh start:
  **PASS**. Pictures: `docs/progress/os/`.
- **Not done:** a corner house dresses only one side (the second wall is used only for the door when the first
  cannot take one); no warm glow inside at night yet; the pergola, the woodshed and the chillies wait for Adam's
  better pictures, as the plan says.

## v1.265 · The lighthouse: 12 m, with a free upgrade to 19.4 m (17 Dec 2026; Adam's ask)
- **Two heights:** a new lighthouse is **12 m** to the vane's tip (about four storeys). Its card has an **"Upgrade to
  19.4 m (free)"** button, which raises it once to **19.4 m** (about six and a half storeys, a little over the red tower).
  No cost, no way back down, kept in the saved game (the service's `level`, 1 or 2).
- **Models:** `lighthouse` (12 m, 2,931 triangles) and `lighthouse_tall` (19.4 m, 3,479 triangles, a slimmer top and more
  windows), both from `tools/kit/props/buildings8.py` (`set_height`). The base, door, gallery and lamp room are the same.
- **Data:** households.json `lighthouse.props[0].prop_by_level` picks the model by level (any building's prop can use it).
- **Check:** `--lighthouse --lighthousetall` places one, upgrades it and tries a second upgrade: **PASS** (the second is
  refused). Pictures (12 m left, 19.4 m right): `docs/progress/z1/z1b-12m-and-19m-near.jpg`, `z1b-12m-and-19m-game.jpg`.

## v1.264 · A placeholder lighthouse (18 Dec 2026; plan Z1)
- **What:** a lighthouse from Adam's picture (`docs/reference/placeholder-models/z1-lighthouse-USE-THIS.png`): a plain
  tapering tower on a flat stone base, pale plaster over stone, an arched plank door, small arched windows climbing
  round it, stone corbels under an iron-railed gallery, a glazed lantern, a dark dome with a ball, and a plain arrow
  weathervane (no letters). **About 8.75 m** to the vane's tip, so about three of the game's storeys. **2,703 triangles**,
  the game's own stone, plaster, timber and iron materials (buildings pack 8: `tools/kit/props/buildings8.py`,
  `kit/props/buildings/lighthouse.glb`, `data/kit_buildings8.json`); Godot makes its far versions itself.
- **Modelled simply in Blender** (Claude's pick, as the plan allows): no image-to-3D tool can be used in the cloud
  workspace without sending Adam's picture to an outside service. The railing and the lantern are simple solid shapes.
- **Looks only:** Build menu, Harbour, "lighthouse": free, no upkeep, no light, no workers, no function. Placed like the
  other buildings (the ground is fitted under its own stone base); it can stand on a cliff top or on open ground near the
  shore. Not on a pier end yet (piers take only harbour pieces).
- **Check:** `--lighthouse` with a picture run places one at the nearest allowed spot to the first town; pictures (PC
  renderer, 13:00): `docs/progress/z1/z1-lighthouse-in-game.jpg` (the game camera, beside the houses, close) and
  `z1-close.jpg`. A fresh start still passes.
