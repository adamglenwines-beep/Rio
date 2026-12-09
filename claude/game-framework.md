# Borgo — game framework (households, resources, buildings)

**This is the master copy.** It merges the "Borgo — Game Framework" doc of 27 Nov 2026 (https://claude.ai/artifact/4xb6kM5qrEL1WKPHamYyPe) with Adam's decisions of the same day (`claude/design-decisions-2026-11-27.md`). Merged 10 Dec 2026. A copy lives in the Rio repo at `claude/game-framework.md` so Claude Code can read it; if the two differ, the project doc wins.

**Status:** a reference for later rounds. None of it is built as gameplay. Where a point was decided by Adam it says "Decided"; everything else is Claude's proposal that Adam has read but not signed off line by line.

## Overview and design pillars

Borgo follows the Manor Lords framework (households with tiered needs, placed work buildings, production chains, a market), re-skinned for a steep Ligurian fishing village before 1960.

- **Homes grow, work is placed.** Houses grow along lanes; the player places work buildings, utilities and landmarks.
- **Vertical, not backward.** Houses grow by adding floors and claiming nearby terraces, not backyards.
- **Walking effort is distance.** Service range, carrying and access are measured in climbing effort, not metres.
- **Water is a real constraint** (Decided). Fountains and cisterns limit where households can thrive.
- **Wealth is visible** (Decided). How well a household meets its needs shows in its plaster, shutters, pots and flowers.
- **Happy poverty.** Low-tier households are modest, not miserable.
- **One step per building.** Production chains stay short and readable.
- **Sea and land together.** Every tier wants a mix of sea food and land food.
- **Expand to where the resources are** (Decided). Different terrain suits different crops, so the player has to spread out, as in Manor Lords and Corsair Cove.
- **No threats for now** (Decided). No military, bandits, pirates or storms.

## Households

A household is a family living on one floor of a casa-torre (tower house). This replaces Manor Lords' families on a burgage plot. Households supply workers, pay rent and upgrade when their needs are met.

### The casa-torre (burgage plot equivalent)

- **Frontage on a lane.** Houses grow along lanes, faces following the path.
- **Upper floors:** one family each. Level 1 has 1 floor, Level 2 up to 2, Level 3 up to 3, Level 4 up to 4.
- **Ground floor use** (from Level 2): the player clicks the floor and picks a use. Options: bottega (shop), cantina (wine cellar), boat store, workshop (see Buildings).
- **Terrace extensions** (from Level 3, or earlier if the slope allows) replace the Manor Lords backyard: orto, hen run, rabbit hutch, beehives, vine pergola, lemon or fig tree.

### Levels and needs

| Level | Who | Food | Water | Fuel | Goods | Faith | Other |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Fisher or peasant family | 1 type | Fountain in reach | Yes | — | Shrine | — |
| 2 | Established family | 2 types, one bread | Fountain in reach | Yes | Pottery, wine | Chapel | Market in reach |
| 3 | Comfortable household | 3 types | Fountain or own cistern | Yes | Pottery, wine, linen, olive oil | Parish church | Piazza in reach |
| 4 | Merchant or captain | 3 types incl. a delicacy | Own cistern | Yes | All of Level 3 + one imported luxury | Parish church | Fountain piazza, painted façade |

Food types: **sea** (fish, eels, shellfish), **land** (vegetables, chestnuts, fruit) and **bread** (focaccia, chestnut bread). Level 2 and up need sea and land represented, not three kinds of fish.

**Level 4:** whether it ships at launch is undecided and too far off to plan (Adam, 27 Nov).

### Wealth = how much of the level's needs are met (Decided)

Wealth is a single figure: the share of the current level's needs met. Which needs are met can differ from house to house; only the share drives appearance. At 100% plus a next-tier supply, the household upgrades. Households never drop a level, they just look poorer.

| Band | Needs met | Look | Rent |
| --- | --- | --- | --- |
| Poor | Under 30% | Peeling or bare plaster, hanging shutters, no pots, washing lines | Low |
| Getting by | 30–79% | Tidy plaster, painted shutters, a few pots | Normal |
| Prosperous | 80% and up | Fresh saturated plaster, many pots, flowers, bougainvillea, pergola | High |

The bands are decided ("keep as is"). Extra income (a ground-floor shop, a share in a boat) could push a household up a band without changing needs; that part is a suggestion.

### Household trades

- Each family has a trade that sets its workplace and one small extra need: fishing (nets, boat time), vineyard or orchard (tools, press access), craft (raw material), porter (mule).
- **Decided:** the player assigns the trade, but terrain limits the choice. A house can only take a trade its location supports: no fishing house on a hilltop, no vineyard on shoreline or other unsuitable ground.

## Terrain suitability (Decided in principle; the specifics are suggestions)

- Different terrain suits different crops, such as lemons, olives and grape vineyards, so the player has to expand out to where they can be harvested.
- Suggestions, not decided:
  - Vineyards on steep, sunny, south-facing terraces.
  - Olives on gentler or drier upper slopes.
  - Lemons in sheltered, warm, walled pockets near the village.
  - Fishing on the shore and harbour only.
  - A per-crop suitability overlay when placing buildings.
  - Porters and paths linking the outlying fields to the village.

## Resources and goods

Manor Lords equivalents are noted where there is a clear swap.

| Group | Resource | Source | Used for | Manor Lords equivalent |
| --- | --- | --- | --- | --- |
| Raw building | Stone | Quarry | Houses, walls, harbour, church | Stone |
| Raw building | Timber (chestnut, pine) | Woodcutter up the hill | Boats, beams, barrels | Timber |
| Raw building | Lime | Lime kiln (stone + fuel) | Plaster, mortar | — |
| Raw building | Clay | Clay pit | Pottery, roof tiles | Clay |
| Fuel | Firewood | Woodcutter, olive prunings | Household fuel, kilns, bakery | Firewood |
| Fuel | Charcoal | Charcoal burner | Smith, Level 3+ fuel | Charcoal |
| Water | Water | Fountains, cisterns, springs | Household need, mill, laundry | Well |
| Food (sea) | Fish (anchovies, sardines) | Fishing boats | Food, salted fish | Fish |
| Food (sea) | Eels | Eel traps | Food | — |
| Food (sea) | Oysters and mussels | Shellfish beds | Food, Level 4 delicacy | — |
| Food (land) | Vegetables | Orti, terrace plots | Food | Vegetables |
| Food (land) | Chestnuts | Chestnut groves | Food, chestnut flour | Berries |
| Food (land) | Fruit (lemons, figs) | Terrace trees | Food, trade | Apples |
| Food (land) | Eggs, rabbit | Hen runs, hutches | Food | Eggs, meat |
| Food (bread) | Grain | Off-map trade only, by boat (Decided: no upland field) | Flour | Wheat |
| Food (bread) | Flour | Mill | Bread | Flour |
| Food (bread) | Bread (focaccia) | Bakery | Food | Bread |
| Drink and oil | Grapes | Vineyard terraces | Wine, sciacchetrà | Barley |
| Drink and oil | Wine | Wine press and cantina | Level 2 need, trade | Ale |
| Drink and oil | Sciacchetrà (sweet wine) | Cantina, aged | Level 4 luxury, trade | — |
| Drink and oil | Olives | Olive terraces | Olive oil | — |
| Drink and oil | Olive oil | Olive press | Level 3 need, trade | — |
| Preserved | Salt | Off-map trade | Salted fish | — |
| Preserved | Salted fish | Salting house | Trade, winter food | Smoked meat |
| Crafted | Pottery | Potter | Level 2 need, balcony pots | — |
| Crafted | Linen and flax | Off-map trade, then weaver | Level 3 need | Linen |
| Crafted | Nets | Net maker (from flax or hemp) | Fishing families' extra need | — |
| Crafted | Barrels | Cooper | Wine, salted fish | — |
| Crafted | Tools | Smith | Farming families' extra need | Tools |
| Crafted | Boats | Boatyard | Fishing capacity, inter-port transport | — |
| Imported luxury | Glass, lace, spices | Trade ships only | Level 4 need | Spice, jewellery |
| Wealth | Coin (lire) | Rent, market, trade | Building, trade | Regional wealth / treasury |

**Pigments** (ochres, imported earths, lime as the base) may become a resource chain or stay cosmetic; undecided. See `claude/pigments-and-colour.md`.

## Buildings

"Placement" says whether the player places it, or whether it goes in a house's ground floor or terrace.

| Category | Building | Placement | Produces or provides | Needs | Manor Lords equivalent |
| --- | --- | --- | --- | --- | --- |
| Housing | Casa-torre | Grows along lanes | Households, workers, rent | Lane frontage | Burgage plot |
| Water | Public fountain / well | Placed | Water in reach | A spring or cistern feed | Well |
| Water | Cistern | Placed or house extension | Stored water | Rain catchment | Well |
| Water | Spring house | Placed on a spring | Water feed for fountains | A spring site | — |
| Water | Lavatoio (wash house) | Placed | Linen upkeep, social spot | Water | — |
| Faith | Roadside shrine | Placed | Level 1 faith | — | Small church |
| Faith | Chapel / oratory | Placed | Level 2 faith | Stone, timber | Wooden church |
| Faith | Parish church with bell tower | Placed, landmark | Level 3+ faith | Stone, lime, coin | Stone church |
| Market | Piazza market | Placed | Distributes food and goods | Open flat space | Marketplace |
| Market | Bottega (shop) | Ground floor | Sells goods locally | Goods supply | Market stall |
| Social | Osteria | Ground floor or placed | Wine need served | Wine | Tavern |
| Social | Piazza / piazzetta | Placed | Level 3 need, fountain at Level 4 | Flat space | — |
| Storage | Magazzino (store house) | Placed | Stores raw goods | Stone, timber | Storehouse |
| Storage | Granary | Placed | Stores food | Stone, timber | Granary |
| Storage | Boat store | Ground floor near water | Stores boats and nets | Sea access | — |
| Sea | Harbour | Placed, landmark | Moorings, trade ships | Lots of stone | Trading post |
| Sea | Fishing boat moorings | Placed at shore | Fish | Boats, fishing families | Fishing hut |
| Sea | Eel traps | Placed at stream mouth | Eels | — | — |
| Sea | Shellfish beds | Placed in shallows | Oysters, mussels | Shallow water | — |
| Sea | Salting house | Placed | Salted fish | Fish, salt, barrels | Smokehouse |
| Sea | Boatyard | Placed at shore | Boats | Timber, nets | — |
| Sea | Net maker | Ground floor | Nets | Flax or hemp | — |
| Land | Terrace field | Placed on slope | Grapes or olives (player picks, where the terrain suits) | Dry-stone walls | Farmland |
| Land | Orto | Terrace extension or placed | Vegetables | Water | Vegetable garden |
| Land | Chestnut grove | Placed uphill | Chestnuts, timber | — | Berry gatherer |
| Land | Lemon / fig terrace | Terrace extension | Fruit | Water | Apple orchard |
| Land | Hen run / rabbit hutch | Terrace extension | Eggs, meat | — | Chicken coop, goat shed |
| Land | Beehives | Terrace extension | Honey (later luxury) | — | Beehive |
| Raw | Quarry | Placed on rock face | Stone | — | Quarry |
| Raw | Woodcutter's hut | Placed uphill | Timber, firewood | Woodland | Logging camp, woodcutter |
| Raw | Charcoal burner | Placed uphill | Charcoal | Timber | Charcoal kiln |
| Raw | Lime kiln | Placed | Lime | Stone, fuel | — |
| Raw | Clay pit | Placed | Clay | Clay deposit | Clay pit |
| Food | Mill | Placed on a stream | Flour | Grain, water | Windmill |
| Food | Bakery / communal oven | Ground floor or placed | Bread | Flour, firewood | Bakery |
| Drink | Wine press and cantina | Ground floor or placed | Wine, sciacchetrà | Grapes, barrels | Brewery |
| Drink | Olive press (frantoio) | Placed | Olive oil | Olives, water | — |
| Craft | Potter | Ground floor | Pottery, roof tiles | Clay, firewood | — |
| Craft | Weaver | Ground floor | Linen | Flax | Weaver |
| Craft | Cooper | Ground floor | Barrels | Timber | — |
| Craft | Smith | Ground floor or placed | Tools, fittings | Iron (trade), charcoal | Blacksmith |
| Logistics | Mule stable | Placed | Porters and mules for hauling uphill | Feed | Ox / pack station |
| Logistics | Lane, steps, archway | Player draws | Walking routes | Stone | Roads |

**Springs and wells (Decided):** they work like water in Manor Lords. Springs are fixed spots on the map, and by default a well can only be built on a spring. A game setting allows wells anywhere.

## Production chains

Each arrow is one building doing one step.

- **Fish:** moorings → market (Level 1 food)
- **Salted fish:** moorings + salt (trade) + barrels → salting house → trade or winter store
- **Bread:** grain (trade) → mill → bakery (+ firewood) → market
- **Chestnut bread:** chestnut grove → mill → bakery → market
- **Wine:** vineyard terrace → wine press and cantina (+ barrels) → osteria or market
- **Sciacchetrà:** vineyard terrace → cantina, aged → Level 4 households or trade
- **Olive oil:** olive terrace → olive press → market
- **Pottery:** clay pit → potter (+ firewood) → market
- **Linen:** flax (trade) → weaver → market
- **Nets:** flax or hemp → net maker → fishing households
- **Boats:** woodcutter → boatyard (+ nets) → moorings
- **Plaster:** quarry stone + fuel → lime kiln → house upgrades and repairs
- **Tools:** iron (trade) + charcoal → smith → farming households

## Settlement systems

- **Walking effort:** service reach (fountain, market, faith) is measured in climbing effort. Hilltop houses find Level 3 harder.
- **Porters and mules:** hauling is abstracted to a few porters and mules moving goods along lanes.
- **Approval** (Manor Lords' approval): set by needs met across the village, faith and festivals. It drives new families arriving.
- **Coin:** from rent, market sales and trade ships. Spent on landmarks, imports and upgrades.
- **Trade and ports:** each village has its own market; boats move goods between ports; off-map trade brings grain, salt, flax, iron and luxuries.
- **Seasons:** short, with harvests as events (grape harvest, olive harvest, anchovy run).
- **Craftsmanship levels:** workshops improve their output quality over time (from Adam's brainstorm).

## Still open

- Whether Level 4 ships at launch.
- Pigments and colour: which of the ideas in `claude/pigments-and-colour.md` to use, and whether pigment is a real resource.
- The terrain suitability specifics above.

## Where Manor Lords and Corsair Cove facts come from

- Both official wikis are on wiki.hoodedhorse.com. Manor Lords pages can be fetched in a chat. Corsair Cove pages are blocked for direct fetch; web search returns their content.
- Both block Claude Code's cloud sandbox, so anything Code needs from them has to be written into the repo.
- The "Manor Lords equivalent" columns were written on 27 Nov 2026 and have not been re-checked against the wiki since.
