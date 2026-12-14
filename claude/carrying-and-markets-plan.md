# Carrying and markets run: the plan and checklist (agreed with Adam, 14 Dec 2026)

This file is the whole brief for the next Claude Code run. Every session reads it, does the next unticked chunk,
ticks it off here, and carries on. Adam agreed it in two chats on 14 Dec 2026 (markets; mules and carts). Every
choice is his unless marked "Claude's pick" or "Claude's reading".

**Start only when the build that was running on 14 Dec has finished** (the newest handoff in `claude/` says so).
Fetch first and build on the newest `godot-v1`. Live when this was written: v1.170 · Supply, demand and the chain.

## Rules for the run
The same as `claude/follow-on-run-plan.md` and `claude/run-plan.md` (Setup / Checking / Publishing / REVIEW.md):
unattended; take the most reasonable reading and note it in `PROGRESS.md`; each chunk is its own published version;
the fresh-start game and the save test keep passing; every number in data; rules apart from drawing; never leave
half a chunk on `godot-v1` or `main`. Read `CLAUDE.md`, `DESIGN.md`, `godot/README.md`, the newest handoff,
`claude/game-framework.md` and `claude/town-levels.md` first. Read how each thing is coded today before changing it
(the chats that agreed this did not read the code for stalls, store houses or boat routes).

Where a change alters a design decision, update `DESIGN.md` (and `claude/town-levels.md` for B3).

## The order (Adam's)
1. **A · Market rules** (two small jobs: build now).
2. **B · Piazzettas and second wells** (the second, bigger step).
3. **C · Mules.**
4. **D · Carts and cart roads.**

If part B's drawing and flattening is still not right after three goes, leave what works behind a Test tools
switch, say so in `REVIEW.md`, and go on to C and D. Do not let B stop the run.

---

## Part A · Market rules

- [ ] **A1 · Daily selling cap per good, per market.**
  Each market has a list of goods with one whole number each: the most it may sell in a day.
  Blank = no limit (as now). Zero = that good is not sold at this market at all. No percentages, no fractions.
  What is not sold stays in the store house, so a boat route can take it.
  Adam's example: Town B grows lemons and should send about 90% to Town A, which is short of varied food. He sets
  Town B's lemons to 2 a day; the rest waits in the store house for the boat to Town A.
  Set from the market's own card (icons and numbers, in the card style, not a wall of text). Saved with the game.
  Today a market is a town's piazza and its stalls; after part B each piazzetta is a market with its own list.
  *Done when* a test shows a capped good selling no more than its cap, a zero good not selling, a blank good
  selling as before, and the unsold goods leaving on a boat route.

- [ ] **A2 · Direct selling from the producer's door, lowest town level only.**
  In a town at the lowest town level, families get a good straight from the producer's house (fish from the
  fishing house, and so on). No stall is needed for it. Once the town is past the lowest level, goods are sold at
  market exactly as now. This reverses Adam's earlier lean against door-to-door selling, for the lowest level only.
  Claude's reading: while this applies, reach is measured from the producer's house.
  *Done when* a new one-well town with a fishing house and no fish stall feeds its neighbours, and the same town
  one level up needs the stall again.

**Left out on purpose (do not build):** the reason on the house card for a capped good ("lemons held for
shipping"); "sent away by boat" / "arrived by boat" lines on the production screens.

---

## Part B · Piazzettas and second wells

A town is defined by its **water source**, not its market: each well on a spring founds a town (as built, W1).
That frees markets: one town may have its main piazza market plus markets on piazzettas. A piazzetta is not a town.

- [ ] **B1 · Draw a piazzetta.**
  A new tool: draw a small square anywhere, Manor Lords marketplace style. The game flattens the ground and charges
  stone, as the main piazza does (L1 levelling), with retaining walls on every cut edge (issue 1 must stay fixed).
  It belongs to a town by the rule placed things already use. Plots line its edges as they do the main piazza
  (v1.169). New roads and piazzettas go round existing houses: never cut, move or downgrade a house (issue 12:
  a replan once lost house levels; add a test that house levels survive drawing a piazzetta beside them).
  *Done when* a piazzetta drawn on flat ground and one on a slope are level, walled, paid for and lined by plots,
  with pictures of both in the review entry.

- [ ] **B2 · Markets on piazzettas.**
  Stalls can stand on a piazzetta as well as on the main piazza. Each piazzetta is a market of its town: its own
  A1 list, its own reach (measured from the piazzetta), fed from the store house like any stall.
  Stalls are placed by hand, as today. No automatic set-up.
  *Done when* hilltop houses out of reach of the main piazza are fed by a stall on a piazzetta near them.

- [ ] **B3 · Piazzetta area counts for town level.**
  The town level's piazza requirement uses the **total** area of the town's main piazza, its piazzettas and any
  second-well piazza (B4), not only the single largest piazza. Update `claude/town-levels.md` and `DESIGN.md`.
  *Done when* the town card shows the total and a test shows a piazzetta lifting a town over a threshold.

- [ ] **B4 · A second spring near a town: Adam chooses each time.**
  When a well is placed on a spring near an existing town, the game asks: found a **new town**, or make it a
  **second well for** the nearby town. Asked every time, no default remembered. "Near" is a distance in data
  (Claude's pick; springs sit 31 to 54 m apart on Giannutri and Palmaria, 126 m on Capraia, so those two islands
  must get the question and Capraia's two must not).
  A second well for the same town **gets its own piazza, and that piazza's area counts towards the town level
  total** (Adam, 14 Dec). It gives water reach from where it stands. It does not make a new purse, name or book.
  *Done when* both answers work on Giannutri's closest pair of springs, and saving and loading keeps the choice.

**Left out on purpose (do not build):** redrawing the original piazza with the drawing tool; percentages, prices,
new stall artwork; automatic stall set-up.

Why this is wanted: `towns.json` gives every piazza a 9.5 m radius (about 283 m²) and lists 11 kinds of stall;
on a rough estimate about 9 fit, so one piazza is nearly full once most goods exist.

---

## Part C · Mules

Today (`godot/data/carrying.json`, `godot/scripts/carrying.gd`): 3 mules per stable, one town-wide pool, used
before porters; no locks and no carrying order.

- [ ] **C1 · Pool plus locks.**
  Mules roam to any job by default (as now). The player can **lock a mule to one building** (a store house, a
  quarry, any building that sends or receives goods), as Manor Lords does with oxen. A locked mule carries only
  that building's goods, in or out, and nothing else, even when idle. Lock and unlock from the building's card and
  see it on the stable's card. One building only: no locking to a whole chain.
  The production chain screen's blue storage boxes keep showing mules as "X of Y busy"; locked mules count there.
  Adam's example: in Porto Vecchio, fish and shellfish sat in the store house "waiting for a carrier" because wood
  took the day's carrying first. One mule locked to the store house fixes that.
  *Done when* a test repeats that shortage, locks one mule to the store house, and the fish reaches the stalls.

- [ ] **C2 · A fixed carrying order.**
  Roaming carriers take jobs in this order: **food to stalls first, then building materials, then everything
  else.** No setting for the player. Claude's reading: the order covers the whole shared pool (roaming mules and
  porters), and yesterday's waiting stored goods no longer jump ahead of today's food.
  *Done when* a test with too little carrying shows food delivered, then building sites, then the rest waiting.

---

## Part D · Carts and cart roads

Today: 1 cart per cart shed, used before mules, only along a way with no steps from end to end (`cart_grade` 0.2).
Steps end up on most lanes, so carts are rarely useful. Between towns there are boat routes and, since C3, land
routes; a land route ignores lanes and roads and never uses a cart (see D3).

- [ ] **D1 · A cart road the player draws on purpose.**
  A second road tool beside the lane tool. A cart road never gets steps. It is refused where the ground is too
  steep, on **two** checks (Adam: "exactly the way it is" on the maps):
  - the road's own climb is more than 1 m per 5 m along (0.2); or
  - the hillside it sits on is steeper than 0.35.
  So on hillside up to 0.2 it can run any way; from 0.2 to 0.35 only across the slope; steeper, not at all. No
  ledges are cut into steep hillsides. It may smooth small bumps (about a 5 m smoothing) and no more.
  While drawing, a stretch that breaks a check turns **red** and is refused (as docks do in deep water). While the
  tool is picked the ground is **shaded** green / amber / red by the hillside rule, so the player sees where a cart
  road could ever go. Same width and cost as a lane for now. Normal lanes keep their automatic steps, and a lane
  that happens to have no steps still carries carts, as today.
  The numbers and the method are in `tools/island/cart_road_map.py`, which made Adam's maps (he called them
  "perfect"). Its results are the test: on bare Capraia a cart road joins Porto Vecchio and Cala del Ceppo
  (about 152 m down the east shore, never above about 5 m), and on Giannutri it joins Cala dello Spalmatoio and
  Cala Maestra (about 78 m); on Palmaria Terrizzo and Pozzale cannot be joined (one pinch on the east shore).
  *Done when* the tool draws the Capraia road through the mouse path, refuses a road straight up the hill behind
  Porto Vecchio, and the shading matches the script's green / amber / red shares within a few per cent
  (Capraia 10 / 14 / 76, Giannutri 34 / 14 / 53, Palmaria 29 / 19 / 53).

- [ ] **D2 · The store house is the changeover.**
  A delivery may go part of the way by cart and part by mule or porter, changing over at a **store house**. Today a
  cart must run the whole way or stand idle. Adam's example: on Capraia no cart can reach either quarry or either
  wood, so mules bring stone and wood down to a store house on the coastal strip and carts take it on from there.
  *Done when* a test shows stone going quarry → store house by mule and store house → building site by cart, and
  the cart shed's card counts those trips.

- [ ] **D3 · Land routes between towns use the roads and the carts.**
  What exists today (read on 14 Dec at v1.170: `routes.gd`, `haul.gd`, `data/haul.json`, `plot_field.gd` near
  `land_effort_between` and the route panel): a route can already go **by land** between two towns on one island
  (`opts.land`). It has no boat and no upkeep, runs every day, cannot carry coin, and moves what the sending town's
  carriers can take (`Haul.overland` → `Carrying.move`). The panel already shows "By land: … By sea: …" and lets
  the player choose. But the land way is worked out over **open ground** on a 25 m grid, every metre counted 2.5
  times as rough going plus the climb (`land_map`, `rough`, `cell`): it ignores lanes and cart roads altogether,
  and it is carried by mules or porters only, never by cart (`by_land` and `overland` pass no cart effort).
  The change:
  - A land route follows the **drawn lanes and cart roads** where they join the two ends (store house to store
    house when the route names stores, as K3 routes do). Road metres are not counted as rough going. Open ground is
    still allowed where there is no road, at today's rough rate, so existing saves and routes keep working.
  - Where a cart road joins the two ends without a break, the route goes **by cart** (carts first, as within a
    town), and a D2 changeover at a store house is allowed part-way.
  - The panel's "By land" line says who carries (cart, mule or porter) and uses the same effort the day's carrying
    will use, so the comparison with the sea stays honest. Sea stays much the better choice for anything long or
    over rough ground.
  - The 25 m grid is too coarse for a 150 m road on Capraia: use the lane network for the road part, and keep the
    grid only for open ground.
  *Done when* in the fresh-start game Porto Vecchio sends stone to Cala del Ceppo by cart along a drawn cart road;
  the panel's "By land" line shows cart trips and fewer carrier-hours than before the road was drawn; the same
  route with the road broken falls back to mules; and an old save with a land route still loads and runs.

**Left out on purpose (do not build):** wider roads (Adam may widen all roads and paths later); cart roads cut into
steep hillsides; real cart, mule or people models (placeholder movers stay as they are, but should follow cart
roads and changeovers when Movers is on).

---

## End
A handoff in `claude/` (and ask Adam to copy it to the project): done, what got worse, what to tune next, and
tick-box questions for Adam, including: the "near" distance for B4; whether the carrying order should be his to
change per town after all; whether cart roads should cost more than lanes.
