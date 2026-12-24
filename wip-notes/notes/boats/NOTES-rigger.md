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
