# DEMO-VEG

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** ✅ done, v1.622: a plot helps 1 to 3 nearby houses with one kind of food. Three questions for Adam.
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 4 Rules, order 5
- **Version run:** v1.622

## Adam's words (Details)

Veg plots remove the need for 1 food from nearby houses (limited by plot size)

## Notes to self / Adam to do

Decide how many houses one plot helps.

## What Claude found / how to do it

Simple version: a plot takes 1 food need from nearby houses, limited by its size. Check what the earlier vegetable job (VEG1) left in the game.

## Done when

The numbers are agreed, and food still matters in a town with plots.

## What was built (3 Jan 2027)

Adam's words now: "should only help houses close by, not too generous just a little boost like manor lords chicken coops". He left the numbers to us.

**What VEG1 (v1.600) already had:** every vegetable plot of "Fill a gap" and the garden of the country cottage (cistern and garden) is a garden (`data/gardens.json`, `scripts/gardens.gd`). The nearest home tends it and eats its crates of vegetables (one crate a sunrise for every 60 m², two at most, half in winter); the rest goes to the lemon stall. Vegetables are already one of the foods.

**The new rule:** a tended plot stands for one kind of food, vegetables, for the families of the houses nearest to it.
- It meets a kind in the needs "two kinds of food" (level 2) and "three kinds of food" (level 3 and up). Why this need: level 1's need "food" means being fed at all. If a plot met that, a family could live without eating, which is far too generous. Counting it as one kind keeps food important: every helped family still eats one crate a sunrise from its larder, a level-2 house needs one kind of its own, and a level-3 house still needs two.
- Vegetables count once: a family that also ate vegetables from a stall gets nothing extra.
- It counts only beside something the family ate. A family that ate nothing has nothing.
- A house is helped by one plot only, the nearest first. A plot nobody tends (for example, an empty cottage) helps nobody.

**Numbers** (`data/gardens.json`, `help`, with an "about" line):
1. `reach_m` 25: from the middle of the plot to the house, as the crow flies. That is the houses along the same lane, or one terrace up or down. VEG1's tending reach is 60 m, so a helped house is always near enough that somebody tends the plot.
2. `climb` 3: each metre higher or lower counts as 3 m more. This is the same as VEG1's climb for who tends a garden, so "near" means the same thing in both. (The climb for needs in `households.json` is 8, but that counts a walk there and back.)
3. `each_m2` 40 and `most` 3: one house for every 40 m² of plot, at least 1 and at most 3. VEG1's harvest stops growing at 120 m² (60 m² × 2 crates), and 120 m² is exactly where a plot reaches 3 houses. So a bigger plot gives nothing more.
4. `on` true: turns the whole rule off (false = as before).

**Claude's picks:**
- The plot helps every family in a helped house (a house is the unit Adam named).
- It helps all year. The winter half-harvest does not change it.
- The tending house counts too when it is among the nearest (as a Manor Lords coop helps its own house).
- The distance is measured from the plot's middle, not from its nearest edge.

**On screen (pictures):**
- House card: the food circle the plot fills shows the vegetables picture, with a small vegetables picture beside it. Hovering over it shows "A vegetable plot near: one kind of food". Its pop-up says the same, with the picture.
- The plot's card (click the plot): a house picture with "2/3", meaning it helps 2 houses of the 3 it could. Hovering over that line shows "Houses near that count it as one kind of food". The cottage's card shows the same line for its garden.
- The house card's "next level" list counts the plot as one kind when it judges whether two or three kinds are in reach.
- The "why not met" reason (first_cause) counts the plot as one of the foods the family can have.

**Files:** `godot/data/gardens.json`, `godot/scripts/gardens.gd`, `godot/scripts/field/field_daily.gd` (the daily count of kinds), `godot/scripts/first_cause.gd`, `godot/scripts/cards/home_facts.gd`, `godot/scripts/cards/home_card.gd`, `godot/scripts/field/field_cards.gd`, `godot/tests/gardens_test.gd` (section 5), `DESIGN.md`.

**Checked:** `gardens_test` (31 checks, all passed; 15 of them are new): the houses it helps by size, reach, climb, empty houses, other towns, one plot to a house, untended plots, vegetables counted once, and three kinds still needing two of the family's own. Also passed: `first_cause_test`, `house_facts_test`, `households_test`, `why_go_test`, `one_day_test`, `food_panel_test`, `upgrades_test`, and the fresh-start game (see the report).

**Not proved:** nothing was seen on screen. No picture was taken of the house card or the plot card. Nothing was measured in a real town: how many houses a town's plots help, and how much easier level 2 becomes. Saves: nothing new is saved (the help is worked out again from the plots), so a v1.620 save should load as before, but this was not tried.

## Questions for Adam

1. A helped level-2 house needs only one kind of food from the stalls. Is that the "little boost" you meant, or too much? A smaller choice would be to help level 3 and up only.
2. Should a level-1 house (which needs only "food") get anything from a plot? At the moment it gets nothing.
3. Should the family that tends a plot always count as one of its houses, even when another house is nearer?

## To test next week

1. Fill a gap next to a few houses with a vegetable plot (Build, Fill a gap, Vegetable plot). Wait for a sunrise.
2. Click the plot. Look for the house picture with a number like "2/3" under "Tended by".
3. Click a house right beside the plot. In its food circles, look for the vegetables picture with a small vegetables picture next to it. Hover over it.
4. Click a house about 40 m away. It should have no small vegetables picture.
5. Check that a level-2 house beside the plot meets "two kinds of food" with only fish at its stalls.

## Log

- 3 Jan 2027: built (DEMO-VEG), on branch claude/demo-veg.

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
