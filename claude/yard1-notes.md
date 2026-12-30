# YARD1: placed buildings on a plot of four corners (30 Dec 2026)

Built in the project chat, on the branch `chat/four-corners`. Adam: "id like a version of some placed buildings to test doing in 4 corner
plot version. Choose 3 please and make those for me to try. Include the cistern fed cottages into one of those. These plots could be built
exactly like manor lords, with size affecting what gets into the plot (no 2nd house though like ml, just decorations)".

## What he gets
- **Build menu, chapel, store house or cistern:** over the tool bar stand two pictures. Left: the building only, as always (this is what is
  picked at first). Right: on a plot of four corners. What he picked last is remembered for each building until a new game.
- **Four clicks.** The corners catch lanes and walls as in the Plots tool; the third makes a right angle by itself, the fourth proposes the
  parallelogram. From the third corner on he sees the building, the level ground, the steps, the walls and all that gets in, with the size
  (S, M, L, XL and m2) and the whole price beside the pointer. The fourth click builds.
- **Keys:** right-click or Backspace: the last corner back. Esc: start again. R and T: turn the building. Ctrl+Z: the last one comes back,
  with all its price. Delete: a click anywhere on the plot; half the price comes back.
- **Chapel:** paved forecourt, benches, cypresses in pairs, urns, later cypress rows, herbs in pots, lemon trees, an olive.
- **Store house:** a wide gate; crates, barrels and a hand cart; the larger the yard the more: logs, planks, dressed stone, roof tiles,
  oil jars, rows of stacks in the middle, a trough, hay.
- **Cottage with its own cistern** (under "cistern"): rows of vegetables, **basil always in the row nearest the house**, then lemon, fig and
  olive trees, wood, pots, baskets. Only where no well reaches (COT2's rule); its cistern feeds that home only, and no other cottages come up
  round it. The house comes when a family does, like every cottage.
- On a slope the plot is cut into terraces with steps between them. Where the hill asks for less digging that way the building looks along
  the lane by itself. Too steep: it says so.

## How it is made (no second system)
- `data/own_plots.json`: every number and word, with "about" lines. `on: false` takes the buttons away.
- `scripts/own_plot.gd`: rules only. What stands near by is gathered by `gap_ground.gd`, things find their places by `suits.gd`.
- `scripts/own_plot_tool.gd`: clicks, keys, preview, buttons, paying, taking back.
- The ground is kept in `gap_fills.gd` (`made`, with `of` = the building's spot, `wall`, and `mat` for each floor) and drawn by `gap_view.gd`,
  its walls a little in each picture (`ahead()`). The filled-gaps tool leaves these alone, and they never give way.
- The building goes through `PlotField.place_service` like every other: its price, town, level and water are the same code. The service keeps
  `own_plot` = {poly, gate, area, turn, and for a cottage home}.
- Small hooks, each marked YARD1: `field_base` (its outline for everybody who asks: `service_shapes`), `field_placing`, `field_plots` (corners
  catch its edge; shapes for houses go round it; `_grow_cottages` stands its cottage), `plot_field` (keys, and lanes go round it), `foot_ways`
  (walkers go in at the gate; the lane's kerb is open there), `households` (whose cistern), `field_buildings` (that cottage brings no yard walls
  of its own), `quay_tool`, `place_help` (size and whole price on the plate), `place_ground` (no FS1 ground round it), `decor_tool`, `game_ui`.

## Checked (v1.573 with this branch, 30 Dec)
- `godot/tests/qa/own_plots.gd` (its head says how to run it): a new town, all three kinds in four sizes from nearly flat to steep, built with
  clicks: paid as shown, floors level, nothing outside the plot or in a wall, every flight walkable, lanes and house shapes go round, no other
  building on it, a family moves in and draws from its own cistern, deleting gives half back and the ground is as it was, Ctrl+Z gives all
  back. `--save=<slot>`, then `--qasave=<slot> --loaded`: all of it is there again after a load. `--out=<dir> --tool`: pictures (PC renderer).
- Rule tests: cistern, cottages, gaps, place_ground, place_rules, plot_draw, plot_edit, households, water_line, half_drawn, stands, foot_ways,
  open_ground, kept_ways, lane_route, levelling, separate_towns, save_safe, on_quay, quay, ui, fixed_plots, approval: all pass.

## Not done, or weak
- **Not tried on Adam's PC.** In the cloud the preview takes 5 to 70 ms for one plan, cut into pieces of 4 ms; a click's own share was not
  measured there in real play.
- Very steep ground (over about 0.6 m a metre) is refused. Capraia has much of it.
- The buildings themselves keep their shape and size; only the ground follows what he draws (IDEAS 13 on the next run sheet).
- The vegetables feed nobody yet (IDEAS 10).
- `game_ui.gd`, `plot_field.gd` and `field_harbour.gd` were changed by DECO1 at the same lines; that merge is done here.
