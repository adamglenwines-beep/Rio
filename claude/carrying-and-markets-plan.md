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
0. **R · Roads, built houses and the piazza** (added 14 Dec after Adam played v1.170: two faults first, then six
   smaller things from the same play session, R5 to R10).
   Then **P · Planner review**: one read-only chunk, a report and pictures, nothing in the game changed.
1. **A · Market rules** (two small jobs: build now).
2. **B · Piazzettas and second wells** (the second, bigger step).
3. **C · Mules.**
4. **D · Carts and cart roads.**
5. **E · Lime kiln model and smoke** (merge branch `kit-limekiln`; added 14 Dec).
6. **S · Speed review** (read-only; added 14 Dec; brief in `claude/speed-review-brief.md`).
7. **H · Piers drawn like paths** (added 14 Dec, draw a pier, berths and water depth, the dockhouse
   on a pier).
8. **T · The top bar, and tracking a good on the map** (added 14 Dec, the very end: icons and free counts, new
   icons, a good tracked on the map).
9. **G · Changing plots by hand** (added 14 Dec, after Part T: pick plots, reshape, merge, delete; then Fewer
   plots and More plots).
10. **M · A small mule stable** (added 14 Dec, the very last: half the footprint, one mule, a third of the price).
11. **W · The water line and cisterns** (added 14 Dec, the very end: house plots only in reach of water; a cistern
   opens ground beyond the wells, for houses up to level 2).
12. **N · A fourth island from Adam's sketch** (added 14 Dec, last of all: made and put in the game).
13. **F · Fishing houses, leudos, tuna and anchovies**, then **O · The osteria as a house function**.
14. **Q · The freeze log** (added 15 Dec, the very last: measure only, no speed fixes).

If part B's drawing and flattening is still not right after three goes, leave what works behind a Test tools
switch, say so in `REVIEW.md`, and go on to C and D. Do not let B stop the run.

---

## Part R · Roads, built houses and the piazza (first)

Found by Adam playing Porto Vecchio at v1.170 on 14 Dec 2026, and agreed with him in a chat that read the code
(`households.gd`, `trades.gd`, `plots.gd`, `plot_field.gd`, `play.gd` at commit 6b9511c). Adam calls R1 a
**major issue**; it is the worse of the two faults. Do R1 before anything else in this file.

### What happened in his game
- The piazza had a row of houses along its top edge, one lane arriving at its left side and one at its right.
  The fish stall, shrine and wood store stood by the left side.
- A quarry house and a fishing house on the right of the row showed water "in reach" but "no lane joins this house
  to the fish stall / shrine / wood store". Both open straight on to the piazza the stall stands on. One family
  went without food while the stall had fish left over, and the fishing house's spare catch was wasted
  ("no fish stall or store house in carrying reach").
- He drew a lane across the paving from the left lane to the right end of the row. The quarry house was still cut
  off (not explained: see R3).
- He then drew a lane round the back of the row. **The built houses were planned again**: the row changed shape,
  families fell from 6 to 4, the fishing houses lost their trade and fish went to 0%.

### What the code does today
- Houses are not stored. `plots.generate()` works every plot and house out again from the paths whenever a path
  is added or deleted. A house is known only by its middle (`Play.plot_id`, `PlotField.house_id`: "x,y").
- Issue 12 (v1.142) lets the records follow a plot that moves up to `replan_match_m` (3 m). A plot that a new lane
  re-faces moves further than that, so its families, levels, trade, roof and stone are lost.
- Approval is kept as spots (`Play.approved`); a plot is approved when a spot lies inside it, whatever shape the
  new plan gives it.
- Reach (`Households.house_efforts`, and `Trades.work` for carrying) is worked out only over lane points. A house or
  a service hooks on to **one** lane point (`_attach`: the least effort to step on to, within `max_off_lane`), and
  two lanes join only where their points come within `join` (3.5 m). A piazza adds no points, so lanes that end at
  its opposite sides are two separate networks.
- Issue 20 (v1.142) added one exception (`piazza_edge`): a door within 3 m of a piazza's edge walks straight across
  to **the well**. Only wells get `edge_r` / `rim`, so stalls, the shrine, the wood store and store houses do not.

- [x] v1.173 **R1 · Approved and built plots are fixed.**
  Adam: "Game should save existing houses: not unapproved plots, but approved plots yes, and incredibly important
  if they have been built."
  Once a plot is approved it is stored as a fixed thing and saved with the game: its outline (footprint), which
  way it faces, its town, and a permanent id that does not depend on where it sits. Everything the game keeps by
  plot (families, levels, trade, roof, stone, upgrades, records) hangs off that id. The planner lays out only
  ground that is not approved, and keeps clear of the fixed outlines. Adding, deleting or moving a lane, raising or
  enlarging a piazza, drawing a piazzetta (B1) or placing a building never moves, reshapes, turns, downgrades or
  empties an approved or built plot. Unapproved plots may be planned again freely, as now.
  Deleting the lane a built house faces leaves the house standing (it may then be cut off, and its card says so).
  Old saves load: their approved plots are fixed as first planned after the load (the issue 12 matching may be used
  for that one step only).
  Claude's reading: the id-by-middle and the 3 m matching are the fault, so they go for approved plots, not just get
  a bigger distance.
  *Done when* a test builds the fresh-start town, records every approved plot's outline, families, levels and
  trades, then (a) draws a lane close behind a built row, (b) draws one beside it, (c) deletes and redraws a lane,
  (d) enlarges the piazza and (e) saves and loads, and after each step every approved plot has the same outline
  and the same records; and the review entry has before and after pictures of (a).

- [x] v1.174 **R2 · A new lane goes round what is there.**
  Adam chose this over refusing the lane or warn-then-allow: where a lane being drawn would run through an approved
  or built plot or a placed building, it **wraps round it and hugs its outline**, as he says Manor Lords does. The
  preview shows the lane as it will really run, before he finishes the path.
  Claude's pick: where there is no room to go round (a gap narrower than a lane, or the far side is sea or a cliff),
  that stretch shows red and the path cannot be finished there, as cart roads and docks do.
  *Done when* a path clicked straight through a built row is drawn round the end of the row and joins on the far
  side, the houses untouched (R1's test still passes), and a path with no way round is refused in red.

- [x] v1.175 **R3 · A piazza is open ground for walking and carrying.**
  Adam chose "open ground": for people and for carrying, the whole piazza counts as ground you can walk across,
  the same as a lane. Every lane that arrives at its edge, every door on its edge and every stall or building
  standing on it or at its edge are joined to each other straight across the paving (metres plus climb, at the lane
  rate). The outline is meant to be convex (`PiazzaShape.meet` refuses a change that is not; check the ground-made base too), so a straight line between two points of it stays on the paving. This is the
  issue 20 exception made general: for every need and for carrying (`house_efforts`, `Trades.work`, store house
  links, carrier trips, movers), not just water.
  It is not a real lane: no plots are planned from it (v1.169 fronts stay as they are), it costs nothing and the
  paving looks the same.
  Also: let a door or a service hook on to more than one nearby lane (at least one point of each separate network
  within `max_off_lane`) and use whichever gives the least total effort. Today's single hook-on point can leave a
  house cut off while a joined lane runs past its door. First find out, with a test laid out like Adam's town above,
  why his lane across the paving did not join the quarry house; say what it was in `REVIEW.md`.
  The house card must not say "no lane joins this house to the fish stall" for a house on the same piazza as the
  stall. Where a house really is cut off, keep the message.
  Carts (Claude's pick, Adam has not decided: ask at the end): a cart may cross the paving, but enters and leaves
  only where a way without steps arrives.
  The same rule serves piazzettas and second-well piazzas when part B builds them.
  *Done when* a test with a lane at each side of a piazza, a stall by one side and houses on the far edge shows
  those houses buying at the stall, reaching the shrine and wood store, and a fishing house there carrying its
  catch to the stall, with no lane drawn across; and the fresh-start game's numbers are reported before and after
  (reach will get easier: say by how much, and retune nothing without saying so).

- [x] v1.176 **R4 · No lane across the paving.**
  Adam: refuse it, "because it's just not needed". A path may start or end at a piazza's edge (as v1.165 corners
  do) but a stretch across the paving shows red and is not kept. A lane already across a piazza in an old save is
  left alone.
  *Done when* a path clicked across the piazza is refused with a short reason, and one that ends at its edge is
  kept.

- [x] v1.177 **R5 · Reach numbers, and two houses that are wrongly "too far".**
  Adam wants the **chapel** reach raised to **300** and the **church** reach to **400** (`godot/data/households.json`,
  needs `chapel` 260 and `church` 300 today; these are walking effort: metres plus 8 for each metre climbed). The
  shrine (`faith`, 180) stays. Update `TUNING.md`.
  He asked for this partly because of two houses in Porto Vecchio at v1.170 (20 families, a chapel placed a short
  way east of the piazza beside the lane):
  - a plain home at the east end of the row just above that lane, next to the chapel, says it is too far from the
    markets, which stand on the piazza a short walk west along the same lane;
  - a house on the piazza's west edge, beside the stalls, says it is too far from the chapel.
  Both are a short walk on the map, so these look like the R3 faults (the piazza not joining the lanes round it,
  one hook-on point, or steps counted heavily), not real distance. After R3, build a test town laid out like this
  and report each house's effort to the stalls and to the chapel, before and after R3 and before and after the new
  numbers. If either house is still out of reach at the new numbers, find out why and fix the cause; do not just raise the
  number again.
  *Done when* the chapel reach is 300 and the church reach 400, the test town's two houses reach the stalls and the chapel, and the review
  entry gives the efforts.

- [x] v1.178 **R6 · No stone fill inside a block of lanes.**
  Adam: "remove [the] function that game fills inside of roads with stone ... remove that altogether so it just
  leaves it as normal ground". In the boxes view at v1.170 the whole inside of a block enclosed by lanes shows as one
  dark paved slab, under built houses and unapproved plots alike. Find what draws it (`_draw_courts`, the cobble
  `yard_rows`, `_draw_backyards` and the pocket paving `_pave` in `plots.gd` are the candidates) and remove it: the
  ground inside a block is the island's normal ground, with no paving, no levelling and no court walls. The stone
  base under each house stays, and so do retaining walls a house itself needs. Claude's reading: this covers back
  yards too ("altogether"); say in the handoff if anything had to stay paved and why.
  *Done when* before and after pictures of a closed block (normal view and boxes view) show ground where the slab
  was, with nothing floating or cut away.

- [x] v1.179 **R7 · Paving from a house front out to its lane.**
  Not the same thing as R6: this is the thin gap between a row's straight fronts and a lane that bends away from
  them. Today `_apron` paves a fixed `fill.apron` 1.4 m out from a wall that faces a lane, so on a bend bare earth
  (and a dark strip, perhaps the side of the house base) shows between the house and the lane. Adam liked a
  mockup with the gap filled. The apron runs **all the way to the lane's edge**, in the lane's own surface so it
  reads as the lane widening, up to a limit in data (Claude's pick: 4 m; deeper than that is left as ground). It
  covers the dark strip along the wall foot: find out what that strip is and say so.
  *Done when* a row on a bend has no bare ground or dark strip between its fronts and the lane, in pictures taken
  on the island's slope.

- [x] v1.180 **R8 · Every placed building snaps to the road, door facing it.**
  Adam: "Every placed building should snap to road, with door facing road."
  Today (v1.147, issue 14: `place_spot`, `can_turn`, `place_turn`): a whole building within `place.snap_m` (6 m) of
  a lane slides against it, and R / T turn it a quarter turn, square to the map. It never turns itself to face the
  lane, a lane at an angle leaves it crooked, and `can_turn` leaves out every building with `own_base` (chapel,
  both churches, store house, mule stable), so only the boat houses, cart shed and olive press can be turned at
  all. The shrine and the wood store neither snap nor turn.
  The change: every building the player places from Build, within snap reach of a lane, goes against the lane with
  its **door side facing the lane**, turned to the **lane's own angle** there (any angle, not quarter turns). The
  ghost shows it that way before the click. This covers the `own_base` models too: find which side of each model
  is its door (say so in data, one entry per building) and check its base, terrace and footing still sit right
  when turned to any angle. Overlap and kept-clear checks must use the turned footprint, not a square to the map.
  R / T still turn it by hand (Claude's pick: a quarter turn from the facing the game chose), saved with the game.
  Away from any lane it is placed as now.
  Not changed: a well; harbour pieces (they face the sea); the osteria (faces its well) and the trade post (faces
  its dock), unless there is no such thing in reach; stalls on a piazza (Claude's reading: they stand on the paving
  and are not road buildings; ask Adam at the end whether they should face the piazza's middle or its edge).
  Buildings already placed in a save keep the way they stand.
  *Done when* a test places a chapel, a store house, a mule stable, a shrine and a wood store beside a lane that
  runs at about 30 degrees to the map and each stands square to the lane with its door towards it; R turns one by
  hand; a save and load keeps every facing; and the review entry has pictures of the chapel and the store house.

- [x] v1.181 **R9 · Boats use the boat ramp.**
  Adam: "boat ramps don't work. They should have the boats arriving and leaving from them: there is no animation
  and a boat just sits beached on it."
  Today (`_draw_harbour`, `harbour.json` `slipway.boat`): the slipway is drawn with one gozzo fixed on it as part of
  the piece. It is not a fishing family's boat and never moves. The fishing boats are drawn elsewhere on the shore
  and sail by their own rule. The slipway's only effect is the landing rule (`landing_within`, 5 a boat, not 4).
  The change: the fixed boat comes off. **One ramp holds one boat** (Adam). A fishing boat whose house is within
  landing reach of a ramp takes it as its home (the nearest free ramp; one boat each): it rests on the ramp at
  night, pitched along the slope with its keel on the skids (the rule in the slipway's data), slides down into the
  water in the morning, sails as now, and is hauled back up in the afternoon. Boats with no free ramp beach beside
  it as now. A ramp with no boat stands empty. No people are drawn. The landing rule and its numbers do not change.
  *Done when* a few frames a second apart show a boat leaving a ramp in the morning and coming back up it in the
  afternoon, a second boat by the same ramp beaching beside it, and an empty ramp where no fishing house is near.
  **The ramp's look (Adam, 14 Dec, same chunk).** His words: it "floats", whereas underneath "it should look solid,
  like rock foundations of other buildings"; and "it just ends in a flat line at the top: it doesn't look like it
  naturally connects to anything". Why: the slipway piece was modelled to sit in a stone quay (see
  `godot/screenshots/kit-harbour/shore-slipway.jpg`), with one thin pier under its top; on the island it is set on a
  natural beach at the fixed `deck_above_water` (1.2 m) with no quay round it and no look at the ground under it.
  The change, as in the side-view mockup Adam agreed:
  - **Solid under the ramp:** rubble stone fills from the underside of the slab down to the beach and the sea bed,
    both sides and the foot, in the same stone and manner as the bases under the houses (`_draw_bases`: battered
    rubble with a stone band). No open air under it from any angle.
  - **A landing at the top:** a paved stone landing, level with the top of the ramp, runs back until it meets the
    ground or a lane, built up solid in the same rubble where the ground is lower. Where the ground behind is
    higher, it is cut in with a short retaining wall, as the piazza is. The capstan stands on the landing. Its
    length has a limit in data (Claude's pick: 8 m; if the ground is not met by then, the landing ends in steps
    down, and the review entry says so).
  - Check it on a gentle beach and on a steeper shore, and that R8's rule (a building by a lane) and the dock
    pieces beside a ramp still meet level.
  *Also done when* pictures from the side and from the sea show no gap under the ramp on both shores, and the top
  joins the ground with no step or floating edge.

- [x] v1.182 **R10 · An annex reads as part of its house.**
  Adam, looking at a woodcutter's house in Cala del Ceppo at v1.170: a small triangle beside it "seems to show a
  tiny little triangle house, but I think it's actually part of the other one". It is: a gap-filling `annex`
  (`plots.gd` `_fill_pockets`), which has no door, holds no family and opens its owner's card when clicked. But the
  boxes view draws it as its own box with a gap line between, and the yellow highlight round a clicked house leaves
  it out. Adam: "drawing these two as one box would be good."
  The change: in the boxes view a house and its annexes are drawn as **one box** (one outline, one colour, no line
  between them), and the highlight round a clicked house goes round the house and its annexes together. Clicking
  either part highlights both. Nothing in the rules changes.
  *Done when* a picture of a house with an annex in the boxes view shows one box, and the highlight goes round both.

**Left out on purpose (do not build):** moving or reshaping a built house by hand; wider roads; any change to how
unapproved plots are planned.

---

## Part P · Planner review (read-only, after Part R)

- [x] **P1 · Read the plot planner and report. Change nothing in the game.**
  Why: five of the issues Adam found on 14 Dec came from the part of the game that turns lanes into plots
  (`godot/scripts/plots.gd`, and the plot parts of `plot_field.gd`): built houses planned again, triangle plots at
  junctions, an annex that looks like a house, stone fill inside blocks, the paving gap on bends. He found each by
  chance while playing, and nobody knows how many more odd cases there are. The planner began as a flat-ground test
  on 9 Dec; hills, the game rules, piazzas and saving were added on top. Do this after Part R, because R1 changes
  how the planner works.
  This chunk is **read-only**: no change to game code or data, no new version of the game. It writes one report,
  `claude/planner-review.md`, and its pictures (`docs/progress/planner-review/`), and publishes those.
  The report holds:
  - **Every rule the planner follows, in plain words**, in the order it applies them, each with its numbers from
    `plots.json` (for example "a leftover with 2.5 m of lane frontage and 16 m² of land becomes its own plot").
    Written for Adam, who is not a developer: short full sentences, no code.
  - **A picture of each odd case** that can be made to happen: junctions at sharp and blunt angles, bends (inside
    and outside), tight loops, a lane ending at a piazza edge, plots round a piazza, slopes, a lane close behind a
    row, two lanes converging. Plan view and boxes view. For each: which rule caused it, in one line.
  - Adam's own examples, to be reproduced and explained: at a junction the game made a triangle plot beside a square
    one where he would merge them into one plot, and below the lane a sliver beside a bigger plot where he would
    cut the land into two four-sided plots. Say what rule change each of his shapes would need, how hard it is, and
    whether the house kit can build it (its corner pieces come at set angles).
  - **Tick-box questions for Adam**: one per odd case, "keep as it is / change to ...", so his ticks become the
    next plan.
  - An honest note on what could not be read or reproduced.
  *Done when* `claude/planner-review.md` and its pictures are published, the game's version label is unchanged, and
  the handoff asks Adam to copy the report to the project.

---

## Part A · Market rules

- [x] v1.183 **A1 · Daily selling cap per good, per market.**
  Each market has a list of goods with one whole number each: the most it may sell in a day.
  Blank = no limit (as now). Zero = that good is not sold at this market at all. No percentages, no fractions.
  What is not sold stays in the store house, so a boat route can take it.
  Adam's example: Town B grows lemons and should send about 90% to Town A, which is short of varied food. He sets
  Town B's lemons to 2 a day; the rest waits in the store house for the boat to Town A.
  Set from the market's own card (icons and numbers, in the card style, not a wall of text). Saved with the game.
  Today a market is a town's piazza and its stalls; after part B each piazzetta is a market with its own list.
  *Done when* a test shows a capped good selling no more than its cap, a zero good not selling, a blank good
  selling as before, and the unsold goods leaving on a boat route.

- [x] v1.184 **A2 · Direct selling from the producer's door, lowest town level only.**
  In a town at the lowest town level, families get a good straight from the producer's house (fish from the
  fishing house, and so on). No stall is needed for it. Once the town is past the lowest level, goods are sold at
  market exactly as now. This reverses Adam's earlier lean against door-to-door selling, for the lowest level only.
  Claude's reading: while this applies, reach is measured from the producer's house.
  *Done when* a new one-well town with a fishing house and no fish stall feeds its neighbours, and the same town
  one level up needs the stall again.

**Left out on purpose (do not build):** the reason on the house card for a capped good ("lemons held for
shipping"); "sent away by boat" / "arrived by boat" lines on the production screens.

- [x] v1.185 **A3 · A town with no dock is reached by gozzo only.**
  Adam, 14 Dec (added while the run was on): "can carry things to other towns if they don't have a harbour, but
  only by gozzo."
  Today (`Routes.cannot`, with boat loading not free): a sea route needs a dock at the sending town; the receiving
  town may have none (the boat is beached and porters unload a few units a day); **any** boat may be used
  (`routes.json` `boats`: gozzo 8, tartana 20, leudo 40); stone and timber need a dock at both ends (X1).
  The change: where **either end of a sea route has no dock, the boat must be a gozzo**. A tartana or a leudo
  needs a dock at both ends. The route panel offers only the gozzo for such a route and says why in plain words
  ("Porto Nuovo has no dock: only a gozzo can be beached there"); a route already set with a bigger boat to a town
  with no dock stops and says the same, until the town gets a dock or the boat is changed. The beached loading
  rule (porters, a few units a day) is unchanged.
  **Stone and timber no longer need a dock** (Adam, 14 Dec, a little later): "stone and timber no longer need dock:
  can transport by gozzo. Got into problem that I ran out of stone, had none on the island, and couldn't transport
  any there because I didn't have a harbour." So the X1 rule that heavy goods need a dock at both ends goes: a
  gozzo may carry stone and timber to or from a town with no dock, beached and unloaded by porters like any other
  good. A town must never be stuck with no stone and no way to bring any (a dock costs stone to build). The
  "stays put: ... has no dock" route message and its Production reason go with the rule. A dockhouse still makes
  loading faster; only the need for a dock is dropped.
  Claude's readings (ask Adam at the end): (a) it covers the sending end too, so a town with no dock may also send
  by gozzo from its beach, where today it could not send at all; (b) the beached loading rate for stone and
  timber is the same as for other goods, a few units a day (say the number in the handoff); (c) "harbour" means a dock (a boat ramp does not count); (d) founding boats, outposts, the
  trading ship and land routes are not changed.
  *Done when* tests show a gozzo route to and from a town with no dock runs, a tartana or leudo route there is
  refused with the reason, a gozzo lands stone and timber at a town with no dock (the scripted game: an island
  town with no stone and no dock gets stone by gozzo and can then build), and an old save's bigger-boat route to a dockless town
  stops with the reason and no error.

- [x] v1.188 **A4 · Fix a fault in R7: paving runs from a house's front and sides, never its back.**
  Adam, 14 Dec, playing a build with v1.179 in it: "this fill in is terrible ... I meant the paving on the ground
  at the BACK of the buildings when I built a new road." He drew a new lane behind a built row, and the game paved
  all the ground between the backs of the houses and the new lane.
  Cause (planner review, rule 40; `_apron`): since v1.179 paving runs out to the lane from **every wall that faces
  a lane** within `fill.apron_max` (4 m). It does not ask whether that wall is the house's front or its back. R7
  asked for paving "from a house front"; the chat that wrote R7 did not catch the difference.
  Adam's rule: **"only to front and sides of house NOT BACK."** The front is the wall with the door (a wedge house's
  nose; both lane walls of a plot planned to run through from lane to lane). The back is the wall opposite the
  front. Paving out to a lane runs from the front and from side walls only. A back wall gets none, whatever lane is
  later drawn behind it: the ground there stays the island's normal ground. A stored (approved or built) plot keeps
  the front it had when it was stored; a new lane behind it never turns its back into a front.
  Claude's reading: the plain 1.4 m strip (`fill.apron`) follows the same rule, so nothing is paved at a back wall.
  *Done when* a test draws a lane behind a built row and no paving appears at the backs; fronts and sides are paved
  as in v1.179; and before and after pictures of a row with a lane behind it are in the review entry.

---

## Part B · Piazzettas and second wells

A town is defined by its **water source**, not its market: each well on a spring founds a town (as built, W1).
That frees markets: one town may have its main piazza market plus markets on piazzettas. A piazzetta is not a town.

- [x] v1.186 **B1 · Draw a piazzetta.**
  A new tool: draw a small square anywhere, Manor Lords marketplace style. The game flattens the ground and charges
  stone, as the main piazza does (L1 levelling), with retaining walls on every cut edge (issue 1 must stay fixed).
  It belongs to a town by the rule placed things already use. Plots line its edges as they do the main piazza
  (v1.169). New roads and piazzettas go round existing houses: never cut, move or downgrade a house (issue 12:
  a replan once lost house levels; add a test that house levels survive drawing a piazzetta beside them).
  *Done when* a piazzetta drawn on flat ground and one on a slope are level, walled, paid for and lined by plots,
  with pictures of both in the review entry.

- [x] v1.187 **B2 · Markets on piazzettas.**
  Stalls can stand on a piazzetta as well as on the main piazza. Each piazzetta is a market of its town: its own
  A1 list, its own reach (measured from the piazzetta), fed from the store house like any stall.
  Stalls are placed by hand, as today. No automatic set-up.
  *Done when* hilltop houses out of reach of the main piazza are fed by a stall on a piazzetta near them.

- [x] v1.189 **B3 · Piazzetta area counts for town level.**
  The town level's piazza requirement uses the **total** area of the town's main piazza, its piazzettas and any
  second-well piazza (B4), not only the single largest piazza. Update `claude/town-levels.md` and `DESIGN.md`.
  *Done when* the town card shows the total and a test shows a piazzetta lifting a town over a threshold.

- [x] v1.190 **B4 · A second spring near a town: Adam chooses each time.**
  When a well is placed on a spring near an existing town, the game asks: found a **new town**, or make it a
  **second well for** the nearby town. Asked every time, no default remembered. "Near" is a distance in data
  (Claude's pick; springs sit 31 to 54 m apart on Giannutri and Palmaria, 126 m on Capraia, so those two islands
  must get the question and Capraia's two must not).
  A second well for the same town **gets its own piazza, and that piazza's area counts towards the town level
  total** (Adam, 14 Dec). It gives water reach from where it stands. It does not make a new purse, name or book.
  *Done when* both answers work on Giannutri's closest pair of springs, and saving and loading keeps the choice.

**Left out on purpose (do not build):** redrawing the original piazza with the drawing tool; percentages, prices,
new stall artwork; automatic stall set-up.

- [x] v1.192 **B5 · The Piazzetta button is missing: Adam cannot draw one. DO THIS NEXT, before Part C.**
  Adam, 14 Dec, playing v1.188: Build > "Town and water" shows only the Well. Read in the code: the Build menu
  (`game_ui.gd` `build_groups`) shows a kind only if it is in `field.service_order()`, which in the real game is
  `play.json` `services`. `ui.json` names `piazzetta` in the "town" group and `households.json` has its entry, but
  `piazzetta` is not in `play.json` `services` (nor in `households.json` `services.order`). So B1, B2 and B3 work
  only when a script calls them. B1's own notes said the three-click drawing "has not been seen working by eye".
  - Put the Piazzetta card in the Build menu in the real game, with its price and an icon.
  - **Test it the way Adam plays it, not by calling the function:** drive the real input (pointer moves and
    clicks sent as input events through the menu and the tool): open Build, the group, the card, three clicks,
    and a piazzetta stands there. Also: the rectangle follows the pointer after the second click, the panel shows
    the price or the reason, right-click and Escape start again, a refused spot says why, and a stall can then
    be placed on it by clicks.
  - Check the same for everything else this run added that the player must reach: B4's choice (second well or
    new town), A1's selling caps, R9's boat ramp, and say for each how the player gets to it. **From here on, no
    chunk with a player tool is done until it has been reached through the real menu by input events**, and the
    review entry says so.
  *Done when* a test that sends only input events draws a piazzetta in the fresh-start game and places a stall
  on it, pictures show the card in the menu and the rectangle while drawing, and the review lists each tool
  added in this run with the menu path to it.

Why this is wanted: `towns.json` gives every piazza a 9.5 m radius (about 283 m²) and lists 11 kinds of stall;
on a rough estimate about 9 fit, so one piazza is nearly full once most goods exist.

---

## Part C · Mules

Today (`godot/data/carrying.json`, `godot/scripts/carrying.gd`): 3 mules per stable, one town-wide pool, used
before porters; no locks and no carrying order.

- [x] v1.191 **C1 · Pool plus locks.**
  Mules roam to any job by default (as now). The player can **lock a mule to one building** (a store house, a
  quarry, any building that sends or receives goods), as Manor Lords does with oxen. A locked mule carries only
  that building's goods, in or out, and nothing else, even when idle. Lock and unlock from the building's card and
  see it on the stable's card. One building only: no locking to a whole chain.
  The production chain screen's blue storage boxes keep showing mules as "X of Y busy"; locked mules count there.
  Adam's example: in Porto Vecchio, fish and shellfish sat in the store house "waiting for a carrier" because wood
  took the day's carrying first. One mule locked to the store house fixes that.
  *Done when* a test repeats that shortage, locks one mule to the store house, and the fish reaches the stalls.

- [x] v1.193 **C2 · A fixed carrying order.**
  Roaming carriers take jobs in this order: **food to stalls first, then building materials, then everything
  else.** No setting for the player. Claude's reading: the order covers the whole shared pool (roaming mules and
  porters), and yesterday's waiting stored goods no longer jump ahead of today's food.
  *Done when* a test with too little carrying shows food delivered, then building sites, then the rest waiting.

---

## Part D · Carts and cart roads

Today: 1 cart per cart shed, used before mules, only along a way with no steps from end to end (`cart_grade` 0.2).
Steps end up on most lanes, so carts are rarely useful. Between towns there are boat routes and, since C3, land
routes; a land route ignores lanes and roads and never uses a cart (see D3).

- [x] v1.194 **D1 · A cart road the player draws on purpose.**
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

- [x] v1.195 **D2 · The store house is the changeover.**
  A delivery may go part of the way by cart and part by mule or porter, changing over at a **store house**. Today a
  cart must run the whole way or stand idle. Adam's example: on Capraia no cart can reach either quarry or either
  wood, so mules bring stone and wood down to a store house on the coastal strip and carts take it on from there.
  *Done when* a test shows stone going quarry → store house by mule and store house → building site by cart, and
  the cart shed's card counts those trips.

- [x] v1.196 **D3 · Land routes between towns use the roads and the carts.**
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

## Part E · Lime kiln model and smoke (last)

Added by Adam on 14 Dec 2026. The work is already built on branch `kit-limekiln` (built 14 Dec, not merged).

- [x] v1.197 **E1 · Merge the lime kiln and its smoke.**
  - Merge `origin/kit-limekiln` into `godot-v1`. The only expected conflict is `godot/README.md`, where both sides
    added a section at the end: keep both. If `plot_field.gd`, `main.gd` or `households.json` clash because of
    Part R, keep both changes.
  - Run `godot --headless --path godot --import` (new `.glb` and a new `class_name` script, `kiln_smoke.gd`).
  - Check: `--play --freshstart --smokecheck` prints "Smoke check: PASS". Take PC-renderer pictures with
    `--kilnsmoke --camat=lime_kiln --camfront --camyaw=35 --camdist=12`. The puffs have not been seen on the PC
    renderer yet, so look at them up close and say honestly how they look.
  - Also confirm a kiln smokes on a real burn day (not just with `--kilnsmoke`). In the branch's test game the kiln
    was idle on the last day.
  - Publish as its own version, "Lime kiln and its smoke". Details are in the branch's `godot/README.md` section.
  *Done when* the merge is on `godot-v1`, the smoke check passes, the pictures are in the review entry with an
  honest note on the puffs, and a kiln is seen smoking on a real burn day.

---

## Part S · Speed review (read-only; before Part H)

Added by Adam on 14 Dec 2026, to be done at the end of this run. He is enjoying the game, but "running performance
and lag makes it unplayable": a long three-town game slowed right down until he reloaded it, there is a long hang
every night, and approving a single plot hung for 5 to 6 seconds.

- [x] **S1 · Measure, report and suggest. Change nothing in the game.** (done 14 Dec 2026: report in `claude/speed-review.md`, logs in `docs/progress/speed-review/`; no game change, no new version)
  The whole brief is `claude/speed-review-brief.md`: read it and do what it says. It was written for a separate
  session, so read its "Rules" this way for this run: this chunk is read-only for the game (no change to game code
  or data reaches `godot-v1` or `main`, no new version label); temporary measuring code stays on a scratch branch
  (`scratch/speed-review`) and is not merged; the only things published are the report `claude/speed-review.md`,
  its logs and pictures under `docs/progress/speed-review/`, and anything newly measured in
  `claude/engine-facts.md`.
  Measure on the newest `godot-v1`, with everything this run has built in it, and say which of this run's chunks
  made the night pause or the hang after approving a plot better or worse (R1 changed how plots are stored; R3
  changed the reach network; R6 took away the paving inside blocks).
  *Done when* `claude/speed-review.md` is published with the numbers, the causes most costly first, suggestions
  with the time each should save, its risk and its size, and a tick-box question for each; the game's version label
  is unchanged; and the handoff asks Adam to copy the report to the project.

---

## Part H · Piers drawn like paths (after Part S, before Part T)

Added by Adam on 14 Dec 2026, to go at the very end. Big: about the size of the cart road tool. If the run is short
of time, Part S (the speed review) matters more than this part.

Today a dock is one fixed thing (`harbour.json` `dock`: a chain of three walkway pieces and a head, about 17 m,
`dock_length()`), placed on the shore, the same every time. Routes, the trade post, founding and outposts all ask
for "the town's dock" as one spot (`_dock_of`, `docks_by_town`). The dockhouse stands out from the shore. The kit
has walkway pieces of 2.4 m and 4.8 m and a head; quay wall pieces exist as models only.

Adam's decisions (tick-box answers and his own words, 14 Dec):
- A pier is **drawn like a path, in straight lines**. It starts from the shore (or later from a quay).
- **A longer pier holds more boats.**
- It **costs wood and stone by its length.**
- **The old fixed dock stays** as it is, and can be **extended further out, into deeper water**.
- **Water depth is a new rule**: bigger boats need deeper water.
- **The dockhouse is placed not on the shore but on a pier (or, later, a quay).** It is the harbour's fixed point.
- Quays: "a nice idea, maybe a later level town". **Not in this part.**

- [x] v1.198 **H1 · Draw a pier.**
  A Build tool: click on the shore, or on the end or side of a dock or pier already there, then click out over the
  water; the game lays walkway pieces along that **straight** line and a head at the end. Length snaps to whole
  pieces (2.4 m and 4.8 m), so nothing is cut short. A click from an existing pier makes a branch (L and T shapes);
  branches meet at right angles or at the kit's own angles, whichever the pieces allow (say which). The old fixed
  dock is still on the Build menu as a quick option and can be extended the same way from its head. Piles reach the
  sea bed; the deck keeps the harbour's one deck height. Refused in red, with a reason, over land, through another
  pier or building, or across a boat course that has no other way.
  Cost: wood and stone for each piece (numbers in data; Claude's pick to start: in line with the fixed dock's cost
  for the same length), shown on the ghost before the click. Taking a pier away gives part back, as other buildings.
  All the piers and docks joined to each other are **one harbour** of their town.
  *Done when* a straight pier, an L and a T can be drawn from the shore and from the old dock, each costs by its
  length, and pictures show them on a gentle and a steep shore.

- [x] v1.199 **H2 · Berths and water depth.**
  **Berths:** a harbour holds as many boats as its length allows: one berth for each stretch of free pier side
  (Claude's pick: a berth every 4.8 m on each side, in data; the head counts as one). The route panel and the
  boat panel show "berths: used of total". A boat with no free berth cannot load or land that day and says so in
  plain words; it is not lost. Say in the handoff what limited boats at a dock before this, if anything did.
  **Depth:** each boat kind needs a least depth of water at its berth (data; Claude's picks to start, for Adam to
  tune: gozzo any water a pier stands in, tartana 2 m, leudo 3.5 m). The sea bed is already known to the game.
  While the pier tool is picked, the water is shaded by depth band so Adam can see how far out he must build. A
  route is offered only the boats its harbour can berth at both ends, and says why not ("Porto Vecchio's pier does
  not reach deep enough water for a leudo: build it further out").
  This sits on top of A3: a town with **no** dock is still reached by gozzo only, beached; a town whose pier stands
  only in shallow water takes a gozzo at the pier; deeper piers take the bigger boats.
  Old saves (Claude's pick, ask Adam at the end): a dock already standing counts as deep enough for the boats
  already sailing from it, so no running route breaks; new routes follow the depth rule.
  *Done when* tests show berths filling and a boat waiting for one, a leudo refused at a shallow pier and accepted
  once the pier is extended, and an old save's routes still running.

- [x] v1.200 **H3 · The dockhouse stands on a pier and is the harbour's fixed point.**
  Adam: the dockhouse is placed "not on shore but on a pier OR a quay". The dockhouse is placed on a pier (it snaps
  to the pier's side or head, deck to deck, facing along it; R8's facing rule does not apply to it). It is the
  harbour's **fixed point**: everything that asks for "the town's dock" (routes, trade post, founding, outposts,
  carriers bringing goods to the boats, the gozzo rule's "has a dock") uses the dockhouse's spot when the harbour
  has one.
  Claude's reading (ask Adam at the end): a harbour with no dockhouse yet still works, with its fixed point where
  its first dock or pier meets the shore, so a young town is not stuck needing a dockhouse before any boat can
  call. A dockhouse already standing out from the shore in an old save stays where it is and still counts.
  *Done when* a dockhouse can be placed on a drawn pier at each of its levels, routes and the trade post use its
  spot, a harbour with no dockhouse still runs, and an old save loads with its dockhouse and routes working.

**Left out on purpose (do not build):** quays (a later town level, Adam); curved piers; new pier or quay models;
people or cranes working.

---

## Part T · The top bar, and tracking a good on the map (the very end, after Part H)

Added by Adam on 14 Dec 2026, to go at the end of the run. Agreed in a chat that looked at Manor Lords' and
Foundation's bars with him and made a mockup (a design canvas, "Borgo top bar"; Code cannot open it, so it is
described here in full).

Today the bar shows: the town name, coin, stone, wood, families, approval, four percentages (water, food, fuel,
faith), the clock, Menu, Map and Test tools. Adam: "They have workers free. We do need gozzo or boats free."
His models: Manor Lords (one thin row of icon and number pairs, the settlement's name in a plate in the middle,
unassigned families and unassigned livestock shown beside the totals, goods folded into categories that open on
hover, total against surplus) and Foundation (the same in grouped boxes; a right-click on a resource tracks it in
the world).

- [x] v1.201 **T1 · The new top bar.**
  One thin row, **icons with numbers, not words** (Adam, of a first mockup with labels: "this is very text heavy";
  he then sent Manor Lords' bar as the example). The game's own icons (`godot/ui/icons/`). The town's name in a
  plate in the middle with its level beside it. Left of the name, people and needs; right of it, coin and goods,
  then the clock, Menu and Map. It must fit a 1908-wide window with room to spare and still work at the other two
  window sizes the game is checked at.
  Left, in this order:
  - **Families**: the total, and beside it in green how many are **free** (no trade and not staffing anything).
  - **Room for more**: how many more families the town's approved plots and houses can take (house icon).
  - **Carriers free**: porters free of total; mules free of total.
  - **Boats free, by kind**: gozzo, tartana, leudo, each free of total (a kind the town has none of is left out).
  - **Approval** as a percentage.
  - **Water, food, fuel, faith as percentages** (Adam: "Food / Fuel: keep percent").
  Right, in this order:
  - **Coin**, with its change a day beside it in green or orange.
  - **Building materials**: stone, wood, lime, tiles, each showing what is **spare** (held, less what is promised
    to building sites and upgrades already under way), as Manor Lords' surplus.
  - **Stuck**: a count of things that cannot go on (a route with no free boat, a family waiting with no room, a
    site short of a material, goods waiting for a carrier). Hidden at zero.
  Colours: a free count is green; a number that is short or missing is orange.
  **Hover** (plain words, short):
  - families: the count by trade, the free ones, room for more;
  - boats: each boat kind by what it is doing (fishing, on which route, free), and berths used of total once
    Part H is in;
  - building materials: held, promised and spare for each;
  - the town's name: its level, and each thing the next level asks for with how far along it is;
  - stuck: one line for each thing.
  **Click** a number or a line in a hover panel and the camera goes to the cause (the building, the route's dock,
  the house), or the right screen opens (Production for a good), as the Production screen's reasons already do.
  The bar shows the town the player is in, as now; the town switcher stays on the name plate.
  Claude's picks (ask Adam at the end): no headings over the groups, as Manor Lords (Foundation has them); Test
  tools moves into the Menu; a day number is not on the bar.
  *Done when* pictures at the three window sizes show the bar in one row with nothing cut off, the free counts
  match a test town's real numbers (families with no trade, idle porters and mules, boats not on a route or
  fishing), spare is held less promised, each hover panel reads right, and a click on a stuck line moves the
  camera to its cause.

- [x] v1.202 **T2 · The icons the bar needs.**
  The game has no icon for: a porter, a mule, a tartana, a leudo, lime, tiles, approval, "stuck". Make them the way
  the existing icons were made (same tile, same light, same angle, a `master` and a small one), and any others T1
  turns out to need. The gozzo is the existing `fishing` icon. Similar icons must differ by shape, not just colour
  (the rule from the island run).
  *Done when* the full set is shown side by side in the review entry and none can be mistaken for another at bar
  size.

- [x] v1.203 **T3 · Track a good on the map.**
  Adam wants what Foundation's Resource Tracker does. Checked on 14 Dec: in Foundation a **right-click on a
  resource in the top bar** switches tracking of that resource on and off, and icons for it then show above things
  in the world, kept up to date (Polymorph's 1.8.1 notes). Whether Foundation shows amounts or loads on the move
  was not confirmed; Adam wants those here anyway ("how many are being transported / where they are / stored").
  Step 1, the simple version: right-click a good in the bar (or pick it in the Map's layers, or on the Production
  screen) and the good's icon shows above everything that has it or handles it: the houses that make it, store
  houses and stalls that hold it, sites it is promised to. Right-click again, or Esc, switches it off. One good at
  a time. Works for every good, not only those on the bar.
  Step 2, the fuller version (Adam said yes to both): beside each icon, **how much is there**; for a maker, how
  much a day; **loads on the move** drawn as a line along the way they go (lanes, piazza, boat course), with the
  amount, using the trips the game already works out; and anything **stuck** in orange with a short reason (no
  stall in reach, waiting for a carrier, no free boat), the same reasons the Production screen gives.
  His own case as the test: in Porto Vecchio at v1.170 one fishing house's 3 spare fish never left the house. With
  fish tracked, that house must stand out at a glance: 3 fish, no line leaving it, the reason beside it.
  Cheap to run: nothing is worked out each frame that the day's rules have not already worked out; see what Part S
  found before choosing how often it redraws.
  *Done when* pictures show stone and fish tracked in a three-town game (holders, makers, moving loads, one stuck
  case), right-click switches it on and off, and frame time with tracking on is reported.

---

## Part G · Changing plots by hand (after Part T)

Added by Adam on 14 Dec 2026. It came out of the planner review (`claude/planner-review.md`): he did not like
several shapes the planner suggests (narrow wedges at junctions, triangles where widening the neighbours was the
plainer choice, small loops) and none of the fixed rules offered for small loops. His answer: "What if the game had
a function that I could change shapes? It auto-suggests some; I don't like them and want to change them." The
planner keeps suggesting as now; this lets him change a suggestion before he approves it. Agreed from a mockup (a
design canvas, "Borgo plot editing"; Code cannot open it, so it is described here in full).

The way it works, **pick first, then choose** (his):
1. The game suggests plots as now.
2. He clicks a suggested plot to pick it. It shows yellow. A click on another adds it to the pick; a click on a
   picked plot drops it; a click on empty ground or Esc clears the pick.
3. A small bar shows "1 plot picked" or "4 plots picked" with the buttons that fit the pick.
4. Nothing is kept until he approves. Approved plots are then fixed for good, as R1 already does.

**Only plots with no house yet and not yet approved can be picked.** Built and approved plots are never touched
by this tool (R1 stands).

- [x] v1.204 **G1 · Pick plots; reshape, merge, delete, undo, approve.**
  - **One plot picked:** handles on its corners. Dragging a handle reshapes the plot. Buttons: **Delete**,
    **Undo**, **Approve**.
  - **Two or more picked:** no handles. Buttons: **Merge into 1**, **Fewer plots**, **More plots** (those two
    are G2; leave them out or greyed until G2), **Delete**, **Undo**, **Approve**.
  - **Merge into 1** joins every picked plot into one plot, however many are picked (Adam: "merge would merge
    selected plots into 1"). The picked plots must sit side by side in one run with shared walls; otherwise the
    button is greyed and its hover says why.
  - **Delete** removes the picked plots and leaves plain ground (not paving). The planner must not suggest a plot
    on that ground again until he asks: keep the deleted ground with the town and in the save, and give a way to
    get the suggestion back (Claude's pick: Undo while the tool is open, and after that a "Suggest plots here
    again" choice on a click of the bare ground with the plot tool on).
  - **Undo** steps back one change at a time, back to what the planner first suggested. It does not undo an
    approval.
  - **Approve** approves the picked plots in the shape they now have, by the same road as the approve brush.
  - **Size limits (Adam asked: "there should be a limit to the size of the house though shouldn't there?").**
    Claude's pick, ask Adam at the end: a hand-made plot obeys the same limits as the planner's own
    (`plots.json`: front width between `width_min` 4.0 and `width_max` 9.6 m, depth at least `depth_min`, and
    whatever other limits the planner holds its own plots to; read them, do not copy these numbers). A drag stops
    at the limit and the plot shows red past it; Merge is greyed when the joined plot would be over. Keep the
    hand-made limits as their own numbers in data, set equal to the planner's, so Adam can allow bigger ones
    later (he may want a large house for a rich family).
  - A reshaped corner may not cross a lane, a piazza, a placed building, another plot or an approved or built
    plot; it stops there. Neighbouring suggested plots are not moved by a drag (Claude's pick: the gap left is
    treated as any leftover is today).
  - The house, its floors, door, steps and paving are worked out from the hand-made shape by the same code as
    for a suggested plot. A shape the house builder cannot roof or give a door on its lane is refused in red
    before approval, never after.
  - Changed, merged and deleted plots survive a lane being drawn nearby, rent day, and save and load, as approved
    plots do since R1. An unapproved hand-made shape that a new lane would cut is given back to the planner
    (Claude's pick), and the game says so.
  - Input stays apart from rules: the picking and dragging live with the other tools' input; the checks (limits,
    clashes, can it be built) are rule code that a test can call without a mouse.
  - Mind speed: approving one plot hung the game for 5 to 6 seconds in Adam's three-town game (see Part S). Do
    not re-plan and redraw the whole town on each drag step or each button press; use what Part S found.
  *Done when* a test picks one suggested wedge and drags it to a legal shape, merges two neighbours, is refused a
  merge that is too wide, deletes a plot and sees no new suggestion on that ground, undoes each step, approves,
  and finds the same shapes after a new lane, a rent day and a save and load; and pictures show each step in a
  real town: pick one, pick four, merged, deleted, approved and built.

- [x] v1.205 **G2 · Fewer plots and More plots.**
  With two or more side-by-side plots picked, **Fewer plots** takes the land of the whole pick and cuts it again
  into one plot fewer, evenly; each further press takes one more away (Adam: "if I clicked 12 plots and clicked
  fewer it might turn this into 11, then 10, then 9"). **More plots** goes the other way, one more each press.
  This is not Merge: Merge always ends with one plot.
  - The cut uses the planner's own way of dividing a stretch (shared walls square to the lane, slopes, corners),
    with the count forced, not a new divider.
  - Fewer plots is greyed when one fewer would make any plot wider than the limit; More plots when one more would
    make any narrower than the limit. The hover says why.
  - The new plots stay picked, so he can press again, then Approve or Undo.
  *Done when* a test takes a run of plots down by one, three times, and up by one, each time with even widths
  inside the limits and the same outer outline, is refused at both limits, and pictures show a run of four
  becoming three and then five in a real town.

**Left out on purpose (do not build):** drawing a new plot from nothing on bare ground; changing a plot that is
approved or has a house; curved plot edges.

---

## Part M · A small mule stable (the very last, after Part G)

Added by Adam on 14 Dec 2026: "I need a smaller footprint mule stable for really steep terrain, maybe half
current size, similar to lime kiln or this photo." His photo is `docs/progress/small-stable/adam-reference.png`:
a tiled building seen from above, with a black box he drew round about half of it. The stable today
(`kit_buildings3.json`) is 9.3 x 5.7 m with its lean-to, holds `mules_per_stable` 3 mules and costs 70 coin.

- [x] v1.206 **M1 · The small mule stable.**
  - A second building beside the big stable, which stays as it is. Its own name in the build menu (Claude's
    pick: "small mule stable").
  - **About half the footprint** (Adam): roughly 4.5 x 5.5 m all in, about the lime kiln's ground. No lean-to.
    Check it against the lime kiln's real size once Part E is merged.
  - **One mule** (Adam). **A third of the big stable's price** (Adam), rounded, and its upkeep worked out the
    same way from the big one's; both as data.
  - A new model made the way the big one was (`tools/kit/props/buildings3.py`, same conventions, the shared
    outside textures, no new texture files): the same family of building, one open stall under a timber lintel,
    a small hay loft over it, tiled roof. Solid rubble footing down the slope, as the other buildings, since
    steep ground is what it is for.
  - It counts as a mule stable everywhere the rules ask for one (carrying, C1's pool and locks, the pop-up, the
    top bar's mules free, the fresh-start town's own choice of when to build one): read mules from each stable's
    own number, not one number for every stable.
  - It snaps to the lane with its door facing it and can be placed on ground too steep for the big one (R8's
    rules; say in the review how steep each will take).
  *Done when* pictures show it beside the big stable and beside a house for size, on a steep lane in a real town,
  a town with one small stable has 1 mule and carries what 1 mule should, a town with one of each has 4, and an
  old save loads with its stables unchanged.

---

## Part W · The water line and cisterns (the very end, after Part M)

Added by Adam on 14 Dec 2026, from maps made in chat: "I think I want to forbid house plots outside the water
accessible line: if a house is too far, they don't spawn there." Then, of a cistern: "Ooooh I like the cistern
idea ... could a cistern fed house only be a level 1-2 house max?", and of the redrawn Capraia map: "looks good,
that decides cistern." The maps are in `docs/progress/water-line/` (made from the ground files with the game's own
numbers: water reach 140, effort = metres + 8 x climb, the house steepness limits in `plots.json`).

What the maps found: with a well on every spring, 27% of Capraia's land is within the wells' reach (21% once
ground too steep for a house is taken out), 83% of Giannutri's and 74% of Palmaria's. Height is what stops it: a
house more than about 17 m above its well is out of reach whatever the lane. On Capraia another 18% is buildable
ground beyond the wells, in about nine pockets of 350 to 2,100 m2; 61% is too steep for any house.

Mind this before building: trades are families in houses (the woodcutter, quarry, vine and olive families live
by their resource). W1 therefore also stops those homes beyond the line; W2's cistern houses are how they come
back. Do W1 and W2 as one published version if W1 alone would leave the fresh-start game or Adam's kind of town
(woodcutters and a quarry up the hill) unable to work, and say which you did.

- [x] v1.207 **W1 · No house plots beyond the water line.**
  - A plot is suggested, and can be approved, only where a family living there would have water in reach: the
    same measure the water need already uses (`households.json` `needs.water.reach`, along the lanes, the piazza
    as open ground), from any well, second well or (W2) cistern of the town. Do not write a second measure.
  - A lane beyond the line can still be drawn; it just gets no plots. Placed buildings are not limited.
  - **Houses already built or approved beyond the line stay** and are never removed (R1 stands). Old saves load
    unchanged.
  - **Show the line.** While the Roads or Approve plots tool is picked, the ground in reach is marked (a soft
    edge line or tint, in the manner of D1's green, amber and red), so Adam can see why a stretch of lane has no
    plots. A lane stretch with no plots for this reason says so on hover.
  - The line moves when lanes, a piazza or a well change. Work it out when those change, not every frame; see
    Part S for what is cheap.
  - A Test tools switch and a flag turn the rule off (plots anywhere, as before).
  - The fresh-start game must still pass: its own town must lay lanes and approve plots inside the line. Report
    how many of its houses the rule moved or stopped.
  *Done when* a test draws a lane from a well up a hill and plots stop where the water reach ends, a house built
  beyond the line before the rule survives a rent day and a save and load, pictures show the marked ground on
  Capraia and on one other island, and the review says how the measured line compares with the map in
  `docs/progress/water-line/capraia-well-and-cistern.png`.

- [x] v1.208 **W2 · Cisterns.**
  - A new placed building, the **cistern** (rainwater tank). It needs **no spring**. Build menu, "Town and water".
  - Houses in reach of a cistern, and not of a well, are **cistern houses: they stop at level 2** (Adam). They
    count as having water. A house in reach of both a well and a cistern is a well house and can reach any level.
  - **How many houses a cistern serves.** Adam was unsure about a reach rule and leaned to "it can only serve x
    houses". Claude's pick, ask Adam at the end: a cistern serves **at most 8 houses**, the nearest by walking
    effort, and none further than the water reach a well has; both numbers in data. More houses need another
    cistern. The house card says which cistern feeds it, or "this cistern is full" when it is why a house has no
    water, and the cistern's card lists its houses and how many more it can take.
  - W1's line then includes ground a cistern can serve, while it has room.
  - **Cost** (Claude's picks, ask Adam): stone and lime to build (lime seals the tank; the lime kiln comes with
    Part E), a small coin upkeep a day. All in data.
  - A level cap must read plainly: a cistern house that has met level 2's needs says "rainwater only: this home
    cannot go past level 2; it would need a well in reach", and is not counted as a "stuck" family on the top bar.
  - A model made the way the other small buildings are: a low stone tank with a vaulted or flat paved top, a
    small well-head and bucket, a rain spout. About 4 x 4 m, so it fits the small pockets on a hillside. Solid
    rubble footing down the slope.
  - **Not in this chunk (Adam: "running dry is idea for later"):** cisterns never run low; no seasons or rain.
  - Reach it through the real menu by input events, as B5 requires of every player tool.
  *Done when* a test places a cistern on bare hill ground beyond the wells, plots appear round it, eight houses
  are fed and a ninth is not, a cistern house rises to level 2 and no further while the same house beside a well
  goes on to level 3, a woodcutter family can live by woods beyond the well line on cistern water, pictures show
  a cistern pocket on Capraia's hillside, and an old save loads unchanged.

---

## Part N · A fourth island, from Adam's sketch (last of all, after Part W)

Added by Adam on 14 Dec 2026. He drew an island and asked for it to be made and **added to the game** in this
run: "make another island; add level 1 resources to it too", then "this new island should be a little smaller,
about 50 to 75% of max supported pop of Capraia; add in a little terrain, steep enough to add height to houses,
not steep enough that it can't be built there."

What is in the repo for this:
- `docs/progress/island4/adam-sketch.png`: his sketch. Green line = the coast. Brown strokes = "high, impassable
  mountains". Two blue marks = wells (springs).
- `docs/progress/island4/adam-blue-lines.png`: his blue lines drawn on the first design picture. They mark where
  the "little terrain" goes on the two plains.
- `docs/progress/island4/design.png`: the design picture he saw last (made in chat, sized by sums).
- `tools/island/island4/island4_sketch.json`: the coast outline in metres, the two springs, the resources, on a
  grid of half 132 at 1 m; and three masks on that grid (`land.png`, `mountains.png`, `banks.png`).
- `tools/island/island4/island4_draft.bin`: a rough draft of the ground in the game's file format. **A size check,
  not the ground to ship**: its mountains and banks are plain bumps.

- [x] v1.209 **N1 · Make the island's ground.**
  Make it the way Giannutri and Palmaria were made (`tools/island/make_island2.py`, a source file, a `.bin` and a
  `.json`, `check_island.py`; read `tools/island/ISLANDS23.md`), adding to the tool only what this island needs.
  - **Shape:** his coast, about 234 m by 164 m (land about 26,400 m2). North is up in his sketch.
  - **Mountains:** a spine of high ridges where his brown strokes are, running from the south-west coast to the
    north-east arm, with spurs. **Nobody can cross them**: steeper than a lane can be drawn (`plots.json`
    `lane.round.max_grade`) on both flanks along their whole length, and they come down to the sea as cliffs at
    the south-west and on the north coast, so there is no way round on foot either. The two plains are joined
    only by sea. Height is Claude's pick (about 85 m in the draft); it should look high beside the plains.
  - **Two plains,** the small one in the north-west and the big one in the south-east, each with one spring. Each
    spring must pass `check_island.py`'s "fit for a well and piazza" (the draft's north-west spring does not: it
    falls 9 m across the piazza's circle; flatten it or move it a few metres).
  - **"A little terrain" (Adam).** The plains are not flat. Along his blue lines put low banks or folds, and keep
    a gentle fall to the sea, so that most plots stand on ground between `plots.json` `slope.gentle` and
    `slope.steep` (where houses shrink a little and may gain a floor) and **none of the plains is over
    `too_steep`**. Claude's reading of the blue lines, ask Adam at the end: they are the crests of low banks 2 to
    3 m high; they could be stream gullies. Either way keep them easy to walk over: a bank must not cost a family
    its water (check with the reach numbers below).
  - **Size by what it can hold (Adam): 50 to 75% of Capraia's most.** Measured the same way for both islands:
    buildable ground in reach of a well (water reach 140, effort = metres + 8 x climb, over open ground) times
    5 families per 100 m2, plus buildable ground beyond the wells times 2 per 100 m2. By that measure Capraia is
    about 643 and the draft is about 386 (60%): 7,700 m2 of well ground, almost none beyond. Keep the finished
    ground between 50 and 75% and print both numbers from a small script kept in `tools/island/`.
  - **Level 1 resources** (Claude's reading of "level 1": food, fuel and building stone; the json has the spots):
    for each plain a fishing ground offshore, a woods and a quarry rock in reach of its spring; a third fishing
    ground off the north coast. Give the quarry rock a knoll as Capraia has. No vines, lemons, clay or other
    later goods unless Adam asks.
  - A name is needed. Claude's pick, ask Adam: **Gorgona** (the island north of Capraia). Town names for the two
    springs are Code's pick, in the manner of the other islands.
  *Done when* `check_island.py` passes for it, the size script prints its share of Capraia inside 50 to 75%, a
  map like `docs/progress/islands-2-3-maps.png` shows it beside the other three at one scale with springs and
  resources marked, and a slope map shows the plains' share of gentle, sloping and too-steep ground.

- [x] **N2 · Put it in the game.** (v1.210)
  Wire it in wherever Giannutri and Palmaria are (`play.json`, `sea.json`, `stone.json`, `fresh_start.json`,
  `island.gd`, `main.gd`, the chart and sea lanes, the founding of towns by boat; read how they were added and do
  the same). It is reached and founded like the others, on either spring. Place it in the sea where it does not
  crowd the other three (Claude's pick; say where and how far).
  - The two plains are two towns that trade by boat only. Check a land route between them is refused and a sea
    route works, and that neither town's reach or plots leak across the mountains.
  - Old saves must load: the new island simply appears uncharted.
  - Watch speed and size: one more island's ground and plants. Report frame time before and after, and the size
    of `godot-web/index.pck` against the limit in `CLAUDE.md`.
  - If Part W is in, the water line should cover most of each plain; say how much.
  *Done when* a test founds a town on each spring by boat, houses go up on both plains with some standing a
  floor taller on the banks, a sea route runs between the two, an old save loads, and pictures show the island
  from the sea, each plain from above, and a town on a bank.

---

## Part F · Fishing houses, leudos, tuna and anchovies (the very last, after Part N)

Added by Adam on 14 Dec 2026. Every choice is Adam's unless marked "Claude's pick". It uses the berths and water
depth from Part H and the free-boats count from Part T. Each chunk is its own published version, with the usual
rules.

- [x] **F1 · The production graph shows what is left over.** (v1.211)
  - A fishing house feeds its own families first, quietly in the background. The graph shows only what is left
    over, and the carried number matches it. Today it says +5 but transport 4; it should say +5 and 5 carried.
  - The same at every level: a level N house feeds its N families quietly first.
  - Crew families eat their own catch, tuna included. They never sell it to the market and buy it back.

- [x] **F2 · Fishing houses stop at level 4, and the boats change with the level.** (v1.212)
  - Fishing houses reach level 4 at most. Other houses keep level 5.
  - Level 1: 1 gozzo. Level 2: 2 gozzos. Level 3: 1 gozzo and 1 leudo (two families crew the leudo). Level 4:
    2 leudos.
  - A gozzo catches 5 fish. A leudo catches 10 fish plus 5 tuna. Tuna is a new food. All numbers in data.
  - So level 1 gives 5 fish, level 2 gives 10, level 3 gives 15 fish and 5 tuna, level 4 gives 20 fish and
    10 tuna.
  - Claude's reading: tuna is the only deep-water fish for now; the data should allow a second one later.

- [x] **F3 · Upgrade requirements and boats.** (v1.213)
  - Level 1 to 2 takes a free gozzo from the town's boats; no boatyard needed. No free gozzo is a hard stop: the
    Upgrade button cannot be pressed.
  - Level 2 to 3 and 3 to 4 need a boatyard in the town and a berth deep enough for a leudo (Part H's water depth
    rule). The boatyard builds the leudo as part of the upgrade cost.
  - All of these show on the fishing house's card as upgrade requirements, red until met, "Needs a free gozzo"
    included. Free boats also show on the top bar.
  - Old boats vanish on upgrade; they do not go back to the town's boats.
  - If a house drops a level, its boats drop with it. A leudo turns back into a gozzo for free.
  - The third food a level 3 house needs is expected from another town or from trade.

- [x] **F4 · Anchovy grounds and night fishing.** (v1.214)
  - Anchovy grounds are special spots on the map, like shellfish spots (Claude's pick for where and how many).
  - An anchovy fisher family is a house function on shore plots near a ground, like the shellfish family, with
    its own colour and an anchovy stall.
  - Claude's pick: anchovies are their own food, separate from fish.
  - The anchovy gozzo goes out at night and comes back at dawn, with a lamp (lampara) glowing warm on the water.
    Adam wants them to look lovely and a little cute. Take PC-renderer night pictures, close and from the town,
    and say honestly how they look.

---

## Part O · The osteria as a house function (the very last, after Part F)

Added by Adam on 14 Dec 2026. Every choice is Adam's unless marked "Claude's pick". Publish it as its own
version, with the usual rules.

- [x] **O1 · An osteria house.** (v1.215)
  - An osteria can also be a house function, picked like any other trade. The placeable osteria building stays
    as it is.
  - Only a house that touches a piazza or a piazzetta can be an osteria. Any other house does not offer the
    choice, and its card says why ("must touch a piazza or piazzetta").
  - It gets its own new trade colour, different from every colour in use.
  - Out the front, on the piazza paving: tables and chairs, an awning over the door, and pot plants. Use the
    kit's café table and chairs and planters; make an awning if there is none.
  - Claude's pick: an osteria house works like the placeable osteria. It takes wine and serves the level 3
    "osteria in reach" need, with the same reach.
  - Take PC-renderer pictures of an osteria house on a piazza and on a piazzetta, close and from above, and say
    honestly how they look.

---

## Part Q · The freeze log (the very last, after Part O)

Added by Adam on 15 Dec 2026, after reading `claude/speed-review.md`. The review's timings came from a cloud machine
with no graphics card and a scripted game, and it could not reproduce the slow build-up he saw. This chunk gets real
numbers from his own PC and his own game. He asked for the log; the details below are Claude's picks. Publish it as
its own version, with the usual rules.

**Measure only. Make no speed fixes here.** None of the review's suggestions (A to L) is approved yet.

- [x] **Q1 · A log of every freeze, written while Adam plays.** (v1.216)
  - Whenever one frame takes longer than a limit (start at 250 ms, in data), write one line to a log file: the real
    time, the game version, the game day and speed, how long the freeze lasted, and **what set it off** in plain
    words: end of day, a ship or route's news, a family arriving, a plot approved, an upgrade approved, a lane
    drawn, a lane deleted, a building placed, a save, a load, or "not known".
  - On the same line: how many whole redraws ran in that frame and how many of them planned the plots again; the
    time in each main part (planning plots, the families' day, the uphill map, lanes, yards, buildings, houses, town
    life, autosave); and the counts of towns, families, houses, building sites, lanes, boats, scene nodes and draw
    calls, memory in use, and whether Movers is on.
  - **Drawing a lane must be covered well.** On 15 Dec Adam reported a hang of about 4 to 7 seconds when he draws a
    road in a later game. Split that case into: finding the way round what is there, planning the plots, and the
    redraw. Say whether the time is spent while the lane is being drawn or when it is finished.
  - **The slow build-up.** Also write one plain line every 60 real seconds, freeze or not: average and worst frame
    time, script time, the same counts, and minutes since the game was opened or a save was loaded. That shows what
    climbs as the game slows down and what a reload clears.
  - The log must not slow the game: keep lines in memory and write them out every few seconds and on quitting, never
    in the middle of a freeze being timed. Keep the last few sessions' files and delete older ones.
  - On by default in the PC build, with a Test tools switch, and a Test tools button that opens the folder the
    logs are in, so Adam can find the file and send it. Nothing is sent anywhere by the game. The browser build may
    leave it out.
  - `scratch/speed-review` has stop-watch code that may be useful. Copy only what is needed; do not merge the branch.
  - *Done when* a test forces a freeze from each cause it can script (at least end of day, a plot approved, a lane
    drawn and a building placed) and each gets a line with the right cause and parts that add up to about the whole;
    a test shows what the log itself costs a frame; the rule tests and the save test still pass; and the handoff tells
    Adam in plain words where the button is and how to send the file.

---

## End
A handoff in `claude/` (and ask Adam to copy it to the project): done, what got worse, what to tune next, and
tick-box questions for Adam, including: the fourth island's name, what his blue lines are (banks or gullies), the mountains' height and what "level 1 resources" covers (N1); how many houses a cistern serves and how far, and what it costs (W2); the size limits for hand-made plots, what a drag does to the neighbours, and how deleted ground gets its suggestion back (G1); headings over the top bar's groups or none, and where Test tools goes (T1); the depth each boat needs, a berth's length, old saves' docks and
the fixed point of a harbour with no dockhouse (H2, H3); whether carts may cross a piazza's paving (R3); how stalls on a piazza
should face (R8); what a lane should do
where there is no room to go round a house (R2); the "near" distance for B4; whether the carrying order should be his to
change per town after all; whether cart roads should cost more than lanes.

**For Adam to review at the end of this run (do not build in this run; carry this paragraph into the handoff):** a
tidy-up of the Test tools switches (Adam, 15 Dec: "We have a lot of toggles now. I think a lot of them can be
removed"). There are about 50 in the "Test tools +" list. In the handoff, list every switch in three short groups for
him to tick: safe to remove with the feature left on for good, useful for testing so keep, and too new to judge until
he has played with it. Removing them will not make the game noticeably faster; it makes the panel and the code simpler.

**For the next roadmap, to discuss with Adam first (do not build in this run):** an overhaul of warehouses, carts
and mules and locking them to workplaces (Adam, 14 Dec). It includes a fault he saw: `movers.gd` draws a cart for
every delivery that could go by cart, without counting carts, so a town with one cart shed shows three carts at
once (mules the same). Carry this paragraph into the handoff. Project note: `claude/next-roadmap-discussion-2026-12-14.md`.
