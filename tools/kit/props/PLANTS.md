# Pot plants and balcony flowers (branch `kit-plants`)

Made 10 Dec 2026 by `plants.py` in Blender, using the Rio-reference photos as the guide
(the favourite courtyard with its crowd of pots; the stone house with pots up its outside
stairs and a geranium balcony; the roof-terrace plants in the Rome street). The photos
themselves stay in the private repo.

```
python3 tools/kit/props/plants.py                                   # build and export every piece
python3 tools/kit/props/plants.py --only pot_geranium,wall_pot      # some pieces
python3 tools/kit/props/plants.py --render godot/screenshots/kit-plants            # + contact sheets and the fitted facade
python3 tools/kit/props/plants.py --dressed-only --render godot/screenshots/kit-plants   # only the fitted facade
```

Output: 17 files in `godot/kit/props/plants/` (67 variants), manifest `godot/data/kit_plants.json`
(its own file; `kit_props.json` is untouched). **Nothing is placed in the Godot scene and no
existing file was changed.** Bougainvillea was left out on purpose.

## Pieces

Loose (pivot bottom-centre on the ground):
`pot_geranium` (Small/Medium/Large), `pot_flowers` (Petunia, PetuniaPurple, Marguerite, Marigold),
`bowl_flowers` (Mixed, White), `urn_flowers` (Lilac, Pink, Agave), `pot_herbs` (Basil, Rosemary,
Lavender), `pot_succulents` (Agave, Aloe, Echeveria, PricklyPear), `pot_tree` (Lemon, Bay),
`pot_ivy` (Tall, Urn), `pot_painted` (Blue, Yellow, Green, White, BlueSmall, GreenTall).

Against a wall (pivot on the wall face): `pot_cluster` (A, B, C, Row), `wall_pot` (Geranium,
Petunia, Ivy; pivot at the iron ring), `step_pots` (Row3, Row5, Row5Mixed; one pot per kit tread).

Fitted to the building kit (pivot = the kit piece's own attach point; details under `placing`
in the manifest):
- `windowbox_flowers`: `Box760_*` / `Box1000_*` in Geranium, Trailing, Mixed, Herbs. Same pivot
  and node sizes as the kit's plain `windowbox`, so `facade.gd` can use it in its place.
- `sill_pots`: `Sill760_A/B`, `Sill1000_A/B`, little pots on the sill (open shutters only).
- `balcony_rail_boxes`: `Rail1720_*` / `Rail2200_*` in Trailing, Geranium, Mixed, hooked over the
  outside of the railing. Pivot = the balcony bay's pivot.
- `balcony_pots`: `Floor1720_A/B`, `Floor2200_A/B`, pots on the balcony floor clear of the door.
- `doorstep_pots`: `Narrow_*` / `Wide_*` in Pair, Bay, Jumble.

## Things the game must know

1. **Leaves and petals are single faces with double-sided materials.** Keep back-face culling
   off for the Plant* and Flower* slots (`prop_kit.gd` already keeps the file's setting).
2. **New slots:** `PlantDark`, `PlantLight`, `PlantGrey`, `FlowerPink`, `FlowerRed`,
   `FlowerPurple`, `FlowerWhite`, `FlowerYellow`, `TerracottaAged`, `PotBlue`, `PotGreen`,
   `PotYellow`, `PotWhite`. Flower colours are separate slots so each house can repaint its
   flowers; the painted-pot slots can take any colour per copy.
3. **The `AO` vertex colour carries more than contact shading on plants:** each clump goes from
   light on the outside to dark in the middle. Multiply it into albedo as for the other props.
4. `prop_kit.gd` has its own tint for `Plant` and `Terracotta`; the new slots have none, so
   they show the colours stored in the files until tints are added.

## Checks done

- All 17 files import in Godot 4.7.2 (headless) with the expected variant nodes, the AO colour
  on every surface and double-sided materials.
- `plants-dressed-front.jpg` / `-side.jpg` put the fitted pieces on the real kit bays
  (window, door and balcony bays loaded from `godot/kit/`): boxes sit on their windows,
  rail boxes on the railings, pots inside the balcony and on the sills.
- Not done: nothing was seen in the Godot scene or under its lighting.

## Honest read

- **Best:** geraniums (round leaves read at once), the trailing window and rail boxes, the
  clusters. The amount of pots does most of the work, as in the favourite photo.
- **Looks made by code:** petals and leaves are flat facets with one colour each; close up the
  flowers are five-sided blobs. Rosemary and basil are weak. The lemon and bay canopies are
  loose leaves, not a dense crown. Pots are perfectly round and unweathered.
- **Heavy:** triangle counts are per file with every variant (one shown at a time). The fullest
  single variants (rail boxes, cluster B, big urn) are 6-8.5k triangles; many copies in one view
  will want simpler far versions later.
- **Next round:** a leaf/petal texture sheet, weathered and chipped pots, dead-heads and bare
  stems for poor households, far versions, and bougainvillea when wanted.
