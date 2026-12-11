# Borgo weekend run: the plan and checklist (agreed with Adam, 11 Dec 2026)

This file is the whole brief for the weekend run in Claude Code. Every session reads it, does
the next unticked chunk, ticks it off here, and carries on. Adam planned it in a chat on the
evening of 11 Dec 2026. Every choice below is his unless marked "Claude's pick". Adam cannot
play the game until Monday 14 Dec, so everything goes in as data he can tune then.

Live at the start: **v1.75 · A second town** on `main` and `godot-v1`. The island run
(`claude/island-run-plan.md`, v1.64 to v1.75) is finished; its rules still hold here.

## What this run is
Three parts, in this order:
1. **Fixes** from the v1.75 report (chunks F1 to F4).
2. **B · Manor Lords depth** (chunks G1 to G9): new goods and trades, a church ladder,
   approval, houses that cost materials, house levels 2 and 3, town levels with development
   points, and Blender versions of the code-drawn buildings.
3. **A · The islands** (chunks J1 to J6): Islands 2 and 3, founding by boat with chosen cargo,
   your own boat routes, outposts, and an off-map trade post.
The chunks are in Adam's order of importance. If the run is cut short, what is lost is the
bottom of the list.

## How a session works
Exactly as `claude/island-run-plan.md` "How a session works", with this file in place of its
checklist: fetch, read (`CLAUDE.md`, this file, `claude/island-run-plan.md` for the rules,
`claude/run-plan.md` for Setup / Checking / Publishing / REVIEW.md, `claude/engine-facts.md`,
`claude/game-framework.md`, `claude/town-levels.md`, `claude/playable-plan.md`, the end of
`PROGRESS.md`), mark the chunk `[in progress]`, build on `run/<chunk id>`, check, merge,
publish, `REVIEW.md` entry, tick `[x] v1.NN`, go straight on. **Never leave half a chunk on
`godot-v1` or `main`.** Adam is not watching. Do not stop to ask questions: take the most
reasonable reading, note it in `PROGRESS.md`, carry on. Stop only before something that cannot
be undone.

**If a command is stopped or a message arrives mid-task,** do not treat it as an order to stop
the run: finish or redo that step and carry on, unless the message plainly says stop. If a check
batch is slow, give it time rather than stopping it.

## Rules for the whole run
Everything in `claude/island-run-plan.md` "Rules for the whole run" still holds: three tries;
use Godot, the CC0 texture library and standard game methods before inventing; no engine
plugins; no hand-made far versions; new things on by default with an off switch; every number
in `godot/data/*.json`; rules apart from drawing; both renderers; Adam's v1.55 defaults; no
force-push; **new assets made in Blender from the reference photos, with the texture library,
parallax mapping (as v1.7) and the palettes where they help, and the "gozzo treatment"**.
Changes and additions:
- **Still parked:** window variety, painted decoration, roof painting, palette changes (Sheila
  stays the default), people on screen, seasons, a separate granary. **Trees stay parked, except
  placeholder lemon trees** (see G2). The woods stay a marked area.
- **Manor Lords is the reference** for anything this plan leaves open. If in doubt, do what
  Manor Lords does, in a Ligurian form.
- **Placeholders are fine** where Adam said so (lemon trees, the clothing chain). Name them as
  placeholders in data and in `REVIEW.md` so they are easy to find and replace.
- **Villages stay separate** (now fully, from F1): each town its own stock, purse, market,
  goals and arrivals. Goods and coin move between towns only along links the player makes (a
  lane carry for founding, or a boat route from J4).
- **Numbers are guesses for Adam to tune on Monday.** Keep a short `TUNING.md` at the top of the
  repo listing, per chunk, the numbers most likely to need his eye (file and key), plainly.
- **Download size:** 54.2 MiB at v1.75. Keep the browser download under 100 MiB; report it
  every publish.

## Checking
As `claude/island-run-plan.md` "Checking" (fixed island views before and after, UI pictures at
1280x720, 1600x900 and 1920x1080, all script tests, the scripted game, timings, browser build).
New: from J1 on, add fixed views of each new island. The scripted game grows with the run: by
the end it should found a town, reach house level 3 in some houses, raise the town a level,
spend a development point, and (from J3) found a town on another island by boat.

## The checklist

### Part 1: fixes from v1.75
- [in progress: run/F1] **F1 · Towns truly separate.** Each town has its **own stock, purse, goals and arrival
  clock**. A family **keeps the town it joined**: founding a new town never takes over another
  town's houses (houses belong to the town whose lanes they were approved from; Claude's pick
  for how). Town 2 gets its own goal list. The top bar shows the town under the camera or the
  one last clicked, with a way to switch. Founding still takes its stone and coin from the
  founding town and carries it along the lane. *Done when* tests show two towns with separate
  purses, stocks, arrivals and goals, and founding town 2 leaves every town-1 house in town 1.
- [ ] **F2 · Time and coin.** Day length becomes a number in data and much slower than 30
  seconds (Claude's pick, about 3 to 4 minutes, with the speed buttons still working). The sun
  follows the day clock again in the game. Boats keep a believable pace. Coin rebalanced so it
  stays tight past the third goal (v1.71's tuning did not hold; look at the scripted game's coin
  curve and say what changed). *Done when* the scripted game shows coin no longer piling up,
  and a few frames show the sun moving with the clock.
- [ ] **F3 · Slimmer Build strip; plots kept free.** The Build strip becomes **one slim row of
  category buttons** (for example: Town and water, Food and market, Work and stores, Faith,
  Harbour; Claude's pick for the groups). Clicking one opens only that group's cards. Once a card
  is picked for placing, the strip shrinks out of the way. Placed buildings go **only on free
  ground**, or warn before taking an approved plot; they never take plots silently. *Done when*
  the strip is one row at all three screen sizes and placing a store house next to approved
  plots leaves them alone.
- [ ] **F4 · Blender versions of code-drawn buildings.** The store house, chapel, building sites
  (and their stages) and the second town's staked-out site are remade in Blender with the gozzo
  treatment, in place of the code-drawn versions. The two churches from the old piazza scene
  become placeable too (they feed G5). *Done when* none of these reads as made-by-code close up
  in the review pictures.

### Part 2: B · Manor Lords depth
- [ ] **G1 · Shellfish.** A second catch from the coves: a **shellfish family** function on
  shore plots near a shellfish spot (mussels and scallops; spots placed in the coves; Claude's
  pick for numbers), its own colour, and a shellfish stall. Shellfish is a separate food from
  fish. Built on the "kinds of catch" room left in the data. *Done when* a shellfish family
  feeds families through its stall and tests cover it.
- [ ] **G2 · Lemons.** **Lemon terraces** as a resource on sunny east slopes. A **lemon grower**
  function on plots near them, its own colour, and a lemon stall. Lemon trees are
  **placeholders**: a plain brown stick with a small blob of green is enough (Adam: "just a brown
  line pretending to be a tree"); clearly named as placeholders. *Done when* lemons reach a stall
  and the terraces show their placeholder trees.
- [ ] **G3 · Wine.** Grapes from the worked vine terraces go to a **winemaker** house (its
  ground floor is the cellar; its own colour). Wine goes to an **osteria**, a placeable building
  in the piazza (historically, an osteria was a place serving wine and simple food). The osteria
  is a level-3 need (G7). Blender models for the osteria and the winemaker's cellar door, gozzo
  treatment, references from `Rio-reference`. *Done when* wine flows from terraces to the
  osteria and tests cover it.
- [ ] **G4 · Clothing (placeholder chain).** A placeholder good called **clothing** with a
  placeholder chain: a raw material (placeholder name, for example "fibre", from a marked
  resource area or imported later by J6), a **workshop** house that makes clothing, and a
  clothing stall. Every name is in data and marked placeholder so Adam can swap it for linen,
  wool or anything else. *Done when* clothing reaches a stall and the chain is easy to rename.
- [ ] **G5 · Church ladder.** Faith grows in three steps: **shrine, chapel, church**. The church
  is new: use the old piazza scene's churches (rustic level 1 and the current one) as the model,
  placeable, gozzo treatment. Each step meets faith at a house level (shrine: level 1, chapel:
  level 2, church: level 3; Claude's pick, as in Manor Lords where level 3 needs an upgraded
  church). *Done when* each step serves its level and tests cover it.
- [ ] **G6 · Approval.** Each town has an **approval** score from how well its needs are met
  (and anything else Manor Lords uses that fits; Claude's pick, noted). Approval sets how fast
  families arrive; very low approval can make families leave (Claude's pick whether to include
  leaving; note it). Shown in the top bar with a hover breakdown. *Done when* the scripted game
  shows arrivals speeding up and slowing down with approval.
- [ ] **G7 · Houses cost materials; house levels 2 and 3.** New houses cost **stone and wood**
  from the town's store, carried by **jobless families** to the building site (as the T2 founding
  does). The woodcutter's wood serves as both fuel and building timber (Claude's pick). Houses
  **level up** when their needs are met, Manor Lords-style, with an upgrade cost in materials:
  - **Level 1:** water, food, fuel, shrine.
  - **Level 2:** water, **two foods** (fish and lemons, or shellfish), fuel, **chapel**.
  - **Level 3:** level 2's needs plus a **third food** (shellfish, or whichever of the three is
    missing), **clothing**, **church**, and the **osteria** in reach.
  Level shows on the house (extra storey and better plaster, using what the kit already has) and
  in its pop-up. Check this against `claude/game-framework.md` and say where it differs.
  *Done when* the scripted game builds houses from carried materials and gets some to level 3.
- [ ] **G8 · Town levels, development points and perks.** Make the five-level draft in
  `claude/town-levels.md` real, Manor Lords-style: a town's level comes from how many houses it
  has at each level (Manor Lords: a small village needs 5 level-1 houses, a medium village 5
  level-1 plus 2 level-2, and so on; adapt the counts, in data). Each new level gives **one
  development point**, spent on a **small perk list** in data (Claude's pick of five to eight
  Ligurian perks, for example cheaper stone, bigger catches, faster arrivals, a cheaper well
  upgrade). The well's five looks now follow the real town level, replacing the stand-in rule.
  A small panel shows the level, what the next one needs, and the perks. *Done when* the
  scripted game raises a town a level, spends a point, and the well changes look.
- [ ] **G9 · Tidy-up of B.** Look at everything Part 2 added in the game screen and fix what
  reads badly: crowded panels, unreadable icons for the new goods (add icons rendered from the
  new models, differing by shape and direction), stalls that do not fit in the piazza, colours
  of the new trades that clash. Update `TUNING.md`. *Done when* the UI pictures at three sizes
  and the island views show nothing broken or overflowing.

### Part 3: A · The islands
- [ ] **J1 · A sea with three islands.** One sea holds the islands, a few hundred metres apart
  (Claude's pick for the layout and distances; in data). Capraia stays as it is. The camera can
  move between islands (a key or a small map to jump). Ground pieces with less detail far away,
  so far islands are cheap. Fixed views of each island. *Done when* all three island places
  exist in the sea (Islands 2 and 3 can be flat stand-ins until J2) and start-up time is within
  1.5 times of v1.75.
- [ ] **J2 · Islands 2 and 3.** Built the same way as Capraia (fixed files, not generated; real
  elevation data tried once, else built from the outline):
  - **Island 2: Giannutri** (Tuscan Archipelago), from Adam's map. A small, low, crescent-shaped
    limestone island with two landing coves: **Cala dello Spalmatoio** (the main one, on the
    east side of the northern arm) and **Cala Maestra** (north-west). Scale (Claude's pick):
    about 1/12, roughly **180 m east-west by 235 m north-south**, so one small fishing village
    fits at Cala dello Spalmatoio. Heights exaggerated as for Capraia, but kept lower (it is a
    low island). Outline traced from Adam's map (metres, x east, z south, centred):
    `[35,-117] [40,-101] [51,-92] [67,-86] [73,-70] [64,-56] [76,-52] [85,-47] [89,-29]
    [83,-18] [74,-22] [68,-38] [51,-45] [40,-48] [30,-50] [24,-41] [12,-39] [8,-29] [-3,-18]
    [-10,-11] [-15,-4] [-17,14] [-21,32] [-28,39] [-10,41] [19,47] [33,56] [48,61] [51,79]
    [46,93] [37,111] [30,117] [21,111] [4,104] [-13,101] [-21,93] [-31,79] [-42,61] [-58,50]
    [-57,32] [-53,7] [-58,-11] [-74,-18] [-89,-22] [-82,-31] [-67,-39] [-60,-47] [-60,-61]
    [-51,-74] [-35,-77] [-10,-74] [8,-83] [26,-93] [33,-108]`. Cala dello Spalmatoio is about
    `[15,-34]`, Cala Maestra about `[-64,-38]`. This trace is rough: if
    `Rio-reference/islands/giannutri-map.png` is there, check the outline against it and fix it.
  - **Island 3: Palmaria** (Claude's pick; Adam can swap it): the Ligurian island off
    Portovenere at the mouth of the Gulf of La Spezia. No map from Adam yet: use
    `Rio-reference/islands/palmaria-map.png` if he adds one; otherwise find its outline from a
    source you can reach (one try) or draw a believable stand-in from what you know, clearly
    marked as a stand-in in `REVIEW.md`. The real island is about 1.6 km² (Giannutri about
    2.6 km²), so use about 1/10 scale to make it roughly Giannutri's size in the game.
  Springs and resources placed on both (Claude's pick; for example good fishing and shellfish
  on Giannutri, stone on Palmaria, whose abandoned quarries once cut Portoro, a black marble
  with golden veins: a good later "luxury stone"). *Done when* both read
  as their real islands in the overview, and the first-playable steps work on each.
- [ ] **J3 · Founding by boat, with chosen cargo.** Pick a boat at a town's shore or dock,
  **choose what to load** (stone, coin, food, wood; limits by boat type: gozzo small, tartana and
  leudo bigger; numbers in data), and **click where it should land** on another island. A well
  placed on a spring there becomes a construction site, as T2 does; the boat's cargo counts
  toward it. Jobless families can sail with it as settlers (as T2's move, but by boat). Boats
  sail visibly between islands on the rolling sea. *Done when* the scripted game founds a town
  on Giannutri by boat, and its first families came from the founding town.
- [ ] **J4 · Your own boat routes.** The player sets **routes between their own towns**: which
  boat, which goods, from which store to which store, how often. Goods and coin move only this
  way (villages stay separate otherwise). A small route panel. *Done when* a route carries fish
  from one town to another and the receiving town's market shows it.
- [ ] **J5 · Outposts.** A **resource site with no town** (for example a quarry or shellfish
  spot on another island or a far shore). Workers are **ferried over in the morning and back in
  the evening** by a boat the player assigns; they live in their home town. What they produce
  goes home on the boat. *Done when* an outpost on another island supplies its home town and
  the boat's daily trips show in a few frames.
- [ ] **J6 · Off-map trade post.** A placeable **trade post** at a dock, Manor Lords
  trading-post style: set goods to import or export, at prices in data; a trading ship comes and
  goes off the edge of the map. Imports can feed the placeholder clothing chain (G4) and bring
  goods the islands lack (for example grain); exports sell wine, lemons and fish. Coin goes to
  that town's purse. *Done when* a scripted

> **Note from Claude (11 Dec 2026):** Adam's message was cut off at this point, in the middle of
> J6's "Done when" line, so the rest of his plan never arrived. Everything above this note is
> his text, word for word. The two items below are Claude's fill-in, taken from the shape of the
> earlier plans, so the run has something to work to. Adam: replace them with your own text if
> they differ.
>
> - **J6 "Done when" (Claude's reading):** a scripted game places a trade post, exports a good
>   and imports another, the trading ship's visit shows in a few frames, and that town's purse
>   changes by the prices in data.

## End of each session (Claude's fill-in; as `claude/island-run-plan.md`)
Final message, and the same in `PROGRESS.md`: which chunks were finished (with versions), which
is in progress and on which branch, what was skipped and why, what got worse, the browser
download size, the live link https://adamglenwines-beep.github.io/Rio/godot-web/ with the label
Adam should see, how to play the new game step by step from a new game, the numbers in
`TUNING.md` most worth his eye first, and a pointer to `REVIEW.md`.
