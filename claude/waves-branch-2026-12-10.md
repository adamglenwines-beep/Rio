# Rolling sea: branch `waves` (10 Dec 2026, not merged, not published)

Built in a chat while the long run (`claude/run-plan.md`) was still going, on Adam's go-ahead.
Branched from v1.47 (`48d5088`). **Nothing here is on `godot-v1` or `main`.** Adam's target:
the "Endless Ocean with Buoyancy" demo by Antz and Emil J's Gerstner water videos (Godot forum
and 80.lv links are in the chat). The FFT ocean (2Retr0/GodotOceanWaves) stays on the later list
for storms on the PC build; it cannot run in the browser.

## What it does
- **The sea's surface rises and falls.** Seven long waves (Gerstner waves) added together, in
  `shaders/water.gdshader`; numbers in `data/water.json` under `rolling`.
- **One shared sea.** Waves are worked out from a spot's place in the world, so two seas far
  apart are the same swell. Written this way because Adam wants several settlements across
  islands with boats sailing between them (10 Dec).
- **The game can ask the water's height.** `Sea.height_at(Vector2(x, z))` in `scripts/sea.gd`
  does the same sums as the shader. Anything given to `Sea.add_float(node, half_length,
  half_width)` rises, falls and tips with the water. The four kit gozzi in the harbour use it.
- **Calm near any land, by rule.** The shore map of v1.39 gives the distance to land; waves are
  nothing at a beach, full height `calm_to` metres out. The harbour keeps a little wave against
  the quay wall (`town.shore_min`). Nothing is placed by hand.
- **A grid that follows the camera** replaces the flat sheets (valley `PlaneMesh`, harbour quad):
  1 m squares under what the camera looks at, growing outwards, doubling when the camera pulls
  back. About 150,000 triangles. Waves too short for the grid where they fall are left to the
  light only.
- **Foam on the sharpest crests** (`whitecaps`), and crests lighten and troughs darken so the
  shape reads from above (`shade`, `bump`).
- **Switch:** button **Sea: rolling / flat**, flag `--flatsea`. Flat gives v1.47's water (checked:
  same picture apart from the moment in time).

## Second pass, same evening: the clean look (target: ChatGPT paint-over)
Adam shared a critique (too busy, no wave hierarchy, scattered white patches, wants depth zones
and a calm harbour) and a ChatGPT paint-over of the town-and-beach view, and confirmed the
paint-over as the target. Pictures: `godot/screenshots/waves/target-vs-game.jpg`,
`variations-coast.jpg`, `variations-harbour.jpg`.
- **The rolling sea has its own drawing path** in the shader; the flat sea's code is untouched
  below it (the earlier rolling bits left inside the flat path are now unused and can go).
- **Colour by distance from land in three zones** (turquoise, the palette's shallow, its deep made
  richer), with wandering edges; **dark rock and weed shapes** through the shallows. The old
  mottling and scattered flecks are gone. Palette colours are not changed, only how they are used.
- **Fine ripples** (`textures/ripple_n.png`) and **foam as a net** (`textures/foam_lace.png`),
  both made by script; a thread of light along wave tops.
- **Waves aligned** (within about 15 degrees), longer and slower.
- **Three presets** in `data/water.json` -> `rolling.presets`: `calm` (default), `middle`,
  `lively`; flag `--sea=name`. Adam has not yet chosen between them.
- **Film mode**: `--film=view:frames` with Godot's `--write-movie` (see `main.gd`).
- Not reached from the target: reflections of the buildings in the water, the hand-painted
  softness. The lively preset shows a faint criss-cross where waves meet at the top of the view.

## Third pass: tartan fix, middle is the default
A second critique named a tartan / criss-cross pattern and preferred the middle preset. Causes
found in the shader: the two ripple layers were the same picture crossing at a fixed angle, and
the lively preset's waves crossed at up to 70 degrees with their slopes exaggerated in the light.
Fixed by turning and resizing the second ripple layer, letting ripple strength come and go in
broad patches, weaker ripples, narrower wave directions, and a softer mirror. `preset` is now
`middle`. Pictures: `tartan-fix.jpg`, `middle-default.jpg`. Adam wants the water as good as it
can be within a fraction of Godot's limits.

## Credits (Adam, 10 Dec): licence notices must stay and show in the game's credits
`CREDITS.md`, `godot/data/credits.json`, `godot/licences/`. Emil Jerkovic's godot-water-shader is
MIT (licence file read directly). None of his code is in the game yet; adapting his lingering
foam is agreed as a next step, and the rule for doing it is in `CREDITS.md`. The game has no
credits screen yet: build one that reads `credits.json` in the same step as the first adapted code.

## Files
- New: `godot/scripts/sea.gd`.
- Changed: `godot/shaders/water.gdshader`, `godot/data/water.json`, `godot/scripts/main.gd`
  (both seas made with `Sea`, the button and flag, boats handed to the sea, softer mirror numbers
  for the rolling sea in the browser), `godot/scripts/shore_map.gd` (also returns the map's image).
- `VERSION` not bumped, `REVIEW.md`, `PROGRESS.md` and `godot/README.md` not touched, to keep the
  merge with the long run clean. **Whoever merges adds those.**

## Checked, and not
- Browser renderer stills of the valley and harbour, pairs one second apart: the waves move.
- PC renderer stills: see the chat of 10 Dec for what they showed.
- Click test passes. No script or shader errors in either renderer.
- **Not checked:** how the movement feels (speed, height, rhythm), frame rate on Adam's PC, the
  browser build itself (not exported). Only Adam can judge these.

## Known weak spots
- The code-drawn boats by the pier and breakwater (`Props.boat`) are part of one big mesh and do
  not move; only the four kit gozzi ride the water. Mooring ropes do not follow the boats.
- The old mottled look of the water still shows under the waves from some angles.
- Nothing breaks on the beach in 3D: the breaking lines there are still the painted ones of v1.40.
- The shore map covers one area per scene; several islands will need it widened.

## To merge once the long run has finished
1. Fetch `godot-v1`; merge it into `waves` (expect small clashes in `main.gd` only).
2. Retake the fixed water views in both renderers against the new coastline (terrace and cliff
   chunks may have moved it), then follow "Publishing" in `claude/run-plan.md`.
