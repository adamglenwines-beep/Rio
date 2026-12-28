- **Logistics in the bottom bar has a second button: Stairs.** Point at the edge of raised ground (a piazza, a quay, a road or a terrace) and the steps show before you click: green with the
  number of steps and the price in stone, or red with the reason ("A building is in the way.", "The sea is below."). A click builds them at once.
- **They cost 1 stone for each 4 steps.** Ctrl+Z gives all of it back; clicking them again, or the Delete tool, gives half.
- **Everybody uses them at once:** families, carriers, and the goods arrows. In the test town a load of shellfish went from 60 to 56 metres of effort over the first ones tried.
- **Where the hill falls away more steeply than steps can,** as below most terraces, you get a stone landing and the steps go down along the wall.
- **Steps into a ramp works on them too,** at all four kinds of edge, with the same rules as before (1 in 5, never steeper than 1 in 4, and level enough at the foot). Below a road or a terrace on
  a hillside it mostly says no: the ground is too steep.
- When the road, terrace, quay or piazza under them goes, they go too, with half their stone back.
- The game makes no steps of its own where yours stand, and yours are saved with the game.
- **Nothing can be built over them** (plots, lanes, placed buildings), and they keep off the terraces under buildings (v1.486).
- **They help only where they lie on a way that is really walked.** An arrow moves on to them when that is shorter for that load.
- **Also mended:** land routes between towns could stop with a script error after a road or steps were taken away (`scripts/haul.gd`; an old fault, not from the stairs).
- Numbers and words: `godot/data/stairs.json`. Rules: `scripts/own_stairs.gd`; the tool: `scripts/stairs_tool.gd`. Checks: `tests/own_stairs_test.gd`, story 14, `tests/qa/own_stairs.gd`
  (also `--carry`, `--ramps`, `--speed`), pictures `tests/qa/own_stairs_shots.gd`.
- Pictures: `docs/progress/adam-feedback-2026-12-28/n5-stairs-you-place.jpg` (all four edges, before the click and built) and `n5-stairs-close-by.jpg` (red, a ramp, close by).
