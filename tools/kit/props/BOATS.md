# Lateen boats: sailing gozzo, tartana, leudo (branch `kit-boats`, 11 Dec 2026)

Three new boats next to the existing gozzo (`godot/kit/props/boat/gozzo.glb`, unchanged).
Script: `tools/kit/props/boats_sail.py` (new; `boat_gozzo.py` and `common.py` not edited).
Files: `godot/kit/props/boats/{gozzo_vela,tartana,leudo}.glb`, manifest `godot/data/kit_boats.json`,
renders in `godot/screenshots/kit-boats/` (`<boat>-sheet.jpg` per boat, `lineup.jpg` for scale).

```
python3 tools/kit/props/boats_sail.py                                   # build all three
python3 tools/kit/props/boats_sail.py --only leudo --render DIR         # quick renders
python3 tools/kit/props/boats_sail.py --render DIR --lineup --final     # full-size renders + line-up
```

## Variant nodes (show one)
| Node | Meaning |
|---|---|
| `Afloat` | z=0 is the water; sail furled along the yard (moored) |
| `Sailing` | z=0 is the water; sail set and full of wind, sheeted to starboard (jib set too) |
| `Beached` | z=0 is the ground; sail furled; on rollers, heeled 3.5–5 degrees |

The hull and the furled rig are one mesh each, shared between nodes. The gozzo_vela's
`Afloat`/`Sailing` nodes have the gozzo's `WaterMask` cap (open boat); the decked boats need none.

## The boats
| Boat | Size | Triangles (unique) | Notes |
|---|---|---|---|
| gozzo_vela | 6.6 x 2.1 m, mast 3.6 m, yard 7 m | ~32k | gozzo hull + mast through the forward thwart, rudder and tiller |
| tartana | 13.5 x 4.3 m, mast 10.2 m, yard 17.5 m | ~38k | fishing: drift nets heaped aft, fish crates, bowsprit + jib, 3 shrouds a side |
| leudo | 15.1 x 5.3 m, mast 8.6 m raked 10 deg, yard 17 m | ~38k | trader: barrels and sacks, cargo hatch, cambered deck, bowsprit + jib |

Leudo sizes from the restored leudo *Nuovo Aiuto di Dio* (1924, Sestri Levante): 15.10 m long
excluding bowsprit, 5.30 m beam, 1.50 m draft; its forward-raked mast doubled as the cargo derrick
and its deck has a very pronounced camber. Tartana: one mast, big lateen, bowsprit and fore-sail.

## Slots
Standard kit slots plus one new slot, `Sail` (canvas; preview off-white; draw double-sided).
Cloth seams are thin raised strips on both faces of the sail. The AO bake speckled the thin sail,
so sail faces get flat AO (seams 0.8) instead.

## Known limits
- Rigging lines are 1–2 cm thick: they will shimmer or vanish at town distance. Fine for close views.
- The set sail is one fixed shape (starboard tack); a port-tack version would be a mirrored node.
- Sails do not move; a wind/flutter shader could be added later.
- Deck cargo uses light barrels and sacks (resources.barrel_into is ~5,500 triangles each).
