# Shorter freezes (v1.274, 19 Dec 2026)

Adam's PC (i7-3770, GTX 1050 Ti), the late save.

## All the work of one action, done in one go (ms; old and new taking turns, two rounds)

| action | v1.273 | v1.274 |
|---|---|---|
| ordinary end of day | 2909, 2723 | 931, 917 |
| changing a house's function | 3794, 3409 | 693, 688 |
| approving a plot, nobody waiting | 3737, 3565 | 845, 828 |
| approving a plot, a family waiting | 6751, 6668 | 1810, 1828 |
| approve brush over 3 plots | 10419, 10237 | 2366, 2349 |
| placing a shrine | 6467, 6194 | 1753, 1773 |
| finishing a 20 m road | 14198, 13689 | 7099, 7073 |

## Played in real frames, 1920 x 1080, smooth (`--playtimes=9`): the longest the picture stood still (ms)

| | v1.273 | v1.274 |
|---|---|---|
| end of day (five) | 2580 to 4960 | 370 to 630 |
| a family arriving (two) | 5730, 5400 | 390, 370 |
| drawing after placing a shrine (two) | 4000, 3990 | 350, 370 |
| drawing after finishing a road | 4350 | 560 |

The click itself is not in that table. From the freeze log in v1.274: approving a plot 0.5 s (1.2 the first time), a shrine
0.4 s, a house's function 0.4 s, but 4.8 s the time it had the plots planned again, and a road 4.3 s.


## What was slow
The same sums, again and again: walking-distance maps, hooks on to lanes, ground heights, full overland ways worked out
and thrown away, the planner's flood fill of enclosed ground, every building and every island's plants drawn again when one
changed. They are now remembered until what they read changes.

## What is left
- The planner: about 3 to 4 s for a road. It is one long sum; the next thing to work on.
- The rules after a change: 0.2 to 0.3 s, in one go. Single drawing steps: up to 0.5 s.
- The first seconds after loading, and loading itself (about a minute).
