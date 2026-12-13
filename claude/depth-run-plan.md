# Borgo depth run: the plan and checklist (agreed with Adam, 12 Dec 2026)

This file is the whole brief for the depth run in Claude Code. Every session reads it, does the
next unticked chunk, ticks it off here, and carries on. Adam planned it in a chat on the
afternoon of 12 Dec 2026. Every choice below is his unless marked "Claude's pick" (he said "go
with your gut" on the open points, so those are Claude's picks he accepted). Adam cannot play the
game until Monday 14 Dec, so everything goes in as data he can tune then. The run will stop when
his usage credit runs out and be restarted on Sunday 13 Dec at 2pm (Sydney time): every session
must be able to pick up from the checklist alone.

Live at the start: **v1.94 · Outposts** on `main` and `godot-v1`. The weekend run
(`claude/weekend-run-plan.md`, v1.76 to v1.94) is finished; its rules still hold here.

## What this run is
Nine parts, in Adam's order of importance. If the run is cut short, what is lost is the bottom
of the list.
1. **K · Playable without help** (fixes from the v1.94 report).
2. **P · See what's going on** (production records, graph, reasons, limits).
3. **C · Carrying** (porters, mules, carts; land and sea joined up).
4. **M · Building materials** (stone by origin, clay and pots, lime, upgrades by hand).
5. **S · Supply chains** (bread, olive oil, boatyard, salted fish, needs rebalanced).
6. **H · House levels 4 and 5.**
7. **L · Piazza and land.**
8. **V · Looks, as switches.**
9. **X · If there's time.**

Chunk order: K1, K2, K3, K4, K5, K6, P1, P2, P3, P4, C1, C2, C3, M1, M2, M3, M4, M5, M6, S1,
S2, S3, S4, S5, H1, L1, L2, L3, V1, V2, V3, X1, X2, X3, X4, X5.

## How a session works
Exactly as `claude/weekend-run-plan.md` "How a session works", with this file in place of its
checklist: fetch, read (`CLAUDE.md`, this file, `claude/weekend-run-plan.md` and
`claude/island-run-plan.md` for the rules, `claude/run-plan.md` for Setup / Checking /
Publishing / REVIEW.md, `claude/engine-facts.md`, `claude/game-framework.md`,
`claude/town-levels.md`, `claude/playable-plan.md`, the end of `PROGRESS.md`, `REVIEW.md`'s
v1.88 to v1.94 entries), clone `adamglenwines-beep/Rio-reference` for reference photos and island
maps (if not available, say so and carry on), mark the chunk `[in progress]`, build on
`run/<chunk id>`, check, merge, publish, `REVIEW.md` entry, tick `[x] v1.NN`, go straight on.
Ignore the checklists in the older plan files (they are finished). **Never leave half a chunk
on `godot-v1` or `main`.** If a session ends mid-chunk, the next one picks the chunk up from its
branch. Adam is not watching. Do not stop to ask questions: take the most reasonable reading,
note it in `PROGRESS.md`, carry on. Stop only before something that cannot be undone.

**If a command is stopped or a message arrives mid-task,** do not treat it as an order to stop
the run: finish or redo that step and carry on, unless the message plainly says stop. If a check
batch is slow, give it time rather than stopping it.

## Rules for the whole run
Everything in `claude/weekend-run-plan.md` and `claude/island-run-plan.md` "Rules for the whole
run" still holds: three tries; use Godot, the CC0 texture library and standard game methods
before inventing; no engine plugins; no hand-made far versions; every number in
`godot/data/*.json`; rules apart from drawing; both renderers; Adam's v1.55 defaults; no
force-push; fetch before every merge; villages stay separate; new models in Blender from the
reference photos with the gozzo treatment. Changes and additions:
- **Rules first, looks second.** Adam cannot look until Monday, so this run is mostly game rules
  the run can test itself. **Anything that is a matter of looks goes in behind a switch and is
  not the new default**, except where this plan says it is decided (trade colours).
- **Every new rule system gets an off switch** in Test tools (for example "Boats free",
  "Carrying free", "Upgrades automatic"), so Adam can isolate problems on Monday.
- **Ocean looks are out of this run** (Adam is taking them to a separate chat). Do not change the
  sea, shoreline foam, water colour or the cliffs' foot.
- **Still parked:** window variety, painted decoration, roof painting, palette changes (Sheila
  stays the default), people on screen, seasons, a separate granary, trees (placeholder lemon
  trees stay). Carrying is rules only: **no figures, mules or carts drawn**.
- **Fishing stays a house function** exactly as now (Adam's decision): the fishing house's
  ground floor is its boat and net store. Do not add a standalone fish landing.
- **Placeholders are fine** where this plan says so; name them as placeholders in data and in
  `REVIEW.md`.
- **Manor Lords is the reference** for anything this plan leaves open, in a Ligurian form. The
  Manor Lords facts used in this plan were checked on 12 Dec 2026 (burgage level needs: well,
  church, two foods, fuel and linen/leather/yarn for level 2; upgraded church, third food,
  clothes/shoes/cloaks, tavern with ale for level 3; upgrades cost timber, then planks and roof
  tiles; workshops have a raw-material reserve and a production limit).
- **Numbers are guesses for Adam to tune on Monday.** Keep `TUNING.md` up to date per chunk.
- **Be honest in `REVIEW.md`:** what came out well, what looks made-by-code, what got worse, and
  what only Adam can judge (how it plays, frame rate on his PC, feel with a mouse).
- **Download size:** 58.9 MiB at v1.94. Keep the browser download under 100 MiB; report it every
  publish.

## Checking
As `claude/weekend-run-plan.md` "Checking" (fixed island views before and after, UI pictures at
1280x720, 1600x900 and 1920x1080, all script tests, the scripted games, timings, browser build).
New:
- **From K1 on, the fresh-start game is the yardstick.** It is re-run after every chunk that
  touches rules. Every chunk that adds a step to the game adds it to this script. A chunk that
  breaks it is not finished.
- **From P1 on, every review entry includes the production graph** for the fresh-start game
  (the main goods per town), so Adam can see the economy's shape without playing.

## The checklist

### Part 1: K · Playable without help (fixes from v1.94)
- [x] v1.95 **K1 · The fresh-start game, no top-ups.** A scripted game that starts a new game from one
  fishing house and plays forward with **no coin, stone or makers added by hand**: grows a town,
  reaches house level 3 in some houses, raises the town a level, spends a development point,
  founds a town by boat, sets a route, uses the trade post and runs an outpost. Retune coin, costs
  and **trade post prices** until it can, keeping coin tight early **and** late (v1.93 earned 112
  coin in one call). Report the coin curve and say what changed. *Done when* the script reaches
  all of the above with no top-ups and coin does not pile up.
- [x] v1.96 **K2 · Boats steer round land.** Founding, route and outpost boats follow sea lanes or
  waypoints round the islands, never across land, from every dock. Standard game method (a
  navigation grid or waypoint graph on the sea; Claude's pick). *Done when* a test sails from
  every dock to every other and no path crosses land, and a few frames show it.
- [x] v1.97 **K3 · One boat panel.** Replaces the long dock pop-up: founding, routes and the town's
  boats in one tidy panel. Routes become **store to store** (as the weekend plan asked) with a
  **frequency the player sets**. *Done when* the panel fits at all three screen sizes and a test
  route runs store to store at a set frequency.
- [x] v1.98 **K4 · Cargo on deck.** Boats show what they carry (crates, stone, barrels; simple shapes,
  reusing kit-goods props where they fit). No people. *Done when* a few frames show loaded and
  empty boats.
- [x] v1.99 **K5 · Replace the stand-ins.** A proper **outpost camp** model (Blender, gozzo
  treatment) that sits properly on slopes; the **trade post** gets its own Build card picture;
  stall legs reach the ground on a sloping piazza. *Done when* the review pictures show all
  three.
- [x] v1.100 **K6 · Frame rate and unseen bits.** Measure frame time in the browser build with three
  islands and several boats moving; if poor, find the cost and cut it. Look at v1.88's new icons
  on the Build cards and the lemon terraces (never seen with eyes) and fix what is broken.
  *Done when* timings are reported before and after, and the icons and terraces are in the
  review pictures.

### Part 2: P · See what's going on
Adam: "As much as possible, I want an easy to read and powerful graph that shows production
trends. Eg I'm out of food: what's my production vs consumption, how do I use a graph to
understand and correct the issue." Factorio's production screen is the model.
- [x] v1.101 **P1 · Record the numbers.** Per town and per good, over game time: made, used, in stock;
  plus **why each maker is idle** (no workers, no input, store full, no boat, no carrier, out of
  reach). Rules only, cheap to keep. *Done when* tests show the records add up against the stock.
- [x] v1.102 **P2 · Production graph.** A screen with a line for made and a line for used per good,
  time spans to switch (a day, a week, longer), and a choice of town, island or all. Easy to
  read first. *Done when* the screen works at three sizes and the fresh-start game's graph is in
  the review entry.
- [x] v1.103 **P3 · Who makes, who uses, and why.** Clicking a good lists who makes it and who uses it,
  and a plain list of reasons ("2 fishers idle: no boat", "bakery waiting for flour"). Clicking a
  reason jumps the camera to the building. *Done when* a scripted shortage shows the right
  reason.
- [x] v1.104 **P4 · Production limits and reserves.** Manor Lords-style: per good, **per town**, a
  production limit (stop making above this stock) and a raw-material reserve (do not use input
  below this). Buttons copy a town's setting to every town on the island or to all towns.
  *Done when* tests show making stops at the limit and inputs are kept at the reserve.

### Part 3: C · Carrying (rules only, nothing drawn)
- [x] v1.105 **C1 · Porters and mules.** Every movement of goods on land (to stores, stalls, building
  sites, docks) uses carrying capacity. **Porters:** families with no function, small loads,
  slow (the default). **Mules:** from a placeable **mule stable** (in the framework doc); several
  times a porter's load, good on stepped lanes. Not enough capacity means deliveries queue. The
  production screen shows "waiting for a carrier". Switch "Carrying free". *Done when* tests show
  queues forming and clearing as carriers are added, and the fresh-start game still runs.
- [x] v1.106 **C2 · Carts and lane types.** Carts carry the most but **only on ramped or flat lanes,
  never steps** (both lane types exist from the slope test). A cart shed or similar placeable
  (Claude's pick). *Done when* a test shows a cart route blocked by steps and opened by a ramp.
- [x] v1.107 **C3 · Land and sea joined up; sea usually the efficient choice.** Goods reach a boat by
  land carriers and leave it the same way, so a route is only as fast as the carriers at both
  ends. Without a dock, the boat beaches and porters carry one small load at a time; a dock
  speeds loading. Routes can run between any two docks, including within one coast. Land cost
  uses climbing effort; sea cost is distance at boat speed with big loads; loading adds fixed
  time at each end, so a short hop is better by land and anything long or over rough ground is
  much better by sea (Adam: "by sea might be significantly more efficient, even more so when
  terrain is considered"). The route panel shows both: for example "By land: 6 hours, 14 mule
  trips. By sea: 2 hours, 1 boat trip." The player chooses. *Done when* the fresh-start game
  shows moving stone across Capraia is clearly cheaper by sea than over the hill, and a short hop
  is cheaper by land.

### Part 4: M · Building materials
- [x] v1.108 **M1 · Stone remembers where it came from.** Stone stays one good for the rules, but each
  load carries its origin. Quarry kinds (Claude's picks, in data): **Capraia** dark volcanic,
  **Giannutri** pale limestone, **Palmaria** grey stone with **Portoro** (black and gold) as a
  rare kind, and a **slate** quarry spot on one island (Ligurian roofs are slate from inland
  quarries). *Done when* tests show origin carried through stores, boats and building sites.
- [x] v1.109 **M2 · Buildings show their stone.** Houses and placed buildings use the colour or texture
  of the stone they were built with (from the CC0 library, tinted where needed). **Roofs:** slate
  if the town has slate, terracotta tiles otherwise. Behind a switch "Local materials". *Done
  when* the review pictures show towns on different islands looking a little different.
- [x] v1.110 **M3 · Clay pit and potter.** Clay pit on a marked clay spot; a **potter** house function
  (ground floor workshop, own colour) makes pottery and roof tiles. Pottery stall. Each clay pit
  has a colour, which the town's pots take. *Done when* pottery reaches a stall and tests cover
  it.
- [x] v1.111 **M4 · Lime kiln; level 1 is rough stone.** A placeable **lime kiln** (stone + fuel makes
  lime; Blender model, gozzo treatment). **Level 1 houses are rough stone with no plaster** (Adam
  asked whether level 1 could be non-lime; Claude's pick: stone, not brick, as Cinque Terre
  houses are local stone). Upgrading to level 2 needs lime plaster. The look goes behind the
  "Local materials" switch. *Done when* a level 1 house is bare stone, its upgrade uses lime, and
  tests cover it.
- [x] v1.112 **M5 · Wealth shown in the plaster.** Adam's bands (poor under 30% of needs met, middle 30
  to 79%, rich 80% and over) drive plaster condition, shutter paint and tidiness on plastered
  houses, using what the kit and wall paint already have. Behind a switch. *Done when* the three
  bands show side by side in the review pictures.
- [x] v1.113 **M6 · Approve upgrades by hand.** Like Manor Lords: nothing upgrades by itself. A house
  that meets the next level's needs shows a small marker and "Ready to upgrade" in its pop-up;
  the player clicks Upgrade and pays the cost from the town's store. A button upgrades every
  ready house in a town. Switch "Upgrades automatic". The fresh-start game approves upgrades.
  *Done when* tests show no house upgrades without approval and approval spends the cost.

### Part 5: S · Supply chains
- [x] v1.114 **S1 · Bread.** Grain imported at the trade post, a **mill**, a **bakery** making focaccia
  (a food; a level 2 option). *Done when* bread reaches a stall from imported grain.
- [x] v1.115 **S2 · Olive oil.** **Olive terraces** on gentler upper slopes (framework suggestion), an
  **olive press** (the v1.3 model if it fits), olive oil stall. *Done when* oil reaches a stall.
- [x] v1.116 **S3 · Boatyard.** A standalone building on the water, **placeholder in code** (a dark box
  with a plain ramp into the sea as the slipway; Adam: "even if it's just a black box"). Staffed
  by a family from a house with no function ("Job: Boatwright"). The player orders a gozzo,
  tartana or leudo; each costs wood and coin and takes days (data). Boats launch into that town's
  boats. **Boats stop being free:** a new fishing family takes a gozzo from the town's boats, or
  waits ("fisher idle: no boat"); founding, routes and outposts draw on the town's boats too. A
  new game starts with two or three gozzi. Boats belong to their home town. Switch "Boats free".
  *Done when* the fresh-start game builds boats and still runs.
- [x] v1.117 **S4 · Salted fish.** Fish plus imported salt at a **salting house** (placeable); salted
  fish is a food and a trade good that keeps. *Done when* salted fish reaches a stall and the
  trade post.
- [x] v1.118 **S5 · Needs rebalanced against Manor Lords.** Match Manor Lords at levels 2 and 3 so towns
  do not stall early:
  - **Level 2:** water, two foods, fuel, chapel, and **plain cloth** (the placeholder fibre is
    sold at a stall as "cloth", placeholder name).
  - **Level 3:** level 2 plus a third food, finished **clothing** (the workshop's), church,
    osteria in reach; the **upgrade cost needs roof tiles (potter) or slate**.
  Pottery and olive oil are not level 2 or 3 needs (they go to level 4 in H1). Say where this
  differs from `claude/game-framework.md`. Update `TUNING.md`. *Done when* the fresh-start game
  reaches level 3 under the new needs.

### Part 6: H · House levels 4 and 5
- [x] v1.119 **H1 · House levels 4 and 5.** Adam wants more levels than Manor Lords: **house level =
  storeys minus 1**, because houses start at two storeys. Each level adds a storey and one more
  family (a level N house has N family floors over its ground floor; a fishing house's extra
  families are extra fishers). Claude's pick: **six storeys maximum, so five house levels**.
  First check the kit and roofs handle a sixth floor cleanly; if not, cap at five storeys (four
  levels) and say so.
  - **Level 4 (merchant or captain):** level 3 plus olive oil, pottery, a delicacy food
    (shellfish or salted fish) and a piazza with a fountain in reach.
  - **Level 5:** level 4 plus one imported luxury from the trade post (glass, lace or spices;
    placeholders) and a richer façade as its reward, using the existing wall paint (painted
    decoration stays parked).
  Upgrade costs rise with each level (Portoro or roof tiles at the top). **Town levels move up a
  step**: the top town levels ask for level 4 or 5 houses (data). *Done when* the fresh-start
  game gets at least one house to level 4 and tests cover level 5.

### Part 7: L · Piazza and land
- [x] v1.120 **L1 · Piazza levelling.** Placing a well's piazza on a slope makes a flat platform at the
  height the player chooses, with a stone retaining wall on the downhill side and steps where the
  drop is steep, blended into the ground at the edges. The rules see the flattened ground, so
  houses line it. Levelling costs stone, more on steeper ground. *Done when* a piazza on a slope
  is flat, houses front it, and the cost rises with slope in tests.
- [x] v1.121 **L2 · Piazza size counts for town level.** As `claude/town-levels.md` drafts: the largest
  qualifying piazza's area is one requirement from the middle levels up (not the lowest one or
  two). Thresholds in data. *Done when* the town-level panel shows piazza size and tests cover it.
- [x] v1.122 **L3 · Terraces follow the contours.** Adam dislikes the "unnatural, perfectly straight"
  terraces. Terrace lines follow the hill's contours with a gentle wobble, wall height varies with
  steepness, terraces are narrower where it is steep, runs end in irregular tapering shapes
  against rock, and there is the odd stair between levels. Behind a switch "Natural terraces".
  *Done when* before/after views of the terraces are in the review entry.

### Part 8: V · Looks, as switches
- [x] v1.123 **V1 · Trade colours, finished.** Adam's decision: each trade sets its house colour
  strongly (each house a slightly different shade, neighbours differ); plain homes pale lime or
  cream with a small share in soft colour. Check what is already in, finish it for every trade
  this run adds, on by default. *Done when* a town view shows every trade readable at a glance.
- [x] v1.124 **V2 · Pots and plants by rule.** Place the plants pack (pots, window boxes, balcony
  flowers) on houses, stairs and the piazza by rule (density, slope, clear of doors and routes),
  in the town's clay colour. Behind a switch, more on wealthier houses. *Done when* a street and
  the piazza are dressed in the review pictures.
- [x] v1.125 **V3 · Palmaria traced; new islands dressed.** Trace Palmaria from
  `Rio-reference/islands/palmaria-map.png` if present, or from a source you can reach (one try);
  otherwise keep the stand-in and say so. Bring Giannutri and Palmaria closer to Capraia's
  dressing (ground textures, wear, low plants, rock), and fix Palmaria's dark west faces. Land
  only: no sea changes. *Done when* the island views show both less bare.

### Part 9: X · If there's time
- [x] v1.126 **X1 · Dockhouse and slipway in the game** (if not already): the dockhouse levels speed
  loading (C3) and heavy goods (large stone, timber) need a dock.
- [x] v1.127 **X2 · Portoro as a luxury stone** for the top well/fountain look and the church.
- [x] v1.128 **X3 · An unexplored sea chart:** islands not yet visited show as an old chart until a
  boat sails there.
- [x] v1.129 **X4 · Building out over the water,** limited by depth (rules first).
- [in progress: run/X5] **X5 · Final interface tidy-up** across everything this run added; update `TUNING.md`.

## End of each session
Final message, and the same in `PROGRESS.md`: which chunks were finished (with versions), which
is in progress and on which branch, what was skipped and why, what got worse, the browser
download size, the live link https://adamglenwines-beep.github.io/Rio/godot-web/ with the label
Adam should see, how to play the new things step by step, which switches turn each new system
off, the fresh-start game's production graph, and pointers to `REVIEW.md` and `TUNING.md`.
