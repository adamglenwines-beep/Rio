# How smooth the game runs (SMOOTH1, 30 December 2026)

**From now on the game writes down how smooth it was: the usual picture, the slowest 5% of the pictures, and every stop of over a tenth of a second. A fixed round of five and a half minutes does the same on Adam's PC, always in the same way. The stops themselves are mended in the second step, once his PC has answered.**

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
