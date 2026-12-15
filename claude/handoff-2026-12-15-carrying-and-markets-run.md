# Handoff: the carrying and markets run (14 to 15 Dec 2026)

**Adam: please copy this file into the project's knowledge.** It is the end of `claude/carrying-and-markets-plan.md`.

The run published every chunk of the plan, one version each, from **v1.173 (R1)** to **v1.216 (Q1)**. Each version has its own
section in `godot/README.md` (what changed, how it was tested, what to switch off) and in `PROGRESS.md` (what got worse).
`REVIEW.md` has one line per version saying whether the player tool was reached through the real menu by clicks.

Live game: https://adamglenwines-beep.github.io/Rio/godot-web/ (label **v1.216 · A freeze log**; a hard refresh may be needed).

## What was done

| Part | Versions | In one line |
|---|---|---|
| R: built houses are never planned again | v1.173 to v1.182 | Approved and built plots are stored; lanes go round what stands; piazzas are open ground; buildings face the road; boats use ramps; a house and its annex are one box. |
| A: markets | v1.183 to v1.185 | Selling caps per market; a new town buys at the door; a town with no dock is reached by gozzo. |
| B: piazzettas and second wells | v1.186 to v1.190, v1.192 | Draw a piazzetta; markets on it; it counts for town level; a second well or a new town (the game asks); the Piazzetta card in Build. |
| C: mules and carrying order | v1.191, v1.193 | Lock a mule to a building; food is carried first. |
| D: carts | v1.194 to v1.196 | Cart roads; carts take over at the store house; land routes use roads and carts. |
| E: lime kiln | v1.197 | The kiln and its smoke. |
| H: harbours | v1.198 to v1.200 | Piers drawn like paths; berths and water depth; the dockhouse on a pier. |
| T: top bar | v1.201 to v1.203 | The new top bar, its pictures, and showing a good on the map. |
| G: plots by hand | v1.204, v1.205 | Change plots by hand; fewer or more plots. |
| M: small mule stable | v1.206 | A small stable for steep ground. |
| W: water | v1.207, v1.208 | No plots beyond the water line; cisterns. |
| N: the fourth island | v1.209, v1.210 | Gorgona's ground from Adam's sketch, then in the sea at (-40, -560), uncharted at first, two towns by boat only. |
| F: fishing | v1.211 to v1.214 | The fish graph shows what is left over; leudos and tuna; a fishing house's boats on its card; anchovies and night fishing with a lampara. |
| O: osteria house | v1.215 | An osteria as a house function on a piazza or piazzetta, with tables, an awning and pot plants. |
| Q: freeze log | v1.216 | A log of every freeze, written on Adam's own PC while he plays. |

All rule test files (70 of them) end "0 failed" at v1.216.

## The freeze log: how to find and send it (Q1)

1. Play the PC build as usual. The log is **on by default**. It writes nothing anywhere but a file on your own computer.
2. Open **Test tools +** (top right). Near the top of the list are **"Freeze log: on"** (the switch) and
   **"Open the freeze log folder"**. Click the second one and the folder opens in your file browser.
3. The newest file is the last one by name, for example `freeze-20261215-201530.log` (date, then time). The last 8
   sessions' files are kept; older ones are deleted.
4. Attach that file to a message to Claude (or paste its text). Nothing is sent by the game itself.

What a line looks like (one per frame longer than a quarter of a second):
`20:15:31 | v1.216 · A freeze log | day 41, speed slow | FREEZE 4210 ms | set off by: a lane drawn (finished) | redraws 1 (1 planned the plots again) | planning plots 2900, the families' day 400, ... | towns 2, families 63, houses 41, ...`
Every minute there is also a plain line with the average and worst frame and the counts, so we can see what climbs
as the game slows down and what a reload clears.

**What the tests saw on the cloud machine (no graphics card, so not the same as your PC):** almost all of each slow
frame there is *drawing the picture* (1.6 to 2.4 seconds, because the processor stands in for a graphics card). The
game's own work is much smaller: in a 30-day town a new lane took about 0.8 s of work in all, of which planning the
plots was 0.2 s and finding the way round 1 ms; the end of a day about 1 s. Your log will show whether your PC's time
goes on the same things.

## What got worse (the whole run)

- **Easier fish.** A fishing family now feeds itself on top of its 5 fish (F1), and leudos add tuna (F2), so food is
  more plentiful early on.
- **But fishing houses stall.** Leudos need a berth with 3.5 m of water (F3). The scripted town's deepest berth has
  3.1 m, so all its fishing houses stop at level 2. A town needs a pier or a deeper dock for leudos.
- **Gorgona looks odd from the sea.** Its mountains read as stacked ledges with spiky tops, not as mountains.
- **Founding needs more boats.** On a sloping spring the first boat's 8 stone is not enough to level the piazza, so a
  second boat is needed (seen on both Gorgona springs).
- **The lampara is dim close up.** Its halo is a plain disc and a bit big at 9 m. It looks right from the town and at 5 m.
- **The night is short.** It is about 25 seconds at slow speed, so the lit anchovy boats are seen only briefly.
- **Osteria houses are rare.** Few houses touch a piazza (one in the scripted town). The awning goes where the line from the piazza's
  centre meets the house, not over its door.
- **Not re-run.** The longer window tests that hang on the scripted town's timing (cisterns, gozzo, markets and some
  others) were not all run again after the fishing changes. The rule tests were.
- **The save test fails** (found at the end of the run, and the same at v1.209): straight after a load, two houses are
  drawn one level apart from before saving; the next five days match exactly. It is a drawing difference, not a
  difference in the game. When it started is not known (the notes last show the save test passing around v1.193).
- **Old load error still there.** A "landing" error still prints when an old save is loaded (it does no harm that the tests could see).

## What I'd tune next

1. Read Adam's first freeze log before touching speed. Then pick from the speed review's list A to L.
2. Let the fresh-start script build a pier, so the scripted town reaches leudos.
3. Soften and shrink the lampara halo. Perhaps make the night a little longer.
4. Put the osteria house's awning over the door that faces the piazza.
5. Add Gorgona to the fresh-start script, as a third town.

## Questions for Adam (tick or write a word)

**The fourth island (N1, N2)**
- [ ] Is "Gorgona" a good name? Are "Cala Scirocco" (south-east) and "Cala Martina" (north-west) good town names?
- [ ] Your blue lines: I made them **low banks** (1.2 m). Should they be **gullies** instead?
- [ ] Mountains: crests 42 to 70 m, highest point 93 m. Higher, lower, or right?
- [ ] "Level 1 resources": I gave it fishing, woods and quarry rock, plus one anchovy ground (F4). Is that what you meant?
- [ ] Its place in the sea: 561 m north-west of Capraia. Right, or move it?
- [ ] The new rules "no lane over a cliff" and "no land way over a cliff" apply on every island. Keep them for good?

**Cisterns (W2)**
- [ ] One cistern serves 8 houses, within a well's reach. More, fewer, further?
- [ ] It costs 25 coin, 4 stone and 2 lime, and 1 a day upkeep. A town with no lime kiln cannot open a hill pocket. Is that right?

**Fishing (F1 to F4)**
- [ ] Should a leudo really need 3.5 m of water at its berth? (This is what stops the scripted town at level 2.)
- [ ] When a house drops a level, I chose that a gozzo it no longer needs simply goes back to the town's boats. Right?
  Also: nothing in the game lowers a house's level yet. What should?
- [ ] The anchovy family feeds 4, like the shellfish family. Right?
- [ ] Anchovy grounds: 2 off Capraia, 1 each off Giannutri, Palmaria and Gorgona. Right?

**The osteria house (O1)**
- [ ] It works like the osteria building, but its own family is the innkeeper and it costs nothing to set up. Should it cost something?

**Plots by hand (G1)**
- [ ] The size limits for hand-made plots: right?
- [ ] What should a drag do to the neighbouring plots?
- [ ] How should deleted ground get its suggestion back?

**The top bar (T1)**
- [ ] Headings over the top bar's groups, or none?
- [ ] Where should Test tools go?

**Harbours (H2, H3)**
- [ ] The water each boat needs: gozzo 0 m, tartana 2.0 m, leudo 3.5 m. Right?
- [ ] A berth's length: right?
- [ ] Old saves' docks: right?
- [ ] The fixed point of a harbour with no dockhouse: right?

**Roads and squares**
- [ ] May carts cross a piazza's paving? (R3)
- [ ] How should stalls on a piazza face? (R8)
- [ ] What should a lane do where there is no room to go round a house? (R2)
- [ ] The "near" distance for a second well (B4): right?
- [ ] Should the carrying order be yours to change per town after all?
- [ ] Should cart roads cost more than lanes?

## For Adam to review: the Test tools switches (do not remove anything yet)

You said: "We have a lot of toggles now. I think a lot of them can be removed." Here is every switch in
**Test tools +**, in three groups, as Claude would sort them. Tick or move any. Removing them will not make the game
noticeably faster; it makes the panel and the code simpler.

**1. Safe to remove (the feature stays on for good)**
- [ ] Trade colours
- [ ] Stall legs reach the ground
- [ ] Portoro for the fountain and church
- [ ] Stone origins
- [ ] Lanes
- [ ] Piazza shape
- [ ] Local materials
- [ ] Building over water
- [ ] Docks matter
- [ ] Dockless towns by gozzo only
- [ ] Piazzettas
- [ ] Markets on piazzettas
- [ ] No paving behind houses
- [ ] Piazzettas count for town level
- [ ] Dockhouse on a pier
- [ ] Land routes use roads and carts
- [ ] Cart changeover at store houses
- [ ] Carrying order (food first)
- [ ] Production records
- [ ] Cargo on deck
- [ ] Boats steer round land
- [ ] Lime
- [ ] Kiln smoke
- [ ] Mills and works
- [ ] Olive press needed
- [ ] Other islands dressed
- [ ] Natural terraces
- [ ] Pots by rule
- [ ] Piazza size counts
- [ ] Piazza levelling
- [ ] House levels 4 and 5
- [ ] Needs after Manor Lords

**2. Useful for testing, so keep**
- [ ] Frame time shown
- [ ] Show boat courses
- [ ] Freeze log, and Open the freeze log folder
- [ ] Carrying free
- [ ] Boat loading free
- [ ] Boats free
- [ ] Sea chart
- [ ] Upgrades automatic
- [ ] Wealth shown on houses
- [ ] Boat routes
- [ ] Routes from store houses, at a set frequency
- [ ] Production limits and reserves

**3. Too new to judge until you have played with it**
- [ ] Water line
- [ ] Cisterns
- [ ] Berths and water depth
- [ ] Pier tool
- [ ] Cart road tool
- [ ] Mule locks
- [ ] Second wells (asked each time)
- [ ] Selling from the door
- [ ] Market selling caps

(The main panel's older switches, such as Growth, Yard things, Uses, Gap filling and Steepness rules, are left out
here; they belong to the field-test tools, not to "Test tools +".)

## For the next roadmap, to discuss with Adam first (not built in this run)

An overhaul of warehouses, carts and mules, and of locking them to workplaces (Adam, 14 Dec). It includes a fault Adam
saw: `movers.gd` draws a cart for every delivery that could go by cart, without counting carts, so a town with one
cart shed shows three carts at once (mules the same). The project note it should go with,
`claude/next-roadmap-discussion-2026-12-14.md`, is not in the repository; it may be in the project's own files.
