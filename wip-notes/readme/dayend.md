- **The game no longer stops for a moment when a day ends.** Since the store house's new rules (v1.510) one picture stood still for 0.2 to 0.3 s each evening, for as long as the town was still finding new ways for its goods.
- Why: at dawn a town plans who carries what where, and looks for each new way. All of that was done in one picture. Now it is done a little in each picture (25 thousandths of a second), while the clock waits at sunrise as before. The first moment of the new day and the look at the families (trades, needs, what follows) are spread out in the same way.
- The clock waits at sunrise about a tenth of a second longer in a town of 270 families (1.0 to 1.4 s in all on the slower machine, before 0.9 to 1.1 s). Everything keeps moving meanwhile.

| The longest picture at the end of a day (thousandths of a second) | before (v1.520) | now |
|---|---|---|
| town of 270 families, day 1 after loading | 291 to 293 | 88 to 97 |
| day 2 | 111 to 120 | 89 to 92 |
| day 3 | 300 to 306 | 85 to 95 |
| town of 630 families, days 1 to 3 (before: v1.517) | 137 to 220 | 70 to 134 |

- **When a way opens** (the last stone of a stair, say) the town plans anew. That look at the plan is spread out in the same way. The 0.38 s measured there was from before v1.517; v1.517 had already taken most of it away.
- A click, a key, saving, New game and 10x in the middle of it are safe: a click or a save does the rest at once, New game throws a half made plan away.
- **Nothing that is counted has changed:** the same goods, coin, families and houses after every day as in v1.520, and the scripted game ends with the same word.
- Numbers: `spread.dawn_ms` in `data/play.json`.
- **Checks:** `tests/qa/day_end.gd` (new): `--what=times` measures the end of the day, `--what=same` gives one word a day for all a saved game holds; `--do=save`, `click`, `speed` or `new` does that in the middle, `--noon` does it at midday instead.
