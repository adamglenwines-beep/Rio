# Handoff: 14 Dec 2026 run (Claude Code)

Briefs: the two follow-on items Adam asked for after the overnight run (lanes meeting piazza corners; carriers for
building sites and boats), then `claude/adam-items-2026-12-14-morning.md` (three items). Live: **v1.169 · Plots
round the piazza** (https://adamglenwines-beep.github.io/Rio/godot-web/, hard refresh). Each version its own commit
on `godot-v1` and `main`; details in `godot/README.md`, decisions in `PROGRESS.md`, rows in `REVIEW.md`, pictures in
`docs/progress/v1.165` to `v1.169`. Please copy this file into the project.

## Done
| Version | Item | One line |
|---|---|---|
| v1.165 | Lanes meet piazza corners | A lane that crosses (or heads into) a natural piazza's edge gets a corner of the outline moved to meet it; the steps go down where a lane arrives. |
| v1.166 | Carriers for sites and boats | With Movers on (Menu): materials to every house going up, unloading and loading at the dock and trading post, stone to a new town's site. |
| v1.167 | No sea inside the boats (item 1) | Every boat in the game now hides the sea inside its hull, calm or rolling; each kind its own outline; 32 nearest the camera. |
| v1.168 | Steeper plots inland (item 2) | Plots whose lane stands more than 6 m above the sea may be on ground up to 0.55 (0.42 for narrower houses); the shore keeps 0.46 / 0.36. Tall valley-side bases get barred vents. |
| v1.169 | Plots round the piazza (item 3) | Plots face onto each piazza edge as along a lane, except on the side open to the sea and where lanes come in; plots fit round stalls and shrines instead of leaving gaps. |

## Honest read (from pictures; how it plays and the frame rate on your PC can't be judged from here)
- v1.165: works on lanes drawn into a piazza (plan views at 0, 60, 200 degrees); the scripted town's lane runs
  alongside its piazza, so its piazza does not change. From above the change is subtle: the edge kinks at the lane.
- v1.166: the trips are there (day 130: 91 to houses going up, 9 boat); the blocks are placeholders as before.
  Working out the day's trips takes up to 0.17 s when the town changes (once a day): a short hitch.
- v1.167: your gozzo shows its floorboards instead of the sea, calm or rolling. A faint streak is left at the very
  tip of a rocking gozzo's stern. Tartana and leudo are decked, so they looked right before too.
- v1.168: the scripted towns only draw lanes along the shore, so they do not change; the effect shows along a lane
  you draw up the hillside (Porto Vecchio: 17 plots against 6). On the second town's test lane it made no difference.
- v1.169: a young town gets 3 plots facing its piazza (the rest of the uphill side is taken by the shrine and wood
  store the scripted town builds there); the side to the sea stays open.

## What got worse
- v1.169: the scripted town grows a little faster (purse over 300 coin on 5 days, 6 allowed; was 3), because plots
  now fit round buildings instead of being dropped. The town's plan near stalls changes a little.
- v1.165: where a corner moves to a lane the piazza loses up to 12% of its ground; a new corner adds a sliver.
- v1.167: the faint stern streak.

## Checks (through the mouse path where the player clicks)
`--cornercheck` (with `--cornerlane=`), `--moverscheck` (trips by purpose), `--hullshow` (before/after pictures),
`--hilllane` (with `--hillhouses`, `--hillshots`), `--piazzaplots` (with `--piazzanudge`, `--roundpiazza`; the
brush stroke goes through the viewport), save test, fresh start and rule tests at every publish.
Measured: in a scripted windowed run, a Control on the bottom bar only answered a click whose move went through the
viewport and press through Input; the first click there can be swallowed (no window focus under the virtual screen).

## Next
- House card round 2 and the other pop-ups in the card style (from the overnight handoff's questions).
- If you like plots round the piazza: let the stalls stand on the piazza rather than on its uphill frontage in the
  scripted town, so more plots show there.

## Questions for Adam
- Lanes at piazza corners: [ ] keep [ ] only on lanes you draw from now on [ ] off
- Inland height: [ ] 6 m above the sea is right [ ] lower (more of the town counts as hillside) [ ] higher
- Inland steepness: [ ] 0.55 is right [ ] steeper [ ] gentler
- Plots round the piazza: [ ] keep [ ] also on the side open to the sea [ ] gap between plots and piazza wider
- Plots fitted round buildings everywhere (not only at the piazza): [ ] keep [ ] only at the piazza
- Movers: [ ] keep as a Menu switch [ ] on by default
- Streams (still parked, your choice): [ ] the first well founds the town, later wells on the stream add water
  [ ] the piazza founds the town, wells anywhere on the stream [ ] keep every well a town.
