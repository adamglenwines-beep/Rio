MEMORY OF A RUN HERE (PC renderer, 1600x900, slot fresh, most it took): now 9.1 to 9.2 GB; with the pictures of before about 0.45 GB more. Seats stay at 8900.
# V1 notes (24 Dec, 17:00 UTC)
- Commits on wt-v: f30f54e9 mipmaps, 47f70e4f packing + picture_means.gdshaderinc. After it (not committed yet): the pebbles under water get no extra blur (water.gdshader pgx), engine-facts.
- wt/v: data/pictures.json (list), tools/textures/set_imports.py (writes .import), tests/pictures_test.gd, tests/qa/pictures.gd (one run, several texture sets swapped in), tools/textures/compare_sets.py (numbers).
- v1/old = copy of the checkout at c79013ce with its imports (before). v1/mips = .import + .godot/imported of the mips-only state.
- v1/three = pictures of run 1 (sets now, old, mips). ATTENTION: its first set (now) lacks grass and foam (they are laid bit by bit; first visit). So compare mips with old there. pictures.gd does a lap first since.
- Run 2: v1/pc-two.sh (sets now, old; places2.json), then v1/pc-old.sh (the untouched old checkout: v1/oldrun). Logs two.log, oldrun.log, memory in mem.log.
- All 100 rule tests passed at 47f70e4f (tlogs, tests.out).
- To do: look at run 2, sheets v1-close.jpg, v1-from-above.jpg, readme.md, engine-facts section, commit.

## 24 Dec 22:50 UTC, from the lead
The builder was cut off by a usage limit at about 17:48 and the machine was restarted. Everything it had is committed on wt-v (last commit 8f96710c). Read these notes and the commits first and go on from there; do not start from nothing.

## 25 Dec 03:05 UTC, from the lead
Going on now. godot-v1 has moved on to v1.391 (old switches taken out: some shaders are shorter there); do NOT merge it in, the lead does that. New since your notes: ENV.md's last part (a small own scene in the PC renderer needs only about 1.5 GB and
gets a seat at once; the whole game in the PC renderer needs 8.9 GB and waits long: so take all the pictures you still need in ONE such run). What is left is the list "To do" above: look at run 2 (if its pictures are gone, take them again in one run), sheets, readme.md, commit, hand in.

## 25 Dec 03:20: six.sh pc = the one last picture run (now against old, pictures AND shaders of the old checkout), out in v1/six, places6.json; six.sh gl = quick try. After it: sheets.py, readme.md, commit.
- 25 Dec 04:00: the first six.sh run was stopped: QA.snap's quick way does not apply at the game's own picture size (0.77), so it took 60 whole frames a place; pictures.gd waits by itself now (_settle). Running again. redraw.sh (headless, redraw old/new) waits in the queue: redraw.out. Rough readme.md and sheets.py are written.
- 25 Dec 04:35: FOUND by run six (now against the true old shaders): bed_mean was handed to the water shader as a Color, which arrives as 0 in a plain vec3, so shallow pebbles were far too bright. Mended in main.gd + test, committed. Pictures of v1/six with sea in them (dock, piazza, low, stone, above150) are OUT OF DATE for "now"; land, cliff, church, store, sky are fine. Next: seven.sh = the sea places again (out v1/seven), then sheets.py (takes pictures from seven where there, else six).
- 05:10: sheets and readme.md done, committed. Left: tests3.out (all tests once more), redraw.out, hand in.

**From the lead, 25 Dec 05:45 UTC: runs now go to GitHub's machines.** `pl.sh` with vulkan does it by itself (same words, same folders, pictures and log come back at the end, no waiting in line, about 1 minute of setting up);
`$S/far.sh LIMIT LOG cmd...` does it for anything else over two minutes: all rule tests (`LOGS=$S/logs/mine J=4 $S/far.sh 1200 $S/logs/mine.log bash tools/run/tests.sh`), scripted games, stories, the picture check. Several at once are fine.
`HERE=1 $S/pl.sh ...` keeps a small scene here. How it works: the first part of $S/ENV.md. What still waits in line here may be stopped and started again that way.

## 25 Dec 06:20 UTC, judge 1 (all in v1/judge1: shots.gd, views.txt = 35 views, cmp.py, reg.py, worse.txt; p_old, p_new, p_try = pictures)
- Old twice on two GitHub machines = the same bit for bit, so every difference old/new is the chunk's.
- To mend: (1) far sea near the horizon lost its fine ripples and small white caps (noise.png's smaller copies): noise_tex in water.gdshader to filter_linear_mipmap_anisotropic brings most back (p_try, h1.jpg), time it;
  (2) pebbles under water at 40 m smeared (cala40, dock40; g1.jpg): anisotropic on bed_tex does NOT help (p_try2); take the gradients smaller (about half; a number in data/water.json), bed_tex and peb_hgt.

## 25 Dec, try 2 (after judge 1): work in v1/t2: shots.gd (judge's views, several versions of water.gdshader in one run: sets.txt), go.sh NAME --views= --sets=; pictures p_<set>
- Measured (t2/cmp.py, time1.log): noise.png read anisotropic in ALL sea reads brings ripples and caps back (fine detail 84 -> 90-94 % of old, with caps read at full size) but costs +27 % at the open sea, +8 % at 150 m: too dear. Pebbles: gradients times 0.4 = about 80 % of the old detail, sparkle below old. Trying: a bias worked out once per dot from the slant (free on a card), caps read at full size. Roof rows: 4 pictures of bumps unpacked again (kind roof_bumps), committed.
- 07:15: final: NOISE bias by slant (far_crisp 1.0), caps at full size, pebble_crisp 0.4, roof_bumps plain; time2.log: no dearer. Last: t2/fin.out (35 views with the final state, p_fin), alltests.out, new sheets + readme.md, commit, hand in.
- 07:45: try 2 done, commit b7b23b81; merging with godot-v1 conflicts in water.gdshader, plaster.gdshader, stone_wall_04_c.jpg.import (see hand-in).

## 25 Dec 10:07 UTC, judge 2 (v1/judge2: all.txt = 59 views, pics.gd, time.gd, cmp.py, sh.py, A..I.jpg)
- PASS. Sea to the horizon, pebbles, dockhouse roof, cliff blocks all mended; 100 rule tests ok; no error or warning in the picture runs; 971 -> 608 MB.
- Only text to put right: against the TRUE old checkout, taking turns on one GitHub machine (3 rounds), frames are 5 to 10 % dearer there (v150 2169 -> 2324 ms, v40 1763 -> 1902, open 695 -> 740, outpost 1326 -> 1456, cala40 1515 -> 1644, low 1819 -> 1928).
  Split: smaller copies: open sea +9 %, town +2 %, outpost +1 %; packing: town +6.5 %, outpost +7 %, open sea 0. Both are what a card does by itself. readme.md ("a frame takes as long as before") and engine-facts ("BC1, BC3 and BC5 do not slow the pictures taken in the cloud") say otherwise.
- The three v1-*.jpg sheets are 740 to 890 KB (ENV says about 500).
