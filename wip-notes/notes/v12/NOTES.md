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
