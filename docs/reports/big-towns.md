# Big test towns: how far does the game carry? (O15, 28 December 2026)

**The game carries 633 families, and at 1x a settled town of that size takes the processor 22 to 25 ms a picture, before anything is drawn (33 ms is 30 pictures a second). The work grows nearly in step with the town.
Slow are the first 20 to 60 seconds after loading, 10x speed in the big towns, and the graphics card at the level High.**

Three towns were built by a script through the game's own rules, the same every time. They are ordinary saved games. 1,000 families do not fit on the islands.

| | towns | families | houses | fishing boats | loads being carried when it was saved | loading |
|---|---|---|---|---|---|---|
| `late` (the old test town) | 2 | 123 | 59 | 13 | 6 | 21 s |
| town270 | 3 | 271 | 81 | 70 | 222 | 35 s |
| town470 | 5 | 469 | 139 | 169 | 358 | 60 s |
| town630 | 6 | 633 | 155 | 202 | 376 | 66 s |

![town270](big-towns/town270.jpg)
![town470](big-towns/town470.jpg)
![town630](big-towns/town630.jpg)

## The processor
Computing time for one picture in ms, without drawing, v1.496, all on one GitHub machine, each town twice. An old PC is slower than that machine; how much is not measured yet. 16.7 ms is 60 pictures a second, 33 ms is 30.
Machines differ: on two others the settled town270 took 15 to 16 ms and town630 16 to 20. So read the columns against each other, not as fixed numbers.

| | `late` | town270 | town470 | town630 |
|---|---|---|---|---|
| **1x, settled** | 5 | 12 | 17 to 20 | 22 to 25 |
| 1x, the first 15 s after loading | 5 to 32 | 42 | 56 | 59 |
| how long that lasts | under 5 s | 15 to 20 s | about 50 s | about 60 s |
| **10x, a usual picture** | 6 | 18 | 31 to 35 | 38 |
| 10x, one picture in ten is over | 13 | 37 | 83 | 88 |
| 10x, the longest in two days | 66 | 147 | 290 | 336 |
| 10x, stops over 250 ms in two days | 0 | 0 | 1 to 2 | 3 to 4 |

**What it is made of** (1x, settled, ms a picture):

| | `late` | town270 | town470 | town630 |
|---|---|---|---|---|
| waves under the boats, and wakes | 1.1 | 3.1 | 4.0 | 4.5 |
| people and carts | 0.7 | 2.4 | 3.9 | 4.7 |
| carriers | 0.4 | 3.2 | 5.0 | 4.2 |
| boats' ways | 0.5 | 0.2 | 0.2 | 4.1 |
| fishing boats | 0.9 | 1.5 | 2.3 | 2.8 |
| trading boats | 0.8 | 0.8 | 1.3 | 1.9 |
| bars and panels | 0.5 | 0.7 | 2.0 | 1.6 |

- **It follows boats and carriers more than families.** From 123 to 271 families it more than doubles, because `late` is a very quiet town: few boats, hardly anybody carrying. From 271 to 633 families it doubles again.
- **The boats' ways** cost 4 ms in town630 and next to nothing in town270 and town470. Why was not looked into; it should be.
- **`late` is therefore too easy a test.** Speed should be timed on town270 from now on.
- **10x** costs more in each picture because the day itself has to be worked out: carriers, families, houses, the plan.
- **Memory** grows from 1.4 to 1.8 GB, a save from 0.6 to 1.8 MB, and saving takes about 0.2 s at most. None of that is a worry.

### Why 1x can feel slower than 10x
After loading, the game works out the day's ways ahead of time and may use up to 24 ms of every picture for it. In town270 that lasts 15 to 20 s, in town630 about a minute, and only then does 1x run freely.
After switching down from 10x it is similar for 5 to 15 s (22 to 45 ms a picture), while the rest of the drawing catches up. Whoever loads and looks at 1x sees just that stretch.

## The graphics card
Timed on a GTX 1050 Ti (4 GB) in a grown town, standing still, 1920 x 1061, v1.494. Milliseconds of the card for one picture:

| | usual view (60 m) | close (22 m) | from high up (120 m) |
|---|---|---|---|
| As now | 30 | 19 | 27 |
| High | 50 | 34 | 45 |

**At High it is the card that sets the pace: about 17 pictures a second in the usual view (corrected, see below).** What High adds, one thing at a time:

| | usual | close | high up |
|---|---|---|---|
| Drawn at full size, not 77 % | 7.0 | 5.0 | 5.8 |
| Edges Fine | 4.0 | 1.5 | 2.9 |
| Shadow edges Softest | 2.0 | 1.5 | 2.2 |
| Shadows Fine | 1.8 | 5.0 | 0.7 |
| Things and people Further | 1.5 | 0.1 | 3.6 |
| Plants Further | 0 | 0 | 0.2 |
| doing them all together | 3.7 more | 1.8 more | 3.2 more |

What else costs (at As now, usual view): dark corners 6.4, simpler shapes further off would save 4.1, small parts of houses 4.3, all shadows 4.4. Trees and plants cost next to nothing in these views.

**Corrected later on 28 December.** This report first said that the sea costs next to nothing. That was wrong: halfway through the test the script took the sea's own paint off by mistake and never put it back, so everything timed after that had a blank sea. Timed before the mistake, at High in the usual view, the sea costs about 8.5 ms of the card in the grown town and about 10 in town630. The "close" and "from high up" columns above, and those of the later parts tests, were timed without the sea's paint: the true figures are higher. In the usual view High really takes 57 to 59 ms, not 50, and As now 36, not 30. The script is mended; the next test times it all again. More: `late-town-frames.md`.

**A big town draws more, but not in step with its families.** Things drawn in the high view: 10,500 in `late`, 16,000 in town270, 17,500 in town630; triangles 3.8, 5.8 and 6.5 million. One sees one town at a time. Measured since, at 1x: High takes the card 67 ms in town270 and 69 in town630, As now 41 and 42.

### What could come off High, seen least first
The same view at High, and beside it with one thing taken down (test town `late`, 60 m; the ms are the card's, timed one at a time at As now):

![cuts](big-towns/cuts-at-high.jpg)

- **Hardly to be seen here:** dark corners off 6.4, simpler shapes sooner 4.1, shadow edges 2.0, shadows 1.8, things and people 1.5. Together about 16 ms (corrected: from 57 to 59 down to a little over 40). In town270 the simpler shapes change the colour of the flowers at the windows a little.
- **Clearly seen:** edges As now (jagged stripes and railings) 4.0, size 85 % (grain in the grass) 3.9.
- Only this view was looked at. From close by the dark corners and the finer shadows show more.

## The two targets
| | how far | how sure |
|---|---|---|
| **60 a second on an ordinary gaming PC** (16.7 ms) | At 1x the processor's share alone: town270 12 ms, town630 22 to 25, and drawing comes on top. Town270 may just reach it, the bigger ones need about half of the work gone. At 10x it is out of reach without the bigger steps below. | Fairly sure for the processor. No such PC has been timed, so nothing is known about its card. |
| **Never under 30 (better 40) at 1x on the i7-3770 with the GTX 1050 Ti** (33 ms; 25) | High: 57 to 59 ms standing still (corrected), so about 25 too much, 33 for 40. As now: 36, so missed by about 3. | Sure for the card in that one town. The big towns were timed since: see above. |

40 a second (25 ms) is hard on that PC: from high up, even at Low, a picture took about 23 ms although the card needed only 13. There the processor becomes the limit.

## What to do, best first
Gains marked * are my estimates; the rest is measured.

| | step | what it brings | work |
|---|---|---|---|
| 1 | **A High made for this card**: dark corners off, simpler shapes sooner, shadow edges, shadows and small things as now; full size and fine edges stay | about 16 ms of the card* (added up; High starts from 57 to 59 ms, so this alone does not reach 30 a second) | small; has to be looked at from close by |
| 2 | **Less planning ahead in each picture at 1x** (now up to 24 ms) | the slow first 20 to 60 s go; the ways are ready later* | small |
| 3 | **Keep answers**: the boats' ways are checked anew in every picture though nothing changed; the same for the numbers in the bar | up to 4 ms in town630, nothing in town270; 1 ms for the bar* | small |
| 4 | **Boats**: the height of the waves only for boats in view, far ones every second picture | 2 to 4* of 5 to 9 ms | middle |
| 5 | **Carriers and people**: far ones less often, nobody worked out whom one cannot see | 2 to 5* of 6 to 9 ms | middle |
| 6 | **Fewer separate small parts of houses far away** | up to 4 ms of the card, 3 ms of the processor | middle to large |
| 7 | **The live day in C++ or on another core** | helps 10x, not 1x; how much needs a trial | large |

Steps 1 to 3 first: they are small and answer what is felt most. C++ last: at 1x the live day is not what costs.

## What is not known
- High's savings all together, and what stands hidden left out: a test for the PC is waiting (`late-town-frames.md`).
- How much slower an old PC is than the GitHub machine used here.
- The towns were settled for nine days. A town that has grown over years may hold more records.

How to build and time them again: `tools/bigtown/README.md`.
