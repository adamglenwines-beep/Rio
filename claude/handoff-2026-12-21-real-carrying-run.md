# Handoff: the real carrying run (21 to 22 Dec 2026)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

Brief: `claude/real-carrying-plan.md`: RC1 to RC6 are done (RC0 is skipped, as Adam asked). **Live: v1.304 · Real carrying: fish
only, mules on a leg, a card for each carrier.** https://adamglenwines-beep.github.io/Rio/godot-web/ (Ctrl+F5 if an older
label shows). Real carrying is **on** (Test tools "Real carrying"; `--norealcarry`); off = v1.297's rules.

**If you played v1.298 to v1.303:** they were not right. Every food was carried live, not only fish; the store house's mules
were still acted out a second time, with no number; and the town grew too fast for its food. v1.304 mends all three.

## What was done
| version | chunk | what |
|---|---|---|
| v1.298 | RC1 | one walking speed for rules and pictures (1.4 m/s; mule 2.1, cart 2.45); the 12 minute day (9 light, 3 night); seasons; "Night: looks only"; anchovy boats leave mid-night; fish spoils at 22:00 the day after landing |
| v1.299 | RC2 | loads 1, 3, 12, 36; boats 24, 72, 144 on every kind of trip; the fisher and a child carry |
| v1.300 | RC3 | the carriers the rules move are the ones drawn |
| v1.301 | RC4 | "Deliver to" on a fishing house |
| v1.302 | RC5 | no white 0s, no numbers on shoppers, no larder marks |
| v1.303 | RC1, RC2 | the "fastest" (x10) speed; stone takes 2 spaces in boats |
| v1.304 | all | fish only; walking figures, and the walk home; mules on a leg; one rule for who goes on every leg; the carrier's card; all food on the map and in the graph; everyone home at night; the balance of arrivals |

## The numbers
- **Fresh start:** PASS on (92 of 92 steps, 113 days) and off (100 days, the same milestones and coin as before the run).
- **Test towns, 30 sunrises:** the three sensible ones feed everyone and spoil nothing; the badly laid out one feeds 260 of 750.
  Three-town game: 97 of 99 families fed; the two are last in line in
  Porto Vecchio, whose four boats land just what its families need: one more fishing house there would feed them.
- **First fish at a stall:** through the store house 13:23 (with mules 12:59); straight to the stall 10:35 (with mules 10:19).
- **End of a sunrise** (cloud, same save, in turns): on 344 and 396 ms; off 416 and 427 ms. The game's own step between is under 1 ms.
- **x10:** 7.0 ms a frame on average, 23 ms at worst (cloud, nothing drawn; your PC's drawing is what counts there).
- Every number changed is in `TUNING.md`, with the old one.

## Claude's picks (say if you want any of them different)
- Mule 2.1 and cart 2.45 m/s (their old ratio to a person).
- 24 even clock hours with the night running three times faster. The other way: even hours, dawn 04:30, dusk 22:30.
- On the boat leg the fisher and **one** child carry (your two-family example needs exactly that).
- "Nothing more is coming" looks one hour ahead for boats. From 17:15 anyone may leave part full.
- With a mule on a leg, the family (or the porters) does not carry that leg at all.
- Families who already get another food leave the stall's fish to those with nothing else until noon.
- After the first four families, the wait for the next is 3.4 times longer, as the day is, so the town grows as fast **for each
  sunrise** as it did. In real minutes it is slower: that is what x4 and x10 are for.
- The water walks, the sellers and the other store runs moved earlier so that everyone is home by about 20:00.
- In the all-food graph the families that want food are counted once, not once for each food.

## What got worse, or is still open
- A game takes 3.4 times longer in real minutes at x1. That is the point of the longer day, but it is a big change of feel.
- The other goods are still acted out from the daily sum (their runs now show numbers). They come next, one good at a time.
- Goods landed by boat routes, and the fish they bring, are still added by the daily sum, not carried up from the dock.
- `godot-web/index.pck` is 94.8 MB; GitHub's limit is 104.9 MB. A few more texture sets would reach it.
- `tests/sea_sets_test.gd` fails, as it did at v1.297 (the sea's swell, nothing to do with this run).

- The switch and "Night: looks only" can be pressed in mid-game; a day in progress keeps its hour.

## Questions for you
1. Does the walk look right?  [ ] yes  [ ] too slow  [ ] too fast
2. Is 9 minutes of day and 3 of night right?  [ ] yes  [ ] change: ____
3. Is the night dead or fine?  [ ] fine  [ ] too dead
4. Did you see both trips from a gozzo?  [ ] yes  [ ] no
5. Is the mule's number clear?  [ ] yes  [ ] no
6. Did the delivery choices do what you expected?  [ ] yes  [ ] no: ____
7. Does x10 run smoothly on your PC?  [ ] yes  [ ] stutters

**To try the mule:** build a stable, click a fishing house, and press **+** at "Mules locked here".

**To record a clip on your PC:** click the game, then press **Windows + Alt + R** to start, and the same again to stop. It is saved
in Videos, Captures. (The Snipping Tool cannot record video.)
