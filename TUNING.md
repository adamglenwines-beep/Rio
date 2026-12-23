# Borgo: numbers for Adam to tune

Every number in the game is a guess until you have played it. This sheet lists, chunk by chunk,
the ones most likely to need your eye, with the file and the key to change. All files are in
`godot/data/`. Change a number, save, and reload the game (the browser build needs a rebuild:
ask Claude). Newest chunk first.

## Production graph and chain screen (v1.170)

All in `ui.json`.

| What it does | Key | Now |
|---|---|---|
| The most days of stock a badge counts ("20+ days") | `production.days_most` | 20 |
| Colour of the shortage band | `production.shortage` | #8f3a36 |
| Every line of the production screen (badges, cards, fix lines, Why) | `production.words` | see file |
| The chain screen's box and arrow colours | `chain.colours` | building, resource, store, line, bad, good |
| Every line of the chain screen | `chain.words` | see file |
| The time span the chain screen opens on (0 Day, 1 Week, 2 Month, 3 All; v1.172) | `chain.span` | 1 |
| The words of the "Also" line, per place a good can go (v1.172) | `chain.also` | see file |

## The ocean run's switches (from v1.131)

In **Test tools**, in the row of sea buttons (Shore, Waves, Sea: rolling). Each is one click back to the old water.

| Switch | What it turns off | Since |
|---|---|---|
| Sea: open-sea polish / open sea as v1.132 | wave sets (boats ride them too), three clean ripple layers, sun glitter, the far sea calmer and fading to haze (off = v1.132's open sea); flag `--nopolish` | v1.133 |
| Sea: painted floor / plain floor | the floor drawn from ground pictures along the bent line of sight, boats' shadows on it, caustics (off = v1.131's plain colours); flag `--nopaintedfloor` | v1.132 |
| Sea: depth colour / colour by distance | the water coloured by the sea floor's real depth, the sea grass and rock seen through it, the break line by depth (off = v1.130's colour by distance from land); flag `--nodepthsea` | v1.131 |

## W3 · Open sea (v1.133)
All in `godot/data/water.json` -> `rolling` -> `polish`.
- **Sets:** `set_amount` (0 = none; 0.35 = the long waves 35% higher, then 35% lower), `waves_per_set` (how long a
  group is, in waves), `set_from` (only waves at least this long rise and fall in sets).
- **Ripples:** `swell_tile` and `swell_amount` (the broad soft swell), `chop_amount` (the middle ripples),
  `glitter_ratio`, `glitter_turn_deg`, `glitter_amount` (the finest ripples). Keep `glitter_ratio` well away from 1
  to 3: two copies of one picture at close sizes make the tartan.
- **Sun glitter:** `sparkle` (brightness), `sparkle_power` (higher = smaller sparkles close by),
  `sparkle_far_power` (lower = a wider path far off), `sparkle_colour`.
- **Far sea:** `haze_from`, `haze_to` (metres from the camera), `haze_amount`, `haze_colour`, `haze_flatten`,
  `haze_glow`; `wave_far_from`, `wave_far_to` (where the surface stops moving).

## W2 · Painted sea floor (v1.132)
All in `godot/data/water.json` -> `floor`.
- **How much the floor shows its pattern:** `floor_contrast` (1 = the pictures as they are; 1.5 now).
- **Which pictures:** `floor_sand_tex`, `floor_rock_tex`, `floor_weed_tex` (file names in `godot/textures/`), and
  how many metres one copy covers: `sand_tile`, `rock_tile`, `weed_tile`. Pebbles give way to sand at `pebble_depth`.
- **Bending of light:** `refract_index` (1 = the floor straight under each spot; 1.33 is real water),
  `ripple_shift` (how much the ripples wobble the floor).
- **Boat shadows:** `shadow_amount` (0 none, 1 black), `shadow_soft` (softer per metre of depth).
- **Caustics:** `caustic_amount` (0 = none), `caustic_tile` (bigger = larger net), `caustic_speed`,
  `caustic_depth` (strongest between these two depths).

## W1 · Depth-driven sea (v1.131)
- **The shape of the sea floor:** `tools/island/<island>_source.json` -> `sea_floor` (shelf width and depth, how fast it
  drops, how deep it gets, rocky lumps). After a change run `python3 tools/island/make_island.py
  tools/island/capraia_source.json` (Capraia) or `make_island2.py` (Giannutri, Palmaria), then rebuild the browser
  version. Land does not change.
- **The colour:** `godot/data/water.json` -> `depth`. `absorb` (red, green, blue: higher = that colour is lost sooner;
  red highest gives turquoise over pale sand), `path`, `body_depth` (where the palette's shallow blue turns to its
  deep blue), `deep_rich` and `deep_rich_mix` (how far the deep colour is pushed to a rich blue).
- **What lies on the floor:** `floor_sand`, `floor_pebble`, `floor_weed`, `weed_amount`, `weed_size`, `weed_depth`,
  `floor_rock`, `rock_relief`, `rock_steep`.
- **Where waves break:** `break_ratio` (0.78: a wave breaks where it is higher than 0.78 times the depth) and
  `break_scale` (more = the white break line reaches out over deeper water).

## Every switch the depth run added (v1.95 to v1.130)

All are in **Test tools**. Since v1.130 they are gathered at the end of its list under two headings. "Off" means
as it was before that version, so you can turn one system off at a time when something looks wrong.

| Switch | What it turns off | Since |
|---|---|---|
| Carrying free | porters, mules and carts limiting every movement of goods (on = nothing waits) | v1.105 |
| Boat loading free | carriers loading and landing boats; beached boats; land routes (on = whole hold) | v1.107 |
| Docks matter | dockhouse cranes; stone and wood needing a dock at both ends | v1.126 |
| Boats free | towns owning their boats; the boatyard (on = no boat is ever short) | v1.116 |
| Boat routes | boat routes between towns | J4 |
| Routes from store houses, at a set frequency | store-to-store routes and the sailing frequency | v1.97 |
| Boats steer round land | sea lanes round the islands | v1.96 |
| Sea chart | uncharted islands; exploring boats | v1.128 |
| Building over water | buildings standing partly over shallow water | v1.129 |
| Upgrades automatic | approving house upgrades by hand (on = automatic, as before) | v1.113 |
| Needs after Manor Lords | the level 2 and 3 needs of v1.118 | v1.118 |
| House levels 4 and 5 | the two top house levels | v1.119 |
| Lime | lime plaster for level 2; bare stone at level 1 | v1.111 |
| Mills and works | the mill and the salting house | v1.114 |
| Olive press needed | the press for olive growers | v1.115 |
| Stone origins | stone remembering its quarry (and the looks and Portoro that follow from it) | v1.108 |
| Portoro for the fountain and church | the Borgo's and the grand church's Portoro | v1.127 |
| Piazza levelling | flat, levelled piazzas and their stone | v1.120 |
| Piazza size counts | piazza size in town levels | v1.121 |
| Production limits and reserves | limits and reserves set on the Production screen | v1.104 |
| Production records | the records behind the Production screen | v1.101 |
| Trade colours | house colours by trade | v1.123 |
| Local materials | stone colour and slate roofs by origin; bare stone look | v1.109 |
| Wealth shown on houses | plaster, shutters and tidiness by wealth | v1.112 |
| Pots by rule | pots round the piazza and its steps, clay colour | v1.124 |
| Natural terraces | wandering terrace walls | v1.122 |
| Other islands dressed | rocks, wall stones and vines on Giannutri and Palmaria | v1.125 |
| Cargo on deck | goods drawn on boats | v1.98 |
| Stall legs reach the ground | longer stall legs on slopes | v1.99 |
| Show boat courses | (a view) lines along every boat's course | v1.96 |
| Frame time shown | (a view) the frame time on screen | v1.100 |

## X5 · Interface tidy-up (v1.130)

| What it does | File | Key | Now |
|---|---|---|---|
| The groups, headings and order of the depth run's switches in Test tools | `ui.json` | `test_groups` | two groups, as the table above |

## X4 · Over the water (v1.129)

All in `godot/data/water_build.json`.

| What it does | Key | Now |
|---|---|---|
| The rule on or off | `on` | true |
| Which buildings may stand over the water | `kinds` | store house, boat house, tall boat house, osteria, trade post |
| Deepest water under a corner | `max_depth` | 3 m |
| How high its highest corner must be (one side on the shore) | `land_least` | 0.3 m |
| Lowest floor over the water | `floor_least` | 1.2 m |
| Stone per metre of footing (sea bed to floor) | `stone_per_m` | 3 |

## X3 · Sea chart (v1.128)

All in `godot/data/chart.json`.

| What it does | Key | Now |
|---|---|---|
| The rule on or off | `on` | true |
| Coin an exploring trip costs | `provisions` | 6 |
| Boats tried for exploring, in order | `boats` | gozzo, tartana, leudo |
| Metres of height between contour lines | `look.contour_m` | 3 |
| Width of the inked coast (metres of height) | `look.coast_m` | 0.9 |
| How strongly steep ground is hatched | `look.hatch` | 0.55 |
| Parchment, its darker patches, ink, contour colour (RGB 0 to 1) | `look.paper`, `paper_dark`, `ink`, `contour` | pale tan, darker tan, dark brown, mid brown |

The trip's speed is the boat's `reach` in `boats.json` (gozzo 300 m a day).

## X2 · Portoro (v1.127)

| What it does | File | Key | Now |
|---|---|---|---|
| Portoro a town must hold to become a Borgo (used up then) | `towns.json` | `town_levels.levels[4].portoro` | 3 |
| Pieces of the grand church's stone that must be Portoro | `stone.json` | `luxury.buildings.church` | 3 (of 18) |
| Which stone is the luxury one | `stone.json` | `luxury.origin` | portoro |
| The rule on or off | `stone.json` | `luxury.on` | true |
| One piece in how many is Portoro at its quarry spot (M1) | `stone.json` | `rare_every` | 4 |

## X1 · Docks matter (v1.126)

All in `godot/data/haul.json`, under `dockhouse`.

| What it does | Key | Now |
|---|---|---|
| Units a day the dockhouse's crane loads and lands without carriers, by level 0 (bare dock) to 5 | `crane` | 0, 4, 8, 12, 18, 24 |
| How many times as fast a boat loads there (route panel's comparison), by level | `speed` | 1, 1.25, 1.5, 2, 2.5, 3 |
| Goods that go by boat route only between two docks | `heavy` | stone, wood |
| The cost of each level (unchanged since B1) | `harbour.json` `dockhouse.levels` | 80 coin; then 80+6, 140+10, 220+16, 320+24 stone |

## V3 · Islands dressed (v1.125)

| What it does | File | Key | Now |
|---|---|---|---|
| Is an island dressed (cliff rocks, shore rocks, wall stones, vines) | `sea.json` | `islands[].decoration` | true for all three |
| Tries at placing a bed of cliff rock | `islands/giannutri.json`, `palmaria.json` | `crags.tries` | 10,000 / 6,500 |
| Tries at placing a rock at the water's edge; only below ground this high | same | `boulders.tries`, `above_height` | 2,000, 4 m / 1,300, 6 m |
| Own light on cliff rock away from Capraia (share of its colour) | `ground.json` | `rock.fill_other_islands` | 0.45 |

## V2 · Pots by rule (v1.124)

All in `godot/data/dressing.json`.

| What it does | Key | Now |
|---|---|---|
| Distance between spots tried round the rim | `piazza.spacing` | 1.9 m |
| How far in from the rim the pots stand | `piazza.inset` | 0.8 m |
| Kept clear either side of a lane's middle | `piazza.lane_clear` | 2.6 m |
| Kept clear of house walls | `piazza.wall_clear` | 1.5 m |
| Kept clear of stalls and buildings | `piazza.thing_clear` | 2.4 m |
| Most the ground may differ from the middle (unlevelled piazza) | `piazza.slope_most` | 0.45 m |
| Share of free spots that get a pot, by town level 1 to 6 | `piazza.share` | 0.3, 0.5, 0.65, 0.8, 0.9, 1.0 |
| Tall pieces beside a lane's mouth: piece, kind, from level | `piazza.gate` | bay tree 2, lemon tree 3, agave urn 2, flowering urns 5 |
| Other pieces: piece, kind, from level | `piazza.pieces` | 18 entries |
| Steps: from which level, every how many treads, how far in | `steps.from_level`, `every`, `inset` | 1, 2, 0.28 m |
| Bowls round the well: from level, how many, how far out | `well.from_level`, `count`, `r` | 4, 4, 3.15 m |
| Pots take the clay's colour; how much darker the weathered parts | `clay.on`, `clay.aged` | true, 0.22 |
| Chances of plants on houses by wealth (v1.45) | `plants.json` `wealth` | unchanged |

## V1 · Trade colours finished (v1.123)

| What it does | File | Key | Now |
|---|---|---|---|
| Each trade's shades | `trades.json` | `colours.<trade>.shades` | 5 each |
| How much each house is nudged from its shade | `trades.json` | `colours.vary` | hue 0.012; strength 0.85 to 1.08; brightness 0.9 to 1.04 |
| Distance within which neighbours of a trade must differ | `trades.json` | `colours.neighbour_m` | 14 m |
| Bare stone houses show the trade on their shutters | `trades.json` | `colours.bare_shutters` | true |
| Share of plain homes in a soft colour | `trades.json` | `colours.home.soft_share` | 0.15 |

## L3 · Natural terraces (v1.122)

| What it does | File | Key | Now |
|---|---|---|---|
| How far the walls' height wanders | `ground.json` | `terraces_natural.wobble` | 1.1 m |
| Slope at which walls are lowest / full height; lowest share | `ground.json` | `terraces_natural.gentle`, `steep`, `low_wall` | 0.12; 0.45; 0.7 |
| Extra lowering from place to place | `ground.json` | `terraces_natural.vary` | 0.2 |
| Where runs end, and how quickly they taper | `ground.json` | `terraces_natural.edge`, `taper` | 0.35; 0.25 |
| A flight of steps about every | `ground.json` | `terraces_natural.steps_every` | 70 m of wall |
| Least terrace strength and wall height for steps; for vines | `ground.json` | `steps_tw`, `steps_height`, `vines_tw` | 0.5; 0.45; 0.4 |

## L2 · Piazza size (v1.121)

| What it does | File | Key | Now |
|---|---|---|---|
| Radius of the first piazza | `towns.json` | `piazza_radius` | 9.5 m (284 m²) |
| Sizes it can be enlarged to, and each step's cost | `towns.json` | `piazza.sizes` | 11.5, 13.5, 15.5 m; 6/20, 10/40, 16/80 stone/coin |
| Piazza area each town level asks | `towns.json` | `town_levels.levels[n].piazza` | Village 150, Parish 350, Borgo 700, Città 700 |
| Share of the edge that must be built on | `towns.json` | `piazza.front_share` | 0.35 |
| How far beyond the rim a building still fronts it; slices of edge | `towns.json` | `piazza.front_within`, `sectors` | 12 m; 20 |
| Whether piazza size counts at all | `towns.json` | `piazza.counts` | true |

## L1 · Piazza levelling (v1.120)

| What it does | File | Key | Now |
|---|---|---|---|
| Stone per metre of average fill or cut; ground free under; most stone | `levelling.json` | `stone_per_metre`, `free_under`, `stone_most` | 10; 0.15 m; 40 |
| How far past the paved rim the ground is flat | `levelling.json` | `margin` | 1.0 m |
| One press of Raise or Lower | `levelling.json` | `nudge` | 0.5 m |
| Drop that gets a wall; drop that gets steps | `levelling.json` | `wall_from`, `steps_from` | 0.35 m; 1.0 m |
| Step rise, tread and width | `levelling.json` | `step_rise`, `step_tread`, `step_width` | 0.18, 0.32, 2.4 m |

## H1 · House levels 4 and 5 (v1.119)

| What it does | File | Key | Now |
|---|---|---|---|
| Needs and upgrade cost of levels 4 and 5 | `households.json` | `levels.4`, `levels.5` | see file |
| Top house level allowed | `households.json` | `levels_most` | 99 (no cap) |
| A house has level + 1 storeys; most storeys | `play.json` | `levels_show.level_is_storeys`, `max_floors` | true; 6 |
| Foods that count as a delicacy | `households.json` | `needs.delicacy.goods` | shellfish, salted fish |
| Town level at which the well counts as a piazza fountain; its reach | `households.json` | `needs.piazza.town_level`, `reach` | 3; 200 |
| Price of luxuries; families one serves; stall cost | `trade_post.json`, `trades.json`, `coin.json` | `goods.luxuries.buy`, `goods.luxuries.serves`, `costs.luxury_stall` | 4; 4; 40 |
| House level drawn rich whatever its needs | `households.json` | `shows.grand_from` | 5 |
| What the top town levels ask | `towns.json` | `town_levels.levels[4]`, `[5]` | Borgo: +5 at level 4; Città: 60 families, 20 at level 4, 5 at level 5, a trade post |
| Fibre a gatherer makes; families one fibre clothes | `trades.json` | `trades.fibre_gatherer.yield`, `goods.fibre.serves` | 5 (was 3); 20 (was 8) |

## S5 · Needs rebalanced (v1.118)

| What it does | File | Key | Now |
|---|---|---|---|
| What each level asks for | `households.json` | `levels.2.needs`, `levels.3.needs` | see file |
| The needs as they were (the switch's "off") | `households.json` | `levels_before` | v1.117's |
| Cost of a home moving up to level 3 | `households.json` | `levels.3.upgrade` | 4 stone, 4 wood, 2 tiles |
| Families one fibre clothes for a day | `trades.json` | `goods.fibre.serves` | 8 |
| How far a home may be from a cloth stall | `households.json` | `needs.cloth.reach` | 220 |
| Roof tiles a potter family adds a day | `trades.json` | `trades.potter.also.each` | 2 (was 1) |
| Roof tiles the trading ship leaves in town | `trade_post.json` | `keep.tiles` | 12 |
| Cost of a cloth stall | `coin.json` | `costs.cloth_stall` | 10 |

## S4 · Salted fish (v1.117)

| What it does | File | Key | Now |
|---|---|---|---|
| Salt and fish a salting house takes a day; salted fish it makes | `works.json` | `works.salting_house.takes`, `takes_spare`, `makes` | 2 salt, fish for 6 → 6 |
| Salted fish in the town at which it stops | `works.json` | `works.salting_house.keep_most` | 40 |
| Part of the stock put on the stall each day | `trades.json` | `goods.salted_fish.stall_share` | 0.5 |
| Price of salt; what the ship pays for salted fish | `trade_post.json` | `goods.salt.buy`, `goods.salted_fish.sell` | 1; 1 |
| Cost and upkeep of the salting house and its stall | `coin.json` | `salting_house`, `salted_fish_stall` | 30 and 1 each |

## S3 · Boatyard (v1.116)

| What it does | File | Key | Now |
|---|---|---|---|
| Boats the first town starts with | `boatyard.json` | `start` | 3 gozzi |
| Boats a newly founded town has | `boatyard.json` | `found_with` | 2 gozzi |
| Cost and days of work for each boat | `boatyard.json` | `build.gozzo`, `tartana`, `leudo` | 2 wood 3 coin 2 days; 6, 10, 4; 10, 20, 6 |
| Orders that may wait at once | `boatyard.json` | `queue_most` | 4 |
| Boats must be built at all | `boatyard.json` | `on` | true |
| Cost and upkeep of a boatyard | `coin.json` | `boatyard` | 20; 1 |
| Size and colours of the placeholder box and ramp | `boatyard.json` | `box` | 7 x 4 x 9 m, near black |
| What the ship pays for stone | `trade_post.json` | `goods.stone.sell` | 0.5 (was 1) |
| Test game: days it may run; days it may wait on one step | `fresh_start.json` | `days_most`, `stuck_days` | 200; 50 |
| Test game: plain homes kept back per boatyard | `fresh_start.json` | `reflex.boatwright_homes` | 2 (default in code) |

## S2 · Olive oil (v1.115)

| What it does | File | Key | Now |
|---|---|---|---|
| Families one olive grower supplies (near, and at the edge of reach) | `trades.json` | `trades.olive_grower.feeds`, `least` | 6; 3 |
| How near the terraces a grower must live; full yield within | `trades.json` | `near_within`, `full_within` | 70 m; 20 m |
| Grower families one press serves | `trades.json` | `trades.olive_grower.press.each` | 3 |
| Press needed at all | `trades.json` | `press_on` | true |
| What the ship pays for oil | `trade_post.json` | `goods.oil.sell` | 1.5 |
| Cost of the press and the oil stall | `coin.json` | `olive_press`, `oil_stall` | 40; 30 |
| Where the olive terraces are, and their size | `islands/capraia.json` | `resources` (kind `olives`) | (56, -38), radius 10 |
| Stand-in olive trees: size, spacing, colour | `trades.json` | `olive_trees` | 1.5 x lemon blobs, grey-green |

## S1 · Bread (v1.114)

| What it does | File | Key | Now |
|---|---|---|---|
| Grain a mill grinds a day, and flour it gives | `works.json` | `works.mill.takes`, `makes` | 2 grain → 2 flour |
| Flour in the town at which mills stop | `works.json` | `works.mill.keep_most` | 6 |
| Families one baker feeds; flour used a day | `trades.json` | `trades.baker.feeds`, `uses.each` | 8; 1 |
| Price of grain and of flour from the ship | `trade_post.json` | `goods.grain.buy`, `goods.flour.buy` | 1; 2 |
| What the ship pays for unsold bread | `trade_post.json` | `goods.bread.sell` | 0.5 |
| Cost and upkeep of the mill and the bread stall | `coin.json` | `mill`, `bread_stall` | 30 and 1 each |
| Mills on or off | `works.json` | `on` | true |

## M6 · Upgrades by hand (v1.113)

| What it does | File | Key | Now |
|---|---|---|---|
| Houses move up by themselves | `upgrades.json` | `automatic` | false |
| The marker over a ready house: words, colour, height above the roof, size | `upgrades.json` | `mark` | "▲ upgrade", gold, 2.5 m, 0.012 |

## M5 · Wealth on houses (v1.112)

| What it does | File | Key | Now |
|---|---|---|---|
| The look on at start | `households.json` | `shows.wealth_on` | true |
| Where each band starts (share of needs met) | `households.json` | `bands` | poor 0, getting by 0.3, prosperous 0.8 |
| Which kit look each band gets | `households.json` | `shows.look` | poor, middle, rich |
| Plaster wear by look (lowest, highest) | `kit.json` | `rules.house.wear` | poor 0.6–0.9, middle 0.25–0.5, rich 0.08–0.22 |
| Shutter and door paint by look | `kit.json` | `rules.paint` | fade, wear, trim dirt per look |
| Wall stains | `kit.json` | `rules.stains` | see file |

## M4 · Lime and bare stone (v1.111)

| What it does | File | Key | Now |
|---|---|---|---|
| Whole system on at start | `lime.json` | `on` | true |
| What one kiln burns and makes a day | `lime.json` | `kiln` | 1 stone + 1 wood → 3 lime |
| Lime at which kilns stop (without a town limit) | `lime.json` | `keep_most` | 6 |
| Lime a home needs to move up | `lime.json` | `upgrade` | level 2: 1 |
| Houses up to this level are bare stone | `lime.json` | `bare_up_to` | 1 |
| How light the bare stone is drawn | `lime.json` | `bare_shade` | 1.25 |
| Kiln cost and upkeep | `coin.json` | `costs.lime_kiln`, `upkeep.lime_kiln` | 25, 1 |
| Trading ship prices for lime | `trade_post.json` | `goods.lime` | buy 3, sell 1 |

## M3 · Clay and pottery (v1.110)

| What it does | File | Key | Now |
|---|---|---|---|
| Clay a digger family digs a day | `trades.json` | `trades.clay_digger.yield` | 3 |
| How near a clay bank the digger's house must be | `trades.json` | `trades.clay_digger.near_within` | 60 m |
| Families one potter family supplies | `trades.json` | `trades.potter.feeds` | 10 |
| Clay a potter family uses a day | `trades.json` | `trades.potter.uses.each` | 1 |
| Roof tiles a working potter family adds a day | `trades.json` | `trades.potter.also.each` | 1 |
| Which level needs pottery | `households.json` | `levels.3.needs` | level 3 |
| How far a family walks to the pottery stall | `households.json` | `needs.pottery.reach` | 220 |
| Stall cost and upkeep | `coin.json` | `costs.pottery_stall`, `upkeep.pottery_stall` | 30, 1 |
| Trading ship prices | `trade_post.json` | `goods.pottery.sell`, `goods.tiles.sell`, `goods.clay.buy` | 1.25, 1, 2 |
| Carrying weight of clay and tiles | `carrying.json` | `weights` | 1.5 each |
| Each clay bank's place, size and colour | `data/islands/*.json` | resource of kind `clay` | red, pale, grey |

## M2 · Local materials (v1.109)

| What it does | File | Key | Now |
|---|---|---|---|
| Looks on at start | `stone.json` | `looks.on` | true |
| How fully a house's dressed stone takes the stone's colour | `stone.json` | `looks.trim_mix` | 0.85 |
| The same for the rubble base under a house | `stone.json` | `looks.base_mix` | 0.75 |
| The same for placed buildings' stone parts | `stone.json` | `looks.building_mix` | 0.7 |
| How far painted plaster leans to the stone's colour | `stone.json` | `looks.wall_mix` | 0.14 |
| Slate a town must hold for a new roof to be slate | `stone.json` | `looks.slate_least` | 1 |
| Slate roof colours and slab size | `stone.json` | `looks.slate_roof` | three greys, 0.5 x 0.34 m |
| Which model parts count as stone, and as roof | `stone.json` | `looks.slots`, `looks.roof_slots` | 7 stone parts, BldCoppo |
| Each stone's colour | `stone.json` | `kinds.*.colour` | see file |

## M1 · Stone origins (v1.108)

| What it does | File | Key | Now |
|---|---|---|---|
| Whole system on at start | `stone.json` | `on` | true |
| The kinds: name, description, colour, rare, roof | `stone.json` | `kinds` | capraia, giannutri, palmaria, portoro, slate, plain |
| Each island's ordinary stone | `stone.json` | `islands` | its own |
| How near a special stone spot a quarry house must be | `stone.json` | `origin_reach` | 30 m |
| At a rare spot, one piece in this many is the rare kind | `stone.json` | `rare_every` | 4 |
| Which stone spots are special | `data/islands/*.json` | a resource's `origin` | Palmaria "Portoro quarry" = portoro; Giannutri "Slate quarry" = slate |

## C3 · Land and sea (v1.107)

| What it does | File | Key | Now |
|---|---|---|---|
| Whole system on at start (off = "Boat loading free") | `haul.json` | `on` | true |
| The haul that loading at a dock counts as | `haul.json` | `dock_effort` | 60 |
| The haul that loading a beached boat counts as (porters only) | `haul.json` | `beach_effort` | 160 |
| Most units a beached boat loads or lands a day | `haul.json` | `beach_most` | 4 |
| How many times a metre of open ground counts (no lane) | `haul.json` | `rough` | 2.5 |
| Effort a loaded carrier walks in an hour | `haul.json` | `walk_per_hour` | 1200 |
| Metres a boat sails in an hour | `haul.json` | `sea_per_hour` | 6000 |
| Weight a mule / a porter takes a trip (stone weighs 2) | `haul.json` | `mule_pack`, `porter_pack` | 4, 1 |
| Loading time at a dock / on a beach, each end | `haul.json` | `load_hours_dock`, `load_hours_beach` | 0.5 h, 1 h |
| Grid of the overland search, and how far it looks | `haul.json` | `cell`, `land_reach` | 25 m, 5000 m |
| A land route's daily load when carrying is free | `haul.json` | `land_free_most` | 20 |

## C2 · Carts and ramps (v1.106)

| What it does | File | Key | Now |
|---|---|---|---|
| Work a cart does a day | `carrying.json` | `cart_work` | 120 |
| Carts per shed | `carrying.json` | `carts_per_shed` | 1 |
| Steepest lane a cart takes (metres up per metre along) | `carrying.json` | `cart_grade` | 0.2 |
| How much of a long haul's extra cost a cart feels | `carrying.json` | `cart_slope_share` | 0.25 |
| Metres of lane over which a cart's slope is taken | `households.json` | `effort.cart_span` | 4 |
| Price and upkeep of a cart shed | `coin.json` | `cart_shed` (twice) | 90, 1 a day |

## C1 · Porters and mules (v1.105)

| What it does | File | Key | Now |
|---|---|---|---|
| Whole system on at start (off = "Carrying free") | `carrying.json` | `on` | true |
| Work a making family does for its own goods | `carrying.json` | `own_work` | 8 |
| Work a porter family does a day | `carrying.json` | `porter_work` | 10 |
| Work a mule does a day | `carrying.json` | `mule_work` | 40 |
| Mules per stable | `carrying.json` | `mules_per_stable` | 3 |
| Walking effort that counts as a short haul | `carrying.json` | `easy_effort` | 80 |
| How much of a long haul's extra cost a mule feels | `carrying.json` | `mule_slope_share` | 0.4 |
| Weight of one unit of each good | `carrying.json` | `weights` | food 0.5, fibre 1, wood 1.5, stone 2 |
| Days of making that may wait at a maker's | `carrying.json` | `queue_days` | 3 |
| Work a house going up wants a day | `carrying.json` | `site_work` | 2 |
| Least stone a founding site gets a day | `carrying.json` | `site_least` | 2 |
| Price and upkeep of a mule stable | `coin.json` | `mule_stable` (twice) | 70, 1 a day |
| When the scripted player builds a stable | `fresh_start.json` | `reflex.carry` | after 3 days waiting, 2 at most |

## P4 · Limits and reserves (v1.104)

| What it does | File | Key | Now |
|---|---|---|---|
| Whole system on or off at start | `limits.json` | `on` | true |
| Goods that can have a limit | `limits.json` | `limit_goods` | stone, wood, fibre |
| The first limit when + is pressed from "no limit" | `limits.json` | `first` | 40 |
| Step of the limit buttons | `limits.json` | `step` | 10 |
| Lowest and highest limit | `limits.json` | `least`, `most` | 10, 500 |
| Step and top of the reserve buttons | `limits.json` | `reserve_step`, `reserve_most` | 5, 200 |
| Words shown when a maker is at its limit | `records.json` | `idle.store_full` | "at its limit" |
| The fresh-start game's own limit and reserve | `fresh_start.json` | plan steps `limit` | stone 60, fibre reserve 10 |

## P3 · Who and why (v1.103)

| What it does | File | Key | Now |
|---|---|---|---|
| Width of the who-and-why column | `ui.json` | `production.who_width` | 330 |
| Width of the whole screen | `ui.json` | `production.width` | 1300 |
| For how many days the lists are kept (only the last day is shown) | `records.json` | `why_days` | 8 |
| The short words for each reason | `records.json` | `idle` | text |

## P2 · Production graph (v1.102)

| What it does | File | Key | Now |
|---|---|---|---|
| The time spans offered, in days | `records.json` | `spans` | 1, 7, 30, 400 |
| Size of the screen (the game is laid out at 1600 x 900) | `ui.json` | `production.width`, `height` | 1080 x 590 |
| Height of the main graph and the small one | `ui.json` | `production.chart_height`, `second_height` | 230, 110 |
| Colour of the made line and the used line | `ui.json` | `production.made`, `used` | blue #338ced, orange #e76624 |
| Which good each top-bar item opens | `ui.json` | `production.bar_goods` | Food opens fish |

## P1 · Town books (v1.101)

| What it does | File | Key | Now |
|---|---|---|---|
| How many days back a town remembers | `records.json` | `keep_days` | 400 |
| For how many of the latest days the idle lists are kept | `records.json` | `why_days` | 8 |
| The words for each way a good moves | `records.json` | `reasons.*.words` | text |
| The short words for each idle reason | `records.json` | `idle` | text |

## K6 · Frame time (v1.100)

| What it does | File | Key | Now |
|---|---|---|---|
| Which buildings a player may place (trade post and outpost were missing) | `play.json` | `services` | list |
| Where extra terraces are cut on Capraia: x, z, radius in metres (needs the island file rebuilt: ask Claude) | `tools/island/capraia_source.json` | `terraces.add` | [[44, 46, 15]] |

No new game numbers in this chunk.

## K5 · Stand-ins replaced (v1.99)

| What it does | File | Key | Now |
|---|---|---|---|
| How far the camp may move from the click to find flatter ground | `households.json` | `services.outpost.sit.search` | 16 m |
| How much fall it gives up per metre moved (higher = stays nearer the click) | `households.json` | `services.outpost.sit.near_weight` | 0.02 |
| The most the camp's floor may stand above the lowest ground under it (its base is 1.6 m deep) | `households.json` | `services.outpost.sit.most_drop` | 1.5 m |
| The steepest ground a camp may be placed on (fall across its floor) | `households.json` | `services.outpost.drop` | 6 m |
| Size and place of the stone or log stack on the camp | `households.json` | `services.outpost.props` | see file |
| Stall legs: thickness and colour of the added legs | `households.json` | `services.stall_legs.thick`, `.colour` | 0.055 m, dark brown |

## K4 · Cargo on deck (v1.98)

| What it does | File | Key | Now |
|---|---|---|---|
| Which model stands for a good, and how big | `cargo.json` | `goods.<good>.prop`, `.scale` | see file |
| Colour of the stone blocks | `cargo.json` | `goods.stone.colours.Stone` | 0.5, 0.47, 0.43 |
| The load that fills every deck place of a boat | `cargo.json` | `boats.<model>.hold` | 8 / 20 / 40 |
| Where pieces stand on each deck (x, height, z, turn) | `cargo.json` | `boats.<model>.places` | see file |

## K3 · One boat panel (v1.97)

| What it does | File | Key | Now |
|---|---|---|---|
| The longest gap between a route's sailings | `routes.json` | `every_most` | 7 days |
| Store-to-store routes and set frequencies on at the start | `routes.json` | `store_routes` | true |
| What a route boat costs a day when it sails as often as it can (less often = this × trip days ÷ gap, rounded up, at least 1) | `routes.json` | `boats.<boat>.upkeep` | see file |

## K2 · Sea lanes (v1.96)

| What it does | File | Key | Now |
|---|---|---|---|
| Size of the squares the sea is cut into (smaller = closer to shore, slower to work out) | `sea_lanes.json` | `cell` | 5 m |
| How deep the water must be to sail, and how much room each side | `sea_lanes.json` | `depth`, `keep` | 0.7 m · 4 m |
| How far from a dock's end the nearest sailable water is looked for | `sea_lanes.json` | `snap` | 60 m |
| Boats steer round land at all | `sea_lanes.json` | `on` | true |

Knock-on: an outpost boat's reach and a founding boat's days are now counted along the course. The quarry camp on
Palmaria is 357 m from Porto Vecchio's dock either way; Cala dello Spalmatoio is 678 m by sea (510 m straight), so
the leudo (450 m a day) takes two days, as before.

## K1 · The fresh-start game (v1.95)

These were retuned so a new town can pay its way from nothing. The fresh-start game
(`tools/run/fresh_start.sh`, three to ten minutes) shows what a change does: it prints the coin curve. Since C1 (23 Dec 2026) it plays
the way Adam plays: every plot is drawn with the Plots tool by real clicks. `tools/run/fresh_start.sh --old` plays the old way.

| What it does | File | Key | Now (was) |
|---|---|---|---|
| Coin a day each placed building costs | `coin.json` | `upkeep.<kind>` | well, shrine, stalls, wood store, dock 1 (stalls and dock were 2) · store house 2 (3) · osteria 2 (3) · chapel 3 (4) · rustic church 4 (6) · church 6 (9) · trade post 2 (3) · dockhouse 2 (3) |
| What the town itself costs a day per family | `coin.json` | `upkeep.per_family` | 0.3 (0.6) |
| From how many families a town costs more per family, and how much | `coin.json` | `upkeep.crowd_from`, `crowd_extra` | 20 families, 0.5 (12, 0.7) |
| What the trading ship pays for one unit | `trade_post.json` | `goods.<good>.sell` | fish 0.5 · shellfish 0.75 · lemons 0.5 · wine 0.75 · clothing 1.5 · stone 1 · wood 0.5 (were 2, 3, 3, 5, 6, 2, 1) |
| What a town pays the ship for stone | `trade_post.json` | `goods.stone.buy` | 4 (5) |
| The town is worked out again every rent day | `play.json` | `day_turn` | true |
| What the scripted player does, in order | `fresh_start.json` | `plan` | 92 steps |
| How long the shapes are that the scripted player draws along a lane | `fresh_start.json` | `drawn.along_each`, `along_some`, `along_most`, `along_least` | 7 m for each house wanted, 14 to 34 m; none under 9 m |
| How deep those shapes are | `fresh_start.json` | `drawn.deep` | 13 m (10 or 8 inside a sharp bend) |
| How many free places he draws for | `fresh_start.json` | plan steps `free`; `drawn.more` | 6 to 8 a step; 5 more when a town has under 2 |
| How long the scripted player plays on for something not reached yet, and what he then sells no more of | `fresh_start.json` | `coin.days_more`, `coin.ship_less` | 10 days at most; stone and roof tiles |
| When the scripted game says the Plots tool is broken | `fresh_start.json` | `drawn.empty_most`, `shared_most` | 3 shapes in a row without a house; two houses sharing over 0.5 m2 |
| When the scripted player gives a house a trade on its own | `fresh_start.json` | `reflex` | 3 families short of a need |
| What counts as coin piling up in that game | `fresh_start.json` | `coin` | over 300 coin on more than 6 days, or the dearest building saved for in under 8 days late on |

Not changed: rent (0, 1, 2 coin by band), prices of buildings, the starting purse (70), goal rewards.

## J5 · Outposts (v1.94)

| What it does | File | Key | Now |
|---|---|---|---|
| Which resources give a camp, and what a worker family brings home a day | `outposts.json` | `kinds.<resource>.per_worker` | stone 2 · wood 2 |
| How far from the resource's edge a camp may stand | `outposts.json` | `kinds.<resource>.within` | 30 m |
| What each boat ferries (families), brings home (units), how far it serves, coin a day | `outposts.json` | `boats.<type>.crew`, `.hold`, `.reach`, `.upkeep` | gozzo 2 / 6 / 300 m / 1 · tartana 4 / 12 / 600 m / 2 · leudo 6 / 24 / 600 m / 4 |
| What a new camp starts with | `outposts.json` | `start` | tartana, 2 families |
| When in the day the boat crosses | `outposts.json` | `sail.out`, `sail.home` | out 0.08 to 0.3 · home 0.68 to 0.92 |
| Price of a camp | `coin.json` | `costs.outpost` | 40 coin |

## J6 · Off-map trade post (v1.93)

| What it does | File | Key | Now |
|---|---|---|---|
| Days between the trading ship's calls; units it carries each way | `trade_post.json` | `ship.every_days`, `ship.hold` | 2 days · 40 |
| What the ship pays for each good | `trade_post.json` | `prices.<good>.sell` | fish 2 · shellfish 3 · lemons 3 · wine 5 · clothing 6 · stone 2 · wood 1 |
| What the town pays to import | `trade_post.json` | `prices.<good>.buy` | stone 5 · wood 3 · fibre 2 |
| Stock of a stored good the town keeps back from export | `trade_post.json` | `keep` | stone 6 · wood 6 |
| One press of "more" on an import; the most a call | `trade_post.json` | `import_step`, `import_most` | 5 · 30 |
| Most unsold goods the post holds waiting for the ship | `trade_post.json` | `waiting_most` | 40 |
| When in the day the ship comes in and leaves | `trade_post.json` | `ship.sail` | in 0.15 to 0.4, out 0.6 to 0.85 |
| Price, stone and upkeep of the building | `coin.json` | `costs.trade_post`, `stone_costs`, `upkeep` | 120 coin · 6 stone · 3 a day |
| How near a dock it must stand | `households.json` | `services.trade_post.near_kind.within` | 45 m |

## J4 · Your own boat routes (v1.92)

| What it does | File | Key | Now |
|---|---|---|---|
| What a route's boat carries a trip, how often it sails, coin a day | `routes.json` | `boats.<type>.hold`, `.days`, `.upkeep` | gozzo 8, daily, 1 · tartana 20, daily, 2 · leudo 40, every 2 days, 4 |
| What a route may carry | `routes.json` | `goods` | the market goods, stone, wood, coin |
| How much of a stored good the sending town keeps back | `routes.json` | `keep` | see file |
| Most routes from one town | `routes.json` | `most_routes` | 4 |
| How far out to sea the boat goes before it crosses | `routes.json` | `sail.stand_off` | 45 m |

The holds here match `boats.json` (founding by boat) but are kept apart: change both if a boat's size changes.

## J3 · Founding by boat (v1.91)

| What it does | File | Key | Now |
|---|---|---|---|
| What each boat carries: units of cargo, settler families on top, metres sailed in one rent day | `boats.json` | `boats.<type>.hold`, `.seats`, `.reach` | gozzo 8 / 1 / 300 · tartana 20 / 3 / 450 · leudo 40 / 5 / 450 |
| How much of a good one unit of hold carries | `boats.json` | `cargo.<good>.per_unit` | stone 1 · wood 1 · coin 5 · food 3 family-days |
| What a family-day of food costs the sending town | `boats.json` | `cargo.food.price` | 1 coin |
| How much one press of + or − changes | `boats.json` | `step` | stone 2 · wood 2 · coin 10 · food 6 |
| What the dock's panel starts with | `boats.json` | `default` | tartana, 8 stone, 50 coin, 6 food, 2 families |
| How far off the shore the boat stops | `boats.json` | `landing.off_shore` | 8 m |
| What a new town's site wants (unchanged) | `towns.json` | `founding.stone`, `.coin` | 8 stone, 50 coin |

## J2 · Giannutri and Palmaria (v1.90)

| What it does | File | Key | Now |
|---|---|---|---|
| Each island's springs, fishing grounds, woods, stone and crops | `islands/giannutri.json`, `islands/palmaria.json` | `resources`, `springs` | Giannutri: fish, shellfish, vines, lemons, a little wood · Palmaria: stone, fish, wood |
| The scripted first town on each island: where the well goes, the lane, families, trades | `play.json` | `test_islands.giannutri`, `.palmaria` | 8 families · 16 families |
| The outline and heights each island is made from (run `tools/island/make_island.py` again after a change) | `tools/island/giannutri_source.json`, `palmaria_source.json` | whole file | Giannutri from its real crescent · Palmaria a stand-in |

## J1 · Several islands in one sea (v1.89)

| What it does | File | Key | Now |
|---|---|---|---|
| Several islands on (false, or the flag `--oneisland`, gives Capraia alone as before) | `sea.json` | `on` | true |
| Where each island's square of ground sits in the sea, metres east and south of Capraia | `sea.json` | `islands[].at` | Giannutri 520, 170 · Palmaria 480, -230 |
| Cliff rocks, fallen rocks and terrace walls with vines built on an island | `sea.json` | `islands[].decoration` | Capraia only |
| Within how many metres of an island it is drawn in full detail; beyond that plus `margin` it is one coarse piece | `sea.json` | `far.near_within`, `far.margin` | 150 m, 30 m |
| Spacing of the coarse piece's points | `sea.json` | `far.cell` | 4 m |
| How far the camera can pull back | `sea.json` | `camera_far` | 1300 m |
| The view of the whole sea | `sea.json` | `overview` | from 900 m up |
| Key for the whole sea; the small map and its size | `sea.json` | `jump.overview_key`, `jump.map_on`, `jump.map_px` | M · on · 150 px |

## G9 · Tidy-up of Part 2 (v1.88)

| What it does | File | Key | Now |
|---|---|---|---|
| Market stalls stand on the paving with no pad under them (true gives the pads back) | `households.json` | `services.stall_pads` | false |
| What the pad under a shrine or wood store is drawn in | `households.json` | `services.pad_material` | stone |
| Crops inside whose marked area no vine rows are laid | `ground.json` | `vines.skip_in` | lemons |
| Which picture each build card and house job shows | `ui.json` | `icons.cards`, `icons.jobs` | every stall, the osteria, the churches and the five new jobs have their own |
| Width of the top-bar items with a name (coin, families) | `ui.json` | `icons.bar_item` | 112 px |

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

## G6 · Approval (v1.85)

All in `godot/data/approval.json`. Each town has its own score, 0 to 100.

| What it does | Key | Now |
|---|---|---|
| Where a town starts | `base` | 50 |
| **Points from needs met** (all met gives +30, none met -30) | `needs_weight`, `needs_middle` | 60; 0.5 |
| Points for each extra kind of food that reaches a quarter of the families | `variety_each`, `variety_most`, `variety_share` | 5 each, up to 2 extra kinds; 0.25 |
| Points for the best faith building: none, shrine, chapel, church | `faith` | -4, 0, 3, 6 |
| Points when wine is served at the osteria | `osteria` | 4 |
| Points lost for each family waiting for a plot | `waiting_each`, `waiting_most` | 2 each, 10 at most |
| Points lost when the purse is empty and upkeep is more than rent | `broke` | 5 |
| **Under this approval nobody new comes** | `stop_below` | 35 |
| **How fast families come**, as a multiple of the plain pace, at 35% and at 100% | `rate_low`, `rate_high` | 0.25 and 2.0 (160 s down to 20 s between families) |
| **Families leave** a town held very low (set `leaving` to false to switch it off) | `leaving`, `leave_below`, `leave_after_days`, `leave_each` | on; under 25% for 2 rent days running, 1 family a day |
| Under this the top bar shows approval in red | `low` | 35 |

## G5 · Church ladder (v1.84)

| What it does | File | Key | Now |
|---|---|---|---|
| **Which building meets faith at each house level** | `households.json` | `needs.faith.from`, `needs.chapel.from`, `needs.church.from` | level 1: shrine, chapel or church; level 2: chapel or church; level 3: a church only |
| The need each level asks for | `households.json` | `levels.1.needs`, `levels.2.needs`, `levels.3.needs` | faith; chapel; church |
| How far a family walks to church | `households.json` | `needs.church.reach` | 400 effort (metres plus 8 for each metre climbed); was 300 until v1.177 (Adam) |
| How far a family walks to a chapel | `households.json` | `needs.chapel.reach` | 300 effort; was 260 until v1.177 (Adam). The shrine (`needs.faith.reach`) stays 180 |
| Price of the two churches | `coin.json` | `costs.church_rustic`, `costs.church` | see the file; unchanged from v1.79 |

## G4 · Clothing, a placeholder chain (v1.83)
Every name here is a **placeholder** for you to swap (linen, wool, anything): `trades.json` `placeholders` lists every
key to rename and where.
| What it does | File | Key | Now |
|---|---|---|---|
| Fibre a gatherer family adds to the town's stock a day | `trades.json` | `trades.fibre_gatherer.yield` | 3 |
| How near the fibre field the gatherer's house must be | `trades.json` | `trades.fibre_gatherer.near_within` | 60 m |
| **Families one workshop clothes a day**, and the fibre it uses for it | `trades.json` | `trades.clothing_workshop.feeds`, `uses.each` | 5; 1 fibre a day |
| Price and upkeep of the clothing stall | `coin.json` | `costs.clothing_stall`, `upkeep.clothing_stall` | 30 coin; 2 a day |
| Where the fibre field is on Capraia | `islands/capraia.json` | resource of kind `fibre` | one, on the east shore north of the port |

## G3 · Wine and the osteria (v1.82)
| What it does | File | Key | Now |
|---|---|---|---|
| **Families one winemaker supplies with wine a day**, beside the vines and at the far end of its reach | `trades.json` | `trades.winemaker.feeds`, `least` | 8; 4 |
| How near the vine terraces the house must be; within this it gets the full yield | `trades.json` | `trades.winemaker.near_within`, `full_within` | 70 m; 20 m |
| Price and upkeep of the osteria | `coin.json` | `costs.osteria`, `stone_costs.osteria`, `upkeep.osteria` | 90 coin + 4 stone; 3 a day |
| How far from the well the osteria may stand (it fronts the piazza, just outside the paving) | `towns.json` | `fronting.from`, `fronting.to` | 12.5 to 19 m |
| How far a family walks to the osteria | `households.json` | `needs.osteria.reach` | 260 (walking effort) |
| Where the cellar door stands on a winemaker's house front | `trades.json` | `props.winemaker.along`, `out` | 2.3 m from the corner, 3 cm off the wall |

## G2 · Lemons (v1.81)
| What it does | File | Key | Now |
|---|---|---|---|
| **Families one lemon grower feeds a day**, beside the terraces and at the far end of its reach | `trades.json` | `trades.lemon_grower.feeds`, `least` | 6; 3 |
| How near the lemon terraces the house must be; within this it gets the full yield | `trades.json` | `trades.lemon_grower.near_within`, `full_within` | 70 m; 20 m |
| Price and upkeep of the lemon stall | `coin.json` | `costs.lemon_stall`, `upkeep.lemon_stall` | 30 coin; 2 a day |
| Where the lemon terraces are on Capraia | `islands/capraia.json` | resources of kind `lemons` | two, on the east slopes: above the port and above Cala del Ceppo |
| **PLACEHOLDER lemon trees** (a brown stick and a green blob): how many, how big | `islands/capraia.json` | `placeholder_lemon_trees` | see the file; `on` = false removes them |

## G1 · Shellfish (v1.80)
| What it does | File | Key | Now |
|---|---|---|---|
| **Families one shellfish family feeds a day** | `trades.json` | `trades.shellfish.feeds` | 4 (a fishing family: 5) |
| How near the sea, and how near a shellfish spot, the house must be | `trades.json` | `trades.shellfish.shore_within`, `near_within` | 45 m; 45 m |
| How far the gatherers carry to a stall | `trades.json` | `trades.shellfish.carry_reach` | 220 (walking effort) |
| Price and upkeep of the shellfish stall | `coin.json` | `costs.shellfish_stall`, `upkeep.shellfish_stall` | 30 coin; 2 a day |
| Where the shellfish beds are on Capraia | `islands/capraia.json` | resources of kind `shellfish` | three coves: the port, Cala del Ceppo, the west side |
| The second tray on the stall appears from this much stock | `households.json` | `services.shellfish_stall.props[].from_stock` | 1 and 5 |

## F4 · Blender versions of code-drawn buildings (v1.79)
| What it does | File | Key | Now |
|---|---|---|---|
| Building sites drawn with the Blender pieces (false = the plain boxes) | `play.json` | `building.kit` | true |
| The staked-out town site drawn with the Blender pieces | `towns.json` | `founding.kit` | true |
| Ground a store house, chapel, rustic church, church keeps (half width, half depth) | `households.json` | `services.<kind>.half` | 3 x 3; 3.2 x 5; 6.4 x 10; 7.2 x 11.6 m |
| Fall of ground a whole building accepts across its footprint | `households.json` | `services.building_drop` | 2.4 m |
| The same for the two churches, which stand on a built terrace | `households.json` | `services.church_rustic.drop`, `services.church.drop` | 6 m |
| Lowest ground a whole building may stand on | `households.json` | `services.building_min_y` | 0.8 m above the sea |
| Price of the rustic church and the church | `coin.json` | `costs`, `stone_costs`, `upkeep` | 200 coin + 10 stone, upkeep 6; 360 + 18, upkeep 9 |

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

## Real carrying (v1.298 to v1.304; all in `data/real_carry.json`; with the switch off the old numbers count)
| What it does | Key | Now | Was |
|---|---|---|---|
| A person's walk, metres a real second (seen and counted) | `speed.person` | 1.4 | drawn 0.7; counted 2400 effort a game hour (about 274 a second) |
| A mule's, a cart's | `speed.mule`, `speed.cart` | 2.1, 2.45 | drawn 0.75, 0.875; counted 2600, 3000 an hour |
| The day, real seconds; the share that is daylight | `day.seconds`, `day.night_from` | 720, 0.75 | 210, 0.88 |
| Dawn, dusk | `day.dawn_hour`, `day.dusk_hour` | 6:00, 18:00 | 7:00, 18:12 |
| Loads: child, adult, mule, cart | `loads` | 1, 3, 12, 36 | none, 3, 8, 20 |
| Boats: gozzo, tartana, leudo | `boats` | 24, 72, 144 on every trip | routes and founding 8, 20, 40; outposts 6, 12, 24 |
| Spaces stone takes in a boat | `live_fish.json` `space.stone` | 2 | 1 |
| Wait for the next family (after the first 4) | `arrivals.by_day` | 3.43 times longer | 40 s at the plain pace |
| Families with other food may buy fish from | `fish.others_from_hour` | 12:00 | 18:00 |
| Fish spoils | `fish.spoil_hour` | 22:00 the day after landing | the end of that day |
| Anchovy boats leave, share of the day | `fish.anchovy_boats.from` | 0.875 | 0.78 |
| "Coming soon": how far ahead a carrier waits for a boat | `carriers.coming_soon_h` | 1 h | waiting rules of `live_fish.json` |
| Before dusk anyone may leave part full | `carriers.last_call_h` | 0.75 h | none |
| Water, sellers, store runs of other goods | `others` | 6:24 to 8:12 and 14:48 to 16:24; 6:06 to 17:30; 7:30 to 15:00; home by 18:30 | 7 to 9 and 16:30 to 18:30; 7:30 to 18:00; 8 to 16 |

Catches, stall sizes and reach were **not** changed: at 1.4 m a second every sensibly laid out test town feeds everyone, and
the badly laid out one shows its shortage (260 of 750 family-weeks fed).
