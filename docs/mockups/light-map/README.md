# The light, set from a target picture, and a map of light (30 Dec 2026)

Made in the project chat for the jobs LIGHT1 and LIGHT2. Mock-up scripts only: nothing here is part of the game. Game used: v1.551, Godot 4.8,
the cloud (no graphics card), 1280 x 720, Adam's slot 8 town (his save and its pictures stay private).
**Pictures:** private repo `Rio-reference`, `briefs/light-2026-12-30/`.

## What was found
1. **The shade still has a violet veil.** The art guide says "deep but not blue". It comes from the colour of the ambient light and the violet fill light.
2. **In Porto Vecchio the shade is most of what one sees.** Worked out from the town's heights: of the main piazza 25% is in the sun at noon, 28% at best (11:00), 4% at 14:00 and nothing from 14:30.
   Of the whole town (50 m round the well) 69% at noon, 22% at 15:00, 7% at 16:00, nothing at 17:00: the hill stands in the way. Its golden hour is the morning.
3. **A program can set the sliders from a target picture.** It compares how the colours of the town are spread in both pictures (Lab, 20 to 40 directions, no sea, no bars), so the two need not show the same houses.
   Real game, waterfront at 8:00, against `look-target-v4`: **4.2 with today's light, 2.5 with the numbers found** (0 = the same spread).
4. **One darkness of shade cannot serve both places.** The dark shade that suits the waterfront in the morning makes the piazza gloomy at noon (tried).

## The numbers (sliders, -100 to 100)
| | sun | warm | high | shade | blue | corner | colour | contrast | bright | haze |
|---|---|---|---|---|---|---|---|---|---|---|
| Morning (searched) | 47 | 3 | 0 | 62 | -64 | 0 | -25 | -11 | -15 | 0 |
| Noon (only the veil taken out, by eye) | 10 | 0 | 0 | 0 | -64 | 0 | -10 | 5 | 0 | 0 |

- `colour` was held at -25. Left free, the program goes to about -97, only because the target's houses are ochre and ours are pink and violet.
- Late afternoon was not searched: at 16:24 the whole town lies in the hill's shadow.

## How the search works
- **Light adds up.** `lights_apart.gd.txt` draws the sun alone, a white shade alone and nothing at all (linear, HDR). Mixing these gives the game's own picture back, so a program can try about 75 settings a second without the game.
- **Two traps, both met:** the slider "bright" is exposure (before the tone curve), not brightness after it; and the separate pictures came out about half as bright as the game's. Without a check the first answer looked
  better on paper and was **worse in the game** (7.8). So: teach the quick model with 10 to 15 real pictures (`search_corrected.py`), search, then check in the real game.
- In the real game one try took 17 to 29 s here (`search_in_game.py` with `try_in_game.gd.txt`).

## The map of light (LIGHT2)
- **Today** ambient, fill and bounce are the same at every spot, and fill and bounce go through houses. Dark corners (SSAO) reach about 1 m. So a narrow lane gets as much shade light as the open quay.
- **The map:** a box of points round the town, 1 m apart and 1.5 m up, six directions each: how much sky is seen from there, and how much sunlight comes back from ground and walls close by.
  A box of 108 x 106 x 33 m has 252,000 points; as 8-bit numbers about 6 MB.
- **How it was worked out:** one picture from straight above gives the height of everything (0.25 m a dot); from each point 24 directions are followed over those heights for 60 m. 80 s for each of the two passes on 2 cores in numba,
  not made for speed. In the game it is needed again only round what was built, and for the sunlight part when the sun has moved.
- **Read by a surface** with its place and its direction (half a metre off the wall): sky x sky colour + sunlight from around, in place of ambient, fill and bounce.
- The calculated pictures were made **without** dark corners.
- Calculated, not exact: sliders alone came 21 to 26% of the way from today's picture to such a picture.
- **For the picture from above:** hide what swells with distance (materials whose vertex part uses `PROJECTION_MATRIX` or `VIEWPORT_SIZE`: ropes, arrows) and the loose hill grass, or huge sheets lie over the town. Houses being raised show their finished height.

## What was not checked
Speed of any of it. The other islands, their stone, night, cloud over the town, High beside As now, late afternoon. Noon has no target picture.
