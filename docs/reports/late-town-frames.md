# What costs pictures a second in a late town, and what would help (FPS1 and HI1, 28 December 2026)

**At High the graphics card sets the pace: about 62 ms a picture in Adam's late town at 1x, so 16 a second. 30 a second needs 33 ms. The savings below that hardly show add up to about 16 ms at the usual height (62 down to about 46). The new unseen savings brought about 10 of them. So 30 is not promised.**

Milliseconds are his card's (GTX 1050 Ti, 1920 x 1061, High), one thing at a time, in the order *usual height / close by / from high up*. Figures marked * are estimates. "017" = to be filled in from test 017. Nothing measured in the cloud is given as a figure for his PC. In the made towns the card needs a little more (67 and 69 ms), and in the biggest one the processor holds it back too: 86 ms a picture.

## Measured on his PC, 29 December 2026 (tests 017 to 020 and 023 to 028)
What the graphics card needs for a picture at High, paused, in ms. Two equal runs differ by up to 2.

| Late town | his own view | usual height | close by |
|---|---|---|---|
| High without any saving | 58 to 60 | 54 to 56 | 41 to 42 |
| **The unseen savings** (in the game since v1.520) | 48.5 | 46 | 34 |
| **Offer A:** those, dark corners off, shadow edges and shadows as in "As now", simpler house parts sooner, things nearer; trees whole | 38 | 35 | 23 |
| **Offer B:** the same, but dark corners stay, at half the work | 42 | 39 | 26 |

- **Steps 3 and 4 of the table below:** heavy materials once: 8. Land painted before the sea: 4 to 6.5. The sea asks only the boats in view: about 1. Together about 10. Leaving out what is hidden: under 1, but 4 from low down.
- **Dark corners "at half the work" saves only 0.5.** Off saves 8.5 to 12.5. So the corners are the dearest single thing that hardly shows from the usual height.
- **Played at 1x,** his own view in the made town of 271 families: 16 pictures a second without savings, 20 with the unseen ones, 24 with offer A.
- **30 a second is not reached everywhere.** With offer A the card alone would allow about 29 at the usual height, 26 in his own view and over 40 close by. In the big made towns the processor is then the slower one.
- **v1.496 against the newest version at that time,** at 1x and High: 10 to 12 pictures a second instead of 9 to 10 in the town of 271 families, 8 to 9 instead of 7 to 8 in that of 633.
- **Godot 4.8 (v1.533) costs his card more than 4.7.2 (v1.532):** 56 against 50 ms in the late town (two runs each), 59 against 52.5 in the town of 271 families. The processor's part is about the same or a little shorter. It is nearly all in the softest shadow edges: see "What Godot 4.8 does slower" below.

## What the surfaces cost, at each height (SURF1, his PC, 29 December 2026, tests 033 to 040)
Two made towns at High, paused, v1.533 on Godot 4.8. In ms of the graphics card: how much a picture gets quicker when one kind of surface is painted plain grey, with the same shapes and shadows. So this is all that its paint costs, and the most that a simpler surface could ever save. First number `late` (123 families), second town270 (271). Two equal runs differ by up to 0.4 (close by in `late` 0.9).

| Painted plain grey | close by (22 m) | usual height (60 m) | from high up (120 m) | zoomed right out |
|---|---|---|---|---|
| *High as it is* | *39.6 / 41.5* | *44.4 / 45.2* | *51.3 / 61.4* | *54.4 / 63.7* |
| **Everything** | 13.6 / 13.8 | 13.6 / 13.4 | 19.8 / 23.5 | 31.7 / 35.2 |
| **The sea** | 2.2 / 2.6 | 3.9 / 3.7 | 10.3 / 13.1 | **31.0 / 34.8** |
| **Ground, paving, terraces** | **8.4 / 7.5** | 3.9 / 3.7 | 5.1 / 4.3 | 0 |
| Roofs | 0 | 3.4 / 2.1 | 0.9 / 0.7 | 0 |
| Walls, windows, shutters | 1.8 / 1.4 | 1.5 / 2.3 | 1.6 / 1.8 | 0 |
| Goods, boats, people | 1.1 / 1.4 | 0.4 / 1.2 | 0.5 / 1.2 | 0.7 / 0.6 |
| Rocks and cliffs | 0 | 0.5 / 0.5 | 0.8 / 0.9 | 0 |
| Leaves and plants | 0 / 0.4 | 0.5 / 0.4 | 0 / 0 | 0 / 0 |

- **About a third of a picture is paint** close by and at the usual height; the rest is shapes, shadows, dark corners and smooth edges. Zoomed right out it is over half, and nearly all of that is the sea.
- **Worth work: the sea from far off** (job SEA5) and **the ground close by**. Walls and roofs together never cost more than about 5.
- The processor's time does not change with the paint.
- Pictures: [the usual height, one kind grey at a time](../progress/adam-feedback-2026-12-29/surf1-plain-usual.jpg) and [the sea from further off](../progress/adam-feedback-2026-12-29/surf1-sea-far.jpg).

### Simple surfaces far off: hardly anything to gain
Tests 037 and 038, the same towns. Roofs, open ground and walls that further off leave out their bumps and fine second pictures but keep their colours, streaks and fallen plaster. In ms saved (first `late`, then town270; a minus = it got slower):

| Simple from | close by | usual height | from high up | zoomed right out |
|---|---|---|---|---|
| roofs and open ground 30 m, walls 60 m | 1.0 / 0.8 | 0.2 / 0.4 | 0.6 / 0.4 | 0.2 / 0.5 |
| the same, all from 60 m (from high up and right out: 120 m) | 1.1 / 0.9 | -0.6 / -0.1 | -0.1 / -0.4 | 0.1 / 0.5 |
| only open ground, from 30 m | | 0.6 / 0.5 | 0.1 / 0.1 | |
| only roofs, from 30 m | | 0 / -0.3 | 0.2 / 0.2 | |
| only walls, from 60 m | | 0 / -0.1 | 0.3 / 0.1 | |
| nothing simple, only asked for each dot | 0.6 / 0.9 | -0.7 / -0.2 | | |

- **Not worth building.** Never more than about 1 ms, and close by the same saving came with nothing made simple at all, so it is not the simple surfaces that bring it.
- The surfaces leave out most of their fine work by distance already, and asking "how far is this dot?" costs about what is saved.
- Two of the thirteen shortcuts for the open ground did not take on his PC (a fault of the test). The ground's figure may be a little low; that does not change the answer.

### Nobody drawn at all
Tests 039 and 040, usual height, about ten in the morning. The most that any simpler person could ever save in drawing. They still walk and work; only drawing them stops.

| | people | card, paused | whole picture at 1x |
|---|---|---|---|
| `late` | 113 | 0.6 ms of 43.5 | 0.5 to 0.9 of 44.9 |
| town270 | 279 | 0.6 ms of 45.3 | 0.7 of 46.2 (second turn; in the first the game was still settling) |

- **Simpler people are not worth making.** Leaving out mules and carts as well brings nothing more that can be seen.
- What people cost the processor by walking and working is another matter: see `big-towns.md`.

### What Godot 4.8 does slower
The card's own clock inside one picture, the made town `late` at High, in ms:

| | first painting (shapes, depth) | shadows, dark corners and colours | sky, glass, the rest | together |
|---|---|---|---|---|
| Usual height, Godot 4.7.2 | 6.4 | 28.5 to 29.0 | 3.4 | 38.6 to 38.9 |
| Usual height, Godot 4.8 | 6.6 | **34.0 to 34.6** | 3.0 | 43.7 to 44.4 |
| From high up, Godot 4.7.2 | 7.5 | 32.9 to 33.3 | 3.6 | 43.9 to 44.6 |
| From high up, Godot 4.8 | 7.6 | **39.5** | 3.5 | 50.7 to 50.8 |

- **It is the softest shadow edges.** With hard edges, or edges as in "As now", both Godots are equally quick (tests 031 and 032). With the softest, 4.8 needs 4 to 6 ms more.
- With the sun throwing no shadow at all, 4.8 is still 4 to 5 slower as long as the softest edges are switched on. So most likely it is not the looking that costs, but that this long piece of work is part of every surface's program. Nothing in Godot's own code for it has changed; the card's driver may turn it into something slower. That is a guess.
- **The same picture for less, from the version after v1.538:** "Softest" now looks 16 times instead of 32, and the edge is drawn as wide as before. Looked at by day, late in the afternoon, at dusk and at night: on average a dot differs by at most 0.08 of 255, by 23 at the most. [Usual height](../progress/adam-feedback-2026-12-29/edges-usual.jpg) and [close by](../progress/adam-feedback-2026-12-29/edges-close.jpg), enlarged: the first two are before and now. What it saves on his card is not known yet; a test for it is laid down.
- If 16 looks still turn out slow, 8 looks with an edge as wide ("B" in the pictures) come next: the edge gets a little grainy close to. That is his choice.

## The softest shadow edges (EDGE1, tests 041 and 042, his PC, 29 December 2026)
The card's time for a picture at High in the made town `late`, in ms.

| | 4.7.2, 32 looks | 4.8, 32 looks | **4.8, 16 looks, edge as wide (in the game since v1.539)** | 4.8, 8 looks ("As now") |
|---|---|---|---|---|
| usual height | 38.5 | 44.1 | **37.1** | 36.0 |
| close by | 37.4 | 40.2 | **35.9** | 34.7 |
| from high up | 44.6 | 50.8 | **42.7** | 41.8 |

So Godot 4.8 is no longer the slower one. A shadow picture half as fine would save about 1.6 more at the usual height and 2.6 close by, but shows (a choice for Adam, not in the game).

## The lighter sea (SEA5, tests 046 and 050, his PC, 29 December 2026)
The card's time for a picture at High in the made town `late`, in ms: v1.537 against the same with the lighter sea.

| | before | after |
|---|---|---|
| usual height, 60 m | 43.4 | **41.1** |
| close by, 22 m | 36.4 | **32.1** |
| beside the water, 22 m | 37.7 | **36.0** |
| from high up, 120 m | 50.2 | **44.4** |
| over open water, 120 m | 46.1 | **39.4** |
| right out, 1500 m, no sea chart | 53.8 | **26.3** |

Most of it comes from bigger triangles far off (3.2 at 120 m, 10 right out) and from painting the sea last (2.4 close by). The softer shadows of v1.539 come on top of this.

## The lighter ground (GROUND5, tests 048 and 049, his PC, 29 December 2026)
The card's time for a picture at High in the made town `late`, in ms: v1.538 against the same with the lighter ground.

| | before | after |
|---|---|---|
| usual height, 60 m | 42.8 | 42.9 |
| close by, 22 m | 36.4 | **34.4** |
| from high up, 120 m | 49.8 | 50.0 |

Close by most of it comes from working the ground out once instead of twice from 10 m on (1.4). Two offers were timed too and are not worth it: plainer far copies of the open ground 0.6 at the usual height and nothing elsewhere; bump pictures packed smaller 0.1. The cloud had promised half of the ground's work close by; his card gave 4.8 to 2.9.

## All together: v1.544 (tests 052 and 053, his PC, 29 December 2026)
At High, at 1x, ms; "a usual picture" and the card's share of it, 20 to 45 s after loading.

| | v1.532 (4.7.2) | v1.533 (4.8) | **v1.544** | v1.544 at Low |
|---|---|---|---|---|
| his late town: a usual picture | 50.9 | 56.8 | **45.2** (22 a second) | 28.9 |
| the card | 49.8 | 56.0 | **44.3** | 15.8 |
| made town, 271 families: a usual picture | 94.5 | 89.3 | **87.1** (11 a second) | 66.2 |
| the card | 52.5 | 59.3 | **44.8** | 17.4 |

In the late town the card is still what holds it back at High, but the processor alone already needs about 29. In the town of 271 families the processor holds it back at every setting. So the next saving is the processor's work in each picture (FPS2).

## The processor, first part: v1.550 (tests 059 and 060, his PC, 29 December 2026)
Usual picture at 1x, ms; three stretches after loading.

| | v1.549 | **v1.550** |
|---|---|---|
| made town, 271 families, High | 89.2 / 88.1 / 98.4 | **61.9 / 62.7 / 47.2** |
| the same at Low | 66.2 | **28.5** |
| his late-town size, High | 47.8 / 42.1 / 42.2 | **43.7 / 42.5 / 42.3** |
| the same, 1 picture in 100 slower than | 95.8 / 63.7 / 69.5 | **74.0 / 45.8 / 53.6** |
| the same at Low | 23.8 | **17.4** |

In the late town at High only the card is left to mend.

## Best first

| | Step | Brings | What he would see | How sure |
|---|---|---|---|---|
| 1 | **Dark corners off** | 8.2 / 5.2 / 7.1 (12.7 in the town of 633) | Next to nothing from the usual height. Close by, the shade under eaves, sills and stalls is gone ([picture](../progress/adam-feedback-2026-12-28/hi1-dark-corners-off.jpg)) | Measured |
| 1b | or **dark corners, cheaper** | 017 | About half of that change ([picture](../progress/adam-feedback-2026-12-28/hi1-dark-corners-cheap.jpg)) | Not measured |
| 2 | **Simpler shapes sooner, only for walls, windows, doors, shutters and sea rocks** | about 2.5* / 1* / 4.5* | Hardly anything ([picture](../progress/adam-feedback-2026-12-28/hi1-shapes-houses.jpg)) | A guess from the triangles saved; 017 times it |
| 3 | **The sea and other heavy materials worked out once a picture, not twice** (in this version) | 017 | Nothing | Pictures compared; time not known |
| 4 | **What stands behind houses and hills is not drawn** (built, switched off) | 017 | Nothing found standing still; not yet looked at while the camera moves | See below |
| 5 | **Shadow edges** As now | 3.2 / 2.4 / 3.3 | Slightly harder edges ([picture](../progress/adam-feedback-2026-12-28/hi1-shadow-edges.jpg)) | Measured |
| 6 | **Shadows** As now | 1.8 / 5.2 / 0.8 | Coarser small shadows close by ([picture](../progress/adam-feedback-2026-12-28/hi1-shadows.jpg)) | Measured |
| 7 | **Things and people** As now, trees kept whole | under 2.0 / 0.2 / 4.3 | Pots and tufts end nearer ([picture](../progress/adam-feedback-2026-12-28/hi1-things-nearer.jpg)) | Measured together with simpler shapes, so less than this; 017 times it alone |

**Together:** [High today, beside all of it with dark corners off, and with dark corners cheaper](../progress/adam-feedback-2026-12-28/hi1-together.jpg). He chooses from the pictures; none of the steps that change the looks is in the game.

**Not good: simpler shapes for everything.** It was measured at 8.1 / 2.0 / 9.6, but from high up it takes the leaves off the trees, and the flowers at the windows change colour ([picture](../progress/adam-feedback-2026-12-28/hi1-shapes-everything.jpg)). The levels Low, Medium and As now have a little to a lot of this already: at As now the cypresses lose their foot from high up. The cure is known from the new stone pine (no simpler copies for leaves) and could be given to the other trees.

## "If we don't draw things on screen that the player isn't looking at, would that have an effect?"
- **Outside the picture:** Godot leaves those out already.
- **Hidden behind a house or a hill:** they were all drawn until now. Leaving them out is built and switched off (`hidden` in `godot/data/less_painting.json`, or the start word `--hidethings`). Drawing jobs saved in the test towns, shadows included:

| | things | triangles |
|---|---|---|
| usual height, `late` / town270 | 11 % / 9 % fewer | 8 % / 6 % fewer |
| from low down, `late` | 43 % fewer | 33 % fewer |
| in the square, `late` | 21 % fewer | 14 % fewer |

- So it helps most from low down, and only a little from his usual height.
- The processor has to work out what is hidden. On a cloud machine that came out between 0.4 ms less and 0.5 ms more a picture. An older processor needs longer.

## Where the rest goes
- **The sea: about 8.5 ms** at the usual height (10 in the town of 633), though it fills a sixth of the picture. Earlier reports said it was nearly free; that was a mistake in the test. Step 3 aims at it.
- **Full size and Fine edges: about 20 and 13 ms** against half size and no smoothing. He wants both kept, so they stay.
- **Small parts of houses: 5.8.** Fading them out sooner would show.
- **Not worth it:** shadows of small parts (0.5), trees (0.7), plants (0).
- **A simple tilt-shift:** 017. Only to be timed, not built.

## Not known
- Everything marked 017, and whether the savings add up as they do on paper.
- The first minute after loading and 10x are the processor's: see `big-towns.md`.
