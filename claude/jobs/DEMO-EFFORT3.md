# DEMO-EFFORT3

Steps slow everybody down. Adam approved it on 3 Jan 2027. The next step after [DEMO-EFFORT1](DEMO-EFFORT1.md) and [DEMO-EFFORT2](DEMO-EFFORT2.md).

- **Status:** ✅ done, v1.627. Three small things for Adam to say yes or no to
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** the week run, after 2b
- **Version run:** v1.627

## Adam's words

New job: DEMO-EFFORT3, steps slow everybody down. Adam approved it on 3 Jan 2027.
Follow CLAUDE.md, claude/jobs/rules.md and claude/jobs/DEMO-RUN-PLAN.md. First make claude/jobs/DEMO-EFFORT3.md from this text. Only one session may change the game at a time, so wait for any job in hand to finish.

The rule: climbing is slower than going down. Going down costs nothing extra. DEMO-EFFORT1 and DEMO-EFFORT2 did this for carriers.

1. Water carriers, stall sellers and pickers: movers.gd _trip times them by metres only, and the same both ways. Give the way out and the way back their own time, using the same effort numbers as carriers (households.json effort). Draw them slow on the climb and at normal pace on the level and going down.
2. Shoppers: field_live.gd seems to count their climb already, but caps the effort at the shopping reach (minf(be, reach)), so a long climb may be too quick. Measure first. If so, time the real walk and leave the cap out of the timing only.
3. Do not change which wells and stalls are in reach of a house.
4. _trip speeds people up when a walk is too long for the day. Check whether slower climbs make this happen more often, and tell Adam.

Done when: on one hillside, a water carrier, a shopper and a carrier with goods take the same time up the same steps, and all come down at normal pace. Families still get their water and food. Measure before and after with EFFORT1.save, add tests, publish, and give Adam a short list of what to look at.

**Added by Adam two minutes later:** "As for point 3, Do not change which wells and stalls are in reach of a house. Do report: how much would this change on island of manarola as example IF we did change it"

## What was found

- **Water carriers, stall sellers, pickers:** as Adam said. `movers.gd` `_trip` timed them by metres only, the same both ways, and drew them at 1.40 m/s up any flight of steps.
- **Shoppers:** their climb did count (`way_effort`), and they were drawn slow on it. Three faults beside it:
  1. The cap `minf(be, reach)`: measured in four towns (EFFORT1, TERR1, a scripted Manarola town of 29 houses, a scripted Capraia town of 62 houses and 2 towns, 832 ways to a stall). It cuts nobody's walk there. It could, for a family the day's sum feeds from further off than 220, so it is out of the timing now.
  2. Who shops **on the quay** (food no stall sells) walked home in the time of the way down: 34 s for a climb home that takes a carrier 75 s. Mended.
  3. Who fetches **furniture** was slowed going down as much as going up. Mended.

## What was built

1. **One rule for all** (`households.json` effort: 8 for each metre up, 0 for each metre down). Once the heights along a trip are known (`movers_view.gd` `_build`), `Movers.climbs` gives the way out and the way back each its own time by that rule, and fits the trip into the day again (`_fit`). `Movers.along` says where he is: normal pace (1.40 m/s) on the level and going down, slow where it climbs. Everything that asks where somebody is reads the same two times (`go_of`, `home_of`): the figures, the bucket, the count over a picker's head, the sounds, the camera that follows one person.
2. **Shoppers:** `eff` (held to the reach) still decides which stall they choose, as before. `eff_walk` and `eff_home` are the real walks and take the time.
3. **Pickers and v1.626 (TERRPICK):** winemakers and olive growers climb slowly to the terrace, pick their whole time, and walk home with it. **Lemon growers** (their lemons lie at the trees when the picking is done) leave earlier for the climb, from dawn on, so the lemons are ready at the same hour as before. Only where the trees are so high up that dawn is too late are they ready later, 15:00 at the latest (`gather.json` `climb`). In the Capraia town (trees 121 m off, 12.6 m of climb) they leave at dawn, arrive at about 9:30, and pick for 67 seconds where it was 112; the crates and the hour are the same.
4. **Vegetable plots (v1.622):** nothing to fit. Their reach is a distance of 25 m from the plot, not a walk, and nobody walks to them.
5. **Which wells and stalls are in reach of a house: not touched.** `Households.effort` and the limits are as they were (a check in `climb_test.gd` holds them).

## Measured (`tests/qa/effort3_measure.gd`, no window, v1.626 against v1.627)

| One hillside, seconds up / down | Carrier with goods | Shopper | Water carrier before | Water carrier now |
|---|---|---|---|---|
| Manarola, 29 houses, 12.4 m of steps | 98 / 28 | 98 / 28 | 28 / 28 | 98 / 28 |
| EFFORT1.save, the steepest walk to the well, 11.3 m | 93 / 32 | (nobody shops up there) | 28 / 28 | 90 / 33 |

(In EFFORT1 the water carrier stops 2 m before the well, a carrier's way goes to its middle.) Drawn: about 0.35 m/s on the steps, 1.40 m/s down.

**Are people sped up more often to fit the day? No.** Trips sped up, before and after:

| Town | Trips | Sped up before | Sped up now | Longest walk there and back, before and now |
|---|---|---|---|---|
| EFFORT1.save | 21 | 0 | 0 | 57 s, 122 s |
| TERR1.save | 21 | 0 | 0 | 57 s, 122 s |
| Manarola, 29 houses | 62 | 0 | 0 | 94 s, 133 s |
| Capraia, 62 houses | 142 | 0 | 0 | 316 s, 450 s |

It happens only when the walk there and back takes more than 714 s, a whole day and night. Before, that was 500 m away on any ground. Now it is, for example, a house 100 m away and 100 m higher up.
What does change in a large town: 10 of 12 stall sellers are home after 18:30 (7 before), and a winemaker who picks 220 m away leaves at dawn and is home at about 18:50.

**Food and water:** two towns played on from the same save, old and new (Manarola 5 days, Capraia 12 days, 150 families): what is made, sold, eaten and spoiled is the same every day, and nobody more goes hungry (`tests/qa/food_days.gd`). Water is a matter of reach, not of the walk, so every family that had water has it. Whole scripted games: Capraia passes old and new; Manarola ends the same old and new, with the old "coin piles up" both times.

## The report Adam asked for: what if the climb counted differently for what is in reach? (nothing of this is in the game)

**Today** the reach rule does count the climb: a walk is its metres and 8 for each metre of height, **up and down alike**. Limits: 140 for a well, 220 for a stall.
**If it counted as people walk now** (slow up, free down), a trip there and back climbs each metre of height once, so height would count half as much (4 for each metre). Worked out in a test copy (`tests/qa/effort3_reach.gd`):

| Manarola | EFFORT1.save, 10 houses | Scripted town, 29 houses |
|---|---|---|
| Houses that gain a well / a stall | 0 / 0 | 0 / 0 |
| Houses that lose a well / a stall | 0 / 0 | 0 / 0 |
| Houses with no well or no stall in reach, today and then | 0 and 0 | 0 and 0 |
| The farthest walk to the well, today and then (limit 140) | 119 and 81 | 130 and 97 |
| Road with a well in reach, today and then | 89 and 101 of 101 m | 96 and 137 of 153 m |

- No house changes, because the game lets no house be built where no well is in reach.
- **What would change is where new houses may go:** higher up the hill. On a slope like Manarola's steps (1 m up for 3 m along), from about 13 m above the well to about 20 m.
- Nobody would lose anything: the walk can only count for less.
- It is one number in the rules. It would also make hills matter less for the town's shape.

## Claude's picks, for Adam

1. Lemons from very high terraces are ready later in the day, 15:00 at the latest. (Or always at the same hour, with the picker seen picking for a shorter time?)
2. The walk to the feast by the sea in the evening is still at one even pace, up and down: it was not on Adam's list, and everybody's place there is worked out from when they arrive. Should they climb slowly too?
3. Reach left as it is. Should the climb count half for reach, as in the table?

## Saves

- [EFFORT1.save](demo/saves/EFFORT1.save)

## Log

- 3 Jan 2027: made from Adam's two messages.
- 3 Jan 2027, **v1.627.** Built and measured as above. Checked: new `climb_test.gd`, `walker_test.gd` (the drawing and the rules agree for trips with a climb), all 258 rule tests and the 14 stories; the scripted games on Capraia and Manarola. Measured from the rules' and the drawing's own numbers, without a window: **not seen on screen or on Adam's PC.**
