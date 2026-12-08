# Borgo: Godot test scene (V1)

A small, flat, hand-laid Ligurian scene to judge the look in a real engine before moving the
game: a round piazza with a fountain, one lane, and six houses. No generator, terrain, sea,
trees or gameplay. Built with Godot 4.7.2.

## See it
- **Browser:** https://adamglenwines-beep.github.io/Rio/godot-web/ (uses Godot's simpler
  "Compatibility" renderer, so it is flatter than the PC version).
- **On a PC (the view that counts):** download Godot 4.7 (free, no install) from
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

## Seeing Forward+ in the cloud workspace (no graphics card)
Install the software Vulkan driver (`apt-get install mesa-vulkan-drivers`), then:
`VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 -- --shots=/tmp/shots --views=piazza,overview`
It is slow (about a minute per view). `--views=` limits which preset views are saved and
`--basic` forces the original lighting. `screenshots/forward-plus/` holds before/after pairs.
