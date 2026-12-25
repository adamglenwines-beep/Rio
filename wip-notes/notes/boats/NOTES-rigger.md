# Rigger's notes (T1)
Commands: `boats/pv.sh OUT.jpg boat:open,side,full,flutter,yard,sheet,jib,clock,yaw,pitch,dist,height ...` = pictures of the rig from the real shader WITHOUT Godot's
renderer (2 s; tools/kit/props/big_boats/rig/preview). `boats/bench.sh NAME name,boat,...` = the same in Godot's PC renderer (waits for memory). `boats/addjson.py` writes my blocks of data/big_boats.json.
`tools/kit/props/big_boats/rig/canvas.py` paints sail_c/sail_n.
Done: shader big_rig.gdshader, mesh scripts/big_rig.gd, scripts/big_boats.gd, switch in stone_run.json, PropKit.add, cargo.gd (new decks), mooring.gd (bitts), main._hull_half, sails at berths for outposts and the trading ship.
Next: rule test tests/big_boats_test.gd to run; picture script tests/qa/big_boats.gd; live catch on the tartana's deck; icons; fresh_start.sh; all tests; PC pictures.
12:55: committed 76f6e908. Rule test big_boats 103 ok, all 97 tests ok, scripted game gave both hashes (out/fresh1.txt). Icons in (icons.sh, icons_in.sh; never write_manifest: it drops 4 hand-made entries).
Waiting: PC pictures via bp.sh NAME [--only=...] (out/q1). Then sheets with sheet.py into docs/progress/plots-checks-cliffs/, --time run, last import after the shipwright's final files.
15:27: all in (e37ce6dc). Pictures in docs/progress/plots-checks-cliffs/t1-*.jpg. Only thing open: the timing old/new: `NEED=4300 bp.sh t1 --time` (log out/t1.log) never got its turn for memory.
## The mender (24 Dec, 17:35), after the judge's look1
Committed c21a449c, fc0018a3. Ropes under 2 dots wide = one plain colour (`rope_plain` in big_boats.json look; ROPE_MEAN in the shader, canvas.py prints it); sail_c/sail_n now with mipmaps and packed.
Every rope ends on something: `sail.fast` in big_boats.json (stem turns, the jib's cleat; measured on the hull with w/meas.py: python3 from the checkout's root), `_turns` and `_cleat` in big_rig.gd; the stern ropes end on the hull's own cleats (rig.bitts.stern).
Ashore: `BigBoats.lie(boat, ground)` leans it with the slope, six wooden props and rollers with grain (`_rollers`). Sail's shadow on itself: `shade_off` in the shader (the sun sees the canvas 30 cm further off).
addjson.py is OLD now: do not run it, it would write the sail block without `fast` and `rope_plain`.
Pictures: w/sc.sh NAME --shot=name,x,y,z,yaw,pitch,dist[@shade_off] (small scene w/scene.gd, PC renderer, NEED=1800); look2/run.sh a ... = the judge's views again.
## The second mender (24 Dec, 23:20): looked again at what the first did, in the small scene (w/sc.sh: 1.5 GB, 4 minutes for 13 views, out/s2) and the rig preview
All five faults were mended already; three more of the same kind found and mended (e79e3067, 033feb0f, and the test after it):
the rope from the yard to the bowsprit ended on top of the rolled-up jib (berth), now on the spar's flank at its own turn, under a tie of the jib; the yard's two sawn ends were black in the rig preview (tangent along the normal);
the props and rollers of a hauled-out boat were inside out (black strips). Rule test 111 ok. Judge's views in the whole game: look2/run.sh a (waits for 8.9 GB; it may have run by now: look2/a).
Judge's views in the whole game seen (look2/a, look2/pc, before the last commit): rope ends, beach and props good; two things were still left and are mended in 4e24c75d:
- ropes a dot wide broke up into beads at every step of a slanting line (the game's 0.77 picture is sharpened, FSR): the strip is now 2 dots wider than the rope and fades out by itself (`v_rope` in big_rig.gdshader, half width and place in dots);
- a row of teeth in the shadow on the canvas = the yard's rope lashings: they throw no shadow now. One step stays: there the second spar begins.
Both seen in the small scene with the game's sun, 0.77 FSR and 2 samples (out/s3; w/scene.gd has these settings now, more views from w/more.txt); NOT yet in the whole game: `look2/run.sh b --ways=new --only=family-40m,leudo-berth-40m,leudo-sea-cloth`.
## The third mender (25 Dec, 03:45)
Three faults of the judge's second look, in bcfa91f5 and the commit after it; judged in the whole game on 8 headings at 13:00 and 4 at 9:00 (boats/m3: look.gd + pc.sh = whole game, scene.gd + sc.sh NAME = small scene with a loaded leudo and two boats on buoys, ONLY=shot,shot picks, LOW=1 low sun).
- Scales and teeth on the canvas: (1) in the shadow pass the canvas is pushed off by as much as the slope needs (`shade_off` 0.3 m at the least, `shade_most` 2.5), (2) `light()` in big_rig.gdshader does Godot's own light by hand, but lets the shadow map count
  for nothing where the sun meets the canvas flatter than `graze.x` (about 6 degrees) and whole from `graze.y` (22 degrees); (3) reef points throw no shadow, other ropes only where the shadow picture is fine enough (some 20 m), the yard's shadow is at least a dot wide.
- Stone cargo: shaders/rough_stone.gdshader with the quay's picture, numbers in data/rough_stone.json, put on by PropKit._paint for prop stone_block (so carts and carriers have it too); each block on a deck has its own `own` (size, picture).
- Mooring lines: shaders/rope.gdshader is now a strip that turns to the eye, same rule as the rig's ropes; mesh in Mooring._rope (12 triangles instead of 40); `line.fades` in data/mooring.json. All boats' lines, gozzi too.
- rig/preview/preview.py leaves the shader's light() out.
- Second commit acec89df: lines at the bow go from the bitt round the front of the stem (`BigBoats.round_stem(boat, x)`; under the bowsprit when they lead to starboard) and no longer through the planks; stone calmer (`strong`, `bright`).
- All seen in the whole game at the end: m3/pc2 (sails, 8 headings) and m3/pc (stone, mooring lines), sheets S5, S8, S9.jpg, before/after cmp.jpg.

## From the lead, 25 Dec 06:35 UTC, for whoever checks and finishes T1 (read this first: it saves you an hour)
1. **First the white ball** (look 3, fault 1, big): `godot/shaders/big_rig.gdshader`, light(): `pow(1.0 - lh, 5.0)` -> `pow(clamp(1.0 - lh, 0.0, 1.0), 5.0)`, and `nh`, `lh` held at 1.0 at the most (`clamp(…, 0.0, 1.0)`).
   Then look3/ball2.sh and look3/disc.py (48 views) on the real checkout. Look for the same mistake in the other new shaders (big_hull, rope, rough_stone, wake) and commit it on its own.
2. The leudo's two thin stripes breaking into teeth from 80 m (small): mend it if it is simple (one mean colour once a stripe is thinner than about 1.5 dots, the broad green band stays), else leave it and say so.
3. **All rule checks at once, 5 minutes, on GitHub's machines:** `bash $S/farfull.sh /home/user/wt/boats t1c > $S/boats/t1c.out 2>&1` (in the background; ends with "ALL DONE t1c"): rule tests, stories, scripted game, picture check, clean start,
   late save in real frames. (Your branch stands on v1.37x: its words for the scripted game are b6e431e5… and 2bde04a4…; the clean start may name things that were mended later: only what is about the boats counts.)
4. **Timing old against new:** the only fair way is one machine in turns: `$S/turns.sh`, see ENV.md, or a script of your own given to `$S/far.sh` (EXTRA for files it needs). Pictures: any command with "vulkan" through `$S/pl.sh` or `$S/pc.sh` goes there by
   itself, several at once.
5. I bring the branch on to the newest version myself and run everything there again, so do not merge anything in.

## Lead, 25 Dec 08:52 UTC: the machine was restarted and your forerunner (the checker) was cut off. His work is committed (last 2a0321be: paint one look a picture, pictures taken anew); runs he had going (boats/fin/go6.sh, why5.sh --turns) are lost. Read git log and boats/fin/ first, do only what is still missing, then hand in.

## Checked and closed, 25 Dec 10:15 UTC: last commit ff037773. The 30 % at 45 m in the late save is the cloud's software card translating shaders anew (engine-facts.md; fin/why9.*, fin/stacks). Text: README-T1.md. All checks: boats/t1c.out.
