# Speed review: the brief (read-only, 14 Dec 2026)

This file is the whole brief for one Claude Code session. Adam asked for a **review first**: measure, find the
causes, and come back with suggestions. **Fix nothing.** He will choose what to build from the report.

Another Code session is running `claude/carrying-and-markets-plan.md` on `godot-v1` at the same time (it was on R2
at 13:52 on 14 Dec). Do not get in its way: see "Rules" below.

## What Adam saw (v1.170, his PC, run from the Godot editor)
- A long game with three towns (Porto Vecchio, Cala del Ceppo and one more; Cala del Ceppo had 19 families and 42
  approved plots) was running "very very very slowly".
- It was slow at 1x speed as well as 16x, and zoomed in as well as zoomed out.
- Task Manager: one Godot process at about 15% of the processor, the graphics card at 0.1%. So it is script work on
  one core, not drawing.
- The editor's Debugger showed 186 messages, all load-time GDScript warnings with one time stamp. No flood of
  errors while playing.
- **After quitting and loading the save, it was much faster.** So whatever slowed it was not in the save: it built
  up in memory while the game stayed open.
- After the reload there is still "a LONG noticeable pause at night time where everything hangs, but then starts
  again". The rest of the day runs well.
- Also after the reload: **approving a single plot with the brush gave a hang of 5 to 6 seconds.** A chat's
  reading: the brush calls `refresh()`, the same whole-town work rent day ends with, so this and the night pause
  may be one cost. Measure one brush stroke on its own (one plot approved, three towns) as a fourth timing, split
  the same way as `refresh`.

## What a chat found by reading the code (not measured)
- Rent day (`_play_tick` in `godot/scripts/plot_field.gd`) does all of this in one frame, for every town: the day's
  work (`Trades.work`, works, boatyard, trade post), `SaveGame.save(self, "auto")` (the autosave), `routes_day`,
  `sites_day`, `voyages_day`, `charts_day`, `outposts_day`, `Keeping.day`, `records_day`, and then `refresh(false)`
  (`play.json` `day_turn`: every family's day worked out again, the town planned and drawn again).
- Every frame (`_process`): `_sail_boats`, `_sail_trade_ships`, `_sail_route_boats`, `_sail_voyages`,
  `_sail_outposts`, `_draw_courses`, `_build_sites`, `_draw_moored`, `_draw_found_hints`, `_apply_layers`.
  `SeaLanes.path` remembers its answers, so the course finder itself is probably not the cost.
- v1.173 (R1 of the other plan) changed how approved plots are stored. Measure on the newest `godot-v1`, and say
  whether that already changed the night pause.

## What to measure
1. **The night pause.** Time rent day, split by job, in a game with one, two and three towns of about 20 families
   each (extend the fresh-start scripted game, or script a three-town game). Give milliseconds for each job listed
   above, and inside `refresh` the split the `--timing` flag already prints (rules, ground, houses). Say which jobs
   grow with the number of towns, houses, days played and the size of the records.
2. **The slow build-up.** In one process with no reload, play at least 300 game days with three towns. Every 10
   days log: script time per frame, rent-day time, Godot's own monitors (objects, nodes, orphan nodes, memory,
   resources), and the size of the game's big lists and dictionaries (records, chart, movers, boats and their
   nodes, meshes rebuilt). Find what grows. Then save, load in a fresh process and log the same numbers, to show
   what the reload cleared. Adam's game was past day 160.
3. **The ordinary frame.** With three towns, time each function `_process` calls, and the other scripts with a
   `_process` (`main.gd`, `game_ui.gd`, `movers_view.gd`, `sea.gd`, `view_fader.gd`, `orbit_camera.gd`).
4. The cloud shell has no graphics card, so frame rates there are not Adam's. Script milliseconds and what grows
   are still sound. Say plainly which numbers carry over to his PC and which do not.

## What to hand back
One report, `claude/speed-review.md`, written for Adam (he is not a developer: plain words, short full sentences,
his own example, short lists):
- The numbers, in small tables.
- The causes, most costly first, each with how sure you are (measured, or only read).
- **Suggestions**, each with: what it changes, how much time it should save, the risk to the game, and how big the
  job is. For example: spread rent day over several frames or one town a frame; save in the background or less
  often; redraw only what changed; cap or trim whatever builds up.
- Tick-box questions for Adam, one per suggestion ("do it / leave it").
- An honest note on anything you could not measure or reproduce, including if you could not make the slow
  build-up happen at all.

## Rules
- **Read-only for the game.** No change to game code or data reaches `godot-v1` or `main`. No new version label.
- Temporary measuring code is fine on a scratch branch (`scratch/speed-review`). Do not merge it.
- The only thing pushed to `godot-v1` is the report file (and its pictures or logs under
  `docs/progress/speed-review/`), as its own small commit. Fetch first, rebase, never force-push; the other session
  is pushing too.
- Read `CLAUDE.md`, `godot/README.md` and `claude/engine-facts.md` first; add anything newly measured to
  `claude/engine-facts.md` (that file may be pushed too).
- Unattended: take the most reasonable reading, do not stop to ask. Final message: the three biggest causes, the
  three suggestions you would do first, and where the report is. Ask Adam to copy the report to the project.
