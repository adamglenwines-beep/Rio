# DEMO-EFFORT2

Adam's answer to the downhill question of [DEMO-EFFORT1](DEMO-EFFORT1.md) (2 Jan 2027), as its own job.

- **Status:** Done, v1.616 (one question for Adam)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 1b (1 Faults, after DEMO-TEST1)
- **Version run:** v1.616

## Adam's words

"Going downhill costs nothing. I thought i explained this before? When deciding what to do, ask is it realistic? It would be realistic for someone to go up steps slower than going down."

## What Claude found / how to do it

- Until now the rules counted a metre down the same as a metre up (`households.json` effort.climb = 8 for both, in `Track.effort_of`), and a carrier's walk back (and a shopper's walk home, and a rod fisher's) took the time of the way out.
- Now a one-way trip counts 8 for each metre up and nothing for a metre down (`households.json` effort.down = 0, with its "about" line). The way back gets its own effort: the way he came, walked the other way round (`PlotField.back_effort`, `way_back`; `LiveFish.back_eff` in `_send`; a shopper's `eff_home`; a rod fisher's `walk_home`; a round's hops each way round and its way home). No new way is looked for, so no new waiting.
- The drawing (`LiveView.paced`, v1.611) needed no change: it spends the climb's seconds on the metres that climb, and now that going down costs nothing, a walker goes down at his level pace. Arrival times stay what the rules say.
- Saves: the kept ways of an older save are not used (the rules' files changed), so the first minute after loading an older save looks for ways again, as after any version with new rules.
- Made to happen and measured with `claude/jobs/demo/saves/EFFORT1.save` (`tests/qa/effort2_measure.gd`, from the rules' and the drawing's own numbers, no window). The fishing family of zone:12:1, beach (land:zone:12:1) to stall:2, 59.5 m with 15 m up:
  - With the fish, up: before 179.5 effort, 128.2 s; after the same (it is all uphill).
  - Walking back down, empty: before 179.5 effort, 128.2 s, drawn 0.38 m/s on the slopes; after 59.5 effort, 42.5 s, drawn 1.40 m/s the whole way.

## What changes on screen (expected)

- Carriers and shoppers come back down sooner, so they are free again sooner: more trips in a day where the stalls are above the beach.
- Cards that show a trip's effort or pace give less for a trip that goes down: the route arrows' words (Track), a fishing or making house's list of places to carry to (pace, and "far" from the door), the house card's walking effort, the store card.
- A supplier above a stall is more often "in reach" of it from its door (the trip goes down). A supplier below it: as before.
- Rod fishers walk down to the shore quicker than before; their walk home up is as before.

## Questions for Adam

1. **The reach of a need** (water, food and the rest "in reach" of a house: a trip there and back, `Households.effort`) still counts 8 for every metre up or down, as before. If going down is free, a trip there and back would count each metre of height once (up one way), so about half of today's climb: more houses would have their well or stall in reach on a hillside. **Claude's pick, to check with Adam: left as today** (one number to change later). Should it change?

## Not done (kept as they were)

- Which way somebody takes is chosen as before; the way back is the way out walked backwards (realistic for the same steps).
- Two estimates still count a trip there and back as twice the way out: how a round orders its stops, and whether a hand cart beats carrying by hand. They choose, they do not time anything.
- A load sent on to another store house when its own is gone keeps its old half-trip guess.

## Done when

A metre downhill costs nothing in the rules; the way back has its own time; walkers go up steps slowly and come down at their level pace; goods arrive when the rules say.

## Saves

- [EFFORT1.save](demo/saves/EFFORT1.save)

## Log

- 2 Jan 2027: made from Adam's answer to DEMO-EFFORT1.
- 2 Jan 2027, built on branch `claude/demo-effort2` (no version yet). Made to happen and measured with EFFORT1.save as above: the walk back down 128.2 s before, 42.5 s after, drawn at 1.40 m/s all the way; the way up unchanged. Checked: 10 new checks in `walker_test.gd` (free downhill, the way back's own effort, the pace down) and 4 in `rounds_test.gd` (a hop each way round); all 253 rule tests pass. Measured from the rules' and the drawing's own numbers without a window; not seen on screen or on Adam's PC.
- 2 Jan 2027, **v1.616.** Joined to godot-v1 on top of v1.615. Checked again after the join: boats_live, carriers_now, carry_now, carrying, live_arrows, live_fish, live_goods, walker, who_carries, step_ashore, rounds, quay_walk; the 14 stories.
