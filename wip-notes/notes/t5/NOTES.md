# T5: a rope tossed on to a bollard (wt-haul, from c67c6ce8). S = scratchpad.
## Facts found (do not read again)
- Late save: NO quay at all; 3 fishing gozzi at a dock (rings), 2 beach, 2 buoys. So films need a scratch quay (place one by the game's own tools in tests/qa/toss_day.gd).
- A gozzo at a quay lies BOW TO the edge, square (+-4 deg), 0.9 m of water before its bow; its place = its middle, yaw = to the quay; meta "first" = 8.6 m: the last 8.6 m of the way home are straight
  (HarbourMaster._deck_place). Bollards stand every ~6 m, 0.95 m in from the edge, berths every 3 m: bollard is 1.85 m before the bow and 0 to 3 m aside. Mooring.tie() -> "MooringLine" from (0,.95,.47*7.1=3.34) to bollard top (deck + .42), within 3.6 m of the foot of the berth.
- It comes home at 1.55 m/s, slowing over the last 4 s (FishTrips.gone, gather .08); leg ~50 s. BoatRoutes.at(phase...) gives where it is; _sail_boats (field_harbour.gd 2672) draws. Rowing lays the oars in within gozzo.json oars.in_from m of home, 2.5 s.
- places: `HERE=1; godot --headless ... --qa=$S/t5/places.gd` takes 28 s on the late save.
## The plan
- scripts/rope_toss.gd = rules only (RopeToss): a warp of the phase on the way home (boat glides slower at the end and rests ~1.5 s before its second, by going a little faster before), the clip's time from the seconds left, rope sums (flight, loop, slack).
- scripts/toss_show.gd = drawing: man (haul_man-like shader with a twist towards the bollard), rope strip (rope.gdshader rule), coil, loop round the stone.
- Body: tools/kit/props/gozzo_new/toss/ (moves.py cast in the boat's frame; dress; pack) -> godot/kit/props/gozzo/toss.res by godot/tools/bake_toss.gd.
- Rope's inboard end is made fast to the stem always; coil lies in the bow while out.
## Where it stands (movement done, first helper)
- tools/kit/props/gozzo_new/toss/: throw.py = the choreography (M = its seconds, COIL/POST/LEAD places), look_toss.py = quick film (`$S/t5/run.sh $PWD/toss/look_toss.py 1 9.4 3 9 .6 t3`, cams si ba fr to lo b2 t2 t3),
  dress_toss.py (cloth, minutes) -> pack_toss.py -> godot/tools/bake_toss.gd -> godot/kit/props/gozzo/toss.res (get_meta("toss"): places/turns textures as haul.res, hands l,r per moment, marks, coil, post, lead).
- Looked at from three sides: he turns on his seat, steps over the front seat, takes the coil from the little foredeck (beside its bitt, y -2.9, cross-bar z .93), 2 swings, toss at 4.52 s, lands 5.22, 4 pulls hand over hand from 5.62,
  makes fast on the BITT (post) 8.1 to 9.17, end 9.45. Rope leads over the rail close beside the stem on his right (lead, x -.12 in the workshop = the same x in the game). Left hand = the coil, right = the loop.
- tossing direction: straight ahead in the bake; the game twists the body about the upright through his middle: 0 at the floor, whole from the hips up, ramped in between `ready` and `back2`, out before `fast` (hands must be turned alike for the rope).
- Rules done: godot/scripts/rope_toss.gd (RopeToss: pace, to_go, slowed = the warp of the phase, ungone, in_reach, flight), godot/data/toss.json, switch "toss" in data/stone_run.json (--notoss), tests/toss_test.gd (3480 checks, 0 failed).
## What is left (in this order)
1. `scripts/toss_show.gd` (class TossShow, one per fishing gozzo with how "deck", host "quay...", a bollard in reach; make it where tie() is called: scripts/plot_field.gd ~1296 and field_harbour.gd ~1903 have boat and spot; give it the bollard's world place
   (`f.quays().bollard_near(q, Quay.cfg.berths.rope)`, q = foot + tie[0][1]), top height = deck_above_water + the stone's height (kit/props bollard_stone: measure), rest height = + berths.rope_up). Read "a mi.material_override" _rope_mat + _rope() in mooring.gd 890-980.
2. Wiring in field_harbour.gd `_sail_boats` (~2672): before `var w := BoatRoutes.at(ph, ...)`: if the boat has a toss, phase is after back_from, the crew is not behind(), the switch is on, the speed is the normal one (how NetThrow decides that: grep speed in net_throw.gd / net_show.gd) and the
   camera is within seen.toss: `at_ph := RopeToss.slowed(ph, S, day_len, BoatRoutes.length(course))` ONLY for BoatRoutes.at (crew.time_left and the rest keep ph). Decide once per trip home, when back_from passes or when first seen (and keep it: else the boat would jump when the eye comes near or the speed
   changes in the middle; when it must stop half way, let the boat go over to its old place at at most 1 m/s or so, or keep the slowed way and only leave the figure out: the slowed way does no harm at any speed, so the simplest and safest is: the way is ALWAYS the slowed one with the switch on; only figure and rope
   depend on speed and eye).
   State is "back" until its second; the MooringLine is shown only when "moored". tests/qa/fishing_day.gd must count the same day as before.
3. Rowing: the oars must be laid in by clip second 0 = 9.45 s before home (RopeToss.begins() = 12.55 s before: last pull): `rowing.lay = true` from begins() on (rowing.go lays them in once he has settled, 2.5 s). From clip 0 on: GozzoNew.man_up = true via up(true, false) (his rowing figure hidden, child stays) and TossShow draws him;
   man_up false again at "moored" (sail() clears; check `behind_or_busy`, `manned()` must count him, so tests/qa see one man).
   His first pose (throw.py second 0) is the pose with the oars laid in (hands on his thighs); check that there is no jump from net part 4's end.
4. Shader toss_man.gdshader = net_man.gdshader + `instance uniform vec2 aim` (cos/sin or angle) about the upright through `middle` at that moment: v.xz turned by aim * smoothstep(floor + .15, floor + .85, v.y); normals alike. The hands (toss.res hands, axes: l, r for each moment, same cubic weights: BeachHaulShow.moment()) get the
   same turn in GDScript. aim(c) = smooth from `ready` to `back2`, holds the direction to the stone (follow it as the boat runs in, at most ~35 degrees), back to 0 between the last pull and `fast`.
5. The rope (one strip that turns to the eye, same look as rope.gdshader; ImmediateMesh or a mesh of N points whose places come as uniforms), by clip time c:
   before take: coil lies at `coil` on the foredeck, its end made fast to `post`. take..ready: coil goes with the left hand, loop with the right. swings: ~.6 m hangs from the right hand with the loop below it (lags the hand a little). go..lands: loop = RopeToss.flight(right hand at go, top of the stone); rope from it to the left hand,
   sagging; coil in the left hand gets fewer turns. lands..+falls: the loop slides down to its rest height, slack sags `loop.sag`. grip..fast: post..hands..lead..stone, sag to line.sag of mooring.json; slack falls as a loose coil at `coil`. fast..: from post over lead to the stone, one or two turns round the bitt. After "moored": the resting rope (same mesh, same end
   state) + the real loop round the stone. Best: for boats with a toss replace what tie() draws by that same final shape always (built by one function `rest_rope()`), so nothing can jump; --notoss = tie() as before.
   In the morning the rope just goes when the boat leaves (as now); coil lies on the foredeck.
6. tests/qa/toss_day.gd: scratch town, lays a quay with the game's own tool (Quay place; see tests/qa for quay examples: grep place_quay), gives a fishing house a gozzo, runs the last 20 s before home, `--shot`s; pattern tests/qa/haul_day.gd `_ramp`. Say in the hand-in how Adam gets one: Quay tool, a fisherman's house near it.
7. KEPT list of tests/qa/new_game.gd: RopeToss.cfg, RopeToss._way, TossShow's static parts/materials. DESIGN.md one line. main.gd ~4358 `_stone_switched` must redraw the boats (_boats_sig = "") for "toss" (see how "beach_haul" does it).
8. CHECKS.md for the helper after you (task text), sheet t5-toss.jpg, clip T5-toss.mp4, before pictures with --notoss.
Commit messages: with the two attribution lines of ENV.md (the branch's own history has them).
## State at the change of helpers (26 Dec, ~01:15 UTC), first helper stopped at 218,000 tokens
- Done and committed: the movement, dressed and baked (godot/kit/props/gozzo/toss.res, 4.9 MB, 114 moments of 4539 points), rules + test, switch, data, godot/shaders/toss_man.gdshader (net_man + `aim` = angle, middle x, middle z; NOT yet seen in the game),
  main.gd 2642 redraws the fishing boats on the switch. toss.res: moment i has hands[2i] = left, [2i+1] = right (boat space of the game, bow +z, his left +x); use BeachHaulShow.moment({"count","seconds","row":0}, c) for the four rows and weights.
- NOT done: everything the player sees: toss_show.gd, the rope, the wiring in _sail_boats, the check town, KEPT, DESIGN.md, before pictures, CHECKS.md (list above, 1 to 8). With the switch on or off the game looks exactly as before now.
- Pictures of the movement alone: $S/t5/out/dressed.jpg (clothed), toss.jpg (bare). `$S/t5/run.sh $PWD/tools/kit/props/gozzo_new/toss/dressed_toss.py 2.3 9.45 16 t3 8 .62`.
- Change the movement: throw.py, look_toss.py (40 s), then `$S/t5/run.sh .../dress_toss.py && $S/t5/run.sh .../pack_toss.py` (3 min), `godot --headless --path godot -s res://tools/bake_toss.gd -- --from=$S/t5/bake/toss.bin`. If its seconds change, change data/toss.json clip/run too.
- Weak spots of the movement, from the pictures: at 6.1 s his free right hand comes up near his face; quickest point .35 m in 1/24 s (his hand at the throw). Not a fault, look at it in the game.
- The first pull is 0.4 s after the loop has landed; the boat still has 1.88 m to run at the toss, so hand to stone is about 4.4 m straight ahead, 5.3 m for a stone 3 m aside (31 degrees: inside reach.aside 38).
- The rowing: with the slow end it is rowed about 13 % faster on the way home (1.75 instead of 1.55 m/s) on a 50 s trip.
- Start words worth using: `--qaspeed=slow` as in haul_day.gd; a quay in a check: grep "quays()" in tests/qa/dry_feet.gd, marks.gd.
## Second helper stopped (26 Dec, ~290,000 tokens): it works in the game; pictures IN THE GAME, times and the routine are left
- Done and committed: scripts/toss_show.gd (man, rope, loop, coil, rest rope), wired in _sail_boats (toss.when / tell / show), Mooring.tie, GozzoNew.lay_by/tosser, Rowing.settled; movement mended (he lays the coil down on the foredeck
  instead of sinking his hand through it; pulls to his belly, elbow back) and baked anew; tests/toss_test.gd (58526, 0 failed: rope never jumps > .25 m in 1/60 s, shut hand < 4 mm off the rope, never in the paving, loop round the stone);
  tests/qa/toss_bench.gd (+ $S/t5/b.sh) and tests/qa/toss_day.gd (+ $S/t5/day.sh); KEPT list; DESIGN.md line; CHECKS.md, README.txt here.
- Measured without a window, late save with a 24 m quay laid in the second town (3 gozzi; routes emptied, dock taken away): whole day 0 faults, each boat tosses once, home at the same second as with --notoss
  (196.47, 211.99, 218.07 s), lies still as it is home (step 0.0), oars in before he gets up. --qaspeed=fast: no toss, 0 faults.
- Bench pictures looked at (good): $S/t5/bench/a.jpg, h.jpg (hands), j.jpg (stone, both sides), f.jpg (film rows).
OPEN, in this order:
1. Look in the real game on the PC renderer (CHECKS 4): near, low, 40 m, usual height, day and night; swell (the loop must stay on the stone); the coil on the foredeck while he throws his net; the ropes' colour beside other ropes.
2. toss_day: after a jump BACK of the clock the walkers of the later hour stay in f.movers.guests (faults "on foot true" at 172 s, 24 s before home). Whole day by itself: none. Make the check skip `on foot` while the boat is out of
   sight of home for the first look after a jump, or compare with --notoss --short to see that it is there as well (not yet done).
3. --midway: after a jump the boats whose net is "behind" do not toss (0 tosses for two boats, 0 faults); a real load has no such net. Try it once with a real save and load in the middle.
4. Big boats choose berths first (tartane, leudi): on a short quay the gozzi get none, and the edge must stand ~4 m out to be deep enough. Tell Adam (README.txt does).
5. Times (CHECKS 6). The rope is rebuilt every frame while he works with it and the eye is within 170 m: strands() calls hands() 3 times and lays ~150 points; make fine false sooner if it is dear.
6. The routine of CHECKS.md.
## Third helper (26 Dec, 01:40 to ~02:45 UTC): looked at in the game, mended, films
- Seen in the real game by day and at night, near, 40 m, usual height (pic.sh NAME WxH --hour= --looks=name:view:second,..; the word was --shots before: main.gd takes that and --film itself, so now --looks and --reel): good.
- Mended: the rope could not be seen from 40 m: while he works with it it is never thinner than 2.4 dots (toss.json seen.bold, rope.gdshader `bold`), back to every rope's thinness while he makes it fast. After a REAL save and load in the
  middle of a toss nobody tossed (the first frame after a load has the clock jump, counted as a speed): clip.jump. Now he goes on (day.sh k1 --keep=5; SLOT=t5mid day.sh k2 --loaded: 0 faults).
- The faults "on foot true" after the clock is turned back are the check's own: there with --notoss as well; the check now waits until those walkers have left the list. --short --redraw --pause: 0; --short --quicker: 0.
- Times (t.gd, headless, old and new in turns in one game, 6 rounds): NOTES of the answer. _draw made three times cheaper.

## Fourth helper (routine, Sonnet, 26 Dec): all checks passed (t5/t1.out), times t5/tm.log, sheet redone and committed, readme.md written. Nothing left of CHECKS.md but whole frames with the picture drawn.
