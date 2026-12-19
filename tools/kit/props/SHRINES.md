# Shrines pack (19 Dec 2026)

The wall shrine remade with the "gozzo treatment" (image textures, baked contact shading, proper detail), three
more kinds of wall shrine, and a stone pillar for the roadside shrine placed from the Build menu.

Targets (Adam's pictures, made with Gemini): `docs/reference/shrines/`. The old game shrine is
`current-game-shrine.png` there.

| Node | What it is | Triangles |
| --- | --- | --- |
| `Shrine` | Gable shrine: stone shelf on corbels, stone jambs and lintel, worn blue niche, plastered gable, timber barge boards, terracotta tiles and finial, praying Madonna, two groups of candles | 3,760 |
| `ShrineArch` | Round-arched stone frame, mosaic icon (Madonna and Child, painted by the script), iron cross, pot of pink flowers, brass oil lamp | 1,662 |
| `ShrineMarble` | Green-and-white marble tabernacle, arched pediment with roundel, open rusted iron door, standing Madonna with open hands, lavender in iron holders | 3,816 |
| `ShrineBrick` | Old brick-and-rubble niche, carved lintel, mossy sill, broken brick courses on top, praying Madonna, two white pots of flowers | 4,136 |
| `ShrinePillar` | The roadside shrine's pillar: hand-laid tan, ochre and grey stones with corners bonded course by course, mortar set back, damp lower courses, moss, two pale cap slabs. 0.8 x 0.5 m, 1.68 m tall | 9,076 |

One file: `godot/kit/props/buildings/shrines.glb` (about 1.9 MB). One new texture: `tex/ShrMosaic_c.jpg`. The rest
reuse the buildings packs' textures. List: `godot/data/kit_shrines.json`.

## How the game uses them
- `kit.json` piece `shrine` now points at `shrines.glb`. `wall_kinds` lists the four wall shrines. `Facade` picks one
  per house from the house's seed, on a blank ground-floor bay as before.
- The placed roadside shrine (`households.json` `shrine.props`) is now `ShrinePillar` plus the gable `Shrine` on its
  front at 0.55 m. The code-drawn stone box is gone. The pillar is taller than the old box (1.68 m against 1.15 m),
  so the shrine fits under the cap.
- `Kit.add` keeps the textures of pack materials (slots starting `Shr` or `Bld`, and `LampGlow`) through
  `PropKit._mat`, so the baked shading is multiplied in and candle flames glow like the lamps.
- The build-menu icon still uses the old flat piece (`godot/kit/shrine.glb`, `fixings.py`).

## Make and check
```
python3 tools/kit/props/shrines.py                              # builds all five (about 10 s)
python3 tools/kit/props/shrines_render.py OUT_DIR [--quick]      # the four wall shrines on a wall
python3 tools/kit/props/shrines_render.py OUT_DIR --pillar       # the roadside shrine from four sides
godot --headless --path godot --import
VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x900x24" \
  godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x900 \
  --script res://../tools/kit/props/shrines_check.gd -- --out=/tmp/shrtest
```
Pictures: `godot/screenshots/shrines/` (Blender, and `godot-*.jpg` from Godot's PC renderer).

## Honest state
- Checked in Blender and in a Godot test scene with the PC renderer. Not checked in the browser renderer, inside the
  island game, or on Adam's PC.
- Colour factors are linear: Godot shows them lighter than the numbers suggest. The first try came out washed out and
  was darkened.
- Weak points: the statues are simple (a lathed robe, a mantle, a head), fine from the game camera but plain close up.
  From the side, the gable shrine's tiles read a little as separate rods. The pillar is the heaviest piece, at about
  9,000 triangles; Godot's automatic detail levels cut that by distance.
