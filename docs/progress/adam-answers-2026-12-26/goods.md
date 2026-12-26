# Which goods are live? (K3, 26 December 2026)

**Live** means: somebody you can see carries it, a few crates at a time. The number goes down at one place when they set out and up at the
other when they arrive.
**Daily sum** means: once each sunrise the game works out who gets what, all at once. The people you see carrying these goods between store
house and stall act it out: the numbers do not wait for them.

**The answer: before today only fish was live. Now all seven foods are. The other goods are still a daily sum, and need a new system first.**

## Live: all food

| Good | From, to | Who carries it | Where in the code |
|---|---|---|---|
| Fish | boat to store house or fish stall | the fisher and a child, or the mule you gave the house | live_fish.gd:525 |
| Tuna (new) | boat to store house or fish stall | the same family, with the fish | field_daily.gd:1672, live_fish.gd:525 |
| Anchovies (new) | boat to store house or anchovy stall | the anchovy fisher and a child | same |
| Shellfish (new) | the house to store house or stall | one grown-up and a child of the house | same |
| Lemons (new) | the house to store house or stall | the same | same |
| Bread (new) | the baker's to store house or stall | the same | same |
| Salted fish (new) | store house to its stall | the town's porters and mules | field_daily.gd:1811 |
| All seven | store house to stall | the store house's own mules, else the town's porters and free mules, else a cart | live_fish.gd:557 |
| All seven | stall to home | one person of the family, one crate | live_fish.gd:665 |
| Food that came by boat from another town (new) | the quay to the store house or stall | the town's porters | field_daily.gd:1811 |

Before today that last food was lost for a live good: it was counted as arrived, but nobody ever ate it.

## Still a daily sum

| Good | From, to | What you see | Where in the code |
|---|---|---|---|
| Wood for the stove, wine, clothes, pottery, oil, plain cloth, luxuries | maker to store house | nobody carries it | trades.gd:254 |
| The same | store house to stall | people, mules and carts act it out | movers_view.gd:157 |
| Stone, wood, clay, fibre, flour, grain, lime, salt, tiles | into the town's stock (one number for the whole town) | nobody, except pickers walking home | trades.gd:254 |
| Building materials | store house to a house that is made **bigger** | **live**: the work waits for each load | building_works.gd:163, field_daily.gd:2276 |
| Building materials | store house to a new house, a quay, a pier or a breakwater | acted out, counted once a day | movers_view.gd:311 |
| Goods between towns | by boat or by land | the boat sails; the goods change towns at the end of the day | routes.gd:264 |

**Why not make these live too?** Food works because each home has a larder and each store house has its own shelf of crates. Wood, wine, oil,
pottery and clothes have neither: a town keeps one number for all its store houses together, and homes keep none of it. They need a woodpile,
an oil jar and so on in each home, a stock for each store house, new shopping trips, and more carriers. That is a new system and changes how
the game plays, so it is left for you to decide.

## How it was checked

The late town was played on by the game's own rules, and every load was written down.

- 8 days, all foods live: 77 of 77 families fed in Porto Vecchio and 20 of 20 in Cala, as with fish alone. Every crate is accounted for.
- That needed more carriers: two porters a town could not empty the store house. Now everybody without a trade carries, and free mules help.
- Carrying food is work: it is taken off what the same people and mules can carry of wood and wine that day.
- The late town makes no anchovies, so one house was switched to them for the test. A boat with fish between the two towns was set up the same way.

## "Deliver to"

It was on fishing houses only, and it was true that the arrows ignored it: they were drawn from the daily sum, while the fish went where you
had said. Now the arrows are drawn from the carriers' own rules, played one day ahead (live_fish.gd:1060, field_daily.gd:1915). The choice is on the card
of every house that makes a food (field_screens.gd:252).

| What you do or what happens | The goods | The arrows |
|---|---|---|
| Change "Deliver to" | the next load goes to the new place | the new arrow is there at once |
| Loads already on their way | they finish their trip to the old place | the old arrow stays until the last one is there |
| The place is full | this cannot happen: a store house or stall takes any amount. A market with a daily limit gets no more than its limit | at limit 0 the arrow to it goes |
| The place is pulled down | what lay there and what is on its way goes to the nearest other store house (or stall of the same food); later loads too | the same, at once |
| No way to walk there | the goods stay where they are | no arrow, and a red mark says why |
| Two makers, two places | each to its own | each its own arrow |
| A store house may not serve a stall | it sends nothing more there | that arrow goes at once, or when the load already on its way is there |
| A boat or land route is set up or stopped | it goes with the next boat | its line comes or goes at once |

Tried on ten houses in the late town (fish, shellfish, lemons, bread): 30 checks of 30 right. Then all arrows of all foods were set against
all loads of the next day: 23 arrows, 23 ways really gone, none missing and none too many.

## Good to know

- **A new town does better than before.** Food in a store house is no longer lost for want of a carrier. Played by script for a hundred days the town
  got 104 families instead of 76, with 260 coin in the purse instead of 45. If the game feels too easy now, that is where it comes from.
- Boats and the trading ship still take only what the daily sum leaves over. So food can spoil in a store house while a boat sails with little.
- An arrow in full colour has goods on it now. A pale, slow one means: goods go this way today or tomorrow, but nobody is on it at this moment.
- For goods on the daily sum (wood, wine, pottery, oil ...) the line from the maker to the store house is always pale and hardly moves, because
  nobody walks it. That does not mean that nothing is made or moved: the game counts it once a day.
- **Your own saved town, first day after loading:** some families in Porto Vecchio (22 of 58) go hungry for that one day, because their larders hold
  none of the newly carried foods yet. From the second day on nobody there is hungry.
- More spoiled food is shown than before: 80 to 90 crates a day in the late town, where it was about 12. The other foods used to vanish in the daily sum
  without being counted as spoiled.
- A boat route never sends more food than the town has. But with two store houses in one town it may take crates from the other store house than the one you chose.

Pictures: goods-arrows.jpg (three moments), goods-destination.jpg (before and after a change of "Deliver to"), goods-arrows.mp4 (8 seconds),
goods-arrows-behind.jpg and goods-arrows-behind.mp4 (where the line runs behind houses).
