LEAD 01:47: timing runs hung 15 minutes each as the game closed; turns.sh now ends a run as soon as its line has come. I stopped time_1 and started it again (v13/time_1.log and time_2.log, 3 rounds each, about 15 minutes). LEAD
LEAD, 26 Dec 01:35: the waves and the foam (commit 7bdd4eaf) are published as v1.422: do NOT change them any more, nor time or film them. Foam measured: 23 % and 21 % solid. What is left of V13 is only the floors of the other islands; pictures, sheet (v13-floors.jpg), README text (v13/readme-floors.md) and timing are for the floors alone (old = --oldisles). V14 is being built at the same time in /home/user/wt/sails (waves at the shore): keep the floors' part of the shader in functions of your own. LEAD
# SECOND HELPER, 26 Dec 01:25 UTC: the floors of all shores are built, tested and committed; everything below "First helper" is history
- Floors: tools/sea/isle_beds.py (8 s; --look DIR = small pictures, --plan = only the plans) -> kit/sea/isle_stones_c/_s.png (one piece of 51.2 m, repeats) and data/islands/<name>_beds.bin (1 m squares, laid out like <name>_floor.bin). Shader block "else if (fdep > isle_low"
  (OLD_ISLES), scripts/sea_beds.gd isles(), plans(); switch sea_isles, --oldisles. Numbers data/sea_beds.json -> isles.
- Tries: i1 (too dark, edge at the drop one sharp line, stones on the drop like drips) ; i2 lighter, melts into the blue between 4.5 and 12 m ; i3 stones give way on steep drops: 0.7/1.6 took nearly all off Palmaria, now 1.5/3.2.
- Whole game: out/g1 (new, oldwaves), out/g1m (foam numbers). Timing: time_1.log.
# First helper
# V13 notes (first helper, 26 Dec 00:05 to 01:02 UTC; handed over at 230,000 tokens). Waves and foam stand (try 2, plus three numbers changed at the end and the very last step not yet looked at); THE FLOORS OF THE OTHER ISLANDS ARE NOT BEGUN.
## Stands (wt-sea, commits 3170d962, 7a4fff54, b881510b and the one after)
- Switch "sea_waves" (data/stone_run.json; button "Sea: calmer waves, lace foam"; start word --oldwaves) = word OLD_WAVES in shaders/water.gdshader (blocks #ifndef OLD_WAVES). Off with "Sea: repairs" off too (--oldsea sets all three words).
- Numbers: data/water.json -> lace (each lace_<name> in the shader; height and sharp are read by scripts/sea.gd set_waves(), which is also called at the press of the switch, so boats ride the same waves).
  Old height = lace.height 1.0. Directions and lengths of the waves untouched (Wind.way() the same, tested).
- Waves: swell block after "float hsum"; foam: the wash on the shore and round rocks, lace_air(). The whitecaps at sea are untouched. Lookups: not one more (same NOISE reads, their other channels), one less nowhere.
- Tests: godot/tests/sea_waves_test.gd (24 checks, 0 failed; prints 1.17 m now, 1.90 m before from dip to crest; one spot at sea goes up and down 1.26 m in a minute, 2.02 before); sea_mend_test, sea_beds_test mended for the third word (86, 41; 0 failed); sea_sets_test 0 failed.
- tests/qa/sea_repairs.gd: a take that begins with "oldwaves" = old waves and foam.
## Tools here
- pic.sh NAME --only=... [--view=n,x,z,yaw,pitch,dist,hour] [--takes=...] (whole game, late save, ~6 min at GitHub -> out/NAME). A view given by --view must ALSO stand in --only.
- bench.sh NAME --noblock --only=.. --takes=.. (sea alone, ~3 min -> bench/NAME). benchslow.sh = 4 pictures a second of sea time, for --row=N (bench/r1: porto40, does the foam come up softly round the rocks?).
- foam.py NAME WHITE MAGENTA MPP: share of the foam band that is solid (takes "new:|newmag:mend_foam=1/0/1"). sheet.py OUT W files... '/' = next row, file:x0,y0,x1,y1 = a crop.
- out/base = the whole game before V13, 18 views (sheet s0.jpg). give every Bash call that waits a timeout of its own (265000), the default cuts it at 120 s.
## Measured (bench, foam.py; band = where over 20 % of the half metre round a dot is foam)
| | solid (cover over 0.6) | foam at all | band, share of the picture |
| target (by brightness, its beach) | 22 % | 54 % | |
| old cala66 / calatarget | 33 / 33 % | 51 / 51 % | 4.9 / 5.5 % |
| a3 (last but one) cala66 / calatarget / porto40 | 22 / 23 / 20 % | 44 / 44 / 42 % | 3.0 / 3.7 / 3.2 % |
(The lead's 14 % and 39 % were counted in another way: on the same scale the target is 22 and the old foam 33.)
| whole game: old cala66 / porto40 | 40 / 30 % | 56 / 49 % | 3.3 / 6.9 % |
| whole game: try 2 (w1) | 11 / 7 % : too little | 40 / 33 % | 3.4 / 7.1 % |
## First look at the whole game (w1s.jpg, old left, new right; bench/r1 = r1s.jpg)
- Good: the swell reads at 100 and 150 m as broad dark dips and lighter tops, no rows, no veins; the foam round rocks comes up softly, in turns, no jump seen (r1s.jpg); porto40's shore is a web, not a crust.
- Not good: from 100 m on the shore had lost its white line (try 2). So most 0.64 -> 0.84, thin 0.5 -> 0.64, rim 0.4 -> 0.55 (third setting; pictures out/w2, take new and newmag: cala66, porto40, porto100). Goal: 15 to 22 % solid.
- openhi (140 m, open sea): two swells cross and could be read as soft cloth; if it bothers, lace.even lower (0.25) lets whole patches rest.
## Tried
- a1: cover at most 0.52, reach as before: too thin, the shore lost its life; crest +30 % / dip -34 % in light = hardly seen (the sea is dark: 30 % of light is 12 % on the screen).
- a2 "new" crest 0.8, "strong" crest 1.4: light veins on the sea, like marble; the dips have to do the work: crest 0.5, dip 0.75 now.
## Left to do
1. The third setting (most 0.84, thin 0.64, rim 0.55; out/w2, w2s.jpg) was looked at: the shore has its broken white line again at 100 m, with gaps. Solid: cala66 29 %, porto40 22 % (before V13 40 and 30; the target 22). So most is now 0.77 and thin 0.59,
   between the two settings: this last step has NOT been looked at. Take it along with the floors' first run (cala66, porto40, porto100, takes new and newmag). Goal 15 to 23 %. (Runs hang for up to 20 minutes when closing, as V12b's did: LIM=900 in front of pic.sh ends that sooner.)
2. **The floors of the islands** (third commit), my plan, nothing of it is built:
   - No picture of its own for every island at 7.5 cm (4 GB card). Instead: (a) ONE tile of stones that repeats, 38.4 m at 1024 or 2048 dots, made with cala_beds.py's own stone() and colours (wrapping round): RGBA = colour + height (packed BC7), and a second
     picture for light (sun's first and last hour, slope) as cala_beds_s.png; (b) for every island a coarse map at 0.5 m a dot, laid out exactly like its <name>_floor.bin (448, 304, 328, 256 m squares), made by a new tools/sea/isle_beds.py:
     R = how high the bed is here (0 = sand; it works as a sand level: stone shows where tile height x hmax > sand level, so stones at a bed's edge are half buried), G = weed. The four are blitted side by side at load as the depth map is (main.gd _depth_bake,
     Island.isles[i].shift[1], shore_rect), 1.9 million dots x 2 = 4 MB, or packed 2 MB. Read it where depth_tex is read (fuv).
   - In the shader: where Cala's picture lies (inside sea2_rect, faded by its alpha) nothing changes; elsewhere, if the map says bed (and only then), at most 8 steps up through the tile (its height is in the alpha, so the colour comes free with the hit), 1 light, 1 map
     = under Cala's 14 + 1 + 1, so the most the shader ever reads stays 18 or less. Turn the tile by a fixed odd angle and let R break it up, so that it is never seen to repeat. No bed where the depth is under 1.6 m; tops never nearer than 1.2 m to the surface (min(h, fdep - 1.2)).
   - Where beds lie (isle_beds.py, seeded, numbers in data/sea_beds.json -> isles with about lines): beds of 10 to 30 m with lanes of sand between 1.6 and 12 m of water, about 35 to 45 % of that floor; none within ~12 m of a landing beach and a lane 8 m wide from it to open
     water. Landing beaches: find how the game knows them (grep landing in godot/scripts/field_harbour.gd, godot/data; else: a stretch of shore over 8 m long where the land rises less than 1 in 5). None under the first town's piers and quays (Porto Vecchio about 92, -74), none round K1-like rocks.
   - Palmaria and Gorgona are stand-ins without towns; Gorgona's bay at (18, -529), Palmaria's (480, -300), Giannutri's (528, 122).
   - Switch "sea_isles", button "Sea: floors of all islands", start word --oldisles, word OLD_ISLES in SeaMend.words(); static vars to clear or keep: tests/qa/new_game.gd KEPT; pictures in data/pictures.json, python3 tools/textures/set_imports.py. Test tests/sea_isles_test.gd: beach lanes are sand, tops 1.2 m under, map size.
   - Adam is playing Cala now: leave it exactly as it is.
3. DESIGN.md: a line on the calmer sea and the lace. readme text, CHECKS.md (draft there), speed (nothing timed yet).
4. Boats at berths, crews' feet, ramps and beaches: all take Sea.height_at, so they bob about 0.6 of before; berths lie where calm_at is small, so little is seen there. Not looked at yet: a boat at its berth in Porto Vecchio, new beside old.
# Handed in 01:36 UTC as ready for the routine (CHECKS.md). Foam in the whole game at the committed setting: cala66 27 %, porto40 20 % solid. The timing run (time_1.log, GitHub 51876501961, started 01:18) was still going.
# ROUTINE HELPER (Sonnet), 26 Dec ~02:00 UTC
Checks v13t1 all passed (v13/t1.out). Sheets committed: docs/progress/plots-checks-cliffs/v13-floors.jpg, v13-floors-close.jpg (made by v13/floorsheet.py from out/p2, out/p3). readme-floors.md written. Timing: v13/time_isles.sh -> time_isles.log (lines V13F).
Timing done 02:00: time_isles.log, palm40 +8% (980 -> 1061 ms), others within 5%.
