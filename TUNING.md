# Borgo: numbers for Adam to tune

Every number in the game is a guess until you have played it. This sheet lists, chunk by chunk,
the ones most likely to need your eye, with the file and the key to change. All files are in
`godot/data/`. Change a number, save, and reload the game (the browser build needs a rebuild:
ask Claude). Newest chunk first.

## F1 · Towns truly separate (v1.76)
| What it does | File | Key | Now |
|---|---|---|---|
| Coin a newly founded town's own purse starts with | `towns.json` | `founding.start_purse` | 20 |
| Stone and coin a new town's site asks its founding town for | `towns.json` | `founding.stone`, `founding.coin` | 8, 50 |
| How much carriers bring to the site each rent day | `towns.json` | `founding.stone_per_day`, `founding.coin_per_day` | 4, 25 |
| Families with no job who move to the new town | `towns.json` | `founding.settlers` | 3 |
| Food the settlers bring (one family fed for one day each) | `towns.json` | `founding.food_family_days` | 18 |
| The goals of every town after the first (families, rewards) | `coin.json` | `goals_later` | 4 / 8 / 14 families; rewards 20 / 40 / 0 |
| How near a named place a well must be to take its name | `towns.json` | `name_within` | 40 m |
| Town names | `islands/capraia.json` | `sites.*.town_name` | Porto Vecchio, Cala del Ceppo |
