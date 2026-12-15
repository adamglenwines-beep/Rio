# Live goods run: the plan and checklist (agreed with Adam, 15 Dec 2026)

This file is the whole brief for the next Claude Code run. Every session reads it, does the next unticked chunk,
ticks it off here, and carries on. Adam agreed the aim in a chat on 15 Dec 2026. Anything marked "Claude's pick" is a
detail Adam has not checked; list those in the handoff.

Live when this was written: v1.217 · Country cottages. Fetch first and build on the newest `godot-v1`.

## What Adam wants
- **Goods that are truly live.** A fish is in one place at a time: the fishing house, a carrier's load, the store
  house, the stall, or a family's larder. A family cannot have eaten a fish that is still on a mule.
- **Start with fish only.** He plays it, then decides whether the other goods follow.
- **A small larder in each home**, so one late mule does not leave a family hungry.
- **Numbers that move with the goods** along the lanes, so he can watch them being carried.
- **Arrows he can read**: along the lanes used, side by side, never on top of each other, coloured by how quick the
  trip is.

## Rules for the run
The same as `claude/carrying-and-markets-plan.md`, `claude/follow-on-run-plan.md` and `claude/run-plan.md`
(Setup / Checking / Publishing / REVIEW.md). Unattended: take the most reasonable reading and note it in
`PROGRESS.md`. Each chunk is its own published version. Every number in data; rules apart from drawing; never leave
half a chunk on `godot-v1` or `main`. Read `CLAUDE.md`, `DESIGN.md`, `godot/README.md`, the newest handoff and
`claude/speed-review.md` first. Update `DESIGN.md` where a decision changes.

- **Only fish goes live in this run.** Do not move any other food, workshops, stone, wood or boat routes over.
- **But the rules for people, mules and carts are written once, for every good** (Adam, 16 Dec): the load sizes, the
  space each good takes, full loads, who does what in a home, walking on piers. Nothing in them may say "fish". Goods
  that are not live yet already follow the load sizes, spaces and full loads wherever their trips are drawn (Movers).
  Their amounts still come from the old daily sum until each one goes live.
- Old branches called `run/L1` to `run/L4` may exist from 12 Dec. Name this run's branches `run/live-L1` and so on.
- **No speed fixes from `claude/speed-review.md`.** Adam has not approved them yet. But do not make the pauses worse.
- The handoff says the save test already fails on two houses drawn a level apart. Do not count that as a new fault,
  and do not let it hide one.

**Started already:** most of L1 is on the side branch `claude/upbeat-hopper-k37mfu` (arrow rules, missing trips, new
pictures, tests). Build on it. Its arrows cannot be read yet: the heads are barely wider than the line and the two
directions look like one band. The picture run hung only because `--play` was missing. This works in a cloud session in
under 10 minutes (Godot 4.7.2); keep the slash at the end of the folder, and add this to `claude/engine-facts.md`:
`xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 -- --play --freshstart --freshquiet --arrowshots=/tmp/arr/`

## How it works today (read from the code at v1.217)
- `Trades.work` (`scripts/trades.gd`) settles a whole day in one sum: catch, carrying, stalls, who is fed. It runs
  inside `_households_turn` (`scripts/plot_field.gd`), so it runs on every redraw, not just once a day. The day's
  stock changes are made in `_play_tick` when rent day falls due.
- `Carrying` (`scripts/carrying.gd`) is a daily allowance of work for porters, mules and carts. The hour a load
  arrives does not exist.
- `Movers` (`scripts/movers.gd`, `scripts/movers_view.gd`) acts out trips afterwards as plain blocks, off by default.
  It draws store house to stall, but not maker to store house.
- `Track` (`scripts/track.gd`, `scripts/track_view.gd`, and `track_facts` in `scripts/plot_field.gd`) draws the marks
  and arrows for one good.

## The order
L1 arrows and pictures (every good). L1b plain numbers and the food panel. L2 the live rules. L3 the harbour. L4 breakwalls. L5 see it happen. L6 test it
and turn it on. L2, L3 and L5 stay behind a switch that is **off** until L6. L1, L1b and L4 are useful by themselves.

---

- [ ] **L1 · Arrows you can read, and a fish picture that only means fish**
  - **Missing trips.** For goods sold from stalls (fish, shellfish, anchovies, tuna, lemons, wine, clothing, pottery,
    bread, oil), draw the maker's house to the store house. Today only stored goods such as stone get this arrow.
    `Trades.work` keeps only totals per store, so it must also remember each trip: from which house, to which store
    house or stall, and how many.
  - **Wrong start.** With no store house in reach, goods go straight to a stall, but the arrow starts at the
    *seller's* home (`st.seller` in `track_facts`). Start it at the house that made the goods.
  - **Workshops.** Draw the store house to each workshop for what it used that day, such as clay to the potter.
  - **Follow the lanes.** Arrows keep to the lanes and paving really used. Adam says this matters most. No free curves.
  - **Routes with a shared destination feed into each other like tributaries into a river.** Three fishing houses' thin
    lines run along their own lanes, meet, and become one thicker arrow to the store house. The other way round, one
    arrow splits where the ways part.
  - **No numbers on the arrows** (Adam). An arrow only shows the way and the direction. Remove the amount drawn on it
    today. Amounts belong to the goods: on the marks at houses, store houses and stalls, and from L5 on each load as
    it moves.
  - **Side by side.** Arrows going opposite ways on one stretch sit next to each other, each to the left of its own
    direction of travel. A lane is 3 m wide, so keep both inside it. This must hold round bends and at junctions.
  - **The look** (Adam, 16 Dec, after Corsair Cove; pictures `docs/progress/live-goods/arrow-look-green.jpg` and
    `arrow-look-yellow.jpg`; match them):
    - A thin bright line with a pale edge and a faint dark outline, so it shows on stone, grass and water. A makers' own
      line is thinner, a joined one a little thicker. Keep both directions with a clear gap inside the 3 m lane.
    - Small dark chevrons all along it, pointing the way the goods go, and one large arrowhead at the end, much wider
      than the line. The direction must be plain at once from a normal playing height and from high up.
    - The store house, stalls and workshops in use get a soft white outline.
  - **The colour says how quick the trip is** (Adam: "green yellow red please"): **green quick, yellow slow, red very
    slow.** It is measured on the way really walked, climbing included, one way. Start with green up to 80 effort, yellow
    up to 160, red beyond (reach is 220); numbers in data, Claude's pick. A joined stretch takes the average of its
    trips, weighted by how much each carries; each maker's own line keeps its own colour (Claude's pick). From L2 use
    the real trip time for live goods, and from L3 count the rowing ashore too.
    - A red **line** means a very slow trip. A red **number** means something is wrong (L1b). Stuck goods have no line.
    - The building's card says it in words, such as "Fish to the store house: slow, a long walk with steps".
  - **Pictures.** The fish picture is used only for fish. Food on the top bar gets its own picture (Adam: a
    fish, a lemon and wine together, so it must still look different from the plain fish picture at bar size), and salted fish gets its own. Check everywhere the old one is used: `track.json`
    icons, `ui.json`, the Production screen, the Map panel. Leave what right-clicking food does as it is, and ask
    Adam in the handoff.
  - *Done when* a rule test covers maker to store, maker straight to stall, workshop inputs, three lines joining and
    two ways on one lane, and a quick, a slow and a very slow trip; and pictures from the game show Porto Vecchio's fish with an arrow in and an arrow out, side
    by side and readable, from a normal playing height.

- [ ] **L1b · One picture, one number; and a simpler food panel** (Adam, 16 Dec; not behind the switch)
  - **Marks on the map**, as Foundation does it: the good's picture and **one number, how many are there right now**.
    No words. "3 side by side, each: makes 12 a day" and "30 sold, 0 left" both go. Today's words (made a day, sold
    today, held by the town) move to the building's card, shown on a click.
    - Places close together still share one picture, with their numbers added up.
    - No in and out arrows or signs on the marks (Adam said skip them). A workshop shows the number of the good being
      tracked: clay at the potter when clay is shown, pots when pottery is shown.
    - **A red 0 means something is wrong** (Adam), for example a fisher not fishing because there is no boat, or a stall
      nobody carries to. A plain 0 is normal: sold out, or waiting. The reason is on the card. Red takes over from
      orange as the trouble colour everywhere in this view, stuck loads too (Claude's pick).
    - Stored goods (stone, wood, clay and so on) show their real count now. Goods still on the old daily sum show what
      was left when the day was settled, often 0; that is expected until each goes live.
  - **The food panel** (the one that opens under food on the top bar). The top bar itself does not change: food keeps its
    percentage. The long text goes. In order:
    1. "Food", then "N families have", then "N families need" in red (left out when it is 0). A family "has" food when it
       gets every kind its level asks for (Claude's pick).
    2. Each food as its picture and the number the town has right now, in two columns. No names; the name shows on hover.
    3. A food is hidden until **any of the player's towns has made it or brought it in**; after that it always shows, at
       0 too. This is saved. For an old save, work it out from the records and stock.
    4. The production graph button and the "Right-click: show it on the map" line stay as they are.
  - **Only the food panel changes.** Water, firewood, faith, stone and the others stay; Adam may revise them later.
  - *Done when* a rule test covers the shared number, a plain and a red 0, and a food appearing for the first time and
    staying after a save and load; and pictures show the marks, and the panel with no, some and all foods.

- [ ] **L2 · Live fish: the rules** (built and tested, switch off)
  - New rules file, no drawing. One switch, `live_fish`, in data, with a flag and one Test tools entry. With it off,
    the game is exactly as before.
  - **The catch lands where the boat parks** (Adam), not at the house: on its ramp, or ashore from its mooring (berths
    come in L3). It is carried from there. The family keeps its own share first, as now (`own_quiet`).
  - **Boats go out and come home earlier** (Adam): out at about 4:00, home between about 12:00 and 14:30, spread out.
    Today they leave at about 8:15 and are home between about 15:00 and 17:40, too late to carry and sell. The trip now
    starts in the night before, across the turn of the day; anchovy boats already cross it (`night_boats`). Anchovy
    boats keep their own hours. This applies only with the switch on, so that off matches v1.217.
  - **A load is a real thing**: the good, how many, who carries it, where from, where to, the way it takes, and when it
    left. Fish comes off the source when the load leaves and goes on to the next place when it arrives.
  - **Carriers are shared with the old daily sum.** Work done for live fish comes off the same day's allowance in
    `Carrying`. Never spend it twice, and never carry one fish both ways. Keep the present rules: own hands, locked
    mules, food first, carts only where there are no steps, the changeover at the store house.
  - **Loads for one trip** (Adam; in data): a person **3**, a mule **8**, a cart **20**. Change `per_trip` in `movers.json`
    too, so every good is drawn with the same loads. A carrier is busy until it is back. Speeds start from
    `movers.json`. The daily carrying allowances in `carrying.json` stay as they are.
  - **Stone takes 2 spaces** (Adam), every other good 1, in a table in data. So a person carries 1 stone at most, a mule
    4, a cart 10. This is for loads on land; boats' holds do not change (Claude's reading).
  - **Mules and carts try not to leave part full** (Adam: in Foundation it drove him mad when someone crossed the map for
    1 of 5). They wait where they load, and leave when the first of these is true (the list is Claude's pick):
    - they are full (or the next piece does not fit);
    - no more of that good is expected there today;
    - they have waited the longest allowed time (start at 1 game hour, in data);
    - the stall they serve is empty and families are waiting.
    While waiting they may top up from another boat or house close by that is going the same way. When choosing a job,
    prefer a fuller load over a nearer small one. People on foot do not wait: person 1 takes 3, then the 2 left over.
  - **The stall** sells only what it holds. The daily selling cap per market still applies.
  - **Who does what in a home** (Adam, 15 Dec; this replaces the older rule that the second adult carries the catch).
    Every household is **2 adults and 2 children**, with no exceptions for now. Children do not work, carry or shop.
    - **Person 1 works**: gets the good, carries it to the drop-off (the store house in reach, else straight to the
      stall), and goes home.
    - **Person 2 runs the home**: fetches water, and walks to the stalls and back with what the family needs.
    - In a plain home person 1 is a porter for the town, or sells at a stall. Person 2 is never a second porter.
    - **In this run only fish is live.** So: in a fishing house, person 1 fishes, then carries the catch when the boat
      lands. In every home that does not fish, person 2 walks the fish home. Keep the water trips as they are.
    - A person on foot carries **3** at a time (Adam; in data), person 1 and porters alike. So a gozzo's 5 fish take two
      trips, and how close the boat lands to the drop-off matters.
    - Mules and porters may collect from the maker's house as today, in the present carrying order.
    - Write the rules for person 1 and person 2 so other trades can use them later without being rewritten.
  - **Families walk their fish home** (Adam), one trip a day (Adam).
    - The shopper leaves only when the larder has room and the stall in reach holds fish not already spoken for. The
      fish is set aside when they leave, so nobody walks to an empty stall.
    - The fish leaves the stall when they pick it up, and is in the larder only when they get home.
    - If nothing is in stock, they wait at home and go when some arrives. First to set out is first served.
    - A fishing family eats its own fish, so its person 2 does no fish shopping.
    - Shopping does not use up the town's carrying work, so porters carry as much as today.
    - Reach to the stall stays as it is. A shopper out when a lane is deleted finishes the trip, like any load.
  - **The larder.** Each family keeps up to one day's food at home (number in data). It eats from the larder, and
    the shopper fills it again. A family is hungry only when its meal comes due and both are empty. A new family starts
    with a full larder. The larder must not count as a second kind of food on the same day, and must not let a level
    2 or 3 family skip the kinds it needs.
  - **Spoiling.** Fish stays fresh until the **end of the day after it is landed** (Adam agreed), wherever it is: so a
    poor harbour means late fish, not wasted fish. Oldest is sold first. Fish still on the road at dusk finishes its
    trip. Fish in a larder is fine until that family's next meal (Claude's pick).
  - **The other foods stay on the old daily sum.** The two must join cleanly: a family fed by live fish is not fed
    again as if it had none, and no fish is counted in both. Say in `DESIGN.md` how they join.
  - **Everything else that touches fish** takes only what is truly there at that moment: sales at the maker's door in a
    new town, the salting works' share, boat and land routes, the trade post. Tuna moves with fish, since it has the
    same house and stall (Claude's pick; if that proves messy, leave tuna on the old sum and say so).
  - **Lanes and buildings changing during the day** (Adam asked about this):
    - A load already on its way **finishes its trip along the way it set out on**, even if that lane has just been
      deleted. Nothing vanishes and nothing waits for tomorrow.
    - Loads that have not left use the new lanes straight away.
    - If no way is left, the fish waits where it is, marked as stuck in red with the reason on its card. If a lane is drawn
      again the same day, it goes.
    - If the store house or stall a load is going to is removed, the load goes to the nearest other one in reach, else
      back where it came from.
    - If the house it came from is gone or changes function, the load still arrives. A shopper whose home is gone puts
      the fish back on the stall.
  - **A redraw must not touch live fish.** `refresh()` runs many times a day; it must never restart the day, feed
    anyone twice or move a load.
  - **Saving.** Loads on the road, fish in each place and larders are saved and come back the same. Old saves open:
    they start with full larders and no loads out.
  - **Speed of the game.** Right at paused, slow and fast, and through the short night. The same game must give the
    same result at slow and fast.
  - **Cost.** Work only when something happens (a load leaves or arrives, a family eats), not every family every frame.
    Remember ways already found until the lanes change. No new whole redraws.
  - *Done when* a test counts every fish over 30 days (caught = eaten + spoiled + shipped + salted + still somewhere,
    to the last fish), and there are tests for each lane and building case above, a save in the middle of a trip,
    slow against fast, and the switch off matching v1.217.

- [ ] **L3 · The harbour matters** (still behind the switch)
  - Adam's idea, from his drawing: where you park boats and how you build the harbour decides how much walking there is.
    Three ways to park, worst to best:
    1. **At anchor** (free). The catch is rowed ashore first, which takes time (in data), then carried.
    2. **On a boat ramp.** One boat a ramp. No rowing; carried from the top of the ramp.
    3. **At a berth** on a dock or pier. Carried along the deck. A well-placed dock has a store house right beside it,
       so trips are very short, and a mule or cart can load at the boat and empty several boats in one trip.
  - **Fishing boats may use berths.** Today they never do. Trading and outpost boats have first claim, so no route that
    works now starts to wait; fishing boats take the berths left over (Claude's pick). The water depth rule holds.
  - **The game picks each boat's parking spot**: the free one, in landing reach of its house, with the quickest way to a
    drop-off. It is worked out again when a dock, pier, ramp, store house or lane changes, never while a boat is out. The
    player choosing is for later.
  - **Boats never go through a dock or pier** (Adam). They moor **against** it, alongside, and sail round it, as in real
    life. This holds for every boat: fishing, anchovy, route, outpost, founding and the trading ship, from leaving the
    berth to coming back. Today route boats steer round drawn piers (`SeaLanes.set_blocks`), but fishing and
    anchovy boats sail a straight line that only looks out for the fixed dock (`_by_dock` checks `dock`, not `pier`), so
    they can cross a drawn pier. Give them a way round too, and do this with the live fish switch on or off. If there is no way out, say so on the
    house's card; never draw a boat through the deck.
  - **People, mules and carts walk along docks and piers** (Adam), on the deck, from any lane the pier joins; carts only
    where there are no steps. Nobody walks on water or cuts a corner between two piers.
  - **The dockhouse is a drop-off**, as it is already a store in the rules.
  - Remove the present loss of a fish for a house with no dock near (`feeds_no_dock`) while the switch is on: the longer
    carry is now the cost (Claude's pick).
  - The boat is drawn where it parks. A click on a fishing house says where its boat parks and how far the drop-off is.
  - *Done when* no boat crosses a deck in a 10 day test of a town with two piers side by side; and a test and pictures
    show the same three fishing houses with anchored boats, with ramps, and with a dock
    beside a store house, with the hour the last fish reaches the store in each; and the dock is clearly the quickest.

- [ ] **L4 · Draw a stone breakwall** (a placeholder; not behind the switch)
  - Adam: "add drawing stone breakwalls into game, this will be just grey box placeholder for now". A new Breakwall tool
    in the Build menu's harbour group. Background: `godot/scripts/piers.gd` (reuse its drawing) and
    `godot/scripts/breakwater.gd` (the old scene's model; not needed now).
  - **Looks:** plain grey boxes, from the sea bed to about 1.5 m above the water and about 4 m wide. No boulders yet.
  - **Drawing** (Claude's picks): click a start on the shore or on a breakwall already there, then click each corner, so
    it can have several straight runs such as an L. Enter or a right-click finishes, Backspace takes a point back, Esc
    gives up. The preview is white where it may go and red where it may not, with the reason.
  - **Boats go round it**, like a pier. It may not run through a pier, dock, ramp or building, and may not shut a harbour
    in: boats must keep a way to the open sea.
  - No berths on it, and nobody walks on it for now. It costs stone by its length, number in data (Claude's pick: 2
    stone for every 2.4 m). It can be deleted, with the usual part refund. It is saved and loads.
  - **Not now:** calm water behind the wall, and boats unloading faster there. That is a later rule
    (Adam's harbour notes, 14 Dec).
  - *Done when* an L-shaped wall is drawn by real clicks in a test, every kind of boat sails round it, a wall that would
    shut the harbour is refused with its reason, and it survives a save and load.

- [ ] **L5 · See it happen** (still behind the switch)
  - While fish is shown on the map, each load on its way has the fish picture and its number above the carrier, and
    they move together along the lane. Someone walking back empty has no number.
  - These carriers show whenever fish is tracked, even with Movers off. With Movers on, no trip is drawn twice. Plain
    blocks are fine for now.
  - **Marks say what is true now**, as a picture and one number (see L1b): the landing place, the store house and the
    stall each show the fish there at this moment, and the food panel's fish number is live too. For example, three
    boats land 30: boats 30, store 0, stall 0; later boats 6, store 16, stall 8. The same fish never shows in two places.
  - **The number travels with the goods** (Adam). At any moment a load's number may be on the first, second, third or
    last stretch of its arrow. The arrow itself never carries a number.
  - Shoppers show too, walking home with a 1. Draw them smaller or quieter than the mules and carts, so dozens of them
    do not hide the big loads (Claude's pick).
  - A family's card says how many meals are in its larder, and where its last meal came from.
  - The Production screen's fish graph and the top bar's food figure agree with the live counts.
  - Keep it readable: when loads are close together, join their numbers or lift them apart.
  - *Done when* pictures at several hours of one day show a load leaving the boat, the store house going up
    when it arrives, a load leaving for the stall, and the stall going up, with every number adding up.

- [ ] **L6 · Test it, tune it, turn it on**
  - Play the same scripted games with the switch off and on: one town, two towns, three towns, 30 days each. Report
    side by side: families fed, hungry families, fish spoiled, approval, coin, and the hour fish reaches the stall.
  - Aim: a town laid out sensibly does about as well as before. A badly laid out one (far store house, no mules) does
    worse, and the player can see why. Tune loads, speeds and the larder in data.
  - Measure time per frame and the end-of-day pause, off and on, in the three-town game, plus a stress test with about
    250 loads and shoppers out. Aims: under 1 ms a frame of script more in the three-town game, and the end-of-day pause no more
    than 5% longer. These are cloud numbers, so say so. Add live fish as a named part in the freeze log, so Adam's own
    PC can be measured.
  - Turn the switch **on** only if every fish is accounted for and the tests pass. If not, leave it off, publish, and
    say plainly what is wrong.

---

## Agreed for later goods (do not build in this run)
- Person 1 of a woodcutter, quarry, lemon or other house spends the day getting the good, carrying it to the drop-off
  and walking home. **Distance costs work**: a far drop-off means less made, so a near store house pays off (Adam: "I
  like it").
- Mules and porters can collect from the maker, so person 1 keeps working (Adam: "good").
- Person 2 may visit several stalls in one trip (Adam: "yes").
- **Mixed loads** (Adam, flagged for later): people, mules and carts may carry several goods on one trip, for example 1
  fish, 1 lemon, 1 stone and 10 wood. Build the load in L2 as a list of goods, even though it only ever holds fish now.
- Maybe: one food stall selling several foods (two kinds of fish and lemons, say), so it is one stop. To be decided by
  play testing, and possibly by Claude crunching the numbers (Adam).

---

## End
**Stop after L6.** Do not start the next food. Adam wants to play it first.

Write a handoff in `claude/` and ask Adam to copy it to the project: what was done, what got worse, the side by side
tables, and tick-box questions in plain words with pictures, including:
- Is live fish fun, and does it feel fair?
- Is one day in the larder right?
- Do mules and carts wait too long, or still leave too empty?
- Breakwalls: are the size, the cost and the way of drawing right? Should calm water behind them come next?
- Does the harbour matter enough, and should he choose where each boat parks?
- Do the walks home work: is it clear who is shopping, and do far houses suffer too much or not enough?
- What should right-clicking food do: show fish as now, open a short list of foods, or nothing?
- Which goods next: the other foods, workshops, stone and building materials, or boats?
- Roughly how many chunks the rest would take, now that fish is done.
- Every "Claude's pick" above.
