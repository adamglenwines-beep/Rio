# CT2 notes (wt-twotowns): Riomaggiore (70%) and Manarola (1:1), recipe tools/island/VERNAZZA.md
Adam: see job CT2 in claude/plots-checks-and-cliffs-plan.md; brief of the lead in his start message: varying shore (one 1-2 boats, one 2-3), no flat ground added, playable; four New game buttons; trade post's grey slab at Vernazza: find why, mend for all if small.
Outline picture: ONLY in $S/private/twotowns.  Import done 30 Dec.
## State 00:15 UTC
- src.py -> the two *_source.json; isle.py -> island jsons, lands.json, stone, cliff_look; plan.py -> fresh_start plans; make.sh = ground, beds, waves, lace, hills, chart; quick.sh = ground + probe (beach room, docks); lay.py = slope map; play.sh LAND TRY = scripted town on GitHub.
- Ground: Manarola 3 gozzi, Riomaggiore 2. Lands test 70 ok. Menu: row "New game on" with 4 buttons (menu.gd shot). Trade post's slab fixed (field_buildings.gd: turned with dir, rubble + cobbles).
- Left: play tests, rock bake (tools/cliffs/bake.sh LAND), chart spots + sea_chart_test, docs (VERNAZZA.md, CREDITS, credits.json, DESIGN, guide), pictures, lands_menu.gd run, farbare.
## 00:25 UTC
- Final ground made (make.sh), committed. playhere.sh LAND = scripted town here (2 min). Manarola PASS (27 houses, 51-54 families, 43 days); Riomaggiore plan finished (15 houses, 27 families, 46 days; no room for the osteria round the well: left out of the plan).
- WhySign (WHY2) over a free plot swallows clicks of the Plots tool: seen, not changed; told in the hand-back.
- Rock bake running: bake.out (manarola then riomaggiore).
## 00:55 UTC
- All pictures taken and looked at; sheets made; shards beside Manarola's harbour taken out (cliff_look.json solid.cover.none manarola). Whole check running: full.out. Then: final message.
- 01:25 UTC: DONE. All committed; whole check passed but pictures_test, mended after (import settings), rerun alone: 0 failed. Final message sent.
- 05:00 UTC: DONE again. godot-v1 (v1.581) + wt-start1 (STORE1) merged; whole check passed; PC test in pc/.
