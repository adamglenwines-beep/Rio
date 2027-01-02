# DEMO-INFO

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** ✅ done, v1.620 (a look: Adam judges; two questions)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 2 Screens, order 3
- **Version run:** v1.620

## Adam's words (Details)

House card info has lots of good info, but a lot of this needs to be discovered by hovering over - need to be able to see this more easily

## Notes to self / Adam to do

Look at the first version and say what to change.

## What Claude found / how to do it

Bring the most useful hover facts onto the card. Pictures and icons first, few words. Do not show everything at once.

## Done when

The main needs and problems are readable without hovering.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027 (session 2, helper): built the first version. Not yet published; the lead joins it.

## What was built

Three things from the hover boxes now stand on the house card itself (scripts/cards/home_card.gd; numbers and words in data/cards.json, house.facts and house words):

1. **Chips on the house picture, top left:** people (family icon and a number), tax (coin and +n, gold), and the walk to work (the work's icon and its pace: Quick green, Fair amber, Slow or Too far or No way red; Idle red). Only where families live; a house that works at home shows no walk chip.
2. **Where each need comes from, and how far,** as a small line under its name, for example "Well · 40 m". Red when there is no way or the walk is longer than the need allows. Only where the line has nothing else to say (a missing need keeps its red "why" line), and not on the crowded cards of big houses (more than 6 lines of needs).
3. **Under the upgrade bar: what is still short, each as its picture and have/need** in red, for example "stone 0/4". At most 2, the rest as +n. The bar keeps its red cross. A house being built up and waiting for goods shows what has still to come the same way, in amber.

Everything else stays in the hover boxes, as before.

## What was checked, and how

- Pictures (gl_compatibility in the cloud, not the PC renderer): `docs/progress/demo-session2/info-before-after.jpg` (a poor fishing house, before and after) and `info-four-cards.jpg` (a poor house, one being built up, a level 2 house, a house nobody lives in). EFFORT1.save (a copy in a test folder) has only level 1 houses and none being built, so the level 2 house and the works were laid over the save's houses by the check script (`godot/tests/qa/info_card.gd`), the way tests/qa/house_card.gd already does. Nothing is cut off or overlapping; the card fits.
- A fresh game has no houses, so there is no card to see there.
- Tests: house_facts_test, one_day_test, town_book_test and ui_test pass. tests/qa/house_card.gd (OPEN, ALL, NEEDS, STATES) passes on EFFORT1.save; its NEEDS part wants a level 2 house and stops early on this save (a limit of that script, not of this job).

## Not proved

- How it looks on Adam's PC (Forward+), and on a real level 2 house or a real building site in a played town.
- Whether the distance lines slow a card with many houses; they are worked out only when the card is made anew.

## Questions for Adam

1. Is this the right amount? What else from the hover boxes do you want on the card itself (for example the larder, or what each family lacks)?
2. The walk chip says only the pace ("Quick"). Would you rather see the number, or where they work?
- 2 Jan 2027: published as v1.620.
