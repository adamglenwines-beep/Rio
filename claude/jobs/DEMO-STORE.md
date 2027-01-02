# DEMO-STORE

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Built on branch claude/demo-store, not yet published (3 Jan 2027). Adam approved it for build.
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** L
- **Session:** 4 Rules, order 2
- **Version run:** built on v1.620, not yet published

## Adam's words (Details)

Loosen size restrictions on Storehouse, so can place small one but this builds goods storage space only (randomly populate with a few things would be great version 2, such as roof or shed for wood pile). If no building, can only store external goods. I guess Small Medium Normal Large (normal = currently placed building size, Small would be plot only for up to 25 goods, medium would be 25-100 goods but exterior only or goods that can get wet such as stone and wood, Normal would add the Storehouse building, Large would add storehouse building plus extra external storage)

## Notes to self / Adam to do

Confirm the four sizes and what may be stored outside.

## What Claude found / how to do it

Your sizes: Small, plot only, up to 25. Medium, outside only, 25 to 100, stone and wood. Normal, today's building. Large, building plus outside storage. Open: may Small hold food? Random sheds and piles are version 2.

## Done when

Each size can be placed, holds what it should, and refuses the rest with a reason.

## What was built (3 Jan 2027)

Adam's rule for outside storage: "it should only hold materials or goods that could realistically be stored outside (eg not Cheese or fish, but stone and wood ok)".

- **Small and Medium: the store yard** (new). Build menu, Work and stores, the card "Store yard" next to "Store house". It is always drawn
  as a plot of four corners, like the goat pen. No building: only a stone stack and a log pile where the porters set their loads down.
  Its space follows its area. Up to 25 spaces it is called Small, above that Medium, at most 100. It takes only outside goods.
- **Normal: the store house placed alone** ("Building only" picture over the tool bar). Unchanged: 100 spaces (200 at level 2), any good.
- **Large: the store house on a plot** ("On a plot of four corners" picture). Its building keeps its 100 (200) spaces for any good. Its
  yard adds outside space from the plot's area, for outside goods only.
- The store's card says its size (Small yard, Medium yard, or "LEVEL 1 · LARGE"). A good that needs a roof shows greyed, with a little
  store house crossed out in red in its corner; a click on it says "Needs a roof" and has no range to set. On a Large store, pointing at
  the space bar says how much is under the roof and how much is outside.
- While the plot is drawn, the words beside the pointer say the size and the spaces ("Medium yard  192 m²  58 spaces", or
  "Large  230 m²  +51 outside").
- The "Deliver to" map of a maker greys out a yard for a good that needs a roof ("Needs a roof").
- Porters, mules and carts treat a yard as any store: the same rules (scripts/store_rules.gd) decide what fits. Where the rules would
  pick a yard for a good that needs a roof, they pick the next store that has a roof. With only yards in a town, a good that needs a
  roof lies on the loose heap (as in a town with no store), and building sites and workshops fetch it from there.
- Random sheds and piles in a yard are version 2: not built.

### Every good, and where it may lie

| Good | Where | Why |
|---|---|---|
| stone | outside | Rain does cut stone no harm; quarries and building sites keep it in the open. |
| wood (timber) | outside | Logs and planks are stacked in the open to season, as in any timber yard. |
| tiles (roof tiles) | outside | Fired tiles are made to stand rain; they are stacked outdoors. |
| clay | outside | Dug clay is kept damp anyway; rain does not spoil it. |
| fuel (firewood) | outside | Firewood stacks stand against a wall outdoors. |
| pottery | outside | Fired pots and jars take no harm from rain. |
| lime | roof | Quicklime slakes when it gets wet: it heats up and crumbles. |
| fibre | roof | Wet fibre rots and moulds. |
| flour | roof | Damp flour spoils. |
| grain | roof | Wet grain sprouts and moulds, and birds and rats eat it. |
| salt | roof | Rain dissolves it. |
| salted fish | roof | Rain washes the salt out and it spoils. |
| luxuries | roof | Fine goods: spoilt by weather, easily stolen. |
| fish | roof | Adam's own example: it spoils in the sun, and cats and gulls take it. |
| anchovies | roof | Fish: as above. |
| tuna | roof | Fish: as above. |
| shellfish | roof | Spoils in the sun within hours. |
| lemons | roof | Rot in rain and sun, and are easily taken. |
| vegetables | roof | Wilt and rot in the open. |
| cheese | roof | Adam's own example: it needs a cool, dry, shaded place. |
| bread | roof | Goes soggy in rain, stale in the sun. |
| wine | roof | Sun and heat spoil wine in the cask; it is kept in a cellar. |
| oil | roof | Goes rancid in heat and light; kept in jars in the cool. |
| clothing | roof | Cloth gets wet and mouldy. |
| furniture | roof | Wood that is worked warps and cracks in rain and sun. |

These are all 25 goods that a store holds (data/store_house.json range.goods). The list is in data/store_house.json, "outside".

### Numbers (Claude's pick; all in data, each with an "about" line)

- Store yard space: 0.3 spaces a m² of its plot, at least 6, at most 100. Small up to 25 spaces (a plot of about 83 m²), Medium above.
  (data/store_house.json yard: per_m2, least, most, small_most.)
- Large store house: its yard adds 0.3 spaces a m² of the plot over 60 m² (the building and the way to its door), at most 100 more.
  (yard: large_per_m2, large_from, large_most.) A 125 m² plot: +19; 230 m²: +51; 400 m²: +100.
- Stone still takes 2 spaces a crate, in a yard too.
- Price of a store yard: 20 coin, and 0.06 coin a m² of its ground, no stone (data/coin.json costs and upkeep, data/own_plots.json
  kinds.store_yard coin_m2). A Small yard of 70 m² costs about 24 coin; a Medium one of 200 m² about 33. Upkeep 1 coin a rent day.
  (A store house: 60 coin, upkeep 2; on a plot 0.16 coin and 0.04 stone a m² more.)
- Porters who may be given to a store yard: 2 (data/store_house.json workers.porter.store_yard). A store house: 3.
- The yard's stacks stand at the back to one side, as a store house does on its plot (own_plots.json kinds.store_yard court, aside).
  With the yard's own first settings (further back, in the middle) one test plot had a step of 0.87 m at its gate; with the store
  house's settings none had.

## What changed (files)

- data: store_house.json (outside, yard, space.store_yard, workers), trades.json (stores.store_yard), households.json
  (services.store_yard: the stacks; `whole`, so nothing else is built on its plot), coin.json, own_plots.json (kinds.store_yard, words
  tag_store, tag_large, alone_store; the store house's tip), play.json and ui.json (in the Build list, Work and stores), icons.json and
  cards.json (pictures: for now the stone stack; card words), suits.json, who_look.json ("Needs a roof").
- scripts/store_rules.gd: outside(), no_roof(), kind_takes(), yard_space(), space_of(), inside_of(), yard_of(), size_of(), barred();
  fits() keeps goods that need a roof to the space under the roof; choose() never falls back to a yard for them; in_plan() takes the
  building (its plot's area).
- scripts/field/field_live.gd (the plan knows each store's yard), scripts/stock_live.gd, scripts/boats_live.gd, scripts/trades.gd,
  scripts/salting.gd, scripts/carry_choices.gd, scripts/first_cause.gd (no good that needs a roof is sent to a yard).
- scripts/store_facts.gd, scripts/cards/store_card.gd (the card), scripts/own_plot_tool.gd (the words beside the pointer, the tip).
- New rule test godot/tests/store_yard_test.gd. New check tests/qa/store_yards.gd (a saved town played on: no yard ever holds a good
  that needs a roof). tests/qa/own_plots.gd and tests/qa/store_card.gd got a store line and a YARD part.
- DESIGN.md: a line on the four sizes.

## What was checked, and how

- Rule test store_yard_test (74 checks, all passed): the outside list for all 25 goods; the spaces for each size; a yard's plan bars fish
  and cheese; a Large store full under its roof takes timber but no oil; only a yard: fish waits at the maker's door, stone goes in; a
  yard and a store house: fish and cheese go past the yard; 20 days with a yard and a store house: no fish or fibre ever in the yard;
  every crate counted (none lost or doubled).
- Rule tests that touch what changed, all passed: store, live_stock, salting, boats_live, works_live, first_cause, trades, trade,
  choices, build_live, stock_place, goods_destination, place_rules, live_goods, ui, map_icons, play, goats, save_safe.
- In the game, without a window (tests/qa/own_plots.gd): store yards and Large store houses drawn by four clicks at S, M, L and steep
  sizes on the island: each stands, pays what it asked, level floors, steps no higher than 0.23 m, nothing else can be built on it,
  Delete and Ctrl+Z give everything back. Saved and loaded: both came back with their ground.
- A fresh-start town (10 days), two yards drawn in it, then 3 days played by the game's own rules (tests/qa/store_yards.gd): the yards
  filled with stone and timber only, no lime or other roof goods, every crate counted. (The first yard first got the town's stone and
  timber that had lain nowhere: 878 stone in 27 spaces. That is how the first store house behaves too: nothing is thrown away.)
- The yard's card in a pretend window (tests/qa/store_card.gd --parts=YARD): it says "Medium yard", fish says "Needs a roof" and has no
  range, stone has its range.

## What is not proved

- Not seen on Adam's PC, and no pictures of the yard on the ground (function first).
- The Build menu's "Store yard" card was checked by the UI test (it is in the list and has a picture), not looked at on screen.
- The day's sum without live carrying (an old mode) only learnt not to send roof goods to a yard; not played.
- A good taken back from a building site that is given up goes to the nearest store, which may be a yard, also for lime (rare; left).
- A save from v1.620 was not loaded (no saved data changed shape: a store yard is a new kind; old store houses on a plot gain their
  yard's outside space when loaded).
- The Large store's "kept free" share (room kept for each good's first crates) is worked out for the whole store, not separately for
  roof and yard: close, not exact.

## Questions for Adam

1. One "Store yard" card whose size (Small or Medium) follows the plot you draw: is that how you want it, or two cards?
2. 0.3 spaces a m²: Small up to about 83 m², Medium up to about 333 m². More, or less?
3. Large: 0.3 spaces a m² over 60 m², at most 100 more. Right?
4. Pottery outside: fine? (Jars of oil or wine count as oil or wine, which need a roof.)
5. The price: a yard 20 coin and 0.06 coin a m², no stone. Cheap enough, or too cheap?
6. The yard's picture is the stone stack for now. A picture of its own later?

## To test next week

1. Build menu (hammer) > Work and stores > Store yard. Click four corners on gentle ground by a lane. Beside the pointer: "Small yard"
   or "Medium yard", its m² and its spaces. Draw it larger and watch Small turn into Medium.
2. Click the yard: its card says Small yard or Medium yard. The goods that need a roof (fish, cheese, lime ...) are grey with a
   crossed-out little store house; click fish: "Needs a roof". Click stone: you can set its range.
3. Build menu > Work and stores > Store house, then the "On a plot of four corners" picture over the tool bar: draw it. Beside the
   pointer: "Large ... +N outside". Click it: the card says "LEVEL 1 · LARGE"; point at the space bar: under a roof 100, outside N.
4. The "Building only" picture: the store house as before (Normal); its card says LEVEL 1 only.
5. Play a few days at 5x with a yard near a quarry or woodcutter: stone and timber go in, no fish. Click a fisher's house > Deliver to:
   the yard is grey, "Needs a roof".

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 3 Jan 2027: built on branch claude/demo-store (see above).
