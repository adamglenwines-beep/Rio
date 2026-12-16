# Handoff: the plot drawing run (16 to 17 Dec 2026, unattended)

Brief: `claude/plot-drawing-plan.md`. Every box in it is ticked or marked. **Please copy this file to the Rio project on
claude.ai.**

**Live now:** v1.241 · Speed: a new road plans only its own island. https://adamglenwines-beep.github.io/Rio/godot-web/
(a hard refresh may be needed: Ctrl+F5).

## What was done

| version | chunk | what |
|---|---|---|
| v1.231 | D1 | The new plot tool: draw a zone point by point (switch off) |
| v1.232 | D2 | The planner fills a drawn zone after the tick (switch off) |
| v1.233 | D3 | Round buttons by a zone: hammer, bin, plus, minus, rotate; small ones on each house (switch off) |
| v1.234 | D4 | Zones with no road yet; a road drawn later bends round them; houses reached from behind turn their door (switch off) |
| v1.235 | D5 | Tested and **switched on** |
| (files only) | T1 | Lemon, date palm and oleander built in Blender, stored, not in the game |
| v1.236 | T2 | The three new trees in the game |
| v1.237 | E1 | A dark band on the walls under the roof edge, along the slope on gables |
| (test only) | M1, M2 | Graphics mockup at Cala del Ceppo on `test/cala-look-2`; the report: https://github.com/adamglenwines-beep/Rio/raw/godot-v1/docs/reports/cala-graphics-report.pdf |
| v1.238 | F1 | Speed: quick fixes |
| v1.239 | F2 | Speed: draw only what changed |
| v1.240 | F3 | Speed: the families' day, faster |
| v1.241 | F4 | Speed: a new road plans only its own island (the easy half) |
| (test only) | SEA1, SEA2 | Clear sea at Cala on `test/cala-sea`; the report: `docs/reports/cala-sea.md` |

Details of each are in `godot/README.md` (one section a version) and `PROGRESS.md` ("Run: plot drawing").

## How to go back
- **The switch:** Test tools, "Draw plots: on" turns the new tool off and gives you Suggest plots and Change plots
  exactly as at v1.230. The same in data: `"on": false` in `godot/data/plot_draw.json`, or start with `--noplotdraw`.
  Houses already built or approved stay where they are either way; drawn zones not yet approved are dropped when it is
  switched off.
- **The rollback point:** commit `86535b5` (v1.230 · Trees), the last commit before D1. The plan asked for a git tag
  `before-plot-drawing` on it; GitHub refused the tag from the cloud session, so it is named by its commit instead. To
  roll the live game back to it, ask a session to "roll main back to commit 86535b5".
- Every other change has its own switch: Test tools "Roof edge shade", "Draw only what changed" (F2),
  `data/play.json` -> `plan_near` (F4, flag `--noplannear`), `--nonewtrees` (T2).

## What got worse
- **F4 is only half done:** the plan asked that nothing away from the new road differ from a whole plan. Houses match on
  20 of 20 roads and the other islands are left exactly as they were, but some paving does not match: the whole plan
  itself moves about nine pieces of paving on the *other* island by about 0.3 m every time a road is built, and about 18
  pieces differ on the road's own island. Three tries did not make them match, so only the easy half is kept, as the plan
  says. The gain is small (planning a road 865 to 746 ms).
- The new trees cost about a tenth of the frame time in the lemon grove (cloud); from 45 m they show their far leaves,
  darker and rounder.
- The roof edge shade is subtle; level 1 and 3 houses were not pictured on their own; code-drawn houses keep a level band
  on gables.
- Plot drawing: a round button can sit where a far next point would go (pan or click past it); the small per-house buttons
  (26 points) crowd narrow houses; a zone on a short piazza edge can get only one house; a road right through a zone's
  houses with no room round them is refused (draw it past them).
- An older fault, not from this run: the Change plots scripted test ends FAIL with the same answers as at v1.230 (corner
  dragged: "hand-made NO"; Fewer and More: "outer corners in place NO"). Worth a look in a later run.

## Every "Claude's pick"
Plot drawing (in the plan): Change plots stays when drawing is on; zones not yet approved are dropped when the switch goes off.
Decided in the run:
- Round buttons while drawing go round the shape where they are furthest from its lines and the pointer, and hold still
  once the pointer is within 120 points. Backspace takes back a point but never puts the tool away. Leaving the tool drops
  a half-drawn shape (Undo brings it back). Zone tint pale cream.
- Planned houses are stored, not planned again each time (a new zone or road never shuffles them). The front bar is white,
  yellow when no road reaches it. Back yards are not worked out in the quick planning runs (they come with the next full
  redraw).
- Small per-house buttons hide under 34 screen points; undo steps are not saved with the game; plus and minus work on the
  zone's longest run that allows it; a zone whose houses are all approved or taken away is forgotten; a click on a zone's
  house picks the zone up; a corner pulled keeps a house unless more of it would lie outside the new outline than before.
- A zone with no road faces its sides' straight runs of 6 m or more, longest first. "Within reach" = some part of the
  front within 2.5 m of a lane's or piazza's edge. A house reached from behind turns round.
- Trees: sizes 5.9 m (lemon), 9.8 m (palm), 5.0 m (oleander); 41 lemons on the lemon terraces, 8 palms by piazzas and
  docks, 70 oleanders on sunny slopes; full leaves to 45 m, far leaves beyond. Walled pockets and lane edges were not used.
- Roof edge shade: line 0.22 m at 0.6, fade 0.8 m at 0.28, colour (0.42, 0.29, 0.21); late in the day pictured at 16:00.
- F2: what each drawing step is keyed on (listed in README v1.239). F4: the island is the unit planned again.
- SEA1/SEA2 (test only): the wider shallows' shape (a slope to 24 m over 120 m round Cala, fading out by 180 m); the sea
  colours; 10 cm a dot for the floor picture; boulders 0.25 to 4 m, tops at least 0.8 m under the surface; for the whole
  coast, a set of reusable boulder pieces rather than one big picture.

## Questions for you (tick one in each)

**1. Does drawing feel as good as the mockup?** (try it in the live game: the third tool button, "Plots")

![drawing](../docs/progress/plot-drawing/D1-review.jpg)

- [ ] yes
- [ ] nearly (say what feels wrong)
- [ ] no

**2. Are the houses as good as with Suggest plots?** (left Suggest plots, right a drawn zone along the same side)

![side by side](../docs/progress/plot-drawing/D2-side-by-side-suggest-and-drawn.jpg)

- [ ] as good
- [ ] worse (say where)
- [ ] better

**3. The buttons by a zone, and houses with no road yet:**

![buttons](../docs/progress/plot-drawing/D3-review.jpg) ![no road](../docs/progress/plot-drawing/D4-review.jpg)

- [ ] fine
- [ ] change them (say how)

**4. Plot drawing as a whole:**
- [ ] keep it
- [ ] change it (say how)
- [ ] go back (switch it off, or roll back to commit 86535b5)

**5. The sea test** (`docs/reports/cala-sea.md` has its own four questions): keep, change or leave SEA1, the wider
shallows, SEA2, and which way for the whole coast.

## The speed table (F1 to F4)
The same two-town save at day 100, cloud, headless, in milliseconds. Before F1 = v1.237; after F4 = v1.241. Cloud numbers
wander by 10 to 30% from run to run.

| action | before F1 | after F4 | what is still slow, and why |
|---|---|---|---|
| an ordinary end of day | 1984 | 670 | the families' day (about 230) and the buildings when stock or an outpost changes (about 230) |
| changing one house's function | 2077 | 601 | town life (about 250): the trades and carriers worked out again |
| approving a plot, nobody waiting | 55 | 43 | - |
| approving a plot with a family waiting | 957 | 784 | town life (about 275), the uphill map (about 160): a family moving in changes the town |
| the approve brush over 3 plots, families waiting | 2756 (3 rebuilds) | 971 (1 rebuild, when let go) | as one approval |
| finishing a road of one point | 1734 | 0 | - |
| placing a building | 897 | 936 | a full redraw: town life (about 350), the uphill map, the buildings. Placing never plans plots again, so F4 does not help |
| finishing a road (20 m) | 1792 | 2275 (1938 to 2182 on the three-town save) | planning plots (750 to 1000: the planner still lays the lane map, yards and house faces for every island), live fish (350 to 600), town life |

30 days of play from the day-100 save: 57.6 s before F2 and F3, 22.0 s after (two towns); 65.8 s to 24.3 s (three).

**Please run the speed test on your PC** (your PC has the last word; the cloud has no graphics card). In the Claude app,
ask a Claude Code session on your PC to do this in your Rio folder, after getting the newest `godot-v1`:

```
"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --freshstart --freshquiet --pdsave=speed
```

```
"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --speedtest=speed
```

(the first makes the day-100 test save once, about a few minutes; the second prints the table; put your own Godot path
in). It writes no save of yours. Send me the table it prints.

## Pictures
- Plot drawing: `docs/progress/plot-drawing/` (D1 to D5).
- New trees: `docs/progress/trees-new/contact-sheet.jpg`, `docs/progress/v1.236/`.
- Roof edge shade: `docs/progress/e1/`.
- Graphics mockup: `docs/reports/cala-graphics-report.pdf` and `docs/reports/cala-graphics/`.
- Clear sea test: `docs/reports/cala-sea.md` and `docs/reports/cala-sea/`.

## Branches
- `godot-v1` and `main`: v1.241.
- `test/cala-look-2` (M1) and `test/cala-sea` (SEA1, SEA2): tests, never merge.
- `claude/sleepy-ptolemy-clebvj`: this session's copy of the work (the same as `godot-v1`).
