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
