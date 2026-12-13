# Handoff: the overnight run (13 Dec 2026, night, Claude Code, unattended)

Brief: `claude/overnight-run-plan-2026-12-13.md`. Live: **v1.164 · Town card, store lines, carrying**
(https://adamglenwines-beep.github.io/Rio/godot-web/, hard refresh). Each version is its own commit on `godot-v1` and
`main`; details in `godot/README.md`, decisions in `PROGRESS.md`, rows in `REVIEW.md`, pictures in
`docs/progress/v1.155` to `v1.164`. Please copy this file into the project.

## Done
| Version | Item | One line |
|---|---|---|
| v1.155 | 1 Ladder rule | A house has one level; its families are rungs below it (a level 3 house holds 3, 2, 1). It is ready when every family meets its own level; one Upgrade, one payment, plus builders' coin (15/30/50/80). |
| v1.156 | 2 Town levels count houses | Parish and up ask for houses at a level, not families. |
| v1.157 | 3 Idle boats | Your idle boats moor at the dock (or lie at anchor beyond it), sails furled. |
| v1.158 | 4 Founding easy to find | Clicking an uncharted island opens the dock's Boats page; signs over springs on charted islands; a how-to line. |
| v1.159 | 5 Map layers | A Map button: layers on and off, and resource icons that come and go with zoom. |
| v1.160 | 6 Test tools window | One tabbed window with a filter, in place of the long list. |
| v1.161 | 7 Unused props | Bread on the bread stall, an oil jar, the olive mill, wine press and amphorae, lime bin, salt tub, crates. |
| v1.162 | 8 Cloth and luxuries | New Blender displays: dyed cloth bolts, folded garments, a spice chest with bottles, goblets and lace. |
| v1.163 | 9 House card | Your mockup, first round: badge, banner, three tabs, needs with pictures, reasons and pips, cost tiles, L1-L5 ladder, auto tick box, one Upgrade button. |
| v1.164 | 10 (17, 15, 13) | The well opens a town card in the same style (two tabs); the coin tooltip says first that poor families pay 0 rent; store houses say what each stall got or why not; the production screen says how a good was carried. |

## Honest read (from pictures; how it plays, and the frame rate on your PC, can't be judged from here)
- Ladder (1): simpler to read on the card. Whether one payment per house feels too cheap or too slow needs your play.
- House card (9): close to the mockup's layout. What differs: warm brown, not navy (your mockup file is brown, the
  brief's words said navy: one line in `ui.json house_card.panel` changes it); no street name (houses have none);
  one pip per need, even for "two kinds of food"; the "Level N brings" lines are short. At 1280x720 the needs list
  scrolls after five rows. The card is laid out at 1600x900 and scaled to your window, as the whole interface is.
- Town card (17): tiles and bars read at a glance; on a crowded town the need bars scroll. On the second tab the
  Raise button's cost is cut off ("Raise the piazza 0.5 m ("): it is in the tooltip; shorter words next round. Only the well was redone:
  the dock, stalls and workshops still have text pop-ups.
- Store lines (15) and carrying (13): words only, one day at a time; no chart. The carrying line counts every trip:
  wood goes both into the building stock and to the wood store, so its number is larger than the wood made.

## What got worse
- The house card is taller than the old pop-up and covers more of the town on small screens.
- The well's piazza buttons and perks moved to a second tab: one more click.
- The ladder's builders' coin makes upgrades a little dearer than before (kept so the scripted game's coin check passes
  without touching rent).

## Checks (through the mouse path)
Rerun at v1.164: `--housecard`, `--laddertest`, `--wellclick`, `--storeclick`, `--carrycheck`, the save test, fresh
start, rule tests. Passed when their own item was published: `--mooredcheck`, `--foundclick`, `--layersclick`,
`--propcheck`, `--switchtest`. One finding: Godot's `Viewport.push_input` did not reach the bottom bar's buttons in a
scripted run, `Input.parse_input_event` does; the click checks now use that.

## Next
- Second round of the house card from your verdict (colours, what the Needs tab leads with, the "brings" lines).
- The other pop-ups (dock, stalls, workshops) in the card style, if you like the well's.
- Lanes meeting the natural piazzas at their corners; carriers for building sites and boats (from the follow-on run).

## Questions for Adam
- House card: [ ] keep warm brown [ ] navy as the brief said [ ] something else: ____
- House card Needs tab: [ ] fine [ ] show every family's needs in full, not only the top family's
- Pips: [ ] one per need is fine [ ] one per kind ("two kinds of food" = two pips)
- Auto-upgrade tick box: [ ] one switch for every house (as built) [ ] per house
- Town card: [ ] keep two tabs [ ] piazza and perks back on the first page
- Other pop-ups in the card style next: [ ] yes, dock first [ ] stalls first [ ] not yet
- Builders' coin on upgrades (15/30/50/80): [ ] keep [ ] drop it and loosen the coin check
- Streams (parked, your choice): [ ] the first well founds the town, later wells on the stream add water
  [ ] the piazza founds the town, wells anywhere on the stream [ ] keep every well a town.
