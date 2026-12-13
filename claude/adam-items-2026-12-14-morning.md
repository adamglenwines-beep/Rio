# Adam's three items (14 Dec 2026, morning)

Do them after the current items (lanes meeting piazza corners; carriers for building sites and boats), before the
final handoff, each as its own published version, with the usual rules (fresh start passes, numbers in data, checks
through the mouse path where the player clicks, PC-renderer pictures).

1. **Sea showing inside boat hulls** (only this: no wet band, no foam ring, no change to how boats sit).
   Adam sees the sea in the bottom of his gozzo (the only boat in his game). Cause found: the water shader's hull
   cut-out (water.gdshader: boat_count, boats[12], hull[29], the discard at the top of fragment()) is only fed in the
   old test scene (main.gd _prop_dressing, four fixed gozzi). The game (plot_field.gd) never passes any boat to it,
   so no boat in the game has the sea hidden inside it. Fix: every boat drawn in the game (fishing gozzi, idle moored
   boats, route boats, exploring/founding/outpost boats, the trading ship) feeds the cut-out each frame with its
   position and heading; each boat kind gets its own hull outline (gozzo ~7 m, tartana ~13.5 m, leudo ~15 m; take
   them from the models, as PropKit.profile() does for the gozzo); raise the 12-boat limit to cover a busy harbour
   (or feed the boats nearest the camera); if a boat rolls or pitches enough that the sea pokes up inside the low
   side, make the cut-out follow that. Check: close-up PC pictures of a moored gozzo in calm water and in a swell, a
   tartana and a leudo, before and after; no sea visible inside any hull.

2. **Steeper house plots on land, not at the waterline.** v1.150 raised plots.json slope.too_steep to 0.46 and steep
   to 0.36 everywhere, and the shore filled up (a tall row right at the water). Adam wants more houses on the
   hillside, not more at the water. Split the slope rule: plots on the shore band (near the water; a distance or
   height in data) keep at most today's 0.46 / 0.36; plots inland can be steeper, e.g. too_steep about 0.55 and
   steep about 0.42, with the stone bases and cellar doors scaling up so they still look right (tune from pictures:
   aerial and close of hillside towns on both islands). If the fresh start's coin check fails only because towns
   grow faster, loosen that check and note it in PROGRESS.md; do not hold the hillside back to pass it.

3. **Plots round the well/piazza, as along roads** (issue 5, now clear). House plots must automatically show round
   the piazza the same way they appear along a lane. Since v1.151 piazzas have a few straight edges: treat each
   piazza edge as a frontage, so outlined plots face onto the piazza round its edges, leaving gaps where lanes enter
   and on the side that opens to the sea (the downhill/open side). Plots join the lane plots at the corners with no
   gaps or overlaps (same rules as lane plots: four-sided, shared walls, wedge rule, the existing tests for "no house
   on a lane" and "no triangular gaps"). Works for natural and round (old switch) piazzas, after raising/lowering a
   piazza, and after a load. Approving them works with the brush as now. Pictures of a young and a grown town's
   piazza.
