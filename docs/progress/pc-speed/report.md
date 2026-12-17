# Speed tests on Adam's PC (17 Dec 2026)

Done by a Claude session on Adam's Windows PC, following `claude/pc-speed-test-brief.md`. **I measured only. I fixed nothing.**
Every test ran in fresh clones named "Borgo Speed Test", with their own save folder. Adam's game, his copy and his save folder were
only read from. The game code on this branch is unchanged. The stop-watches I added in my copy are in `tools/stopwatches.diff`.

## The short answer

1. **This PC is about 3 times slower than the cloud** on exactly the same test: a day's rebuild took 1.61 to 1.69 s here and 0.54 s
   in the cloud. The processor is an Intel i7-3770 from 2012. It is not throttling: it holds a little above its full speed while the game
   works. The game uses one of its 8 threads.
2. **His save costs about 3 times more again** than a fresh scripted town with a similar number of families. It has 4 towns,
   21 lanes and 50 buildings, and working out how far each house is from everything it needs (`house_efforts`) takes about half a second each time.
3. **Playing with F5 from the editor adds about 30%** (an ordinary end of day takes 9.4 to 9.8 s, against 7.2 to 7.5 s in the game's own window or with no window).
   Together: 3 × 3 × 1.3 explains the families' day of 0.26 s in the cloud against about 2.5 to 3.4 s here.
4. **Most days, nothing visible changes**: 29 of 32 days on his save (with nobody placing anything). Two thirds of each rebuild is drawing.
5. **There are no graphics warm-up stutters.** The steady slowness is the graphics card: 32 to 56 ms a frame, nearly all of it the card's own time.
6. In his own play he was frozen for **9 to 12% of the time** in each long session, mostly at the end of a day.

All timings: Godot 4.7.2, newest `godot-v1` (v1.235 · Draw plots: on, commit c58974d), his Slot 1 save (day 905), unless the table says otherwise.

## Question 1. Why is this PC so much slower than the cloud?

### The same test on both (`scratch/speed-review`, v1.197, `--freshdays=25 --speedreview --speedtowns=2`, no window)

| | Cloud | PC run 1 | PC run 2 | PC run 3 | PC ÷ cloud |
|---|---|---|---|---|---|
| A day's rebuild (REFRESH, day turn) | 538 ms | 1,685 ms | 1,613 ms | 1,625 ms | 3.0 to 3.1 |
| A whole game day, no frames drawn | 1,160 ms | 3,649 ms | 3,528 ms | 3,512 ms | 3.0 to 3.1 |
| Uphill map, 17 refreshes | 318 ms | 1,022 ms | 990 ms | 998 ms | 3.1 to 3.2 |

The town and the steps were the same as in the cloud's own file, and so were the proportions. **The PC is about 3 times slower across the board.**

### How the game is started (his save, ordinary end of day: clock just short of rent day, one normal step)

| How | Day 1 | Day 2 (two rebuilds) | Day 3 | Families' day per rebuild |
|---|---|---|---|---|
| No window (`--headless`) | 7,525 ms | 14,342 ms | 7,076 ms | 2,548 / 2,507 / 2,579 ms |
| Godot program, own window | 7,524 ms | 14,092 ms | 7,189 ms | 2,508 / 2,497 / 2,499 ms |
| Godot editor, F5 (how Adam plays) | 9,771 ms | 18,667 ms | 9,383 ms | 3,379 / 3,379 / 3,436 ms |

With or without a window makes no difference. **F5 from the editor is 27 to 35% slower** (the debugger is attached). Day 2 had two rebuilds in all
three ways; days 1 and 3 had one.

### The save against a fresh town (newest version, no window)

| | His save (day 905) | Fresh scripted town (`--freshstart --freshdays=90`) |
|---|---|---|
| Towns, families, houses | 4, 99, 65 | 2, 76, 39 |
| Lanes, buildings, fishing boats | 21, 50, 17 | 4, 32, not counted |
| Routes, voyages | 0, 0 | 0, 0 |
| End of day | 7.1 to 7.5 s (1 rebuild) | 5.07 / 5.15 / 5.15 s (2 rebuilds each, so 2.5 s a rebuild) |
| Families' day per rebuild | 2.50 to 2.58 s | 0.46 / 0.47 / 0.49 s |
| `house_efforts`, each call | about 0.49 s | about 0.20 s |
| `Trades.work`, all towns | 0.90 s | 0.34 s |

Per family, his save costs about 4 times as much in the families' day as the fresh town. The fresh town on the newest version is in line with
the cloud's old two-town numbers, multiplied by 3 for this PC. So **it is the save's size and shape, not the newer version**. Earlier, in a
v1.230 copy, a full end of day on the same save took 9.3 s in a window. That is close to what I measured here, so the newer version is not much slower.

### The PC

| | |
|---|---|
| Processor | Intel Core i7-3770, 3.4 GHz, 4 cores / 8 threads (2012) |
| Clock while the game works | 3,401 MHz rated; "% processor performance" 112 to 114 (so it boosts and does **not** drop) |
| Load while the game works | 12 to 17% of the whole processor (one thread busy) |
| Memory | 16 GB DDR3-1600, about 7.5 GB free |
| Graphics card | NVIDIA GeForce GTX 1050 Ti, 4 GB, driver 32.0.15.8228 |
| Windows power mode | Balanced |
| Other programs running | Chrome, the Claude app, Windows Defender: nothing heavy. Adam's own Godot was closed. |
| Machine | Dell Precision T1650 |

The clock was sampled during a busy no-window run, not during a freeze in his own game. It is the same kind of work.

## Question 2. On how many days does nothing visible change?

His save, played on 32 game days at fast speed (time sped up 8 times, in small steps), no window. After each rent day, compared with the day before:

| What changed | Days (of 32) |
|---|---|
| Houses (new or gone) | 2 |
| House levels | 2 |
| Scaffolding (houses going up, upgrade works) | 3 |
| Functions | 2 |
| Lanes | 0 |
| Buildings | 0 |
| Look of the piazza or lanes (paving, wells, town level) | 1 |
| Boats and routes (voyages, routes, a loaded boat) | 0 |
| **Nothing at all** | **29** |

All the changes came on days 906 to 908, while the town filled from 99 to 117 families. After that it was full, and nothing visible changed for
29 days running. Limits: nobody was playing, so there was no building, drawing or approving. Fishing boats sailing, live fish and smoke are drawn
every frame and were not counted.

## Question 3. What inside "the families' day" is slow?

Stop-watches in my copy. His save, one rebuild (days 1 and 3), in milliseconds. Day 2 had two rebuilds and is just about double.

| Part | Own window, day 1 / day 3 | No window, day 1 / day 3 | F5, day 1 / day 3 |
|---|---|---|---|
| **The families' day, all of it** | **2,508 / 2,499** | 2,548 / 2,579 | 3,379 / 3,436 |
| `households.step` (calls `Households.evaluate` twice) | 986 / 992 | 1,035 / 985 | 1,343 / 1,358 |
|   of which `house_efforts` (inside the two `evaluate` calls) | 976 / 983 | 1,025 / 977 | 1,331 / 1,347 |
|   the rest of `evaluate` | 7 / 7 | 7 / 7 | 8 / 7 |
| `Trades.work`, town 0 (Porto Vecchio) | 361 / 376 | 351 / 379 | 521 / 513 |
| `Trades.work`, town 1 | 190 / 192 | 187 / 187 | 230 / 257 |
| `Trades.work`, town 2 | 202 / 203 | 209 / 209 | 254 / 252 |
| `Trades.work`, town 5 | 154 / 154 | 155 / 156 | 173 / 197 |
| Live fish (the day's fish) | 172 / 187 | 166 / 187 | 207 / 227 |
| Live fish joined to each town's work | 0 / 0 | 0 / 0 | 0 / 0 |
| `Play.settle` | 37 / 35 | 28 / 36 | 50 / 48 |
| Panels: `_status` (3 calls) | 38 / 36 | 40 / 44 | 60 / 59 |
| Panels: `_households_panel` (2 calls) | 1 / 1 | 1 / 1 | 1 / 1 |
| After `step`: sums, approval, town levels, goals | 9 / 9 | 9 / 9 | 10 / 10 |
| `_works_after`, `_draw_ready_marks` | 0 / 0 | 0 / 0 | 0 / 0 |
| Not covered by a stop-watch | about 400 | about 400 | about 500 |

`evaluate` ran **twice** each rebuild, so `house_efforts` ran twice too: about 0.49 s each time.

**"Buildings", split:**

| Part | Own window, day 1 / day 3 | No window, day 1 / day 3 | F5, day 1 / day 3 |
|---|---|---|---|
| `_draw_boats` | 3 / 2 | 2 / 2 | 3 / 3 |
| `_draw_works` | 254 / 0 | 235 / 0 | 277 / 0 |
| `services_changed` | 847 / 847 | 893 / 837 | 1,091 / 1,100 |

**The rest of one rebuild** (own window, day 1 / day 3): the uphill map 851 / 851, yards 685 / 688, town life 1,331 / 1,327 (of which
`after_refresh`, that is ground plants, terraces, crags and trees, 700 / 693), houses 515 / 380, lanes 291 / 369. So the drawing parts come to about
4.4 to 4.6 s of the 7.2 to 7.5 s.

## Question 4. Are there stutters that are not rebuilds?

His save, own window, game paused (so no rebuilds), the same scripted flight twice in a row: the whole sea, then each town far and close (twice,
from two sides), each island, then the whole sea. About 4 minutes a flight.

| | Flight 1 | Flight 2 |
|---|---|---|
| Frames over 100 ms | 0 | 1 |
| Frames over 250 ms | 0 | 0 |
| Frames over 50 ms | 2,028 | 1,337 |

**No warm-up stutters.** "Over 50 ms" is common in both flights because the steady frame time is about that, not because of spikes.

| Usual frame time | Flight 1 | Flight 2 | The card's own time |
|---|---|---|---|
| Close to a town | 33 to 44 ms | 32 to 43 ms | 31 to 43 ms |
| A town from far off | 45 to 56 ms | 44 to 50 ms | 43 to 55 ms |
| Over an island | 46 to 55 ms | 45 to 52 ms | 43 to 54 ms |
| The whole sea | 50 ms | 50 ms | 49 ms |

The card's own time is nearly the whole frame, so **the graphics card sets the steady frame rate** (about 18 to 30 frames a second). Every place is
in `logs/q4-flight-1.log`. Limit: this copy's shader cache was already filled by the earlier window and F5 runs, so this is "the second time
the game is opened" rather than "the first time ever". Adam's own game is the same, since his cache is long since filled.

## Question 5. What do his own freeze logs say?

From copies of `%APPDATA%\Godot\app_userdata\Borgo Godot Test\freeze_logs`. Two logs are left out because they were test runs, not
Adam playing: `freeze-20261216-234948.log` (a picture run) and `freeze-20261216-235210.log` (the earlier test town).

| Session | Version | Played | Frozen | Share | Freezes | Game days | Worst causes (total, count) |
|---|---|---|---|---|---|---|---|
| 15 Dec 21:20 | v1.217 | 178 min | 1,281 s (21.4 min) | 12% | 505 | 0 to 284 | end of day 798 s (274); not known 186 s (117); a family arriving 112 s (51); a lane drawn 54 s (12) |
| 16 Dec 06:37 | v1.217 | 60 min | 16 s | 0% | 22 | 0 to 17 | end of day 7 s (17); not known 6 s (3); a lane deleted 3 s (1) |
| 16 Dec 18:42 | v1.229 | 217 min | 1,174 s (19.6 min) | 9% | 562 | 0 to 332 | end of day 719 s (328); not known 228 s (125); a family arriving 71 s (39); a building placed 47 s (22) |
| 16 Dec 22:28 | v1.230 | 66 min | 367 s (6.1 min) | 9% | 299 | 0 to 267 | end of day 321 s (265); not known 17 s (15); a family arriving 11 s (9); a lane drawn 11 s (3) |

The game's start-up freeze (16 to 18 s each time) is left out of "Frozen". A freeze is a frame over 250 ms. "Not known" includes function changes,
which had no cause label then. The raw logs are in `adam-freeze-logs/`, and the table comes from `tools/freeze_totals.py`.

## What I would change, in the order F1 to F4

The order in `claude/plot-drawing-plan.md` holds. Two things to add.

- **F1 first, as planned.** Its "needs worked out twice" item is worth more than it looks here: each `house_efforts` call is about 0.49 s on his save, so
  returning the first answer when nobody moved up saves about 0.5 s on almost every rebuild. The quiet-days count says nobody moved up on most days.
  The function change (`refresh(false)`) was measured last night: 15.5 s down to 8.2 s.
- **F2 next: the biggest win.** On 29 of 32 days nothing visible changed, and drawing is about 60% of a rebuild (4.4 to 4.6 s of 7.2 to 7.5 s). By
  size: town life with `after_refresh` (about 1.3 s), `services_changed` (0.85 s, every time, even with no building changed), the uphill map (0.85 s),
  yards (0.69 s), houses (0.4 to 0.5 s), lanes (0.3 s). `_draw_works` and `_draw_boats` are small.
- **F3: start with `house_efforts`, then `Trades.work`.** In the families' day, `house_efforts` is about 1.0 s (two calls) and `Trades.work` about 0.9 s
  for 4 towns (town 0 alone 0.37 s). Live fish is 0.17 s and the panels are under 0.05 s, so leave those. About 0.4 s is not under any stop-watch
  (gathering the town and merging, probably). Look there before doing anything clever.
- **F4 as planned.** Roads were not measured today.
- **Worth telling Adam.** Playing from the editor with F5 costs about 30% more in every freeze. Running the plain Godot program, or an exported game, would
  make every freeze shorter with no code change.

## What I could not measure

- The clock speed during a freeze in his own game: I sampled it during a busy test run instead (the same kind of work).
- Fishing boats in the fresh town: the count was not printed.
- The first flight in a brand-new copy with an empty shader cache: the earlier window runs had already filled it.
- Each "how it is started" was run once for 3 ends of day; the cloud test ran 3 times. Every number is in `logs/`.

## Files

- `logs/`: every run's output. `probe-*.txt` are the stop-watch lines (`--speedprobe`); `q1-cloudtest-run1..3.log` are the cloud test.
- `adam-freeze-logs/`: copies of his freeze logs.
- `late.save`: a copy of his Slot 1 save (day 905, 1.9 MB), for the cloud to test with. Adam agreed in his start message.
- `tools/stopwatches.diff`: the measuring code I added in my copy (not for merging). Flags: `--speedprobe=<slot|fresh>`,
  `--probedays=N`, `--probequiet=N`, `--probeflight`, `--probeout=<file>`. `tools/*.py`: the scripts that added it, and the freeze-log totals.
