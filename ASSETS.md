# Assets

Every texture the game uses, where, and its licence. The full library (74 sets) is in
`assets/textures/` (see its README); only the sets below are packed for the browser
(`tools/pack_textures.py` → `assets/textures/web/`) and loaded by the game.

All are **CC0** (public domain, no attribution required).

| Layer key | Texture set | Used for | Source | Licence | Download @1024 / @512 |
|---|---|---|---|---|---|
| `plaster` | `plastered_wall` | house walls (tinted per house) | [Poly Haven](https://polyhaven.com/a/plastered_wall) | CC0 | 600 KB / 118 KB |
| `plasterWorn` | `damaged_plaster` (v0.13; was `red_plaster_weathered`) | where plaster has fallen away on worn houses; rough render dados | [Poly Haven](https://polyhaven.com/a/damaged_plaster) (Amal Kumar) | CC0 (checked on polyhaven.com, 27 Nov 2026) | 602 KB / 157 KB |
| `stoneBase` | `stone_wall_04` | harbour stone bases, plinths, passage vaults | [Poly Haven](https://polyhaven.com/a/stone_wall_04) | CC0 | 848 KB / 194 KB |
| `stoneDry` | `stone_wall` | dry-stone terrace walls | [Poly Haven](https://polyhaven.com/a/stone_wall) | CC0 | 701 KB / 203 KB |
| `stoneDressed` | `Bricks111B` | dressed stone: arch frames, quay edges | [ambientCG](https://ambientcg.com/view?id=Bricks111B) | CC0 | 480 KB / 123 KB |
| `cliff` | `cliff_side` | cliffs and steep rock (toned toward grey) | [Poly Haven](https://polyhaven.com/a/cliff_side) | CC0 | 569 KB / 164 KB |
| `rock` | `rock_face_03` | outcrops and broken rock | [Poly Haven](https://polyhaven.com/a/rock_face_03) | CC0 | 737 KB / 178 KB |
| `ground` | `Ground081` | dry stony hillside earth (tinted by terrain colour) | [ambientCG](https://ambientcg.com/view?id=Ground081) | CC0 | 861 KB / 224 KB |
| `cobble` | `cobblestone_floor_001` | lanes and stairs | [Poly Haven](https://polyhaven.com/a/cobblestone_floor_001) | CC0 | 676 KB / 167 KB |
| `setts` | `pavement_05` | piazza, quay, slipway | [Poly Haven](https://polyhaven.com/a/pavement_05) | CC0 | 544 KB / 130 KB |
| `slateA` | `RoofingTiles003` | slate roofs | [ambientCG](https://ambientcg.com/view?id=RoofingTiles003) | CC0 | 596 KB / 160 KB |
| `slateB` | `RoofingTiles013A` | slate roofs (variant) | [ambientCG](https://ambientcg.com/view?id=RoofingTiles013A) | CC0 | 110 KB / 39 KB |
| `terraA` | `RoofingTiles012B` | terracotta roofs | [ambientCG](https://ambientcg.com/view?id=RoofingTiles012B) | CC0 | 269 KB / 78 KB |
| `terraB` | `RoofingTiles014C` | terracotta roofs (variant) | [ambientCG](https://ambientcg.com/view?id=RoofingTiles014C) | CC0 | 450 KB / 129 KB |
| `woodPaint` | `PaintedWood009B` | shutters and doors (tinted) | [ambientCG](https://ambientcg.com/view?id=PaintedWood009B) | CC0 | 536 KB / 95 KB |
| `planks` | `Planks012` | weathered timber boat-store doors | [ambientCG](https://ambientcg.com/view?id=Planks012) | CC0 | 585 KB / 128 KB |
| `scrub` | `Ground063` | wild hillside floor: dry grass and scrub (v0.9) | [ambientCG](https://ambientcg.com/view?id=Ground063) | CC0 | 917 KB / 234 KB |
| `soil` | `Ground085` | terrace treads and garden soil (v0.9) | [ambientCG](https://ambientcg.com/view?id=Ground085) | CC0 | 968 KB / 230 KB |
| `pebbles` | `ganges_river_pebbles` | pebble beach and shallow sea bed (v0.9) | [Poly Haven](https://polyhaven.com/a/ganges_river_pebbles) | CC0 | 671 KB / 204 KB |
| `rockPale` | `rocks_ground_06` | boulders, rock shelves and skerries (v0.9) | [Poly Haven](https://polyhaven.com/a/rocks_ground_06) | CC0 | 895 KB / 209 KB |
| `rubble` | `Bricks078` | rough stone ground floors, and the stone under worn plaster (v0.10) | [ambientCG](https://ambientcg.com/view?id=Bricks078) | CC0 | 624 KB / 167 KB |

Medium and High load the 1024 px files; Low loads the 512 px files.

## How assets are checked

Every packed layer can be inspected on the test page `tools/asset-test.html` (open it
through the local server: `http://localhost:8000/tools/asset-test.html`). It tiles each
colour map 3×2 so seams and repetition show, next to the packed normal/roughness data.
The four layers added in v0.9 were checked there: no seams; repetition is hidden in the
game by the large-scale second sample.

## Not used (and why)

- `red_plaster_weathered` (Poly Haven, CC0): the worn-plaster layer until v0.12, replaced by
  `damaged_plaster` in v0.13; its source files stay in `assets/textures/red_plaster_weathered/`.
- (`damaged_plaster` was here until v0.13, when its CC0 licence was confirmed on polyhaven.com:
  the asset page exists, by Amal Kumar, and Poly Haven's licence page puts every asset under CC0.)
- No 3D model packs (Kenney, Quaternius) yet: shapes are made by code. The sandbox cannot
  reach those sites either, so nothing new was downloaded in this run.

## Paid packs that might be worth buying (nothing has been bought)

Prices could **not be checked** in the v0.9–v0.11 run (the build sandbox has no access to
shop sites); the figures are from memory and need confirming before any purchase. Check
that each licence allows use in a game you may sell.

| Pack | Rough price | Why it could be worth it |
|---|---|---|
| A Mediterranean plant set of real 3D models: bougainvillea, agave, prickly pear, olive, stone pine (for example from the Fab / Quixel Megascans store, or a stylised plant pack on itch.io or the Unity/Unreal stores) | about US$10–40 per pack; some single plants a few dollars | The biggest remaining gap from the targets is vegetation. Our bushes and climbers are lumps made by code; proper leafy models with cut-out textures would lift every view. Check first whether the free Quaternius and Kenney nature packs are enough. |
| A small-boat pack with rowing and fishing boats in the Mediterranean style (CGTrader, Sketchfab store, itch.io) | about US$10–30 | Our boats are simple hulls. A handful of good gozzo-style boats, with oars, nets and crates, would improve the harbour close up. |
| SpeedTree (subscription) or a tree-library pack | about US$19 a month for the indie plan | Only if a later run wants trees that move in the wind and come with ready-made levels of detail. Probably overkill for this game's style. |

Not recommended: paid texture subscriptions (Poliigon, Textures.com). The CC0 library
already in `assets/textures/` covers every surface used so far.

- **Walkers (v1.278)**: `godot/kit/people/walkers.res`, baked from our villager (walk from Quaternius' Universal Animation Library, CC0) and the Horse of Quaternius' Farm Animals pack (its folder has no licence file; his packs are published as CC0).

- **Piazza floors (v1.294)**: `godot/textures/paving/slabs_*` from Poly Haven
  [monastery_stone_floor](https://polyhaven.com/a/monastery_stone_floor) (Amal Kumar, CC0) and `cobbles_*` from
  [cobblestone_floor_08](https://polyhaven.com/a/cobblestone_floor_08) (Rob Tuytel, CC0). `tools/paving/make_paving.py`
  downloads the 1k sets and makes, for each, the colour picture, the bump picture and one packed picture (height, a grey
  that differs from stone to stone, joints). 1.8 MB in the repository for the six pictures.

- **The sea cliffs' stone (D1, plots, checks and cliffs run)**: `godot/textures/cliff_smooth_*`, `cliff_beds_*` and `cliff_broken_*` from Poly Haven
  [marble_cliff_05](https://polyhaven.com/a/marble_cliff_05), [marble_cliff_04](https://polyhaven.com/a/marble_cliff_04) and
  [marble_cliff_06](https://polyhaven.com/a/marble_cliff_06) (Amal Kumar, CC0): photo scans of real cliff faces, 20, 12.7 and 8.1 m across.
  `tools/cliffs/scans.py` makes the six pictures (2.9 MB) and `tools/cliffs/scan_slow.png` (0.1 MB) from the downloaded ones.
