# The tests: what is where

| Where | What | How it runs |
|---|---|---|
| `tests/*_test.gd` | The **rule tests**. Each asks one part of the rules, without pictures. | `bash tools/run/tests.sh` (all), `bash tools/run/tests.sh quay water` (some) |
| `tests/play/*.gd` | Tests, checks and picture-taking **inside the running game**, each started by a flag of its own (`-- --play --b5test`). Until v1.358 they were half of `scripts/main.gd`. | `tests/play/flags.gd` lists every flag, with a note beside it |
| `tests/qa/*.gd` | Newer scripts of the same kind, one file each, with a `run(m)`. `m` is `scripts/main.gd`. | `-- --play --qa=res://tests/qa/quays.gd` |

**The game played by a script:** `bash tools/run/fresh_start.sh LOG` (the way Adam plays), and `--old` (the older way). **The Plots tool's stories:** `bash tools/run/stories.sh`.

**In `tests/play/`**
- `game` is `scripts/main.gd`. Another file is asked for with `of("piers_and_boats")`; from outside with `m.play("piers_and_boats")`.
- `play_test.gd` holds the hands that all of them use: `_in_move`, `_in_click`, `_in_drag`, `_in_key`, `_click_control`. From a script in `tests/qa/`: `await m.play("play_test")._in_click(at)`.
- They are loaded only when the game is started with a flag, so they cost nothing in a normal game.
- A new test goes into `tests/qa/` or into `tests/*_test.gd`, not into `scripts/main.gd`.
