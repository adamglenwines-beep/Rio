# Borgo — design document

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

The shared vision for the game. Every working session starts by reading this file.
When a decision here changes, update this file in the same commit.

---

## Concept

A **cozy 3D city builder** inspired by the Cinque Terre, and Riomaggiore in particular.

- **Terrain:** steep, irregular coastal ground: ravines, cliffs and a small harbour cove.
  You adapt to the hill; you don't flatten it.
- **No roads.** Only pedestrian lanes and stairs. Connectivity is measured in walking
  effort (distance plus climbing), not tiles.
- **Full 3D** with a freely rotatable camera.
- **Platform: PC first** — a desktop browser with mouse and keyboard. Phones and tablets
  are a later port: touch input keeps working but isn't being designed or optimised for
  now. Input handling stays separate from game logic so that port stays easy.
- **The sea and the harbour** are the town's lifeline.

### Era

**Vague on purpose: about 1860 to 1960** (Adam, 28 Dec 2026: "wibbly wobbly purposefully vague 1860 to 1960 ish"; before: medieval to the 1960s).
Nothing in the game pins down a year. Nothing later. No cars, no motor roads, no modern tech.
Whether the game progresses through eras within that span is **still undecided**.

### Control model (leaning)

A **Manor Lords-style hybrid**:
- **Homes grow on their own** along lanes, in zoned areas, driven by access and demand.
- **Work buildings and terraces are placed deliberately** by the player.
- The player lays lanes and stairs, paints zones, and places production.
- **To be tested** by adding one placeable building: a **quarry**.

## Town form

- **Lanes come first.** Buildings line them with **flush facades that follow the lane**
  and fill blocks **edge to edge**, so each lane reads as a continuous corridor between
  walls.
- **Blocks and lots (v0.14, `src/blocks.js`, `data/blocks.json`).** A *block* is zoned land
  enclosed by lanes, the shore, the piazza and unbuildable ground. Each block's lane edges are
  cut into narrow *lots*: fronts exactly on the lane, sides square to it, as deep as the middle
  of the block (or the band's maximum). Corner lots snap to the crossing lane; the ends of a
  row and the backs of lots meet their neighbours exactly; leftover corners become wedge lots
  or *gap lots* fronting the nearest lane. Houses are then built lot by lot, near the harbour
  first, fronts before interiors. Neighbours share **party walls** with no gap and no openings.
- **Density by land value**, from walking effort to the harbour (bands in `data/blocks.json`):
  *harbour* blocks ≥ 85% built over, *town* ≥ 70%, *edge* about 40% (open land for orti).
  Narrow tower-house lots by the harbour (3–4.6 m), wider ones up the hill.
- **Every house is reached from a lane**: its front is on a lane, or (a *rear* house in a deep
  block) through an arched passage in the house in front of it.
- **No ordinary house may overlap a path.**
- **Archways and covered passages** over lanes are welcome (the v0.13 growth made them; the
  v0.14 block plan doesn't yet).
- Footprints are irregular (trapezoids, wedges) to fit bends and forks. The irregularity
  is hidden at the backs of buildings and in the middle of blocks.
- **Main lanes win:** a corner building fronts the busier lane. Sharp forks get pointed
  (flatiron) buildings.
- **Steep land is buildable; slope shapes what grows.** Flat ground suits piazzas and
  shops, moderate slopes suit tall narrow houses, steep slopes suit small houses and
  terraces, and cliffs hold nothing.
- The town gets **denser and taller toward the harbour**, measured in walking effort.
- **Leftover spaces are never bare.** They're filled automatically, based on their size,
  slope and position, with:
  - vegetable gardens (orti), lemon and fig trees;
  - patios with pergolas;
  - little piazzette with benches, fountains or shrines;
  - dry-stone walls and steps;
  - rocks with agave and prickly pear;
  - sheds, cisterns, washing lines and bougainvillea.

## Landscape (v0.9)

- **The hillside starts wild**: dark macchia scrub, dry grass, bare rock, a few umbrella
  pines. **Terraces appear only where the player builds or farms.** They are a system
  (`src/terraces.js`) that can be laid on any slope: the ground is re-cut into level treads
  held by dry-stone walls that follow the contours. The demo lays a few around the town.
- **Flat fertile ground needs no terrace** (DEMO-TERR3, Adam, 3 Jan 2027: "regions that are flat enough and fertile don't need terraces"): there
  the player sows a flat field or orchard with one click (`scripts/flat_fields.gd`); on a slope the crop still needs a wall.
- **Rock** is layered sandstone and shale dipping about 55° inland, as at Riomaggiore: on
  the cliffs either side of the harbour the strata run diagonally. Rock shows where the
  ground is too steep to build on; soil and scrub cover gentler ground, blended by slope.
- **Shore**: wave-cut rock shelves and skerries under the headlands, loose boulders, a
  boulder breakwater piled against the jetty, a pebble beach only at the harbour.
- **Beyond the playable square** a scenery-only ring carries the coast and hills to the
  horizon (headlands receding in haze, a ridge behind the town). The valley head is closed
  by the ridge, as in reality; the targets' glimpse of sea behind the town is not copied.
- **Postcard view** = from out on the water, looking up the cove (as in the art targets).
- Vegetation is a **light first pass** (lumpy instanced bushes); a fuller pass comes later.
  **v0.12: trees and bushes are switched off** (`CONFIG.flora.trees`) until that pass; the
  hillsides are bare for now. Terrace vines, agave, prickly pear, bougainvillea, pots and
  flower boxes stay.

## The look of the town (v0.10)

- **Tower houses**: narrow fronts (3.5–6 m), each with its own leaning to be a storey or
  two taller or shorter than its site suggests. A house beside two lanes gets a door on
  each (front door low, back door on the higher lane: the *uservàn*).
- **Colour** (v0.17, `data/palette.json`): chalky Ligurian limewash, mid-toned and a little less
  saturated than before: golden and deep ochre, straw, pale lemon; soft and burnt orange, peach;
  Genoa red, coral red, terracotta; salmon, rose, dusty rose, shell pink; cream, limewash, stone
  render; and at low weight sage, pale mint and a grey blue. Orange and yellow together are about
  40% of houses (v0.13–v0.15: nearly half, stronger and oranger; v0.12: paler). Soft mottling and
  sun-faded patches within each wall, a slight tone per house. Houses that touch never share a
  colour and rarely a colour family. **Shutters are the deep bottle green of Ligurian persiane**
  (dark in shade), a few lighter or sun-faded, the odd brown or slate-blue pair. The hex codes
  and the reasons are in PROGRESS.md (Stage 2 of the v0.16–v0.21 run).
- **Walls**: rough stone ground floors (the cellar) or a rough render dado, plaster above,
  walls leaning in a touch. **Weathering is placed, not scattered (v0.20):** drip streaks under
  sills and balconies, rising damp at the foot, sun-faded patches (more on the south-west side
  and higher up), and plaster worn back at low corners and round doors on every house, in layers
  (colour coat, pale undercoat, grey render, rubble stone); about one house in ten in poor
  repair is worn in blotches up the wall. Subtle: from the Postcard view it should read as tone,
  never as speckle.
- **Painted trim**: string courses, window surrounds and cornice strips on some houses,
  painted corner stones on a few, and now and then a window painted on a blank bay
  (sometimes with a cat).
- **No two facades alike (v0.21, `data/facades.json` → `rhythm`)**: each house has its own storey
  heights (a low attic on a third, one storey of higher rooms on a third), its own window size
  and spacing, columns that need not sit centred, sometimes a column of narrower windows or a
  blind column with painted windows; some inland-facing side walls are blank or have one column; string
  courses stop at corners or part-way; cornices come in three kinds; balconies stack to one side.
  **Windows always stack in vertical columns.** Shutter states vary per window (see Facades).
  Balconies (bars or solid), flower boxes, washing lines, drainpipes, bougainvillea up some
  corners, pots by doors.
- **Roofs**: low-pitched, mostly pale weathered slate with a terracotta or lime-mortar
  ridge, about one in six terracotta; chimneys with slab caps or pots; roof terraces with
  railings, pergolas, parasols and washing.
- **Two quarters**: the fishing quarter by the harbour (boats hauled up, nets, crates,
  floats) and the farming quarter higher up (barrels, vine stakes, baskets). Café tables
  with parasols on the piazza.
- **Detail by distance**: small things (pots, bars, washing, flower boxes) are not drawn
  beyond a distance set per item and scaled by the quality setting.

## Facades (v0.13)

- **Facade content is data** (`data/facades.json`): window kinds and sizes, shutter states,
  balcony variants, ground-floor variants by place, awnings, trim. Shapes in `src/facade.js`.
- **A window is a hole in a thick wall, at every distance (v0.19).** Openings are cut through
  the walls and recessed 26 cm (doors 32 cm, arches 38 cm), with baked shade in the reveal. A
  stone sill and the dark glass at the back are always drawn (the glass draws its own frame and
  glazing bars); near the camera the frame is modelled. No lintels: plaster to the edge of the
  opening, or a thin low-contrast painted surround on decorated houses. Windows are big (about
  1.15 × 1.85 m; French windows to the floor behind balconies), paired now and then. Stone bases,
  dados and string courses are cut by the openings too; cellar windows are barred holes.
- **Louvred shutters hinged on the corner of the reveal**, 4.5 cm thick: shut (inside the reveal,
  in its shadow), folded back flat on the wall, one of each, part open, ajar, a leaf missing, or
  none; sun-bleached on about one house in five. Slats near, framed boards far.
- **Doors**: two-leaf panelled timber doors set back 32 cm, on two stone steps.
- **Balconies** on most upper floors of harbour-facing houses: slab on consoles, iron railings or
  a rendered parapet, pots and geraniums, now and then a chair or washing.
- **Ground floors** show their use: shopfronts with signs and striped awnings, workshop doors,
  arched entries, house doors with stone jambs and steps; harbour houses open onto the quay.
- **Trim**: a cornice under the eaves (two steps, one plain step, or none); subtle floor bands on
  some houses, laid wall by wall (they may stop at a corner or part-way along the front).
- **No facade detail on walls with a neighbour or the hillside within 2 m.**
- **Each house has a plan** (`src/houseplan.js`, `data/houses.json`, pure game state): a
  condition 0–1 (paint fade, plaster loss below 0.35, tidiness) and a use per floor (family,
  shop, workshop). Later gameplay sets them (floor uses, household wealth); the renderer reads.
- **Drawn in 48 m chunks** of the town (each with its walls mesh and instanced parts), so
  off-screen chunks are skipped; **detail by distance per chunk** (55 m on High): near, modelled
  window frames, slatted shutter leaves and door panels; far, shutter boards. Static facade parts
  are merged into three meshes per chunk (always / near only / far only).

## Light (v0.12)

- **Warm sun from the west, cool sky fill.** The sun stands to the left of the postcard view
  (setting over the sea, as at Riomaggiore), so fronts and west sides are sunlit and east sides
  and lanes are in shade. Midday is an early-afternoon sun.
- **Target spread**: sunlit warm walls ~72% lightness, shaded ~46% (the art target's yellow
  wall #F3C17B / #9E794D); checked with `tools/measure_walls.cjs` on the six-house scene
  (`index.html?scene=six`), and the same on Low, Medium and High. v0.22 measures #DDB17A 68% /
  #987751 45% there, and 33 / 60 / 77.5 across the town.
- **Tone curve (v0.16): the game's own**, exposure ~1.2. It bends earlier than Khronos Neutral
  (which it replaces) and keeps a colour's hue and saturation as it brightens, so sunlit walls
  don't wash out to cream; only the sun, glints and lit windows burn to white. Numbers:
  `CONFIG.graphics.tone`. **Town-wide target for warm walls (Postcard view): shade ~37–46%,
  typical ~60%, brightest ~76% lightness**; check with `tools/measure_walls.cjs --scene town`
  (the game) and `tools/measure_image.py` (any picture, including the paint-overs).
- **Ambient occlusion is baked**, on every quality level (v0.12; v0.18 added the small-scale
  part): wall feet (deeper and higher in narrow lanes), under the eaves, inside window and door
  reveals, under sills and balconies, in the corners where a neighbour's wall juts out, and where
  a wall rises from a neighbour's roof. The wall mesh carries "how open to the sky" per corner
  point (`aBake`), worked out once when a house is built; the shade is slightly warm. No
  screen-space AO. Falloffs are longer than physically exact, because the game is seen from
  above, where a balcony hides the wall right under it.
- **Depth**: the camera's near plane moves out with distance; every wall-mounted part stands
  at least 3 cm clear of its wall; houses never intersect; covered walls get no openings.
- **Shade by day is deep, but not blue** (v1.377, Adam's words: deeper and less blue). Numbers `godot/data/look.json`; Test tools "Shade" has the old, softer step.

## Sea and sky (v0.11)

- **The sea knows its depth** (ground heights baked into a texture): turquoise shallows
  fading through teal to deep blue; clear near the shore so rocks and the sea bed show;
  a foam fringe and surf lines where it meets rock, shore and breakwater; light dancing
  on the shallow bed. Calm by default.
- **Boats**: fishing boats lie to orange buoys and bob; one boat is rowed round the harbour;
  a sailboat crosses the horizon now and then. **Fish** shoal in the harbour shallows and
  dart from the rowing boat.
- **Sky**: soft fair-weather clouds drifting, clear toward the horizon; haze over the far
  headlands. Midday is brighter than before. Windows light up warm at dusk (a random
  share of them), as before.
- **The zone overlay shows only while a zoning or path tool is in hand.** It used to tint
  the ground around the town green all the time.
- **The sound of the place** (SOUND1, 29 Dec 2026; what it wants to be: `claude/sound-of-the-place.md`): you hear where you are. Every
  sound belongs to something that is really there now: the nearest shore (small in a cove, heavier where it is open), wind from high up,
  blows only where a house, stairs or a quay is being built at that moment, a murmur where many people stand on a piazza, a mule's
  steps close by, gulls when a boat lands fish, the bell of a chapel or church at dawn, noon and evening, cicadas and crickets in
  summer. In a pause and at 5x and 10x only sea and wind go on. It stays under the music's quiet passages and steps back while music
  plays. No sounds for buttons or messages. The rules (`place_sound.gd`) are apart from the playing (`place_player.gd`).

## Resources and industry

- **Stone** comes from a quarry. It's needed for the harbour, terraces and stone bases.
  It's easy to move downhill and hard to move uphill. **Quarrying can cut ledges that
  become buildable land.**
- **Timber** is used for boats and buildings. Forests regrow slowly.
- **Industries:**
  - fishing;
  - vineyards on steep, sunny slopes;
  - olives;
  - orchards (lemons, figs).
- **Processing:** wine cellar, olive press, fish salting.
- **Flow:** produce on the hills → process in town → trade at the harbour.

### Harbour
- **Quay** (v1.328, stone and quay run Q1; approved by Adam 22 Dec 2026). A stone quay is drawn along the water, clicking each corner. The player draws the sea edge; the game paves
  the ground between that edge and the nearest lane, piazza, building or rising ground, at most 12 m back. Its deck is flat and stands at the height docks, piers and ramps share, so
  they can start from it. It costs stone and coin by its area; half comes back when it is taken away. Any town may build one. Cliffs, deep water and places with only water behind are
  refused in words. It never covers a house, an approved plot, a ramp or a pier. Rules `godot/scripts/quay.gd`, numbers `godot/data/quay.json`.
  (v1.329) People cross it in any direction, like a piazza, and it joins the lanes, piazzas, piers and ramps it touches, with steps where heights differ. A lane within 7 m gets a short
  stone way. Bollards and heaps of gear stand on it and are walked round.
  (v1.330) Boats tie up at its sea edge by the harbour master's rules: gozzi nose in, tartane and leudi alongside, each only where it floats. A quay counts as a town's harbour when it has
  no dock or pier, and a dockhouse may stand against it, out over the water, as against a pier.
  (v1.357) Each stretch of the edge is drawn straight or curved, by two buttons or the key V. A curve runs smoothly through the clicks; a bend of 60°
  or more stays a corner. What lies between the edge and the land is filled with stone and paved. Boats, piers, ramps, dockhouses,
  foam and price follow the drawn line. Gozzi lie square to it everywhere; a big boat needs a stretch that is nearly straight.
  (v1.379, Adam 24 Dec 2026: "loosen restrictions around where a quay can be drawn") The edge may stand up to 16 m out from the land, in water up to 8 m deep, and on ground up to 1.65 m
  over the sea. A click further up or further out counts as the nearest place that will do. Where the edge stands on dry land it gets a low wall and no boats tie up there.
  (KA4, 26 Dec 2026) Small scraps of ground left between a quay and the street, piazza, stairs or house beside it are paved with it, also at quays that already stand, at no cost. A bank and
  any open piece of ground of more than about 16 m² stay as they are (`quay.json` gaps). The steps and ramps
  that stand on the quay keep their place and way when that happens.
- **Breakwater** (v1.363 to v1.365): its rocks close all the way round the outer end. The land end comes down in a slope (0.13 to 0.185, so that a cart can take it) to the lane, the ground or
  the quay it starts from; people, mules and carts can go along it. Where no slope fits it may still be built, and the game says that nobody can go out on it.
- **Harbour works take long** (HARB1, Adam, 30 Dec 2026: "I want it to take a long time to build the harbour and breakwall etc"). Masons lay a fixed length a sunrise: a pier 16.8 m, a quay 10 m, a
  breakwall 6.25 m, so a short pier takes 1 sunrise, a quay of 40 m 4 and a breakwall of 100 m 16. A breakwall takes three times the stone it took (6 for every 2.4 m). They work by daylight, stone by stone
  from the land end; without stone they wait. Each work has its own masons (there is no such trade yet: MASON1). A finished stretch of a breakwall or a quay calms the water at once; boats tie up at a quay
  or pier, and people walk on it, when it is finished. A **roped yard** of pegs and rope ("temporary placed building which is just roped pegs") appears by itself on open ground beside the work: carriers and carts
  bring the stone and wood there, a boat that lands some within 90 m puts it straight in, the masons fetch from it, and it goes when the work is done. The boat ramp and the dock stay as quick as before,
  or a new town could not be reached. Numbers `godot/data/harbour_site.json` (masons, yard), order of the stones `quay_build.json` (a, wall), rules `harbour_site.gd`, `works_yard.gd`, `wall_laying.gd`.
- **Boats keep out of each other's way** (v1.362): each keeps 4 m or more to the right of its course, and leaves a little later or is home a little sooner if that keeps it clear of another.
  What they catch and carry does not change. The water where the trading ship lies is always left free. Numbers `godot/data/sea_traffic.json`.
- **The gozzo is rowed by a man with a child in the stern** (v1.368, approved by Adam 24 Dec 2026). Each boat has its own hours and is home at the very second its fish lands. Whoever is at sea
  is not ashore as well. It is the standard for all boats: hull, wood and paint must bear looking at close up.
- **The tartana and the leudo (T1, 25 Dec 2026; hulls, paint and deck gear approved by Adam from their pictures: keep them).** Built like the gozzo, real planks and worn paint. Tartana: blue with
  pale trim, one tan lateen sail, a jib on a bowsprit, nets and poles on deck. Leudo: pale with green trim, red inside, a mast that leans forward, one pale sail, a bare deck that shows only the
  goods really aboard. At a berth the yard is down and the sail rolled on it; hauled out, a boat leans with the beach on rollers and props. Numbers and colours: `data/big_boats.json`.
- **They sail (T2, 25 Dec 2026).** One wind for the whole game (`data/wind.json`), blowing the way the big waves run; everything that is to move in the wind asks `scripts/wind.gd`. Tied up = sail rolled up and nobody
  aboard, always. Under way the sail lies on the side away from the wind, the boat leans a few degrees, one man steers and one works the rope; a turn through the wind lets the sail hang slack and fill on the other side; a short wake
  of foam follows. Drawing only: courses, hours, loads and prices never ask the sail.
- **Slow until the sail is up (SAIL1, 31 Dec 2026).** Adam: "ships are slow until sail unfurled". Pushed off or under oars a boat makes about a quarter of its speed; as the sail opens it gathers way; before its harbour the sail
  comes in and it creeps to its place. Every kind with a sail, the sailing gozzo (whose sail now goes up and down too) and the trading ship as well. A trip takes as long as before, so the boat is a little faster under sail; on a very
  short way it creeps less slowly. Numbers: `godot/data/sea_speeds.json` "sail"; rules: `scripts/sail_pace.gd`.
- **Where lanes, piazzas, quays and steps meet** (KA3, 27 Dec 2026, being built). One record (`scripts/meets.gd`) knows every such place, so both sides see the same opening. A lane comes level by itself to a piazza, quay or
  lane it joins, up to 0.6 m; more than that is one flight of steps before the edge. A lane whose side only brushes past a piazza keeps its own height. **A house keeps the floor it was given when its plot was approved**, whatever the
  lane before it does later. Where two of them meet at one height nothing stands between them, no stones, no wall, and narrow slivers are paved over; a few fingers of difference is a flat slope. At a drop
  there is one wall, and it ends in a block at each corner of an opening. Down to a quay there is one flight of steps in one place, whatever touches the quay there (along a long edge another one after 12 m); a ramp the player made stays.
- **Earth beside steps and lanes** (KA3, 27 Dec 2026, Adam's photo: "make dirt softer and slightly more natural"). Where the hill stands over the edge of steps or of a lane, it is not drawn over the paving any more: it is
- **The seam between two floors** (KA3, 27 Dec 2026). Where a piazza is open to a lane or a quay at its own height, its slabs run out among the other's cobbles over 1.25 m, ever fewer, so that no line shows where one floor ends (`meets.json`, `seam_wide`, `seam_from`).
- **The road tool catches on edges** (KA3, `scripts/road_tool.gd`). A road that is drawn towards a piazza or a quay ends at its edge: anywhere up to 2.5 m before it, or inside it. The preview lies as the road will lie, with the opening, the two corner blocks and the steps, and says "Joins the quay, level." or "Joins the quay, 4 steps down." No road goes across a quay or through the sea.
- **Yard walls stop at paving; narrow gaps by the sea are paved too** (Adam, 27 Dec 2026, N8 and N29). A house's back yard wall ends where a piazza, a quay or a lane begins. A gap beside a quay that is narrower than 1.2 m is paved even when its end is open to the sea; a wall closes that end.
  cut away there and a small bank of its own earth, 0.65 to 1.7 m wide, runs from the ends of the steps up to it, with gravel in the seam, a few loose stones and dry tufts. The ends of the steps are a little uneven. Narrower or none
  where a house, yard, wall or paving is near. It never lies on a tread, nothing grows on it, and a terrace wall cannot be built on it. Looks only (`scripts/steps_bank.gd`, `data/steps_bank.json`).
- **Bare ground between houses is filled by the player** (N14, N15, Adam, 28 Dec 2026): a small pocket with pots and a bench, fishing gear or a lemon tree; a larger gap with a cobbled court, a lemon garden or a
  vegetable plot. By the sea the shore is a gap of its own, up to about 1 m from the water and never in it, with seaside fillings only: a net yard, benches, fishing gear (Adam, 30 Dec; before that nothing within 6 m). Only for the looks, except the vegetable plots (next point). What stands round the gap decides what is offered first and which pieces are used. The game makes the level floors, low walls and steps.
- **Vegetable gardens feed people** (VEG1, 30 Dec 2026): every vegetable plot in a gap and the garden of the cottage with its cistern. The cottage's family tends its own; a plot in a gap is tended by the nearest home,
  beside its own trade, one garden to a home; with nobody near there is no harvest. A crate a sunrise for every 60 m², two at most, half in winter. The family eats first, the rest is sold at the lemon stall.
  Fish stays the backbone: with every gap filled vegetables were 4 to 7% of the food eaten (measured in two large towns); they should never be more than about a third. Numbers: `gardens.json`.
- **A vegetable plot helps the houses nearest to it** (DEMO-VEG, 3 Jan 2027, Adam: "Veg plots remove the need for 1 food from nearby houses (limited by plot size)", "not too generous just a little boost like manor lords chicken coops"): a tended plot counts as one kind of food (vegetables) for the families of the nearest houses within about 25 m, one house for every 40 m² of plot, one to three, one plot to a house. It helps the needs two and three kinds of food only: every family still has to eat, and to find its other kinds at the stalls. Numbers: `gardens.json` help.
- **A placed building stands halfway up its slope** (N26, Adam, 27 Dec 2026: "Yes, add it"): its floor is halfway between the lowest and the highest ground under it, the hill behind is cut away and held by a low
  stone wall, and in front it stands on a walled stone terrace with steps or a level way in. Churches, the kiln, trade post and outpost keep their own ways. Ground he has planted is never paved over.
- **A boat ramp stands out over the water** (KA5, Adam, 26 Dec 2026: it had "gone too far over road and into ground area"). Its flat part, with the winch, ends about at the water's edge and its slope begins 2.5 to 5 m
  further out; a road behind it is met, never covered. On a quay it starts at the quay's edge. Older ramps move out once when a town is loaded, their boat with them (`harbour.json` slipway.out).
- **Ramps are washed by the sea** (v1.331): each wave runs up a boat ramp and drains back on the sea's own clock, leaving wet stone that dries. Looks only.
- **Farm terraces are pale dry-stone walls holding level soil** (v1.333; bolder since v1.367, chunk D2). Adam, 26 Dec: he likes the new walls but wants them a little weaker and blended into the landscape a little more. So: single stones in level rows,
  half as light again as the soil and leaning to its colour, a heavy top row only a little paler than the face, big stones along the foot, soft shade on the ground beside them, earth and grass creeping over top and foot in
  places, less contrast from afar, and a boulder or two where a wall ends. Single vines on stakes in broken rows.
  Looks only; which ground is terraced has not changed.
- **Bare rock is cracked grey stone with ledges** (v1.334): a drawn skin over the steep ground, made beforehand. The height map and all rules read the same land as before, and the rock sinks away where people build or tread.
  (v1.366, approved by Adam on 24 Dec 2026) **The cliffs are one solid mass, not a heap of boulders**: big slabs that lean, parted by long slanted cracks that run side by side over a whole cliff; broad smooth
  faces beside rougher ones; warm grey with streaks that run down it; bushes in the cracks and over the top edge; broken rock only at the foot. Where rock ends it goes over into grass, soil and stones.
  Looks only, on all four islands; `tools/cliffs/` makes them.
- **The poorest houses on Capraia are bare honey stone** (v1.322 to v1.324): close-laid stones with filled joints, big corner stones, and a foot, chimney and roof edge that get better
  with wealth. Other islands keep their own stone colour. Looks only.
  (v1.378) The same honey stone stands under houses of every level and makes their outside stairs, on every island.
- **Outside stairs in a mix** (X1, v1.396, the look Adam picked): about half of a town's outside stairs are worn slabs on a solid stone side with an aged iron rail, the rest plain. A door more than 1.7 m up always has a rail, one under 80 cm never.
  They keep clear of the lane's middle, other doors and windows; an upper door is made only where its stairs have room. **A low step** (X2, v1.397) is one to three rows of worn honey stone that face the lane and go round both ends. `data/door_steps.json`.
- **Painted houses sit in the ground** (V10, v1.417): a low uneven stain of damp on the wall, brown soil and a little grass along the seam, earth and gravel in the yards; nothing on a quay. `data/soft_foot.json`.
- **The houses' foot, second part (Y3, 26 Dec 2026; Adam agreed with the direction, his look at v1.433 in the game is still to come).** Adam, with a target picture: no drawn line where wall and ground meet; an uneven stain of damp, small weeds, sand between the outer stones. The damp is a hand high at most places and
  knee-high at some. Where paving ends at open ground, the trodden ground itself lies in the joints, then over the low stones. Lanes with edging stones keep them; piazzas, quays and steps stay clean. `scripts/sand_edge.gd`, `data/soft_foot.json`.
- **The hill is dry grass, spiky shrubs and half-buried stones** (v1.325), thick near the camera and painted further off. **Plaster is weathered** (v1.326), most on the poor houses.
- **Painted walls show the brush** (BRUSH1, 30 Dec 2026; a priority of Adam's: he called the trial "absolutely amazingly incredible"). Strokes of a broad lime brush laid criss-cross, and a wall that is not quite even; a little lighter where the lime
  lies thick. Every house has its own hand from its seed: which way, how broad, how deep, how the two ways are shared out; deeper on worn walls, finer on rich ones. On side walls, chimneys, chapel, churches, stable, lighthouses, boatyard and dockhouse
  too; not on stone, brick, frames or corner stones. Colours and the wall's light on the whole stay as they were. One baked picture, looked at twice; gone where a dot of the screen covers 6 cm. `scripts/brush.gd`, `data/brush.json`; Test tools "Brush marks".
- **The people are Adam's man and woman** (v1.335): one model each, dyed in six colours of cloth. Children are the same figures, smaller. Beyond 20 m a light copy is drawn.

Built in **stages**, each unlocking bigger boats:
1. beach;
2. slipway;
3. breakwater;
4. quay.

- **The open sea has wind on it (Y5, 26 Dec 2026).** Adam: "it still looks a bit like a soft cloth". Out at sea the wind lies on the water in large patches that drift with it: small sharp waves, white caps in groups, short streaks of sun; calmer, darker water between them. The big waves keep their height and way, so boats ride as before. Numbers `data/water.json` open.
  **The camera never goes under the water:** it stays 1.6 m above the highest crest that can come by.
**The sea at the shore (V14, 26 Dec 2026; Adam approved it the same day):** the swell comes in as single waves, one every 6.8 seconds: a small sea, not surf. They turn to face the beach, break in some stretches and not in
others, run up the sand and draw back. Coves, the lee of a headland and the water behind a breakwall or quay you build are calmer (how calm is also the rule for unloading: "Calm water" below). When a wave comes is looks only: berths, depths and where you can build do not read it.
**The foam (N2, 28 Dec 2026, after Adam's twelve stills in `docs/reference/beach-foam-2026-12-27/`):** on open beaches a wave turns white first beside the rocks, then along its whole length: one thick, lumpy front that slows down near
the beach, tears into long holes behind it and leaves a thin line on the sand; each rock in its way gets a collar of foam, and a web of threads that stays on the water. Coves and harbours keep the calm above. Numbers: `godot/data/water.json` fronts.
Every boat that moves leaves the same kind of wake, a small one behind the small boats.

**Where boats lie (v1.327):** one harbour master gives every boat of a town its place, and both the rules and the drawing ask it.
Gozzi go bow in, side by side; tartane and leudi alongside in deeper water. When a pier is full: another dock, pier or quay in reach,
then an empty beach, then neat rows of buoys in calm water. Cargo boats are never drawn up on a beach. Boats keep their place until
something is built or removed. Numbers: `godot/data/mooring.json`.

### Out of scope

- Erosion and landslide mechanics.

## Playability over realism

**Rule: realistic from the postcard view, simplified wherever you play.**

**Simplify:**
- Wider lanes (about 1.5–2× real width), compressed distances, fewer and slightly
  chunkier buildings than reality, and smoothed small terrain bumps.
- Exaggerated windows and shutters, and slightly more saturated colours, so the town reads
  well at a distance.
- Paths in a lighter stone so the network always reads clearly.
- **Buildings fade or cut away when they block lanes or the cursor.** This is the most
  important simplification. Archways show their lane from above.
- Toggle overlays: slope, walking effort, sun exposure.
- Compressed time: fast construction, short seasons, harvests as events.
- Abstracted carrying: a few porters and mules for flavour; goods flow along paths.
- Simple production chains: one step per building.
- A few figures represent many people.
- A friendly mix of history is fine if it looks and feels right.
- A calm, stylised sea and good weather by default; storms only as occasional flavour.

**Keep realistic:** town shape (lanes first, packed facades, terraces, stone bases),
the colour palette, and the vegetation.

## Graphics

- **Graphics are a major priority.** The current look (low-poly, pastel, flat-shaded) is
  a **placeholder**, and the final **art style is still undecided.**
- **Target: desktop browser** (PC first). Every effect still has Low / Medium / High
  quality settings, which will matter again for a later tablet port.
- **Art target:** the four images in `docs/art-target/` (see its README). Match them from
  the postcard view; simplify where you play. They read too yellow: prefer target 03's
  cooler light and blue sea. Real-world photos live in the private repo
  `adamglenwines-beep/Rio-reference` (never copy them into this public repo).
- **Textures:** a CC0 library in `assets/textures/` (see its README for recommended sets).
- **Approach:** code generates the shapes (buildings, lanes, terrain); assets supply the
  surfaces and dressing. Default look: neutral daylight, clear blue sky, blue sea; warmth
  and time of day stay adjustable. The style switcher stays, but the game is built to look
  best in the style closest to the targets (currently **Hand-painted**, the default).
- **Material system (v0.8, `src/materials.js`):** every surface comes from two GPU texture
  arrays (colour; normal + roughness). Buildings, paths and boxes use face-aligned
  projection; terrain uses triplanar. A material's own colour stays its average colour, so
  one greyscale plaster covers every pastel. Weathering (damp, grime, worn patches, sill
  streaks) and anti-repetition are built in. Every texture used is logged in `ASSETS.md`.
- Reference mood: Riomaggiore, Manarola and Vernazza for form, and Burano and Lake Como
  for colour and mood. Expect saturated pastel facades, green shutters, grey slate roofs,
  dry-stone terraces, and blue-green water.
- **Rendering rules (v0.9):** one render path per frame; the shadow map is redrawn only
  when something that casts a shadow changes; **Auto quality is patient** (it judges
  2.5-second windows, needs several slow windows to step down, half a minute of smooth
  running to step up, and never changes while the camera moves); plants have a per-quality
  budget and shrink away with distance.
- Visual decisions so far: nearly flat slate roofs; tall narrow houses; waterfront houses
  on rough stone bases with arched boat stores; stone stairs and paving.
- **Openings have real depth**, never flat stickers: boat-store arches are recessed in a
  thick stone frame, mostly closed by weathered timber double doors, a few open onto a
  vaulted store with a boat or nets inside; lane archways are vaulted passages.

- **Graphics settings (GS1, Adam 28 Dec 2026):** Menu, Graphics. Ready-made levels (Low, Medium, High) and "As now", which is the game's own look and what everybody
  starts with; below them every single thing. Kept for the computer, not in the saved game. A new effect that costs the graphics card gets its own row there (`data/quality.json`).
  A lighter setting may make the picture simpler, never the town's rules.

**Style test (v0.7):** three candidate styles can be switched live in ⚙️ Settings —
Clean low-poly, Soft stylised, Hand-painted — plus a Warmth control (cool / neutral /
warm). Default: neutral midday with a blue sky and sea. Comparison grids are in
`docs/progress/style-test/`. The final choice is still the user's to make.

**Strong yes:**
- Interior mapping for windows (fake rooms, some lit warm at dusk).
- Ambient occlusion and contact shadows (since v0.12 baked, not screen-space: see Light).
- Bloom.
- Antialiasing.

**Adapted:**
- Planar reflections for the harbour water.
- Terrain and per-building shading baked as buildings are built.
- Cheap distance sea haze, plus particle chimney smoke (not volumetric).
- One well-fitted shadow map (cascades optional).

**Skip, or later:**
- Real-time global illumination. Fake it with sky light, baked shading and a warm bounce
  colour.
- Full PBR.
- Parallax occlusion (maybe later, for cobbles).
- DLSS/FSR. Use lower-resolution rendering on weak devices instead.
- Subsurface scattering, and hair and fur shaders.

**Status:** the first graphics pass below is in (quality presets with Auto and resolution
scaling; time of day; antialiasing; bloom; soft shadows with baked AO on all presets (SSAO on High
until v0.12); harbour reflections on Medium/High; distance haze; interior-mapped windows
that light up at dusk). The houses' shapes and colours are unchanged.

**Suggested first graphics pass, in order:**
1. antialiasing;
2. bloom;
3. soft shadows and SSAO;
4. harbour reflections;
5. distance haze;
6. interior-mapped windows.

## The first playable (built 10 Dec 2026, Godot v1.56 to v1.60)
The rules the game is played by today. Every number is a first guess, kept in `godot/data/`
(`play.json`, `trades.json`, `coin.json`, `households.json`) for Adam to tune.
- **You start with an empty valley by the sea and 100 coin.**
- **Lanes are drawn by hand** and are free. Plots appear beside them as outlines.
- **You approve plots with a brush.** Families build only on approved plots.
- **An approved plot is fixed (v1.173, 14 Dec 2026).** Once approved, a plot is stored with the game: its
  outline, the way it faces, its town and its own id. Lanes added, deleted or moved, a piazza raised or
  enlarged, or a building placed nearby never move, reshape, turn or empty it. Only unapproved plots are
  planned again. Deleting the lane a built house faces leaves the house standing.
- **How a piazza looks (v1.292 to v1.296, piazza look plan).** A levelled piazza's retaining walls, kerb and steps
  are built of separate stones laid in rough rows, each its own size, tilt and colour, a quarter the island's own
  stone. The floor is slabs (or cobbles), every stone a little different from the next, with more earth between the
  stones at town level 1 and clean joints at level 5. The floor is darker and weedy at its edges, worn pale from each
  entrance to the well, and frays into the ground where the piazza lies on a slope unlevelled. All of it is drawing:
  the piazza's rules (outline, height, entrances, reach) do not read any of it. Numbers in `data/piazza_look.json`.
- **What stands on a piazza goes up and down with it (v1.356).** The well, the market stalls and a shrine on it stand on the piazza's level, whatever it is raised or
  lowered to, and stay reachable (`data/levelling.json` `stands_within`).
- **People walk on the steps that are drawn (v1.358).** `PlotField.walk_y` gives the height to stand at for every kind of ground: paving, a piazza's flights, a lane's treads,
  a quay and its steps, a boat ramp. The flights' shape comes from one list (`pad_stairs`) that both the drawing and the walking read.
- **No pot plants on a piazza (v1.355, Adam: clutter).** None on its paving, its steps or round its well. Pots stand at house
  walls, on sills and balconies, and at shop fronts.
- **A piazza is open ground (v1.175).** People and carriers walk straight across it; lanes at its edge, doors
  on its edge and everything standing on it are joined across the paving. It is not a lane: no plots come
  from it. A door or building joins every separate lane within reach, not one point. No lane may be drawn
  across the paving (v1.176); a path may start or end at its edge.
- The ground inside a block of lanes is left as the island's own ground: no paving, no levelling (v1.178).
- **Paving runs from a house's front and sides, never its back (v1.188).** A lane drawn behind a house later does
  not turn its back into a front and paves nothing there; the ground behind a house stays the island's ground.
  Only a plot planned to run through from lane to lane has a front on both.
- **A tool counts only when the player can reach it (v1.192).** Every placeable thing must be named in
  `play.json` `services` to appear in the Build menu. A chunk that adds a player tool is tested by sending
  mouse and key events through the real menu (`--b5test` is the pattern), never only by calling its function.
- **Land routes use roads and carts (v1.196).** A route by land between two towns follows the drawn lanes and
  cart roads; open ground counts as rough going. Where a way with no steps joins the two ends the load goes by
  cart, and it may change carrier at a store house on the way. The sea stays the better choice for anything
  long or over rough ground.
- **The store house is the changeover (v1.195).** Goods may come to a store house by mule or porter and go on
  from it by cart, wherever a way with no steps joins the two. Since O11 each crate really lies there in between.
- **Cart roads (v1.194).** A second road tool draws a cart road: a lane that never gets steps. It may climb
  1 m in 5 m at most and may not sit on a hillside steeper than 0.35; no ledges are cut. The ground is shaded
  green / amber / red while the tool is picked. Numbers in `data/cart_roads.json`; method from
  `tools/island/cart_road_map.py`.
- **What grows on the hills (X3, 25 Dec 2026, Adam's approved mock-up).** Low plants of the Ligurian coast instead of spiky clumps: mastic, myrtle, rock rose, rosemary, spurge, broom, everlasting,
  thyme, straw tufts, now and then an agave. Few and in groups, with bare slope between; never on lanes, houses, plots, cliffs or boulders. They cast shadows and, for now, stand still. Numbers: `data/hill_plants.json`.
- **Showing a good on the map (X4, v1.401).** A trip's line starts where the goods really start (fish: at the boat's landing
  place) and stops at the door of where they go. Trips that share a lane are one line, two directions side by side; the line
  lies on the ground and shows faintly through roofs; a white line goes round a building in use; numbers never cover each
  other. The colour says how hard the carry is: green easy, yellow long, red hard. Drawing only; numbers `data/track.json`.
- **Who carries first (v1.193; live since O11).** When there are too few carriers they take food first, then building
  materials, then everything else; the player cannot change it. A family's own hands and locked mules are outside the order.
- **Mixed loads (O6, Dec 2026).** One trip may serve several places: 4 fish for one stall, 4 lemons for the next, 4 salted
  fish for a third. The place in most need leads; then each stop gets what it lacks, then what still fits. At most 3 stops,
  in the order that makes the round shortest, and a stop joins only if it costs at most a third of a trip of its own (people:
  next to nothing). The other way too: a town's mule empties several makers' doors or boats on its way to a store house.
  A cart shows up to three of its goods lying in it; a mule's packs look alike whatever is in them.
- **Mules: a pool, plus locks (v1.191).** Mules roam to any job by default. The player can lock a mule to one
  building (a store house, a stall, a maker's house), as Manor Lords does with oxen: it then carries only that
  building's goods, in or out, even when idle.
- **A second spring near a town (v1.190).** A town is defined by its water source. A well placed on a spring near
  a town (80 m, same island) is the player's choice each time: a second well for that town, with its own
  piazza and water but no new purse, name or book, or a new town. Its piazza counts in the town's total.
- **Town level counts all the town's piazza space (v1.189).** The piazza area a town level asks for is the total of
  the main piazza and the piazzettas, not the largest one. The "built round" test stays on the main piazza.
- **A piazzetta is a market of its own (v1.187).** Stalls placed on it by hand serve the houses in reach of them,
  and the piazzetta has its own list of how much of each good it may sell in a day, separate from the main
  piazza's. This is how houses far from the main piazza are fed.
- **Piazzettas (v1.186).** A small square drawn by hand as a rectangle anywhere in a town: levelled, walled where
  the ground is cut, paved, paid for in coin and stone by its town, and lined by plots like the main piazza. It
  goes beside houses, never over them: no house is moved, cut or lowered a level by one.
- **Piers are drawn like paths (v1.198).** A pier is drawn in one straight line with two clicks, from the shore or
  from a dock or pier already there (straight on or at a right angle: L and T shapes). Its length snaps to whole
  kit pieces. It costs wood and stone by its length and part comes back when it is taken away. Docks and piers
  joined to each other are one harbour of their town. Boats steer round piers. The old fixed dock stays as a
  quick option and can be extended. Quays are left for a later town level.
- **Berths and water depth (v1.199).** A longer pier holds more boats: a harbour has one berth for each stretch
  of free deck side. A boat with no free berth waits a day and is not lost. Bigger boats need deeper water at
  their berth (gozzo any water, tartana 2 m, leudo 3.5 m), so a harbour in a shallow bay must build its pier
  further out before a big boat can call. While the Pier tool is picked the water is shaded by depth. A pier
  built out from the shore is a town's harbour when it has no fixed dock. Routes from an old save are never
  stopped by depth.
- **The dockhouse stands on a pier (v1.200).** It is placed on a dock or pier, at its end or against a side,
  never on the shore. It is the harbour's fixed point: when a town has one, its boats (routes, founding,
  outpost, the trade ship) come and go from beyond it, and carriers bring their goods to its pier's landing.
  A harbour with no dockhouse uses the far end of its first dock or pier, so a young town is not stuck. A
  dockhouse from an old save stays where it is and counts. Quays are left for a later town level.
- **Changing plots by hand (v1.204).** The planner suggests; the player may change a suggestion before
  approving it. Pick first, then choose: click suggested plots to pick them, drag a corner of a single one,
  merge several neighbours into one, delete (the ground stays bare until plots are asked for there again),
  undo, approve. Only plots with no house and no approval can be picked; approved plots stay fixed for good.
  Hand-made plots keep the planner's own limits (their own numbers in data, so they can be raised later)
  and may not cross a lane, a piazza, a building or another plot. Drawing a plot from nothing, changing an
  approved plot and curved edges are left out on purpose.
- **Drawing keeps to its share of a picture (V3, v1.400).** A change draws again only the island it stands on, and long work goes on over several pictures (`scripts/pace.gd`, `town_marks.gd`;
  `data/play.json` "spread"). Whatever a drawing depends on must be in its key, or it stays old. No rule waits for a drawing. `--wholetown` draws all anew each time, for comparing.
- **Nothing is painted that cannot be seen (V2, 26 Dec 2026).** The soft dark in corners fades out from 150 m and is no longer worked out from about 200 m; the sky's light on the town is made anew once a second while no sky shows. The game tells Godot the edge smoothing it really uses, so drawing programs are ready before they are needed. Numbers in `godot/data/less_painting.json`; `--allpainting` is the old way.
- **The freeze log (v1.216).** A measuring tool, not a rule: the PC build writes a line for every slow frame and one
  a minute to a file in the user folder (Test tools opens it). `data/freeze_log.json`.
- **The osteria house (v1.215).** A house that touches a piazza or piazzetta can be an osteria: it pours
  wine like the osteria building, its own family keeping the inn, with tables, an awning and pot plants
  on the paving in front.
- **The olive press is a house (O2, 28 Dec 2026; Adam: "actually just make it a new house type for now").** No building of its own:
  its button stays among the placed buildings and starts choosing a house (40 coin, half back). One press house serves three grower
  families and its own family works it. A board, a stone mill, a screw press, jars and mats show it from the lane, clear of doors
  and lane. Numbers: `godot/data/press_yard.json`.
- **Roof colour (v1.271).** Clay roofs are a little paler and softer than the first tiled roofs (same hue).
- **Shop fronts (v1.266, plan OS).** Each osteria looks a little different. The game chooses its front from the
  house's wall that faces the paving, the space in front and the house's level, with a little chance: always an
  arched tavern door (with stone steps up if the floor is above the paving) and a sign; then, as they fit, an
  awning, the long signboard, a hanging grape sign, lamps, wooden tables with benches, barrel tables, barrels,
  wine jars and pots. Rough at level 1, smart at level 5. The choice comes from the house's place, so it stays
  the same until the house moves up a level; a town's osterias avoid each other's signs, awning colours and
  main furniture. The rule is general (data/shop_fronts.json), for other shops later.
- **Anchovies and night fishing (v1.214).** Anchovy grounds lie off the coves; an anchovy family on a
  shore plot near one fishes at night from a gozzo with a lampara and brings its catch, a food of its
  own, to the anchovy stall at dawn.
- **A gozzo is rowed (H1, 24 Dec 2026).** A man rows it out and home with a child aboard, in time with the boat's own speed; while it
  fishes he rests on his oars. At its place it lies empty, the oars laid inside. Each house's crew has clothes and a pace of its own.
- **He throws the net (H2, 26 Dec 2026; Adam: "try 5 is a pass").** At the fishing place the man lays in his oars, stands, throws a round net and hauls it in hand over hand; the crate fills with each throw; neighbours never throw together.
  Drawing only, and only at the normal speed (a throw takes about 35 seconds). A boat does not leave with its net in the water. Rules `godot/scripts/net_throw.gd`, numbers `godot/data/net.json`.
- **A better berth saves time (Y2, 26 Dec 2026).** Adam: "that gives incentive to build. Fish doesn't unload until boat berthed". A fishing boat's catch is ashore only when it has berthed: at once at a pier or dock, after 9.5 seconds at a quay, 16 on a boat ramp, 20 on a beach, steep or gentle. It is a rule of the town, at every speed. Measured: an established town gets the same fish all the same; only a small young one feels it. Numbers: `data/berthing.json`.
- **Boats lie quiet at a berth (Y1, 26 Dec 2026; Adam approved it the same day).** Adam: "what jumped out was how much the boat was rocking". A boat that is tied up takes part in three quarters of the water's rise and fall, and leans only a little and slowly; at sea it rides the waves as before. Numbers: `data/water.json` bob.berth.
- **A rope tossed on to a bollard (T5, 26 Dec 2026).** A fishing gozzo with its berth at a quay and a bollard in reach glides in, its man takes the coil from the foredeck, tosses the loop over the stone, pulls in hand over hand and makes fast; that rope is the mooring rope. Home at the same second as before; only at the normal speed.
- **The bigger boats toss their rope too (26 Dec 2026).** When a tartana or a leudo comes alongside a quay with a bollard within reach of her bow, one of her own crew does the same movement from her deck, and that rope stays her bow rope while she lies there. He fades out at his post and in at the bow, and back the same way. No bollard in reach, a pier, a buoy or a fast game: she is tied up as before.
- **From the boat on to the quay (Y8, 26 Dec 2026).** At a quay or pier the crew fades away in the boat and fades in on the stone with the fish in hand, half a second, inside the berthing time. At a beach or a ramp they step out in plain sight. `data/berthing.json` fade.
- **Boat ramps and bollards after Adam's pictures (Y6, 26 Dec 2026; first version).** Single worn stones between rows of big blocks, two timbers, a weedy wet foot, iron rings, a trestle winch; one kind of stone bollard with a waist everywhere. In the island's own warm stone. Looks only. `data/boat_ramp.json`.
- **In a pause the sea stands still (Y7, 26 Dec 2026).** Everything about the water goes by one clock, `Sea.now()`, never by the shader's own time. **The inside of a boat is dry (Y11):** the sea and the foam are told how each hull really lies, on waves, ramp or beach.
- **The tartana works a net from two poles (T3, 26 Dec 2026).** At its fishing place it lies side-on to the wind; two men put a net out between two poles, haul it in, and heave a bag of fish over the rail; the fish run out on the deck and into the crates. Two families are aboard and the same people carry the catch ashore. Drawing and people only: the day's catch, hours and coin are unchanged. It is a thing to come close for: from the usual height only the boat lying still is seen. `scripts/tar_net.gd`, `data/tar_net.json`.
- **The leudo unloads with its own mast (T3, v1.419).** A rope from the leaning mast lifts one board of goods at a time between the closed hatch and the pier; one man hauls, one hooks on, one stands ashore with a line and crosses on a plank. The trading ship does the same at the dock's end. At night nobody is on deck. Looks only: hours, loads and coin are unchanged. `godot/scripts/hoist.gd`, `godot/data/hoist.json`.
- **They pull the gozzo up (P2, v1.420).** A gozzo that lives on a beach runs up bow first; man and child climb out, he pulls at the bow, the child pushes, and it moves only while they heave. On a boat ramp he winds it up with a hand winch, without stopping, in one even pull (Y13, v1.440). In the morning they push it down. `godot/scripts/beach_haul.gd`, `godot/data/beach_haul.json`.
- **The sailing gozzo is the rowing gozzo with a mast (T4, 26 Dec 2026).** One hull for both (`kit/props/gozzo/`); colours by owner and number from the fishing boats' list, the same with the sail up, rolled up and tied up. Measures and look in `godot/data/sail_gozzo.json`.
- **A fishing house's boats are its upgrade (v1.213).** Level 2 needs a free gozzo; levels 3 and 4 need a
  boatyard and a berth deep enough for a tartana (2 m), which the boatyard builds as part of the cost; the old
  gozzo is broken up. A drop turns a tartana back into a gozzo. (Adam, 17 Dec 2026: the fishing house's
  bigger boat is a **tartana**, not a leudo; the leudo stays the big trading boat on routes.)
- **Tartanas and tuna (v1.212; tartana since v1.249).** A fishing house reaches level 4 at most. Its boats follow its families:
  1 gozzo, 2 gozzos, 1 gozzo and 1 tartana, 2 tartanas. A tartana catches 10 fish and 5 tuna; tuna is its own
  food, sold at the fish stall. `fleet` in `data/trades.json`.
- **The tuna run (30 Dec 2026, TUNA1).** In spring weeks 2, 3 and 4 and in the first week of summer a tartana brings 7, 10, 10 and
  7 tuna a day, because off Liguria nearly all tuna come from April to June (a published count at the net of Camogli:
  `docs/research/README.md`, 4). It is a gift, never a loss: in every other week it is 5 as before, and nothing else depends on the
  season because of it. A small tuna stands beside the season in the top bar, and the town's book tells it once a year.
  `fleet.run` in `data/trades.json`, rules in `scripts/tuna_run.gd`.
  First built as 10, 15, 15 and 10: in the scripted game coin then lay about for 36 days (12 allowed), so it was made smaller.
- **Fishing families feed themselves quietly (v1.211).** A gozzo's catch of 5 is what is left over for
  the stall; the family's own meal is caught and eaten besides and is not shown. The chain screen shows,
  for every good, what is left over after the makers' own use (its market box counts them in since NUM1, as the Production list does). `own_quiet` in `data/trades.json`.
- **Cliffs cannot be crossed by land (v1.210).** No lane can be drawn over ground steeper than 1.2 m up
  per metre, no land route or carrier's way crosses it, and a spring with no land way from the founding
  town is founded by boat, like one across the sea. So Gorgona's two plains are two towns that trade by
  boat only. Numbers and words in `data/plots.json` (`lane.cliff`) and `data/haul.json` (`cliff_grade`).
- **Gorgona, the fourth island (ground made in v1.209; in the game since v1.210, at (-40, -560), 561 m
  north-west of Capraia's middle).** From Adam's sketch: mountains
  nobody can cross (since Y10, 26 Dec 2026, half as high as at first: tops up to 46 m, a wall of rock along both plains), a small plain and a big plain with one spring each, joined only by
  sea, level 1 resources only, and room for about two thirds of what Capraia holds. `tools/island/ISLAND4.md`.
- **Cisterns (v1.208).** A cistern is a rainwater tank: it needs no spring, costs coin, stone and lime, and
  feeds the 8 nearest houses (by walking effort, within a well's reach) that no well reaches. Those houses
  have water but stop at level 2: a hill pocket of woodcutters or quarrymen can live on rainwater, but a
  home that is to rise further needs a well. The water line opens round a cistern for as many plots as it
  can still feed. Numbers in `data/cisterns.json` and `data/coin.json`; rules in `scripts/cisterns.gd`.
  Not yet: cisterns running dry, seasons.
- **Country cottages (v1.217).** Adam, 15 Dec: round a cistern stand country cottages, not plots fitted to the lane. They
  are fixed models that come up by themselves as families arrive, up to what the cistern feeds, and stop at level 2,
  also when a well reaches them later (Adam, 30 Dec); new ones come up only where no well reaches. With plots in hand the ground
  no well reaches is grey with lines; with a cistern in hand green = homes can come, yellow = too far from the market. A
  cottage is otherwise a house like any other. Numbers in `data/cottages.json`; rules in `scripts/cottages.gd`.
- **A placed building on a plot of four corners (YARD1, Adam, 30 Dec 2026; three to try).** "Exactly like Manor Lords, with
  size affecting what gets into the plot (no 2nd house though, just decorations)." For the chapel, the store house and a country
  cottage with a cistern of its own there are two ways to build: the building only, as before, or four clicks round a piece of
  ground. The building does and costs the same; the ground round it is levelled in terraces with steps, walled, and furnished: a
  churchyard with cypresses, a working yard, a kitchen garden with basil in the row nearest the house and fruit trees above it.
  A larger plot gets more, and costs a little coin and stone for each square metre. **For looks only:** no second house, no
  goods and no bonus from it. The cottage stands only where no well reaches, and its cistern is for that home alone. Numbers in
  `data/own_plots.json`; rules in `scripts/own_plot.gd`; the tool in `scripts/own_plot_tool.gd`. The other placed buildings
  follow, or not, once Adam has tried these three. (Since DEMO-STORE the store house on a plot is the exception: its yard holds goods.)
- **Stores in four sizes (DEMO-STORE, Adam, 2 Jan 2027).** Small and Medium = a **store yard**: four corners, no building, its
  space from its area (Small up to 25, Medium up to 100). Normal = the store house placed alone, as before. Large = the store house
  on a plot: its building for any good, and its yard adds outside space. Outside, Adam's rule: "it should only hold materials or
  goods that could realistically be stored outside (eg not Cheese or fish, but stone and wood ok)": stone, timber, tiles, clay,
  firewood and pottery. Everything else needs a roof; a yard refuses it, and its card shows a little store house crossed out.
  Numbers in `data/store_house.json` (outside, yard); rules in `scripts/store_rules.gd`. Random sheds and piles in a yard: version 2.
- **Goats and cheese (GOAT1, Adam, 30 Dec 2026: "CHEESE!!!").** The fourth building on four corners is a goat pen, and it has no other form. Its ground is **not**
  levelled: it may lie where the other three find it too steep (about a metre up for a metre along). A dry-stone wall follows the hill, with a gate of slats that opens for whoever goes through; a low shed stands on a small
  level floor with a trough and hay, and there are rocks to climb on. One goat for about every 40 m2, three to twelve: they graze, walk, climb, lie down at noon and spend the
  night in the shed. A house within 70 m can be a **cheesemaker's**: one family to a pen, a crate each sunrise for every four goats, its own meal out of that. **Cheese** is one
  more kind of food, sold at the bread stall; it never spoils, does as the delicacy of level 4, and the trading ship pays 1 coin for it. Numbers in `data/goats.json` and
  `data/own_plots.json` (`goat_pen`); rules in `scripts/goats.gd`, `own_plot.gd` (`_pen`) and `goat_herd.gd`; drawing in `goats_view.gd`.
  The look is Adam's sheet of 31 Dec 2026: four coats mixed in every herd (brown with dark legs and back, grey, cream, brown with white patches), a shed of rough honey stone with a
  slate roof, a trough of one worn stone block, one plain heap of hay, pale round cheeses. Goats leave no bush and no tree in their pen, only short grass. No kids yet. The pen's
  card says how many goats, whose they are and how much cheese.
  A gate needs free ground behind it and never stands on a short jog of the plot's edge ("No room for a gate."); where a pen is cut in two by rock or a bank, the goats keep to the part that leads to the shed.
- **The water line (v1.207).** Houses need water in reach, so the planner suggests plots only where a well
  or second well of the town is within the water need's reach along the lanes. Lanes may run further; they
  get no plots there. Built and approved houses are never removed. The lanes show the line while a road
  is picked, the ground itself while plots are drawn or approved. Cisterns (W2) are how homes come back to the hill.
- **Two mule stables (v1.206).** The big stable (3 mules, 70 coin, wants nearly level ground) and a small one
  for steep ground (1 mule, a third of the price and upkeep, about half the footprint, ground up to 0.70 m up
  per metre). A town's mules are the sum over its stables; each kind's number is data.
- **Calm water: one answer for the boats and for the eye (BW1, 28 Dec 2026; v1.225 looked for open sea in every direction instead).** How much of the swell gets to a spot
  is one number: the waves always come from the same side, coves, headlands and the lee of an island keep some out, and a breakwall across the waves, or a quay's
  face (also the finished stretch of one still being built), keeps nearly all of it out behind it, a little less towards its ends. Below 0.3 the water is calm: no foam, no breaking waves, and boats unload twice as fast; below
  0.6 it is half sheltered, a third faster. A wall along the waves shelters nothing. The water coloured while a wall is drawn, the cards and the sea's picture all use this
  number. `data/calm.json`, `scripts/calm.gd`.
- **The harbour matters (v1.224, with live fish).** A fishing boat parks at anchor (the catch is rowed ashore), on a
  ramp, or at a berth, whichever gets its catch to the drop-off quickest; a dock with a store house beside it is best.
  Trading and outpost boats keep first claim on berths. No boat sails through a dock or pier.
- **Live fish (v1.223, switched off until tested).** Fish is in one place at a time: landed where the boat parks,
  on a load (a person 3, a mule 8, a cart 20), in a store house, on a stall or in a family's larder (one meal). Person 1
  of a fishing house carries the catch to the drop-off; person 2 of every other family walks fish home from the stall.
  Mules and carts wait for full loads. Fish spoils at the end of the day after it is landed. How it joins the daily sum:
  the daily sum still chooses the ways (store, stall, which stalls a store serves) and still feeds the other foods;
  with live fish on, a family has fish only if it ate fish from its larder at the last meal, and the daily sum spends
  no carrying work on fish (the loads do the carrying).
- **Houses are built bigger (v1.222).** An approved upgrade is paid at once, then takes about a game day: scaffolding
  stands round the house, the family lives on at its old level, and the new level and height show when the work ends.
  (From U2 the work waits until its materials have been carried there.)
- **Materials carried (v1.227).** An approved upgrade's goods are set aside and carried to the house in real loads
  (a person 3, a mule 8, a cart 20; stone takes 2 places) by the town's carts, mules and porters; the building time
  starts when everything has come. It can be called off, and everything goes back.
- **Open ground (v1.320).** A piazza is one piece of open ground: people, mules and carts cross it in any direction by the
  shortest clear way round wells, stalls, buildings and houses. They get on and off it where a lane meets it level, or by its
  steps; nobody walks through a wall. Quays and ramp landings will use the same rules. What a trip counts is what is walked.
  Nothing may be built where it would shut in a door, the well, a stall or a lane.
  A lane that runs beside the paving, no more than 1 m higher or lower, always has its own step on to it (v1.336), so
  drawing another lane never makes a walk longer.
- **A breakwall has two faces (v1.319).** Piled boulders on the sea side and round the end, an upright stone wall on the
  harbour side, flat paving on top. The game finds the harbour side itself: the calmer water, or the side of the quay it starts from.
- **Steps into ramps (Logistics, R1).** A click with the tool "Steps into a ramp" makes a public flight of steps a ramp that carts can take, and a second click gives the very
  same steps back; no cost. On a quay it runs straight out where there is room, else it turns along the back wall behind a level landing: 1 in 5, or as long as fits and never steeper
  than 1 in 4, with 1.2 m of paving left beside it, bollards counted as in the way (none is ever moved; gear in the way is laid elsewhere). Where the quay lies askew to the piazza or lane the ramp comes from, its paving is carried on over the wedge of bare ground between them. A stepped lane keeps its line and slope and may become one where it is nowhere steeper than 1 in 4. Where there is no room the game
  says why. When a ramp no longer fits, its steps come back and the game says so. Rule `godot/scripts/ramps.gd`, numbers and words `godot/data/ramps.json`.
  **R2 (26 Dec 2026):** a piazza's flight may also come down on open ground, a slope or a lane: straight on, along the piazza's wall, or at a slant to the lane at its foot. The foot lies on the ground as it slopes. People use
  it at once, carts as soon as a lane or a quay reaches its foot (the game says which). It follows the piazza when that is raised or lowered, and goes with it.
- **A breakwall's land end comes down to the ground** (v1.364) in a slope a cart can take (0.13 to 0.185), to the lane, piazza or quay within 12 m or else to the open ground, so that people, mules and carts can go
  out on it. It may start from a quay. Where no slope fits it may still be built, and the game says that nobody can go out on it. `data/breakwall.json` "land".
- **A quay, pier or breakwall can be begun before all its stone and wood are in** (W1, Adam, 24 Dec 2026: "just like Manor Lords does castles"). Only materials may be short; the coin is paid at once.
  Houses, their upgrades and what the player lets the town keep come first; the rest is carried there by the town's carriers, up to 20 of each material a day for all its sites together, the first begun
  first. It goes up from its land end, inside stakes and a rope; nothing else may be laid over it and boats keep off all of it from the first day. Taking it away gives half of what was laid back, and all of what
  was not laid yet. With enough in store too it takes the masons their time (HARB1, under Harbour). A house whose upgrade could not be paid keeps its stone and wood in the store until it can, unless it lacks lime, tiles or coin as
  well; one the player clicked then moves up by itself. `harbour_site.gd`, `data/harbour_site.json`.
- **Stone breakwalls (v1.221).** The player draws a breakwall in the sea from the shore, corner by corner (until v1.319 a placeholder
  of grey boxes for now). It costs stone by its length. Every boat sails round it; a wall that would shut a harbour in is
  refused. Calm water behind it is to make it worth its stone (W1).
- **Drawing plots by hand (v1.231 to v1.234, plot drawing plan; behind the switch "Draw plots").** As in Manor Lords,
  with as many points as the player likes. The plot tool draws a zone: points snap to lane edges, piazza edges and
  house corners (15 screen points, 1.1 to 3 m), two points on one lane edge follow its curve, X switches snapping off.
  The tick cuts the zone to the free ground for good. The game's own planner then fills it: a zone is a limit the
  planner works inside, so every planner rule holds and a zone along a whole side of a lane gets the houses Suggest
  plots gives there. Planned houses are stored with their zone and never shuffled: pulling a zone's corner only changes
  a house that no longer fits. Hammer = approve (families then build as before), bin = the ground is free again;
  plus, minus and rotate per zone; one house approved or binned on its own fixes the rest of its zone. A zone with no
  road faces one of its own sides; the hammer skips a house no lane or piazza edge reaches (any part of its front within
  2.5 m), so nobody is ever given a house they cannot walk to; when a road comes, a house whose back faces it turns its
  door to it. With the switch on, Suggest plots is hidden and no plots appear by themselves; off, the game is as v1.230.
  Built and approved houses stay either way; zones not yet approved are dropped when it is switched off.
  **One plot, one house (PLOT1, Adam, 31 Dec 2026):** the Plots tool has a second way beside this one: "ability to draw single plot. This would calculate the house that would fit the area as player
  draws or resizes". Four clicks; from the second corner on the house that will be built stands there and follows the pointer, also when a corner of the plot is pulled later. Red with a few words when none
  fits. What is shown and what is built come from the same search. A house is at most 9.6 m wide and 12 m deep; the rest of a larger plot stays free ground. R and T turn it to another front.
  Rules `single_plot.gd`, tool `single_plot_tool.gd`, numbers `data/single_plot.json`.
  **Since the review of 23 Dec 2026 (v1.340 to v1.348):** Undo never takes a home with a family in it; it takes back the rest and says so. A point catches a lane from
  2.5 m at any zoom, and a shape where no house fits stays until the player bins it (both: Claude's picks, Adam has not answered). What is half drawn (a lane, a plot, a
  quay, a breakwall) goes away when another tool is picked.
- **One walking map (v1.353).** Everything that asks how people walk uses the same remembered map, made in one place from all the facts (lanes, piazzas and their levels, buildings,
  quays, boat ramps), with one list of what makes it out of date. A new kind of thing that people can or cannot walk over adds itself there.
- **On foot from the boat (P1).** Piers and docks are part of the walking map: along the planks, over branches and bends, round a dockhouse, and from the foot over the beach to the nearest
  lane, piazza or quay. A crew steps out beside its own boat and gets back in there: on the deck, the quay, the ramp or the beach it lies at; from a buoy it comes ashore on the
  beach near it. Nobody goes through water deeper than 0.4 m, over a deck's side or through a dockhouse, on any trip: they go round. The way that takes a wet one's place goes
  through no house or building, and gives a cart no way it had not before. From a building that stands in the water they wade only to the dry spot beside it. Where there is no dry way at all
  the trip goes on as it was, and is written down. Breakwalls and boatyards never hold a boat. Rules `godot/scripts/foot_ways.gd`, numbers `godot/data/foot_ways.json`.
- **New game clears by one list (v1.342).** `new_game.gd` holds everything a new game must clear; a new feature adds itself there.
- **What stands on a piazza goes up and down with it (v1.356):** the well, a shrine, stalls. A piazza can be lowered to 1.3 m over the sea. No pot plants on piazzas (v1.355).
- **Plots only when asked (v1.220).** Drawing a road suggests no plots. The player asks for them: Suggest plots, then
  drag along one side of a lane or a piazza's edge (or click for the whole side between two junctions). Only that
  stretch is planned, by every rule the planner has; approved, built and hand-changed plots are never touched. The
  asked stretches are saved with the town. A setting gives the old way (plots along every road).
- **Fewer plots, more plots (v1.205).** With a run of side-by-side suggested plots picked, the player can
  have the same land cut again into one plot fewer or one more, of even width, as often as the width limits
  allow (4.0 to 9.6 m). The four outer corners of the run stay; walls are square to the front like the
  planner's own. Not Merge, which always ends with one plot.
- **Show a good on the map (v1.203).** After Foundation's resource tracker. Right-click a good on the top
  bar, pick it in the Map panel or press "Show on the map" on the Production screen: the good's picture
  stands over every place that makes it, holds it, uses it or is promised it, with the amount in words;
  loads on the move are lines along the way they go with the amount; anything stuck is orange with the
  Production screen's reason. One good at a time; right-click again or Esc stops it. It reads only what
  the day's rules already worked out and is made again only when the good, the day or the town changes.
- **Arrows you can read (v1.218).** The lines for a shown good follow the lanes and paving really used. Lines along
  the same stretch the same way join into one, a little thicker, like streams into a river; opposite ways sit side by
  side, each to the left of its own way, inside the 3 m lane. No number is on an arrow: amounts belong to the goods.
  A thin bright line with a pale edge and a dark outline, chevrons along it and one large head at its end. Colour says
  how quick the trip is, on the way walked, one way, metres plus climb: green under 120, yellow 120 to 180, red over
  180; a joined stretch takes the average of its trips weighted by what each carries. The places in use get a white
  outline, and a card says each trip in words.
- **Moving arrows that tell the truth (K3, 26 Dec 2026).** The small arrows glide gently along each line, the way the goods go.
  A way with goods on it at this moment is in full colour and glides; one where goods go today or tomorrow, but nothing is on
  it just now, is pale and hardly moves. They come to rest in a pause, as the sea and the people do. The lines of the foods are
  drawn from the carriers' own rules, played a day ahead (`LiveFish.flows`), never from a second reckoning: change "Deliver to"
  and the arrow points to the new place at once, while the old one stays until the last load on it has arrived. No way there:
  no arrow, but a red mark at the place where the goods are stuck.
- **One picture, one number (v1.219).** A shown good's mark is its picture and one number, how many are there now,
  as Foundation does it. A red number means something is wrong, a plain 0 is normal; red is the trouble colour. Words go
  on the building's card. The food panel says how many families have food (every kind their level asks for) and need it,
  then each food's picture and number; a food appears once any town has made it or brought it in, and stays.
- **The top bar (v1.201).** One thin row of pictures with numbers, after Manor Lords: no words, no headings.
  The town's name and level on a plate in the middle. Left of it people and needs: families with the free
  ones in green, room for more, porters and mules free of total, boats free by kind, approval, and water,
  food, fuel, faith as percentages. Right of it coin with its change a day, the building materials as what
  is spare (held less promised), a count of things that are stuck (hidden at zero), the clock, Menu and Map.
  Green = free; orange = short or missing. Each item has a short hover panel whose lines can be clicked to go
  to the cause. Test tools is in the Menu.
  Two of them are doors (FIT1, 31 Dec 2026): the town's name opens the town's own panel, a boat's number opens the dock window at the nearest dock. The small arrow beside the name goes to the next town.
- **Panels keep out of each other's way (FIT1, 31 Dec 2026).** No panel runs off the screen or lies under the tool bar; what is longer scrolls. The wheel over a panel is the panel's and never zooms the
  world. Help stands above the buttons, so that no button moves when a line of it comes. `tests/qa/panels.gd` opens every panel and checks this: run it after any change to a panel.
- **The coin explains itself (Y12, 26 Dec 2026).** Pointing at the coin shows what came in and what went out that day, line by line, town by town. What towns earn is unchanged.
- **A town with no dock is reached by gozzo only (v1.185).** Where either end of a boat route has no dock the boat
  must be a gozzo, run up the beach and loaded by porters a few units a day. A tartana or a leudo needs a dock at
  both ends. Stone and timber no longer need a dock (this drops the earlier rule that heavy goods need a quay at
  both ends), so a town can never be stuck with no stone and no way to bring any. A town with no dock can send by
  gozzo too, from its town card.
- **A town at the lowest level buys at the door (v1.184).** At town level 1 families take a good straight from the
  house that makes it, within reach of that house; no stall is needed. From level 2 on, goods are sold at market
  only. (This reverses the earlier rule that nothing is sold house to house, for the lowest level only.)
- **A market has a daily selling cap per good (v1.183).** Each town's market has a list of whole numbers: the most
  it may sell of each good in a day. No number = no limit; zero = not sold there. What is not sold stays in the
  store house so a boat route can take it to a town that is short. Set on the town card's Market tab. Today a
  market is a town's piazza and its stalls; later each piazzetta has its own list.
- **A boat ramp joins what is behind it (v1.321).** Within about 4 m of its landing, a piazza's wall or a lane's edge is
  joined by a cobbled way with stone sides and steps; people walk over it. Further off it stands on its own.
- **A boat ramp holds one fishing boat (v1.181).** It rests on the ramp, slides off in the morning and is hauled
  back in the afternoon. The ramp is solid stone with a paved landing behind it.
- **A placed building faces the road (v1.180).** Beside a lane it stands against it, at the lane's angle, door
  towards it. Wells, harbour pieces, the osteria, the trade post, stalls and outpost camps keep their own rules.
- **A new lane goes round what is there (v1.174).** Drawn through an approved or built plot or a placed
  building, it wraps round it, hugging its outline; the preview shows the real line. Where there is no room
  to go round, that stretch is red and the path is not kept. **Since 16 Dec 2026 (Adam, plot drawing D4) a new
  road also bends round planned houses** (the houses of drawn zones, not yet approved), with the switch Draw plots on.
- **Families arrive one at a time**, on a clock. The first few come regardless; after that the
  pace follows how well the families already there have their needs met. A family stays in
  the house it settled in.
- **Needs are met by reach along the lanes**: water (fountain, only on a spring), faith
  (shrine; not in a game begun as HEATHENS!), fuel (wood store), food.
- **Fishing is the first trade.** A house close to the sea can be made a fishing family: it is
  painted red and has a boat. Its catch feeds five families: itself, and the rest through a
  fish stall, which needs a seller from a plain home in reach and feeds only families in
  reach of it.
- **Placed things cost coin; families pay rent** on rent day, more the better off they are.
- **A short ladder of goals** gives something to aim at and pays a reward. Under the goal stands what to do next (GOAL1, 30 Dec 2026): the first steps one at a time, then what the town
  lacks now, taken from the finder of the first cause and nowhere else; the hill comes only when nothing basic is missing.
  After the last goal the box names the town's next level and shows in pictures what it still wants, from the numbers of the town's own panel; a click opens that panel. At the highest level it says so for one day,
  and from then on only what holds the families up (GOAL2, 31 Dec 2026).
- **Small hints show where** (HELP1, 30 Dec 2026): the box says what comes next, a hint beside the button, the house or the ground shows where. Twelve at most, one at a time, each once, by need and not by the clock:
  only when nothing has got on for some seconds, or a click did nothing. On in a new game, off in a town saved before; the Menu switches them. All of it in `godot/data/hints.json`.
- **A boxes view** shows every building as a flat coloured box by function, for planning.
- Agreed for later, not built: woodcutter, store house, shops, a bulk brush, door-to-door selling.

## Real carrying (Adam 21 Dec 2026; built v1.298 to v1.304, on by default)
One switch for the run (Test tools "Real carrying", `--norealcarry`; numbers in `data/real_carry.json`). It is not a second
set of rules: it puts its numbers into the clock, the new time (which it switches on), live fish and the drawn people, so
what is seen and what is counted are the same thing. Off = the old short day, and nobody carries (goods are simply there).
- **One walking speed:** 1.4 metres a real second at x1, day and night, adults and children alike; mules 2.1, carts 2.45.
- **A 12 minute day:** 9 minutes of daylight (06:00 to 18:00), 3 of night. Families arrive as often for each sunrise as before
  (the wait grew with the day), the first four at the old quick pace.
- **Speeds: pause, 1x, 5x, 10x** (U1, 25 Dec 2026; they were x1, x4, x10): four buttons on a small plate beside the clock, under the right end of the
  top bar; the space bar stops the game and sets it going again. The rules go in equal steps of half a game second at every speed
  (`scripts/game_clock.gd`), so the same number of days gives the same town, whatever the speed. A computer that cannot keep up lets the clock go
  slower; nothing is skipped.
- **A sunrise is a week; four are a month, and a month is a season** (the top bar names it).
- **Dark earlier in winter, later in summer (WINTER1, 31 Dec 2026).** The sun sets at 16:30 all winter and at 19:30 all summer; in spring and autumn it glides from one to the other, 36 minutes a week. Mornings stay. Only the
  light goes by it (lamps, windows, gulls and insects with it) and LH1's boats, which wait from the real dusk on. Working hours, spoiling and every other number stay with the clock, or winter would punish twice.
  Rules `scripts/day_length.gd`, numbers `data/day_length.json`.
- **Night is real but short:** no new trip after dusk, a trip under way finishes, everyone else is home by about 20:00.
  "Night: looks only" lets work go on. Anchovy boats leave halfway through the night. Fish spoils at 22:00 the day after landing.
- **Light at night (v1.383):** the lamp beside a house door lights the wall and the paving round it from dusk to dawn, and the lime kiln's fire does the same. Lit windows only glow. The rock of every
  island goes dark with the rest.
- **Loads:** child 1, adult 3, mule 12, cart 36; gozzo 24, tartana 72, leudo 144 on every kind of trip. Stone takes 2 spaces.
- **Who carries:** the fisher and a child, or the mule given to the fishing house; from the store house its own mules, else the
  town's porters, else a cart where there are no steps. Never a mule from a stall to a home. *The free carrier who would leave
  fullest goes first; one leaves part full only when nothing more is coming.* (`LiveFish._who`: nothing in it is about fish.)
- **The player chooses** where each maker of a food delivers (store house, dockhouse, a stall that sells it), which stalls a store house
  supplies, and which leg a mule works (by locking it to that house).
- **All food is carried live (K3, 26 Dec 2026; fish alone before):** fish, tuna, anchovies, shellfish, lemons, bread and salted
  fish go a crate at a time, by people, mules and carts you can see. The makers' families keep their own share (one that asks for 2 or 3 kinds of food keeps it only when it needs that kind or has nothing at home, and fetches other foods on the other days: `own_food.gd`, FOOD1), a boat's catch
  starts at the boat, and food that a route brought from another town is carried up from the quay by the town's porters. A
  family is fed if it ate from its larder, or bought at a maker's own door in the smallest towns.
- **Every good is carried live (O11, 28 Dec 2026).** Wood, stone, wine, pottery, building materials, boat loads and land routes go crate by crate too.
  The day's sum (`trades.gd`) is a plan only: who works, how much is made, what is sold and at what price. It moves nothing. What a card, an arrow,
  the graph or the top bar says about goods is asked of the live count (`carry_now.gd`), never worked out a second time. "Waiting" always comes with
  how many crates and why; it turns red only when a carrier is missing for good or for three hours.
  **Always the shortest suitable trip:** the store house is chosen by the real way there, and a stall nearer than the store house gets what it needs first. Nobody walks through a house where
  there is a way round it. What has come to a building site lies there to be seen until it is built in. When the last stall or store house of a kind is pulled down, its food, firewood and clothing go to
  another store house or the dockhouse; only what fits nowhere is lost, and a message says so.
- **Furniture (O16, 28 Dec 2026).** Families from level 3 up want one piece every 4 sunrises. Without it they neither fall a level nor go hungry: they pay
  1 coin less rent and do not move up until they have one. A furniture maker's family makes 3 pieces a sunrise at home from 2 timber each; nothing stands outside
  its house, and families fetch their piece at its door. First the food; who has found none by 15:00 goes all the same. The makers stop when 20 pieces lie in
  the town (LIM1, Adam): the same "Stop at" as other goods have, set to 20 at first, his to change or take off. Timber is kept from them only by his own
  "Keep back".
- **"Deliver to" is on the card of every house that makes a food.** The next load goes to the new place; a load already on its
  way finishes its trip. If the place is pulled down, loads on the way turn to the nearest other one and the choice falls away.
  A stall is never full (a market's daily limit stops loads to it); a store house can be (next point).
- **A store house has room for only so much (SH1, 28 Dec 2026, Adam).** 100 spaces at level 1, 200 at level 2, shared by all goods; stone takes 2. The
  dockhouse, a store too, has 100, 150, 200 and 300 by its level. What is above that is never thrown away; such a store (from an older game) takes a good
  only when its maker has no room left, up to the first number of its range.
  Each good has a range: below the first number it is fetched, up to the second, and then nobody sets out for it until there is less than the first again.
  The first 3 crates of every good that the works use, or that no stall sells, always find room: timber never keeps the baker's flour out.
  The usual ranges need no care: together they leave room for every good, and what the player keeps back of a good (Production screen) comes on top. A good
  can be forbidden; what is there stays until it is used. *Who fills a store waits for a full load*, unless the store has none of it, the food would spoil that
  night, or the maker has no room left. Goods no store takes go straight to the stalls that sell them, also to stalls nobody keeps. "Supplied by" and "Deliver to" are the same table as
  the houses' "Deliver to" (`choices.gd`), and several places can be picked; none picked = the nearest that can. Porters, mules and carts can be given to one
  store: then they work only for it. Level 2 costs 8 stone, 8 timber and 40 coin. Rules `store_rules.gd`, numbers `data/store_house.json`; the card (UI4)
  `store_facts.gd`, `cards/store_card.gd`, and in the town `cards/store_arcs.gd`. Not now (Adam): a button to empty a store, emptying it before Delete.
- **Why a carrier stands still (IDLE1, 31 Dec 2026, Adam: "in logistics view", never as text over the town).** Logistics lists every porter, mule, cart and boat of the town: his load, from where to where; or the reason he stands: waits
  for a full load, kept for one building, nothing to fetch, no way there, night, no room and so on. Those who stand come first. While the list is open a small picture stands over each of them in the town, never words; with Logistics closed there
  is nothing. Under the list: crates left waiting at dusk, the last eight weeks. **"Carriers busy" is said only when every one of them is out**; else the game says why the free ones do not take it. "Too few carriers" and "Cannot go on" count only
  what nobody came for, not what waits for a full load. All of it only reads; who carries what is decided by `who_carries.gd` alone. Rules `carriers_now.gd`, words and sizes `data/logistics.json`.
  In the dock window each route shows its trips and crates of the last four weeks (`routes.json` `log_days`), and "New route" shows how much of each good lies here and what the other town is short of.
  Where the player chooses among pictures ("Supplied by", "Deliver to") they keep their places until he is done.
- **A boat can be sent once (DEMO-TRADE2, 3 Jan 2027).** A trip sent once sails at the next dawn with its load, comes home, and is gone; it does not count as one of the town's routes. With no boat of that kind free, the boat of one of the town's regular routes goes (a paused route's boat first), and that route waits at home, costing nothing, until the trip is over. Never by land. Rules: `routes.gd` (`once`, `lent`, `done_once`); the end of the trip: `field_routes.gd` `routes_day`.
- **The lighthouse (LH1, 30 Dec 2026).** Without a lit lighthouse, boats that would tie up after dark wait off the harbour until first light (dusk is the season's: WINTER1). A free grown-up keeps the light, at night only.
- **Placing a building (PL1, 28 Dec 2026, Adam).** A building with levels (dockhouse, store house, boatyard, lighthouse) is placed at the level the player picks: the
  whole price of all the steps, the room of that level, and any rule a level ever gets counts here too (`place_rules.gd`). A right-click in the Build menu looks at
  the town's buildings of that kind, one after another. While one is in hand, thin green arrows go to the nearest five others of its kind in that town (`place_help.gd`).
- **"Deliver to" is chosen on the map (O12, Dec 2026).** The button on the card takes most of the map's colour away. Only
  the places this good can go keep theirs, each with its picture and a green, yellow or red mark for the length of the
  trip (the arrows' own marks and limits, `Track.pace_of`). A place that cannot be chosen is faint and says why in two words. One
  click chooses; "Nearest" on the house itself is the default. Afterwards only that house's arrow shows, until Esc.
  A store house chosen takes all the house brings; a stall chosen counts only for what it sells (a woodcutter's timber still goes to
  the nearest store house).
- **Who carries is set on the arrow (O12).** With a good's arrows shown, each way has a pill with a porter, a mule and a cart:
  click = prefer (star), forbid (red line), normal; right click = normal; Control = every way of that good in the town. The
  last who can go cannot be forbidden: the pill shakes. A cart where there are steps is grey with a stair. From afar only
  the pills he has changed show, and the way under the mouse. Rules in `choices.gd` (what is decided), `carry_choices.gd`
  (what the map asks); drawing and mouse in `deliver_view.gd`, `who_pills.gd`; numbers and words in `data/who_look.json`.
- **A choice of the player is always stronger than the town's own.** The town takes the shortest real way; a closed or
  forbidden way is never used, and what waits because of it says "you forbade it".
- **On the map:** each carrier is a walking figure with the number it holds while its good is shown; click it for its card.
  What it carries is seen (E2): in both arms, on the shoulder, or hanging from the hand, as a cart's load lies in the cart. Empty
  hands mean that the rules give it nothing to carry. Only the arms move for it: the people themselves stay as they are.
  No white 0; a red 0 means something is wrong. Tracking stops at the point of sale. The food picture shows every food at once.

## The town's book (BOOK1, 29 Dec 2026)

Each town has a small book that writes itself: the first family, the first boat, a hungry week, the year's end. Adam left it to Claude ("Again, only if you want").

- **Always true.** A line is written only for something that happened in this very game. What the game cannot know for certain (a reason, a feeling, a name that is not sure) is left out.
- **It is not a tool.** No statistics, no goals, no rewards, and no notice when a line is written: only a small ribbon on its button, beside the date.
- It only listens, once a week. It never changes anything in the game. Saved with the game; New game empties it; each town has its own.
- (BOOK2) Only the very first good has a line of its own. The later ones are told together at the year's end ("New this year: oil and cloth."), with the rarest thing that found no room in its week.
- (BOOK2) The family that came first is the thread: how long they have been here, their house growing, the day they leave. Only as long as the game is certain that it is still them in the same house without a break; after that the book never names them again.
- At most two lines a week, the rarer thing first. The same wording never comes twice within a year. Words and numbers: `godot/data/town_book.json`.
- The page is the sea chart's paper and ink, one year at a time. A click on a line about a place that still stands goes there.

### Its drawings, and the copy to print (BOOK3, 29 Dec 2026)
- A few lines of the book have an ink drawing: the well on the first day, the first house, boat, pier, piazza, terrace wall and stairs, a church, a new town, the town at 25, 50, 100 families. Each year ends with the whole town, seen from the same place every year.
- **At most four a year and the year's end**; the fourth place is kept for something rare. Never drawn: hunger, a family that left, a house taken down, a quiet season.
- **Nothing is staged and nothing is announced.** The drawing is made from the town as it stands, in daylight, at most two weeks after the thing happened. If it cannot be seen well from anywhere, there is no drawing.
- A drawing is a list of pen strokes, not a picture put through a filter: the page and the print draw the same strokes, each as finely as it can.
- The drawings lie beside the saved games (`user://saves/drawings`), the save holds only their names. A missing or broken one is simply not there.
- "A copy to print" writes the book as a PDF (A5, the letters and drawings packed in) into `user://books`. An older copy is never written over. While the town lives, its last page says "The book goes on."
- Files: `godot/scripts/book_art.gd` (what and when), `book_spot.gd` (from where), `book_eye.gd` (the small view), `book_pen.gd` (the pen), `book_pdf.gd` (the print). Words and numbers: `godot/data/town_book.json`, "drawing" and "printed".

## The town's window (WINDOW1, 30 Dec 2026)
The player chooses one view of a town, from the town's book, and the game takes that same picture once every season, in the same light (WINTER1: in winter that is earlier on the clock). Leafing through them, the frame stands still and only the town changes; below
stand the season and the year, nothing else. It never announces itself, counts nothing and changes no rule. What it wants to be and how it is made: `claude/one-window.md`.

## One person's day (DAY1, 29 Dec 2026)

Click somebody who is walking, and the camera goes with them until you let them go. Adam left it to Claude to shape.

- **No tool, no button, no notice.** A hand over somebody who walks is the only hint. It only watches: nothing in the game changes because somebody is followed.
- **Always true, as the book is.** One line says who it is and what they do, and the day so far stands above it. No first name, no age, no mood, no thought, no numbers.
- **Who somebody is.** Carriers, shoppers, porters and men with a rod have a name in the rules (`p2:<house>/<floor>`): the same name is the same person, all day. A walk for water, to a stall or to pick
  belongs to a house: it is one errand, and the next one that day is said to be nobody's in particular (it is not followed). In a house with a boat, the one of the boat and whoever carries while it is out are two people.
- **The camera is calm and never inside anything.** Behind and above, as the lane allows, and rather from the side than from right above; it tries its own way a few seconds ahead and goes up over the roofs in time. The player may turn and zoom; moving the map lets go.
- **When they go indoors, you wait outside.** It does not look for somebody more interesting.
- Not in the first version: mules, carts, boats. Rules `godot/scripts/one_day.gd`, camera and words on the screen `one_day_view.gd`, how high everything stands `one_day_roofs.gd`, words and numbers `godot/data/one_day.json`.

## Saying why (WHY2, 30 Dec 2026)

When something is wrong, the game names the real cause where the player looks, and one click goes to what mends it.

- **What stops the town is seen without pointing.** Three first-time players out of three waited for families that could not come, for want of stone and wood. So one small sign stands over the free plots, with pictures and "0/1". It is calm once somebody makes the goods, and gone when they are there.
- **A message that is not true every time is not read.** "Ready to upgrade" is said only when the town can pay; what is missing is said once, not for every house.
- **One short line, and no new box.** In the house card it stands under the name of the need that is not met. In the boxes under the numbers at the top it is one line more. In the list "Cannot go on" it is the line itself.
- **Only what is certain.** The finder of the first cause (`scripts/first_cause.gd`) works it out; when it is not sure, nothing is said.
- **The list tells of now.** It was yesterday's record: it came a day late, and stayed a day after the fault was mended. Only boats and outposts, which are counted once a day, still come from yesterday.
- **One answer to one question.** Two places that speak of the same thing say the same: the stock in the Production screen is the stock in the top bar, a house that is paid for "waits for its goods" everywhere, and families who moved in today are not counted as a shortage of fishers.
- **"Wanted" is one number, and red means one thing (NUM1, 31 Dec 2026).** Wanted = what was taken in the week (by families, by workshops, for building, sent away) and what those who went without would have taken: the same in the Production list, the chain and the top bar (`ProdFacts.want`). Red = families go without. Enough is there and does not reach them: a red crate of its own, and never the advice to add makers. Makers who stand idle: amber, with their reason. A week that is not over is not "nothing made".
- **A change says when it will show.** Whoever gathers, digs or fishes shows at the next sunrise; whoever works a material up shows one later (measured). "Change work" says for each trade what a family makes and uses, how many are at it here and how many more the town could use (`scripts/cards/prod_work.gd`).
- **A click goes to the cure.** The building is put in hand, or the camera goes to the place, or a free home opens with the square of the missing work marked. It never builds or chooses anything by itself.
- **It counts nothing and changes nothing.** The cause is worked out when a card or a box opens, never while nobody looks.
- Words and clicks `godot/data/why.json`, rules `godot/scripts/cards/why_go.gd`.

## Finding a way (Adam, 28 Dec 2026: "This is a rule for all pathfinding")
- **The shape of stairs is the player's** (ST2, 28 Dec 2026): straight, left, right, with a landing and a turn, or along the wall and back; narrow, normal, grand; open sides, a low wall, an iron rail. Mostly for looks. A click lays a green plan, the hammer builds it. A shape changes the price only by its steps and its width. `data/stairs.json` "shape". **Along the wall** (TERR1, 31 Dec 2026): at a terrace, where the straight ones have no room, a click offers stairs that run along the wall, to the left or the right, at the nearest spot with room (up to 3.5 m along the edge); they have up to 34 steps and reach the foot of a 4.8 m wall. Where neither side has room it stays red and says why for each side. `data/stairs.json` "along_wall".
- **Everybody always takes the shortest suitable trip.** Stairs, ramps, roads and lanes get no bonus of their own: people take stairs only if that gives them a shorter trip.
- "Shortest" is by the effort the game counts: length and climb. "Suitable": carts do not go over steps. Mules climb them, since v1.358 (corrected 28 Dec: this line first said mules do not).

## How time works: the new time (agreed with Adam 17 Dec 2026; built as Godot v1.255 to v1.260, switched off)
Behind one switch (Test tools "New time", `data/time.json` `on`, `--newtime`); off = time as before. With it on:
- One sunrise to sunrise on screen (still 210 s at normal speed) counts as **a week** in the rules; counts that ran by
  the day keep their numbers. The top bar shows "early June" / "late June" (4 sunrises a month), not a date; words that
  meant a day say week.
- One food icon is **a crate that feeds one family for that week**; every family eats **1 crate a sunrise**, from its
  larder of 2 (this sunrise's and a spare). No 19:00 meal. "Eating the spare" (yellow) warns a sunrise before hungry (red).
- **Variety, not volume:** level 2 needs 2 different kinds over its last 2 sunrises, level 3 and up 3 over their last 3.
- People, mules and carts walk **at a believable speed per real second**, the same by day and by night (person 4, mule
  4.3, cart 5 effort a second); a trip can run into the next sunrise. Nobody starts a trip after dusk.
- **The salting house saves leftovers (O7, 28 Dec 2026):** families shop first; from 15:00 the fish nobody wants is really carried to the
  nearest salting house, and what is there by 22:00 becomes salted fish (one salt for two fish). Close to the markets is best.
- Fishing boats land 9:00 to 10:30. Every food (fish, anchovies, tuna, shellfish, lemons, bread, cheese, salted fish) is
  carried live as crates; all seafood spoils at 22:00 the day after landing; lemons, bread, cheese, oil, wine, pottery, clothing and salted fish
  never spoil, and their makers rest while the town holds about three days of use (O8, O9, 28 Dec 2026).
- **A boat for fish takes what would rot (28 Dec 2026).** Counted from what really lies there, not from the day's sum: today's catch, less what the families bought on the best of the last three days. It is brought
  to the quay only on the evening before the boat sails, the freshest first. The trading ship the same, after the routes. Where the player has chosen a store house to load at, only what lies there goes.
- Stone, wood, cloth and pottery stay on the daily sum. Rent and upkeep amounts, the arrival clock and the 210 s day
  are unchanged. Spreading the end-of-sunrise work: measured, see PROGRESS.md (T8).

## One sea, several islands (built as Godot v1.89 to v1.90, 12 Dec 2026)
- The sea holds **three islands**: Capraia (home), Giannutri (low crescent: fish, shellfish, vines, lemons) and
  Palmaria (small and steep: stone, wood; its shape is a stand-in). Where each sits is in `godot/data/sea.json`.
- Each island is its own fixed ground file; a town belongs to the island its well stands on. Villages stay
  separate: nothing moves between islands except by boats the player sends.
- An island the camera is away from is drawn as one coarse piece made by the game from the same ground file.
- **A town on another island is founded by boat** (v1.91): the player loads a boat at a dock with stone, coin,
  food and settler families, and builds the new well on a spring; the load founds the town when it lands.
  **By a fleet (UI6, 28 Dec 2026):** first the spring is chosen in the world, then what to take, then any mix of boats that carries
  it; they are loaded at the quay, leave one after another, sail as a group and stay with the new town. Too few boats: order the
  missing ones, free a busy one, or send what fits now and the rest later. Until a boat casts off it can be called off.
- **Every new town begins with a small store: 8 stone and 12 wood** (START1, 30 Dec 2026). The first town simply has it. A later town gets it from the old
  one, with the well's stone, the same way and at the same pace, by lane or by boat: founding takes 16 stone, 12 wood and 50 coin in all (more stone
  on a slope), and the store lies in the new town's own stock on its first day. Nothing comes out of nowhere; a site given up gives back all that was
  brought. With its six free homes the store pays for six more, so twelve homes can stand before a woodcutter is needed. After that wood matters as before.
  The trading ship never buys this store. Numbers: `store` and `wood_per_day` in `godot/data/towns.json`.
- **A new game begins with a screen of choices** (START1, 30 Dec 2026, Adam: "Game settings at start, similar to how manor lords does it"). The land, then one of three
  cards: Calm, Normal, Hard; one click and Start. Under "Change" stand rows of small picture buttons; changing one makes it "My own". A row stands there only when
  what it changes is in the game. Today: the first town's store (little 4 stone and 6 wood, normal, double; Hard, Normal and Calm differ only by it; a later town's store is always
  the same) and wells (on springs only, or anywhere: his wish of 27 Nov). **Wells anywhere:** a well also stands on other ground that is dry, falls no more than 6 m across
  its piazza, lies 30 m from another well and is free; near a free spring it still goes to the spring. All else about a town stays as it is, the question "a second well or a
  new town?" too. The choice belongs to one game: saved with it, shown in the Menu, never carried over. Numbers: `godot/data/game_start.json`.
- **HEATHENS!: a game without Faith** (HEATHEN1, 31 Dec 2026, Adam: "Add option to game HEATHENS! It removes the need for Faith"). A row under "Change" of that screen, off unless chosen. With it on, no
  family at any level asks for a shrine, a chapel or a church; the town levels Hamlet, Village and Parish do without their landmark and ask for all the rest; approval neither rises nor falls by it; and Faith is gone
  from the top bar, cards, goals and hints. All four buildings can still be built, for looks, at the same price. Nothing takes Faith's place (Paganism is only an idea of his). `GameStart.heathens`, `Households.asks`.
- **Boat routes** (v1.92): at a dock the player sets a boat, one good or coin, and a receiving town; it sails
  each day with the sending town's unsold surplus. **Trade post** (v1.93): a building by a dock; a ship from beyond
  the islands calls every second day, buys chosen surplus and sells ordered imports. Numbers in `routes.json`,
  `trade_post.json`.
- **Bigger ships for bigger towns (SHIP1, v1.609).** A gozzo calls at any town, a tartana from 12 families, a leudo from 40, each where a berth is deep enough. Each brings more kinds of goods than the last; all buy whatever the town sells. Numbers: `ships` in `godot/data/trade_post.json`.
- **What a town cannot make yet, it can buy (TRADE1, 29 Dec 2026).** The trading ship also sells lemons, wine, oil, pottery, clothing and
  furniture, at about three times what it pays for them, in whole coin: it helps a town through, and making it yourself pays. Nothing is bought
  by itself. A good is sold or asked for, never both. The ship brings what was asked for less what still lies unsold in the town; once
  the town has makers of its own, only what they fall short by, so bought goods never take their work. From the quay they go to the store house and from there to the stalls,
  as the town's own do; while the ship brings a good, only the families that ask for it buy it.
- **Outposts** (v1.94): a work camp at a stone or wood resource on another island, with no town; a boat
  ferries families with no job out each morning and brings the produce home each evening (`outposts.json`).
- **Far out the picture is an old sea chart** (CHART1, Adam's idea, 28 Dec 2026). When a house is no more than a dot (about 850 m), the picture
  fades in half a second into a hand-drawn chart: cream paper, inked coasts and hills, a compass rose. It is a map to use, not a picture:
  each town is a small drawing that grows with its houses, each ship is where the boat really is, "Terra incognita" stands
  loosely over water nobody has seen, and no island is drawn there (FOG1). A click on a town flies there, a click on a boat tells its load and its way. It never comes while something
  needs the ground (a tool in hand, a layer on the map). Under it the 3D picture is not drawn at all. Menu, Graphics switches it off.
  Numbers: `sea_chart.json`; the islands' drawings are made from the ground files by `tools/seachart/draw_chart.py`: run it when a coast changes.
- **Good news waits for a click** (AHOY1, Adam, 30 Dec 2026: "land ahoy or similar alert"). When an exploring boat sights its island: a ship's bell and a round green
  button with a telescope at the edge of the screen, until it is clicked or for two sunrises. A click goes there. Other good news may use the same button; warnings do not.
- **Monsters on the sea chart** (CHART3, Adam: "be informed and inspired by old sea charting maps, with illustrations and sea monsters"). Four
  sea monsters lie on water nobody has seen, not beside the islands (FOG1), and each goes when its water is known. Two dolphins, a siren and two heads that blow the winds are
  always there. Few and well placed; nothing lies under a name, a coast, a course or a ship. A game always has the same ones.
- **The unknown sea lies under a cover** (FOG1, Adam, 30 Dec 2026: "the standard fog of war type that gives unexplored game regions, rather than a
  realistic nature for fog"). A plain, calm grey-blue sheet with a soft edge lies over all water nobody has seen; the islands under it are not drawn. The
  home island and the water round it are open. Every boat of the player's opens the water round it on its way, and what was seen once stays
  open (saved with the town); a trading ship opens nothing. An island and its waters open when a boat gets there. **Nothing may tell where an unknown
  island lies**: not the chart, the small map, a sign, a sound or a list; until then it is called by its side of the sea ("the north-east").
  Exploring costs and takes what it always did. Numbers: `unknown_sea.json`; switch in Test tools, "Cover over the unknown sea".

## The island (agreed 11 Dec 2026, built as Godot v1.65)
The plan and its rules are in `claude/island-run-plan.md`.
- **The game's map is an island**, not the test valley. Island 1 is **Capraia** (Tuscan Archipelago), from
  Adam's map, north up, at about 1/21 scale: roughly 210 m east to west by 375 m north to south. The valley
  stays under Test tools as a ground to test on.
- **Islands are pre-made**, as in Anno: the ground is a fixed file (`godot/data/islands/capraia.bin`), made
  once by `tools/island/make_island.py` from an outline and a description, and never worked out again in the
  game. Islands 2 and 3 will be made the same way from Adam's maps.
- **Shape:** a ridge down the middle, nearer the west. The west coast is high, rocky and wild; nothing is
  built there. The east side slopes down to coves. Heights are exaggerated on purpose (ridge about 70 m).
- **Town A** is at the port cove (Porto Vecchio) on the east coast and runs along the coast from it.
  **Town 2's site** is Cala del Ceppo, about 140 m south. Villages stay separate: strict reach, no shared
  markets.
- **Springs** are fixed spots (on Capraia one at each town site; its two inland springs were removed on 14 Dec 2026 as too high to use). A well can only go on a spring.
- **Resources are places on the map**, as in Manor Lords: stone (rock knolls on the east side of the ridge),
  woods (a tinted area on the inland slopes; trees are parked), fishing grounds off the east coves (the data
  leaves room for kinds of catch); vines, lemons and olives only on terraces the player builds. Each has a sign, except what can
  be seen without one. Places and sizes are in `godot/data/islands/capraia.json`.
- **Three more home grounds: Vernazza, Manarola and Riomaggiore** (30 Dec 2026, Adam: "Copy cinque terre town topography"). The real lie of the land of the town, in Capraia's
  place; the other three islands stay round it. It is chosen on the screen a new game begins with; a new game otherwise stays Capraia. Vernazza and Manarola have their real size,
  Riomaggiore is shrunk to 70% each way. The back is made up. `tools/island/VERNAZZA.md`.
- **On those three the ground itself is the limit** (Adam, 30 Dec): small towns, where the player chooses his buildings with care. The shores differ on purpose: many boats can be drawn up
  at Vernazza, two or three at Manarola, one or two at Riomaggiore. Flat ground is not widened to be kind.

## Terraces built by the player (K7, 26 Dec 2026)
Adam: "Draw one wall at a time. The walls are all standard height, so it will level out uphill from the wall to that standard height and make things above it just
flat. It could be for vines, lemons, olives. The player could potentially even use it for houses, because really they'll decide where they put the terraces."
- **One rule for the ground.** The bare hill never changes. The town keeps a list of walls; the ground is the hill with those walls, worked out afresh each time. A wall
  runs along a height line of the bare hill, as a rule at a whole number of normal wall heights (2.4 m), and everything uphill of it that is less than its own height above its foot is filled
  up level. Nothing is dug away. So walls stack like stairs in whatever order they are built, and a wall pulled down leaves the hill exactly as it was.
- **The tool** (Terraces, key I): height lines show on the hill, one for each height a wall can stand at, cream where a wall can be begun (by the very rule a click is asked by, with room for the shortest wall) and red where not. Two clicks: where it begins
  and where it ends, and then its height. Between them it is shown as it will be, with its length, how deep the flat is, what it costs, what it is deep enough for, and what it stops at. It never moves anything that stands.
  A wall that ends beside another on the same line becomes one with it. Ctrl+Z takes the last one back; a click on a wall opens its card, with Pull down (half the stone back).
- **Its height is his to choose** (TH1, 29 Dec 2026, Adam: "draw the length and then click on a couple of different height options to see what they would look like, and then when you're happy, click to
  build"): 1.6, 2.4 (the normal one), 3.2 or 4.8 m (TERR1, 31 Dec 2026), a value of each wall; a flat is up to 21 m deep, stairs have up to 27 steps. The second click makes the wall a plan: it stays on the hill with its own stones and its flat while he turns the view, with small round buttons
  over it (its cross, the four heights, the hammer of the plots) and its price and flat ground in numbers. Nothing is built or paid before the hammer. A height that does not fit is grey and says why. The button
  Height makes a terrace that stands a plan again: it stays and is worked until the masons are through, who take the old stones away and lay the new ones in one go. Higher costs only the stone more; lower gives
  half the stone of the part that goes. Trees that still have ground stay where they are; how many would go is said before he builds. Not with anything built on it. The height lines stay 2.4 m apart; a wall may
  also stand right where the flat of one below it ends.
- **Ends:** where a wall ends, its flat runs out into the hill softly over 4 m, behind a bend too: never a step or a pit. It keeps 3 m and more from lanes, houses and quays, so that its end boulder stands whole.
- **Cost:** 1 stone for 4 m of a wall of the normal height, more or less with its height, no coin. Built at once; with too little stone it is refused.
- **Houses, lanes and buildings** may be put on the flat ground as anywhere; while one stands there, the wall under it stays.
- **What grows there** is chosen before drawing or on the wall's card: bare, vines, lemons or olives; planting is free. A lemon grower, winemaker or olive grower lives of any
  planted terrace of 40 m2 or more within 70 m; when it is cleared or pulled down the family keeps its trade and stands idle, and its card says why.
- **What he plants takes years** (GROW1, 30 Dec 2026; a year is 16 sunrises): lemons bear after one year, olives after two, vines after one year a third, after two two thirds, after three all. It counts from the
  sunrise on which the wall's last stone is laid. The plants are drawn small and grow in steps; the card of the terrace, and of the house that lives of it, show a bar with the years, the fruit at the end of each and a sun
  with the sunrises still to go. Until then its family carries for the town like one without a trade, and what is missing can be bought from the trading ship; no screen promises a harvest that is years away.
  The age goes with the ground: a wall made longer has old trees on its old piece and new ones on its new; another height keeps them; another crop, or pulled down and laid again, begins from nothing (put back
  before the next sunrise, or with Ctrl+Z, the old trees are there again). All terraces of a save from before are full grown. Numbers: `godot/data/terraces.json`, `crops.grow` and `bears` of each crop.
- **The map starts bare** (Adam: "the map would start empty without any terraces, and you as the player would need to build them"): on every island the terraces cut by the map
  makers are gone, with their vines, lemon groves and olive groves. Woods, single wild trees, bushes and rock stay. Those three trades exist only through terraces he builds; the goal
  card and a refused grower say so. The valley test ground keeps its old terraces. One switch: `godot/data/ground.json` `start_terraces`.
- **What grows where** (O13, 28 Dec 2026, Adam: "pretty much same as Manor Lords"): each island has its own ground, the same in every game. Green gives a full harvest, yellow half, red cannot be planted.
  Capraia: lemons and vines in some areas, no olives. Gorgona: vines everywhere, some olives. Palmaria: lemons everywhere, some olives, salt. Giannutri: olives everywhere, some vines, salt.
  So the first town has no oil of its own: it comes by boat (homes of level 4 and 5 ask for it). It shows as a wash over the land while a crop is in the terrace tool, and as a layer of its own (the button Fertility there).
  The ground never tires. Rules in `godot/scripts/fertility.gd`, drawing in `fertility_view.gd`, numbers in `godot/data/fertility.json`, the islands' maps under "fertile" in `godot/data/islands/`.
- **Salt pans** (O14, 28 Dec 2026, Adam: "just place a salt pan area, and the game chooses how to fill it in that space"): behind the terrace button. One click by the sea, on Palmaria or Giannutri, where O13's
  salt ground is; the game finds about 600 m2 of low stepped pools along the shore (450 at least; at least two pools wide everywhere; 2 m from lowest to highest at most), round rocks and all that stands. More
  beside them go on in the same lines, with a path between. The ground is not changed: the pools stand on it. Two salt worker families work one: 10 salt a day each in summer, 5 in spring and autumn, none in
  winter; the pools show the season (water, then white salt). The salt is a stored good like any maker's. Imported salt costs 3 coin (it was 1), salted fish sells for 2 (it was 1), salt of his own for 1.
  Rules in `godot/scripts/salt_pans.gd`, the pointer in `salt_tool.gd`, drawing in `salt_look.gd`, numbers in `godot/data/salt_pans.json`.
- **Not yet:** building by hand while stone is carried, stairs.
- **Built stone by stone, and begun before the stone is there** (27 Dec 2026, Adam: "as quays are"): a wall is marked out with stakes and a rope and goes up from the end it was begun
  at, the ground filling up behind it. With too little stone the town gives what it can spare and carries the rest there day by day, within the same daily load as quays, piers and
  breakwalls, the first begun first. Until the last stone lies nothing is planted there, nobody works there, and no lane, plot or building may be planned on its ground. A longer piece is
  built beside the old wall and becomes one with it when it is finished. Cart roads read the ground as it is shown, so a terrace opens a slope that was too steep.
- Rules in `godot/scripts/terraces.gd`, the tool in `terrace_tool.gd`, drawing in `terrace_view.gd`, every number and word in `godot/data/terraces.json`.

## Open questions

- Era, or era progression.
- Final art style.
- Economy depth: demand model, trade, seasons.
- How deliberate placement (quarry, work buildings, terraces) and organic growth share the
  same land.

## Engine (decided 8 Dec 2026)
The game is moving to **Godot** (chosen over Unity). The browser prototype stays as it is for
reference. The first Godot work is a small flat Ligurian test scene in `godot/` (piazza, one lane,
six houses, no generator), used to judge the look before any of the game is rebuilt. The generator
rules, the JSON data, this document and the reference library carry over; the Three.js rendering
code does not.

## Building kit (decided 8 Dec 2026)
Buildings are not made as whole models. The game works out each building's shape (footprint,
floors, roof) from the plot the player's roads and zones leave, then fills its walls with
**kit pieces** made in Blender, and dresses them with props by rule.
- **Bays:** 2.4 m (normal) and 1.8 m (narrow). The code combines the two widths and stretches
  bays by up to about 7% so a wall of any length (from about 4 m up) is filled exactly.
- **Floor heights:** ground floor 3.3 m, upper floors 2.95 m.
- **Corners:** made corner pieces at a fixed set of angles. Plot corners are rounded to the
  nearest allowed angle so houses always look liveable. The small wedges this leaves take their
  cue from what they touch: piazza paving next to a piazza, a wider lane or steps next to a lane,
  quay stone on the harbour, a tiny yard or pots between houses, terrace wall against the hill.
  Household wealth can change how a wedge is dressed. These rules belong to the town generator.
- **Depths** (judged from the Riomaggiore photos): shutters almost flush with the wall; window
  frame and glass set back 0.25 m; ground-floor doors and arches about 0.4-0.5 m.
- **Pivot:** bottom-centre of the wall's outer face; the piece faces outwards (+Z in Godot).
- **Materials** are named slots the game fills per house: Plaster (the house's wall shader),
  Trim, Sill, Frame, Glass, Interior, Shutter, Iron.
- Pieces are made by scripts (`tools/kit/`) run in Blender without its interface, so they can be
  rebuilt and tweaked. Hard-edged architecture suits this; soft hand-shaped things (plants, pots,
  sagging roofs) may be better from downloaded CC0 models or hand modelling.
- First piece: the 2.4 m window bay (v1.10 of the Godot test).
- **Piece list (v1.12, `godot/data/kit.json`)**: bays `window`, `windowsmall` (top floors of tall
  houses), `balcony`, `plain`, `door`, `archdoor` in both widths, `shop` and `boat` (boat-store arch)
  at 2.4 m; shared add-ons `shutter_*` (per opening size; left and right leaf, open and closed,
  louvred or rough plank), `windowbox`, `trim_*` (string course, cornices). Narrow bays have a
  0.76 m window so open shutters stay inside the bay.
- **Wealth is a choice of nodes, not of files**: every bay carries a poor, a middle and a rich
  surround; shutters have a louvred and a rough-plank version.
- **More slots**: Door, Stone, Terracotta, Plant, Flower, Wood, Cloth, Lamp. Each piece also
  carries a grey shade in its vertex colours, multiplied into the slot colour.
- **Stretch works both ways** (0.93 to 1.07, with 1% slack). Walls are outer faces only.
- **Corner pieces (v1.13)** at 90, 105, 120 and 135 degrees cover 0.3 m of each wall and carry
  quoins and mitred plinth, string course and cornice. A four-sided plot always rounds to a
  rectangle; plots with five or more sides can keep odd angles.
- **Façade composer (v1.13, `godot/scripts/facade.gd`)** fills a wall by rule; the rules are
  numbers in `kit.json` → `rules`. Each wall is told what it faces (piazza, lane, harbour, side,
  back, party wall): every front gets a door; shops only where the building is a shop; boat-store
  arches only on harbour fronts; balconies mostly on the first upper floor; party walls are blank.
- **A kit house draws no walls or trim in code**, only the roof and chimney. Kit houses stand
  straight (the v1.11 lean and sag is not applied to them yet).
- **Wealth (v1.14)** is one input (poor under 30% of needs met, middle, rich from 80%) and sets:
  surround (plain / flat / pediment), shutters (rough plank / louvred), plaster wear, paint fade
  and wear, trim dirt, and the chances of quoins, string course, plinth, balconies, window boxes,
  pots and washing. All numbers are in `kit.json` → `rules`.
- **Fixings (v1.14)** are kit pieces hung by rule after the bays are placed: drainpipe, gutter,
  wall lamp, pots, washing line, wall shrine. Rule of thumb: never in front of an opening.
- **Slots added:** Copper. Shutter and Door use a painted-wood shader (paint colour from the
  house, wear from wealth). Pieces carry baked shading in vertex colour RGB and a worn-edge flag
  in its alpha.
- **Prop kit (v1.15, `godot/data/kit_props.json`, `godot/scripts/prop_kit.gd`)**: free-standing
  props made the same way (stockpiles, a gozzo, harbour gear, street furniture). Pivot at the
  bottom-centre on the ground; boats at the waterline. Stockpiles carry three fill levels
  (`Fill0`–`Fill2`) so a store can show its stock; other variants (`Open`/`Closed`,
  `Afloat`/`Beached`) are child nodes too. Slots are recoloured per copy (for example hull
  paint per boat). The water shader leaves the sea out inside floating boats.

## Work order (agreed with Adam, 9 Dec 2026, "for now")
1. Walls pass (done as Godot v1.16, walls only, roofs later), then Adam's verdict on the building kit.
2. Slope test: one sloped lane with a few kit houses stepping down it.
3. Path drawing and plot-filling: flat ground first (Godot v1.18, then shared walls and the wedge house in v1.19), then on the slope
   (v1.22 first run; v1.23 to v1.28 back yards, bases and doorsteps, level courtyards, houses on two lanes,
   steepness-aware plots, a layout drawn for the hill).
4. Zoning: what each plot or floor is used for. First build (Godot v1.29, 10 Dec 2026): uses are
   chosen automatically (shops at junctions and on busy lanes, workshops at the edge), no zoning
   tool yet; rules in `godot/scripts/uses.gd`, content in `godot/data/uses.json`. First hand tool (v1.33): click a
   house to choose its ground-floor use. Growth over time, first build (v1.34):
   families arrive one by one, build small and add floors (`growth.gd`, `growth.json`).
5. Full terrain: cliffs, terraces, wild hillside. First run (Godot v1.30, 10 Dec 2026): one fixed
   valley by the sea as a third ground choice. The town in the valley works; cliffs and terrace
   walls need to become their own pieces (see `godot/README.md`, v1.30). Second run (v1.31):
   terraces cut into level strips with dry-stone walls, rock-face cliffs, boulders.

## Paths and plots (decided 9 Dec 2026, first built as Godot v1.18)
- **What counts as buildable land:** both. Houses line any path as soon as it is drawn; when
  paths close a loop, the block fills in.
- **Drawing:** the player clicks points and the lane curves gently through them. One lane width
  for now, 3 m. Add a path, take back the last point, delete a whole path; no dragging of paths yet.
- **Deep blocks, by size, leaning towards courtyards:** a shallow block gets one row of houses
  running right through; a medium block two rows back to back; a large block houses round the
  edge and a shared courtyard. First thresholds (to be tuned by eye): through up to 10 m of land
  between lanes, back to back up to 14 m, courtyard beyond.
- **Filling:** every plot fills at once, for testing. Zoning (step 4) replaces this.
- When a strip of houses later becomes part of a closed block the block is planned again, so
  houses reshuffle. Fine for the test; in the real game people live in them, so this must change.
- Rules and numbers: `godot/scripts/plots.gd`, `godot/data/plots.json`. The rules are kept apart
  from drawing and input.
- **Shared walls (v1.19):** after comparing with a Riomaggiore aerial, plots are four-sided and
  neighbours share their side walls, so a row follows a bend without gaps. Only front and back
  walls show; odd angles fall on the hidden shared walls.
- **Wedge house (v1.19):** a Flatiron-style house with a blunt nose in the tip of a sharp
  junction is wanted, used sparingly, built with proper kit pieces (new corner angles), not
  code-built corners. `wedge.chance` in `plots.json` is the "sparingly" number.
- **The sea's repairs (V12, Dec 2026):** small round glints only where the sun or the moon really falls, darker sand under the shallows, broken rock instead of dark blobs on the
  sea floor, an even blue seen low, no pale patches or grey smears. Numbers `godot/data/water.json` (`mend`).
- **The sea floor at Cala (V12b, Dec 2026):** clear water over a floor that has a shape. Large dark beds of stone and weed on both sides of a plain, pale turquoise way of sand, which leads from the
  landing beach to the open sea (it must always look as if a gozzo can land); a few big boulders seen by themselves, with a sunlit and a dark side; the stones' shadows follow the sun; a net of sunlight on the
  sand that changes its shape and does not slide; everything bluer and dimmer the deeper it lies. Looks only. No stone's top is less than 1.2 m under the water, and no dark ring lies round the rocks that stand
  out of it. The other bays have the net, weaker; their beds and lanes came with V13.
- **A sea floor with depth (Y4, Dec 2026):** stones at the beach are crisp; the farther down, and the lower one looks, the softer, bluer and paler they get, until a bed at 8 m is only a
  blue shadow. The beds have sand between their stones. The net of sunlight has two sizes and comes in patches, strongest in 1 to 3 m of water and gone at 8 m, far off and at a low look. Numbers
  `godot/data/sea_beds.json` (`depth`, `cala_deep`).
- **Calm water mirrors the town (MIRROR1, Dec 2026; Adam of the trial: "absolutely amazingly incredible"):** low over the harbour, houses, boats and piers lie broken on the
  water near land, and at night the lit windows as streaks. As much as calm water really mirrors: next to nothing from above, more the lower one looks. Fully there up to 25 degrees of tilt, gone at 36, so
  from his usual height it is not worked out at all. It can only show what is in the picture; what is outside or hidden fades into the sea's own colour. Looks only. Off at Low. Numbers
  `godot/data/sea_mirror.json`.
- **A calmer sea, lace foam, floors for every shore (V13, Dec 2026):** the open sea is about 1.2 m from dip to crest on an ordinary day (it was 2 m), and from above its swell reads as broad, darker dips.
  Boats ride the same lower waves. Foam is a broken web in patches with water in its holes, and round rocks and walls it comes up with the wave. Along every shore, on all four islands, lie dark beds of
  stone and weed with sand between them; in front of each beach where a gozzo can land the floor is plain sand and a lane of sand leads out. Looks only: depths, berths and building are as they were.
  Numbers `godot/data/water.json` (`lace`) and `godot/data/sea_beds.json` (`isles`).
- **Cloud shadows (V5, Dec 2026):** by day large soft shadows of clouds, 100 to 400 m across, drift with the one wind over land, roofs, trees, boats and sea alike, about a sixth
  darker; a quarter to a third of the map lies in shade. None at night; marks, arrows and numbers are never darkened. Numbers: `godot/data/look.json` (`v5`).
- **The sun's and the moon's shadows reach as far as the camera sees (V4, Dec 2026)**, however high it is; before, they ended 110 m from the camera and most of the town had
  none from above. In the late afternoon the hill's own shadow therefore lies over the town. Numbers `godot/data/sun_shadows.json`.
- **Painted houses sit in the ground (V10, Dec 2026):** a soft shade and an uneven stain of damp at the foot of a painted wall, soil in the joints beside it, a weed here and
  there, loose flat stones on slopes; yards are earth and fine gravel. Drawing only, close by; from 100 m only a soft shade. Nothing on a quay. Rules
  `godot/scripts/soft_foot.gd`, numbers `godot/data/soft_foot.json`.
- **Windows at night (V11, Dec 2026):** each family has its own hours: windows come on one by one with the dark (from about half past five when the sun sets at 18:00), go out at bedtime, some never light, fishing
  families are up before the sun, an empty house stays dark. Close by there is a room behind the glass, and light on the sill, shutters and paving. It is drawing only.
  Rules `godot/scripts/window_lights.gd`, numbers `godot/data/window_lights.json`.
- **How houses in a row fit together (v1.347 to v1.352; Adam's answers to the layout review of 23 Dec 2026 and the purple lines he drew).**
  "A little less chaotic", not a grid: widths stay different.
  - The last house of a row takes in the scrap beside it, and small gaps in a row close.
  - At a sharp junction the corner house grows until it meets the rows on both sides, with walls square to both lanes. The tip in front of it is paved.
  - Where two lanes come together slowly, the row ends in one house about as wide as the others, and the rest is paving.
  - **Along a straight stretch of lane the backs stand on one straight line. The rows of two lanes run back until they meet, and share walls there.** What lies
    between goes to the house that can reach it; what no house can take stays open ground. On a bend the line bends with the lane. Inside bends, large loops
    and houses round a piazza stay as they were, and on steep ground some steps stay.
  - Small loops keep their ring of houses along the road; the scraps in the middle go to the houses round them.
  - Only planned houses change. **An approved or built house never moves, turns or changes shape.**
  - Rules `godot/scripts/plot_rows.gd`, numbers `godot/data/plots.json` -> `rows`. The review with its pictures: `docs/progress/layout-review/`.
