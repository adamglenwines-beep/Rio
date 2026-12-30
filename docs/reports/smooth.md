# How smooth the game runs (SMOOTH1, 30 December 2026)

**From now on the game writes down how smooth it was: the usual picture, the slowest 5% of the pictures, and every stop of over a tenth of a second. A fixed round of five and a half minutes does the same on Adam's PC, always in the same way. Two of the stops are mended (step 2, first part, below); the list of what is left stands at the end.**

## Why the slowest 5%
A published study with 33 players: the average number of pictures a second says little about how good a game feels, the slowest 5% nearly all. People were content when those ran at about 80% of the pace aimed at (`docs/research/README.md`). It was measured with fast games from 60 pictures a second up; no study of a slow town builder at 25 was found. So here it is a guide.

**Aim** (picked): after loading, no picture over 100 ms in the round in `late` at 1x, and the slowest 5% at no less than 80% of the usual pace.

## How to read it
- **In the game:** Menu, Graphics, Counter: `24 a second · slowest 5%: 18` (the last 600 pictures, about 25 seconds).
- **In the freeze log** (`user://freeze_logs`): a line for every stop of over 100 ms (it was 250), with what happened last if the stop has no cause of its own; the usual picture, the slowest 5% and the stops in the line of each minute; and `SUM` lines when a town is left or the game closes: one for each speed, and one that says what took longest in the stops.
- "Work that waited for the next picture" is a part of its own since this step; before, it was hidden in "the rest".
- Loading, a new game and opening the game are told apart. Pictures with another window in front are not counted.
- The counting costs 0.001 to 0.003 ms a picture (cloud).
- **The fixed round** (`smooth_test.gd`, `"days": -28` in a request): High, the same seed and the same way of the camera. At 1x: 20 seconds after the load, looking round, zooming, every big card once, a building placed, a new family, a house that grows. The same at 10x, half as long, and on through the day. The evening and the day's end with autosave and sunrise are at 1x. Then one whole day at 10x.

## What his PC had said before (ordinary play at 1x, High)
| test | town | the first minute | the seven minutes after it |
|---|---|---|---|
| 078, v1.566 | 271 families | 16 stops over 140 ms, the longest 1.7 s | 1 stop, 173 ms: a house that grew |
| 080, with BOAT1 | `late`, 123 families | 0.48 s right after the load, then 0.14 to 0.2 s three times | none over 140 ms |

These rounds had nobody touching the game. The new one opens cards, builds and plays at 10x.

## What the round said on his PC (090 and 091, v1.581, one run each, High)
| | `late`, 123 families | `town270`, 271 families |
|---|---|---|
| usual picture at 1x, without the first 20 s | 42.7 ms | 45.3 ms |
| slowest 5% over (share of the usual pace; aim 80) | 51.0 ms (**84%**) | 79.1 ms (**57%**) |
| stops over 100 ms at 1x, without the first 20 s | 10, the longest 217 ms | 51, the longest 438 ms |
| the same at 10x | 84%, 12 stops | 52%, 132 stops |
| the first 20 s after the load | 13 stops, the longest picture 1.2 s | 100 stops, the longest picture 1.4 s |

So `late` meets the aim for the slowest 5%, but not yet "no picture over 100 ms". The large town meets neither.

## Step 2, first part: two mends
**1. After a building is set down.** The map of who can walk where was asked all its old questions again in one go. Now a few at a time, with a picture in between. The map is exactly the same (held side by side in both towns).
The longest picture after each of six buildings, cloud, three turns each, old and new by turns (`tests/qa/place_stop.gd`):

| | before | now |
|---|---|---|
| `late` | 76 to 104 ms | 37 to 70 ms, once 103 to 106 |
| `town270` | 250 to 411 ms | 57 to 96 ms, once 147 to 150 |
| `late` at 10x | 59 to 96 ms | 41 to 97 ms |
| `town270` at 10x | 181 to 274 ms | 35 to 80 ms, but after two or three of the six **251 to 302** |

At 1x the one long picture that is left is other work: the neighbours' yards are drawn anew in one go. **At 10x in the large town the mend cures only about half:** a carrier who asks for a way before the new map is ready has it made in one go, as before (the old version does so too).

**2. Just after a load.** The people of the streets, the carriers and the day's plan each looked for ways in every picture, each with its own allowance. Now they share one (`data/play.json`, `purse_ms`, 26 ms a picture).
Cloud, four turns each: the third to eighth longest pictures are about 5 to 20 ms shorter in both towns, and in `town270` the carriers are all on their way after 7.0 s instead of 8.5. The longest picture is as long as it was. After a load of a town saved with its ways there is no clear difference.

**Numbers for these two from Adam's PC are still to come.** Cloud times only say which version is quicker.

## What is left of step 2 (times from his PC, 090 and 091)
In this order:

1. **The stop right after the load:** two pictures of 500 to 700 ms, one after the other. In them: "other game scripts" 110 to 512 (in the cloud the fountain is drawn there, 60 to 95 of it, then the hand carts' shed, the dock and the boatyard), trading boats 47 to 138 (their routes), fishing boats 20 to 109, boats at their moorings 57 to 79.
2. **The first seconds after that, in a large town: look at this first once the load itself is done.** In `town270` a usual picture in the first 20 s took 111 ms (091, v1.581); in 081 one of the first minute took 52 ms (v1.575) and 55 ms (with BOAT1). That is one run each, and 20 s against a minute, so not the same measure: a slow start of 15 s hides in the middle of a minute. First run the same round with v1.575 beside a new version (whether the round runs in one that old has not been tried), to see whether it has really become slower. In these pictures the day's rules and "work that waited for the next picture" take about 32 ms each, the carriers 15 to 24. Mend 2 aims at just this; see what it brings. Then the day's plan (24 to 32 in each picture) and "is the harbour ready" (7 in each).
3. **A family arrives:** 171 ms in `late`, 390 in `town270` (the families' day 85 to 263). After it "ground 4" (the rocks near new ground, `_crags_rehide` in `main.gd`): 84 to 93.
4. **A building at 10x in a large town:** the carriers ask for the walking map while it is still being made ahead (`live_view.gd` `_find_some`, `way_ahead` and `cart_ahead` in `field_live.gd`, all through `walk_map()`), and so it is made in one go: 251 to 302 ms in the cloud, 195 on his PC in `late`. They would have to go by the old map, or wait, until `Households.lanes_ahead` is done.
5. **"Map: joined up":** 109 to 117 ms in `town270` after a building, in one piece (`Households._set_lanes_build`). Mend 1 does not touch it.
6. **"Work that waited for the next picture" of 120 to 140 ms:** in the first seconds after a load, after the day's end, after a family. Who it is has not been found: give the people's ways (`movers_view.gd`) and the others a name of their own first.
7. **The gulls:** 110 ms in `late`, up to 223 in `town270`, some seconds after the town changed (`gulls_view.gd`, `_all`). Why has not been looked into.
8. **The Map open:** a stop every few pictures in the large town: marks 34 to 76 (mostly "the carriers' day ahead"), with the rules 31.
9. **The day's end in a large town:** 15 stops. Buildings 43 to 58 at a time, trades ahead 74, the lanes' edges 53, door steps 50.
10. **The neighbours' yards** after a building: about 100 to 140 ms (cloud), `_draw_yards`.
11. **Single ones:** the town's book opens (132), a store house's card (65), the bars and panels (55), carriers setting out (60 to 95), the boats at their moorings (66).
