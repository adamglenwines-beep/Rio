- **The bottom bar has a new button, Fill a gap (key U).** Point at bare ground shut in by houses, walls, lanes or a piazza: the gap is outlined, with its size. Click, and choose from three small pictures with
  the price under them.
- **Small pockets (to 15 m²):** pots and a bench, fishing gear, or a lemon tree with a bench. **Larger gaps:** a cobbled court, a lemon garden, or a vegetable plot. The vegetables are only for their looks: no food,
  nobody works there.
- **Nothing near the sea** (Adam saw the vegetable plot on the shore rocks: "Nothing should appear there, it's too close to the ocean"): ground within 6 m of the water, or on the shore and so low that the waves wet
  it (1.6 m), is no part of a gap, for all six fillings, their walls, steps and pots. Point at it and the bar says "Too close to the sea." At a quay the water begins at the quay's edge. In the late test town 11 of 17
  gaps are left.
- **It stands there at once.** Filling, changing and deleting use v1.493's way: the click draws the filling, and the town (ways, lanes, plants) follows over the next pictures.
- **No wild grass on a filled floor.** Tufts, bushes and loose stones still stood in some filled gaps: the map of trodden ground was only right for shapes without hollow corners (`ground_cover.gd`), and the
  plants at lanes and steps did not know of filled gaps (`lane_stone.gd`, `steps_bank.gd`).
- **What suits the place comes first:** fishing gear by the harbour, pots and a bench by a piazza or an osteria, the lemon tree among gardens. You can still take any of the three. The things follow it too.
- **On a slope it makes the level floors, low walls and steps itself,** with the same stones as the terraces under buildings.
- **Doors, stairs, ramps, kiln mouths and stalls stay free,** and people can walk in where the paving meets the lane.
- **Click a filled gap to change it, or to take it away (the bin).** The Delete tool does that too. Half the price comes back; Ctrl+Z gives all of it back.
- **It gives way** when you draw a lane or a plot, or place a building over it: half the price comes back and the game says so.
- Filled gaps are saved with the game.
- Numbers, prices and words: `godot/data/gaps.json`. What suits where, and where things may stand: `godot/scripts/suits.gd` with `godot/data/suits.json` (made so that the ground round placed buildings can use it).
  The rest: `scripts/gap_ground.gd`, `gap_fills.gd`, `gap_tool.gd`, `gap_view.gd`. Checks: `tests/gaps_test.gd`, `tests/qa/gaps.gd` (real clicks), pictures `tests/qa/gaps_shots.gd`, cost `tests/qa/gaps_speed.gd`.
- Pictures: `docs/progress/adam-feedback-2026-12-28/n14-n15-six-fillings.jpg` and `n14-n15-the-tool.jpg`; five more places: `n14-more-1.jpg` to `-5.jpg`.
- **People fishing with a rod are there right after loading** (`angler_show.gd`): the numbers for the rod were read before they were loaded, so they were missing for a while, in any town with a fishing family without a boat.
