# DEMO-NUMBERS1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Ready
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 1 Faults, order 3
- **Version run:** v1.613 (done; one question below)

## Adam's words (Details)

See also EFFORT1.save, appears numbers of fish caught and transported and fed to ppl don't match that displayed in tracking

## What Claude found / how to do it

Not confirmed yet. In EFFORT1.save the day 7 record says 12 fish made, but the two fishing houses are listed at 5 each. The families' own 2 may explain the gap. Also compare TERR1.save, where 6 families are marked hungry. Use one source for every screen.

## Done when

Caught, carried, sold, eaten and spoiled add up, and every screen shows the same number.

## Saves

- [EFFORT1.save](demo/saves/EFFORT1.save)
- [TERR1.save](demo/saves/TERR1.save)

## Log

- 2 Jan 2027: put in the repo from the sheet.
- 2 Jan 2027, **v1.613.** Made to happen in EFFORT1.save (three days ticked, numbers read each dawn). The day's sum was right and still is: caught 12 = the fishers' own 2 + 8 at their doors (6 sold, 2 left and spoiled) + 2 carried to stall:2; records: made 12, bought 8, eaten 2, spoiled 2. The rest did not follow it:
  1. Families who had bought at a fisher's door also shopped at the stall and took its 2 crates, so zone:4:2 and zone:4:3, whom the sum sent there, were hungry every day from the second (`field_live.gd`, fish shoppers). Now left out of the fish shoppers.
  2. zone:11:1's door took all its spare fish, so it got no trip and its family's own meal never landed; it dropped off the fed list (`trades.gd`, the trips). Now it keeps a trip of 0 for its own table, as when it rests.
  3. "Who made" (makers) left out the families' own share: 10 against 12; the map said "makes 5 a day". Now 12 and "makes 6 a day".
  4. House cards gave firewood as the source of food ("a woodcutter's door", "the wood store", in TERR1 too). Now only foods count.
  5. The map's door mark showed only what sold. Now "3 sold at the door, 2 left there" (words in `data/track.json`).
  After: all 10 families fed every day, no hungry marks. TERR1.save: no door sales there; its 6 hungry families are hungry in the save itself and are all fed from the second dawn after loading, on v1.612 already, so that could not be made to happen on this version (the save was probably made by an older one); only the wood-store wording showed, now mended.
  Not changed: LiveFish's own running tally (count) adds up every good landed (fish, firewood, wood, stone), so it goes up 13 a day; no screen reads it.
  Checked: 2 new checks in `quiet_own_test.gd` (fail on the old code); 40 rule tests pass; the whole suite not run here (GitHub runs it at the push). Read without a window: not seen on screen or on Adam's PC; the stall card not read on its own.
- **Question for Adam (not built):** fish bought at a fisher's door is only in the day's sum: nobody is seen carrying it, and the buyer's larder stays empty, though the buyer counts as fed. Should door buyers walk to the fisher's door and carry their fish home?
