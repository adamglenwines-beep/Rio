# Pot plants and balcony flowers pack — 10 Dec 2026

Built in a Rio chat while another build was running, so it is on its own branch and touches no existing file.

## Where it is
- **Branch:** `kit-plants` (commit `9698060`), branched from `godot-v1` after v1.35. **Not merged, not in the Godot scene, not live.**
- **Files:** 17 `.glb` files (67 variants) in `godot/kit/props/plants/`, manifest `godot/data/kit_plants.json`, script `tools/kit/props/plants.py`, notes `tools/kit/props/PLANTS.md`.
- **Pictures:** `godot/screenshots/kit-plants/` — `plants-1.jpg` to `plants-7.jpg` (every variant, labelled) and `plants-dressed-front.jpg` / `plants-dressed-side.jpg` (the fitted pieces on real kit bays).

## What Adam chose
- References from the Rio-reference repo (favourite courtyard photo first; also the stone house with pots up its stairs).
- Loose pots with plants, balcony and window boxes. **Bougainvillea skipped** ("Skip bou then"). No separate empty pots or stacks.
- Both standalone props and versions sized to the building kit.
- Built in the chat, in Blender.

## Still needed (Adam, 10 Dec, after seeing the renders)
- **Far versions.** Simpler, lighter versions of the plant pieces for when they are seen from a distance or in large numbers. Not built yet, and no go-ahead given to build them; do not treat the pack as finished without them.

## Pieces
- **Loose pots:** `pot_geranium` (3 sizes), `pot_flowers` (petunia pink/purple, marguerite, marigold), `bowl_flowers`, `urn_flowers` (the big oil-jar planters; Lilac, Pink, Agave), `pot_herbs` (basil, rosemary, lavender), `pot_succulents` (agave, aloe, echeveria, prickly pear), `pot_tree` (lemon, clipped bay), `pot_ivy`, `pot_painted` (six colourful glazed pots).
- **Against a wall:** `pot_cluster` (A, B, C, Row: ready-made groups of 5 to 8 pots), `wall_pot` (pot in an iron ring), `step_pots` (one pot per kit stair tread).
- **Fitted to the kit:** `windowbox_flowers` (same pivot and node names as the kit's plain `windowbox`, four planting styles, both window widths), `sill_pots`, `balcony_rail_boxes` (hooked outside the railing, both balcony widths, three styles), `balcony_pots` (on the balcony floor, clear of the door), `doorstep_pots` (Narrow/Wide × Pair, Bay, Jumble).

## What the game needs to know
- New colour slots: `PlantDark`, `PlantLight`, `PlantGrey`; `FlowerPink`, `FlowerRed`, `FlowerPurple`, `FlowerWhite`, `FlowerYellow`; `TerracottaAged`; `PotBlue`, `PotGreen`, `PotYellow`, `PotWhite`. Flower and painted-pot colours can be changed per house.
- Leaves and petals are single faces with double-sided materials; keep back-face culling off for them.
- The baked `AO` colour on plants also holds a light-outside, dark-inside gradient.
- Fit details for each kit piece are under `placing` in `kit_plants.json`.

## Checked
- All 17 files import in Godot 4.7.2 headless: variant nodes, AO colour and double-sided materials present.
- Fit checked by rendering the pieces on the real window, door and balcony bays in Blender.
- **Not checked:** nothing seen in the Godot scene or its lighting.

## Honest state (Claude's read; Adam has not reviewed it beyond the renders)
- Best: geraniums, trailing window and rail boxes, the clusters. Quantity and colour do most of the work.
- Weak: flowers are flat five-sided facets close up; rosemary and basil; tree canopies are loose leaves; pots are perfectly round and clean.
- Heavy: fullest single variants are 6 to 8.5k triangles (cluster B, rail boxes, balcony sets), which is why the far versions are needed.

## To use it (waits for Adam's go-ahead)
1. Merge `kit-plants` into `godot-v1` (all new files, should be clean) once the other build is finished.
2. `godot --headless --path godot --import`.
3. Placement code: swap `windowbox` for `windowbox_flowers` in `facade.gd`, add balcony, doorstep and sill dressing by wealth, scatter clusters in yards and piazza; add tints for the new slots in `prop_kit.gd`.

## Ideas for a second round
Far versions (needed, see above); leaf and petal texture sheet; weathered or chipped pots; poorer versions (bare stems, fewer flowers); bougainvillea when wanted.
