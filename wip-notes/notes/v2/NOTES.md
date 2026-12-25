# V2 notes (Less painting where it cannot be seen). Checkout /home/user/wt/light, branch wt-light, start 2c55ba29
## Found by reading Godot 4.7.2's source (in src/)
- With the corner shade (SSAO) on, Godot's first pass (depth) also writes every dot's direction and roughness, so it runs the WHOLE material for every dot, hidden ones
  too, and then the colours are painted. With it off, the first pass paints nothing (depth only). So switching SSAO off saves far more than the shade itself.
- The order of that first pass: material.render_priority (0 first, then 1, 2 ... ; negative wraps round to last), then shader, material, and only last a rough distance.
  So the order is as good as chance: ground, sea bed and sea can be painted one under the other. render_priority on the sea (1) and the bed (2) costs nothing.
- The colour pass tests depth EQUAL and writes no depth: a `discard` costs nothing there (hidden dots are thrown away before the shader).
- SSAO fades by itself from 50 to 300 m from the camera (project defaults): beyond 300 m it does nothing at all.
- Sky: mode automatic = one of about 7 steps a frame while anything of the sky changes.
## Tools
- layer/count.c -> libdots.so: a Vulkan layer that writes, for every pass of every frame, how many dots were painted (P w h colours samples format DOTS triangles ms) to $DOTS.
## FOUND, matters to everybody: in the cloud the corner shade is NOT in any picture of the PC renderer at the game's own setting (Picture: smooth)
The drawing program here (llvmpipe) knows 1 and 4 samples but not 2 ("smooth" = 2). Godot then draws with 1, but still adds the samples up as 2 (resolve.glsl), reads nothing, and SSAO finds
no corners: pictures with and without it are the same bit for bit. With 4 or 0 samples it works (t/ao.gd, t/ao2.gd, t/ao.jpg). A GTX 1050 Ti knows 2, so there it works: his game has corner
shade that no cloud picture at "smooth" ever showed. In tests/qa/less_painting.gd the pictures are drawn with 4 samples (--samples=4), everything else as in his game.
The first runs (count, zoom, 25 Dec 11:05) were with 2: their dots are right (their "noshade" pictures say nothing).
## State 25 Dec 13:30: built and committed on wt-light in 5+1 commits (tools; (a) corner shade; (c1) order; (c2) sky; the QA script). (b) without discard: tried (ways solid, solidsea in turns.log and
turns0.log, 6 rounds): no gain in any part, the ground's shadow dots drop by 90 % but not the time; left out. Hidden sea bed / ground wholly under water (ways bed, under in count.log): 3 of 2036
thousand dots: nothing to win. Order: in turns0 (1 sample) the COLOUR pass got dearer (+144 low, +166 at 200 m, though its dots are the same), with 4 samples not: suspected the cloud's shader
store (engine-facts: "One more material ..."); turnsfin.log reads the painting threads' own time to settle it (column painters).

## 25 Dec 14:40: settled
- beside run (published version against this one): only waves, foam and leaves in the wind differ; houses, ground, rocks, sky 0 levels. So the sky shader's new source of the sun is right.
- clock.log (4 rounds, mean over 24 pictures): the sky's light 113 -> 25 ms a picture. The earlier "clock" rows (last picture only) are worthless.
- others.log (8 rounds): the suspicion "shader store" for the dearer colour pass is WRONG: painters 3060->2822, others 1068->925, but picture 1130->1190 (z200); low 1605->1706. Unexplained.
- At exactly 200 m the shade is still worked out (a last trace, by the roofs' distance); off from 202 m.

## 14:40 routine helper (Sonnet): started t1.out (farfull v2t1), fin (final.json), turnsfin2

## LEAD, 25 Dec 14:48
The painting order is now OFF ("on": false under "order" in data/less_painting.json, committed on wt-light): it was slower in the cloud without smoothing and no gain is proven. The chunk is judged with it off: (a) the corner shade and (c, sky). Whoever measures or compares: take the commit after this one. README-V2.md is corrected.
## 14:47 routine: HEAD b76cf5f8 (order off) is what is judged; started t2 (farfull v2t2), fin2, base newgame; turnsfin2 (sent 14:40:22) and beside as they are

## 15:25 routine: the test script's way order0 reverts by forcing the new order ON (less_painting.gd _way), so after it, and after 'old', 'new' = order on even with the data off.
Shipped state = way order0. turnsfin2: read the order0 rows as 'new'. Pictures: ship.json (ways old,order0) -> v2/ship. Stopped my local fin (GitHub refused it); fin2 still away.
## 16:02 routine: sheets from fin2 (z40 row from ship40, shipped state); ship run stopped (GitHub refused, not needed)
## 16:02 routine done: sheets committed, readme.md written
