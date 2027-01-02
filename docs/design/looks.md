# How it looks: landscape, town, facades, light, sea and sky, graphics

A part of `DESIGN.md`, moved here word for word on 3 January 2027 (ARCH2). When a decision here changes, change it here in the same commit. The core and the list of parts: `DESIGN.md`.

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
