# DEMO-EFFORT1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Ready
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 1 Faults, order 2
- **Version run:** v1.611 (pace along the way done; the downhill part waits for Adam)

## Adam's words (Details)

Appears walkers calculate difficulty of entire walk, rather than sections (so if walk is difficult in 5% of route, they walk at that pace for entire route). See save EFFORT.save, in which a Fishing Family walked very very very slowly in piazza while other families overtook them. They should walk relative to where they are (and especially not have penalty applied if walking downhill)

## What Claude found / how to do it

Your diagnosis looks right. The code sets a trip's time from the whole route, then draws the walker at one even pace (live_view.gd, new_time.gd). Fix the pace along the way, keep the arrival time. Separately check what downhill costs. Save: EFFORT1.save.

## Done when

Walkers go at normal pace on the piazza, slow only on steep parts, and have no penalty downhill. Goods still arrive on time.

## Saves

- [EFFORT1.save](demo/saves/EFFORT1.save)

## Log

- 2 Jan 2027: put in the repo from the sheet.
- 2 Jan 2027, **v1.611.** Made to happen: in EFFORT1.save the fishing family of zone:12:1 carries fish from the beach (land:zone:12:1) to stall:2, 59 m with 15 m of climb; the rules give the trip 128.2 s (effort 180 = 59 + 15 x 8, at 1.40 a second), and it was drawn at 0.46 m/s the whole way, the piazza included, while shoppers went at 1.40.
  Cause, as Claude's note said: `live_view.gd` `_rides_at` moved the carrier by an even share of the way for each share of the time.
  Mended: `LiveView.paced`: on the level he goes at the rules' own pace (NewTime speed), and the seconds the climb costs are spent on the metres that climb (uphill; on a way with no uphill, downhill). The trip ends at the same second, so no rule changed. After: the same trip 1.40 m/s on the level, 0.15 m/s on the 15 m of steps, there on time. Shoppers (their trips are timed by metres only) and level ways: as before.
  Checked: 5 new checks in `walker_test.gd`; tests boats_live, carriers_now, carry_now, carrying, live_arrows, live_fish, live_goods, walker, who_carries, step_ashore, rounds, quay_walk pass. Measured from the rules and the drawing's own numbers without a window; not seen on screen or on Adam's PC.
- **Question for Adam (not built): downhill.** The rules count each metre down the same as a metre up (households.json effort.climb = 8 for both). So the same family walking back down to the beach is also given 128 s, and that time now goes on the steps down (0.15 m/s there, normal on the level). Making downhill free would shorten every trip that goes down, change arrival times and what is in easy reach, and needs the way back to get its own time (today a return trip uses the way out's time). Tried: making the one-way effort free downhill (Track.effort_of) did not change the way back, because its time comes from elsewhere; taken back. Should going downhill cost nothing in the rules?
- 2 Jan 2027: Adam answered the downhill question ("Going downhill costs nothing"): built in v1.616 as [DEMO-EFFORT2](DEMO-EFFORT2.md).

## Adam's answer (2 Jan 2027, 9:30 PM), his words
- "Going downhill costs nothing. [...] When deciding what to do, ask is it realistic? It would be realistic for someone to go up steps slower than going down." Moved to session 1b as DEMO-EFFORT2 (the rules: a metre down costs nothing; a trip back needs its own time, since today it uses the way out's time: `live_fish.gd` `_send`).
- The new pace (v1.611) is for everybody who carries goods: families, porters, children, mules and carts. Errands (water, shopping) always walked at one speed by the metre.
