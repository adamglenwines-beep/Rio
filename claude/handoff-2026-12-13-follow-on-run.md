# Handoff: the follow-on run (13 Dec 2026, Claude Code, unattended)

Brief: `claude/follow-on-run-plan.md`. Live: **v1.154 · Placeholder movers**
(https://adamglenwines-beep.github.io/Rio/godot-web/, hard refresh). Each version its own commit on `godot-v1` and
`main`; details in `godot/README.md`, decisions in `PROGRESS.md`, rows in `REVIEW.md`. Please copy into the project.

## Done
| Version | Item | One line |
|---|---|---|
| (v1.145) | Issue 1 first | Already fixed with your repro in the earlier run; `--cutcheck` is the check you asked for. |
| v1.150 | A Steeper ground | Code-built buildings on slopes up to 0.42 with a rubble base; houses one notch steeper (too_steep 0.46, not 0.5: see below). |
| v1.151 | B Natural piazzas | Same area, levelled, a few straight edges, stretched along the slope, leaning downhill; walls, paving, pots, reach follow it. Switch: Test tools, Piazza shape. |
| v1.152 | Your three bugs | Wells on other islands; Test tools switches; house looks after a load. Each now has a check through the mouse/menu path. |
| v1.153 | C Dirt first | Lanes earth -> rough -> paving -> cobbles with the houses along them. Switch: Test tools, Lanes. |
| v1.154 | D Movers | Blocks on the lanes for water, sellers, deliveries. Off by default: Menu, Movers. |

## Honest read (from pictures; how it plays and the frame rate on your PC can't be judged from here)
- A: the cart shed on 4.4 m of fall reads as a stone undercroft. The waterfront row of Porto Vecchio now gets built
  (it was too steep before): livelier, but a tall row right at the water.
- B: the first well's piazza is a long, straight-edged platform along the slope; the town view at day 60 is no worse.
  Lanes don't yet meet it at its corners.
- C: shows mostly where lanes pass empty plots; in built streets the houses hide the lane from above.
- D: readable close up (sellers at stalls, a cart), tiny from far away. 0.3 ms of script a frame for the real town.

## What got worse
- too_steep 0.5 made the scripted town rich enough to fail its "coin piles up" check, so it is 0.46.
- Movers stand in the middle of their stall; building sites and boats are not carried visibly yet.

## Next
The overnight run (`claude/overnight-run-plan-2026-12-13.md`), starting with the ladder rule for house levels.

## Questions for Adam
- Houses: [ ] keep too_steep 0.46 [ ] 0.5 and loosen the coin check.
- Piazza shapes: [ ] keep on [ ] round by default; [ ] lanes should meet the piazza at its corners (next run).
- Lanes: levels 4 and 5 both cobbles: [ ] fine [ ] level 5 lanes marble like the piazza.
- Movers: [ ] keep as a test switch [ ] on by default [ ] also building-site carriers and boats unloading.
- Streams (parked, your choice): [ ] the first well founds the town, later wells on the stream add water
  [ ] the piazza founds the town, wells anywhere on the stream [ ] keep every well a town.
