# DEMO-LOGI

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Ready
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 1 Faults, order 4
- **Version run:** v1.612 (lemons done; questions below)

## Adam's words (Details)

Appears lemon harvesters carry lemons from the terraces, to their homes, then to the storehouse? They should carry from point of harvest to point of delivery

## What Claude found / how to do it

Not confirmed yet. Watch a lemon family in a test town first. If true, carry straight from the terrace to where it is going. Check vines and olives too.

## Done when

Harvest goes from the terrace to the stall or store without a stop at home.

## Log

- 2 Jan 2027: put in the repo from the sheet.
- 2 Jan 2027, **v1.612.** Made to happen: no save had lemons to watch, so a test town (the scripted game's NEWFISH, day 8) got its lemon terrace full grown and a lemon stall. Before: the crates were laid at the grower's house at 9.69 h whether picked or not; at 9.93 h the family carried 3 + 1 from the house to the stall, while the picker was still on the terrace; he walked home with 5 at about 11.6 h. So lemons went terrace, home, stall, as Adam saw.
  Cause: `field_live.gd` `_live_plan_foods` starts every food's crates at the maker's house at a fixed hour; `movers.gd` `Movers.day` has the picker always walk home with the day's lemons.
  Mended (switch `gather.json` `straight`, lemons only): the crates lie at the picker's spot when the picking is done (`Gather.done_hour`), the family carries them from there; the picker's trip ends at the trees; the map line runs terrace to stall or store; the card says "From: the lemon terraces".
  Checked: after, terrace to stall (leave 10.95 h, there 14.01 h) and terrace to store house (10.95 to 12.66 h); 5 new checks in `gather_test.gd`; tests gather, one_day, rounds, market, food_panel, goods_destination, track, live_arrows, own_food, terrace_crops, walker, live_fish, live_goods, who_carries pass. Without a window: not seen on screen or on Adam's PC.
  Vines and olives: nobody walks to them to pick (gather.json has lemons, cheese and salt). Wine and oil are made at the maker's house and go from there to the store, so no stop at home. Read in the code; a winemaker could not be made to work in the test town in three tries.
  Not proved: the hand-over (the picker goes from view at the terrace as the family sets out from there); a lane much longer than the straight line could make the picker late.
- **Questions for Adam (not built):**
  1. After the last load the family walks back to the terrace and goes from view there, as fishers go back to their boat. Before, they walked back to the house. Should they walk home from the stall or store instead?
  2. Salt from the salt pans has the same fault (picked, carried home, then to the store). Should it go straight too?
  3. Cheese also goes home first. It is made at home, so is that right, or should it go straight too?
  4. Vines and olives: should pickers be seen at those terraces at all? Today wine and oil just appear at the house where they are made. That would be something new.

## Adam's answers (2 Jan 2027, 9:30 PM), his words
- "Salt flag for now only": salt keeps going home first; flagged here, nothing built.
- Cheese (goes home first, as it is made at home): "Cheese yes". It stays as it is.
- "Terrace food should be picked at the terrace. For now, search for free animations online that w can use. You may even have one already in the github": a job of its own, [DEMO-TERRPICK](DEMO-TERRPICK.md).
- Still open: after the last load, should the lemon family walk home from the stall or store, not back to the terrace?
