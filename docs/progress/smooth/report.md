# What slows the game down (19 Dec 2026, Adam's PC: GTX 1050 Ti, i7-3770; v1.272 against v1.273)

Save: the late one (day 905, 4 towns, 103 families, 65 houses). Window 1920 x 1080, frame limit off, old and new taking
turns, two rounds; the rounds agreed within about 1 ms. Times are milliseconds a frame (lower is better; 33 ms = 30 frames a second).

## Before and after

| View | v1.272 | v1.273 full | v1.273 smooth (the default) | v1.273 smoothest |
|---|---|---|---|---|
| Close in the town | 48 | 46 | 33 | 23 |
| Usual playing height | 59 | 52 | 36 | 27 |
| High over the town | 71 | 51 | 35 | 26 |
| Third town, usual height | 55 | 43 | 31 | 24 |
| The whole island | 66 | 42 | 29 | 22 |

"Full" draws the same picture as v1.272. Full and smoothest were timed once, the other two twice.

## One layer at a time (v1.272, graphics card ms, each layer taken away from the full picture)

| Layer | Close | Usual | High |
|---|---|---|---|
| The sea | 6 | 14 | 35 |
| Houses | 4 | 4 | 2 |
| Other buildings | 1.5 | 1 | 2 |
| Boats | 1 | 1 | 1 |
| Trees, ground plants, terraces, people's things, marks | under 1 each, within the noise | | |
| The land | none: without it the sea shows there instead, which costs as much | | |

With the ground in plain grey the usual view was 10 ms quicker, so the ground's paint is the second cost. With the sea
in plain grey the high view was 32 ms quicker: it is how the sea is painted that costs, not its shape.

## The causes, largest first

1. **The sea's paint.** Every dot of sea worked out the sea floor, pebbles, light nets, shore foam and 23 boats, also far
   out where none of it shows. Now each is worked out only where it can be seen.
2. **A fault: the sea rocks were built again on every frame** (about 9 ms of processor time a frame, since v1.249). A
   flag named `changed` read as Godot's own signal of that name, which always counts as "yes". Renamed.
3. **Picture settings:** drawing at full size, 4x edge smoothing, and the soft dark in corners (7 to 11 ms).
4. **The ground's paint:** nine pictures looked up at every dot, also where a kind of ground does not show. Mended as the sea.
5. **The processor:** bobbing boats (3 ms) and the building works' head count (1.5 ms) every frame. Partly mended.

Shadows cost 4 to 8 ms; softer or smaller shadow maps saved almost nothing. Glow about 1.5 ms. Left as they were.

## Not mended: the freezes

| Action | v1.272 | v1.273 |
|---|---|---|
| An ordinary end of day | 2.8 s | 2.7 s |
| Changing a house's function | 4.2 to 4.6 s | 3.3 to 3.7 s |
| Approving a plot with a family waiting | 6.4 s | 6.4 s |
| Placing a shrine | 6.0 s | 6.1 s |
| Finishing a 20 m road | 13 s | 13 s |

These are one long sum each (the families' day about 1.1 s, yard things and trodden ground 1.4 s, houses 1.3 s, the
uphill map 0.85 s, yards 0.7 s). They are now the largest thing left. The way forward is to redraw only the town that
changed, and to spread the rest over several frames.
