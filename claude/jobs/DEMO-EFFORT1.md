# DEMO-EFFORT1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Ready
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 1 Faults, order 2
- **Version run:** not yet

## Adam's words (Details)

Appears walkers calculate difficulty of entire walk, rather than sections (so if walk is difficult in 5% of route, they walk at that pace for entire route). See save EFFORT.save, in which a Fishing Family walked very very very slowly in piazza while other families overtook them. They should walk relative to where they are (and especially not have penalty applied if walking downhill)

## What Claude found / how to do it

Your diagnosis looks right. The code sets a trip's time from the whole route, then draws the walker at one even pace (live_view.gd, new_time.gd). Fix the pace along the way, keep the arrival time. Separately check what downhill costs. Save: EFFORT1.save.

## Done when

Walkers go at normal pace on the piazza, slow only on steep parts, and have no penalty downhill. Goods still arrive on time.

## Saves

- [EFFORT1.save](demo/saves/EFFORT1.save)

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
