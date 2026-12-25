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

## Judge 1, 25 Dec 17:05: pictures, sweeps and counts in judge1/ (look4.gd views, sweep.gd hours, hitch2.gd frames while zooming past 200 m, near.gd/keep.gd where shade is off). Found: the FIRST time the shade goes off, 33 pipelines are made while drawing (3365 ms frame against 1300; old: none). Paving was never tried without discard.

## 25 Dec 17:05 to 18:00: try 2 (mending what judge 1 found)
- **The hitch, cause found**: Godot makes pipelines ahead for the PROJECT's msaa_3d (4 samples), the game sets 2 on the viewport, so all of them were made again while a picture waited, also the depth-only ones the first time the shade
  goes off (render_forward_clustered.cpp _update_global_pipeline_data_requirements_from_project, read every frame). Mend: Quality.apply sets the project setting too (session only). m2/hitch3.gd counts: in the picture 155 + 2 (+33) -> 0.
  A warm-up picture at loading (the judge's idea) was not needed: this also covers things not in view and things built later. Left: 40 background variants at the first crossing (nothing waits for them).
- Paving without discard tried (pav0, pav2: 4 views, 8 rounds): -1.6, -1.3, -0.8, +2.9 %; old against new, which do the same work there, differ by up to 1 % in the middle and 3 % in single rounds. Left as it was.
- bed_mat is only made while the order is on; comparing script puts back what the data says. Sheets redone from v2/fin3.
- GitHub started two of six runs late or not at all at 17:40 (many runs waiting).

## Routine after try 2 (Sonnet, from 18:26): farfull v2t2 -> t2.out (older copy t2-before-try2.out); pictures v2/fin4 (run.sh, m2/sheet.json); timing v2/turns4.log (turns4.json, samples 0, 6 rounds; table.py); stop count m2/hD.log
FOUND 18:50 routine: HEAD data/quality.json has smooth msaa 0 (was 2): test file quality0.json came back from a far run and was committed in cf52e1ec. NOT FIXED by me (no code/data). hD measured with 0; hE (running) with the 2 of 2c55ba29.
18:58: far.sh gave up on fin4 and turns4 ('no run in ten minutes') but they still run on GitHub: fetch with cd wt/light; python3 $S/c3/pictures.py --fetch 51829025890 --scratch $S --log $S/v2/turns4.log (fin4: 51829023352)
19:20 routine done. t2.out all passed; turns4 (table.py turns4.log), fin4 = fin3 within each run, hE confirms 0 with 2 samples. MUST FIX before publishing: godot/data/quality.json back to 2c55ba29 (git checkout 2c55ba29 -- godot/data/quality.json), then rerun nothing but a start check.
