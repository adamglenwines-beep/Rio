# O11: every good is carried live. Plan for the helpers who build it

S = /tmp/claude-0/s/694582732614/scratchpad. Lines are of v1.477 (e0133839), under godot/scripts. O7 (wt-salt, 91de965e) changes live_fish.gd, field_daily.gd and
trades.gd: merge it into wt-live BEFORE step 1. O13 (wt-fertile) changes trades.gd too (what makers yield): merge it when it is out.
Adam's town: numbers only in $S/private/live/NUMBERS.md. Nothing of it here or in the repo.

## 1. How it works now: three books of carriers
1. **The day's sum.** Trades._work (trades.gd:376) with Carrying (carrying.gd: start 83, move 110, also 199). It decides who makes, which stall, what is sold, and pays for the carrying in "work" (porter 10, mule 40, cart 120 a day).
   Stored makers 584-616; workshop inputs 678-693 (straight out of the stock, carried by nobody); store to stall 849-927; kept goods sold 948-962; sales 963-1011. What found no carrier waits in `carry_queue`.
   On a short day it runs up to four rounds (`_by_phases` 291: food, building materials, the rest).
2. **The live rules** (LiveFish, live_fish.gd) for the foods of real_carry.json live_foods. field_daily.gd `live_plan` 1681 makes a plan (landings, links, shoppers, carriers); `_live_plan_foods` 1834, `_live_plan_town` 1974.
   `advance` 405 goes from event to event, each running the whole `_step` 467. `_who` 557 decides; `_boat_leg` 581; `_store_pass` 615; `_send` 920; `_arrive` 932; `balance` 1095; reasons for the records 1105-1159; `look_ahead` 1231 plays today and tomorrow on a copy for the arrows.
3. **BuildingWorks** (building_works.gd:185 `carry`): houses made bigger. Its own `busy`, its own old speeds; all mules and carts again.
So one mule can work three times a day. Houses going up (field_drawing.gd:705) only grow slower when the sum has work left (`site_carry_speed`, field_daily.gd:225). Quays, terraces, founding sites (field_daily.gd:342-552), mill (762), kiln (710), boatyard, routes and the trade post take from the stock at once.
**The stock (`Towns.book(tid).stock`) is one number a town, with no place.** About 45 lines write it, in 15 files (list in section 8).
**Trap: "wood" is two goods**: timber (stored) and firewood (day good, "fuel" in the records).

## 2. What was measured (town `late`: 104 families, 16 porters, 6 mules, 1 cart; cloud, headless, times swing up to twofold)
Crates a day by the sum, both legs added (maker to store, store to stall): wood and firewood 96, wine 72, pottery 54, fibre 30, clothing 24, stone 11, clay 9; foods it still counts too: shellfish 32, lemons 32, bread 28.
Not in those numbers: workshop inputs about 5, works 4 and sites 6 (nobody carries them, or only what is left of the day), routes out 36 and in 30 (only held back by what work is left: Haul.through), trade post.
| one day | now (foods) | trial: every good, 12 porters | trial, 24 porters |
|---|---|---|---|
| loads sent (shoppers in it) | 138 (70) | 263-278 (73) | 279 (74) |
| under way at once | 45 | 59-65 | 73 |
| porters' loads, most at once | 26, 9 | 54-59, 12 = all | 78, 17 |
| porters busy, of 540 s daylight each | 40% | all day | 80% |
| six mules | none | 8-9 loads, 11% busy | none |
| time to work out | 150-300 ms | 530-1,330 ms | 630-710 ms |
- By the sum the same town has 484 of 822 work used: 338 left over. Live, 12 porters are not enough and six mules stand idle. Reasons: `porters_most` 12 hides 4 porters; `_who` line 562 counts the least load over ALL carriers of the leg, the busy ones too, so a mule waits for a porter who is away.
- One trip there and back: porter about 130 s, family about 150 s, mule about 80 s. So a day: porter 4 trips = 12 crates, mule 6-7 trips = 75, cart 7 trips = 250, family (adult + child) 3-4 trips = 14.
- At the makers' about a third stayed lying in the trial (pottery 15, fibre 14): `_boat_leg` lets one adult and one child a HOUSE carry, though three families live there.
- **Over half of a day's time is looks that send nobody**: store passes 325-696 ms, shoppers 240-900 ms (measured by looking once more after each moment, when nobody is left to send). `_next_event` is only 5%. One moment: 4-19 ms.
- `live_plan`: 32-79 ms warm; with every sold good 41-78 ms warm, **but 420-990 ms the first time** (new ways to look for): this is the freeze to avoid.
- `LiveView._follow`: 2-14 ms a picture at 10-50 carriers, three times as many loads 6-37 ms. Up to half is `spot_of`, which goes through every house, making each one's name, for every load in every picture. The figures themselves 0.4-3.3 ms.
- The trial had no boats and only four houses being made bigger: count about 20-40 loads more on a busy day.

## 3. The shape to go to
**One live count.** Keep the class name LiveFish (it is used in 20 files; a rename buys nothing). New parts go in files of their own with short hooks, as O7's salting.gd does: `plan`, `tell`/`take`, `renumber`, own test. Steps 5, 6, 7 can then be built side by side.
- **A crate** is `[n, day]` or `[n, day, good]` as now. Good = the records' key (`Records.day_key`): "fuel" = firewood, "wood" = timber. Pictures of both: hand_loads/cart_loads "wood".
- **Places** (keys): `land:<house>#<good>` at the maker's; `store:<i>`, `stall:<i>`, `salt:<i>` as now; new: `heap` (at the well, no store house), `in:<spot>` (a works' or workshop's heap of what it needs), `site:<spot>` (a building site), `quay:<spot>` (what a boat takes or has landed). New keys go by SPOT, not by number, so `place_gone` 179 need not renumber them.
- **A leg** = {from, to, good, eff, steps (cart or not), class, who may}. Every leg has `key` = "from>to": in step 1 the way names are made of today's place names (numbers); O12 needs them by spot (live_plan can give the plan a table place -> spot).
- **who_carries.gd (WhoCarries)**: the ONE place that decides who goes, for every leg of every good. (as built in step 1, see STEP1.md) `of_landing/of_link/of_leftovers` make groups of carriers, `pick(T, groups, n, coming, t)`, `may(T, good, way, kind)` (returns "allow" today; O12 puts `book.who[good][key]` into the plan, `T.plan.who`, for it: the look-ahead plays on copies of T, which know no book), `goes`. No other file may write `T.busy`.
- **stock_place.gd (Stock)**: the ONE door to the stock: `Stock.put(tid, good, n, at, why)`, `take(tid, good, n, near, why)`, `free(tid, good)`, `set_aside(tid, good, n, for)`, `give_back(for)`. `book.stock[g]` stays the number everybody reads = what lies in store houses and is not set aside.
  Always true, and tested every sunrise: crates in stores + heap = stock + set aside.
- **The sum becomes a plan only:** who works, how much is made, which stall may be supplied, prices. It no longer carries, sells or uses up. One round instead of four, so a short day gets cheaper.

## 4. The goods
| good | starts | waits | ends | taken by |
|---|---|---|---|---|
| foods, salted fish | as now (O7) | store | stall | shopper |
| firewood (fuel), wine, oil, pottery, clothing | maker's house | store; at the maker's up to O8's limit | stall; wine: osteria | the family, with its shopping |
| clay, stone, timber, fibre, tiles | maker's house | store or heap | workshop, kiln, site, quay; fibre also cloth stall | the worker, the builder |
| salt, luxuries, grain, coin | quay (ship, boat) | store; coin goes into the purse at the quay | salting house, stall, mill | - |
| lime | kiln | store | site | the builder |
| flour | mill, or quay | store | baker | the baker |
| salt from pans (O14), furniture (O16) | pan, maker's | store; furniture at the maker's door | as salt; the family fetches it | leave room: both must need only a line of data |

## 5. Rules Adam's plan leaves open, with the pick
1. **Every family of a house carries**: one adult and one child for each family that works there, not each house. Children take no stone.
2. **The town helps the maker**: when a full mule or cart load lies at a maker's, or it waited over 2 hours, free mules, carts and porters may fetch it (they do so in the sum today). Given (locked) mules first.
3. **Who comes first** when hands are short: food, then building materials, then the rest: carrying.json `order`, as today. Inside a class: the emptiest stall, or the site begun first. Late food (from 16:00) and O7's fish keep their place in front. One guard: what has waited a whole day moves up one class.
4. **A big carrier may leave part full** (from a third) when no lighter one is FREE. (Mends the idle mules.)
5. **Who needs it fetches it**: when nobody has come for 3 hours, the workshop's own family, the family of the house being made bigger, or the family that will live in the new house fetches by hand (adult 3, stone 1). So nothing stops for ever, not even in a town with no porter.
6. **Works and workshops keep two days' needs at their door** and work from that alone. The first load is one day's.
7. **Building:** the price is set aside in the store the moment it is ordered (as today it is taken). A new home: ground and frame start at once, walls rise with the crates that came. Upgrade: as U2 (all must be there). Quay, terrace, founding site: what came that day, their limit a day stays.
8. **Taken down or called off:** what lies there and what is on the way goes back to the nearest store house, by carrier.
9. **Buying other goods costs no extra walk:** the family's shopper takes them on its one walk; a family that needs no food buys at noon, unseen. Only what really lies on the stall can be bought. (Five more walks a family would be about 400 more figures a day.) The need counts as met by the crate bought.
10. **Paying for a building placed by hand** takes from the nearest store at once, as today; no crate walks for a well or a lamp. Only sites with a building time get carriers.
11. **Boats:** loaded from the store to the quay from the evening before; the dockhouse crane (haul.json) lifts its number a day without hands. A boat leaves at its hour with what is on the quay; the rest stays there for the next. Landed goods lie on the quay until fetched.
12. **Trading ship:** it buys what was brought to the quay (from what the trade post put by). What it sells lies on the quay and is in the stock when it reaches the store.
13. **Land routes:** a load of its own kind on the road, the sending town's mules and carts, busy there and back.
14. **More than one store house:** a maker brings to the nearest, unless "Deliver to" says other (`LiveFish.deliver`). A taker is served from the nearest that has it. No moving between stores.
15. **Limits:** a maker rests as in O8/O9 (step 3: firewood too; it was left out of O9, and the limit "wood" is timber's, never firewood's). Limits and keep-backs count all the town holds, the crates at its makers' too.
16. **Night:** as now, nothing is carried after dusk except what is under way.
(To 11, found in step 3: a maker with no stall or store in reach still supplies boat routes from his own door; step 7 must bring that to the quay.)
17. **All real porters count**: `porters_most` 12 goes. If one day needs a bound for speed, bound what is drawn.
18. **Mixed loads:** not here (O6). But `_send` takes a list of crates of several goods, and room is counted over the whole load in spaces.

## 6. The steps (one fresh helper each)
Every step: runs, passes its tests on wt-live, is committed there, and is not published. A good that is not live yet keeps going by the sum; `Carrying.also` (199) already takes the live work off the sum's hands. Size = lines changed and share of one helper's 250,000 tokens.

**1. Fast, and one place that decides.** Nothing he sees changes; CHECK WORDS STAY THE SAME. (about 500 lines; one helper)
 - Look only where something changed: a list "touched" (a crate came, a carrier is back, an hour's gate passed); links and shoppers kept by place. A pass that would send nobody is not run. Events in a heap.
 - `spot_of`: remembers where each place was found (still the same house?). The way is kept with the load. Off the picture or far away: placed every 8th picture; beyond a distance in data: counted, not drawn.
 - WhoCarries with today's rules exactly; `load_of(kind, good)` in spaces everywhere (today `_boat_leg` and `_store_pass` leave the good out).
 - DONE (STEP1.md): 31% and about 30%; longest moment 3 to 3.5 ms (with every good about 8 ms, at dawn, when every family sets out at once: step 3 must cut that, see STEP1.md). Two sorted lists instead of a heap. Proved with ab.gd and vw.gd (measure.gd, follow.gd fit the old inner functions only). "Beyond a distance: counted, not drawn" was NOT built: it would change what he sees; do it in step 8 or 9 if the window's timing asks for it.
**2. One door to the stock.** Every writer goes through Stock; nothing else changes; SAME CHECK WORDS. (about 400 lines in 15 files, mostly one-line; under one helper) Beside step 1.
 - A test reads the scripts and fails on a write to `.stock[` outside stock_place.gd. Origins (stone's origins) moves inside the door.
**3. (BUILT, see STEP3.md for what is left)** The goods sold that are not food: firewood, wine, oil, pottery, clothing. (about 600 lines; one full helper)
 - Makers' landings with rules 1, 2, 4; their heaps (O8) are the live places; buying (rule 9), needs and rent from what was really bought. Doors at town level 1 (`direct`) sell from the maker's heap.
 - The first plan after the change is made in pieces (scripts/pace.gd, as `Trades.work_apart` 300): the 0.4-1 s of new ways.
**4. The stock gets places:** stone, timber, clay, fibre, tiles, lime, flour, salt, luxuries, grain. (about 700 lines; one full helper, perhaps a second)
 - Crates in the store houses and the heap; stored makers carry; `carry_queue` becomes the crates at the door; cloth, luxuries and salted fish from store to stall (ends O7's double book). Takers still take at once, through the door.
 - Store house taken down: its crates go to the nearest other, else the heap. `loose_stone` still holds for the heap.
 - **BUILT (28 Dec, see STEP4.md; scripts/stock_live.gd, class StockLive).** Otherwise than planned:
   - `carry_queue` is not a list of its own any more: StockLive.queue makes it from the crates at the doors when the sum asks.
   - The number and the crates are kept the same by two calls round the live hours in `_live_hours`: `settle` (before: takers changed the number, the crates follow) and `follow` (after: carriers moved crates, the number follows, through Stock). Nobody else writes both.
   - A crate at the maker's door or on the road is NOT in the stock (Trades' limits count it: `town.live_stock.outside`). Records: "made" = the day it came into the stock, "bought" = the day it left for its stall.
   - Stalls that sell from the stock (cloth, luxuries, salted fish) are filled up to so much (`fill` of a link), not emptied into.
   - The heap: makers bring up to `loose_stone` 6 of a good and then stop at their own door (2 days' work); boats may put down any number. Nothing is thrown away any more.
   - "Taken from the nearest" (rule 14) is not there yet: at once from the fullest store. It comes with steps 5 to 7, when somebody goes there.
   - Hooks for 5, 6, 7 are laid: works_live.gd, build_live.gd, boats_live.gd, and StockLive.supply (how to use them: STEP4.md).
**5. Makers and works are supplied:** potter, clothing, baker, kiln, mill, salting house (salt), boatyard. (about 450 lines; one helper)
**6. Building:** houses made bigger, houses going up, quays, piers, breakwalls, terraces, founding sites. BuildingWorks loses its carriers and its clock. (about 600 lines; one full helper)
**7. Boats and roads:** routes both ways, trading ship, outposts, founding voyages, land routes. (about 600 lines; one full helper)
 5, 6 and 7 each live in a file of their own (works_live.gd, build_live.gd, boats_live.gd) on side branches wt-live-5, -6, -7; the lead merges them in that order.
**8. What he sees, and the old sum goes.** (about 600 lines, many deleted; one full helper)
 - Records, graph (O5), arrows, top bar (free porters, mules, carts), carriers' tip, Limits screen, "waiting for a carrier": all from the live count. `Records._not_live` 251 empty. `track_facts` 628: no more guessed hauls. A `key` on every arrow line.
 - Out: Carrying.move/also/start, the four rounds, `site_carry_speed`, the acted-out store runs of movers.gd (day 164) and `extra_hauls` (movers_view.gd:311). Gatherers from the trees stay acted out.
**9. Tune and time.** (few lines, many runs; one helper) Section 7. Then the lead publishes, all goods at once.

**Side by side:** 1 with 2. Then 3, then 4 (both change the plan and trades.gd). Then 5, 6, 7 together, if the machine bears it, else 6 first. 8 after all. 9 last. O14 and O16 wait for step 5; O6 and O12 for step 8.

## 7. How it is tested
**Each step:** its own rule test, plus the tests of what it touched; one clean start; one scripted game on GitHub (far.sh), its words written down.
 - **The count** (grow live_fish_test and works_carry_test into `live_goods_test.gd`): for each good, over 30 days: made + landed = used + sold + shipped + lying + under way + spoiled. With: a lane taken away, a store house taken down with crates in it, a carrier's house removed on the road, a boat called off, a save with loads under way.
 - **No carrier works twice**: for each id, no two loads whose times overlap, over every kind of job.
 - Same day played in one go, in pieces, and by `look_ahead`: same result.
 - tests/qa/goods_live.gd says for each good which legs it really made: run it before and after each step.
**Step 9, old (v1.477 plus O7) against new:**
 - Scripted game: coin, families, hungry days, days short of carriers, day of each mark. Goal: no mark lost; families within 5% on the last day; no more hungry days; no site without a crate for 3 days. Turn first: rule 4's third, rule 2's 2 hours, then loads or porter numbers. **Not speeds**: those are Adam's.
 - `late` and Adam's day-122 town (HERE=1, headless, private), 10 days each, same measures. Then in a window through `room.sh 6600`, 10x, taking turns with the version O4 ends with: frozen seconds, longest picture, carriers' share of a picture. **Goes out only with no new freezes and at most about 5% of a picture more.**
 - farbare.sh (all tests, stories, scripted game, picture check, clean start, late save in real frames); fresh start list (new_game.gd) for every new static var.
**Check words:** steps 1 and 2 keep them (at v1.477: words 3e447382ec9aa07fc4eee3a8decc458e, houses d6e3b29416bbffc1269bf6e82671f160; O7 has new ones; v1.482: 108925a9c8854f48e02e3a23c74874ec, houses e617ee95...; after step 3: bea5ade9e0a6e9bd6a3e7a44c757e20f, houses 7bf0b321...; after step 4: 46589f8014f36d5c108d0e5b001b7431, houses 2ec381c5...). Steps 3 to 7 and 9 each change them, on purpose; write the new ones in the step's notes. Step 8: only the words of screens may change, not the game's.
**Tests whose expectations change:** 3: trades, carrying, carry_order, carts, direct, market, limits, records. 4: origins, goods_destination, chain, mule_locks, trades. 5: works, chain, boatyard. 6: works_carry, site_goods, breakwall, docks, piazza_open. 7: haul, routes, land_roads, trade_post, outposts, voyages. 8: carrying, carry_order, live_arrows, why. A changed expectation needs its reason in the test's own line.

## 8. Writers of the stock (step 2)
field_harbour.gd 639, 2719, 3871, 3876, 4302; field_daily.gd 362, 456, 1161, 2510; trades.gd 195-209; trade_post.gd 111, 131; plot_field.gd 1624, 1650, 2501, 2514, 2522, 2780, 2795, 2802, 2812, 2820, 2975; play.gd 323; boatyard.gd 86; voyages.gd 79, 125; outposts.gd 77; routes.gd 245, 415; coin.gd 120-126; quay_tool.gd 502; lime.gd 69-71; works.gd 98, 105; terrace_tool.gd 194, 436; salting.gd (O7, `take`). Look again after merging O7 and O13.

## 9. Risks, and what to do
1. **Too few carriers, so shortage and hunger (the biggest).** The hidden second and third working day of each mule goes. A town with few free families is short already today, and the sum hides it. Do: food always first (3); families carry their own (1, 2); no idle mules (4); who needs it fetches it (5); makers rest when the heap is full. Tell him in one line, "12 crates wait: too few porters", with where. If the scripted game still falls behind: first a mule's part loads, then a second mule in the small stable; write it down for Adam.
2. **Building stands still.** Rule 5, rule 3's guard, the price set aside at once so nothing else eats it. A test: a town with no porter and no mule finishes an upgrade and a new home.
3. **Two things wait for each other** (kiln needs wood, wood waits behind the kiln's lime). Set aside only what is really there; never half an order for more than one site at once.
4. **Freezes.** Plans in pieces (pace.gd), one town a picture (`_live_plans_ahead` 2323). `look_ahead` doubles every cost: it runs only while a good's arrows are open, in its own few ms a picture, and stops when they close. No moment over 5 ms: a step may stop after a number of sendings and go on in the next picture at the same game hour.
5. **More figures than the PC can draw.** About 100 may be on the road at once in a large town. Counted always; drawn near him; far ones not. Count draw calls and figures in the window, not headless.
6. **A crate lost or doubled** at the seam between sum and live while only some goods are live. One good has one book: never both. The count test runs for every good from step 1 on, live or not.
7. **The two woods.** Step 3 names firewood "fuel" in every live place and never "wood"; a test looks for "wood" on a stall.
8. **Steps 5 to 7 clash when merged.** Hooks of one line each, in the same agreed place in `live_plan` and `_live_hours` (O7's), laid empty by step 4's helper (DONE).
9. **A town with no porter left goes hungry** (seen in step 4's scripted game, days 36 to 41: the last plain families became sellers before the first mule stable). Step 9: look at it first; it may be the scripted player's order (stable before osteria and clothing stall), or a guard "a town of 40 families keeps two carriers".
10. **A step gets too big** (4, 6, 7 are the likely ones): split by good or by kind of site, commit what is whole, hand over at 250,000 tokens. If one way fails three times, take another; never drop the job.
- O14 (salt pans) is in: the salt worker is a stored maker like the others (salt_pans.gd, trades.json); step 4 took his salt along (landing house#salt). O16's looks are on branch wt-wood, notes in $S/wood/NOTES.md.
- Steps 5, 6 and 7 (28 Dec): built and joined on wt-live. At work: 8, and the speed of the live day. Then the fresh reviewer, then 9.
- Step 8, the speed and the balance (28 Dec): built and joined on wt-live, all checks passed. At work: the fresh reviewer; a timing on Adam's PC is asked for. Then 9: mend what the reviewer found, tune, publish.
