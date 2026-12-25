# X4 notes (branch wt-arrows, /home/user/wt/arrows)
- QA script godot/tests/qa/arrows.gd (--facts, --goods/--view shots); scratch x4/facts.sh N, x4/pics.sh TAG LOOKS GOODS HOURS views (GitHub)
- Before (old code, late save, here): food 22 lines, 17 marks, build 113-126 ms; fish 8 lines, 7 marks, 84 ms; remade every 5 game minutes with fish/food and at each zoom step.
- Plan: rules in track.gd (net: joins ways), drawing track_view.gd (mesh once, shader scales by distance: shaders/arrows*.gdshader), numbers scripts/number_spread.gd, switch "arrows" in data/stone_run.json (--oldarrows), numbers data/track.json "clear", key under the banner in game_ui.gd, outline by stencil shaders/in_use_*.gdshader.
- fish starts at landing: field_daily._live_marks

## State 25 Dec, evening
- All committed on wt-arrows. Built, tested, pictures made. Left: nothing. (tests4, look5, time6 are the last runs.)
- Timing (GitHub, time3/time4), fresh start word c7ca3a93... same old and new. Sheets: x4/final.py -> docs/progress/plots-checks-cliffs/x4-arrows.jpg; film x4-arrows.mp4 from film2.
- Detours: x4/det1.log (--detours).

## Judge 1 (25 Dec, 09:25 UTC): scripts and pictures in x4/judge1 (j3.gd numbers, t2.gd times, t3.gd short trip and triangles, t4.gd heights, prim.gd triangles a frame)
To mend: (1) track_view.gd:707 `more.values().max()` is null when no way of at least `least` metres is left: script error. (2) fuel line zigzags at (62,-61) and (72,-60). (3) white line round houses: 72,000 triangles x9.
(4) first showing of clay, fibre, flour, wood, wine slower than old (t2.log).

## Try 2 (25 Dec, 10:05 UTC), scratch x4/t2
- Outline from simple shapes: scripts/in_use_shape.gd + kit/outlines.res (tools/bake_outlines.gd dump -> tools/kit/outlines.py -> pack; 8 min). track_view._soft_rise (ramp), _long_enough (short trips), number_spread.step (follows the camera), track.aside faster.
- t2/hl.sh SCRIPT LOG = headless late save here (all.gd = times+triangles+heights of all goods; houses.gd/.py = silhouettes); t2/pp.sh TAG LOOKS HOURS good:name,x,z,yaw,pitch,dist... = pictures on GitHub.
- Left: look at p1/p2 pictures, all rule tests, numbers check (judge1/j3.gd, facts), sheets (final.py), readme.md.
- 10:55: all mended and committed; 106 rule tests pass; timings t2/ft.log; numbers t2/j2c.out. Only left: final pictures p4, p4b, p5, film -> final.py -> x4-arrows.jpg/.mp4, commit, answer. Way's hooks: Track.no_hooks.
- 11:10: DONE, final commit 4b2a8dab; pictures and film renewed.

## Judge 2 (25 Dec, 11:45 UTC): scripts, logs, pictures in x4/judge2
To mend: the white line paints a whole roof slope with white stripes on workshop houses (clay, flour; 20 to 60 m) because RoofTilesNear is left out of the mask (in_use "leave"): z1.jpg, z3.jpg. All else from judge 1 is mended (first.log, num.log, mv60.log, h.log).

## Try 3 (25 Dec, 12:10 UTC), scratch x4/t3
- Near roof tiles are now in mask AND line (only ~3,000 triangles a house); line's foot laid on the level ground (in_use_line.gdshader `ground`) instead of share 0.006; TrackView._roofs_came remakes a line when near tiles arrive; field_daily._live_marks: `home` only when landing > 1 m from the house. t3/pp.sh TAG LOOKS HOURS good:name,... looks new (nearer .25), b (.12), c (.06).
- Tavern: leaves are shrunk and wrapped apart, small things grouped by side of the house (outlines.py LEAVES, STAND); in_use.nearer 0.06 chosen. Bake: t3/out (dump, outlines.py out sheet.png, pack).
- 12:30: b1/b2 pictures: roofs clean from 8 sides. New small fault: 1 px dashes at shutters/eave of tavern with nearer .06 -> v1 run compares m<mask><line> cm.
- 13:05: cause of the dashes: slits in the simple shape at open windows; walls now filled (outlines.py fill), nearer [mask, line] for buildings [.16,.06], nearer_house [.12,.12]. Final runs e1 (tavern, stores, night), e2 (houses), e4 (old/new for the sheet). Then: final.py -> sheet, README text readme.md, all tests, answer. t3/tests.log: 106 pass (before this), fr.log: frame old = new, ft.log: first showing.
- 13:00: DONE, try 3. Final commit 625ec055; 106 tests pass (t3/tests2.log), fresh start same words, sheet renewed.

## Judge 3 (25 Dec, 13:50 UTC): scripts, logs, pictures in x4/judge3
Workshop roofs clean from 8 sides; tests 106 pass; numbers 0 of 120 places. Two small things left (z3.jpg: old, new, new with ground = 0): white strip about three times too thick on the roof between two houses in a row
((88,-13.6), yaw 202, 28 m) and white smears on the stall's canopy at the tavern (yaw 10 and 280 at 45 m, yaw 55 at 33 m). Cause of the first and most of the second: in_use_line.gdshader's `ground` pull works on every corner, not only on those at the foot.
