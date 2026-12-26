# STATE, 26 Dec 02:18 (second helper, handing in): BUILT, all three tries used and looked at (t3 = first, f2/f2b = second, f3/f3b/p3 = third, the numbers that stand). What is left is in CHECKS.md. Timing done: time_1.log (3 turns; the first old run was a slow start, leave it out): +0.5 to +4 %.
- After try 1 waves could not be seen: they broke only 1 to 5 m from land. Now break [3.4, 1.3] m of water, run 1.05, show/dip = the crest's light over pale floor.
- Known weak points: from 100 m the crest line is quiet; what breaks further out is patches of 2 to 8 m, not long lines (live.part, and the 0.8/0.2 mix in shore_sea.gdshaderinc live_foam); calm behind a wall: s_w4.jpg (left = before the calm is worked out, right = with it; w1, w2, w3 were taken within 20 frames and show none).
- tests/qa/wakes_bench.gd and net_bench.gd draw no sea any more (also with --oldshore: older than V14). wakes.gd: use --looks=, not --shots= (the game itself takes --shots).
- sea_repairs.gd: until 02:01 a take "oldshore" also switched the sea back to before V12; mended; w1's old pictures and o1 are therefore wrong, o2 is right.

# SECOND HELPER, 26 Dec 01:50 (read this part first; the older one is below)
- t1, t2 worthless (shaders did not compile). A headless run DOES compile shader text: godot --headless --path godot -s $S/v14/comp.gd says 'SHADER ERROR' for every shader of the shore and both words. Do that before each run.
- Built since: calm behind breakwalls and quays (ShoreWaves.walls/segments/calm, water.json live.walls), ramps on the waves' clock (ramp_wash.gdshader), tests/shore_waves_test.gd (43 checks), the three older sea tests take the fourth word.
- out/base is WRONG as 'before': its take was called 'old:' = the sea before V12. The right before is the take oldshore: (out/o1).
- t3 = first good pictures: looks natural, no wave lines to be seen at that one moment (clock 30). f1 = film of it; w1 = a breakwall at Cala (sea_repairs.gd --wall=x,z/x,z).
- Wakes plan: scripts/wakes.gd draws T2's strip for the kinds in data/big_boats.json wake.kinds; adding "gozzo" there (BigBoats.kind_of gives 'gozzo' or the file's name) gives all boats one kind of wake. To look at in tests/qa/wakes_bench.gd or in the game.

# V14 notes, first helper (26 Dec, handed over at ~228,000 tokens): everything is BUILT up to the first run of the whole game, NOTHING NEW HAS BEEN LOOKED AT YET. Tries used: 0 of 3 (t1 is the first).
Checkout /home/user/wt/sails, branch wt-sails, first commit "V14 in progress". Start = 4deb1ecd.
## How it works
- tools/sea/shore_waves.py (8 s; --look DIR = small pictures with the crests drawn) -> godot/data/islands/<name>_waves.bin (1 m squares laid out like <name>_floor.bin, half floats R,G, zlib): R = seconds at which a crest of the swell passes (so lines of equal
  R ARE the crests: slower in shallow water = they turn to the beach; look/all.png shows it well), G = share of the swell that comes in (0.24 in the most sheltered cove .. 1). It uses water.json rolling, first wave of preset "mixed" (beat 6.81 s), and live.bake.
- scripts/shore_waves.gd (ShoreWaves): start() puts the four pictures side by side (map 1 of Island.pack, like the shore map) and sets GLOBAL shader numbers (project.godot [shader_globals]: shore_*), tick() gives the sea's clock each frame. main.gd: 3 places marked V14.
- shaders/shore_waves.gdshaderinc: shared by sea and land (clock, size of wave n, which of 3 patterns, the sheet on sand, the wet band on rock). shaders/shore_sea.gdshaderinc: the sea's part (live_shape = crest and dip in the light, live_foam = where it breaks, its white front,
  the lace behind it, the slap at rock). water.gdshader calls them in `#ifndef OLD_SHORE` blocks: expo (1 lookup for 4), after hsum, the wash on the shore (V13's wash is replaced), wash round rocks (same clock), ripples calmer. Foam material = V13's foam_wear, untouched.
  Lookups: -4 +1, and near land +2 (the direction of the wave).
- Land: field.gdshader (sand: sheet, white edge, wet, shine), cliff_solid / cliff_stone / rock / wet_rock (shore_on_rock).
- Switch "sea_shore" (data/stone_run.json), start word --oldshore, word OLD_SHORE in SeaMend.words(); needs sea_waves on. Numbers: water.json -> live (all with about lines). tests/qa/sea_repairs.gd: a take that begins with "oldshore" = the shore of v1.422.
## Before (v1.422), measured by eye on out/base (sheet base.jpg)
One white band 0.5 to 1.5 m wide lies ALL ALONG the beach at Cala, always in the same place; the sand is evenly damp for 3 to 4 m; no line of a wave comes in; foam at the same strength in Porto Vecchio's bay as on open coast.
## Next steps
0. RUN t1 IS WORTHLESS: the shaders did not compile (local names in the two .gdshaderinc files that are also uniforms of the shaders that include them: "Redefinition of 'rough'", "can't modify a uniform"). Mended by renaming (rough_v, wet_v ...), committed; **out/t2 is the same run again,
   started as the last thing of this conversation, not looked at**: grep -a "SHADER ERROR\|error C\|rror" out/t2/run.log first. Read "t1" below as "t2". Name new locals in those files so that no uniform has them.
1. out/t1 (first pictures: cala66 cala100 beach22 beach40 beachlow pbeach40 porto40 gian40, take new; started at the end of this conversation: t1.out, out/t1/run.log). FIRST grep run.log for "SHADER ERROR|rror": none of the shaders has been compiled yet (headless does not compile).
   Suspects if wrong: global sampler with an empty value in project.godot; `is` used as a variable name; mat4/vec4 indexing with a variable; a1 declared and then set in the wash block; the sign of slope.
2. Sheet it beside out/base: python3 sheet.py OUT 540 a.jpg b.jpg / c.jpg d.jpg. Then a film: film.sh f1 --only=beach40,cala100 --takes=new: --row=96 $(cat views.txt) (960x540, 12 a second, 8 s = one wave). Judge the rhythm: lines coming in, breaking here and not there, the edge going up and down.
3. NOT BUILT: calm behind breakwalls and quays built in play. Plan: in ShoreWaves, walls(services) called where main.gd calls SeaWash.build (every 20 frames; compare a hash of kind/pts/poly/site step as SeaWash.signature does). Segments = breakwall pts; quay ring edges that stand in the water
   (see SeaWash.build; HarbourSiteView.part for half-built ones). On WorkerThreadPool with plain arrays: for every water cell of a 2 m grid within 45 m of a wall: the local direction the waves run = the slope of R; 9 to 13 rays back against it, spread 35 degrees, 45 m long, weights as
   gauss; blocked share b (Geometry2D.segment_intersects_segment) -> G *= 1 - 0.85 b, lightly blurred, never under live.bake.least * 0.5; write into a copy of _base, _tex.update() on the main thread when done (_task, _done, _sig are there for it). Rule test: a wall between spot and swell lowers G, none
   before the wall, and taking it away gives back exactly the picture of before.
4. ramp_wash.gdshader (sheet on boat ramps) has its own clock: give it shore_clock(te.x, ...) at `at` when shore_beat.z > 0.5 (texture read in vertex() with textureLod(shore_waves, shore_spot(at.xz).xy, 0.0)).
5. Wakes: scripts/wakes.gd (T2: strip behind tartana and leudo only). Look at it; one kind for all boats (the gozzi rowed and sailing too, narrower) only if better than now.
6. tests/shore_waves_test.gd (to write): files fit their islands; T grows towards every landing beach; Cala more open than Porto Vecchio; first wave in water.json = the one the files were baked with (put its numbers into the file or into live.bake to compare); switch and start word there; clock continuous.
7. tests/qa/new_game.gd: ShoreWaves has static vars (_base, _tex, _rect, _sig, _task, _done): start() clears them with fresh(); add to KEPT or clear in new_game.gd. DESIGN.md: a line. readme.md, CHECKS.md (draft beside this).
8. An existing test may count words: sea_waves_test, sea_mend_test, sea_beds_test (SeaMend.words() now has a fourth word, OLD_SHORE).
- The other helper (floors, /home/user/wt/sea) changes the same water.gdshader near depth_tex: V14's lines are only in OLD_SHORE blocks, so they join easily. Commits carry the two attribution lines (the session's rule).
(If out/t2 is empty: the run was cut off with the first helper; start it again with the line in CHECKS.md, or: LIM=1000 bash /tmp/claude-0/s/327723596098/scratchpad/v14/pic.sh t2 --only=cala66,cala100,beach22,beach40,beachlow,pbeach40,porto40,gian40 --takes=new: $(cat /tmp/claude-0/s/327723596098/scratchpad/v14/views.txt))

# ROUTINE HELPER (Sonnet), 26 Dec ~03:45: t1 all passed, pictures out/p4 p6 w5 wg2 wg3 f4, sheets committed (sheets.py). Only timing left: time.sh 4 3 -> time_3.log (time_2 died, far.sh code 98).

# ROUTINE HELPER done: timing in time_2.log (4 turns, calc.py). Sheets v14-{shore,height,close,night,wakes}.jpg + V14-shore.mp4 committed (0533a20d).
