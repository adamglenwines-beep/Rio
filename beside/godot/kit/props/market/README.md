# Borgo market pack (branch `kit-market`)

Stalls, goods displays and a few extras for the piazza market. Built on 10 Dec 2026 in a
chat, in the same way as the props kit (`tools/kit/props/README.md` has the conventions:
metres, pivot bottom-centre, front faces +Z in Godot, material names are recolourable slots,
`AO` vertex colour, variants as child nodes).

**Nothing here is in the Godot scene yet, and no existing file was changed.** The pack has
its own manifest, `godot/data/kit_market.json`. The `.glb.import` files are missing on
purpose: Godot writes them the first time it opens the project.

## Rebuilding

```
python3 tools/kit/props/market.py                                        # build and export every piece
python3 tools/kit/props/market.py --only stall_fish,scales               # only some pieces
python3 tools/kit/props/market.py --render godot/screenshots/kit-market  # also render the preview sheets
```

## Pieces

| Piece | What it is | Variants |
|---|---|---|
| `stall_canopy` | 2.4 x 0.9 m trestle table under a striped canvas canopy | — |
| `stall_table` | 2.0 x 0.8 m trestle table | `Plain`, `Cloth` |
| `stall_fish` | Fishmonger's marble slab on a timber stand, crates below | `Fill0`–`Fill2` |
| `umbrella` | Striped market umbrella, 2.9 m across, stone foot | — |
| `display_vegetables` | Four trays: tomatoes, courgettes, aubergines, onions | `Fill0`–`Fill2` |
| `display_fruit` | Three baskets: lemons, oranges, figs | `Fill0`–`Fill2` |
| `display_bread` | Bread board: round loaves, long loaves, basket of rolls | `Fill0`–`Fill2` |
| `display_focaccia` | Board with stacks of focaccia | `Fill0`–`Fill2` |
| `display_pottery` | Oil jar, jugs, bowls, plates, flowerpots | `Fill0`–`Fill2` |
| `display_wine_oil` | Demijohns, wine bottles, oil jar, cruets | `Fill0`–`Fill2` |
| `scales` | Balance scales with brass pans, for a table top | — |
| `basket_stack` | Empty wicker baskets, stacked | — |
| `hawker_cart` | The street handcart with a small canopy and produce | — |

## Putting a stall together

- The `display_*` pieces and `scales` sit **on a table**. Place them at the table-top
  height, 0.84 m (`placing.table_top_m` in the manifest).
- Each display covers about 0.95 x 0.70 m, so two fit on either table, at x = -0.52 and
  x = +0.52 from the table's centre.
- `stall_fish` carries its own fish. Do not put displays on it.
- Fill levels are meant to follow stock: `Fill0` nearly sold out, `Fill2` full.
- Canopy stripes are the slots `CanopyA` and `CanopyB`, so each stall can have its own
  colours. Produce, glaze and bread colours are slots too (listed in the manifest).

## Previews

`godot/screenshots/kit-market/`: `market-1` to `market-4` show every piece and variant with a
1.8 m grey box for scale. `market-dressed-front` and `market-dressed-above` show stalls with
displays placed on them as the game would.

## Known rough spots

- Checked by Blender renders only (including a back-face check). Not yet loaded in Godot.
- Flat colours, no textures: the canvas has no weave and the bread no crust detail.
- The wicker on the demijohns reads as a smooth shape from a distance.
- `display_fruit` is the heaviest piece (about 23k triangles over its three fill levels,
  because every fruit is modelled). Fine for a few stalls; worth a lighter version if a
  market ever shows dozens.
- The table cloth is one-sided: from underneath it is see-through.
