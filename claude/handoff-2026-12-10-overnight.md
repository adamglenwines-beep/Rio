# Borgo handoff — 10 Dec 2026, after the overnight series (v1.23 to v1.30)

Written in the repository by the cloud session that did the work. The notes kept in the Rio
project on claude.ai were not updated (that session could not reach them): copy this over.
Read with `claude/roadmap-2026-12-09.md` and `claude/later-ideas.md`.

## What the next chat is for
Adam's review of eight builds, v1.23 to v1.30. Ask for it first. Treat it as discussion;
build nothing until he says go.

## What Adam said before the run (9 Dec, evening)
- v1.20 to v1.22: "Good enough for now". Claude took that as confirming its v1.21 and v1.22
  choices for the time being; he has not gone through them one by one.
- By tick-box: go as far down the work order as possible; hillside problems in Claude's order;
  publish each build; three tries at a problem, then skip it, move on and report; zoning first
  as automatic uses with no painting; terrain as one fixed valley.
- Asked what to add afterwards, Claude suggested the leftover flat-ground rough points (the
  two-roof look of added pieces first) and said it would stop and report instead of starting
  them. Not started.

## Where things stand
- **Live:** https://adamglenwines-beep.github.io/Rio/godot-web/ — label "Borgo · Godot test
  v1.34 · The town grows" (v1.31 onward were built after the overnight series, on
  Adam's "if there is anything else you can build, please do").
- `main`, `godot-v1` and the session branch `ccr-52156898-f3f0j0` are at the same commit.
  Each version is its own pair of commits, so any can be rolled back to.
- In the game: "Paths and plots test", then in the right-hand panel "Ground" cycles flat /
  hillside / valley by the sea, and the ready-made layouts now include "Hill village" and
  "Valley town".

## The builds
| Version | What | State |
|---|---|---|
| v1.23 | Back yards cut into the hill behind uphill walls, with retaining walls | Works. Its "no windows on buried floors" rule did not actually take effect until v1.26 |
| v1.24 | Battered stone base with a band, cellar doors, vents; thresholds, landings and steps | Works. Drawn in code, plain |
| v1.25 | Courtyards levelled into straight terraces; landings on stepped lanes | Works. First try (contour terraces) was saw-toothed; second try kept |
| v1.26 | Houses on two lanes: floor from the house's own lane, second door only where the lane meets the floor, burial bay by bay | Works. No upper-floor door exists in the kit |
| v1.27 | Plot rules that know steepness | Works. Numbers are guesses |
| v1.28 | "Hill village" layout drawn for the hillside | Works |
| v1.29 | Uses: homes, shops, workshops chosen automatically; shop fronts, awnings, signs; a uses view | Works. Uses do nothing yet |
| v1.30 | Valley by the sea | Rough. Town in the valley works; no real cliffs; terraces break up at a distance |
| v1.31 | Terraces cut into level strips with dry-stone walls; rock-face cliffs; boulders | Better than v1.30. Shaded walls very dark; nothing grows on the terraces |
| v1.32 | Things in the yards: pots, washing, log piles, barrels, benches, carts, wells, by use | Works. Ignores doors and windows; means nothing yet |
| v1.33 | "Set a use" tool: click a house to make its ground floor a home, shop or workshop | Works (click test). No menu or highlight; three uses only |
| v1.34 | Growth: families arrive one at a time, build small houses, add floors; empty plots outlined | Works. By the clock only; nothing drives it yet |

Details and each build's rough list: `godot/README.md`. Decisions and what got worse:
the end of `PROGRESS.md`.

## Claude's honest read
- The hillside went from "houses dropped on a slope" to something that holds together from
  most angles: yards, bases, steps, level courtyards. It is still all code-drawn stone boxes.
- Uses are a look, not a game system yet.
- The valley is the weakest build. It proves the town rules work on a real valley shape and
  nothing more. Cliffs and terraces need a different method (their own pieces).
- Everything was checked by script and screenshots in the browser renderer only. Nothing
  was seen on the PC renderer or tried with a mouse.

## How it was built and checked (additions to the earlier notes)
- `--timing` now also prints where cellar doors, flights of steps, shops and workshops are,
  as `x,y,z,yaw`, ready to paste into `--cam=name,x,y,z,yaw,-18,13,50`.
- For close-ups in a 3 m lane leave the see-through buildings on (no `--nofade`), or the
  camera ends up inside the house opposite.
- Headless Godot hangs with `--shots`; always use `xvfb-run`.
- Edits to scripts were applied with a check that each line to replace exists. One v1.23
  edit made without that check silently did nothing.
- `--valley`, `--noslope`, `--uses`, `--nouses`, `--plots=hillside`, `--plots=valley`.

## Decisions waiting for Adam
- Whether v1.30 stays live or `main` goes back to v1.29.
- The shares and scores for shops and workshops (a fifth and a tenth of plots).
- The steepness numbers (v1.27) and the too-steep limit.
- What comes next. Claude's order: terrain as real pieces; a zoning tool and growth over
  time; kit pieces for bases, landings and an upper-floor door; things in yards and
  courtyards; speed.
