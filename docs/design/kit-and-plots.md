# The building kit, the work order, and paths and plots

A part of `DESIGN.md`, moved here word for word on 3 January 2027 (ARCH2). When a decision here changes, change it here in the same commit. The core and the list of parts: `DESIGN.md`.

## Building kit (decided 8 Dec 2026)
Buildings are not made as whole models. The game works out each building's shape (footprint,
floors, roof) from the plot the player's roads and zones leave, then fills its walls with
**kit pieces** made in Blender, and dresses them with props by rule.
- **Bays:** 2.4 m (normal) and 1.8 m (narrow). The code combines the two widths and stretches
  bays by up to about 7% so a wall of any length (from about 4 m up) is filled exactly.
- **Floor heights:** ground floor 3.3 m, upper floors 2.95 m.
- **Corners:** made corner pieces at a fixed set of angles. Plot corners are rounded to the
  nearest allowed angle so houses always look liveable. The small wedges this leaves take their
  cue from what they touch: piazza paving next to a piazza, a wider lane or steps next to a lane,
  quay stone on the harbour, a tiny yard or pots between houses, terrace wall against the hill.
  Household wealth can change how a wedge is dressed. These rules belong to the town generator.
- **Depths** (judged from the Riomaggiore photos): shutters almost flush with the wall; window
  frame and glass set back 0.25 m; ground-floor doors and arches about 0.4-0.5 m.
- **Pivot:** bottom-centre of the wall's outer face; the piece faces outwards (+Z in Godot).
- **Materials** are named slots the game fills per house: Plaster (the house's wall shader),
  Trim, Sill, Frame, Glass, Interior, Shutter, Iron.
- Pieces are made by scripts (`tools/kit/`) run in Blender without its interface, so they can be
  rebuilt and tweaked. Hard-edged architecture suits this; soft hand-shaped things (plants, pots,
  sagging roofs) may be better from downloaded CC0 models or hand modelling.
- First piece: the 2.4 m window bay (v1.10 of the Godot test).
- **Piece list (v1.12, `godot/data/kit.json`)**: bays `window`, `windowsmall` (top floors of tall
  houses), `balcony`, `plain`, `door`, `archdoor` in both widths, `shop` and `boat` (boat-store arch)
  at 2.4 m; shared add-ons `shutter_*` (per opening size; left and right leaf, open and closed,
  louvred or rough plank), `windowbox`, `trim_*` (string course, cornices). Narrow bays have a
  0.76 m window so open shutters stay inside the bay.
- **Wealth is a choice of nodes, not of files**: every bay carries a poor, a middle and a rich
  surround; shutters have a louvred and a rough-plank version.
- **More slots**: Door, Stone, Terracotta, Plant, Flower, Wood, Cloth, Lamp. Each piece also
  carries a grey shade in its vertex colours, multiplied into the slot colour.
- **Stretch works both ways** (0.93 to 1.07, with 1% slack). Walls are outer faces only.
- **Corner pieces (v1.13)** at 90, 105, 120 and 135 degrees cover 0.3 m of each wall and carry
  quoins and mitred plinth, string course and cornice. A four-sided plot always rounds to a
  rectangle; plots with five or more sides can keep odd angles.
- **Façade composer (v1.13, `godot/scripts/facade.gd`)** fills a wall by rule; the rules are
  numbers in `kit.json` → `rules`. Each wall is told what it faces (piazza, lane, harbour, side,
  back, party wall): every front gets a door; shops only where the building is a shop; boat-store
  arches only on harbour fronts; balconies mostly on the first upper floor; party walls are blank.
- **A kit house draws no walls or trim in code**, only the roof and chimney. Kit houses stand
  straight (the v1.11 lean and sag is not applied to them yet).
- **Wealth (v1.14)** is one input (poor under 30% of needs met, middle, rich from 80%) and sets:
  surround (plain / flat / pediment), shutters (rough plank / louvred), plaster wear, paint fade
  and wear, trim dirt, and the chances of quoins, string course, plinth, balconies, window boxes,
  pots and washing. All numbers are in `kit.json` → `rules`.
- **Fixings (v1.14)** are kit pieces hung by rule after the bays are placed: drainpipe, gutter,
  wall lamp, pots, washing line, wall shrine. Rule of thumb: never in front of an opening.
- **Slots added:** Copper. Shutter and Door use a painted-wood shader (paint colour from the
  house, wear from wealth). Pieces carry baked shading in vertex colour RGB and a worn-edge flag
  in its alpha.
- **Prop kit (v1.15, `godot/data/kit_props.json`, `godot/scripts/prop_kit.gd`)**: free-standing
  props made the same way (stockpiles, a gozzo, harbour gear, street furniture). Pivot at the
  bottom-centre on the ground; boats at the waterline. Stockpiles carry three fill levels
  (`Fill0`–`Fill2`) so a store can show its stock; other variants (`Open`/`Closed`,
  `Afloat`/`Beached`) are child nodes too. Slots are recoloured per copy (for example hull
  paint per boat). The water shader leaves the sea out inside floating boats.

## Work order (agreed with Adam, 9 Dec 2026, "for now")
1. Walls pass (done as Godot v1.16, walls only, roofs later), then Adam's verdict on the building kit.
2. Slope test: one sloped lane with a few kit houses stepping down it.
3. Path drawing and plot-filling: flat ground first (Godot v1.18, then shared walls and the wedge house in v1.19), then on the slope
   (v1.22 first run; v1.23 to v1.28 back yards, bases and doorsteps, level courtyards, houses on two lanes,
   steepness-aware plots, a layout drawn for the hill).
4. Zoning: what each plot or floor is used for. First build (Godot v1.29, 10 Dec 2026): uses are
   chosen automatically (shops at junctions and on busy lanes, workshops at the edge), no zoning
   tool yet; rules in `godot/scripts/uses.gd`, content in `godot/data/uses.json`. First hand tool (v1.33): click a
   house to choose its ground-floor use. Growth over time, first build (v1.34):
   families arrive one by one, build small and add floors (`growth.gd`, `growth.json`).
5. Full terrain: cliffs, terraces, wild hillside. First run (Godot v1.30, 10 Dec 2026): one fixed
   valley by the sea as a third ground choice. The town in the valley works; cliffs and terrace
   walls need to become their own pieces (see `godot/README.md`, v1.30). Second run (v1.31):
   terraces cut into level strips with dry-stone walls, rock-face cliffs, boulders.

## Paths and plots (decided 9 Dec 2026, first built as Godot v1.18)
- **What counts as buildable land:** both. Houses line any path as soon as it is drawn; when
  paths close a loop, the block fills in.
- **Drawing:** the player clicks points and the lane curves gently through them. One lane width
  for now, 3 m. Add a path, take back the last point, delete a whole path; no dragging of paths yet.
- **Deep blocks, by size, leaning towards courtyards:** a shallow block gets one row of houses
  running right through; a medium block two rows back to back; a large block houses round the
  edge and a shared courtyard. First thresholds (to be tuned by eye): through up to 10 m of land
  between lanes, back to back up to 14 m, courtyard beyond.
- **Filling:** every plot fills at once, for testing. Zoning (step 4) replaces this.
- When a strip of houses later becomes part of a closed block the block is planned again, so
  houses reshuffle. Fine for the test; in the real game people live in them, so this must change.
- Rules and numbers: `godot/scripts/plots.gd`, `godot/data/plots.json`. The rules are kept apart
  from drawing and input.
- **Shared walls (v1.19):** after comparing with a Riomaggiore aerial, plots are four-sided and
  neighbours share their side walls, so a row follows a bend without gaps. Only front and back
  walls show; odd angles fall on the hidden shared walls.
- **Wedge house (v1.19):** a Flatiron-style house with a blunt nose in the tip of a sharp
  junction is wanted, used sparingly, built with proper kit pieces (new corner angles), not
  code-built corners. `wedge.chance` in `plots.json` is the "sparingly" number.
- **The sea's repairs (V12, Dec 2026):** small round glints only where the sun or the moon really falls, darker sand under the shallows, broken rock instead of dark blobs on the
  sea floor, an even blue seen low, no pale patches or grey smears. Numbers `godot/data/water.json` (`mend`).
- **The sea floor at Cala (V12b, Dec 2026):** clear water over a floor that has a shape. Large dark beds of stone and weed on both sides of a plain, pale turquoise way of sand, which leads from the
  landing beach to the open sea (it must always look as if a gozzo can land); a few big boulders seen by themselves, with a sunlit and a dark side; the stones' shadows follow the sun; a net of sunlight on the
  sand that changes its shape and does not slide; everything bluer and dimmer the deeper it lies. Looks only. No stone's top is less than 1.2 m under the water, and no dark ring lies round the rocks that stand
  out of it. The other bays have the net, weaker; their beds and lanes came with V13.
- **A sea floor with depth (Y4, Dec 2026):** stones at the beach are crisp; the farther down, and the lower one looks, the softer, bluer and paler they get, until a bed at 8 m is only a
  blue shadow. The beds have sand between their stones. The net of sunlight has two sizes and comes in patches, strongest in 1 to 3 m of water and gone at 8 m, far off and at a low look. Numbers
  `godot/data/sea_beds.json` (`depth`, `cala_deep`).
- **Calm water mirrors the town (MIRROR1, Dec 2026; Adam of the trial: "absolutely amazingly incredible"):** low over the harbour, houses, boats and piers lie broken on the
  water near land, and at night the lit windows as streaks. As much as calm water really mirrors: next to nothing from above, more the lower one looks. Fully there up to 25 degrees of tilt, gone at 36, so
  from his usual height it is not worked out at all. It can only show what is in the picture; what is outside or hidden fades into the sea's own colour. Looks only. Off at Low. Numbers
  `godot/data/sea_mirror.json`.
- **A calmer sea, lace foam, floors for every shore (V13, Dec 2026):** the open sea is about 1.2 m from dip to crest on an ordinary day (it was 2 m), and from above its swell reads as broad, darker dips.
  Boats ride the same lower waves. Foam is a broken web in patches with water in its holes, and round rocks and walls it comes up with the wave. Along every shore, on all four islands, lie dark beds of
  stone and weed with sand between them; in front of each beach where a gozzo can land the floor is plain sand and a lane of sand leads out. Looks only: depths, berths and building are as they were.
  Numbers `godot/data/water.json` (`lace`) and `godot/data/sea_beds.json` (`isles`).
- **Cloud shadows (V5, Dec 2026):** by day large soft shadows of clouds, 100 to 400 m across, drift with the one wind over land, roofs, trees, boats and sea alike, about a sixth
  darker; a quarter to a third of the map lies in shade. None at night; marks, arrows and numbers are never darkened. Numbers: `godot/data/look.json` (`v5`).
- **The sun's and the moon's shadows reach as far as the camera sees (V4, Dec 2026)**, however high it is; before, they ended 110 m from the camera and most of the town had
  none from above. In the late afternoon the hill's own shadow therefore lies over the town. Numbers `godot/data/sun_shadows.json`.
- **Painted houses sit in the ground (V10, Dec 2026):** a soft shade and an uneven stain of damp at the foot of a painted wall, soil in the joints beside it, a weed here and
  there, loose flat stones on slopes; yards are earth and fine gravel. Drawing only, close by; from 100 m only a soft shade. Nothing on a quay. Rules
  `godot/scripts/soft_foot.gd`, numbers `godot/data/soft_foot.json`.
- **Windows at night (V11, Dec 2026):** each family has its own hours: windows come on one by one with the dark (from about half past five when the sun sets at 18:00), go out at bedtime, some never light, fishing
  families are up before the sun, an empty house stays dark. Close by there is a room behind the glass, and light on the sill, shutters and paving. It is drawing only.
  Rules `godot/scripts/window_lights.gd`, numbers `godot/data/window_lights.json`.
- **How houses in a row fit together (v1.347 to v1.352; Adam's answers to the layout review of 23 Dec 2026 and the purple lines he drew).**
  "A little less chaotic", not a grid: widths stay different.
  - The last house of a row takes in the scrap beside it, and small gaps in a row close.
  - At a sharp junction the corner house grows until it meets the rows on both sides, with walls square to both lanes. The tip in front of it is paved.
  - Where two lanes come together slowly, the row ends in one house about as wide as the others, and the rest is paving.
  - **Along a straight stretch of lane the backs stand on one straight line. The rows of two lanes run back until they meet, and share walls there.** What lies
    between goes to the house that can reach it; what no house can take stays open ground. On a bend the line bends with the lane. Inside bends, large loops
    and houses round a piazza stay as they were, and on steep ground some steps stay.
  - Small loops keep their ring of houses along the road; the scraps in the middle go to the houses round them.
  - Only planned houses change. **An approved or built house never moves, turns or changes shape.**
  - Rules `godot/scripts/plot_rows.gd`, numbers `godot/data/plots.json` -> `rows`. The review with its pictures: `docs/progress/layout-review/`.
