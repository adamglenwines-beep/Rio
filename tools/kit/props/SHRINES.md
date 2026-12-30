# Shrines pack (19 Dec 2026)

The wall shrine remade with the "gozzo treatment" (image textures, baked contact shading, proper detail), three
more kinds of wall shrine, and a stone pillar for the roadside shrine placed from the Build menu.

Targets: Adam's Gemini pictures in `docs/reference/shrines/`. The roadside shrine was modelled from a stock photo Adam showed in chat; it is not stored in this public repo. The old game shrine is
`current-game-shrine.png` there.

| Node | What it is | Triangles |
| --- | --- | --- |
| `Shrine` | Gable shrine: stone shelf on corbels, stone jambs and lintel, worn blue niche, plastered gable, timber barge boards, terracotta tiles and finial, praying Madonna, two groups of candles | 3,760 |
| `ShrineArch` | Round-arched stone frame, mosaic icon (Madonna and Child, painted by the script), iron cross, pot of pink flowers, brass oil lamp | 1,662 |
| `ShrineMarble` | Green-and-white marble tabernacle, arched pediment with roundel, open rusted iron door, standing Madonna with open hands, lavender in iron holders | 3,816 |
| `ShrineBrick` | Old brick-and-rubble niche, carved lintel, mossy sill, broken brick courses on top, praying Madonna, two white pots of flowers | 4,136 |
| `ShrineRoadside` | The freestanding roadside shrine the player places in a basic town (from Adam's photo of a Ligurian edicola): sandy limestone pillar, arched niche with a red brick arch and brick quoins, two painted saints above worn blue paint, small statue, stone shelf, plastered panel below, brick cornice, stone gable with brick coping, iron cross. 1.3 x 0.9 m, about 2.95 m to the cross | 20,584 |
| `ShrinePillar` | The roadside shrine's pillar: hand-laid tan, ochre and grey stones with corners bonded course by course, mortar set back, damp lower courses, moss, two pale cap slabs. 0.8 x 0.5 m, 1.68 m tall | 7,208 |

One file: `godot/kit/props/buildings/shrines.glb` (about 1.9 MB). One new texture: `tex/ShrMosaic_c.jpg`. The rest
reuse the buildings packs' textures. List: `godot/data/kit_shrines.json`.

## How the game uses them
- `kit.json` piece `shrine` now points at `shrines.glb`. `wall_kinds` lists the four wall shrines. `Facade` picks one
  per house from the house's seed, on a blank ground-floor bay as before.
- The shrine the player places (`households.json` `shrine.props`) is now `ShrineRoadside` alone, standing on its own
  foot and facing +Z. The code-drawn stone box and the wall niche on it are gone. Adam (19 Dec): this is the placed
  shrine for a basic town. `ShrinePillar` (a stone pillar with a wall shrine on its face, from his Gemini picture)
  is made but not used for now.
- `Kit.add` keeps the textures of pack materials (slots starting `Shr` or `Bld`, and `LampGlow`) through
  `PropKit._mat`, so the baked shading is multiplied in and candle flames glow like the lamps.
- The build-menu icon still uses the old flat piece (`godot/kit/shrine.glb`, `fixings.py`).

## Make and check
```
python3 tools/kit/props/shrines.py                              # builds all five (about 10 s)
python3 tools/kit/props/shrines_render.py OUT_DIR [--quick]      # the four wall shrines on a wall
python3 tools/kit/props/shrines_render.py OUT_DIR --roadside     # the placed shrine from five views
python3 tools/kit/props/shrines_render.py OUT_DIR --pillar       # the unused pillar with a gable shrine on it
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
- Weak points: the painted saints are simple shapes, and the statues are simple (a lathed robe, a mantle, a head), fine from the game camera but plain close up.
  From the side, the gable shrine's tiles read a little as separate rods. The roadside shrine is the heaviest piece, at about
  20,000 triangles (a church is 19,000); Godot's automatic detail levels cut that by distance.

# The placed shrines, three to choose from (SHR1, 30 Dec 2026). Approved by Adam the same day and built into the game

| Node | What it is | Triangles | Draw pieces |
|---|---|---|---|
| `ShrineRoadside` (in the game until then; no longer used) | stone and brick | 20,584 | 18 |
| `ShrineStone` | the same shrine, lighter | 1,066 | 1 |
| `ShrineTiles` | lime plaster, round stone roof, blue and white tile picture | 702 | 1 |
| `ShrineGate` | ochre plaster, curved shoulders, iron gate, slate roof | 1,354 | 1 |

**How:** a detailed model is photographed on to a simple one (`shrines_placed.py`, about 6 minutes; pictures: `shrines_placed_render.py`). One colour picture with
its contact shading and one normal map, 1024 dots each, inside each `.glb`. List: `godot/data/kit_shrines_placed.json`. The sheet for Gemini: `docs/mockups/shrines/`.

**Looked at on Wikimedia Commons for ideas; nothing of them is copied into the game or this repo** (all three CC BY-SA 4.0):
- Tiles: https://commons.wikimedia.org/wiki/File:Madonnetta_Raimondi.jpg (Bubici Paolo)
- Gate, shape: https://commons.wikimedia.org/wiki/File:Carasco-ponte_vecchio-edicola_(2024).jpg (Dapa19)
- Gate, worn plaster over rubble, roof and flowers: https://commons.wikimedia.org/wiki/File:Stràdda_a-a_Certôza_(Moìn,_Toiràn)_-_madonétta_(3).jpg (N.Longo)
- The rest: https://commons.wikimedia.org/wiki/Category:Wayside_shrines_in_Liguria

**In the game:** with a shrine in hand three small pictures stand where other buildings have their levels (click one, or keys 1 to 3); one price for all. The list is
`godot/data/place_help.json`, `looks`: another look, or looks for another kind, is an entry there and a piece in `kit.json`. A placed one keeps `look` (never `level`).
Shrines without a `look` are drawn as the first, so old towns get the lighter stone one. Test: `tests/qa/place_help.gd`, part LOOKS.
**Not done:** the look of one that stands cannot be changed (take it away and place another). Not timed on Adam's PC. Gemini's sheet may still come back for better surfaces.
**Weak:** the faces are plain close by; the round roof shows its flat pieces; thin lines where parts meet.
