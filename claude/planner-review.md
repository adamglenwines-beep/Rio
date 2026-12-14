# Planner review (P1) · 14 Dec 2026

This is a report only. Nothing in the game was changed and the version label is still v1.182.
It covers the part of the game that turns lanes into house plots.

**Adam: please copy this file to the project, then tick the boxes in Part 3.** Your ticks become the next plan.

How it was made: the rules in Part 4 were read from the code and from `godot/data/plots.json`. The pictures were
made by drawing test lanes on flat ground in the planner's test mode (and the `hillside` example for slopes). Each
picture shows the plan view on the left and the boxes view on the right. In the plan view a **purple** plot is a
corner "wedge" house, **red** is a plot cut shallower than normal, **orange** is one of a back-to-back pair,
**blue** runs right through from lane to lane, **green** backs onto a closed block. I believe teal is a gap-fill
plot ("infill"), but I did not confirm the key in the code.

Rule numbers ("rule 27") point to the list in Part 4.

## Part 1 · The short version

The planner works in a fixed order, and **whatever is put down first is never trimmed for what comes later**
(rule 27). Built houses go first, then corner wedges, then each lane in the order it was drawn, then piazza fronts.
Only after all that does it look at the leftover ground and turn each leftover into a small plot, an annex, or
paving (rules 32 to 37). Almost every odd shape is one of these leftovers. The planner never goes back and says
"these two would be better as one plot" or "this land would divide more evenly"; it has no such step.

Three things stand out:

1. **Leftovers may be three-sided.** Nothing says a gap-fill plot or an annex must have four sides. The only
   limit is that no corner is sharper than 35°.
2. **An annex can be very small**: 2.5 m² and about 1.1 m across is enough (rule 35). That is the sliver.
3. **Nothing protects the ground in front of a built house.** If a lane is later moved away from it, the strip
   between can get a new plot (found in R7; rules 9, 10, 21, 34).

## Part 2 · The odd cases, with pictures

### 2.1 Junction at a sharp angle
![sharp](../docs/progress/planner-review/sharp.jpg)
A purple wedge takes the corner, but beside it are cut plots and pale slivers.
**Cause:** the wedge is placed first and is a fixed shape (rule 13); the rows either side then stop where they
no longer fit (rules 21, 27), and the leftover between is filled with annexes or paving (rules 35, 36).

### 2.2 Junction at a blunt angle (T junction and 60°)
![blunt](../docs/progress/planner-review/blunt.jpg)
The T junction is clean. The 60° junction has a wedge and a red cut plot beside it.
**Cause:** above 75° no wedge is tried (rule 12), and a square corner leaves no leftover. At 60° it is the same
as 2.1, only milder.

### 2.3 Bends, inside and outside
![bend](../docs/progress/planner-review/bend.jpg)
Outside the bend the plots fan out. Inside it there are red cut plots and gaps.
**Cause:** side walls run straight back from the lane (rule 22), so inside a bend they close in on each other;
the plot is made shallower until its back is 2.4 m wide, or left out.

### 2.4 Loops
![loop](../docs/progress/planner-review/loop.jpg)
A large loop gets a tidy ring of green plots round a yard. A small loop (about 9 m across the middle) gets a
jumble of overlapping triangles inside. **This is the worst case found.**
**Cause:** inside a small loop every plot hits the same lane behind it, so most are cut or refused (rules 20,
21); the leftover middle is then cut into gap-fill pieces, which are not trimmed against planned plots (rule
33), so they overlap.

### 2.5 A lane close behind a row
![behind](../docs/progress/planner-review/behind.jpg)
Plots become through plots (blue) or back-to-back pairs (orange) depending on the distance.
**Cause:** rule 20. This works as meant. The steps between kinds (10 m and 14 m) show as a sudden change along
a row where two lanes drift apart.

### 2.6 Two lanes converging
![converge](../docs/progress/planner-review/converge.jpg)
Plots get shallower one by one, then stop, and the narrow end is a long thin sliver.
**Cause:** rule 20 stops making plots below 4.2 m between the lanes; the tapering end is then gap-fill (rules
34 to 37). Under 15° there is no wedge (rule 12).

### 2.7 Adam's junction (see Part 2b)
![adam](../docs/progress/planner-review/adam.jpg)

### 2.8 Round a piazza
![piazza](../docs/progress/planner-review/piazza.jpg)
**Not properly reproduced.** This is the test town; its piazza edges got no facing plots here, and the
houses in the picture stand on a lane. See the honest note.

### 2.9 Slopes
![slope](../docs/progress/planner-review/slope.jpg)
Plots get narrower and shallower as the ground steepens, and stop where it is too steep.
**Cause:** rules 17 and 18. Slopes change size only; they do not make odd shapes of their own.

## Part 2b · Adam's two examples

### Triangle plot beside a square one at a junction (Adam would merge them)
In my test the junction got a purple wedge, which is the planner's own answer to this corner. The triangle
appears when the wedge is **not** made: the lanes cross instead of one ending at the other, or the angle is
over 75° or under 15°, or the wedge would touch a built house (rules 12, 14). Then the first row takes the
corner as a square plot (rule 27) and the leftover triangle becomes a gap-fill plot (rule 34). I did not
reproduce that exact picture.

- **Rule change needed:** when a gap-fill piece has three sides and shares a wall with a planned plot, join it to
  that plot as one outline (one house, one roof) instead of making a second plot. Never for built houses.
- **How hard:** middling. R10 already draws a house and its annex as one outline, so much of the joining exists.
  The new part is giving the merged house one roof and one set of walls.
- **Can the kit build it:** yes. The kit builds any outline without dents. A merged outline can have a dent
  where the two met; those would need the piece trimmed to a straight line first. Corners that are not near 90,
  100, 105, 112.5, 120 or 135° are built without a corner stone, which is how odd corners look today.

### Sliver beside a bigger plot (Adam would cut the land into two four-sided plots)
The sliver is an annex: rule 35 lets a leftover of 2.5 m² and 1.1 m across be added to its neighbour.

- **Rule change needed:** two steps. First, raise the smallest annex (say 6 m² and 2 m across) so true slivers
  are paved instead. Second, and this is the real change: when a row ends with a leftover, share the whole
  length out again among the plots of that row, so the last two plots are each four-sided and of fair width,
  instead of one full plot and one scrap.
- **How hard:** the first step is two numbers in `plots.json`. The second is a real piece of work: the row is
  laid one plot at a time today and never looks back further than one plot (rule 23).
- **Can the kit build it:** yes, four-sided plots are what it builds best.

## Part 3 · Questions for Adam

Tick one box for each.

1. **Sharp junction, slivers beside the wedge (2.1)**
   - [ ] Keep as it is
   - [ ] Pave the slivers (no annex smaller than about 6 m²)
   - [ ] Let the wedge grow to meet the rows either side
2. **Triangle plot beside a square plot (Part 2b)**
   - [ ] Keep as it is
   - [ ] Merge the triangle into its neighbour as one house
   - [ ] Pave the triangle
3. **Sliver annex beside a bigger plot (Part 2b)**
   - [ ] Keep as it is
   - [ ] Only raise the smallest annex size
   - [ ] Share the row out again so the last two plots are both four-sided
4. **Inside of a bend, cut plots and gaps (2.3)**
   - [ ] Keep as it is
   - [ ] Fewer, wider plots inside a bend
   - [ ] Pave the inside of a tight bend and build no houses there
5. **Small loop, overlapping triangles (2.4)**
   - [ ] Keep as it is
   - [ ] No houses inside a loop smaller than a set size; a yard or paving instead
   - [ ] Fix the overlap only (trim gap-fill pieces against planned plots)
6. **Converging lanes, long thin end (2.6)**
   - [ ] Keep as it is
   - [ ] Pave the thin end
   - [ ] Put a wedge at the point even under 15°
7. **Ground in front of a built house when its lane is moved away**
   - [ ] Keep as it is (a new plot may appear there)
   - [ ] Keep that strip clear, paved out to the new lane
8. **A lane close behind a row (2.5)**
   - [ ] Keep as it is
   - [ ] Change to: ______
9. **Gap-fill plots in general**
   - [ ] Keep: any shape with no corner sharper than 35°
   - [ ] Four sides at least; three-sided leftovers are merged or paved
10. **Round a piazza and a lane ending at a piazza edge**
   - [ ] Leave until there are pictures (see the honest note)
   - [ ] Look into it next

## Honest note: what was not read or reproduced

- **Plots round a piazza and a lane ending at a piazza edge were not pictured.** The piazza picture shows the
  test town, where no plots face the piazza. From reading: the frontage turns sharply at each piazza corner
  (rule 30) and lane rows win the corners (rule 27), so gaps at corners are likely. Not seen.
- **Adam's exact triangle was not reproduced**; my junction got a wedge. The cause given is from reading.
- **Slopes** were tried only with the `hillside` example, not on the island.
- **The plan-view colour key** is from looking at the pictures, not from the code.
- **Not read:** how a lane is joined to a piazza corner (rule 6), courtyards, doorsteps, stone bases, stepped
  lanes, how leftover paving is drawn now that blocks are not paved.
- **Not measured:** how far a gap-fill piece overlaps a planned neighbour (rule 33), other than seeing it in the
  small loop; whether a row plot ever reaches a 30° corner (rule 22); whether removing plots after the fact
  (rule 46) leaves visible gaps.
- **Numbers fixed in code**, not in `plots.json`, so they cannot be tuned without a code change: the 3 m
  smoothing of bends, the 1.2 m and 6 m used to find a wedge junction, the 60° lean limit for side walls, the
  4.0 m used to find a built house's lane, the 5 m and 24 m² floor limits.
- The planner's test mode printed three script errors from its on-screen panel while the pictures were made.
  They did not affect the plan. Not looked into.
- The old `--ghosttest` fails, and failed before this run (it finds no level spot). Not fixed.

## Part 4 · Every rule, in order

Read from `godot/scripts/plots.gd`, `plot_field.gd`, `play.gd`, `kit_house.gd` and `godot/data/plots.json` on 14 Dec 2026. Nothing was run; this is from reading only. Names in backticks are numbers in `plots.json`; names in brackets are where a developer finds the rule. "Fixed in code" means the number is not in `plots.json`.

**The real order is not quite the order asked for.** The planner runs: lanes smoothed, lanes marked on a grid, stored plots put down, wedge houses, plots along each lane, plots round piazzas, backs stretched, gaps filled, walls and paving, enclosed blocks marked. The headings below follow that order.

## 1. Lanes are smoothed and widened

1. **While drawing.** A click within 2.5 m (`lane.snap_radius`) of a lane, a lane end, or the start of the path being drawn lands on it. A click closer than 1.5 m (`lane.min_point_gap`) to the last point is ignored. [`snap`]
2. **Lanes go round what stands.** A lane being drawn is bent round stored plots and placed buildings, keeping 0.6 m (`lane.round.gap`) between lane edge and wall. It may not go over ground below 0 m (`lane.round.min_height`) or steeper than 1.2 (`lane.round.max_grade`). [`_route_round`]
3. **Lanes may not cross a piazza.** A path may come 1.0 m in from the piazza edge (`lane.paving.edge`); a stretch over the paving longer than 1.0 m (`lane.paving.least`) is refused. [`_no_paving`]
4. **Smoothing.** The clicked points become a gentle curve with a point every 0.5 m (`lane.sample_step`). Each bend is then averaged over 3 m of lane either side (fixed in code), which rounds corners off. The two ends of an open lane stay where clicked. [`smooth`]
5. **Width.** Every lane is 3.0 m wide (`lane.width`), so its edge is 1.5 m from its centre line.
6. **Lanes onto a piazza corner.** A lane drawn up to a piazza gets one extra point on the piazza's corner (v1.165). I did not read how that point is chosen.

## 2. The ground is marked

7. **Lane ground.** The ground is cut into half-metre squares; every square within 1.5 m of a lane's centre line is "lane". No plot may stand on lane squares. [`_raster`]
8. **Enclosed blocks** are found last, not here (see rule 41).

## 3. Stored plots are put back (this comes first)

9. **Approved or built plots are stored and never planned again.** They are put on the plan first, with the same outline, front and looks, along with their annexes. Everything later only uses the ground they leave free. They are never widened, stretched or given new annexes. [`_put_fixed`]
10. **A stored plot's lane is looked up afresh.** If no lane is within 4.0 m of the middle of its front (half the lane width plus 2.5 m, fixed in code), it is recorded as having no lane. It still stays. [`_put_fixed`]
11. **What gets stored.** After each plan, every approved plot is stored. An approval is a spot; it belongs to the stored plot it lies in, or else the plot whose middle is nearest. A stored plot that has lost its approval is un-stored only if no family lives there; a built one is never dropped. [`fix_plots`]

## 4. Corners and junctions: wedge houses (before the rows)

12. **Where a wedge is tried.** Only where the *end* of a lane lies within 1.2 m of another lane (fixed in code), and the two run at an angle of 15° to 75° (`wedge.angle_min`, `wedge.angle_max`), measured over 6 m of each lane (fixed). Lanes that merely cross, and closed loops, are never tried. Chance is 1.0 (`wedge.chance`), so all get one. [`_wedge_houses`]
13. **Its shape.** Five-sided: a blunt nose 3.0 m wide (`wedge.nose`) facing the junction, a long front on each lane of 5.5 to 8.0 m (`wedge.front_from`, `wedge.front_to`), running back at least until the house is 5.0 m wide (`wedge.rear_width`). If a front would need more than 13.0 m (`wedge.front_max`) there is no wedge. The two nose corners are picked from 90, 100, 105, 112.5, 120, 135° (`wedge.corner_angles`). [`_wedge_house`]
14. **When it is dropped.** If it would lie on a lane (more than 0.7 m inside its outline) or overlap a stored plot or another wedge, it is silently left out. The point in front of the nose is paved.
15. **Looks.** 4 floors (60%) or 5 (40%) (`wedge.floors`); middle or rich, half each (`wedge.wealth`).

## 5. Plots are cut along each lane

16. **Order.** Lanes are taken in the order they were drawn; for each, one side then the other, walking from the lane's start. [`generate`, `_strip`]
17. **Steepness first.** The slope is measured 4 m behind the lane edge. On the shore, land steeper than 0.46 (`slope.too_steep`) gets no plot. Where the lane edge is more than 6.0 m above the sea (`slope.inland.from_height`) the limit is 0.55 (`slope.inland.too_steep`). The planner then moves 0.5 m on and tries again.
18. **Steeper means smaller.** Up to 0.08 (`slope.gentle`) nothing changes. From there to 0.36 on the shore (`slope.steep`) or 0.42 inland (`slope.inland.steep`), width shrinks towards 72% (`slope.width_scale`) and depth towards 80% (`slope.depth_scale`). A front is also kept short enough that the lane climbs no more than 1.3 m along it (`slope.front_rise`). Width never goes below 4.0 m.
19. **Width.** Each plot draws a width between 4.8 and 7.6 m (`house.width_from`, `house.width_to`). If that does not fit it tries 85%, then 70%, then 4.0 m (`house.width_min`).
20. **Depth and kind.** Each plot draws its own depth, 6.6 to 7.8 m (`house.depth_from`, `house.depth_to`). The planner looks back from the front for the next lane, up to 24 m (`blocks.probe_max`), at three points along the front, and takes the nearest. [`_depth_behind`, `_depth_rule`]
    - No lane behind: own depth. Kind **strip**.
    - Less than 4.2 m (`house.depth_min`): no plot.
    - Up to 10.0 m (`blocks.through_max`): one plot right through, fronting both lanes. Kind **through**.
    - Up to 14.0 m (`blocks.pair_max`): half the depth each, two rows back to back. Kind **pair**.
    - Deeper: own depth, but leaving at least 4.0 m (`blocks.yard_min`) of yard between the two rows. Kind **edge**.
21. **If it does not fit, shallower.** Depths tried: full, 0.3 m less, 0.6 m less, 85%, 70%, then 4.2 m. A plot more than 0.7 m shallower than the rule gave is called **cut**. Note: only lanes are looked for behind a front, not houses; a house in the way is found by the plot simply not fitting, so the plot is cut shallower.
22. **Side walls.** Neighbours share a side wall. The wall runs straight back from the lane at that spot, so plots fan out round a bend. A side wall may lean up to 60° from square (fixed in code), and the back wall must be at least 2.4 m wide (`house.back_min`). So plots are four-sided but need not be rectangles; a front corner can in principle be as sharp as 30°. [`_shape`, `_depth_limit`]
23. **Nothing fits here.** The plot before is widened in 0.4 m steps to take up the leftover, up to 9.6 m wide (`house.width_max`). Otherwise the planner moves 0.2 m along and tries again.
24. **Ends of a row** get a side square to their own front, if that still fits.
25. **Gaps between neighbours** that do not share a wall are paved if narrower than 3.0 m (`house.gap_filled_up_to`).
26. **Floors and wealth.** Floors: 2 (10%), 3 (45%), 4 (35%), 5 (10%) (`house.floors`). Narrower than 5 m: half get one more. On moderate slopes half get one more (`slope.taller_chance` 0.5); on the steepest, at most 3 (`slope.steep_floors_max`). Under 24 m²: at most 3. Wealth: poor 30%, middle 50%, rich 20% (`house.wealth`). The 5 m and 24 m² are fixed in code. In the game, floors are later reset by household level.

## 6. Overlaps: which plot wins

27. **First come, first kept.** A new plot must be clear of lanes, piazzas and placed buildings, and of every plot already down (tested 0.12 m inside its outline, so walls can touch). Nothing already placed is ever trimmed or removed for a later plot. So the winner is: stored plots, then wedges, then lanes in the order drawn, first side before second, start of lane before end, then piazza plots. [`_fits`]

## 7. Plots round a piazza

28. **Each piazza edge is a frontage.** Plots face the piazza, fronts 0.75 m out from its edge (`piazza_front.gap`, never less than the 0.6 m keep-clear in `households.json` plus 0.15). They follow rules 17 to 26, on the outer side only. A round piazza is treated as 16 straight edges (`piazza_front.round_sides`). [`_front_strips`, `_set_piazza_fronts`]
29. **Open edges get none.** An edge is left open where, 6.0 m out (`piazza_front.open_reach`), the ground is below 0.3 m (`piazza_front.sea_below`) or more than 1.2 m below the piazza (`piazza_front.open_drop`).
30. **The frontage line is not smoothed.** It turns sharply at each piazza corner, unlike a lane.

## 8. Backs stretched and gaps filled

31. **Backs stretched.** Each back corner of a four-sided, not-stored plot runs on along its side wall if a lane is within 6.0 m (`fill.reach_lane`) or another plot within 4.0 m (`fill.reach_house`) behind it. It grows in 0.25 m steps and stops when any corner would be sharper than 68° (`fill.min_corner`) or it would touch something. Backs may end up slanted. [`_stretch_backs`]
32. **Finding pockets.** Leftover ground narrower than about 5.2 m (twice `fill.close`, 2.6) with at least 80% of its edge against lanes or plots (`fill.hemmed` 0.8) is a pocket. Its outline is drawn as a simple bulge-free shape round it, then plots and lanes are cut out, pieces under 1 m² dropped, and each piece split into bulge-free parts with at most about five corners. [`_fill_pockets`, `_pocket_pieces`]
33. **Kept off stored plots.** Each piece is cut back to clear every stored plot. It is *not* cut back against plots that are only planned, so it can lap a little over a planned neighbour. Pieces under 0.6 m², pieces with less than 60% of their edge against something, and the paved tip before a wedge nose are dropped. [`_pocket_part`]
34. **New plot ("infill").** A piece with at least 2.5 m along a lane on one edge (`fill.plot_front`), 16 m² (`fill.plot_area`) and a thickness of 1.4 (`fill.plot_fat`: roughly 2.8 m across) becomes its own plot, fronting that edge. It can have three, four, five or more sides.
35. **Annex.** Otherwise, a piece sharing at least 1.5 m of wall (`fill.annex_shared`) with a planned (not stored, not wedge) plot, with 2.5 m² (`fill.annex_area`) and thickness 0.55 (`fill.annex_fat`: roughly 1.1 m across), is added to the plot it shares most wall with. Not if more than half that shared wall is the plot's own front. Not if it is off the lane and 14 m² or more (`fill.yard_area`): that stays a yard. It has the owner's colours, no door, the owner's floors if 8 m² or more (`fill.annex_full_height`), else one fewer (at least 2).
36. **Paved or left.** Anything else is paved if it touches a lane, else left as ground.
37. **Blunt corners.** On an infill or annex, a corner sharper than 35° (`fill.sharp`) has its point cut off, leaving an end wall 1.2 m wide (`fill.blunt_width`); the tip is paved. If a corner is still sharper than 35° the piece is paved instead. [`_blunt`]

## 9. Walls, doors, fronts, paving

38. **What each wall faces.** Three spots along each wall are tested. Another plot 0.9 m out at two of them: a shared wall. A lane 1.3 m out at two: a lane front. Else side or back. [`_faces`]
39. **Doors.** One door, on the front. A second lane front gets none here (hill rules may add one). A wedge has its door in the nose with a balcony over it. An annex has none.
40. **Paving before a front (v1.179; changed in v1.188, A4).** Since v1.188 a back wall (the wall opposite the front) is never paved, whatever lane is drawn behind it, and leftover ground along house backs is left as ground; only a plot planned to run through from lane to lane has a front on both. As first written: From every lane-facing wall, paving runs out to the lane edge where the lane is within 4.0 m (`fill.apron_max`); beyond that it is a plain 1.4 m strip (`fill.apron`). Long paving stops at stored plots but runs under plots that are only planned. [`_apron`]
41. **Enclosed blocks.** Ground that cannot be reached from outside without crossing a lane is "enclosed". A strip plot whose back looks onto enclosed ground is renamed **edge**. The inside of a block is not paved or levelled (`fill.block_paving` false). [`_yards`]

## 10. Slopes

42. **Floor height.** A house's floor is level, at the higher of the lane heights near the two ends of its front. If they differ by more than 0.15 m the door goes to the uphill end. An annex shares its house's floor. [`_floors`]
43. **Back yard cut in the hill.** Where the hill stands 0.35 m or more (`hill.dig_min`) above the floor against a side or back wall, a level yard up to 2.4 m deep (`hill.yard_depth`) is cut, if there is 1.4 m of room (`hill.yard_min`) free of lanes and plots and the cut is no higher than 3.4 m (`hill.cut_max`). Otherwise the hill runs to the wall and buried floors lose their windows. [`_uphill`]
44. **None of this changes a plot's outline or removes a plot.** Only rules 17 and 18 do. Doorsteps, stone bases and stepped lanes (`hill.steps`, `hill.base`, `hill.lane_steps`) I did not read.

## 11. Things kept clear

45. **In the planner.** Row and piazza plots (rules 19 to 28) may not overlap a piazza or, with `piazza_front.fit_round_buildings` true, any placed building, each grown by 0.6 m (`services.clear` in `households.json`). A narrower plot is fitted beside instead. Only in the game proper, with piazza plots on.
46. **Afterwards.** Any planned plot still overlapping a placed thing grown by 0.6 m is taken off the list, with its annexes. Stored plots are never taken off. [`_keep_clear`]

## The house kit's corner angles

- **Plots need not be four-sided.** The game hands the plot outline to the kit unchanged, as a "terrace" house. Any outline works if it has no dents (the roof code assumes this). The planner makes four-sided rows, five-sided wedges, and infill and annexes with three sides upward.
- **Corner pieces exist for 90, 105, 120, 135°** (`kit.json` `corner_angles`) plus 100 and 112.5° (`corner_angles_sharp`). A corner gets a piece only if both walls are open to view and its angle is within 5° of one of these (fixed in `kit_house.gd`). Otherwise the two walls simply meet with no corner stone. So no angle stops a house being built; it only loses its corner piece.
- **There is no kit piece sharper than 90°.** The sharpest corner the planner allows is set by: 35° for infill and annexes (`fill.sharp`), 68° for stretched backs (`fill.min_corner`), and the 60° lean limit in rule 22 for row plots (down to 30°, fixed in code).
- A routine that rounds a plot to kit angles exists (`snap_footprint`) but is only called from `main.gd`, not for planned plots.

