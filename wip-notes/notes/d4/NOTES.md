# D4 notes
- code: scripts/drawn_ground.gd (new), ground_cover/hill_grass/island_trees/main/cliffs, field.gdshader (CUSTOM0). Test: tests/on_the_ground_test.gd (passes)
- old v1.371 copy: d4/old/godot (with drawn_ground.gd + qa script laid in). d4/og.sh <godot dir> <log> --qa=... runs GL window count
- next: count old/new, hatch places + pictures, speed, tests, scripted game hashes
- counted: old1.log (v1.371) and new1.log. Hatch proven: out_o1 (bank0_900 with and without shadow), out_n1 = mended.
- queued (12:15): speed.sh -> speed.out; pic.sh o2/n2 -> out_o2, out_n2 (for d4-floating.jpg, d4-hatch.jpg); tests -> tests.out; fresh_start -> fresh.log
- tests 97/97 pass, fresh start pass
- 13:15 speed: planting +-0, trees and rocks less, grass a square half; still to come: n2 pictures (f3 f4 f5 good for d4-floating, bank0 for hatch), new2 count, frame timing (bank_views --time)
- 14:25 count new2.log = 0 off everywhere. Queued: n2 (d4/bank_ab.gd: bank0 at 4 hours, f3 f4 f5, then old/new shader taking turns "BANK AB"), speed.sh (now in units of a fixed loop), newb/oldb counts with lanes along cliffs. Then: make d4-floating.jpg (f3|f4|f5 out_o2 vs out_n2) and d4-hatch.jpg, commit, report.
- 16:40 final code committed; final checks running: tests2.out, fresh2.log, new4/new4b counts, then StructuredOutput
