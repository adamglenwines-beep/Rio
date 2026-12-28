# What costs pictures a second in a late town, and what would help (FPS1 and HI1, 28 December 2026)

**At High the graphics card sets the pace: about 62 ms a picture in Adam's late town at 1x, so 16 a second. 30 a second needs 33 ms. The savings below that hardly show add up to about 16 ms at the usual height (62 down to about 46). What the new unseen savings bring on his card is not known yet: test 017 on his PC measures that. So 30 is not promised.**

Milliseconds are his card's (GTX 1050 Ti, 1920 x 1061, High), one thing at a time, in the order *usual height / close by / from high up*. Figures marked * are estimates. "017" = to be filled in from test 017. Nothing measured in the cloud is given as a figure for his PC. In the made towns the card needs a little more (67 and 69 ms), and in the biggest one the processor holds it back too: 86 ms a picture.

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
