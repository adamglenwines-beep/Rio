# V12 notes
- 14:45 QA script godot/tests/qa/sea_repairs.gd; v12/pic.sh NAME args (runs on GitHub's machine). out/base = before.
- dark blobs = rock by relief>0.25..0.8 m and steep>.55 (floor_map.py -> floor_map.png)
- plan: shader kept in one file, blocks #ifndef OLD_SEA; old look = same code with OLD_SEA defined (Shader made at run time), so that neither pays for the other
- 15:10 all five points built and committed on wt-sea (one commit each, 4+5 together). bench.sh NAME args = the sea alone, here, 10 s a picture (tests/qa/sea_bench.tscn). out/t3a,b,c = whole game new+old. time.sh = timing (time.log).
- thrown away: soft wide shine of the sun (cream haze), rough 0.28 at low angles (grey-mauve smears back), glints spread evenly (snow)
- 15:35 final code c416a4d9 (+ timing option after it). Sky at a slant worked out from two colours, levels off at sky_most .15 (without it: pale wave in front at portolow, 80 against 56 bright).
- time.log/time2.log: whole game old/new, about 1% apart. out/tm: old/new/none in one game.
- 16:52 final. open sea +4.4 to +6.7% a frame, cause not found (six parts left out one by one: 0 to 3 ms each); cala100 -2.4%.
- routine helper (try 1) started: t1 checks, out/r1a,b,c pictures, out/rt timing, time2.log
- t1 all pass; time2 3 rounds done; sheets committed; readme.md written; waiting for out/rt
- out/rt done (open +5.0%, others -2 to +2%). Handed in.
- 26 Dec (try 2, mending): judge's fault = pale patch in low views at 17:00; trying rough .8/.7, no clear_sky, fresnel from the waves' true slope (temporary uniform mend_true)
- clear_sky taken out (it made the patch), rough = above/slant .6/.8 + rough_far; now choosing rough_far (runs i1,i2,i3), timing it
- the clear sky is back as an even sheen by the angle of view only (mend.sky, sky_most; no big waves in it), else low views at noon went green; k1,k2 = how strong, kt = timing
- committed: rough .6/.8/.3, sky .6 (looked at: portolow, po60, ea, caopp, cl7, calalow: no patch). Final pictures r2a (noon), r2b (evening, night); timing kt
- timing: runs' results were lost by far.sh twice though they had succeeded (gh api .../artifacts of the run); open +4.8% with everything out still +3.4%: the rest lies outside light/glints/sky/mirror (rock, grass?)
- sheets, CHECKS.md, readme.md done (speed lines @TIMES@/@SPEED@ to fill in); waiting for nt1 (open) and nt2 (open sea without land): which piece costs the 5%
- nt1/nt2: open +2.3%, opc +2.8%; reading ALL pieces the old way costs the same as the new (bA), so the difference is not the drawing code; last check pt1/pt2: bZ = all pieces and the settings block too = the true old text
- pt1: bZ (old text word for word, given out as a 'less' shader) costs MORE than the new sea: the clock favours the look called old. qt1 = same (new) and bZ (old text) handled alike: the fair pair
- qt1/pt2: handled alike, new is 0.1 to 2% CHEAPER than the old text; the look 'old' itself comes out 4 to 5% too quick in that clock (cause not found). Last: time3.sh 4 A / B = whole old game against whole new game -> time_A.log, time_B.log; then fill @TIMES@ (CHECKS.md) and @SPEED@ (readme.md), hand in
- DONE try 2: timing filled in (whole game: no extra cost). Next: the routine helper (all rule tests, fresh_start, redraw_check) and the judge.
- routine (try 2) done: farfull all pass (t2.out); time_A/B.log again (builder's in builder-time_*.log); pictures out/r4a r4b r4d; sheets v12-repairs (now 5 rows), v12-waterfront (new), v12-glints, -moving.jpg/.mp4 committed; readme.md.

## Judge, round 2 (26 Dec): passed, with small faults. Pictures and scripts in v12/judge2 (jp.sh old+new, jn.sh new only)
- The pale patch is gone. New small fault: a few near glints (within about 50 m, low, towards the noon sun) have a glow that is cut straight at the edge of their grid square (judge2/z5.jpg).
  Cause: in glint_place the glow reaches wide * 3 + 1 dots, more than the square has room for. Fade it out before the square's edge.
- Merging into godot-v1: only data/stone_run.json conflicts (both sides added a switch); water.gdshader merges by itself with the net's rings.
