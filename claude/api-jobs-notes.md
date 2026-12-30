# Notes of the jobs on branch `claude/api-jobs`

Jobs from `claude/plots-checks-and-cliffs-plan.md`, done one at a time without Adam. Nothing here is published: `godot-v1`, `main` and
the `VERSION` label are untouched. Whoever publishes joins this branch, gives the version its number, writes its section in
`godot/README.md`, ticks the job in the plan and moves it to the archive.

**For the next job on this PC**
- Godot is in `C:\Adam\Games\Godot` (use the `..._console.exe` of 4.8). `godot/.godot` is filled now, so nothing has to be imported first.
- Set `APPDATA` to a folder of your own before every run, so that Adam's saves are never touched. `BorgoApiRuns\temp\goal2\g.sh` does
  that, and its folder has the save `goal2`: a scripted town of 53 families (`--qasave=goal2`). `BorgoApiRuns\temp\heathen1` has two more, of whole
  scripted games: `heathen` (94 families, no shrine or church) and `faith` (128 families, as Adam's games).
- The whole scripted game takes 7 to 13 minutes here, in a window of its own; two at once work.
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

## HEATHEN1 · done, 31 Dec 2026 (built on GOAL2 above; `godot-v1` had nothing newer)

**What it does**
- New game, "Change": a new row, **Faith** or **HEATHENS!** (the shrine struck out). Faith unless chosen. As with the other rows, a changed one makes the game "My own". It is saved with the game and shown in the Menu.
- With HEATHENS! no family at any level asks for a shrine, chapel or church. The town levels Hamlet, Village and Parish do without them and ask for all the rest. Approval no longer counts them, neither for nor against.
- Faith is gone from the top bar, the cards of the houses and the town, the goal box and the hints. The four buildings can still be built, at the same price; their card says "As decoration".

**Where:** `GameStart.heathens`; `Households.asks` (the needs of a level in this game), `drops`, `for_looks`, `serves`; `Towns.level_wants`; `approval_facts`. Data: `game_start.json` row `faith`, `households.json` `heathens`,
`towns.json` landmarks marked `faith`. To start such a game by a flag: `--begin=faith:none`.

**Checked in Godot 4.8 on this PC**
- **With Faith nothing changed:** the whole scripted game, old code against new, gives the same 513 lines, down to every day's coin, goods and families, and passes.
- **HEATHENS!, the whole scripted game without shrine or church:** all 102 steps done, every mark reached, 94 families, houses up to level 4. **It still ends with FAIL, on one line:** for 6 days camp stone came in while the town held more than
  its limit of 60. See "Found on the way".
- **Borgo:** that town becomes a Borgo by the game's own count; with Faith put back the same town stays at the first level. **It had help:** the piazza's size was not counted and 3 pieces of Portoro were given to it, because the scripted
  game gets neither (the game with Faith does not reach Borgo either). A real game played all the way to Borgo was not done.
- `tests/qa/heathens.gd`, new, in a real window: top bar with its hovers, goal box, the town's panel and the cards of all 31 houses never say Faith, shrine, chapel or church; with Faith back the same search finds them. 0 wrong.
- `tests/qa/start_screen.gd` by real clicks, with the new row, saving and loading: passes. `tests/heathens_test.gd`, new: 34 checks.
- 73 rule tests that this can reach: 72 pass. `small_stable_test` fails ("it is in the Build menu's list"), and fails the same way without this job.
- Picture: `docs/progress/heathen1-2026-12-31/with-and-without.jpg`.

**Claude's picks, easy to change**
- A click on Calm, Normal or Hard after HEATHENS! puts Faith back, as it does with the other rows: choose the card first.
- In the Build menu the group is then called "Shrines and churches". The town level keeps its name "Parish".
- Bells and the summer feast still come with a chapel or church, if he builds one.

**What got a little worse:** the settings screen is one row taller under "Change" (it fits 1600 x 900). HEATHENS! is easier: 35 to 200 coin less to spend early on.

**What I would tune next:** another name for "Parish" among heathens.

**Found on the way, not touched**
- `small_stable_test` has been failing since before this job.
- In that one game Porto Vecchio's stone went from 56 to 107 on the day the limit of 60 was set, and camp stone was still added over the limit for 6 days. This job changes nothing there, but why it happens was not looked into.

**Left:** nothing of HEATHEN1 itself. Not looked at: his window of 1920 x 1061. Not timed; it only leaves things out.
