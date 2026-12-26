# Y9 notes (rope toss from bones, behind --bonetoss)
- py.sh = python of the workshop with my checkout's sources (net/w had been deleted; rebuilt in y9/shop/w from the repo + anny in net/venv, without his walk). skel.py -> skel.npz: every bone's turn/place at 24/s (R,t) + figure's rest points V and shares W. With them the SKIN of toss.npz comes back to 0 mm; clothes are 100 to 290 mm off (draped).
- ssdr.py/fit.py/fit2.py/fit3.py: tries of the sums. Target = the points as the game draws them today (12 kept moments a second, smooth curve), looked at 24 times a second.
- Found: today's way squashes his feet/hands up to 66 mm in swift steps (places blended between far moments + smoothing); bones keep them whole, so the "error" of the skin there is today's fault.
- today at 24/s against the source: up to 157 mm off (trouser hem at .38 s), 99 % 26 mm; the hands 55 mm at the toss (12 moments a second are few).
- Only bones of the figure + K shapes (all points): 0: max 212/99% 41; 8: 89/21; 16: 56/13; 32: 31/7.6 mm.
- free bones for the clothes (n top + n trousers), clothes only: 8+8: 83/33 mm; 16+16: 60/23; 32+32: 45/17; with 16 shapes on top 55/15, 36/12, 38/10.
## Where it stands (first helper, try 1 done, all committed on wt-y9)
- tools/kit/people/bones/pack_bones.py (generic: MOVE.bin + SKEL.npz -> bones; word `table` prints the count), toss/skel_toss.py (the skeleton of the toss), godot/tools/bake_bones.gd, shaders/bones.gdshaderinc + bones_man.gdshader, toss_bones.res, TossShow.way()/bones()/row_at(), data/toss.json "bones", tests/toss_bones_test.gd, tests/qa/toss_bench.gd (--ways=old,bones --views=three,threeb,six,twelve --dusk=1), tests/qa/bones_speed.gd.
- Make it again: y9/go.sh FREE FOLDS RATE (now 32 8 26; 100 s: pack, bake, test). The workshop's python: y9/py.sh, skeleton y9/toss_skel.npz.
- Chosen: 52 bones of his + 32 for shirt + 32 for trousers + 8 folds, 246 rows close together where he is swift. Evenly spaced rows: fists 12.8 mm off at the toss; uneven: 5.2 mm at 8.00 s.
- table.txt = the count for 0/8/16 free bones and 0/4/8/16/32 folds.
- Small scene pictures: y9/b.sh NAME WxH args (here, 1 to 2 s a picture); pair.py lays old above bones.
- Not a fault of the new way: today's way squashes shoes/hands in swift turns; bones do not.
## Routine after try 1 done (Sonnet helper, 26 Dec 08:25)
farfull y9t1 all good (y9/t1.out); sheets committed (y9-rope-toss-bones.jpg, -in-game.jpg, .mp4); readme.md rewritten; speed2.log. Nothing left but the lead's merge.
