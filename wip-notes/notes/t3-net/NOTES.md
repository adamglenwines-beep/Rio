# T3-net notes. ROUTINE HELPER (25 Dec, 18:00 UTC on): read first
- Done: farfull t1.out all green; scripted game old/new same words; fishing_day old/new same; tar_net_day runs; crew.res old clips unchanged; CPU timing (tcpu.out); sheet docs/progress/plots-checks-cliffs/t3-tartana-net.jpg (sheetfinal.py); readme.md.
- Fault found: after a load in the middle of a cast, helmsman and children missing until the net is in (kids.out; sailing_boat.gd _crew returns before building them when _works, and the children are built with the helmsman).
- Waiting: tvk.out (vulkan timing, fixed camera direction; tvk_boatframe.out is the first, unfair one), films f_close/f_men (fg2.sh), f_150, then T3-tartana-net.mp4 and commit.

# T3-net notes. FOURTH HELPER (25 Dec, 17:40 to 18:25 UTC): READY FOR THE ROUTINE HELPER (CHECKS.md). Read this part first.
- Done: fish in the bag, falling on the deck, jumping, going into the crates (scripts/tar_catch.gd, shaders/tar_fish.gdshader; data/tar_net.json "fish", "sort"); water off the net and rings ("wet"; H2's net_drops.gdshader and
  NetShow.ring_at/tick); as many fish and tuna as the live catch of that boat (field_harbour.gd _show_catch -> SailingBoat.catch); no full crate before the net is in (TarNet.in_crates, sorted, now); crates 7 and 9 of a full
  boat stand on others before the mast, not where the men haul (_show_cargo, "fish.crates").
- The net again (go.sh): no knot faster than 3.7 m/s (net.c FAST), a round belly (net.c OPENS, ROUND), let() begins at HAUL-5. The barrel stands 28 cm from the nearest foot: not in the way. Sitting down at the tiller looks right (out/s1.jpg).
- g3 (whole game, before the tuna followed the catch and corks became smaller): walk, haul, fish, crates all seen: out/g3a.jpg, out/g3b.jpg. fg.sh NAME args = that run (6 min on GitHub).
- A house with fewer than two families for a tartana: only when a house has fewer families than its level; the boat sails with two men all the same, as before T2. Not looked for in the save.
- Not done: timing, films, sheets, whole-day check and scripted game after these changes. Rope in the hands ends at the rail while the poles run.
- Rule test aborted on closing while TarNet.room still held a function of the test: cleared at its end.

# T3-net notes. THIRD HELPER (25 Dec, 17:28 to 17:55 UTC): read this part first, then the second helper's, then the first's.
## Done by the third
- **The men walk** (to-do 2 of the second helper). tools/kit/props/big_boats/crew/ways.py: four takes with real steps: tiller_net 4.63 s, net_tiller 5.04, rope_net and net_rope 2.88. ways_look.py [dressed] = rows of pictures ($S/boats/out/crew_ways.jpg).
  To make them again: from that folder `$S/boats/run.sh dress.py WAY tartana` for each of the four (2 to 6 min each, side by side; logs t3-net/dress_*.log), `$S/boats/run.sh moments.py` (all of the crew's file: crew.bin), then
  `godot --headless --path godot -s res://tools/bake_big_crew.gd -- --from=$S/boats/out/crew.bin`. The clips are in crew.res at boats.tartana.ways (each in the frame of the tiller's or the rope's station; begins and ends on the poses there).
- scripts/tar_net.gd: busy() = the net is in work (the boat waits for it), away() = the men are not at tiller and ropes (longer: they walk back while the boat already sails home, data when.home 4.8 s); man() names the walking clips; hauled = how the net lies.
  data when.first 3.55 = the walk there, when.ways = the lengths (rule test compares them with crew.res), when.up = the man on the hatch gets up 5 s before arrival (net.soon, set in field_harbour.gd _tar_works).
- scripts/sailing_boat.gd fish(): within look.near (140 m) the REAL net lies on the deck between two casts (no jump from painted to real); farther off the painted one. The tiller stands straight while nobody holds it (_helm).
- scripts/tar_show.gd: _man(), leave() (he goes out of the pose he had at tiller or ropes), rest().
- g2 (whole game, corks brighter): the curve is whole and good from close by; from 40 m it was still faint, so cork_size[1] went from 1.7 to 2.3 dots (not yet seen); at 150 m nobody sees it, which is right.
- Seen on the plain sea only (out/w.jpg: rows of the way there and back): the steps look right. NOT yet run in the whole game since this change: first thing to do: tar_net_day.gd headless (CHECKS.md 4; the start is now 2.5 s later: 3.55 instead of 1 s), then pictures (below).
- Look at / mend: (a) a barrel stands on the stern deck just before the tiller (part of the hull or of the load?): does the man from the tiller walk through it? His way: STEPS in ways.py, x -.33 y 3.74 (= z -3.74), then x -.24 z -3.30, x .08 z -2.88. Move the steps or take the barrel away.
  (b) moments.log: net_tiller closes by 43.7 cm at one point of the clothes as he sits down (shirt or trousers caught in the last frames; blended over 9 frames): look from close by at 62.5 to 63.6 s, `RES=960x540 ./b.sh NAME men 4 62 63.6` with a view on the stern (add one to the bench's list).
  (c) standing feet are up to 1.3 cm off while walking (more moments: int(F/3.4) in moments.py ways()). crew.res grew from 9.9 to 14.2 MB. check.py does not know the ways yet.
- Rule test: 72 checks, 0 failed.
## Still to do: points 3 to 8 of the second helper's list below (fish on the deck next: H2's NetShow.parts.fish / shaders/net_fish.gdshader; the deck behind the hatch, x -.3 to .3, z -1.9 to -2.4, is free; the men stand at x .87, z -2.05 and -1.05; the net's heap x .08 to 1.18, z -2.47 to -.61).
Also: rule tests of new lines (tar_net_test.gd) done; look at the walk in the whole game (tests/qa/tar_net.gd --at=-5,-3.5,-2,58.5,60,62) and that the boat's first seconds without a helmsman look right.

# T3-net notes. SECOND HELPER (25 Dec, evening): read this part first; the older part below still explains the net itself.
## In the game now (commits after 04131de8)
- scripts/tar_net.gd place(): the boat turns side-on (port to the wind, to within 15 degrees), drifts at most 4 m, comes back by degrees; behind() = it waits for its net when the game is made faster. _come(): asked once on arrival: time (plan) and room.
  After a load in the middle of it, it goes on from where it would be (worked out from the seconds since it arrived; nothing is saved).
- field_harbour.gd: _tar_net, _tar_works, tar_room (deep water, rocks, piers, breakwalls, other boats and their grounds within 17 m), called in _sail_boats. sailing_boat.gd: net, fish(), ride(), families(), children (seats in data/tar_net.json "children").
  shaders/tar_net.gdshader: `water` = how the sea lies round the boat (TarShow.ride, called from mooring.gd ride).
- fishing_day.gd: _crews is a list for each house, one for each family that sails (gozzo: one; tartana: two); crew("hid/f") = family f's own. With --notarnet as before.
- The late save has 3 fishing tartane (two of 83.1,-59.9, one of 87.6,-58.0). They lie 68.8, 56.5 and 46.3 s at their grounds; the third has no net: too short AND no room (rocks). Start with --start=74.
## Checks (tests/qa)
- tar_net_day.gd: a morning without a window (2 min): begins, ends, drift, jumps. [--midway=95:fast] [--from=100] (= loaded in the middle). fishing_day.gd: widened to tartane (run through far.sh). tar_net_places.gd: seconds, depth, room.
- tar_net.gd: pictures in the whole game at seconds of the net's own clock: $S/t3-net/g1.out has the run.

## Numbers (late save, 25 Dec)
Two nets that morning: begin at 76.5 and 78.2 s of the day, in at 143.5 and 133.8; 14 to 15 degrees from side-on; drift 4.0 and 3.9 m; 2 men and 2 children; nothing above 1.55 m/s (its own sailing). Made faster (fast) in the middle: it waits 14 to 16 real seconds
for its net, then catches up. fishing_day.gd old and new: 0 faults in 4104 looks both, the same catch and the same landings word for word (fday.log, fday0.log). Rule test 58 checks, 0 failed.
"swings round at once" (up to 172 degrees in one look, at 44, 50.7, 140, 169, 185 s: leaving and reaching the berth) is there with --notarnet too: a fault of T2 or older, not of this chunk. Tell the lead.
(g2's first run was stopped by g.sh: silent for 300 s; the script now speaks; started again at the hand-over, look in g2.out. The brighter corks were only seen on the bench so far: out/d1.)
## Still to do, in this order (first picture round in the whole game: out/g1/sheet.jpg; second, after the corks were made brighter and drawn nearer to the eye: out/g2)
1. Look at out/g2: is the curve of corks whole now on the waves, and seen from 40 m and 150 m? In g1 it was broken by the waves and could not be seen from 40 m. If still weak: data look.cork, cork_size[1] (least half width in dots), a light head rope.
2. The men swap places at once (tiller/rope <-> rail). Wanted: ONE new clip "walk" on the spot, going round (moves.py, dress.py, moments.py, check.py, bake), and TarShow moves the man along a path at the walk's own speed during when.first (raise it to ~3 s; the third
   boat has no net anyway, the second has 56.5 s and needs 52.6 + first + spare: at most 3.9 s for both) and after the end; children keep their seats.
3. Fish on the deck from 55.9 s: H2's (net_show.gd ready(): parts.fish, shader net_fish.gdshader, "full" 0..1), as many as the live catch says, none when empty, now and then a tuna, jumping; they go when the crates have them. The crates (_show_catch) fill evenly while it fishes, so they already
   stand full of fish at 8 s: hold the last ones back until the haul (drawing only: boats_catch must not change).
4. Water running off the net in the haul (net_drops.gdshader), rings where it comes up (NetShow._ring).
5. Fastest knot 5.2 m/s at 32 s (tarsim.py let(): begin earlier than HAUL-2.6); curve more U than V (net.c open_).
6. A tartana whose house has fewer than two crewing families still sails with two men, two children (Trades fleet leudo_sail says how many are crewed): nobody has looked whether that can happen on the late save.
7. Getting aboard: they appear as the boat casts off, as T2 has it; the gozzo's crew steps in by foot_ways.gd (P1). On a buoy berth nobody walks.
8. Timing (CHECKS.md 6), films, night look (tartane fish by day only), sheets, README.

# T3-net notes (the tartana's net). Read this first, then the brief. Checkout /home/user/wt/sails, branch wt-sails.
## Where it stands (25 Dec, first helper, handed over at ~220,000 tokens)
DONE and committed: the net worked out thread by thread, its file, the rules' clock, the drawing, a bench on a plain sea, a rule test (37 checks), the switch's entry in data/stone_run.json ("tarnet", --notarnet).
NOT DONE: nothing is in the game yet (no script of the game calls TarNet or TarShow). List below.
### How it works
One clock T (TarNet.at, seconds of the movement as made; END of all 58.9 s; the clock is in tar_net.res meta "net".clock). Everything is a function of it: pause, load, faster and slower need nothing more.
0 the men at the port rail pay the net out, bag first (clip "net" backwards x1.7) / 13.8 each hauls a thin rope and his pole runs out along the rail, one over the bow, one over the stern, spreading the wings /
20.6 quiet, lines tight (the only part that may be shortened or drawn out, TarNet.plan) / 26.1 poles in, they bring the wings' ends / 33.4 haul, half a round apart / 55.9 the bag falls on the heap / 58.9 end.
Men: clips of crew.res that were there already (net_rest, to_net, net, from_net); TarNet.man(k,t). The net inside the rail runs on the line of their hands (0.36 m a pull, the same sum in tarsim.py out() and in the clip).
- tools/kit/props/big_boats/net: net.c (cloth), tarsim.py (what happens when; prints the numbers, draws tarnet.jpg), pack.py, go.sh WORKSHOP PYTHON = all of it again, 10 s:
  `bash go.sh $S/t3-net $S/boats/run.sh`  (S=/tmp/claude-0/s/327723596098/scratchpad). If poles or times change: tarsim.py slid()/pole() and tar_net.gd slid()/pole() are the same sums, change both.
- godot: tools/bake_tar_net.gd, kit/props/bigboats/tar_net.res (2.4 MB), scripts/tar_net.gd (rules), scripts/tar_show.gd (drawing), shaders/tar_net.gdshader, data/tar_net.json, tests/tar_net_test.gd, tests/qa/tar_net_bench.gd.
- Pictures: `./b.sh NAME close,above,men,deck,40m,150m FPS FROM TO` (here, 10 to 30 s a run!), RES=960x540 for bigger. Seen so far: a.jpg (8 moments x 3 views), c.jpg (close).
### Numbers so far
Outside the rail the net is stretched by at most 2%; wings' ends to pole ends exactly 2.9 m (lines tight) in the quiet part; ends 0.25 and 0.33 m from the men's rail when they begin to haul; fastest knot 5.2 m/s in 8 of 707
moments (wings' ends, at 32 s, as they come back to the men; wanted < 4: begin earlier than HAUL-2.6 in let(), or shorten line() sooner); farthest cork 7.4 m to port, deepest 4.4 m.
## To do, in this order
1. **Into the game.** field_harbour.gd ~2540 (after crew.net.place for the gozzo): for a boat with meta big_boat "tartana" that fishes (`fishing_day().fishing(b)` gives now/since/until/clock): keep a TarNet on the boat's
   SailingBoat; call net.go(until - clock, real, room) EVERY frame, also when SailingBoat rests()/waits() (out of the picture), and show(at) only when seen. real = 0 on pause (_sea_real); at faster game speeds seconds left are game seconds /
   _sea_fast: hand in left / fast, so there it is mostly left out by plan(). Needs 52.6 s at least, 62 with the full quiet part. Count how many seconds tartane really fish in the late save first (NetThrow.fish 70 +-).
2. **Lie side-on:** wind on the PORT beam (sail to starboard, sheet eased; the net is on the port side). Wind.way(). Turn at boat.aim degrees a second after arrival, before at = 0; at the end it turns home as now. See NetShow.place() (net_show.gd 417)
   for how the gozzo does that without a jump, and net_room (field_harbour.gd ~2440) for room; clear 9 m to PORT (net) and drift 0.16 m/s to STARBOARD (most 4 m), come back to the course on the way home (gozzo: catch_up).
   Sailing.stand() at the fishing ground: is the sail up, on which side? In the bench: sail (1,-1,.8,.1), trim (1,.7,1,0) looks right.
3. **The men:** T2's helmsman and rope man ARE these two. Hide both while TarNet is busy, show TarShow's men with the same clothes (SailingBoat._clothes(_who), _who+1). Between the stations there is no walking clip: either two new takes in
   tools/kit/props/big_boats/crew/moves.py ("walk" rope -> net 1.1 m, tiller -> net 2.2 m; dress.py 5 to 15 min each; played backwards for the way back; README there) or, at first, a plain swap. A judge will see a swap close by. data/tar_net.json when.first is the time kept for it (raise it).
4. Hull `moves` z = w = 1 while the net works (nets and poles painted on the deck go away); SailingBoat._show keeps y,z,w. At at = 0 and at the end the net's heap and the painted one should look alike (the painted one lies at z -2.55, the heap at x .62 z -1.55).
5. **Fish** on the deck from 55.9 s: as many as the live catch says, none when it is empty; now and then a tuna; they jump; they may be H2's (net.res fish). Crates: _show_catch (field_harbour.gd ~2608) fills them already, by the hour: let the last ones wait for the haul only if that is drawing.
   Water running off the net in the haul (H2: net_drops.gdshader), rings where the net comes up (NetShow._ring / feed).
6. **Two families aboard:** gozzo: GozzoNew.board and FishingDay._crews (house -> clothes, hours; who_walks()). A tartana has no "crew" meta, so nobody of its houses is kept off the shore. Crew of 2 families a tartana: trades.json fleet.crew.tartana,
   boat_kinds_shown, fleet.leudo_sail in trades.gd ~64, 498, 572. Children: the gozzo's sitting child (GozzoNew.parts.child, material as in GozzoNew.board; net_child.gdshader turns his head) on the hatch's fore end (hatch centre 0,.816,-1.05, 1.1 x 1.2) and by the tiller. Getting aboard: foot_ways.gd (P1).
7. Switch: main.gd ~2636 (["gozzo","net"]) must redraw for "tarnet"; the start word is there through stone_run.json.
8. Counting: widen tests/qa/fishing_day.gd (nobody in two places, same fish, who carries = who was aboard); scripted game's words must stay the same.
9. Films, then CHECKS.md for the routine helper.
## What I saw and would mend in the look
- the thin rope in the men's hands while the poles run could go on to the pole's ring (now it ends at the rail); the pole moves about 2.6 m for each metre of rope (an outhaul with blocks).
- the net under water is drawn on a plain sea at y = 0.05; on the game's waves use Sea.height like NetShow.ride(), else it dips in and out. Sea colour in the shader (`sea`) is a guess.
- corks: seven-sided balls; close by they could be flat discs. The bench's fore view: V-shaped rather than U-shaped curve in the quiet part (net.c open_ makes the middle open faster).
- the heap lies where the men stand (x .62): look at their feet from the deck view.

# Routine finished 25 Dec 19:35: sheet and film committed; readme.md written. CHECKS.md point 10: tests/qa/tar_net.gd's --film= clashes with the game's own --film flag (tests/play/flags.gd:1942); films were made with a copy using --tfilm= (t3-net/tar_film.gd).
