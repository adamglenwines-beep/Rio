# Pot plants and balcony flowers

17 files in `godot/kit/props/plants/` (67 variants), list `godot/data/kit_plants.json`. Made anew on 28 Dec 2026 (AS1) with real leaves and flowers;
names, variants, sizes and pivots are those of the first pack (10 Dec 2026), so whatever places them did not change.

```
python3 tools/kit/props/plants_tex.py FOLDER       # only when the pictures change; FOLDER = Adam's cut-leaves.jpg, cut-flowers.jpg, cut-vegetables.jpg (private repo)
python3 tools/kit/props/plants.py [--only name]    # the models: 7 seconds, no Blender
godot --headless --path godot --import
```

## How they are made
- **One picture for all:** `plants_atlas.png`, 2048 x 2048, 8 by 8 cells, 4 of them free. 36 leaves, flowers and vegetables cut out of Adam's three pictures (made with Gemini), white
  copies of three flowers that take the colour of the house, bunches of them for far off, and clay, soil, bark, iron and cactus skin painted by the script.
  `plants_atlas.json` tells where each lies and the narrow outline of its card.
- No coloured rim: the colour runs on under the edge. The edge is a slope (half see-through = the edge), and the shader lets thin parts keep their width in the small copies.
- **One material** (`plants.tres`, `plants.gdshader`) and **one surface for each piece**: one draw call, where the old ones took 3 to 17. Cut out, not blended.
- **Leaves and flowers** are cards of four triangles that bend a little, lit as if they lay on a round head of leaves, the same from both sides. In the middle of each plant is a small
  dark round body with leaves painted on it, so nobody looks through it and fewer cards do.
- **Colours of the house:** the see-through value of the vertex colour (times 15) says what a part is: 0 own colour, 1 `FlowerRed`, 2 `FlowerPink`, 3 solid, 4 `Terracotta`, 5 `TerracottaAged`,
  6 to 9 `PotBlue`, `PotGreen`, `PotYellow`, `PotWhite`. `PropKit` hands the colours to each piece (instance shader parameters `red`, `pink`, `clay` ...). Purple, white and
  yellow flowers, daisies and leaves keep their own colour, as before.
- **Three levels of detail** made by the script (near, from about 25 m, from about 60 m), as three surfaces in the `.glb`; `plants_import.gd` joins them into one mesh with Godot's own table of
  lighter versions. Godot's automatic ones would delete the cards (`claude/engine-facts.md`). A new `.glb` here needs `import_script/path` and `generate_lods=false` in its `.import`.
- In a MultiMesh all copies share one set of colours: give them to the MultiMeshInstance3D with `PropKit.plant_colours(node, colours)`.

## Triangles (all variants together)
Before 179,564. Now 123,000 near, about 43,000 from 25 m, 14,000 from 60 m. No single variant has more than before.

## Pieces
Loose (pivot bottom centre): `pot_geranium` (Small/Medium/Large), `pot_flowers` (Petunia, PetuniaPurple, Marguerite, Marigold), `bowl_flowers` (Mixed, White), `urn_flowers` (Lilac, Pink, Agave),
`pot_herbs` (Basil, Rosemary, Lavender), `pot_succulents` (Agave, Aloe, Echeveria, PricklyPear), `pot_tree` (Lemon, Bay), `pot_ivy` (Tall, Urn), `pot_painted` (Blue, Yellow, Green, White, BlueSmall, GreenTall).

Against a wall (pivot on the wall face): `pot_cluster` (A, B, C, Row), `wall_pot` (Geranium, Petunia, Ivy; pivot at the iron ring), `step_pots` (Row3, Row5, Row5Mixed; one pot per tread).

Fitted to the building kit (details under `placing` in the list):
- `windowbox_flowers`: `Box760_*` / `Box1000_*` in Geranium, Trailing, Mixed, Herbs: in the place of the kit's plain `windowbox`.
- `sill_pots`: `Sill760_A/B`, `Sill1000_A/B` (open shutters only).
- `balcony_rail_boxes`: `Rail1720_*` / `Rail2200_*` in Trailing, Geranium, Mixed, hooked over the outside of the railing. `balcony_pots`: `Floor1720_A/B`, `Floor2200_A/B`.
- `doorstep_pots`: `Narrow_*` / `Wide_*` in Pair, Bay, Jumble.

Bougainvillea was left out on purpose (Adam). Notes on the first pack: `claude/plants-pack-2026-12-10.md`.

## Vegetables (AS1, second part)
`vegetables.glb` (made by the same script, `--only vegetables`): chard, tomato, cabbage, beans, lettuce, basil, three of each, for the vegetable plot that fills a gap (`scripts/gap_plants.gd`). Not in the list of props:
nothing else uses them. Triangles near / from 25 m / from 60 m, and before: chard 180 / 52 / 18 (224), tomato 742 / 218 / 82 (1,292), cabbage and lettuce 264 / 96 / 30 (336), beans 666 / 168 / 90 (1,272), basil 301 / 49 / 26 (416).

## Wood, wicker and iron (AS1, third part): `surfaces.py`, `surfaces_tex.py`, `godot/data/prop_surfaces.json`
- `surfaces_tex.py` paints three pictures that repeat (`godot/kit/props/surfaces/`): wood, weave with a strip of plain cane, wrought iron. Green paint is `textures/PaintedWood009A` (CC0), which was there already.
- `surfaces.py` lays them on 38 props that had one plain colour, plank by plank (grain along each plank, each in a shade of its own), and makes `bench_wood`, `cafe_set` and what lies in `vegetable_crate` and
  `grape_basket` anew. It starts from the plain models in the history (`BEFORE`), so it can be run again. **`market.py`, `goods.py`, `street.py`, `harbour.py` and `resources.py` would write the plain ones back: run it after them, with `--from` the commit that has their new models.**
- The game gives the pictures to every prop named under `pieces` in `prop_surfaces.json` (`PropKit._surface`). Lighter, darker, duller: `tint`, `rough`, `bumps` there. No new run needed.
- Godot makes the lighter versions of these itself. No prop has more triangles or parts than before.
