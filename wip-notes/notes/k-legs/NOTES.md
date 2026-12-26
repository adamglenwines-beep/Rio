# k-legs notes (rope man, solid legs), 26 Dec
- tools/kit/people/legs/: garment.py (trousers = one structured grid round his real legs, cuffs, boots), drape.c/.py (settles round posed legs, moment by moment), cloth.py (painted picture), under.py (shirt over trousers), sleeve.py, pack_legs.py, build.py (all in one). Run: `k-legs/go.sh` (3-4 min under load, start in background, w.sh waits), pictures `pics.sh NAME` -> a1.jpg (legs) s1.jpg (sleeves). man.pkl/shirt.pkl = kept steps, delete man.pkl after changes of his().
- skin() of pack_bones ruins hip/leg bones (no skin there): legs' bones come from toss_skel.npz.
- 24 folds: 3.5 mm off for 99 %. Old shirt is too coarse and torn at the armpits -> replaced by an own shirt built the same way (shirt.py).

## State at hand-in
- sleeve.py is gone; shirt.py is the whole shirt (52 columns, 28 rows, armholes, sleeves, neckband). The lower end of the shirt takes part of the hip's and thigh's bones, so it goes up with a lifted knee.
- Sleeve end: ring centred on the drawn arm (mean of the movement), radius = thickness + 4.5 mm, lid of cloth reaching into the arm: nobody can look up a sleeve.
- 19,106 triangles (was 7,799 in the game's mesh), 71 bones, 246 rows, 32 folds.
- --pointtoss and toss.res stay: they show the man before (to compare while Adam judges), and the test measures hands, head and soles against them. Once he agrees both can go; the test then needs a small kept
  copy of the hand and head points.
## What it takes to give the other movements these clothes (net, haul, winch, row, tie up)
1. Each needs MOVE.bin (as made) + its skeleton (SKEL.npz, as toss/skel_toss.py writes it: every bone's turn and place at every frame). Those of net/haul/winch must be made again from their workshop scenes if gone.
2. build.py on each: 4 to 5 minutes; looks at bend moments (deep crouch of the haul, sitting at the oars: hip and knee beyond 100 degrees; the toss has 0.0 s as a seated start and is good there).
3. They are drawn from finished points today (own shaders: people/crew/haul/net): they move to bones_man.gdshader with a second surface and a second material. That also saves memory per movement (6 -> 1.7 MB for one like the toss).
4. The picture legs_c/legs_n is shared, so it costs its 8.4 MB once.
5. Rowing first: that is the man who becomes the rope man at second 0.
- Checks: farfull klegs all PASS (141/141 rule tests, 12 stories, scripted game, picture check, clean start, real frames); after it only the test itself (feet), toss.json's limit for it, toss_day's view "rower" and pictures changed; toss_bones_test again 28/28.
- Time (turns.sh, 40 men at once, processor doing the card's work, 5 pairs): v1.441 405-407 ms, now 511-514 ms a picture = 2.7 ms more a man there. Not timed on a real card.
