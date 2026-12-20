# Handoff: the piazza look run (20 Dec 2026)

Brief: `claude/piazza-look-plan.md` (every box ticked). Run unattended in a cloud session, on branch `godot-v1`, each
chunk published to `main` as its own version.

Live game: https://adamglenwines-beep.github.io/Rio/godot-web/ · label **v1.297 · Piazza look, checked and a cheaper floor**.

## What was done
| Chunk | Version | What |
|---|---|---|
| B1 | v1.291 | The tartana is 0.72 of its model: 13.1 m, halfway between the gozzo and the leudo. The depth it needs fell with it, 2 m to 1.44 m. |
| PL1 | v1.292 | A levelled piazza's walls, cut walls and kerb are built of separate stones, in two styles. |
| PL2 | v1.293 | The flight of steps: block stones along each edge, stone sides. The "bits sticking through" were the pots; they are shrunk to fit a tread. |
| PL3 | v1.294 | Two new floors, slabs and cobbles; each stone differs; no repeat to be found; earth by town level. |
| PL4 | v1.295 | Dirt and weeds at the edge, worn tracks from each entrance to the well, a ragged edge on the ground, loose stones. |
| PL5 | v1.296 | Checked on piazzettas, an enlarged piazza, a piazza on the ground and Giannutri. The floor takes a share of the island's stone. |
| PL6 | v1.297 | Full tests, timing, sizes; the floor made cheaper to draw. |

**Switches** (Test tools): *Piazza stonework: new / old* (old draws the piazza exactly as v1.289; data
`piazza_look.json` `on`; flag `--oldpiazza`), *Piazza wall: in between / dry-stone* (`--wallstyle=dry_stone`),
*Piazza floor: slabs / cobbles* (`--floor=cobbles`). `--nopiazzawear` leaves out the edges and wear. `--oldtartana`
gives the full-size tartana.

**Nothing about how a piazza works was changed:** outline, height, entrances, enlarging, raising and lowering,
stalls, reach and lanes are as they were. Only drawing changed. All numbers are in `godot/data/piazza_look.json`
(and `boats.json` `sizes` for the tartana), each with a plain "about" line.

**To go back:** the commit before PL1 is `5dcf193` (v1.291, the smaller tartana only). A cloud session cannot push
tags, so the tag the plan asked for is not on GitHub. On a PC:
`git tag before-piazza-look 5dcf193 && git push origin before-piazza-look`.

Pictures: `docs/progress/piazza-look/` (one folder for each chunk).

## Checks (PL6)
- **Rule tests:** all 80 test files run. 78 pass with 0 failed. Two fail on things this run never touched:
  `fleet_test.gd` (a script error from the 17 Dec rename of the fishing leudo to a tartana; it was failing before the
  run) and `sea_sets_test.gd` (2 of 4 checks, about the height of wave sets). Not mended; both need their own look.
- **Drawn the same every time:** `--piazzacheck` passes: the same piazza gives the same 843 stones twice; raised it
  gives 1,000; lowered again 843.
- **A late save in real frames, new and old taking turns** (`--playtimes`, twice each): Adam's own late save is not in
  the repository, so the script-built game played to its end was saved and used. On the cloud's software renderer a
  frame of that town takes about 3.4 seconds whatever is drawn: new 3.45 s, old 3.38 s (middle values of 22 steps
  each), a 2% gap inside the run-to-run noise (single steps range from 3.1 to 3.8 s). No building works appeared
  after the load that were not there before; new houses went up as works when plots were approved.
- **Frame time, old and new taking turns three times each** in the script-built Porto Vecchio (cloud software
  renderer, where a frame takes 1.6 to 2 seconds):
  | View | Old | New | Gap |
  |---|---|---|---|
  | 30 m, first measure | 1,594 ms | 1,778 ms | +11% |
  | 30 m, after the cheaper floor | 1,612 ms | 1,673 ms | +4% |
  | 170 m (the widest), first measure | 1,987 ms | 2,058 ms | +4% |
  | 170 m, after the cheaper floor | 1,891 ms | 1,966 ms | +4% |

  Turns of the same setting differ by 3 to 6%, so 4% is at the edge of the noise. The first measure showed the new
  floor cost 11% where it fills the screen; reading the stone map with plain filtering brought that to 4%.
- **A real measure on Adam's PC is still owed.** The cloud has no graphics card, so these numbers only show that
  nothing freezes; they cannot show what the new floor costs on a real card. If the wide view is slower on the PC:
  `piazza_look.json` `wall` `range_m` (170) can come down so stones stop being drawn sooner, and the floor's second
  laying is the next thing to cut.
- **Size:** `godot-web/index.pck` is 94,751,620 bytes, 90% of GitHub's 104,857,600 limit (it was 92.9 MB before PL3;
  the six floor pictures added 1.8 MB). The next run that adds pictures should first look for old ones to drop.

## What got worse
- **From 80 m and more the piazza's wall is darker than the old one** and its top edge less crisp.
- **On Capraia's dark stone the wall is greyer** than the golden Cala wall Adam liked. On Giannutri it is pale and
  closer to it.
- **The sloping cap stones on the sides of the steps** read as separate tilted blocks with small saw-tooth gaps.
  This is the part most likely to need a second try, as the plan warned.
- **The level 5 "marble" piazza is no longer marble.** All five levels are one stone set: more earth and rougher at
  level 1, cleaner and paler at level 5.
- **The slabs are crazy paving** (irregular shapes), not squared flagstones. Where two layings meet, a few stones
  are cut short by a neighbour.
- **On a level 1 piazza the outer metre is nearly all earth,** so the ragged stones at the edge hardly show there.
- **The worn track is a straight band with a wander;** where two meet at the well they make a pale patch.
- **Pots on the steps are smaller** (about 0.73) so they fit a tread.
- **The game file grew by 1.8 MB.**

## Found on the way
- **In the browser version, v1.292 and v1.293 drew the wall stones far too pale.** The browser renderer reads a
  plain number handed to a shader differently from a colour. Mended in v1.294; written up in `claude/engine-facts.md`.
- On Giannutri a palm stands in the middle of the script-built piazza: trees are not cleared from a piazza there.
  Old, not changed.
- `--piazzettaonly` prints FAIL ("0 new plots face it") on the script-built town with `--freshquiet --freshdays=6`.
  It builds both piazzettas and they draw correctly; the failing line is about plots, which this run did not touch.
  Not checked further.
- The test flag `--services=kind:x:z:pad` named in the plan no longer works (a script error on the kind's name).
  `--placeat=fountain:x:z` does.

## Claude's picks (change any of them)
- Wall style **in between** (roughness 0.5) as the default. Lean 7 cm for each metre of height. Cap stones 14 cm high
  and 50 cm deep, 3 cm above the old kerb level. Stones are a quarter the town's own stone colour.
- Single stones cast no shadow and are not drawn past 170 m (a plain wall stands in).
- Floor **slabs** as the default; step treads always cobbles; treads carry under half the level's earth.
- One stone set for all town levels, with earth, paleness and smoothness set by level.
- The floor's colour is set in data (a sandy stone), three parts in ten the island's own stone.
- An "entrance" for a worn track is the head of the steps or any place a lane crosses or ends at the piazza's edge.
- Weeds are colour in the joints, not separate plants. The ragged edge reaches 45 cm past the rules' edge, and only
  on a piazza that lies on the ground.
- Pots stay on the steps, shrunk; the plan allowed leaving them out.
- The boatyard's half-built tartana hull (already 9 m) was left alone.

## Questions for Adam
Tick one in each.

**1. Should the smaller tartana carry less?** It is 0.72 of its old length but carries what it did.
Picture: `docs/progress/piazza-look/b1/three-boats-at-the-dock-before-after.jpg`
- [ ] Leave its load as it is
- [ ] Carry less, in step with its size (say what share)

**2. Wall style: in between, or dry-stone?**
Picture: `docs/progress/piazza-look/pl1/test-wall-dry-stone-left-in-between-right.jpg`
- [ ] In between (as now)
- [ ] Dry-stone
- [ ] Something neater than both

**3. Floor: slabs, or cobbles?**
Picture: `docs/progress/piazza-look/pl3/1-close.jpg` and `2-30m.jpg` (old on top, slabs, cobbles)
- [ ] Slabs (as now)
- [ ] Cobbles
- [ ] Slabs, but squared flagstones, not crazy paving (needs a different photo set)

**4. Is the wall's lean and its cap right?**
Picture: `docs/progress/piazza-look/pl1/1-close.jpg`; the steps' sloping caps in `pl2/steps-close-old-left-new-right.jpg`
- [ ] Yes
- [ ] More lean / less lean
- [ ] Cap thinner / thicker / more overhang
- [ ] Give the steps' sides a second try (stepped caps in place of sloping ones)

**5. Should lane steps, lane retaining walls and house bases get the same stones next?**
Pictures: `docs/progress/piazza-look/pl5/out-of-place-1-lane-wall-and-lane-steps.jpg`,
`out-of-place-2-house-walls-and-bases.jpg`, `out-of-place-4-terrace-walls-far.jpg`
- [ ] Lane steps and lane walls next (about half a day's run; the stone code is ready, see `PROGRESS.md` v1.293)
- [ ] House bases too
- [ ] Terrace walls too
- [ ] None yet

**6. Is the Cala piazza model now dropped for good, or kept for later?** (Parts P3 and P4 of
`roofs-and-shadows-plan.md` were left parked, behind their switch, untouched.)
- [ ] Dropped: take its code and files out
- [ ] Kept for later

**7. (new) Edges and wear: how much?**
Picture: `docs/progress/piazza-look/pl4/2-30m.jpg` and `on-the-ground-1-close.jpg`
- [ ] As now
- [ ] Stronger (darker edge, more weeds, clearer tracks)
- [ ] Fainter

## What I would tune next
1. Measure the wide view on Adam's PC, new against old (the one thing the cloud could not do).
2. The steps' side caps (question 4).
3. Lighten the wall a little on dark-stone islands, or raise `town_mix` so Capraia's wall is warmer.
4. Lane steps and lane walls in the same stones (question 5): they now look the plainest thing beside a piazza.
5. Look for pictures to drop before the game file meets its size limit.
