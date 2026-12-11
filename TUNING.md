# Borgo: numbers for Adam to tune

Every number in the game is a guess until you have played it. This sheet lists, chunk by chunk,
the ones most likely to need your eye, with the file and the key to change. All files are in
`godot/data/`. Change a number, save, and reload the game (the browser build needs a rebuild:
ask Claude). Newest chunk first.

## G8 · Town levels, development points and perks (v1.87)
| What it does | File | Key | Now |
|---|---|---|---|
| **What each town level asks for** (families; of them at house level 2 or more; at level 3; a landmark) | `towns.json` | `town_levels.levels` | Landing: start. Hamlet: 5 families, a shrine. Village: 12, 4 at level 2, a chapel. Parish: 25, 10 at level 2, 5 at level 3, a church. Borgo: 40, 15 at level 3, a dock |
| Development points a new level gives | `towns.json` | `town_levels.points_per_level` | 1 |
| Town levels on (false = the well's look goes by family count as before) | `towns.json` | `town_levels.on` | true |
| **The perks and what each does** | `towns.json` | `perks.list` | Stonemasons (building stone x0.75), Good nets (+1 family per fishing and shellfish house), Tended terraces (+1 per lemon grower and winemaker), Seasoned timber (1 wood less per home and per upgrade), Word abroad (arrival wait x0.8), Thrifty council (town running cost x0.75) |

## G7 · Houses cost materials; house levels 2 and 3 (v1.86)
| What it does | File | Key | Now |
|---|---|---|---|
| **Stone and wood a new home takes from the town's stock** | `play.json` | `home_cost.goods` | 1 stone, 2 wood |
| A town's first families build for nothing (so it can get a quarry and a woodcutter going) | `play.json` | `home_cost.free_families` | 6 |
| Families without work needed to carry materials at full speed; the slowest a site goes with none | `play.json` | `home_cost.carriers_wanted`, `no_carrier_speed` | 2; 35% |
| Homes cost nothing (the switch) | `play.json` | `home_cost.on` | true |
| Wood a woodcutter family adds to the stock a day (on top of the fuel it sells) | `trades.json` | `trades.woodcutter.makes` | 2 |
| **What each house level asks for** | `households.json` | `levels.1/2/3.needs` | 1: water, food, fuel, shrine. 2: water, food, a second kind of food, fuel, chapel. 3: level 2 plus a third kind of food, church, clothing, wine at the osteria |
| What moving up costs the town | `households.json` | `levels.2.upgrade`, `levels.3.upgrade` | 2 stone + 2 wood; 4 stone + 4 wood |
| Storeys a house gains per level, and the tallest a house may get | `play.json` | `levels_show.storey_per_level`, `max_floors` | 1; 5 |
| Width of the short top-bar items (stone, wood, the four needs: picture and number only) | `ui.json` | `icons.bar_short` | 92 px |

## F3 · Slimmer Build strip; plots kept free (v1.78)
| What it does | File | Key | Now |
|---|---|---|---|
| The Build groups and what is in each | `ui.json` | `build_groups` | Town and water; Food and market; Work and stores; Faith; Harbour |
| Size of a group's button | `ui.json` | `sizes.group_button`, `sizes.group_height` | 150 by 34 px |
| A second click this near a refused spot agrees to give up the approved plots in the way | `play.json` | `approve.take_again` | 3 m |
| Clear ground a placed thing keeps round it (a plot touching it is "in the way") | `households.json` | `services.clear` | as before |

## F2 · Time and coin (v1.77)
| What it does | File | Key | Now |
|---|---|---|---|
| **Seconds in a day at "slow"** (rent day, sun, clock, boats; "fast" is 4 times quicker) | `coin.json` | `rent.every_seconds` | 210 (was 30) |
| Hours the sun and the clock run through in the working day | `coin.json` | `day.dawn_hour`, `day.dusk_hour` | 07:00 to 18:12 |
| The part of the day that is working day; the rest is a quick night | `coin.json` | `day.night_from` | 0.88 (night lasts 25 s at slow) |
| The sun follows the game clock | `coin.json` | `day.sun_follows` | true |
| Plain wait between two families at "slow" | `play.json` | `arrivals.seconds` | 40 s (was 12) |
| How long a house takes to go up | `play.json` | `building.seconds` | 40 s (was 16) |
| Rent each family pays a day, by wealth band | `coin.json` | `rent.poor`, `getting_by`, `prosperous` | 0, 1, 2 (unchanged) |
| **What the town costs to run, per family a day** | `coin.json` | `upkeep.per_family` | 0.6 |
| Families past this number each cost extra | `coin.json` | `upkeep.crowd_from`, `upkeep.crowd_extra` | 12, 0.7 |
| What the tuning test holds the numbers to: days it must take to save for the dearest building once the third goal is reached | `coin.json` | `tuning.dear_building_days` | 5 |
| When boats leave, fish and come home (parts of the day) | `trades.json` | `boats.sail.out_from`, `out_to`, `back_from`, `back_to` | 0.10, 0.32, 0.62, 0.84 |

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
