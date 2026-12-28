# Big test towns: how far does the game carry? (O15, 28 December 2026)

**The game carries 633 families. More families do not make it much slower: at 1x a settled town of 633 families costs the processor about as much as one of 271.
What is slow is the first 20 to 35 seconds after loading, 10x speed, and the graphics card at the level High.**

Three towns were built by a script through the game's own rules, the same every time. They are ordinary saved games. 1,000 families do not fit on the islands.

| | towns | families | houses | fishing boats | loads being carried when it was saved | loading |
|---|---|---|---|---|---|---|
| `late` (the old test town) | 2 | 123 | 59 | 13 | 6 | @L0 s |
| town270 | 3 | 271 | 81 | 70 | 222 | @L1 s |
| town470 | 5 | 469 | 139 | 169 | 358 | @L2 s |
| town630 | 6 | 633 | 155 | 202 | 376 | @L3 s |

![town270](big-towns/town270.jpg)
![town470](big-towns/town470.jpg)
![town630](big-towns/town630.jpg)

## The processor
Computing time for one picture in ms, without drawing, v1.496, all on one GitHub machine, each town twice. An old PC is slower than that machine; how much is not measured yet. 16.7 ms is 60 pictures a second, 33 ms is 30.

@TABLE

**What it is made of** (1x, settled, ms a picture):

@PARTS

- **It follows boats and carriers, not families.** From 123 to 271 families it more than doubles, because `late` is a very quiet town: few boats, hardly anybody carrying. After that it hardly grows, because most work is done only for what is near the view.
- **`late` is therefore too easy a test.** Speed should be timed on town270 from now on.
- **10x** costs more in each picture because the day itself has to be worked out: carriers, families, houses, the plan.
- **Memory** grows from 1.4 to 1.8 GB, a save from 0.6 to 1.8 MB, and saving takes under 0.2 s. None of that is a worry.

### Why 1x can feel slower than 10x
After loading, the game works out the day's ways ahead of time and may use up to 24 ms of every picture for it. In town270 that lasts about 20 s, in town630 about 35 s, and only then does 1x run freely.
After switching down from 10x it is similar for 5 to 15 s, while the rest of the drawing catches up. Whoever loads and looks at 1x sees just that stretch.

## The graphics card
Timed on a GTX 1050 Ti (4 GB) in a grown town, standing still, 1920 x 1061, v1.494. Milliseconds of the card for one picture:

| | usual view (60 m) | close (22 m) | from high up (120 m) |
|---|---|---|---|
| As now | 30 | 19 | 27 |
| High | 50 | 34 | 45 |

**At High it is the card that sets the pace: about 20 pictures a second in the usual view.** What High adds, one thing at a time:

| | usual | close | high up |
|---|---|---|---|
| Drawn at full size, not 77 % | 7.0 | 5.0 | 5.8 |
| Edges Fine | 4.0 | 1.5 | 2.9 |
| Shadow edges Softest | 2.0 | 1.5 | 2.2 |
| Shadows Fine | 1.8 | 5.0 | 0.7 |
| Things and people Further | 1.5 | 0.1 | 3.6 |
| Plants Further | 0 | 0 | 0.2 |
| doing them all together | 3.7 more | 1.8 more | 3.2 more |

What else costs (at As now, usual view): dark corners 6.4, simpler shapes further off would save 4.1, small parts of houses 4.3, all shadows 4.4. The sea, trees and plants cost next to nothing in these views; a view of mostly open sea was not timed.

**A big town draws more, but not in step with its families.** Things drawn in the high view: 10,500 in `late`, 16,000 in town270, 17,500 in town630; triangles 3.8, 5.8 and 6.5 million. One sees one town at a time. The card's time in the made towns is not measured yet.

@CUTS

## The two targets
| | how far | how sure |
|---|---|---|
| **60 a second on an ordinary gaming PC** | At 1x the processor's share alone is about 15 to 20 ms of the 16.7 allowed, and drawing comes on top. Close, but not there: about a third has to go. At 10x it is out of reach without the bigger steps below. | Fairly sure for the processor. No such PC has been timed, so nothing is known about its card. |
| **Never under 30 (better 40) at 1x on the i7-3770 with the GTX 1050 Ti** | As now: 31 ms standing, 36 ms running, so just missed, by about 3 ms (by 11 for 40 a second). High: about 17 ms or more too much. | Sure for the card in that one town. Not known for the big towns. |

40 a second (25 ms) is hard on that PC: from high up, even at Low, a picture took about 23 ms although the card needed only 13. There the processor becomes the limit.

## What to do, best first
Gains marked * are my estimates; the rest is measured.

| | step | what it brings | work |
|---|---|---|---|
| 1 | **A "High" made for this card**: full size to 85 %, edges, shadow edges, shadows and small things as now, simpler shapes sooner | 17 ms of the card* (added up from single timings); brings High to about 30 a second | small |
| 2 | **Simpler shapes sooner** at every level | 4 ms of the card in the usual view, 5 from high up, 1 close | very small; has to be looked at |
| 3 | **Less planning ahead in each picture at 1x** (now up to 24 ms) | the slow first 20 to 35 s go; the ways are ready later* | small |
| 4 | **Keep answers**: boats' ways are checked anew in every picture though nothing changed; the same for the numbers in the bar | 0 to 3 ms, and 1 to 2 ms* | small |
| 5 | **Boats**: the height of the waves only for boats in view, far ones every second picture | 2 to 3 of about 6 ms* at every size | middle |
| 6 | **Carriers and people**: far ones less often, nobody drawn whom one cannot see | 2 to 4 of about 7 ms* | middle |
| 7 | **Fewer separate small parts of houses far away** | up to 4 ms of the card, 3 ms of the processor | middle to large |
| 8 | **The live day in C++ or on another core** | helps 10x, not 1x; how much needs a trial | large |

Steps 1 to 4 first: they are small and answer what is felt most. C++ last: at 1x the live day is not what costs.

## What is not known
- The card's time in the made towns, and High taken down step by step: tests for the PC are waiting.
- How much slower an old PC is than the GitHub machine used here.
- The towns were settled for nine days. A town that has grown over years may hold more records.

How to build and time them again: `tools/bigtown/README.md`.
