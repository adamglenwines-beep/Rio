# Y8 notes (first helper, 26 Dec 05:25 UTC). Checkout /home/user/wt/steps, branch wt-y8.

## How it was (measured, headless, 24 pictures a second; logs c1.log quay+pier, c2.log tartana)
- At the second the fish is ashore the man (TossMan / Man) and the child go from whole to nothing in one picture; 0.04 to 0.2 s later (once 0.46 s) the two walkers are there, whole, walking off at about 1.1 m/s.
  The rules only look now and then, so the walker comes a little after the second; he is then already 0.05 to 0.2 m on his way.
- The child stood exactly INSIDE the man for the first 0.9 m of their way.
- In the morning the crew is whole aboard in one picture as the boat leaves. At the end of the walk back to the quay the walker also went away in one picture.
- A house's second tartana comes home 9 s before the first: its people go away and nobody appears (the catch lands with the last boat). Same before.

## What is built (commit 8aad3606 and later)
- Rules: scripts/step_ashore.gd (StepAshore.aboard / ashore / sets_off). Numbers: data/berthing.json "fade". Old way: start word --sharpstep. Test: tests/step_ashore_test.gd (427 checks, 0 failed).
- Look: shaders/fades.gdshaderinc: dots are left out, one by one, the rest stays solid (crew, toss_man, net_man, net_child, kit/props/bigboats/crew_man: instance number "seen", index 10; people.gdshader: the alpha of the
  MultiMesh's instance colour).
- Aboard: field_harbour.gd _sail_boats, just before "MooringLine": 1 -> 0 in the last 0.25 real seconds before home (back_to + rests), 0 -> 1 in the first 0.25 s after leaving. GozzoNew.fade, SailingBoat.fade. Not for boats with
  "haul" or "ramp"; buoys get it aboard too. _step_fast = the game's speed, kept in a pause.
- Ashore: live_view.gd _comes_ashore (fade in from the first picture he is drawn; fade out in the last 0.25 s of his walk back when nothing is left to carry), where_load (he sets off slowly over 3 m, and stops gently), the child
  0.65 m beside the man at first. Only for crews whose boat lies at a quay or a pier (_at_a_deck).
- The basket: hand_loads.gd _faint: its pieces as single nodes with GeometryInstance3D.transparency for those 0.25 s. Its shadow (and the far simple box) is there from half on.
- movers_view.gd: _put(.., seen), _dim (who is not whole in this picture; set back to white the next).

## Measured after
- n1.log (1x), n2.log (tartana, pause in the middle), n3.log (5x, no toss): no jump from nothing to whole left, nothing changes in a pause. The only faults left are "the man is drawn twice" in "leaves": that is the TEST's doing: the clock is
  put back to the morning and the afternoon's walkers stay listed (the old way has them too, c1.log).
- "SCRIPT ERROR ... beach_haul.gd:52 high" 2418 times in n1.log AND in c1.log, before my change: also from the clock being put back (walkers of a beach boat at nowhere). Not mine; look whether it can happen in a real game before worrying.
- berthing_test 12891/0, toss_test 58526/0.
- hardly anybody to be seen (less than a quarter of him): 0.12 s for the usual boat, 0.17 to 0.29 s where the rules look late, 0.54 s for fish:560.7,104.7 (its load is sent off 0.46 s after "home", before my change too).

## Still to do
1. LOOK at the films, every single picture round the second (nobody has yet): y8/now_quay (toss_*, morning_*), y8/old_quay (same, --sharpstep), y8/now_plain (plain_*, pier_*), y8/now_tart (tart_*). Made by y8/film.sh on GitHub, sent 05:21 UTC;
   if a folder is missing: see y8/film_NAME.out, start it again. What each picture has: lines "picture" in y8/NAME.log. The camera is a guess: it must show both the man in the boat and the spot where he steps out; turn it if not.
   To judge: are the dots too coarse at 7 m (then try finer: alpha_to_coverage, or two samples), is the basket ahead of or behind the man, a flash, a shadow that jumps, is the child free of the man and on the paving.
2. The 0.46 s of fish:560.7 (and up to 0.2 s of others): why is the load sent off after home? (LiveFish._advance_events is right to the second; it is asked too seldom, or the boat is home early: BoatWays.late.) Best made so that the drawing
   waits for him: e.g. LiveView asks the field to look at once when a boat comes home. The rules' numbers must not change.
3. 10x: run the count with --qaspeed=fastest. new_game.gd (no static var was added). tests/qa/toss_day.gd, haul_day.gd, fishing_day.gd, berthing.gd must give the same numbers with and without --sharpstep.
4. Then hand to the routine helper: CHECKS.md.

## First look at the films (05:35 UTC; y8/look1.jpg: rows old_quay, now_quay, tartana; -0.4, -0.125, 0, +0.125, +0.4 s)
- It does what it should: solid, whole, half there as fine dots, empty for an instant, half there on the quay with the basket, whole. The dots are fine at this distance. Tartana: all four fade out together, man and child stand side by side ashore.
- Only 5 pictures of each film have been looked at, in small. Every single picture round the second still has to be looked at in full size, and morning_* not at all.
- In now_quay's camera the child is hidden behind the man at +0.4 s (they stand side by side along the line of sight): take one more view turned by 60 degrees or so to see that he is free of the man, on the paving and off the bollard.
- now_plain (gozzo without a toss, and the pier) was still running on GitHub when the first helper stopped: start it again if y8/now_plain is empty:
  $S/y8/film.sh now_plain quay plain:plain:-1.0:1.2:110:-16:7.5,pier:pier:-1.0:1.2:-60:-16:7.5 --notoss

# Second helper (26 Dec, from 05:33 UTC)
- The films were looked at picture by picture (s1.jpg, s3.jpg, s4.jpg): man, child, basket and shadow come and go together; the child is free of the man and on the paving; no flash. Kept as it is.
- The gap of up to 0.46 s is gone: the rules look at the harbour every 0.5 s of the game (GameClock.step) and send the fish off at the first look after "home". The crew now stays aboard until that look
  (StepAshore.waits; field_harbour.gd "held"; toss_show.gd when(.., held) and busy()). Rules untouched. Now 0.08 to 0.12 s hardly anybody, at every boat, 1x, 5x and 10x (m1 to m4.log).
- Back at the quay he now ALWAYS fades away, also when he fetches more fish (before: a sharp disappearance, as the film "back" of now2 showed), and fades in again with it.
- toss_day.gd expects "home" at the rules' look (home + waits). step_ashore.gd --pause compares how much of them is seen, not where (the boat rocks in a pause: Y7's matter).
- haul_day: 3 faults, the same 3 with --sharpstep: older than Y8.
- new_game.gd: PASS (ng3.log). toss_day 0 faults, berthing (quay, quay_here) 0 faults, the fish the same with and without --sharpstep (only "crew off the boat" is up to 0.5 s later, now the very moment the fish goes). step_ashore --pause: nobody changes.
- READY for the routine helper: CHECKS.md (3 is done except berthing at fast and fastest). README.txt is a draft.

# Routine helper (Sonnet, 26 Dec 06:00 to 07:00)
- t1.out all green. Sheets and clip committed (2886e5c8). Timing turns.log: no difference of note. counts2 done (c2-*.log). counts3 = step_ashore with every fault listed (sa_all.gd), waiting.
- readme.md written.
