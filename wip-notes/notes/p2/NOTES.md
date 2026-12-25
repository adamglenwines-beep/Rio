# P2: they pull the gozzo up the beach (branch wt-haul, checkout /home/user/wt/haul, from fc83d453)
The first helper spent its conversation on reading (26 Dec); it measured, made the plan below and wrote the rules (scripts/beach_haul.gd, data/beach_haul.json, tests/beach_haul_test.gd). **No movement and no drawing yet.** S = the scratchpad.
Do not read again: what follows is what the reading gave. grep for the named function when you change it.

## How it is now (measured on the late save: p2/places.gd, `p2/h.sh $S/p2/places.gd late`, 100 s)
- A boat with place "beach" or "ramp" has meta "ramp" = {at, dir (out to sea), yaw, rest, launch, deck, slope_deg, keel}. FishTrips.day gives it `slide` = 15 s (gozzo.json trip.slide) down and 15 s up, with nobody aboard:
  BoatRoutes.ramp(phase,S) -> u (0 at rest, 1 afloat), PlotField._pose_ramp_boat(boat,u) (scripts/field/field_harbour.gd ~1250) glides it. The middle of the boat goes from launch (6 to 11 m out) to rest (0) on a beach, 10 -> 3 on a ramp.
- **It lies with its bow to the SEA** (yaw = atan2(dir)); coming home it swings round in the last 9 m (BoatRoutes.at, `first` = 0) and goes up stern first. That swing is what carries the hull over the rock at 6.2 s of Adam's clip.
- Late save: 2 boats on a beach that sail (both Calpe side, town 0): `fish:91.7,-44.6:0` at (61.25,-109.93) dir (.998,.059), trip 17.7 to 178.7 s, rocks from 10 m out / 11 m aside; `fish:87.6,-58.0:0` at (57.70,-89.44) dir (.989,.150),
  trip 2.4 to 163.1 s, no rocks near. 1 idle one at (516.5,148.4) that never sails. No ramp in the late save: `_ramp()` in tests/qa/fishing_day.gd (--qaramp) builds one with f.place_service("slipway", sp, true).
- Ground under them, 1 m steps from d=-6 (inland) to 15 (sea): steep one 1.73 1.64 1.54 1.42 1.29 1.12 .91(d=0) .69 .46 .14 -.25(4) -.46 -.67 -.87 -1.07 ...; gentle one 1.62 1.5 1.39 1.29 1.19 1.08 .95(0) .82 .68 .54 .39 .08(5) -.15 -.28 -.4 -.51 -.62 ...
  Waterline 3.4 and 5.3 m out. All beach places of the late save: slope .12 to .28 nearly always (.46 at most), launch 3 to 11 m.
- Ramp: 1.75 m half width, slope .3 (16.7 degrees), top 1.2 m over the sea, 7 m long; waterline 4 m from the top.
- The boat (its own space in the workshop, z up, bow at -Y; in the game bow = +Z, right (+X) stays): 6.6 m long, half width 1.06; keel flat at -.36 from y -1.8 to 1.8, stem down to -.44; rail .50 high in the middle, .57 at y -2, .73 at -2.6 (half .62),
  .91 at -3.0 (half .46), stem head 1.4 at -3.4; floor -.17; seats at y -1.45, .07, 1.65 (.32/.41/.33 high). Man 1.75 m, child = 'boy' at .76. With the net the child sits at x -.3 (shop.BOY), crate and fish at +x .27, y .94 to 1.56.
- The walkers' first step: FootWays.step_out(), beach = the middle of the boat, half its width + .45 to the side of the store house. They are drawn from `home` on in the same clothes (FishingDay.who_walks "crew", live_view.gd _of_the_boat).
- Boats out of the water: Sea.set_float_dry (dry_boat). Leaves: `first` meta on a boat = metres it backs off straight before it turns (BoatRoutes.at) - exactly what the morning needs.

## The plan (picks of mine; better ideas welcome)
1. **Bow to the land.** Home bow first, no swing at the end: that alone cures the hull over the rock. In the morning they push it off stern first and it backs off (meta "first" = ~7 m), then turns. So yaw at rest = atan2(-dir), pitch bow UP. boat_ways.gd reads home_yaw / "first" by itself
   (look at lines 157 to 190); check the swing's hull against SeaRocks.standing() ({p, s = width, top}) and other boats. Idle gozzi on a beach lie the same way round.
2. **A heave is a fixed length** (data/beach_haul.json heave.metres), so that feet planted in the baked movement stay planted: the place where the bow touches is chosen = rest + N heaves (BeachHaul.plan). 7 heaves on the steep beach, 9 on the gentle, 5 on a ramp.
   Seconds: BeachHaul.seconds; give it to FishTrips.day/night instead of the fixed `slide` (they take `slides: bool` now), so that it is still home at the second its fish lands and only comes in a little sooner.
3. **Pose of the boat = the real ground under it** (BeachHaul.pose from a row of heights): no plane, no floating over dips. y, pitch, dry.
4. **The movement: made in a frame that stands upright** (z = up, ground = a slope of 10 degrees for the beach, 16.7 for the ramp; origin = the ground point under the boat's middle when the heave begins), feet still in that frame, hands on the boat which moves in it by s(t).
   In the game the people hang on a node of their own (NOT a child of the boat, which rides the swell), put at the place of that heave, turned only about the upright. What the real ground and the real tilt of the boat differ from the baked ones goes into the vertex
   shader as two shifts: at the feet dy = a + b*z (ground there less baked ground), at the hands (dz, dy) (real hold less baked hold); each point gets the mix by its height over the baked ground (feet below .1 m, hands from .9 m). A few cm, so no second bake for other slopes.
5. Clips (fig.Fig for both, Poser kind 'man' / 'boy'; the boy is posed in his own size, then times .76):
   - HOME, before the bow touches, in the boat's frame while it glides its last 3 s with the oars laid in: the man stands, goes forward over the front seat; the child follows him. Touch = 0. Man over the bow's side on to the ground (water at most .3 m there), before the bow by 2.0, facing the
     boat (seaward), hands on the rail at both sides of the stem (y -3.0, z .9). Child over the other side, stands beside the bow quarter facing inland, hands on the rail (y about -2.2), pushing forward: **at the stern the water would be .9 to 1.2 m deep** (steep beach, first heaves).
     As soon as the stern stands in less than .35 m (BeachHaul.plan gives `astern` = the heave from which on) he walks back along the side during one or two heaves of the man's alone, and pushes at the stern with straight arms, as Adam was told.
   - HEAVE loop ~1.45 s: grip and lean back over straight arms, knees bent, boat goes s(t) (ease in fast, out slow) for ~.75 s, stop; head up, two short steps back; repeat. Child the same time, .06 s late.
   - END ~2.4 s, two versions (left, right: step_out's side): both let go, go to the middle of the boat, he reaches in and lifts the basket of fish; last pose = where the walker starts.
   - MORNING: man at the bow facing the sea, leaning into it, hands on the rail either side of the stem, child beside him at the bow quarter; loop with the boat going the other way; then the child climbs in over the bow, he gives the last shove and climbs in, to their seats (sitting pose of the
     rowing: net/sit.npy, crew.pkl), oars out (net part 4 exists already).
   - RAMP: rope tied to the bow ring, he takes its end up the ramp to the winch (rope paid out behind him), cranks: loop with the boat going evenly with the crank; child beside the boat, a hand on the rail, walking with it. Winch: two posts, drum, two cranks, on the landing at the top, ~1.3 m
     to the side (the side step_out does NOT use) and ~1.6 m inland, because the bow at rest reaches the ramp's top (rest: middle 3 m down). Morning: lets the rope out, hand on the crank as a brake.
6. Rollers: 4 logs lie across the boat's track all the time (also while it is out). Under the keel each goes half as far as the boat (as real ones do), so where they are is a sum of where the boat is: BeachHaul.rollers. The hindmost come free behind the stern. None on a ramp (it has skids).
7. Faster speeds: up to about twice the speed the loop just runs faster; beyond (`simple`), one pose (leaning back) that goes along with the boat, the boat in one smooth pull. Paused: stands still (real = 0). Farther than `seen` m: the same one pose.
8. Switch "beach_haul" in data/stone_run.json ("Pull the boats up", --nohaul = the glide of v1.405), main.gd ~2636 redraws the boats on a switch; GozzoNew.sail gets state "slide" only without FishingDay: with `own` it is "moored" while on land, that is where the crew vanishes (_sail_boats, `own` in the ramp part).

## Workshop
- `p2/run.sh script.py args` = the net's Python with tools/kit/props/gozzo_new/haul/ (new, empty) first on the path. Quick films without the game: net/film.py (Scene, tris, mp4, sheet), net/quick.py is a pattern of 25 lines; bare figure fig.Bare(poser), the boy: Bare reads man_low.pkl, needs boy_low.pkl.
- fig.py: body(hip, yaw, lean, side, tilt, sside, tw, look), foot(side, state, floor, knee), hand(side, place, along, open), Hand (keys in the 'w'orld or 'c'hest), curve, ramp, Foot (steps). A foot flat on a slope is missing: turn M in foot() by the ground's tilt.
- Order as the net: poses -> look at rows -> dress (cloth, 10 min for 850 moments; once=True) + sleeves.mend -> moments (textures) -> bake in the game (tools/bake_net.gd _man/_texture, shaders/net_man.gdshader + moments.gdshaderinc) . Loops: dress OUT, LOOP, LOOP, END in one go, keep the
  second loop and blend its last .3 s into its first pose.
- Films without the town: net/bench.sh + tests/qa/net_bench.gd (sea only: needs a sloping ground added). In the town: HERE=1 or far.sh as in ENV.md.
- p2/h.sh script.gd slot args = headless run of a save here (100 s start: use `timeout 260` and the tool's own timeout 265000).

## State at the handover (26 Dec, first helper)
- DONE: the rules, tested on the two real beaches of the late save and a ramp (tests/beach_haul_test.gd, 11,727 checks, 0 failed): steep 7 heaves / 15.2 s, gentle 10 heaves / 19.5 s, ramp 4 heaves / 15.4 s home and 12.2 s in the morning. The gentle one is over the plan's "10 to 15 seconds":
  either metres 1.0 a heave (then 9) or beach 1.3 s; decide once the movement is seen. Whoever changes heave.metres / pull after the movement is made must make it again (cast must read data/beach_haul.json and use the sum of BeachHaul.gone).
- On the steep beach the child stays at the bow all the way (only at rest is the water behind the stern below his knee); on the gentle one he goes astern from heave 6 of 10.
- A log never comes free on hauls this short (it would after 8 m): they lie under the keel at the end, half as far apart. Adam's plan text says "beside the boat afterwards (Claude's pick)": a change of pick, to be named in the hand-over.
- LEFT, in this order: 1. movement (workshop, rows, checks in numbers), 2. clothes, 3. bake + drawing script (scripts/beach_haul_show.gd), 4. boat bow first + BeachHaul.pose + BeachHaul.seconds in _pose_ramp_boat / FishTrips / _sail_boats, `first` for the morning, switch "beach_haul", 5. winch, rope and logs, 6. counts over a day
  (tests/qa/fishing_day.gd, dry_feet.gd, one of its own with hulls against SeaRocks.standing()), step_out() on the beach keeps off the end of the own boat (example on Giannutri (604.8, 142.3)), 7. films, CHECKS.md, hand in.
- Not looked at yet: films of how it is now (Adam's clip shows it: docs/mockups/boat-to-shore/2-now-glides-up-the-beach.jpg); whether the child really is among those who walk off at `home`; speeds of fast and fastest beside the normal one (net/NOTES: 14 s and 7 s of fishing where normal has 70, so 5 and 10 times).
- NAMES: scripts/haul.gd (class Haul), data/haul.json and tests/haul_test.gd are the CARTERS and porters of the game, nothing to do with this chunk: leave them. Mine are all beach_haul (class BeachHaul). Commit 4ef080c7 overwrote the three by mistake; the next commit puts them back unchanged.


# SECOND HELPER (26 Dec): THE MOVEMENT IS MADE. This part counts over what stands above where they differ.
## What is there (all in tools/kit/props/gozzo_new/haul/)
- **moves.py**: every movement, as plain curves (class Act; `settle` moves the hips by itself where a leg or arm would be too short). home(kind, side), morn(kind, side), astern(), leaves(kind, side). kind 'man' / 'boy'; side = +1 / -1: over
  which side of the boat (+x / -x; the bow at -Y) they walk off with the fish. Reads the seconds and the heave from data/beach_haul.json: change those numbers and the movement must be made again (dress, pack, bake).
- **see.py** `bash run.sh $H/see.py home|homeL|morn|mornL|astern|leaves from to fps cols scale cam,cam` -> p2/out/NAME.jpg + .mp4 (bare figures, no game). Rows of the first try: out/climb.jpg, out/home.jpg, out/morn.jpg, out/astern.jpg, out/leaves.jpg.
  Prints what is out of reach: hands at most 3 cm, legs of a planted foot under 2 cm; one swinging foot of the child 10 cm (3.33 s) and 20 cm (5.83 s, his first step away): a shorter step, not seen.
- **near.py**: how near the two come (home: .49 m between the hips at -1.7 s, he steps over the front seat, the child behind him).
- **dress_all.py man|boy** (clothes, ~20 min each; ONLY=name,name for some), **pack.py** (cuts into clips, closes the joins, prints them), **godot/tools/bake_haul.gd** -> godot/kit/props/gozzo/haul.res. `after_dress.sh` does all of it in a row; logs dress_man.log, dress_boy.log,
  dress_boy2.log, pack.log, bake.log ("done" at the end). LOOK AT THESE FIRST; if they stopped, start the two dress runs and after_dress.sh again (setsid nohup).
## What they do (picks)
- He pulls by a **short rope from the iron ring on the stem** (boat space (0,-3.40,.56)), not with his hands on the rail: the rail at the stem is 1.33 m high there; with a rope he leans back over straight arms, reads from far, and any slope fits without moving the hands.
  The same clip serves the RAMP (plan: "let them pull it up the ramp by the rope" if the winch is not good), so do beach and ramp with it FIRST, the winch only afterwards.
- HOME (0 = the bow touches): man from -3.0 s: swings round on his seat, stands, over the front seat, sits astride the rail on the +x side, down (~.7 s), round the bow, takes the rope at 1.9 to 2.2 s, backs up. Child from -3.4 s: over two seats, out over -x (1.7 s), hands on the rail at the
  bow quarter (y -1.9). Both hold at times.over = 2.6. So oars must be laid in (net part 4 backwards, 2.5 s) BEFORE -3.0 s: 5.5 s of gliding in before the touch, slow.
- LOOP 1.45 s: he two steps back uphill, the child two steps along. Child astern: clip `astern` (2 heaves long) from heave k to k+2, then `loop` again drawn 3.8 m further back along the slope (rail and height are alike there), and at the end `leavesR/L` instead of `endR/L`.
  BeachHaul.plan().astern must say when: child.behind should be ~2.5 (he stands beside the stern quarter now, not behind it), and it needs at least 3 heaves left. Not changed yet.
- END 3.1 s (times.end, was 2.4): he goes to the middle of the boat (y -.35, x +-1.40), bends in, lifts; the child stands at y -1.25 (R) or +.55 (L) (leaves: +.95 / +.55). The fish or basket itself is not drawn: the walker of the game appears with it.
- MORNING: hold 2.9 s (from the middle of that side to the bow quarters, both sides of the bow, one of them runs round the bow), `push` loop to the sea, then `out`: the child turns and climbs in first, he 1 s later; both sit 5.9 s after the last heave; from 2.3 s after it both are
  over the rail: the boat may drift off astern from then (times.aboard = 2.4), oars out and rowing only at 5.9 s.
- Seconds now: steep beach (7 heaves) 15.9 s from the touch; gentle (10) 20.2 s. Pick to make: play the loop up to 15% quicker where there are more than 8 heaves.
## The clips in haul.res (meta "haul": man, boy, slope, ring, made_for; each: mesh, places, turns, points, clips{row,count,seconds,where,low,hands})
- Game space (bow +Z, y up, x as in the boat). Origin of a clip = the boat's middle on the ground when the clip begins, 0 high = the slope (10 degrees) under it. in / astern begin elsewhere: `in` = boat level and afloat at the touch, waterline .653 m over that origin (moves.ground(0) = -.653).
- Moments 12 a second, evenly spaced: rows = row + t*(count-1)/seconds; use NetShow.moment's curve sum with even spacing (Catmull). A copy of net_man.gdshader with `places/turns/points` of each figure will do; the child's pictures: kit/props/gozzo/child_c.webp? his points come from
  people/boy_low.pkl, so check that uv and picture agree (crew.pkl's boy is the same model); the man's are kit/people/man_c/_n.webp.
- `loop`/`push`: after one round everything is .9 m further (step (0, .156, .886) in game space): move the node, not the points.
## LEFT, in this order
1. haul.res there and good (pack.log: joins before closing should be under ~.05 m). Commit it (size!).
2. scripts/beach_haul_show.gd: class like NetShow with two MeshInstance3D (man, child) on a node of their own beside the boat (not its child), placed at the clip's place, turned about the upright only. Height of the feet: real ground (BeachHaul.high at where[z]) less baked plane, as an instance uniform
   `lift` (a + b*z on what is near the feet, a alone higher up). While they are still in the boat (in: t < about 0 for the man, 1.2 the child; out: the other way) `lift` = the boat's own height instead. Child's hands: rail real less baked (few cm) by height.
   Rope: a thin cylinder from the ring (boat's transform) to `hands`, .5 m hanging end; before 1.9 s of `in` hidden or hanging from the ring.
3. Bow first / BeachHaul.pose / seconds / `first` / switch: point 4 of the first helper's list, with his details above (_pose_ramp_boat, FishTrips.day/night, _sail_boats, BoatRoutes.at). BeachHaul.at must give the parts and clip names; test to follow (tests/beach_haul_test.gd reads times from the json).
4. Logs, then ramp with the same rope; winch last (needs its own clips: walk up with the rope, crank loop, let out).
5. Counts, films, CHECKS.md, show the first try to Adam.
## At the handover of the second helper (26 Dec, 17:35 UTC by the machine's clock)
- The clothes of ALL movements are being worked out again (steps made gentler: they were up to 8 m/s at their swiftest). Started 17:30, about 20 min for the first eight, then the child's three extra ways, packing and baking go on by themselves (after_dress.sh). Nothing of haul.res has been
  seen yet, neither pack.py nor bake_haul.gd has run once: expect small errors in them.
- `bash run.sh $H/dressed.py man_home1 -2.9 5.4 24 so boat` = rows of him with his clothes on (out/dressed.jpg) and his swiftest points. The first dressing of the man (before the gentler steps) looked right all the way: no torn or flying cloth. The child with clothes has not been seen.
- speed.py = swiftest feet and hands (slow, never finished in 260 s: run it in the background).
- 12 moments a second may be too few for feet of 6 m/s: compare the curve through the kept ones with the full film in pack.py (moments.py does it, "played_man_cm"); PER=16 if over 3 cm. Size guess: 27 clips-seconds x 12 x 4539 points x 12 bytes = 18 MB the man, 25 the child.
- data/beach_haul.json: over 2.6, end 3.1, hold 2.9, aboard 2.4, child.behind 2.5 (stern quarter): the child goes astern from heave 5 on the gentle beach (after that 5 left: 2 of walking back, 3 of pushing) and on the steep one only for the last two (fewer than 3 left: let him stay at the bow).


# THIRD HELPER (26 Dec, from 17:30 UTC): it is in the game
- Bake order worked first time (pack.py, bake_haul.gd); bigger joins are trouser cloth only.
- scripts/beach_haul.gd: on(), launch() (Mooring: where the course begins: touch + glide.metres), whole() (seconds each way), whole_at() (where the boat is, incl. the glide in/out that overlaps the course's slowing down), piece() (which clip for which of the two).
- scripts/beach_haul_show.gd (BeachHaulShow): figures, rope, logs, boat. One per boat, meta "haul"; meta "ramp" is kept beside it for FishingDay and BoatWays. shaders/haul_man.gdshader: feet to the real ground, hands to the real rail, in the boat with the boat.
- field_harbour.gd: _haul_boat (beach and ramp), _ramp_high, _haul_move, and a part in _sail_boats before the old "ramp" part. GozzoNew.up(): who of the two is drawn by the haul instead of the rowing crew. FishTrips.day/night: `haul` = seconds each way. Switch "beach_haul" in stone_run.json, --nohaul.
- Films without the town: p2/bench.sh NAME --ground=steep|gentle|ramp --when=home|morn --view=... (tests/qa/haul_bench.gd), sheets: python3 p2/sheet.py out.jpg cols width from step dir[,dir] [crop x0,y0,x1,y1]
- After a new script with a class_name: godot --headless --path godot --import.
## At the handover of the third helper (26 Dec, about 17:55 UTC by the machine's clock)
- **haul.res on disk now is a STAND-IN** (from p2/bake2/: the child's way to the stern is wrong, morning -1 = morning +1). NOT committed. The real one is made by after_dress.sh, still running: child's astern1, leaves1, leaves-1 (dress_boy.log shows astern1 done), then pack.log, bake.log ("done").
  When bake.log says done: `ls -la godot/kit/props/gozzo/haul.res` newer than now, joins in pack.log, then commit it (~34 MB; the old plan's guess was 43).
- SEEN and good (bench, steep beach, homecoming, side +1 and -1): they get up, climb out over both sides, he takes the rope at the ring and pulls in heaves leaning back, child at the bow quarter, end at the boat. Sheets p2/f/h1a.jpg, h1b.jpg, t1.jpg. Feet and hands sit well from 8 m; not measured.
  Logs were red and thin: now texture Planks012, paler, thick .075 (not looked at again; the pose's `keel` .42 = keel .36 + about .06 of log).
- Films under way when I left: p2/f/h1 (close, bow, usual), then p2/f/m1 (morning steep, close, left) with the stand-in.
- NOT YET LOOKED AT: morning, gentle beach with the child going astern, the ramp (bench --ground=ramp: slipway model put at (0,1.2,3) turned 180: check its place), --fast=5, night, the whole game. The town has never been started with the new code: scripts parse, tests beach_haul (11,982), boat_routes, fish_trips, foot_ways,
  mooring, trees_and_boats, live_fish all 0 failed.
- NEXT: 1. real haul.res in, commit. 2. bench: morn steep/gentle, home gentle, home/morn ramp, fast 5. 3. headless late save (p2/h.sh $S/p2/places.gd late: errors? "launch" now touch + 3.2) and a count over a day (own small script beside tests/qa/fishing_day.gd: boat moving on land with neither figure nor seated crew visible; figure and walker of one house at once;
  hull against SeaRocks.standing() between launch and rest and in the swing after `first` = 7 m; fishing_day.gd itself, whose `ramp_u` lines still work: meta ramp_u = 0 at rest, below 1 on land, 1 at sea). 4. films in the town (beach (57.70,-89.44) and (61.25,-109.93); ramp by fishing_day.gd's _ramp()).
  5. winch or not: the ramp goes with the same rope now (plan allows it; say so). `heave.ramp`, `times.rope`, `heave.winch` in the json are for the winch only (plan(G) is called without ramp). 6. step_out() round the end of the own boat. 7. CHECKS.md, README text, hand in; the first try goes to Adam.
- Picks so far: logs stay under the keel at the end; idle gozzi on a beach have logs and lie bow to the land too; no separate far pose (the graphics card does it anyway, nobody drawn beyond 420 m); quicker than 2.6 x: one leaning pose and one smooth pull; the day gives them whole() = 19.4 s (steep), 23.7 s (gentle) each way instead of 15, taken from an earlier leaving, never from the
  hour the fish lands (at most 20% of the time: gozzo.json haul_share). `at()`'s tests for ramp=true stay for the winch.
- To check: BoatWays._boats gives "slide" from ramp_share and home_yaw from t0 (bow to land) with lead = 7: do other boats keep clear while it backs off and turns? A redraw at sea (carry_on) with the haul; the switch in Test tools on and off in one sitting (Mooring's spots keep their courses until the harbour is looked at again: BeachHaul.launch differs between on and off, so main.gd
  _stone_switched may have to ask for new courses too); new_game.gd (names added to KEPT); hush: `_ropes` hang from the ring only while the haul is drawn, not at rest.


# FOURTH HELPER (26 Dec)
- Real haul.res baked and committed. tests/qa/haul_day.gd (count over a day; run by far.sh: see CHECKS.md) first run: 0 faults on the late save, with a ramp, fast speed, redraw in mid-heave; the day's fish the same as --nohaul (hash 190442064).
- p2/benchf.sh = bench.sh on GitHub's machines (several at once). Films seen: home steep, gentle (child goes astern: good), ramp home: good.
- Added: they stand `lingers` .6 s until the walkers appear (was .4 s of nobody), walkers start where they stood (LiveView._from_the_boat, `joins` 2.5 m), BoatRoutes.at turns by one side (yaw had jumped 53 degrees in a step). fishing_day.gd no longer calls climbing out/in a fault.
- The slipway model has a hand winch at its top already; they pull by the rope, the winch is not used (plan allows).
- Idle trading gozzi on a beach are the old model: not touched by P2.
- The crew APPEARS at the boat in the morning (as every boat's crew appears aboard): a walk from the house to the boat is not made.
- SEEN in the town (late save, PC renderer): ramp home and beach morning, p2/f/town1.jpg: right. The runs tr and tm ended after 85 to 89 pictures a view with no "done" line in the log (not looked into): ask for fewer seconds a run, or two views, and see the log.
- Day count after the changes: 0 faults, walkers start 8 to 11 cm from where the figure stood; fishing_day.gd 0 faults; same landings.
- Switch off in one sitting left the course 2 to 3.5 m too far out: Mooring._places_sig now knows the switch, main.gd refreshes. Check with p2/switch.log (tests/qa/haul_switch.gd): "off" must say launch = home.
- Runs started and not read by me: p2/tests.log (all rule tests), p2/newgame.log (new_game.gd), p2/f/th (beach home in the town).
- LEFT: read those; timing; night; the full films and sheets (CHECKS.md).

# ROUTINE (Sonnet, after try 1) done
Sheets committed (p2-haul.jpg, P2-haul.mp4; made by p2/make.py from p2/f/{bh1,bh2,bm1,bm2,rh1,rh2,rm1,rm2,oh,om}). Checks in p2/t1.out and p2/r/*.log; timing p2/time.gd, p2/r/rtime.log and ftime.log. readme: p2/readme.md.
OPEN: tests/qa/haul_switch.gd says "NOT the same again": after off then on, meta "home" stays at the off value (9.0 / 5.0 m, should be 12.2 / 9.5); launch is right. Not mended.
