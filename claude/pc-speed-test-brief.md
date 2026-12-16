# Speed tests on Adam's PC: the brief (17 Dec 2026)

For a Claude session running on Adam's Windows PC. **Measure and report only. Fix nothing.** A cloud Code run does the fixes
(chunks F1 to F4 in `claude/plot-drawing-plan.md`) and will read your report. It has no graphics card and no copy of his late save,
so only you can answer these questions.

Adam is not a developer. Talk to him in plain, short sentences.

## Safety
- Make a **fresh clone** of `https://github.com/adamglenwines-beep/Rio` (branch `godot-v1`) in a new folder of its own. Never test in his own copy.
- **Before the first start**, change `config/name` in your copy's `godot/project.godot` to `Borgo Speed Test`. The game's saves are kept by
  that name, so this gives your copy its own folder: `%APPDATA%\Godot\app_userdata\Borgo Speed Test`.
- Copy his Slot 1 save and his freeze logs **from** `%APPDATA%\Godot\app_userdata\Borgo Godot Test` (`saves`, `freeze_logs`). Only read
  there. Never write to, rename or delete anything in it.
- If his own game is open, ask him to close it: two copies at once spoil the timings. Close only programs you started.
- Use the Godot version he already plays with (the project is 4.7). Do not install anything without asking.

## What is already known
Read last night's `slowdown findings 2026-12-17.md` on his PC (ask him where it is if you can't find it), `claude/speed-review.md`,
and the Speed part of `claude/plot-drawing-plan.md`. Do not measure those things again except where asked below.

One trap: do not move the clock a whole day at once. Families then arrive in the same moment and the town is rebuilt three times. Set the
clock just short of rent day and let one normal step pass.

## The questions, most important first

**1. Why is this PC so much slower than the cloud?** The families' day took about 0.26 s in the cloud with 117 families, and 2.3 s here
with 100. Find out which of these it is:
   - *The same test on both.* The branch `scratch/speed-review` has the cloud's own stop-watch. In a second fresh clone of that branch
     (with the name changed there too), run, without a window:
     `<godot> --headless --path godot -- --play --freshstart --freshquiet --freshdays=25 --speedreview --speedtowns=2`
     Compare with `docs/progress/speed-review/day25-two-towns.txt` (a day's rebuild there: 538 ms). If yours is close, the PC is fine and it is
     the save or the newer version. If it is several times slower, it is the PC or how Godot is run.
   - *How the game is started.* Time the same end of day on his save: from the Godot editor with the play button (the way Adam
     plays, if that is how; ask him), straight from the Godot program with no editor, and without a window.
   - *The save.* Time the end of day on his save with the newest version, and on a fresh scripted town with about as many families. Note
     how many towns, houses, lanes, buildings and boats his save has.
   - *The PC.* Processor, memory, graphics card, Windows power mode, whether anything else was busy, and whether the clock speed drops
     while the game is frozen.

**2. On how many days does nothing visible change?** Play his save on for at least 30 game days (`fast` is fine). For each day write
down whether any of these changed: houses, levels, scaffolding, functions, lanes, buildings, the look of the piazza or lanes, boats and
routes. Give the count for each, and how many days had none at all.

**3. What inside "the families' day" is slow?** Put stop-watches in your copy: `Trades.work` for each town, `Households.evaluate` (called twice
in `step`), `house_efforts`, `Play.settle`, the panels, live fish. Also split "buildings" into `_draw_boats`, `_draw_works` and `services_changed`.

**4. Are there stutters that are not rebuilds?** Start the game, load the save, fly round the town and islands for a few minutes, then do
the same flight again. Frames over 50 ms on the first flight but not the second are graphics warm-up. Say when they come and how long.
Give the usual frame time close up and from far off, and the graphics card's own time.

**5. What do his own freeze logs say?** From the copies: total time frozen against time played for each session, and the worst causes.
Keep test runs out of these sums; the earlier test town may have written logs into the same folder.

Do each timing at least three times and give all the numbers. Say plainly what you could not measure. If a question won't give way after
about three real tries, write down what you tried and go on.

## The report
`docs/progress/pc-speed/report.md`: first a short answer in plain words, then one table for each question, then what you would change in the
order of F1 to F4 and why. Put raw logs beside it, and a copy of the Slot 1 save as `docs/progress/pc-speed/late.save`, so the cloud can test
with it (Adam's start message says whether he agrees; the repo is public; leave it out if it is over 20 MB).

Put these **new files only** on a new branch called `pc-speed` and push it. Change no game code on it and do not touch `godot-v1` or `main`.
If you can't push from this PC, leave the folder on his Desktop and tell him to drop `report.md` into his Rio project chat.

At the end, tell Adam the main answer in five short sentences or fewer.
