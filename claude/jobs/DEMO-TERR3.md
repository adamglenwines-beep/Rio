# DEMO-TERR3

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** ✅ done, v1.625: flat fields with no wall, looser walls, crops about 15 to 20% less. Four questions for Adam.
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 4 Rules, order 4
- **Version run:** v1.625

## Adam's words (Details)

Probs need to loosen terrace restriction for growing crops AND make crops less productive

## Notes to self / Adam to do

Decide how much looser, and how much less the crops give.

## What Claude found / how to do it

Claude should show numbers first: how much of Manarola can be planted today, and what a terrace feeds.

## Done when

Numbers agreed. A terrace is easier to plant, and food is not too easy.

## Adam's later words (3 Jan 2027)

"Real cinque terre regions have a lot of terraces. Add in also, regions that are flat enough and fertile don't need terraces (eg up from manarola is an area that's pretty flat and suitable for lemons, but currently game only allows lemons behind a terrace, which isn't realistic". He left the design to Claude ("you decide").

## Numbers: before and after (measured 3 Jan 2027)

Measured on Manarola's bare land (no town on it) with `godot --headless --path godot -s tests/qa/terrace_share.gd`: every square metre 1.2 m or more above the sea (105,309 m²) is counted once. "Can be terraced" = a wall of some height may stand on its height line below it (the very rule of a click, `Terraces.may_lines`). Vines grow on 9,517 m² of Manarola at all and lemons on 8,243 m² (the island's own fertile patches); olives grow nowhere on Manarola.

| | Before (v1.620) | After (this branch) |
|---|---|---|
| Land that can be terraced | 29,271 m² (27.8%) | 41,093 m² (39.0%) |
| Land that can be a flat field (no wall) | none: lemons only behind a wall | 3,208 m² (3.0%) |
| Terraced or flat field | 29,271 m² (27.8%) | 42,868 m² (40.7%) |
| Where vines grow: can be planted | 5,878 m² (62% of their ground) | 7,000 m² (74%) |
| Where lemons grow: can be planted | 3,701 m² (45% of their ground) | 5,702 m² (69%), 1,776 m² of it as flat fields |
| A typical wall of 20 m | flat ground about 4.0 m deep, about 81 m² | the same |
| One grower family beside its trees (within 20 m) | lemons or oil 6 a sunrise (96 a year), wine 8 (128 a year) | lemons or oil 5 (80 a year), wine 7 (112 a year) |
| The same 45 m away | lemons or oil 5, wine 6 | lemons or oil 4, wine 5 |
| The same at 70 m, the furthest | lemons or oil 3, wine 4 | lemons or oil 3, wine 3 |

What one terrace feeds: a crate a sunrise feeds one family (the grower's own family included), and a year is 16 sunrises. A terrace does not limit how many families work on it: every grower family within 70 m of it works there once it has 40 m² of free ground where its crop grows. So one typical terrace of 81 m² with two lemon grower families beside it fed 12 families a sunrise (192 crates a year) before, and feeds 10 (160 a year) now. On yellow ground it is half.

Why the rest of Manarola cannot be terraced, after the change: the cliffs' rock 50,531 m², bends, too short a stretch or between lines 10,116 m², the woods 1,254 m², the quarry 376 m², the clay pit 142 m², springs 20 m². Before: rock 61,817 m², the others about the same.

## What was changed (Claude's picks, with reasons)

1. **Terraces may go in more places** (data/terraces.json, limits):
   - rock_from 60 to 128 and rock_clear 1 m to 0: a wall may now stand on the thin edge of the cliffs' rock (where the rock covers up to half of the ground) and right beside it. The rock was by far the biggest limit: it covers most of Manarola's hill steeper than about 40 degrees, and the real Manarola is terraced almost to the top.
   - least_long 6 m to 4 m: short walls in broken ground, as the real ones often are.
   - turn 60 to 75 degrees: walls can follow the hill round sharper bends.
   - spring_clear 3 m to 2 m.
   - Left as they were: the woods, the quarry and the clay pit (their trades need them), the distance from the sea, how deep a flat may be.
2. **Flat fields, no wall** (new scripts/flat_fields.gd; numbers in data/terraces.json, fields). In the Terraces tool (key I), choose Lemons, Vines or Olives, then one click on flat ground sows a field: every square metre within 7 m of the click that is flat enough, where the crop grows and that the town has not taken (about 150 m² when all of it fits; it needs 40 m², as a terrace does). Planting is free. It grows, bears and is worked exactly like a planted terrace (young trees bear after a year, half a harvest on yellow ground, grower families within 70 m). The Delete button then a click on the field deletes it. Lemon and olive trees stand on it in rows, vines in rows too.
   - Flat enough = the ground rises less than 0.18 m for each metre (about 10 degrees), evened out over 1.5 m. From the game's own numbers: between two rows of lemon trees (3.6 m apart) the ground then rises less than 0.7 m, the smallest step the game counts as a wall; and from 0.11 (2.4 m / 21 m, where the game already says "too gentle for a wall") up to 0.18 both a wall and a field may be chosen, so no ground falls between the two.
   - On a slope the tool works as before: two clicks for a wall.
3. **Crops give less** (data/trades.json): lemon grower and olive grower 6 to 5 families beside their trees, winemaker 8 to 7 beside and 4 to 3 at 70 m. Over the 20 to 70 m a grower may live from his trees that is 15 to 20 percent less (tested). Claude's pick: a whole family less at the best spot is the smallest step the numbers allow.

## What was checked, and how

- New rule test tests/flat_fields_test.gd (27 checks, all pass): the flatness limit and why, where a field may and may not go (slope, rock, sea, no crop, red ground, the town, another field), it bears nothing in its first year and then as a terrace does, a lemon grower beside it works there, saved and read again, a save with no fields reads with none, deleted.
- Tests run and passed: terraces, fertility, terrace_crops, grow, trades, why_go, terrace_work, terrace_height, terrace_ground, olive_press, first_cause, flat_fields.
- Three old checks were changed to the new rules, and why: terraces_test "no turn of more than 60 degrees" now reads the limit from the data; terraces_test "and red is red" allows 8 in 100 red spots where a wall could begin (was 5: the looser rock edge cuts the height lines into more pieces, and the last half metre of each is red on purpose); fertility_test "its families get half" rounds as the rule does (5 / 2 = 2.5, 3 families); fertility_test "room near each spring": where under 24 m of wall can stand near a spring (one spring on Gorgona now), none of it has to be green.
- The game itself (tests/qa/flat_field_play.gd): a save made in v1.620 opened, a flat field of lemons was sown by the tool's own click, the game was saved and opened again, and the field came back as it was. No script errors.

## What is not proved

- How walls look on the thin edge of the rock: no picture was taken (no window here). Walls may cut into the edge of the rock skin in places.
- Vines on a flat field are drawn with the terrace vines' own pieces; not seen in a picture.
- Nothing shows the field's outline before the click: the trees (or vines) appear after it. A flat field has no card of its own yet (a click on it in the Terraces tool does nothing); it is deleted with Delete.
- A house built on a flat field later hides the trees under it but the field keeps its ground and its harvest (a terrace gives that ground up). Sowing leaves out what the town already stands on.
- The fresh-start scripted game on Manarola (tools/run/fresh_start.sh) was not run.

## Questions for Adam

1. Most of Manarola's steep hill is drawn as cliff rock, and a terrace cannot stand on rock; that is why even after this only about 40% of the land can be terraced. Should the rock be drawn only on the really steep parts (a look job, the cliffs' skin made again), so that terraces can climb the hill as in the real Manarola?
2. Vines grow on only 9% of Manarola and lemons on 8% (the island's fertile patches, Claude's picks in December). Should they be larger?
3. A terrace feeds as many grower families as live within 70 m of it, however small it is. Should a terrace (and a flat field) only take so many families for its size, for example one family for every 40 m²?
4. Is 15 to 20 percent less enough, or should crops give less still?

## To test next week

1. Start again on Manarola (Menu, the Manarola button). Press I (Terraces), click Lemons: the green and yellow ground shows where lemons grow. Click once on flat green ground up the valley: a flat field of lemon trees is sown at once, with no wall. The message says how big it is and when it bears.
2. On a slope, with Lemons still chosen, click twice along the hill: a terrace wall, as before.
3. Look at the steep hill near the rock: cream lines should now reach higher and further than before. Build a wall on the edge of the rock and say whether it looks wrong.
4. Make a house near the flat field a lemon grower family (Functions): after a year (16 sunrises) it brings lemons. Its card should say it feeds 5 families (was 6).
5. In the Terraces tool, click Delete, then click the flat field: it is deleted.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 3 Jan 2027: measured, built on branch claude/demo-terr3 (flat fields, looser limits, smaller harvests), tests pass. Not yet published.
