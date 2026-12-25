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
- 04:30: day 23 REFUTED: ashore.sh; first P1 code differs from day 23 with and without the buoy landing; present code from day 28, same with and without. Cause = replaced ways, which one not found.

## 25 Dec 04:30 UTC, from the lead: why the scripted game differs from day 28 on (do not spend a run on this)
Day 28 is the day the scripted town builds its FIRST DOCK ("day 28: Porto Vecchio builds a dock (60 coin) at (85.87926, -73.0135)"). Up to then every number of every day is the same as before P1 (compare
$S/logs/d1-fresh.log with foot/m/fresh.log). From then on its crews land along the dock and not straight through the water: first food 32 of 38 families instead of 29, second food 8 of 12 instead of 10, needs 78 %
instead of 77 %, rent 55 instead of 57. So it is what P1 is meant to do, and play is not harder in general; the ten days at the end come from what the script then builds in another order.

## 25 Dec 05:25 UTC, from the lead: P1 passed its second doubting look
Left for P2 (it works on exactly this place): a beach crew can walk through the end of its own boat when the lane lies behind the boat (foot_ways.gd step_out(), case "beach": choose the side from the first point of the way they will
walk, or add one spot beside the stern when the straight line crosses the hull): Giannutri boat at (604.8,142.3); boats at (92.1,-68.6), (88,-69) in made-up towns. For X4: dock foot to the salting house at (78,-70) goes up through the piazza (effort 83 instead of 38).
