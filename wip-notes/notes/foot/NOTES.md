P1 notes (helper on wt-foot, /home/user/wt/foot)
- Rules: godot/scripts/foot_ways.gd, numbers godot/data/foot_ways.json, test godot/tests/foot_ways_test.gd
- Count of a day: godot/tests/qa/dry_feet.gd (scratch foot/count.sh NAME); before: before_kept.log, now: after4.log
- Pictures: godot/tests/qa/foot_shots.gd (scratch foot/pc_shots.sh)
- Speed: scratch foot/speed.sh (old copy in foot/old at 9975b7bf)
- Still to do: jpg, mp4, --import for uids, all tests, scripted game

## Last state (16:35 UTC)
- Buoy crews: ashore chosen by .35 x rowing + carrying, at most 2.5 m from the water; count after6 PASS; 97 tests pass; new_game: same 7 left over as the base copy.
- Scripted game PASS (fresh3, word 4dedc4a5...). fresh4 = with shore 2.5 (queued).
- Film: foot/film.sh makes docs/progress/plots-checks-cliffs/p1-from-the-boat.mp4 (queued under the name foot/pics1).

## 25 Dec: mending what the doubting look found (third helper)
- Rules mended in foot_ways.gd / households.gd (walls: look_walls, clear, beside, steepest; hooks carry [point, effort, wet, way, slope]); test _row() in foot_ways_test (fails on the old, passes now).
- foot/m/run1.sh TAG [day]: count, cart.gd, hk.gd (day.gd); needs `room.sh 1900`. foot/doubt1/exp: copy of the game with switch DOUBT=1 (buoy crews start at their house); needs a WINDOW for the click-drawn game.
- 25 Dec 00:50: queued: foot/m/run2.sh (count b + speed, out m/run2.out), foot/m/clk.sh (does the buoy crew explain day 23?), foot/film2.sh -> pics2 (join with pics1 f0000-0251). Then full tests, fresh_start, one_map; commit.
- 02:05: queued still: final2.sh (count d, one_map, cd), fresh.sh (whole click game), clk.sh (DOUBT), film2 (pics2). 97 tests pass; speed measured (m/final.out).
- 02:35: NOT proof (present code gives the same 25 days without the switch, see ashore.sh): with only the buoy crew starting at home the click game reads as the base for 25 days (words 3321054203bc...). Queued: ramp2.sh (rd, feet-ramp, feet-e, onemap3), fresh.sh, film2 again (crew up the ramp).
- 03:05: film and pictures committed (e34b979a). Left: fresh.sh result, all tests once more (m/t4.out), report.
