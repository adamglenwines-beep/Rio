# Speed test round 2: v1.235 / v1.241 / v1.271 (19 Dec 2026)

Same test as `rio-test/docs/progress/pc-speed/report.md`: Adam's late save (day 905, 4 towns, 99 families, 65 houses,
21 lanes, 50 buildings), Godot 4.7.2 program in its own window, the clock set just short of rent day, one normal step, 3 days.
Measuring only; test copies in `v2/v1241` and `v2/v1271`, named "Borgo Speed Test". Logs in `v2/out`.

## End of day (ms): day 1 / day 2 (two rebuilds) / day 3

| Version | Run 1 | Run 2 | Run 3 |
|---|---|---|---|
| v1.235 (17 Dec report) | 7,524 / 14,092 / 7,189 | | |
| v1.241 (speed fixes F1–F4 only) | 3,055 / 5,286 / 2,625 | 2,776 / 4,692 / 2,379 | 2,793 / 4,875 / 2,354 |
| v1.271 (newest) | 2,749 / 4,746 / 2,392 | 2,754 / 4,871 / 2,416 | 2,858 / 4,713 / 2,408 |

The families' day alone: 2,508 ms on v1.235; about 1,210–1,260 ms on v1.271.

## In plain words
- The speed fixes (v1.241) made an ordinary end of day about **2.7 times faster**: from about 7.3 s to about 2.6 s.
- The 30 versions since (to v1.271) **kept that speed**: they are the same or a hair faster. Nothing new slowed it down.
- An end of day still freezes the game for about 2.5 s on this PC (about 4.8 s on a day with two rebuilds). Better, not gone.

## What I could not measure / caveats
- v1.241 and v1.271 copies have the stop-watches in main.gd, households.gd and freeze_log.gd only. plot_field.gd kept
  its own newer timing code, so the finer "Q3" splits there are missing (the totals are not affected).
- Another Godot program (probably Adam's editor) was open during the runs; idle, but it may add a little noise.
- Godot crashes when the test quits (after the numbers are written); harmless.
- Only the end-of-day timing (question 1) was repeated, not questions 2–5 of the brief.
