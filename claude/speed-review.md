# Speed review (plan chunk S1) · 14 Dec 2026, measured on v1.197

For Adam. This is a review only. Nothing in the game was changed and there is no new version.
The stop-watch code I used lives on a side branch, `scratch/speed-review`, which must not be merged.
The raw logs are in `docs/progress/speed-review/`.

## The short answer

1. **The game redraws every town, whole, far too often.** One whole redraw takes about 1.2 seconds
   with three towns on this machine. It happens at the end of every day, a second time the same night
   when a ship or route has news, once for every family that arrives, once for every batch of upgrades,
   and once for a brush stroke when a family is waiting.
2. **The 5 to 6 second hang on approving a plot is several of those redraws in a row**: one for the
   brush stroke and one more for each waiting family that then moves in.
3. **The night pause is two whole redraws back to back** (about 2.7 seconds here with three towns),
   plus the autosave, which gets slower the longer the game runs.

I could **not** make the "gets slower the longer you play, a reload fixes it" build-up happen in the
game rules. See "What I could not reproduce" below. I found three things that do grow, and one that a
reload clears (houses going up).

## How to read the numbers

All times are from a cloud machine with no graphics card, running the game rules without a window.
Your PC is likely faster, so the milliseconds will be smaller for you. **The proportions carry over**:
what is twice as slow here is twice as slow for you. The counts (nodes, draw calls, file sizes) carry
over exactly. The drawing cost on a real graphics card I could not measure here.

1000 ms is one second. A game that feels smooth needs each frame done in about 16 ms.

## The numbers

### One whole-town redraw, as the game grows

| Game | Families | Houses | Redraw | End of day (night pause) | Redraw with replanning |
|---|---|---|---|---|---|
| One town, day 25 | 30 | 22 | 211 ms | 334 ms | 386 ms |
| Two towns, day 25 | 50 | 44 | 459 ms | 560 ms | 1,034 ms |
| Full game, two towns | 97 | 56 | 850 ms | 2,162 ms | 1,855 ms |
| Full game, three towns, day 94 | 117 | 76 | 1,164 ms | 2,667 ms | 2,810 ms |
| Same game, 300 days later | 138 | 100 | 1,350 to 1,570 ms | 2,850 to 3,050 ms | not timed |

It grows with the number of houses and towns, not with the number of days played.

### Where one redraw goes (three towns, 1,164 ms)

| Part | Time |
|---|---|
| The families' day (needs, work, for each town) | 263 ms |
| Working out what is uphill of what (whole island, every time) | 236 ms |
| Drawing the yards | 175 ms |
| Redrawing the buildings | 166 ms |
| Drawing town life (people, washing and so on) | 158 ms |
| Drawing the houses | 41 ms |
| Lanes | 34 ms |
| Steps | 22 ms |
| Everything else | about 70 ms |

### Where the night pause goes (three towns, 2,667 ms)

| Part | Time |
|---|---|
| The redraw at the end of the day | 1,297 ms |
| A second redraw because a ship or route has news (it did every night) | 1,291 ms |
| Autosave | 65 ms at day 94, 388 ms at day 400 |
| Every other night job together (rent, records, routes, prices) | under 15 ms |

### A brush stroke

| Case | Time |
|---|---|
| Nobody waiting for a house | 11 ms |
| A family waiting (three towns) | 1,306 to 1,328 ms |
| Then each family that moves in | about 1,200 ms more, each |

In eight game days I counted **30 whole redraws**, so a game day cost about 5 seconds of work in all.

### Each frame, between the pauses (three towns)

| Part | Time a frame |
|---|---|
| Towns and plots, of which houses going up 1.13 ms | 1.5 ms |
| The sea | 1.19 ms |
| The screen panels | 0.18 ms (plus 3.3 ms twice a second) |
| Everything else | under 0.1 ms |

So the rules cost about 3 ms a frame. That is fine. **The steady slowness between pauses is not in the
rules; it is in the drawing**, which I could only count, not time (next table).

### Drawing (real window, close view of a town with 22 houses going up)

| What | Draw calls |
|---|---|
| The whole picture | 2,210 |
| Of which houses going up (22 building sites) | 1,350 |

Each house going up is a model of about 360 pieces and costs about 61 draw calls. A finished house
costs far fewer. A reload removes every building site, which is one real reason a reload feels faster.

### What grows with days played

| Thing | Day 94 | Day 400 | Note |
|---|---|---|---|
| Save file | 0.58 MB | 2.1 MB | 93% is the daily records; capped at 400 days |
| Autosave time | 65 to 96 ms | 388 ms | every night |
| A list of paving materials that is never cleared | 432 | 2,236 | only read when a setting changes |
| Memory | about 640 MB | about 690 MB | no leak of scene pieces found |

### Did R1, R3 or R6 change the night pause or the approval hang?

Same scripted town (28 houses, day 40) run on seven versions, one at a time on a quiet machine.

| Version | Redraw | Redraw with replanning | A game day |
|---|---|---|---|
| v1.172, before R1 | 277 ms | 524 ms | 481 ms |
| v1.173, R1 | 283 ms | 601 ms | 486 ms |
| v1.174, before R3 | 281 ms | 583 ms | 479 ms |
| v1.175, R3 | 299 ms | 606 ms | 496 ms |
| v1.177, before R6 | 285 ms | 600 ms | 494 ms |
| v1.178, R6 | 277 ms | 473 ms | 470 ms |

- **None of the three changed the night pause or the approval hang.** The plain redraw is the same
  within 8% across all six.
- **R1** made the redraw *with replanning* about 15% slower (524 to 601 ms). That one runs when you
  place a building or draw a lane, not at night.
- **R3** changed nothing I can measure.
- **R6** made replanning about 20% faster (600 to 473 ms), more than undoing R1.
- The current version would not run this exact script in the time limit, so it is not in the table.
  Its own figures are in the first table (211 ms at 22 houses, which is in line).

## The causes, most costly first

| # | Cause | How sure |
|---|---|---|
| 1 | Every change redraws every town whole. A family arriving in one town redraws all three. | Measured |
| 2 | The second redraw every night when a ship or route has news. It doubles the night pause. | Measured |
| 3 | Each arriving family and each upgrade batch calls its own redraw, so they stack up. This is the approval hang. | Measured for the parts; the stacking is read from the code and fits your 5 to 6 seconds |
| 4 | Inside a redraw, work is redone that has not changed: the uphill map of the whole island, the yards, the town life, the buildings. | Measured |
| 5 | Houses going up are costly to draw: about 61 draw calls each, and many go up at once. | Counted in a real window; the time on your graphics card not measured |
| 6 | Replanning looks at every town, when only one was touched. | Measured (plan plots 1,557 ms of 2,810) |
| 7 | Autosave writes the whole file, records and all, every night. | Measured |
| 8 | With "Movers" on, every redraw rebuilds all the trips: 272 to 377 ms more. | Measured |
| 9 | The paving list that only grows. Harmless now, wasteful later. | Measured |

## Suggestions

Time saved is for the three-town game on this machine. "Size" is how big the job is.

| # | Suggestion | What it changes | Time saved | Risk | Size |
|---|---|---|---|---|---|
| A | **One redraw a night, not two.** Ship and route news marks the town as "needs a redraw" and the end-of-day redraw does it. | Nothing you can see | About 1.3 s off every night pause (half of it) | Low | Small |
| B | **Gather redraws.** Arrivals, upgrades and brush strokes mark "needs a redraw"; the game does one at the end of the frame however many asked. | Nothing you can see | Approving a plot with three families waiting: about 5 s down to about 1.3 s | Low to medium: something that reads the town straight after asking must still get fresh facts | Medium |
| C | **Redraw only the town that changed.** | Nothing you can see | With three towns, roughly two thirds off every redraw; more with more towns | Medium: things shared between towns (routes, lanes between them) must still be redrawn | Medium to large |
| D | **Keep the uphill map** and work it out again only when the ground or the houses change. | Nothing you can see | About 240 ms off every redraw (a fifth) | Low | Small |
| E | **Do not run the families' day inside a redraw** that is only for drawing. Run it once a day. | Needs a check that numbers on screen stay current | About 260 ms off each redraw that is not the day's own | Medium: this touches the rules, so the rule tests and the save test must pass unchanged | Medium |
| F | **Redraw yards, town life and buildings only for houses that changed.** | Nothing you can see | Up to about 500 ms off a redraw | Medium: a missed case shows as a stale yard | Large |
| G | **Cheaper houses going up**: one merged model for each stage in place of about 360 pieces. | Could look slightly different | About 60% of the draw calls in a growing town | Low to the rules, some to the look | Medium |
| H | **Replan only the town that was touched** when you place a building or draw a lane. | Nothing you can see | About 1 s off placing a building with three towns | Medium: Part R's rule (built houses never planned again) must be re-proved | Medium |
| I | **Lighter autosave**: save the daily records in their own file only when they change, or save every few days. | A crash could lose a little more | Up to about 350 ms off a late-game night | Low, but old saves must still load | Medium |
| J | **Movers: rebuild trips only when a route or house changed.** | Nothing you can see | About 300 ms a redraw while Movers is on | Low | Small |
| K | **Clear the paving list** when the paving is rebuilt. | Nothing you can see | None now; stops slow growth | Very low | Very small |
| L | **Spread the end of day over a few frames** (one town a frame) so it is a stutter, not a freeze. | The night feels smoother; the total work is the same | The longest freeze drops to about a third | Medium: the order of the night's jobs must not change | Medium |

**I would do A, B and D first.** Together they are small, low risk, change nothing you can see, and
should cut the night pause to well under half and the approval hang to about a quarter. C is the
biggest single win after that but is a bigger job. L is only worth it if a pause is still felt after
A to F.

## Your choices

Tick one for each.

- A · One redraw a night: [ ] do it  [ ] leave it
- B · Gather redraws into one: [ ] do it  [ ] leave it
- C · Redraw only the town that changed: [ ] do it  [ ] leave it
- D · Keep the uphill map: [ ] do it  [ ] leave it
- E · Families' day once a day only: [ ] do it  [ ] leave it
- F · Redraw only changed houses: [ ] do it  [ ] leave it
- G · Cheaper houses going up: [ ] do it  [ ] leave it
- H · Replan only the touched town: [ ] do it  [ ] leave it
- I · Lighter autosave: [ ] do it  [ ] leave it
- J · Movers trips only when needed: [ ] do it  [ ] leave it
- K · Clear the paving list: [ ] do it  [ ] leave it
- L · Spread the end of day over frames: [ ] do it  [ ] leave it
- Fix the load error found below: [ ] do it  [ ] leave it

## What I could not measure or reproduce

- **The slow build-up was not reproduced in the rules.** I played three towns for 300 more days. The
  redraw went from 1.16 s to about 1.4 s, which matches the extra houses, not the extra days. I then
  loaded that save in a fresh copy of the game: the redraw was 1.2 to 1.26 s and the night pause 2.85
  to 3.05 s, the same as before the reload. So **a reload did not make the rules faster here.**
- What a reload does change: memory fell from 640 MB to 471 MB, the scene had 12,900 pieces in place
  of 14,100, and every house that was going up is gone (finished at once). My best reading is that
  the build-up you feel is **drawing, not rules**: many houses going up at once, each a costly model.
  That is read from counts, not timed on a graphics card. If it is still slow after G, I was wrong.
- **Frame times on a real graphics card** could not be measured. The cloud window draws about one
  frame a second, so only counts are honest.
- **The browser build** was not measured at all. It runs the rules several times slower than a PC
  build as a rule, so every pause here is longer there.
- The scripted game cannot finish houses the way real play does (they only go up on real frames), so
  one early count of 35,000 scene pieces was partly made by the test and is not in the tables.
- The draw-count run stopped with an error after the first two layers, so I have the total and the
  building sites, not every layer.
- The current version could not be put through the seven-version script inside the time limit.

## Found on the way (not fixed, because this is a review)

- **Loading a save prints five errors**: "Invalid access to property or key 'landing'" at
  `plot_field.gd` line 818 (`outpost_ends`). The game carries on. An outpost with no landing is not
  handled there.

## Where things are

- Raw logs: `docs/progress/speed-review/` (nine text files, named by what they measured).
- Stop-watch code: branch `scratch/speed-review`. Do not merge. Useful again after any speed work:
  run the game with `--speedreview` to get the same tables.
- New facts for later sessions: `claude/engine-facts.md`, last section.

**Adam: please copy this report to the project.**
