# Goods props (branch `kit-goods`, 10 Dec 2026)

Group E of the prop kit: the goods in `claude/game-framework.md` that groups A to D did not
cover. Made in a chat session while another session was building v1.23 to v1.31, so it
touches no existing file: everything here is new.

- Script: `tools/kit/props/goods.py` (uses `common.py` and helpers from `resources.py`, edits neither).
- Pieces: `godot/kit/props/goods/*.glb` (17 pieces, about 86,000 triangles in all, 4.9 MB).
- Manifest: `godot/data/kit_goods.json` (its own file; same layout as `kit_props.json`).
- Contact sheets: `godot/screenshots/kit-goods/goods-1.jpg` to `goods-4.jpg`.
- Run: `python3 tools/kit/props/goods.py --render godot/screenshots/kit-goods`.
  Do not run two copies at once: both write the manifest.

## What is in it
| Piece | Framework item | Variants |
|---|---|---|
| `amphora`, `amphora_group` | Pottery, wine and oil storage | group: Fill0 to Fill2 |
| `oil_jar` | Olive oil | Closed, Open |
| `pot_stack` | Pottery (Level 2 need, balcony pots) | Fill0 to Fill2 |
| `roof_tile_stack` | Roof tiles from the potter | Fill0 to Fill2 |
| `charcoal_heap` | Charcoal | Fill0 to Fill2 |
| `clay_heap` | Clay | Fill0 to Fill2 |
| `lime_bin` | Lime | Fill0 to Fill2 |
| `salt_tub` | Salt | Fill0 to Fill2 |
| `firewood_stack` | Firewood (household fuel) | Fill0 to Fill2 |
| `linen_bolts` | Linen | Fill0 to Fill2 |
| `grape_basket`, `chestnut_basket` | Grapes, chestnuts | none |
| `bread_board` | Bread and focaccia | Fill0 to Fill2 |
| `vegetable_crate` | Vegetables | none |
| `wine_press` | Wine press (torchio) | none |
| `olive_mill` | Olive press (frantoio) | none |

New material slots: `Charcoal`, `Lime`, `Clay`, `Salt`, `Glaze`, `Oil`, `Linen`, `Bread`, `Veg`
(listed with notes in `kit_goods.json`).

## Still to do before these can be used
- **Not in the Godot scene.** Nothing loads them. There are no `.glb.import` files: Godot
  writes those the first time the project is opened with this branch merged.
- Merge `kit-goods` into `godot-v1` only when no other session is building.
- Nets are not here because `harbour/net_heap` and `harbour/net_rack` already exist.

## Honest read (from the contact sheets only; nobody has seen these in Godot)
- Best: amphorae, oil jar, firewood stack, wine press, roof tiles.
- Plain: the olive mill is smooth stone with little detail; the linen is plain rolls.
- Weak: the clay heap is a smooth mound with boxes on it, the same fault as `rubble_heap`.
  The lime is a flat white sheet in a box.
- Like the other props these are flat colour with baked shading and no textures, so they
  will look cleaner than the houses.
- `pot_stack` (13.8k triangles) and `charcoal_heap` (12.2k) are over the kit's 10k guide.
