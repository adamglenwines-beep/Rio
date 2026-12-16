# Live goods run: the plan and checklist (agreed with Adam, 15 Dec 2026)

This file is the whole brief for the next Claude Code run. Every session reads it, does the next unticked chunk,
ticks it off here, and carries straight on to the next, until every box is ticked. Adam agreed the aim in a chat on 15 Dec 2026. Anything marked "Claude's pick" is a
detail Adam has not checked; list those in the handoff.

**Adam is away for about 24 hours from the morning of 16 Dec and wants the whole list finished when he is back.** Do
not stop between chunks, do not ask him anything, and do not wait for a yes. He added chunks P1, U1, W1 and U2
that morning. See "Running unattended" below.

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
- **P1, U1, W1 and U2 are not about live goods**, but the same rules hold for them.
- Old branches called `run/L1` to `run/L4` may exist from 12 Dec. Name this run's branches `run/live-L1` and so on.
- **No speed fixes from `claude/speed-review.md`.** Adam has not approved them yet. But do not make the pauses worse.
- The handoff says the save test already fails on two houses drawn a level apart. Do not count that as a new fault,
  and do not let it hide one.

## Running unattended (16 Dec)
1. Do the chunks in the order below. Publish and tick off each one, push, and start the next at once.
2. **Three real tries.** If a chunk, or a part of one, still does not work, keep the part that does, leave the rest on
   its side branch, write `[part: why]` or `[skipped: why]` on its line here, and go on to the next chunk that does not
   need it. L3, L5 and L6 need L2. W1 needs L4, and only its fishing part needs L3. U2 needs U1 and the load rules from L2.
3. **Never wait on one command.** Give every game run a time limit (10 minutes for a picture run), in the foreground or
   checked often. If it prints nothing for 5 minutes, stop it and find out why. L1 lost hours to a run that hung.
4. Push the side branch at least every hour, and write in `PROGRESS.md` where you are. If the session is cut off, the
   next one reads this file, finds the half-done branch and carries on from there.
5. Nothing half done goes to `godot-v1` or `main`. Never force-push. Never delete Adam's saves or any branch.
6. If a published version turns out to be broken, mend it or put the last good one back as a **new** version before
   going on.
7. The run ends only when every box is ticked or marked, and the handoff at the bottom is written.
8. **Check this file for changes after every chunk** (Adam, 16 Dec). Adam adds and changes chunks while you work. When a
   chunk is finished, fetch `godot-v1` and read this whole file again before choosing the next one, and take new or
   changed chunks in the order the file now gives. Merge those changes in; never overwrite them with an older copy of
   this file. Check once more before ending the run.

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
1. **L1** arrows and pictures, for every good. 2. **L1b** plain numbers and the food panel.
3. **P1** plots suggested only when asked. 4. **L4** breakwalls. 5. **U1** scaffolding on upgrades.
6. **L2** the live fish rules. 7. **L3** the harbour. 8. **W1** calm water behind breakwalls. 9. **L5** see it happen.
10. **U2** upgrade materials carried to the house. 11. **L1c** redraw the arrows to match the approved picture (added by Adam
on the afternoon of 16 Dec). 12. **L6** test everything, tune it, turn live fish on.

The chunks are written in this order below. Jobs that stand alone come first, so they are safely out before the big one
starts. L2, L3, L5 and the fishing part of W1 stay behind the `live_fish` switch, which is **off** until L6. The rest are
useful by themselves.

---

- [x] **L1 · Arrows you can read, and a fish picture that only means fish**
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
    `arrow-look-yellow.jpg`; match them for the arrows, and `load-badges-adam.jpg` for the size of the numbers):
    - A thin bright line with a pale edge and a faint dark outline, so it shows on stone, grass and water. A makers' own
      line is thinner, a joined one a little thicker. Keep both directions with a clear gap inside the 3 m lane.
    - Small dark chevrons all along it, pointing the way the goods go, and one large arrowhead at the end, much wider
      than the line. The direction must be plain at once from a normal playing height and from high up.
    - The store house, stalls and workshops in use get a soft white outline.
  - **The colour says how quick the trip is** (Adam: "green yellow red please"): **green quick, yellow slow, red very
    slow.** It is measured on the way really walked, climbing included, one way. **Green under 120 effort, yellow
    120 to 180, red over 180** (Adam; reach is 220); numbers in data. A joined stretch takes the average of its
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

- [x] **L1b · One picture, one number; and a simpler food panel** (Adam, 16 Dec; not behind the switch)
  - **Marks on the map**, as Foundation does it: the good's picture and **one number, how many are there right now**.
    The badge looks like the ones in `docs/progress/live-goods/load-badges-adam.jpg`: easy to read from a normal height.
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

- [x] **P1 · Plots suggested only when asked** (Adam: "this sounds good. Can we add this in as a toggle?")
  - Today every road drawn makes the game suggest plots along all of it. New way: **drawing a road suggests nothing.**
    He then drags along the side of a road where he wants houses, and the game suggests plots for that stretch only.
  - A button "Suggest plots" with the plot tools. Press and drag along a lane or a piazza's edge; the stretch lights up
    on the side the mouse is on. Let go, and the plots appear there. They can be changed, merged, deleted and approved
    with the tools he has now.
  - A plain click suggests along that whole side between the two nearest junctions or lane ends (Claude's pick). Esc gives
    up. Dragging where there are suggestions already plans that stretch again, leaving his hand-changed ones alone. Picked
    suggestions can be deleted as now, and a "Clear suggestions" button removes all that are not approved (Claude's pick).
  - If nothing fits, say why in plain words, such as too steep, too far from water, or no room.
  - **Every present rule still holds** for the stretch: water line, steepness, sizes, shared walls, deleted ground,
    built and approved plots never moved.
  - **Remember the asked-for stretches** with the town and in the save. A lane moved or added nearby plans only those
    stretches again. Nothing new appears anywhere else.
  - **A toggle** in Test tools: "Suggest plots: when asked / along every road", starting at **when asked**. With "along
    every road" the game is as before. In an old save, suggestions not yet approved stay until he clears them.
  - Scripted games and tests that rely on plots appearing by themselves must ask for them, or use the old setting. Do
    not weaken a test to make it pass.
  - Drawing a road should now be quicker, because the planner has less to do. Skip the planning work that is not needed
    and write down the time for finishing a road before and after, in the three-town game.
  - *Done when* real clicks in a test draw a road with no plots, ask for one side of a stretch, get plots only there,
    approve one, add a road nearby, and save and load, with the same plots throughout.

- [x] **L4 · Draw a stone breakwall** (a placeholder; not behind the switch)
  - Adam: "add drawing stone breakwalls into game, this will be just grey box placeholder for now". A new Breakwall tool
    in the Build menu's harbour group. Background: `godot/scripts/piers.gd` (reuse its drawing) and
    `godot/scripts/breakwater.gd` (the old scene's model; not needed now).
  - **Looks:** plain grey boxes, from the sea bed to about 1.5 m above the water and about 4 m wide. No boulders yet.
  - **Drawing** (Claude's picks): click a start on the shore or on a breakwall already there, then click each corner, so
    it can have several straight runs such as an L. Enter or a right-click finishes, Backspace takes a point back, Esc
    gives up. The preview is white where it may go and red where it may not, with the reason.
  - **Boats go round it**, every kind, fishing boats too, as L3 asks for piers. If that way-finding is easier to write
    once, write it here and let L3 use it. It may not run through a pier, dock, ramp or building, and may not shut a harbour
    in: boats must keep a way to the open sea.
  - No berths on it, and nobody walks on it for now. It costs stone by its length, number in data (Claude's pick: 2
    stone for every 2.4 m). It can be deleted, with the usual part refund. It is saved and loads.
  - Calm water behind the wall is chunk W1, not this one.
  - *Done when* an L-shaped wall is drawn by real clicks in a test, every kind of boat sails round it, a wall that would
    shut the harbour is refused with its reason, and it survives a save and load.

- [x] **U1 · Scaffolding when an upgrade is approved** (Adam, 15 and 16 Dec; not behind the switch)
  - Adam: "when a house is clicked approved, it gets scaffolding and the required resources must be transported to it."
    U1 is the scaffolding and the building time. U2 is the carrying.
  - **On approval**: scaffolding goes up round the house at once, using the pieces new houses already have
    (`site_scaffold`). The house keeps its present look inside it. When the work is done the scaffolding comes
    down and the house shows its new level.
  - **The family goes on living and working there** (Claude's pick), so approving several houses does not stall a town.
    It counts as its old level, for needs, rent and everything else, until the work is finished.
  - **Payment**: as now, the goods and coin are taken when he approves, and approval is refused with the reason if the
    town is short. U2 changes what happens to the goods after that.
  - **Building time** in data, about one game day (Claude's pick). Saved and loaded, and right at every speed.
  - **Mend the late picture.** Today an approved house changes only at the next redraw, often the next day, because
    `refresh` chooses the number of storeys before the town pays and the level goes up. The new height must show as soon as
    the work ends, without a second whole redraw.
  - Fishing houses, workshops and cottages that go up a level get the same. A house on a slope or in a row gets scaffolding
    only on walls that are open to the air.
  - The house's card says "Being made bigger: about 5 hours left".
  - Houses going up are already the dearest thing to draw, so keep this light, and write down the cost of ten at once.
  - *Done when* a test approves three upgrades, sees the scaffolding, the old level while it stands, the new level and
    height at the end, and the same through a save in the middle; and pictures show before, during and after.

- [x] **L2 · Live fish: the rules** (built and tested, switch off)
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

- [x] **L3 · The harbour matters** (still behind the switch) [part: the boat is still drawn at its old mooring, not the berth it uses; no "no way out" line on the card yet; the three set-ups are shown as hours in a rule test, not pictures]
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

- [x] **W1 · Calm water behind breakwalls** (Adam chose it, 16 Dec)
  - Water behind a breakwall is calm, and **boats in calm water unload faster**, so a breakwall is worth its stone. No
    weather or storms in this run.
  - **What counts as calm** (Claude's pick): from the boat's spot, look out in all directions over the water. The less open
    sea it can see within a set distance, the calmer. The shore, headlands and breakwalls all block the view; piers
    on posts do not. So a natural cove is partly calm already, and a wall across its mouth finishes the job. Three
    steps: open, half sheltered, calm. All numbers in data.
  - **What it changes**: the time to unload and load, for every parking spot (anchored, ramp, berth). Start with calm = the
    plain time, half sheltered = half as long again, open = twice as long. A trading or outpost boat spends that time at
    its berth, and a fishing boat before its catch is ashore (only with `live_fish` on). Look at how routes are timed
    today first. If boats have no time in port yet, add a short one, and tune it so that a present town in a
    cove trades about as much as before. Breakwalls should be a gain, not a fine on old towns.
  - The game's choice of parking spot (L3) counts this time too.
  - **Show it**: while drawing a breakwall, the water that would become calm is tinted, changing as the wall is
    drawn. The water inside is drawn flatter if that is cheap in the present sea shader; if not, leave it and say so. The
    cards of docks, piers and fishing houses say "Calm water: boats unload quickly" or "Open water: slow to unload".
  - Work it out only when a wall, dock or pier changes, never every frame.
  - *Done when* a test shows the same berth open, half sheltered and calm as a wall is drawn, with the unloading time of
    a fishing boat and a trading boat in each, and it survives a save and load; and a picture shows the tint.

- [x] **L5 · See it happen** (still behind the switch) [part: the Production screen's fish graph still shows the daily sum; no picture of a store house filling, as no store takes fish in the test town]
  - While fish is shown on the map, each load on its way has the fish picture and its number above the carrier, and
    they move together along the lane. Someone walking back empty has no number.
  - **The number on a moving load is a full-size badge** (Adam's own picture, 16 Dec:
    `docs/progress/live-goods/load-badges-adam.jpg`; match it). The small numbers in the earlier mockups
    (`arrow-look-green.jpg`, `arrow-look-yellow.jpg`) were too small to read. Use **the same badge as the marks on
    buildings**: the picture on a pale tile, then a bold white number on a dark rounded box, the same size on
    screen as the building marks, close up and far away. It floats just above the carrier, beside the arrow more than on it, so
    the line and its chevrons stay visible. The amounts in his picture are only examples; real loads are 3, 8 and 20.
  - These carriers show whenever fish is tracked, even with Movers off. With Movers on, no trip is drawn twice. Plain
    blocks are fine for now.
  - **Marks say what is true now**, as a picture and one number (see L1b): the landing place, the store house and the
    stall each show the fish there at this moment, and the food panel's fish number is live too. For example, three
    boats land 30: boats 30, store 0, stall 0; later boats 6, store 16, stall 8. The same fish never shows in two places.
  - **The number travels with the goods** (Adam). At any moment a load's number may be on the first, second, third or
    last stretch of its arrow. The arrow itself never carries a number.
  - Shoppers show too, walking home with a 1. So that dozens of them do not hide the big loads, a shopper has no badge
    from a distance; it appears, at full size, when zoomed in close or when the mouse is on them (Claude's pick).
  - A family's card says how many meals are in its larder, and where its last meal came from.
  - The Production screen's fish graph and the top bar's food figure agree with the live counts.
  - Keep it readable: when loads are close together, lift their badges apart, or join them into one badge with the sum if
    they are going the same way. Never shrink a badge to make it fit.
  - *Done when* pictures at several hours of one day show a load leaving the boat, the store house going up
    when it arrives, a load leaving for the stall, and the stall going up, with every number adding up.

- [x] **U2 · Materials carried to the house being upgraded** [part: the loads use the town's carts, mules and two porters but do not yet come out of the daily carrying allowance; carts are not kept off steps for them]
  - The house is made bigger only when **everything it needs has been carried there**, then the building time of U1 runs.
  - On approval the goods are set aside in the town's stock, so nothing else can spend them, and stay in the store house
    or at the well's heap until a carrier takes them. The coin is paid at once, as now.
  - The house keeps a list of what it needs and what has come, such as "4 of 10 stone". Sites for new towns already count
    stone as it arrives; copy that.
  - **Real loads, by the rules of L2**: a person 3, a mule 8, a cart 20, stone takes 2 spaces, full loads, carts only where
    there are no steps. Porters, mules and carts do it, out of the same daily carrying allowance, in the place that houses
    going up have in the order today. Person 2 never carries materials, and the family does not carry its own (Claude's
    picks). These loads are real whether `live_fish` is on or off.
  - This is the only use of live loads for stone, wood, lime and tiles in this run. Their mining, storing and selling stay
    as they are. New houses keep their present way too (Claude's pick: ask Adam if they should follow).
  - Loads are seen walking to the house with their picture and number when that good is shown on the map, as in L5.
  - **If nothing can get there** (no lane, no carrier) the card and the mark say why, with a red 0. Nothing is lost:
    if the house is removed or the upgrade is called off, the goods set aside go back to the stock, and loads on the
    way turn back. The card gets a "Call it off" button that returns goods and coin until the building starts (Claude's
    pick).
  - It must not jam a town: food still goes first, and a house never waits more than it must when carriers are free.
  - *Done when* a test counts every piece of stone and wood over 30 days with upgrades running (none made, none lost),
    and covers no lane, a lane deleted in the middle, the house removed, called off, and a save with loads on the road;
    and pictures show the scaffolding with materials arriving.

- [x] **L1c · Redraw the arrows to match the approved picture** [part: the white outline is round the building's own shape but thinner and fainter than the target, and not seen on small stalls from high up; done after L6, as it was added during the run] (Adam, 16 Dec; not behind the switch; do this **before L6**)
  - Adam saw the v1.218 arrows and says they differ from what was agreed. He is right. The target is
    `docs/progress/live-goods/arrow-look-green.jpg`; what he saw is `arrow-wrong-adam-16dec.jpg` in the same folder. L1 was
    ticked because the rules pass, but the drawing does not match. **The routes, colours and joining rules are right: do
    not change them.** This is drawing only, for every good, in `scripts/track_view.gd`, `Track.ribbons`, `chevrons` and
    `heads` in `scripts/track.gd`, and `data/track.json`.
  - **Thinner.** A makers' own line is clearly thinner than now, a joined one a little thicker. Lines must still be seen
    from high up, so hold a least width on screen if needed (Claude's pick), without the two ways touching.
  - **A pale edge you can see** on both sides of the line, then the faint dark outline, and a clear gap of ground between
    the two ways. Today the pale edge is 0.06 m and does not show.
  - **Smooth corners.** Round each bend with a small curve that stays inside the lane. No sharp points, steps or
    overlaps at bends and junctions. The line still follows the lane: no free curves across open ground.
  - **More chevrons, evenly spaced along the whole route**, not restarted on each short stretch, small and dark, as close
    together as in the target.
  - **Arrowheads.** One whole, straight triangle that stops just outside the building or stall and points into it, on the
    ground, never on the roof or bent. The line stops at the back of the head. Make the head shorter when the last
    stretch is short, so it never folds over a corner.
  - **No odd stubs.** A short side trip to a door does not get its own big head; a head goes only where goods arrive.
    Find what the stubs at the top bend and near the stalls are (door links, most likely) before hiding anything, and
    write the cause in `PROGRESS.md`. No real trip may vanish.
  - **White outline round the building's shape** as seen on screen, as in the target, not a flat box on the ground. This
    is the hardest part: up to three tries. If it fails, keep the ground outline and say so.
  - The badges on moving loads (L5) must still sit beside the new lines and follow them round the bends.
  - *Done when* pictures of Porto Vecchio from the same view as Adam's, from a normal playing height and from high up, are
    put side by side with the target in one image, and each point above is checked **by looking at the picture** and
    answered yes or no in `PROGRESS.md`. Include both ways on one lane, a bend, a join and a slow (yellow) trip. A passing
    rule test is not enough to tick this box.

- [x] **L6 · Test it, tune it, turn it on** [part: the one-town game was not run on its own; times are from the cloud machine]
  - Play the same scripted games with the switch off and on: one town, two towns, three towns, 30 days each. Report
    side by side: families fed, hungry families, fish spoiled, approval, coin, and the hour fish reaches the stall.
  - Aim: a town laid out sensibly does about as well as before. A badly laid out one (far store house, no mules) does
    worse, and the player can see why. Tune loads, speeds and the larder in data.
  - Measure time per frame and the end-of-day pause, off and on, in the three-town game, plus a stress test with about
    250 loads and shoppers out. Aims: under 1 ms a frame of script more in the three-town game, and the end-of-day pause no more
    than 5% longer. These are cloud numbers, so say so. Add live fish as a named part in the freeze log, so Adam's own
    PC can be measured.
  - Play the same towns with the new chunks in them too: upgrades being carried, a breakwall, plots by request. Check that
    carrying for upgrades does not starve the food runs.
  - Turn the switch **on** only if every fish is accounted for and the tests pass. If not, leave it off, publish, and
    say plainly what is wrong.

---

## Not in this run: stone looks
Adam took this off the list on 16 Dec: he wants to talk about it first. **Do not change any stone.** The mockups to
talk over are `docs/progress/live-goods/stone-walls-and-steps.jpg`, `stone-piazza.jpg` and `stone-house-wall.jpg`. The idea so
far: the country cottage's wall stone on bases, retaining walls and the sides of steps; cut stone on treads, wall caps
and the piazza's edge; lighter unplastered walls; and no gravel patch poking through the lane. Remind him in the handoff.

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
**Stop after L6, when every box above is ticked or marked.** Do not start the next food. Adam wants to play it first.

Write a handoff in `claude/` and ask Adam to copy it to the project: what was done, what got worse, the side by side
tables, and tick-box questions in plain words with pictures, including:
- Is live fish fun, and does it feel fair?
- Is one day in the larder right?
- Do mules and carts wait too long, or still leave too empty?
- Breakwalls: are the size, the cost and the way of drawing right? Does calm water make them worth building?
- Plots when asked: does dragging along a road feel right, and can the old way go?
- Upgrades: is a day of building about right, should the family stay in the house, and should new houses wait for their
  materials in the same way?
- Does the harbour matter enough, and should he choose where each boat parks?
- Do the walks home work: is it clear who is shopping, and do far houses suffer too much or not enough?
- What should right-clicking food do: show fish as now, open a short list of foods, or nothing?
- Which goods next: the other foods, workshops, stone and building materials, or boats?
- Roughly how many chunks the rest would take, now that fish is done.
- Every "Claude's pick" above.
