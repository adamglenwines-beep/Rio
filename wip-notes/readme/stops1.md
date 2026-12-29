- **Cart road.** The first press of the Cart road tool stood still for more than 2 seconds on Adam's PC. The steepness of the hills is now worked out beside the game in the first seconds after a town opens, and the green and red ground is laid a little in each picture, from the middle of the screen outwards.
- **House cards.** A card is there at once. It used to wait for a walk that nobody had looked for yet (half a second for the first quarry or winemaker). Now that one number is left out and comes a moment later.
- **The store house's card** does the same with its distances.
- **The Map's "all food"** was the longest stop of all: 13 seconds in a big made town and 5 in a late one on Adam's PC. The numbers over the places are there almost at once; the arrows follow a little later, the nearest first. When something changes while the arrows are shown, the old ones stay until the new ones are ready.
- The small pills beside the arrows (porter, mule, cart) come the same way.
- In a pause the carriers' new plan is worked out a little in each picture too.
- A card is not made again while the mouse button is down, so a click on it is not lost.
- What is shown in the end is the same as before. Compared in two test towns: every house card, every store card, and the Map's numbers, arrows and pills for all food, fish and wood.
- In a big town the last arrows of "all food" come a few seconds after the press. The numbers come first.
- Not mended yet: the first press of the pier tool, the house boxes (function tool), the dock card and its New town page, the trade post's and the fountain's card, saving.
- Numbers: data/play.json "ahead", data/cart_roads.json "shade" picture_ms, data/track.json picture_ms.
- Checks: tests/qa/tool_stops.gd opens every tool, card and screen and times it; tests/qa/map_lines.gd compares the arrows.

Longest picture at the first press, on Adam's PC at High (a usual picture takes 45 ms), v1.550 and now:

| | late town | made town of 271 families |
|---|---|---|
| Map, "all food" | 5318 → 128 ms | 13167 → 143 ms |
| Cart road tool | 2309 → 99 | 3098 → 113 |
| Quarry card | 586 → 113 | 493 → 84 |
| Winemaker / lemon grower card | 513 → 123 | 764 → 162 |

A little slower than before: the second press of the Cart road tool in the big made town (97 → 161 ms).
