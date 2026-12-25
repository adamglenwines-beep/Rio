# Shipwright notes
11:18 rig block committed. hull.py (numbers + rig json), timber.py (tools), boats.py (shape), bmats.py (materials), view.py (pictures: `run.sh view.py raw|baked tartana,leudo side,above 8 800x520 [man]` -> ship/sheet.jpg) work.
Next: bake.py (sheet) -> pack.py -> godot/tools/bake_big_boats.gd -> godot/kit/props/bigboats/{tartana,leudo}.res; then beauty; README; half-built.
11:45 first tartana in game format committed (1024). 2048 bake of both runs in the background: ship/bake_<boat>.log ("sheet used" = done), then `run.sh pack.py`, then `XDG_DATA_HOME=...xdg-ship godot --headless --path godot -s res://tools/bake_big_boats.gd -- --from=<ship folder>`, import with the lock, commit. Then: check far versions' silhouette, README, half-built tartana. group.py = both + gozzo at 40 and 150 m.
12:55 both hulls + tartana_half are in the game (res + 2048 sheets) and committed. Running: ship/shade.sh paints the shade (ao) again after the helmsman's bench moved (shade.done = ready), then `ship/game.sh tartana leudo` (pack, bake, import) and `ship/save.sh "message"`. A bake with only some channels keeps the sheet's layout (never mix a new layout with old pictures!).
Next: look at it in Godot (ship/mini.gd through pl.sh; log ship/mini.log), far versions' silhouette, pictures, README.
14:08 handed in: colours = approved picture (4825a80f), leudo_c import mended (b51d04f7), far versions looked at in Godot (ship/g.jpg, ship/g3.jpg).
18:05 mended after the first judge: sheets packed with smaller copies (.import as the gozzo's), empty ground filled, _m full size and lossless, leudo's green paint worn at its own places, broad middle plank. ship/mini2.sh NAME = both hulls at 9 to 150 m in OpenGL (1 minute); ship/fix.sh NAME --only=... = the judge's views in the PC renderer (long queue).

23:55 (second mender) all of it looked at in the PC renderer: look2/pc = the judge's views after the mend, look2/p1..p5.jpg = before (left) and after (right). Dots gone but for the tartana's big hatch and the two poles:
those were slits in the shape; closed in boats.py (corners only, same sheet: pack.py tartana --mesh, bake_big_boats.gd --boat=tartana), commit 2dfa265f. Last look: look2/run.sh pc2 --ways=new --only=... (views of the tartana).

01:55 closed for good: hatch boards flush, battens low, poles closer, FINE cords go at 3.5 cm a dot. Seen in the real game: look2/pc2 (8 views, new mesh), look2/p9.jpg (left before, right now). Left over: a faint beading
along the two poles at 40 m. New helpers in ship/: remesh.sh (corners moved, same sheets -> npz, .res), fsr.sh NAME (small PC-renderer scene at the game's own 0.77 picture scale, old mesh beside new; 2 GB).

03:20 (third mender) straight poles on two crutches, bar from afar (boats.py polebar, pack.py classes, BAR_GONE): code in, tartana sheet being baked again in boats/poles/work (log poles/bake.log); then pack.py tartana, bake_big_boats.gd, import; copy work/* to ship/. Old game files: poles/old.
05:05 (third mender) done and committed: straight poles on two crutches, one flat bar from 15 m (BAR_GONE .010), low hatch battens, `lifted` shade in pack.py; whole tartana sheet baked anew, its working files copied to ship/ (so pack.py works from there again).
Pictures: boats/poles/s3.jpg (old and new hull side by side at 12 to 30 m, PC renderer), poles/sc.sh NAME = that scene (shots.txt = the views); poles/now3 = the last views, after the shade was painted again.
