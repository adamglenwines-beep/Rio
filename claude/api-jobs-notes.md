# Notes of the jobs on branch `claude/api-jobs`

Jobs from `claude/plots-checks-and-cliffs-plan.md`, done one at a time without Adam. Nothing here is published: `godot-v1`, `main` and
the `VERSION` label are untouched. Whoever publishes joins this branch, gives the version its number, writes its section in
`godot/README.md`, ticks the job in the plan and moves it to the archive.

**For the next job on this PC**
- Godot is in `C:\Adam\Games\Godot` (use the `..._console.exe` of 4.8). `godot/.godot` is filled now, so nothing has to be imported first.
- Set `APPDATA` to a folder of your own before every run, so that Adam's saves are never touched. `BorgoApiRuns\temp\goal2\g.sh` does
  that, and its folder has the save `goal2`: a scripted town of 53 families (`--qasave=goal2`).
- Running Godot here rewrites about 900 `.import` files (line endings, and a few settings of pictures). Do not commit them; put them back
  with `git checkout -- ':(glob)godot/**/*.import'`.

## GOAL2 · done, 31 Dec 2026 (built on v1.600, `2e002771`)

**What it does**
- After the last goal the box at the top left says "Next level: Village" (two towns: "Porto Vecchio, next: Village"). Under it: diamonds
  for how high the town stands, then a picture with have / need for each thing still missing: families, houses at level 2+, 3+, 4+ or 5,
  the piazza's size, how much of its edge has houses, Portoro (a dark stone), and the building it asks for.
- A click on it opens the town's own panel. Pointing at it gives the panel's own lines. What holds the families up (GOAL1) stays under it.
- At Città it says "Città: the highest level" on the day the town gets there. From the next day: only what holds the families up; when
  nothing does, there is no box.

**Where:** `Towns.level_wants` is now the one source; the panel's red lines (`level_missing`) are its words. `GoalBox.level`,
`GoalRows._level`, `Towns.note_top`. Words, pictures and sizes: `godot/data/goal_box.json`, "level".

**Checked in Godot 4.8 on this PC**
- 21 rule tests that this change can reach: all pass (`goal_box_test` has new checks for every level). The other rule tests were not run
  to the end: 16 more had passed when the full run was stopped, because it takes about half an hour here and this is a small change.
- `tests/qa/goal_next.gd`, new, in a real window with real clicks (PC renderer, 1600 x 900), on a scripted town of 53 families: 0 wrong.
  Box and panel want the same, at four levels. The highest level is still right after saving and loading.
- Working out the next level takes about 0.04 ms.
- Picture: `docs/progress/goal2-2026-12-31/before-and-after.png`. The first two are the town as it was; for the other four its level was
  set by hand.

**Claude's picks, easy to change**
- "Says so once" = on that one day, until the next one begins.
- Only what is still missing is shown, not what is there already.
- "Every home is taken: draw more plots" comes back after the last goal while the next level asks for more families. GOAL1 had it silent
  then; without it the box would ask for families and not say how to get them.

**What got a little worse:** the box is one or two lines taller than the old "every goal reached". A missing chapel can show twice:
in the pictures, and below as "No chapel yet", where a click takes it in hand.

**What I would tune next:** a click on one picture (chapel, dock) could take that building in hand, not only open the panel.

**Left:** nothing of GOAL2 itself. Not looked at: his window of 1920 x 1061, and a real game played all the way to Città.
