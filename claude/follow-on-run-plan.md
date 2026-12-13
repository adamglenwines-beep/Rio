# Follow-on run (Adam, 13 Dec 2026 evening): the brief as given, for the sessions that do it

Starts when the "saving and the issue list" run (PROGRESS.md) is finished. Same rules: unattended, the most
reasonable reading noted in PROGRESS.md, each item its own published version, fresh start keeps passing, numbers in
data, rules apart from drawing. Fetch first; build on the newest godot-v1.

## Corrections to the last run's brief
- The finished game will be a PC download only; the browser build is for testing. Keep it working, but judge looks
  and frame rate on the PC renderer (Forward+).
- Issue 16 is settled: keep the current rule (a family moves up only when all its needs are met, then the player
  pays and approves). No change.
- Issue 18: no low-coin warning. Leave soft-lock alone.
- Issue 1 (piazza showing the sea), Adam's repro in v1.140: a NEW game, the FIRST well of Porto Vecchio placed on its
  spring (coin 40, 0 families). On the uphill back edge the ground is cut away in a crescent but no retaining wall /
  cut face is drawn, so the sea plane shows through; the crescent follows the spring's ring, not quite the drawn
  piazza. Compare plot_field.gd _cut_pads() with _draw_pad(). Every cut edge gets a stone face down to the paving; a
  check flag places that well and fails if any cut cell has no wall within a metre. First, if still broken.

## The run, in order
- [ ] **A. Steeper ground.** Placed buildings allowed on ground as steep as houses (plots.json slope.too_steep 0.42)
  in place of the 2.4 m building_drop: level at the uphill side, stone base / terrace down on the low side (as the
  churches' `terrace` and the camp's Sit.place). Ghost preview, R/T rotate, snap to roads if not already in.
  Houses one notch steeper: too_steep 0.42 -> about 0.5, steep 0.3 -> about 0.36, keeping stone bases and cellar
  doors. Check hillside towns in pictures (aerial and close); tune, no further than a notch.
- [ ] **B. Natural piazza shapes.** Same area as now, levelled, shaped by the terrain: grow out from the well over
  the ground needing least levelling (along the contours), straighten into a few straight edges, open towards the
  sea or the nearest lane (wedge or funnel); lanes meet it at corners and ends. References: Riomaggiore marina
  square, Vernazza, Monterosso, Trieste Piazza Unita. Everything that assumes a circle follows the outline: ground
  cut and walls (issue 1 stays fixed), paving, pots, plots kept clear and outlines, reach, saving/loading, boxes view.
  Test tools switch (old round piazza); on by default if no view is worse.
- [ ] **C. Dirt first, paving later.** Lanes and piazzas start as beaten earth; a lane's surface follows the levels
  of the houses along it (earth -> rough stone -> paving -> cobbles), the piazza's the town level. Numbers in data.
  Before/after pictures of a young and an older town.
- [ ] **D. Placeholder movers.** The carrying rules' trips as coloured blocks along the real lanes: people brown
  0.5 x 0.5 x 1.7 m, mules red 0.6 x 1.8 x 1.4 m, carts black 1.4 x 2.5 x 1.2 m (only where carts are allowed).
  Real routes and times of day; more on busier routes; waiting = standing still. MultiMesh, one draw per colour.
  Menu switch (off by default) and a flag. Report frame cost with many movers on the PC renderer.

Parked, do NOT build: wells along streams (Adam deciding: first well founds the town and later wells on the stream
add water / the piazza founds the town and wells go anywhere on the stream / keep every well a town). Real
character and animal models. Ocean round 2 and information-and-feel roadmaps.

## End
Handoff in claude/ and the project: done, worse, next, tick-box questions for Adam including the streams choice.

## Extra chunk (Adam, during the run): three bugs from playing v1.141; do after item B, before the final handoff
1. Wells cannot be placed on Palmaria or Giannutri: `_ground_under()` drops every click more than 380 m from
   Capraia's middle (`_hover_ok = absf(p.x) < 380.0 and absf(p.z) < 380.0`). Accept any island's ground; add a check
   through the click path (`_ground_under` then `_click`) on a spring on another island.
2. Test tools switches crash ("Invalid assignment of property 'text' ... on Nil"): handlers update a local
   `var x_btn: Button` the lambda captured while still null (about 30 in plot_field.gd). Fix all; click every Test
   tools switch once in a scripted check.
3. Straight after loading, houses at level 2+ are drawn bare (level 1 look) until the next day's redraw. Check whether
   v1.141's level keeping fixed it; if not, redraw with the restored levels.
Report each in PROGRESS.md and REVIEW.md.
