# Handoff: the saving and issue-list run (13 Dec 2026, Claude Code, unattended)

Started from v1.140 and `run/save-wip`; live is now **v1.149 · Boats ride the drawn sea**
(https://adamglenwines-beep.github.io/Rio/godot-web/, hard refresh). Every version below is its own commit on
`godot-v1` and `main`; details per version in `godot/README.md`, decisions in `PROGRESS.md`.

**Note for Adam:** the brief named `claude/handoff-2026-12-13.md` and `claude/update-2026-12-13-evening.md` (with the
numbered issue list). They are not in the repository and this session cannot read the claude.ai project, so each
issue was worked from the brief's own one-line description. Please copy this handoff into the project.

## What was done
| Version | Item | In one line |
|---|---|---|
| v1.141 | 1 Saving + 2 Issue 12 | Menu: save to slots 1 to 3, load list, autosave every rent day, **Ctrl+S** quick save with a "Saved" message. Loads in a newly opened game and in the browser (survives closing it). House levels kept after a piazza is raised, lowered or enlarged, and after a scene rebuild. |
| v1.142 | 3 Issue 20 | A house at the piazza's edge always reaches the well (a short walk across the piazza); wells count at the piazza's height and join the lanes where it is least effort. |
| v1.143 | 4 Issue 21 | The well that founds a new town is free. |
| v1.144 | 5 Issue 19 | Goods keep: fish 1 day, shellfish 1, lemons 7, firewood never. Leftovers go back on the stall until they spoil; "Lost" = spoiled only. |
| v1.145 | 6 Issue 1 | Reproduced with your steps; the uphill side drew a backwards wall that shone like the sea. Now a real retaining wall; `--cutcheck` guards it. |
| v1.146 | 7 Issue 2 | The game opens with no tool: a click looks at things. Esc always comes back to it. |
| v1.147 | 7 Issue 14 | Build shows a green/red ghost with the reason, snaps beside lanes, R/T turn a building a quarter turn. |
| v1.148 | 8 Issues 10 and 9 | House cards say why after each NO; the production screen says "Wanted by families" and "Short: N families got no ...". |
| v1.149 | 9 Issue 4 | Boats ride the waves that are drawn (far boats used to rock to invisible waves) and each boat tips by its own size. |

Found and fixed on the way: every scene rebuild (a load, or Test tools' Crooked / Colours) lost each piazza's height
and size, footings over water, camps, the explored chart and every family's level.

## Not done
- **Issues 5, 6, 7** (plot outlines round the piazza; new roads routing round houses; docks drawn like roads):
  parked. 6 and 7 are each a new tool; 5 was unclear without the issue list (questions below).
- **Steeper ground for buildings** (part of issue 14): left to item A of the follow-on run.
- Issues 8, 13, 15, 16, 17, 18: left alone as asked.

## What got worse
- A hillside piazza now shows 2 to 3 m of rubble wall on its uphill side (before: a hole). Heavier, but solid.
- The ghost is drawn through houses so a red one is never hidden; it can look like it floats over roofs.
- The old `--brushtest` approves 0 plots on the island (it was written for the valley); unchanged by this run.

## What I'd do next
1. The follow-on run (`claude/follow-on-run-plan.md`): steeper ground, natural piazza shapes, dirt first, movers.
2. Issue 7 (docks as drawn straight pieces) and 6 (lanes round houses), each as a run chunk.
3. Choose `keeps_days` for wine, oil, bread, pottery and clothing (now 1 day each).

## Questions for Adam (tick one)
- Issue 5, plot outlines round the piazza: [ ] plots should be cut to the piazza's edge (needs odd-shaped houses)
  [ ] something else: please describe.
- Goods you did not name: wine [ ] 1 day [ ] 30 days; olive oil [ ] 1 day [ ] 60 days; focaccia [ ] 1 day [ ] 2 days;
  pottery and clothing [ ] 1 day [ ] never.
- Ghost seen through houses: [ ] keep [ ] hide it behind buildings.
- Esc from any tool back to "no tool": [ ] good [ ] Esc should only give up the lane first.
- Autosave every rent day: [ ] keep [ ] less often (every N days).
