# Notes of earlier runs

Taken word for word out of `PROGRESS.md` on 30 December 2026. The list: `README.md` in this folder.

## Carts show their load, v1.339 (23 Dec 2026, from a chat)
Adam: "it should be able to see what's being carried, and very roughly how full a load it is". His picks: covers stay at random, mules are left alone. Next to look at: a late
save with its own carts; the stone, clay and lime are plainer than the other loads.

## New carts, v1.338 (23 Dec 2026, from a chat)
Adam's picture of a covered wagon was for inspiration, not a target: "keep closer to current cart size". He liked it without the cover and asked for both, so carts
are open or covered. Next to look at: time it on the late save, a cart on a slope, and matching the load to the goods.

## New mules, v1.337 (23 Dec 2026, from a chat)
Adam sent a pack donkey picture as the target. Modelled, simulated and baked in the chat, then put straight in, as the stone and quay run
had finished. He looked at the head (muzzle a little long) and chose to leave it. A cart of the same standard is next.

## Repo tidy-up, 23 Dec 2026 (no change to the game, still v1.336)
Adam agreed to it once the stone and quay run had finished. Taken out: the frozen browser build (`godot-web/`), pictures in
`docs/progress/` and `godot/screenshots/` from before 17 Dec, and Godot's `.import` files for the screenshots. Kept: newer pictures,
Adam's own sketches, target comparisons, island maps, every picture that a plan, a handoff or a kit note points to, and all reports and figures.
`godot/screenshots/.gdignore` stops Godot processing that folder. Everything removed can be read from commit `6dd4de9`.

## Run: stone and quay, v1.313 on (overnight, 22 to 23 Dec 2026)
Brief: `claude/stone-and-quay-plan.md`. One line per chunk here; details per version in `godot/README.md`.
- **F1, v1.313:** the hole in the sea follows each hull's own slices. Both causes in the plan were right (the tartana's scale, the flare).
- **F2, v1.314:** the weave came from two copies of a picture of straight rows, not from the crossing swell. New ripple picture, bent ground.
  v1.313 alone does not start: its commit missed a file that v1.314 has. Use v1.314.
- **F3, v1.315:** 72 more sea rocks from Cala to the north point, thick at the points, none in Porto Vecchio's cove. No way out to sea lost.
- **S1, v1.316:** piazza walls solid with mortar and close stones, level caps, own shadows. White slabs: two causes found and fixed. Blue paving warmed.
- **S2, v1.317:** lanes, yards and piazzas share one stonework, rows meeting at corners; cobbled lanes; dirt and weeds at walls; clearer slabs.
- **S3, v1.318:** lane stairs are rows of worn blocks, fanning on bends; hanging paving beside steep lanes gone.
- **S4, v1.319:** S4 v1.319: the breakwall in stone and boulders; breakwall, calm and boat route tests 0 failed; kept between redraws (under 1 ms).
- **W1, v1.320:** W1 v1.320: open ground walking; 200 walks round 8 stalls, worst 2% over the shortest; 4 of 53 houses lost the well (they used to walk through a wall); 22 rule tests 0 failed; no slower.
- **W2, v1.321:** a boat ramp joins the piazza or lane behind it with a cobbled way, steps and stone sides; people walk over it; placing one shows whether it will join. Pictures `W2-*.jpg`.
- **H1, v1.322:** Level 1 houses have real built stone walls with pale joints, honey-coloured on Capraia; other islands keep their colours. Pictures `H1-*.jpg`.
- **H2, v1.323:** Level 1 houses: the wall's own stone down to the ground, corner stones, worn stone surrounds, a low mossy foot on getting by houses, grass at the wall. Pictures `H2-*.jpg`.
- **H3, v1.324:** Poor Level 1 houses: brick chimney, timber ends, fewer plants. Slate roofs' orange ridges and the cellar door's floating straps mended. Picture `H3-*.jpg`.
- **L1, v1.325:** Dry grass near the camera, spiky shrubs instead of blobs, half-buried stones, grass on the painted ground. Pictures `L1-*.jpg`.
- **L2, v1.326:** Weathered plaster on the chapel; missing plaster on houses has a broken edge and depth. Picture `L2-*.jpg`.
- **M1, v1.327:** one harbour master gives every boat its place: gozzi bow in, big boats alongside, then other piers, the beach, and rows of buoys; places kept and saved. Same 97 fed over ten days. Two pairs of gozzi still brush past each other at dawn.
- **Q1, v1.328:** The Quay tool: draw the sea edge, the game paves back to the lane, piazza or hill (12 m at most). Test quay with one bend at Porto Vecchio, a ramp and a pier start from it, same after save and load. People use it in Q2, boats in Q3.
- **Q2, v1.329:** People walk the quay like a piazza; it joins lanes, piazzas, piers and ramps, with steps where heights differ and a stone alley to a lane close by. Bollards and gear on it are walked round. One catch followed from boat to house.
- **Q3, v1.330:** Boats tie up at a quay (gozzi nose in, bigger ones alongside, by depth); a dockhouse may stand against it; a quay is a harbour by itself. Ten days of routes, a whole day of every boat. A fault after loading a second game fixed.
- **R1, v1.331:** The sea washes up boat ramps and drains back on its own clock, with foam at the front and wet stone that dries. The ramp's stones are warmer.
- **T1, v1.332:** The approved lemon tree is on every lemon terrace; the old one and its scripts' part are gone.
- **C1, v1.333:** Farm terraces are grey dry-stone walls with uneven tops, single vines on stakes and dry soil. Why the old ones did not show is written in the README.
- **C2, v1.334:** Steep ground is cracked grey rock with ledges, splits, grass and fallen stones: a drawn skin made beforehand. Heights and rules untouched.
- **P1, v1.335:** Adam's new man and woman are the people of the town; light figures beyond 20 m and for shadows. --oldpeople brings the old ones back.
- **Z1, v1.336:** Checks and handoff. The scripted game found a fault in open ground walking (a second lane made walks to the well 17 m longer); mended, and it passes again.

## v1.312: the finished house pieces taken out again (chat session, 22 Dec 2026)
- Adam looked at v1.311 and found almost all of it worse than the old pieces. Every file of v1.311 is back as it was in v1.310, and its
  pictures, shaders, tools and comparison images are out of the repo (they stay in the history, commit `94f42c4`).
- Kept: the props of v1.306 and the osteria pieces and buildings of v1.308. **Do not put the v1.311 house pieces back** unless Adam asks.

## Run: finished house pieces, v1.311 (chat session, 22 Dec 2026)
- Installed Adam's approved windows, doors, shutters, balconies, stone, pipes, lamp, washing and plants on every house, and the outside steps
  up to a door. Weak spots fixed first: bigger petunias, a real plank door for poor houses, the drainpipe's bend. Details: `godot/README.md` v1.311.
- **Worse:** flowers no longer change colour from house to house; the row of small blocks under the richest roof moulding is only faintly seen;
  shutter slats are a picture, so they look flat very close up.
- **Next to tune:** flower colours per house; loose pots and step pots in the new style; time it on Adam's PC.

## Fix: piazza stones twinkling, v1.309 (chat session, 22 Dec 2026)
- Mipmaps switched on for `rock_face_03` (colour and bumps). Details and numbers: `godot/README.md` v1.309.
- The plot corner crash found the same evening is fixed in v1.310: `godot/README.md`.

## Run: osteria pieces and four buildings, v1.308 (chat session, 22 Dec 2026)
- Installed Adam's approved models over the old ones, added placing rules for the pergola, woodshed and strings, and five new front pieces
  (lemon tree, bougainvillea, hand cart, dresser, bench). Details and checks: `godot/README.md` v1.308.
- **Worse:** the osteria and the trade post have about 70% more triangles; speed not timed on Adam's PC.
- **Next to tune:** how often each piece turns up (`chance_by_level`); see the pergola on a real piazza; building roofs look browner than house roofs.
- **Still old style:** barrel group, crate stack, amphora group. **Not started:** cottages, boatyards, lighthouse, building site pieces.

## Run: lanes at piazza corners, carriers (14 Dec 2026, Claude Code; Adam's two items from the follow-on run's next steps)

### v1.165 · Lanes meet the piazza at its corners
- **Decided without asking:** a corner moves along the outline to the lane (the piazza shrinks a little rather than
  grow into houses); a new corner is set out 1 m only if no corner can move (a sliver grows). A lane that stops
  short counts only if it is heading at the piazza: the first try took the nearest point on the edge, and on the
  scripted town (whose lane runs alongside the piazza) it drew a backward hook (picture in docs/progress/v1.165/).
  The scripted town's piazza therefore does not change; the rule shows with lanes drawn out from the well.
- Checked: `--cornercheck` PASS (lanes at 0, 60, 200 degrees); fresh start PASS; save test PASS; rule tests 0 failed.

### v1.166 · Carriers for building sites and boats
- **Decided without asking:** materials go from the town's first store house, else the heap at the well; a fixed 6
  units a day per site (data), not the site's real cost; boats unload between the dock and the store by the day's
  records; the trading ship's goods go via the trading post.
- Checked: `--moverscheck` at day 80 and 130 (site and boat trips counted); fresh start PASS; rule tests 0 failed.

## Run: Adam's three items of 14 Dec (brief in claude/adam-items-2026-12-14-morning.md)

### v1.167 · No sea inside the boats (item 1)
- **Decided without asking:** the sea is fed from `sea.gd`'s list of floating boats (every boat the game floats is in
  it), nearest the camera first, 32 at most. Outlines for the tartana and leudo come from their hull meshes at the
  waterline (they have no watermask). Two tries that moved the outline with the boat's roll and pitch left a wedge
  of sea cut away beside a rocking gozzo's stern; the cut-out now follows the height of the sea against the boat's
  tilted waterline instead.
- What is left: a faint streak at the very tip of a rocking gozzo's stern (close-up picture).
- Checked: `--hullshow` before/after on the PC renderer (gozzo calm and rolling, tartana, leudo); fresh start PASS.

### v1.168 · Steeper plots inland, the shore as it was (item 2)
- **Decided without asking:** "near the water" is the height of the plot's lane edge (more than 6 m above the sea =
  inland), so a plot on a shore lane is a shore plot whatever rises behind it. Inland 0.42 / 0.55 as Adam suggested.
  Tall bases facing away from lanes get barred vents high up (they were blank walls up to 4 m tall).
- Found: the scripted game only draws lanes along the shore, so it does not change at all (fresh start PASS, purse
  over 300 on 3 days as before; the coin check did not need loosening). The effect shows only along a lane that
  climbs the hill: a straight lane up the slope gets no houses (the lane climbs too steeply along their fronts), a
  lane along the contour does.
- Checked: `--hilllane` on both towns (17 plots against 6 on Capraia's; 37 and 37 on the second town's), PC pictures
  aerial and close; fresh start PASS; rule tests 0 failed.

### v1.169 · Plots round the piazza (item 3, issue 5)
- **Decided without asking:** the piazza's edges are frontages for the same strip rules as a lane's side (so the
  plots look and join like lane plots); "open to the sea" = 6 m out the ground is below the sea or 1.2 m below the
  piazza. Plots are now fitted round every placed building in the planner (they used to be laid and then dropped
  when a stall or shrine touched them, which left gaps and, round the piazza, most of the new plots).
- Found: the planner allowed a plot 0.12 m closer to the piazza than the game does, so most piazza plots were laid
  and then dropped; fronts now stand at least 0.15 m beyond the game's line, and the planner checks the whole plot.
- What got worse: the scripted town grows a little faster (levels a day or two sooner; purse over 300 coin on 5 days,
  6 allowed; it was 3).
- Checked: `--piazzaplots` (natural and round piazzas, after raising one, both towns at day 110; none on a piazza or
  lane, no overlaps, brush approves them through the mouse's way in); fresh start PASS; save test PASS; rule tests.

## Run: production screens, v1.170 (chat session with Adam, 14 Dec 2026)
Adam designed the two screens with Claude on a Design canvas ("Borgo production screens": a supply and demand
graph, and a resource chain template he drew and locked), then asked for both in the game.

### v1.170 · Supply, demand and the chain
- **Decided without asking:** the game's dark panels, not the mock-up's light ones. The rules were left alone, so
  the chain screen follows them where the template assumed otherwise (no store of fresh fish; salting takes its
  share from the catch; carriers are the town's; see `godot/README.md`). "Who makes it / Who uses it" kept under
  Why (the mock-up dropped them) because they are the only jump to a maker's house; the limits row (P4) kept.
  Demand is counted by need, since several goods meet one need.
- **What got worse:** saves from before v1.170 show no demand for their old days. The "!" after a good in trouble
  is gone (it is red instead). Day goods no longer show their "Lost" graph when the supply view is on (the lost
  amount is in the line under the graph and on the chain screen).
- **Would tune next:** per-good demand for foods (today "76 want food" stands beside fish and salted fish alike);
  a 7-day average on the chain screen; what the busy carriers are busy on ("2 on building sites"); clicking a box
  to jump to it (parked by Adam).
- Checked: rule tests 0 failed (42 files, `chain_test.gd` new); fresh start PASS; screen pictures at 1280x720,
  1600x900 and 1920x1080 with 0 faults in the screen check.

### v1.171 · The chain draws every place
- Adam, on hearing that fish can wait in a store house: "the game needs to draw that store house then. It needs to
  draw anywhere the good/s go."
- **Decided without asking:** a row per good with every destination as its own box, instead of adding boxes to
  the v1.170 picture (there was no room for them); the works now appears as an end on each input row and as the
  maker of the last row. Store houses stand only on the line to the market, because the rules send only that
  part through them.
- **What got worse:** the template's shape (inputs meeting in one works box on the right) is gone. A chain with
  two inputs no longer fits the panel without scrolling at 1280x720.
- **Would tune next:** store houses are known for the last day only (the records do not keep them); the market
  is one box though a town has several stalls; the carriers box still does not say what the busy ones are busy on.
- Checked: rule tests 0 failed; fresh start PASS; pictures of the fish and salted fish chains (day 95) with 0
  faults in the screen check.

### v1.172 · The chain template, over time
- Adam was not happy that v1.171 broke his locked template ("I spent a lot of time on that template for a
  reason"), and said one day of figures is useless. He chose option A from two mock-ups on the canvas (the other
  places a good goes as one line of text) and put carriers' jobs last of the three.
- **Lesson for the next session: Adam's locked template is not to be re-laid-out without asking.** Fit new things
  into it, or show him a mock-up first.
- **Decided without asking:** opens on Week; All is offered too (the records' own spans); makers and the works'
  stopping reason stay the last day's.
- **What got worse:** nothing known against v1.170; against v1.171 the boxes for every destination are gone (his
  choice).
- **Would tune next:** demand per good for foods; what busy carriers are busy on; the market as several stalls.
- Checked: rule tests 0 failed; fresh start PASS; the salted fish chain pictured at day 95 (week). The save test at 20 days says "differs" (houses drawn at level 1 or 2: 9 and 10 before, 8 and 11 after loading); it says the same on v1.169, so it is not from this run.

## Run: carrying and markets (Claude Code, unattended, from 14 Dec 2026; brief `claude/carrying-and-markets-plan.md`)

### v1.173 · Built houses stay put (R1)
- Adam: "Game should save existing houses: not unapproved plots, but approved plots yes, and incredibly important
  if they have been built." Approved plots are now stored things with their own ids; the planner never plans
  them again. Details in `godot/README.md`.
- **Decided without asking:**
  - The id is the middle of the plot's front on the day it is approved, kept as a fixed label (not worked out
    again). So nothing kept by plot in an old save needs renaming, which was the safest way to keep old saves.
  - An approval spot that lies in no plot (its plot was lost in an earlier re-plan) is dropped on the first plan.
    Before, such a spot silently approved whatever was planned there next.
  - Nothing new is added to a stored plot (no new lean-to pieces); the pieces it had when approved are stored
    with it.
  - Placing a building on, or growing the piazza over, approved plots with **no house** still asks first and
    then gives them up, as before (F3). Built houses still refuse both.
  - No Test tools button for the off switch, only the flag `--nofixed`.
- **Checked:** `--fixedtest` PASS at day 10 (22 stored plots, 14 built) and day 30 (28 stored, 25 built):
  all the same after each of (a) to (e). The piazza would not enlarge in either town (a house stands in the
  way, the game's own rule), so (d) is shown by raising and lowering it; enlarging over open ground is not
  covered by a test. A real v1.172 save (day 30) loads with the same 27 houses, 42 families and levels, 28
  plots stored. Level test PASS. Rule tests 0 failed (new: `fixed_plots_test.gd`, 17 checks). Fresh start PASS.
- **Fresh-start numbers, v1.172 then v1.173:** plan finished in 95 then 94 days; level 3 day 52 then 54; level 4
  day 58 then 55; cloth day 24 then 30; pottery 43 then 47; second town founded day 79 then 77. The play time
  of the run was 169 s then 177 s (no slower to speak of).
- **The save test at 20 days still says "differs"** (one house drawn at level 1 or 2), exactly as on v1.172 and
  v1.169 (see the v1.172 note above). It passes at 30 days. Not caused by this run; not yet found.
- **What got worse:** unapproved plots next to stored ones can be laid out a little differently after a lane
  changes (they are planned round the stored ones, so a narrow gap can be left). A lane drawn through a built
  house is drawn over it until R2 makes lanes go round.
- **Would tune next:** R2 (lanes go round what is there).

### v1.174 · Lanes go round what is there (R2)
- A path clicked through a built row is drawn round the end of the row; the preview shows it before the path is
  finished. Details in `godot/README.md`.
- **Decided without asking:**
  - The gap kept between the lane's edge and a wall is 0.6 m (`lane.round.gap`). Less, and the lane's rounded
    bends clipped house corners.
  - Where the way round comes on to a lane already there and the path ends on that lane, the new lane stops at
    the junction; it is not laid a second time along the old lane.
  - "No way round" is judged at the sea (ground below 0) and at ground steeper than 1.2 (a cliff). Red and
    refused, as the plan picked.
  - Wells, stalls and shore pieces are not gone round (R4 deals with the piazza; lanes must reach docks).
  - Lanes drawn by the scripted games are not routed, so the fresh-start game is unchanged.
- **Checked:** `--roundtest` PASS at day 10 (row of 7: lane 19 m for 15 m straight) and day 30 (row of 12: lane
  30 m for 15 m straight); in both the lane's centre is never nearer than 1.50 m (half a lane) to any house or
  building, the no-way-round path is refused with its reason, and every stored plot is unchanged (R1's check).
  `--fixedtest`, level test, save test (30 days) PASS; rule tests 0 failed; fresh start PASS.
- **What got worse / not right:** the way round is the shorter one, which can be a long walk round a long row
  (it does not look for a gap you might prefer: click a point where you want it to pass). The lane's shape round a
  corner is the smoothed curve, so it stands a little further off some corners than others. The preview works out
  the route on every mouse move; not timed on a big town.
- **Would tune next:** R3 (the piazza as open ground).

### v1.175 · The piazza is open ground (R3)
- The piazza's paving is part of the walking and carrying network; a door or building hooks on to every lane
  network within 30 m, not one point. Details, and why Adam's lane did not join the quarry house, in
  `godot/README.md`.
- **Decided without asking:**
  - Hooking on to every network means a lane that does not join yours but passes within `max_off_lane` (30 m)
    of a door is now walked to over open ground, at the off-lane rate (each metre counts double). This is what
    the plan asks for, and it is wider than the piazza: two lanes that are near each other but not joined no
    longer cut a house off. The old household check for that case was rewritten. Nothing was retuned.
  - Carts cross the paving (the plan's pick). Question for Adam kept for the end.
  - The paving is 17 places to stand (middle and 16 round the edge), so a walk across is within a metre or two
    of the straight line, not exact.
- **Test on a layout like Adam's** (`tests/piazza_open_test.gd`; walking effort, reach is 180):
  - v1.174: quarry house and fishing house cut off from the shrine and wood store; no fish reaches the stall.
  - v1.174 with his lane across the paving, ending at the row: the fishing house reaches (26, 30); the quarry
    house is still cut off.
  - v1.175: quarry house 28 and 28, fishing house 22 and 23; 7 fish reach the stall, 3 sold (3 buyers).
- **Fresh-start game, v1.174 then v1.175** (reach gets easier, by this much): plan finished in 94 days both;
  outpost day 67 then 68; pottery 47 then 46; families at the end 73 then 74; house upgrades approved 306 then
  310; "no boat to fish from" on 22 days then 19; "nothing to sell" on 16 days then 19; goods waited for a
  carrier on 11 days both. **Carts:** on the last day 49 loads went by cart and steps closed the way for 136
  more; now 128 go by cart and nothing waits. Late-game gain 29.5 coin a day then 24.5.
- **Checked:** fresh start PASS; `--fixedtest`, `--roundtest`, save test (30 days), level test PASS; rule tests
  0 failed (new: `piazza_open_test.gd`, 23 checks).
- **What got worse:** nothing seen. Not looked at with the eye: the placeholder movers crossing the paving.
- **Would tune next:** R4, then R5 uses this to explain the two "too far" houses.

### Speed review (S1, no version)
- **What:** measured where the time goes; nothing in the game changed. Report `claude/speed-review.md`, logs `docs/progress/speed-review/`.
- **Found:** every change redraws every town whole (about 1.2 s with three towns here); two such redraws every night; one for every arriving family (the approval hang). R1, R3 and R6 did not change the night pause. The slow build-up over days was not reproduced in the rules.

### v1.216 · A freeze log (Q1)

- `scripts/freeze_log.gd` (class `FreezeLog`), `data/freeze_log.json`; causes marked in `plot_field.gd` (end of day,
  arrivals, approvals, lanes, buildings, save, load, ship news), parts timed in `refresh()` and the autosave;
  frames timed at the top of `main.gd`'s `_process`, with the update and the drawing split by the renderer's
  `frame_pre_draw` and `frame_post_draw` signals. Only the stop-watch idea was taken from `scratch/speed-review`.
- `--freezetest` PASS; all rule test files 0 failed. **Save test FAIL**, the same way at v1.209 (checked in a copy): just
  after a load two houses are drawn a level apart; the next 5 days match. Older than this stretch; left for Adam.
- **What got worse / to tune next:** a redraw that happens while a click is handled falls outside "the frame's update",
  so its parts show but "other game scripts" can read low; the minute line's "script" figure is the engine's process
  time. The handoff explains where the button is and how to send the file.

### v1.215 · An osteria house on the piazza (O1)

- `uses.json` `osteria_house` (use, rule, front props); `uses.gd` `piazza_touch` hook; `plot_field.gd`
  `osteria_front`, `_sync_osteria_houses`, `_draw_osteria_front`; `trades.gd` own innkeeper; card reason
  line. New model: `awning` (buildings7.py, 192 tris).
- All rule test files 0 failed; `--o1test` PASS in a window; PC pictures by `--o1pc`.
- **What got worse / to tune next:** the awning is placed where the line from the piazza's centre meets the
  house, not over its door; the tables can end up beyond a piazza's low edge wall; few houses touch a piazza
  in practice (one in the scripted town); the hidden osteria record shares the 3 m gap rule, so a stall
  cannot stand right beside the tables.

### v1.214 · Anchovies and the lampara (F4)

- New models (`tools/kit/props/buildings7.py`): `display_anchovies` (5,248 tris, 443 KB) and `lampara`
  (276 tris); icons `anchovy`, `anchovy_stall`. Data: trades (trade, good, stall, colour, `night_boats`),
  households (stall, food and market), uses, play, towns, ui, coin, cargo, routes, trade post, map
  layers, the four islands' resources and signs. Rules: `Trades.night_phase`, `Trades.lampara_lit`.
- All rule test files 0 failed; `--f4test` PASS in a window; PC-renderer night pictures by `--f4night`.
- Found: `icons.py --only` rewrites `icons.json` and drops the hand-added entries (pier, piazzetta);
  they were put back by hand. The UI test caught it.
- **What got worse / to tune next:** the halo is a flat disc, too big close up; the night is short
  (about 25 s at slow speed), so the lit boats are seen briefly; the houses round the stall were still
  being built in the pictures, so the magenta walls are not seen; an anchovy family takes one of the
  town's gozzos, so a town short of boats will see them idle.

### v1.213 · A fishing house's boats on its card (F3)

- `trades.json` fleet `upgrade` (free, boatyard, berth, build, vanish) and `drop`; `trades.gd`
  `fleet_upgrade`, `fleet_of(trade, level, families)`; `plot_field.gd` `fleet_needs`, `fleet_cost`,
  `fleet_upgraded`, `fleet_dropped`, `drop_house_level`, the check in `_pay_upgrade`; card lines,
  banner and the held-down button.
- All rule test files 0 failed; `--f3test` PASS in a window.
- **What got worse / to tune next:** the scripted town's fishing houses stop at level 2 (berths 3.1 m,
  a leudo needs 3.5 m), so less tuna and fewer level 3 homes there; the fresh-start script may want a pier
  step. Nothing lowers a house's level, so the drop rule is only reached by the test.

### v1.212 · Leudos and tuna (F2)

- `trades.json` fishing `fleet` (boats by families, crew, catch, level_most 4, words), tuna good, the fish
  stall's `also`; `trades.gd` `fleet_of`, `level_most`, `fleet_words`, a second pass per house for tuna,
  a stall counting a second good with the same seller; `households.gd` `trade_capped`; card line and
  banner; leudos drawn (`boats.leudo` in trades.json).
- All rule test files 0 failed; `fleet_test.gd` 47 checks; `--f2test` PASS in a window.
- **What got worse / to tune next:** leudos crowd the dock and the other boats in the picture; a house
  gets its leudo for nothing until F3; more food again (a level 4 house now feeds 20 + 10 tuna); the
  window tests that hang on the scripted town's timing were not all run again.

### v1.211 · The fish graph shows what is left over (F1)

- `trades.json` fishing `own_quiet`; `trades.gd` catches the family's own share besides `feeds`;
  `chain.gd` shows made less eaten and drops the "own homes" line for a quiet trade.
- The off flags `--noquietown` and `--nocliffrule` are now read before a scripted game plays its days
  (they were read after, so a scripted run ignored them; found when two runs came out identical).
- `quiet_own_test.gd` 35 checks; all 67 rule test files 0 failed; `--f1test` PASS in a window.
- **What got worse / to tune next:** fish is 25% more plentiful, so the early game is a little easier
  (62 families on day 60 against 58). The window tests that depend on the scripted town's timing
  (cisterns, gozzo, markets and others) were not all run again after this change. The Production
  screen's own chart still counts the fishers' share in supply and in demand (it balances, but it is
  one more than the chain screen shows per family).

### v1.210 · Gorgona in the sea (N2)

- Gorgona added last in `data/sea.json` (so the other islands keep their numbers in old saves) at
  (-40, -560); own stone kind; uncharted until a boat reaches it.
- Three new rules, all with off switches: no lane over a cliff, no land way over a cliff, a spring beyond
  a cliff is founded by boat. They apply on every island; Capraia's tests give the same results as before.
- The island script (`_play_island`) can now name its island (`island` in a `play.json` entry), charts an
  uncharted island with a real exploring gozzo, and sends a second boat when the site still wants stone.
- New window test `--gorgonatest` (PASS, by input events for the Roads tool) and rule test
  `gorgona_test.gd` (17 checks). All rule test files: 0 failed.
- Script time 6.90 ms a frame before and after. pck 69,809,532 bytes.
- **What got worse / to tune next:** from the sea the mountains read as a wall of stacked ledges with
  spiky tops, not as mountains; the houses in the pictures are still under construction (the pictures
  are taken the day after founding); in the picture of the refused lane the panel gives the reason but the red stretch itself cannot be made out from that height; the first version of the island's sea floor was shallow all round (a rule test caught it) and was remade deep under the mountain coast, the land unchanged; the fresh-start game does not visit Gorgona; the second founding
  boat is a small nuisance a player will meet on every sloping spring (the first boat's 8 stone is not
  enough where the piazza needs levelling).

### v1.209 · Gorgona's ground (N1)

- New: `tools/island/make_island4.py` + `gorgona_source.json` make `godot/data/islands/gorgona.bin`,
  `gorgona_floor.bin`; `gorgona.json` by hand; `island_size.py` (size measure, crossing test),
  `island_maps.py` (maps); notes in `tools/island/ISLAND4.md`. Not wired into the game (N2).
- Checks: `check_island.py gorgona` all pass, both springs fit for a well; 67% of Capraia by the size
  measure; mountains cannot be crossed (with margin). Maps in `docs/progress/island4/`.
- Weak: not yet seen in Godot; wall-like mountains; springs moved a few metres inland; banks only 1.2 m.

### v1.208 · Cisterns (W2)

- New building: the cistern (Build, Town and water; 25 coin + 4 stone + 2 lime, 1 coin upkeep). Feeds the 8
  nearest houses no well reaches; they count as having water and stop at level 2. The water line lets
  through as many plots round it as it has room for. Cards say which cistern feeds a house, "this cistern
  is full", and "Rainwater only: this home cannot go past level 2; it would need a well in reach."
- Rules in `scripts/cisterns.gd` + `data/cisterns.json`; sharing done in `households.gd` after the wells.
  Model `tools/kit/props/buildings6.py`. Off: Test tools "Cisterns", `--nocisterns`.
- Checks: `cistern_test` 40/0; `--cisterntest` PASS by the real menu and clicks (cistern refused with no
  lime, built with it 52 m up the lane and 25 m above the well; 8 plots appeared, 8 houses built and fed in
  2 days, a ninth stands unfed and says the cistern is full; level cap on the card; a woodcutter family on
  rainwater; the same after save and load); a v1.207 save loads the same with cisterns on and off; all 65
  rule test files 0 failed.
- Worse / weak: a hill pocket has water but is out of reach of the town's shrine, food and fuel, so its
  homes stay poor until it gets its own; lime is needed to build a cistern; rising to level 2 in a real
  pocket was shown by the rule test, not in the window.
- Pictures: `docs/progress/v1.208/`.

### v1.207 · No plots beyond the water line (W1)
- **What:** a plot is suggested only where the water need's own measure finds a well of its town in reach (140 effort along the lanes); built and approved houses stay; the lanes are marked blue / amber / red while Roads, Cart road or Approve plots is picked, with a hover line saying why a stretch has no plots; Test tools switch and `--nowaterline`.
- **Checked:** `water_line_test.gd` 13 checks; `--waterlinetest` PASS by input events on the whole scripted game (a lane up the hill: 4 plots with the rule, 30 without; marking and hover; a house built beyond the line before the rule survives the rule, a rent day and a save and load); fresh start PASS with 53 houses (55 without the rule); 64 rule files 0 failed.
- **Worse / weak:** the hill is closed to new homes until cisterns (W2); the marking is along lanes only; plot and built house are measured from slightly different spots.
- **Would tune next:** W2 cisterns; a tint over open ground if the lane ribbons are not enough.

### v1.206 · A small mule stable (M1)
- **What:** a second stable, about half the big one's footprint (4.6 x 5.6 m all in), 1 mule, 23 coin, upkeep a third of a coin; new model (`buildings5.py`, no new textures); counts as a stable everywhere (mules read per stable); may stand on ground up to 0.70 m up per metre (the big one: 2.4 m of fall at most).
- **Checked:** `small_stable_test.gd` 15 checks; `--smallstabletest` PASS by input events (big refused on the steep lane, small built there by the menu and a click, turned to the lane, mules 3 -> 4, its card, one of each = 4, a second beside the big one, save holds the kinds); an older save loads with its two big stables and 6 mules; 63 rule files 0 failed.
- **Worse / weak:** the door stands high above a lane on the downhill side (no steps); the test drew its own steep lane; one small stable alone pays no upkeep; the lime kiln is still not tested for steepness.
- **Would tune next:** steps from a raised door down to its lane; the steepness limit (0.70) by playing.

### v1.205 · Fewer plots, more plots (G2)
- **What:** with two or more side-by-side suggested plots picked, Fewer plots / More plots cut the whole pick's land again into one plot fewer / more, of even width; the new plots stay picked. Greyed with the reason at the 9.6 m and 4.0 m limits. Rule `recut_plan` in `plot_edit.gd`. "Side by side" now allows backs of different depth (Merge too). Mended: the house card's error on a house with no function set.
- **Checked:** `plot_recut_test.gd` 183 checks (straight, bent, sloped lane); `--plotedittest` PASS by input events (4 -> 3 -> 4 -> 5, both limits refused, a click on a greyed button changes nothing, Undo back); 62 rule files 0 failed.
- **Worse / weak:** only the four outer corners are kept exactly (a stepped back is straightened); fronts stand back up to 1.5 m on the outside of a bend; the window test's run was on a straight lane.
- **Would tune next:** keep the back's steps by letting a plot have more than four corners; a higher width limit for hand-made plots (still open from G1).

### v1.204 · Change plots by hand (G1)
- **What:** a "Change plots" tool: click suggested plots to pick them (yellow); one picked = drag a corner; several = Merge into 1; Delete leaves bare ground the planner keeps off until asked; Undo; Approve. Limits are their own numbers equal to the planner's. Rules `plot_edit.gd`, data `plot_edit.json`; hand-made plots and bare ground go to the planner with the stored plots; a change re-plans plots only (about 230 ms), no town redraw.
- **Checked:** `plot_edit_test.gd` 59 checks; `--plotedittest` PASS by input events (pick, drag, red past the limit, undo, pick four, merge, delete, suggest again, approve, new lane, rent days, a family built, save and load); 61 rule files 0 failed.
- **Worse / weak:** Merge is greyed for most pairs at the 9.6 m limit; the wedge drag by mouse was in an earlier run, not the final one; the test had to draw its own lane for suggestions.
- **Would tune next:** a higher width limit for hand-made plots; keep a hand-made shape when its approval is taken back; G2 (Fewer / More plots).

### v1.203 · Show a good on the map (T3)
- **What:** right-click a good on the top bar (or pick it in the Map panel, or press "Show on the map" on the Production screen): its picture stands over every maker, holder, user and promised site with the amount; loads on the move are yellow lines with the amount; stuck things are orange with the reason. Right-click again or Esc stops it. Rules `track.gd`, data `track.json`, drawing `track_view.gd`, facts `plot_field.track_facts`.
- **Checked:** `track_test.gd` 40 checks; `--tracktest` PASS by input events in a three-town game (right-click on and off, Esc, Production button, Map panel button, stone and fish, one stuck case, a sea load); 60 rule files 0 failed; fresh start PASS. Cost: 1 to 2 ms to make, 2 millionths of a second a frame after.
- **Worse / weak:** marks with different words can still pile up; frame time in a window not measurable here (software drawing); the stuck fish case in the game is a route, the house case was shown with shellfish.
- **Would tune next:** spread piled marks apart; a line for the trading ship's and outposts' loads; hover a mark for the Production screen's full words.

### v1.202 · The top bar's pictures (T2)
- **What:** eight new pictures rendered in Blender like the rest (porters, mules, tartana, leudo, approval, lime, tiles, stuck); no letters stand in on the bar any more. New models in `icon_models.py`; entries in `icons.json`.
- **Checked:** the full set side by side at bar size (`docs/progress/v1.202/top-bar-pictures-side-by-side.png`); every pair compared at bar size (closest: porters / faith 11, tartana / leudo 15, leudo / coin 15, tartana / faith 16); `town_bar_test.gd` 63 checks; `--barpeek` 0 faults.
- **Worse / weak:** leudo and gozzo are the closest pair to the eye; lime can read as a sheet on a frame.
- **Would tune next:** a square gozzo picture of its own; a lime picture with sacks.

### v1.201 · The new top bar (T1)
- **What:** one thin row of pictures with numbers; the name plate with the town's level in the middle. Left: families and free, room for more, porters and mules free of total, boats free by kind, approval, water, food, fuel, faith. Right: coin with its change a day, stone, wood, lime, tiles as spare (held less promised), stuck. Hover panels with lines to click; a click on a number goes to the cause or opens Production. Test tools moved into the Menu. Rules in `town_bar.gd`, data in `ui.json` `top_bar`.
- **Checked:** `--bartest` PASS by input events (four window sizes: one row, 0 faults, 174 points to spare at 1600 wide; families 77 free 0, porters 4/4, mules 4/6, gozzo 0/13, tartana 0/1 all matched a second count; every hover panel read right; a click on a stuck line and on the stuck number moved the camera; stone opened Production; Test tools opened from the Menu; the name plate switched town). `town_bar_test.gd` 26 checks; 59 rule test files 0 failed; fresh-start PASS; bar numbers cost about 1 ms.
- **Worse / not done:** letters stand in for eight pictures until T2; "promised" covers only approved upgrades and founding sites; porters' and mules' free counts change once a day; four items have no click action.
- **Would tune next:** which reasons count as "stuck"; a wider name plate; the stand-off between green and orange on small numbers.

### v1.200 · The dockhouse stands on a pier (H3)
- **What:** the dockhouse is placed on a dock or pier (its end or a side), not on the shore; it is the harbour's fixed point: route boats, founding boats, the outpost boat and the trade ship come and go from beyond it, and carriers bring boat goods to its pier's landing. A harbour with no dockhouse uses its dock's end as before. Old-save dockhouses stay and count. A click on a dockhouse opens its own panel. Off switch in Test tools.
- **Checked:** `--dockhousetest` PASS by input events through the real menu (placed on a drawn pier, raised by clicks through levels 2 to 5, routes moved to it, refusals, Remove tool); `dockhouse_test.gd` 18 checks; `--dockhouserules` PASS; 58 rule test files 0 failed; fresh-start PASS; save test PASS.
- **Worse / not done:** raising is not checked for room (a level 5 house can end up partly over the beach); piles do not reach the bed in deep water; route lengths shift a little when the fixed point moves.
- **Would tune next:** a room check when raising; the 4 m snap; the 6 m stand-off.

### v1.199 · Berths and water depth (H2)
- **What:** a harbour has one berth for every 4.8 m of free deck side; a boat with no free berth waits a day; each boat needs so much water (gozzo any, tartana 2 m, leudo 3.5 m); a route is refused at a harbour too shallow, with the reason; the water is shaded by depth while the Pier tool is picked; a town with only a pier has a harbour.
- **Checked:** `--berthtest` PASS by input events through the real menu; `berths_test.gd` 21 checks; `--oldroutetest` PASS; 57 rule test files 0 failed; fresh-start PASS; save test PASS.
- **Worse / not done:** shallow bays need a long pier before a leudo can call; a dockhouse on a dock's head blocks extending it (H3); shading is blocky; boats are not drawn at their berths.
- **Would tune next:** the three depths, the berth spacing, the shading's look.

### v1.198 · Piers drawn like paths (H1)
- **What:** a Pier tool on the Build menu: two clicks, one straight line, whole kit pieces, from the shore or from a dock or pier (straight on or at a right angle). Costs wood and stone by length. Boats steer round piers. Joined docks and piers are one harbour.
- **Checked:** `--piertest` PASS by input events through the real menu (straight, T and L from the old dock and from a gentle shore; a steep shore; three refusals; start again; take away); `piers_test.gd` 36 checks; `--pierrules` PASS with save and read back; 56 rule test files 0 failed; fresh-start PASS; save test unchanged.
- **Worse / not done:** a pier alone is not yet a place boats call (H2, H3); the card's picture is a stand-in; a pier can start under a cliff nobody can walk down.
- **Would tune next:** the wood and stone numbers; a proper picture; a joint piece where piers meet.

### v1.197 · Lime kiln and its smoke (E1)
- **What:** branch `kit-limekiln` merged: the kiln's own model, chimney smoke and mouth glow on days it burns lime. Parts F (fishing houses) and O (osteria house) added to the end of the plan at Adam's word.
- **Checked:** smoke check PASS with fresh-start PASS; new `--smokeburn`: a kiln smokes on a real burn day (day 13, 3 lime made) and stops when idle (day 15); 55 rule test files 0 failed.
- **Worse / to tune:** close up the puffs look like stacked cotton-wool balls; from across the town the plume is thin.
- **Would tune next:** softer puff edges, a taller plume seen from far.

### v1.196 · Land routes use roads and carts (D3)
- **What:** a land route between two towns follows drawn lanes and cart roads, goes by cart where a way with no steps joins the two ends, and may change over at a store house. The panel says who carries.
- **Checked:** `land_roads_test.gd` 24 checks; `--landroadtest` PASS with the panel worked by input events (no road 4 mule trips 0.9 carrier-hours; whole road 2 cart trips 0.4; a day: 19 stone by cart; road broken: none by cart); 55 rule test files 0 failed; fresh-start game PASS; save test with a land route PASS.
- **Also fixed:** twelve Test tools switches that did nothing when clicked.
- **Worse / not done:** Movers does not draw land routes; no true pre-v1.196 save with a land route was tested; a town with no store house cannot send stone and is not told why (old).
- **Would tune next:** say in the route panel when the sender has nothing above its keep; draw carts on land routes in Movers.

### v1.195 · Carts take over at the store house (D2)
- **What:** a cart carries for a house going up only where a way with no steps joins a store house to the site; stone comes down to the store house by mule and goes on by cart. The cart shed's card counts those loads.
- **Checked:** `changeover_test.gd` 14 checks (7 stone by mule down the steps, the site's 2 loads by cart); `--changeovertest` by input events PASS; every rule test 0 failed (54 files); fresh-start game PASS; save test PASS.
- **Also fixed:** the cart shed's and mule stable's cards ran off the screen with long text.
- **Worse / not done:** a town with a cart but no store house loses the cart's help for its building sites; the game check shows the card but not a cart reaching a site.
- **Would tune next:** D3, so that a cart road between two towns carries goods by cart.

### v1.194 · Cart roads (D1)
- **What:** a Cart road tool beside Roads: a lane with no steps, refused where too steep (climb over 1 in 5, or hillside over 0.35), red stretch and reason while drawing, ground shaded green / amber / red while the tool is picked.
- **Checked:** `--cartroadtest` in a real window by input events: PASS (shading shares within 1.5 points of the map script on all three islands; uphill road refused; the Capraia road drawn in 8 clicks, 155 m, top 4.6 m). `cart_roads_test.gd` 19 checks (152 m and 78 m by the script's rule; Palmaria not joined). Every rule test 0 failed (53 files); fresh-start game PASS; save test with a cart road PASS.
- **Readings:** own tool-bar button; checked every metre (a touch stricter than the script); only the clicked line is checked, not the smoothed curve.
- **Worse / not done:** a cart road looks like a lane once the tool is away; shading is in 2 m squares.
- **Would tune next:** a different surface for cart roads (ruts, or a lighter gravel), and D2 so carts hand over at store houses.

### v1.193 · Food is carried first (C2)
- **What:** on a day short of carrying, shared carriers take food for the stalls, then building materials and houses going up, then everything else. No player setting. A day with enough carrying is unchanged.
- **Checked:** `carry_order_test.gd` 21 checks; `--carryordertest` at day 60 with carriers at a quarter: food sold to 73 families in order, 1 with no order; every rule test 0 failed (52 files); fresh-start game PASS; save test PASS.
- **Readings:** food = the food need only (not wine or oil); materials = stone, wood, clay, tiles, lime to the stock; firewood to the wood store is "the rest".
- **Worse / not done:** a short day is worked out four times (about 40 ms, not 10); fuel now runs short before food does.
- **Would tune next:** whether firewood should rank above pottery and clothing within "everything else".

### v1.192 · The Piazzetta card is in the Build menu (B5)
- **What:** `piazzetta` added to `play.json` `services`, so the card shows under Build > Town and water, with a price and its own picture. The panel's words follow the pointer while drawing; right-click and Esc start again; a refusal stays on screen.
- **Checked:** `--b5test` in a real window, input events only: PASS. It drew a piazzetta, put a stall on it, and reached the piazzetta's market list, the main market's caps, the mule lock, the slipway and the second-well question the same way. Every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Worse / not done:** the test is slow (15 minutes). A3's Boats tab not reached by input events. The slipway's card picture is out of date.
- **Would tune next:** give the piazzetta a ghost of the whole rectangle from the first click (a default depth), so it reads as a square sooner.

### v1.191 · Lock a mule to a building (C1)
- **What:** a mule can be locked to a store house, a stall or a maker's house from its card; it carries only that building's goods. The stable's card lists the locks.
- **Checked:** `mule_locks_test.gd` 17 checks (Adam's fish shortage: 3 of 8 without a lock, 8 of 8 with one); `--mulelocktest` at day 60 PASS; every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Also fixed:** the store house's card was wider than the screen in a busy town.
- **Worse / not done:** docks do not use locked mules; the shortage was not seen in the scripted game itself.
- **Would tune next:** C2, the fixed carrying order, which changes who gets the roaming carriers first.

### v1.190 · A second well, or a new town (B4)
- **What:** a well on a spring within 80 m of a founded town's well brings a question each time: a second well for that town (own piazza, water, area counts, no new town) or a new town.
- **Checked:** towns rule test 69 checks; `--secondwelltest` PASS on Giannutri's closest springs (37 m); both answers saved and loaded (save test PASS twice); every rule test 0 failed; fresh-start game PASS.
- **Readings taken (ask Adam):** near = 80 m; the second well costs what a well costs (30 coin) plus levelling stone, paid by its town at once; it also meets the "piazza" need; no stalls on its piazza.
- **Worse / not done:** two towns on springs this close share a name; the second piazza cannot be enlarged.
- **Would tune next:** let stalls stand on a second well's piazza, as on a piazzetta.

### v1.189 · Piazzettas count for town level (B3)
- **What:** the town level's piazza area is the total of the main piazza and the town's piazzettas; the town card shows the total and its parts.
- **Checked:** towns rule test 60 checks; `--pzleveltest` at day 40 PASS; every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Reading taken (ask Adam):** the "built round" share is still judged on the main piazza only; a bare piazzetta counts in full. Should a piazzetta count only if it has a stall or buildings on its edge?
- **Worse / not done:** the test shows the piazza requirement met, not a level gained (a chapel was also missing).
- **Would tune next:** B4, whose second-well piazza joins the same total.

### v1.188 · No paving behind houses (A4)
- **What:** a back wall is never paved and never becomes a front when a lane is drawn behind it; leftover ground along house backs stays ground. Fronts, sides and through plots as before.
- **Checked:** `--backlanetest` PASS (110 of 113 spots paved by the old rule, 0 now); rule tests 0 failed; fresh-start game PASS; save test PASS; `--aprontest` PASS.
- **Worse / not done:** round a bend a neighbour's side wall can still be paved towards a lane behind (7 of 429 spots in one case).
- **Slip on the way:** the first fix (the wall rule the plan named) left 168 of 193 spots paved. The leftover-pocket paving was the larger cause.
- **Would tune next:** decide whether a side wall should be paved only towards the lane its own front is on.

### v1.187 · Markets on piazzettas (B2)
- **What:** stalls may stand on a piazzetta; each piazzetta is its own market with its own cap list on its card; reach is from the stall; store houses share between markets by each one's cap.
- **Checked:** `piazzetta_market_test.gd` 16 checks; `--pzmarkettest` at day 60 PASS; every rule test 0 failed; fresh-start game PASS, save test PASS, A1 market test PASS.
- **Worse / not done:** tested with a shortened walk, not a real hilltop; one "capped" line per good on the Production screen, not per market.
- **Slips on the way:** three spacing rules each refused a stall as "too close to the piazzetta"; a wood store is not on the list of piazza stalls, so the first fix missed it.
- **Would tune next:** B3 (area counts for town level), then show each market's reach when its card is open.

### v1.186 · Draw a piazzetta (B1)
- **What:** a new tool draws a small rectangular square by three clicks. Levelled, walled where cut, paved, paid by its town (20 coin, 4 stone per 100 square metres, plus levelling stone). Plots line its edges. Never over a house, plot, building or lane.
- **Checked:** `--piazzettatest` at day 30 PASS (flat and slope; houses and family levels unchanged; over a house refused); save test with both built PASS; every rule test 0 failed; fresh-start game PASS.
- **Worse / not done:** drawing by mouse not seen by eye (script only); two odd wedge-shaped paved patches beside the flat one; no stall on it and no town-level credit until B2 and B3.
- **Slip on the way:** the test said no plots faced the piazzetta. The plots were there; the test was counting built houses, not planned plots.
- **Would tune next:** look at the wedge patches; let the tool take a fourth click for a slanted side if Adam wants shapes other than rectangles.

### v1.185 · A town with no dock is reached by gozzo (A3)
- **What:** either end of a sea route with no dock = gozzo only, beached, 4 units a day by porters. Stone and timber no longer need a dock. A bigger-boat route to a dockless town stops and says why.
- **Readings taken (ask Adam):** (a) a town with no dock may also SEND by gozzo from its beach; since it has no dock to click, the route panel is on a new Boats tab of its town card; (b) beached stone and timber load at the same rate as other goods, 4 a day at each beached end (fewer if the town has few porters: stone is heavy to carry); (c) "harbour" means a dock, a boat ramp does not count; (d) founding boats, outposts, the trading ship and land routes are not changed; (e) with "Boat loading free" switched on (Test tools) the old rule applies, because beaching belongs to the loading rules.
- **Checked:** docks 27, routes 39, haul 29 checks, 0 failed; `--gozzotest` at day 90 PASS; every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Worse / not done:** the gozzo to or from a dockless town is not drawn at sea (as before for a beached far end); the town card is wider on the Boats tab.
- **Slip on the way:** the scripted game's own check still demanded the old rule ("stone is not landed on a beach") and failed; it now checks the new one.

### v1.184 · A new town buys at the door (A2)
- **What:** at town level 1 families take goods straight from the maker's house, within the need's reach of that house; no stall, no seller. From level 2 the stall is needed again.
- **Readings taken:** (1) "lowest town level" = level 1, Landing (`trades.json` `direct.level`); (2) reach from the maker's door uses the need's own limit; (3) neighbours are served at the door first and only the rest goes on to a store house or stall, so a stall built early still works; (4) the market cap covers door sales; (5) a stall with nothing on it is not reported as a problem while the doors are selling that good.
- **Checked:** `tests/direct_test.gd` 20 checks, 0 failed; `--directtest` PASS (9 families from a door at level 1, 0 at level 2); every rule test 0 failed; fresh-start game PASS.
- **Worse / not done:** a town that reaches level 2 with no stall loses the good overnight (the town card warns in amber beforehand); the "why not" line for a hungry family at level 1 still names the stall.
- **Found on the way:** `--wellclick` passes in a windowed run and fails in a headless one, so the failure noted at v1.183 is only about headless clicks.

### v1.183 · A market can hold goods back for the boats (A1)
- **What:** a daily selling cap per good for each town's market, set on a new MARKET tab of the town card (click the well). Blank = no limit, 0 = not sold. What is over the cap stays in the store house for a boat route.
- **Readings taken:** (1) one list per town until part B makes each piazzetta a market; (2) a family that makes the good still eats its own, the cap is on what the stalls sell; (3) from "no limit" the + button gives 5 and the - button gives 0; (4) a store house passes only the cap's worth on to the stalls, so carriers are not used for goods that will not be sold; (5) a good kept in the town's stock stays in the stock.
- **Checked:** `tests/market_test.gd` 29 checks, 0 failed; `--markettest` PASS (fish 24 / 0 / 2 / 24, cap found in the save); every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Worse / not done:** the in-game test presses buttons directly because mouse clicks on the card's tabs do not land in a headless run; `--wellclick` fails for that reason and did before this version. Not fixed.

### Planner review (P1) · report only, no new version
- **What:** `claude/planner-review.md`: every rule the plot planner follows, in plain words and in order (46 rules); a picture of each odd case with its cause; Adam's two examples explained; ten tick-box questions. Pictures in `docs/progress/planner-review/`.
- **Changed in the game:** nothing. The label stays v1.182.
- **Worst case found:** a small loop of lane fills with overlapping triangle plots.
- **Not done:** plots round a piazza and a lane ending at a piazza edge were not pictured; Adam's exact triangle was not reproduced (the test junction got a wedge house instead); slopes only on the `hillside` example.

### v1.182 · A house and its annex are one box (R10)
- Boxes view: a house and its annexes are one box. The highlight goes round both.
- **Checked:** `--annextest` PASS; fresh-start game PASS. Before and after picture in `docs/progress/v1.182/`.
- **Not shown in a picture:** the yellow highlight. The picture run does not draw the highlight layer (the same
  trouble that lost the v1.176 picture). The test reports the highlight's outline has 12 corners where the
  house alone has 4, so it goes round both, but nobody has looked at it.
- **Seen on the way:** the test's houses stand partly in the sea, because the fork was laid by the shore; that
  is the test's doing, not a change.
- **What got worse:** nothing found. In the normal (houses) view nothing changed: an annex is still built as its
  own small piece of house.

### v1.181 · Boats use the boat ramp (R9)
- One fishing boat lives on each ramp near a fishing house: rests on it, slides off in the morning, is hauled
  back in the afternoon. The fixed boat is gone; a ramp with no fishing house near stands empty.
- The ramp is solid underneath (rubble to the beach and sea bed) and has a paved landing behind its top.
- **Checked:** ramp rules 16 checks 0 failed; `--ramptest` PASS; fresh-start game PASS; `--savetest` (30 days)
  PASS; all rule tests 0 failed. Pictures in `docs/progress/v1.181/`.
- **Not as the plan asked:**
  - The frames are separate runs at chosen times of day, not frames a second apart from one run.
  - "Where the ground behind is higher, cut in with a short retaining wall" was not built. A ramp is always set
    at the water's edge, so its top (1.2 m up) starts above the ground; on the steeper shore tried the ground
    came up to it within 1.5 m and the landing simply ends there. If a shore rises faster than that, the hill
    covers the back of the landing rather than being cut away.
  - The steps at the back of a landing (ground not met within 8 m) are written but did not come up at either
    test spot, so they were not seen in a picture.
  - R8 with a ramp, and a dock piece beside a ramp, were not tried; the deck height they share was not changed.
- **What got worse:** the boats that moor off the shore still sit close beside the ramp; on a shallow beach
  the boat slides the last metres through water only ankle deep.

### v1.180 · Buildings face the road (R8)
- A building placed beside a lane turns to the lane's angle with its door towards it; R / T turn it by hand
  from there; kept in the save. Old saves and buildings away from a lane are as before.
- **Checked:** `--facetest` PASS (chapel, store house, mule stable, shrine, wood store; R by hand; save read
  back); fresh-start game PASS; `--fixedtest` and `--savetest` (30 days) PASS; all rule tests 0 failed.
- **Checked by eye:** the chapel's door and the store house's front face the lane (pictures). **Not checked by
  eye:** the churches, boat houses, cart shed, olive press, lime kiln, mill and salting house; their door is
  entered as the model's front, as the others are. If one faces the wrong way, change its `door` in
  `households.json` (`[0, -1]` is the back).
- **The older `--ghosttest` fails, and failed the same way at v1.179** before this change: on the island its
  first lane has no spot level enough for a boat house at turn 0. It was not mended here.
- **Seen, not changed:** away from a lane, a boat house, cart shed or olive press turned with R swaps its
  footprint but its model does not turn (so since v1.147). Beside a lane it now turns properly.
- **What got worse:** a building can no longer be placed square to the map beside a slanting lane without
  `--noface`; the pads under a shrine or wood store show as tall pale blocks on a slope (as before, but a
  turned pad makes it plainer).
- **For Adam (end of the plan):** should stalls on a piazza face its middle or its edge?

### v1.179 · Paving from the front to the lane (R7)
- Paving before a house front now reaches the lane's edge (up to 4 m), in the lane's own surface.
- The dark strip was the old grey-cobble apron beside a pale earth lane, not the side of the house base.
- **Checked:** `--aprontest` PASS (24 bare spots of 196 before, 0 now); fresh-start game PASS; all rule tests
  0 failed.
- **Not as the plan asked:** the pictures are on the island but on gentle ground (the ground falls from 3.4 m
  to 1.7 m across the test lane), not a steep slope. On a steep cross-slope the paving follows the higher of
  the lane and the ground, as the old apron did; that was not looked at in a picture.
- **Found on the way (for the planner review, P1):** when a lane is moved away from built houses, the planner
  can lay a new "infill" plot in the strip between a built front and its lane, in front of the door.
- **What got worse:** beside a paved lane the fronts lose the contrast of a separate grey apron; plot outline
  lines still show across the new paving until the plot is built.
- **Slip:** the first v1.179 commit went out with the label still saying v1.178 and without these notes (a
  typo stopped the notes script but not the build). The next commit put both right.

### v1.178 · No stone fill inside a block (R6)
- The inside of a block of lanes is the island's own ground: no cobbles, no levelling, no court walls, no
  bare-earth tint. Old look: flag `--blockpaving` or `fill.block_paving` true.
- **Had to stay paved or built, and why:** the cut behind a house dug into the hill keeps its retaining wall
  (without it the hill covers the house's lower windows) and has a floor, because the hill is not drawn in the
  cut; the floor is now plain earth. The thin paving beside a lane stays for R7.
- **Checked:** `--blocktest` PASS (old rule 60 of 76 spots levelled, new rule 0); fresh-start game PASS; all
  rule tests 0 failed. Pictures in `docs/progress/v1.178/`.
- **What got worse:** on steep ground the inside of a block is now a rough slope, where before it was flat
  terraces; yard things (pots, washing, wells) that stood on the paving now stand on the slope. The test block
  in the picture was put on a rocky crag (the highest ground near the town), so it shows the roughest case.

### v1.177 · Chapel and church reach further (R5)
- Chapel reach 260 to 300, church reach 300 to 400 (Adam's numbers); `TUNING.md` has both.
- The two "too far" houses: the cause was the missing link across the piazza (fixed in v1.175), not distance.
  `tests/reach_test.gd` lays the town out the same way: before R3 both houses are cut off; after R3 the east
  home is 56 to 110 effort from the stalls (limit 220) and the west house 65 to 126 from the chapel (limit
  300), for a lane that is level, climbs 6 m, or climbs 12 m.
- **Checked:** reach test 12 checks, 0 failed; all rule tests 0 failed; fresh-start game PASS.
- **Not checked:** Adam's own saved town was not to hand, so the test town is a copy of what he described,
  not his save. If one of those houses still says "too far" in his save, the save itself is needed.
- **What got worse:** nothing found. A chapel or church now serves a wider ring, so a second one is needed later.

### v1.176 · No lane across the paving (R4)
- A path clicked across the piazza is red over the paving and is not kept, with a short reason; one that ends
  at its edge is kept. Old lanes across a piazza are left alone.
- **Decided without asking:** a path may come 1 m in from the edge (`lane.paving.edge`), so ending "at the edge"
  does not need a pixel-exact click; a click well inside the piazza is refused, not moved to the edge.
- **Checked:** `--pavingtest` PASS (day 12 town); `--roundtest`, `--fixedtest` PASS; rule tests for lanes,
  stored plots, piazza, households and trades 0 failed. The scripted game draws no lane by clicks, so the
  fresh-start game was not run again for this version. No picture: the picture run stalled on a clash with the
  `--ghost=` flag and was dropped.
- **What got worse:** a lane can no longer be ended in the middle of a piazza (v1.165 moved a corner to meet
  such a lane; that still happens for a lane that reaches the edge).

### v1.217 · Country cottages (15 Dec 2026, chat session)

- **What:** stand-alone cottages come up by themselves round a cistern (three models from Adam's pictures, levels 1 and 2).
  Rules `cottages.gd`, data `cottages.json`; drawn by `_cottage_node` in `plot_field.gd`; kit merged from `kit-cottages`.
- **Decided without asking:** spots are approved at once and shown as green outlines; ordinary plots are no longer suggested
  on a cistern's ground; a yard may be dug in up to 1.9 m; the tight yard leaves the loose things out.
- **Checked:** `cottages_test.gd` 55 checks; all rule test files 0 failed; `--cottagetest` PASS in a window by the Build
  menu and a click (4 came up, one taken away, families settled, level 2 models, save and load the same); fresh start run.
- **Worse / weak:** on steep ground a cistern gets fewer than 8 homes (4 on the test's one lane), where fitted plots
  could fill it. The trees and bushes of the hill do not make room for a yard beyond what they do for any house. Frame
  rate with many cottages not measured on a real graphics card. A cottage's upgrade shows a redraw late, as every house's does.
- **Would tune next:** a second look at the cottages' triangle count once Adam's freeze log is in; a short path from the steps to the lane.

### v1.218 · Arrows you can read (live goods L1, 15 Dec 2026, unattended run)
- **What:** arrows along the lanes, joined, side by side, chevrons and one large head, no numbers, coloured by trip
  effort (green under 120, yellow to 180, red over); maker-to-store and store-to-workshop lines; card words; own
  pictures for fish, food and salted fish.
- **Decided without asking:** a sea route counts as quick; "with steps" is said when climbing is 40% or more of the
  effort; the white outline goes round each place a line ends at, and each store a line leaves; a workshop house gets its
  plot outline grown by 0.6 m.
- **Checked:** `live_arrows_test.gd` 27 checks, 0 failed; all rule test files 0 failed; picture run under xvfb (about
  6 minutes): 7 fish loads in the test game, 3 in to the dockhouse and 1 out, side by side; card words printed.
- **Worse / weak:** chevrons are small from high up; every trip in the test town is quick, so yellow and red were seen
  only in the rule test; right-clicking food is unchanged (question for Adam in the handoff).
- **Where the run is:** L1 published; next L1b.

### v1.219 · One picture, one number (live goods L1b)
- **What:** marks are a picture on a pale tile and one number on a dark box, red when something is wrong; words moved to
  the cards; the short food panel; foods seen are saved; new tuna and bread pictures.
- **Decided without asking:** a family "has" food when every food need its level has is met; marks merge only with marks
  of the same kind (holders with holders, makers with makers) and never stuck with plain; a workshop shows 0 for its
  input (the rules keep no stock at a workshop yet); a site shows what is still promised to it, in the blue site colour.
- **Checked:** `track_test` 46, `food_panel_test` 11, all rule test files 0 failed; picture run: badges, and the panel with
  none, some (the 5 foods the test game made) and all 7 foods.
- **Worse / weak:** the "none" panel picture still shows salted fish, because the town holds 9 (a food held counts as seen);
  a truly empty panel happens only in a new game. The food panel cannot be switched off from Test tools.
- **Where the run is:** L1b published; next P1.

### v1.220 · Plots suggested only when asked (live goods P1)
- **What:** drawing a road suggests no plots; Change plots, Suggest plots, drag along one side (or click for that side
  between junctions); Clear suggestions; the setting in Test tools; asked stretches saved; old saves keep their
  suggestions until cleared.
- **Decided without asking:** a plot belongs to a stretch when its front is within 5.5 m of the stretch's lane, on the
  asked side, and its own lane is that lane; a drag picks the lane nearest both its ends; scripted games and tests use
  "along every road" unless they pass `--askplots` (a load keeps the save's own setting); lanes further than 35 m from
  every asked stretch are not planned at all.
- **Checked:** `suggest_test.gd` 19 checks; all rule test files 0 failed; `--p1test` by real input events (road by two
  clicks and Enter: no plots; Suggest plots and a drag: 4 plots, all on that side and in that stretch; one approved by a
  click and the Approve button; a second road 40 m away: the same plots, nothing new; save and load: the same).
- **Timing (cloud machine, three-town game):** planning the town's plots 1.2 s along every road, 0.9 s when asked;
  finishing a road by Enter about 9 to 11 s here in both, so most of a road's time is not the planner.
- **Worse / weak:** the first picture of the asked plots is from high up; the suggestions' outlines are faint.
  Finishing a road is still slow in this cloud machine (not measured on Adam's PC).
- **Where the run is:** P1 published; next L4.

### v1.221 · Stone breakwalls (live goods L4)
- **What:** Breakwall in the Build menu's harbour group, drawn corner by corner from the shore or a wall's end; grey
  boxes; stone by length, half back when taken away; refused across land, deeper than 12 m, under 4 m a run, through
  piers, docks, ramps and buildings, over 160 m, or when it would shut a harbour in; saved.
- **Boats:** route, outpost and trading boats steer round it (SeaLanes blocks, as piers); fishing, anchovy and ramp boats
  keep their courses off breakwalls and drawn piers, and take a course with bends (by SeaLanes) when no straight one is
  clear. That way-finding is in `BoatRoutes.plan`/`along` for L3 to use.
- **Decided without asking:** a start within 4 m of dry land counts as the shore; one within 3 m of a wall's end joins it;
  boats keep 2.5 m off; a run may lie a quarter on land (its start on the shore).
- **Checked:** `breakwall_test.gd` 15 checks; all rule tests 0 failed; `--l4test` by input events (an L built, 34 stone;
  no course of 5 routes and 9 fishing boats crosses it, 4 fishing boats go round piers with bends; a ring round the
  harbour refused as shutting it (by the rule the tool uses; the test's clicks for it landed after Esc had left the
  tool, so that ring was checked by the rule, not drawn by clicks); save and load the same).
- **Worse / weak:** the shut test lifts the depth and length limits for that one step (the harbour round Porto Vecchio's
  dock is deep and wide). The placeholder has no boulders and no preview depth colours.
- **Where the run is:** L4 published; next U1.

### v1.222 · Scaffolding on upgrades (live goods U1)
- **What:** works on approved upgrades (`BuildingWorks`), scaffolding on open walls, old level until done, new height in
  the same refresh, card words, saved. Mends v1.221: the Breakwall Build card had no picture (ui_test caught it); it
  now has a placeholder drawn over the dock picture.
- **Decided without asking:** a work takes 1.0 game day by the game's clock (speed included); approving again while it
  stands does nothing; boats that come with a fishing house's upgrade change when it is paid (as before), not when the
  work ends; scaffolding lifts every 2 m up to the house's present height.
- **Checked:** all rule tests 0 failed (ui_test 161 checks after the picture); `--u1test` PASS: three approved, 75
  scaffolding pieces, old levels while it stood, the card "about 12 hours left" at half a day, a save and load in the
  middle, then all three up a level and taller in the same refresh (838 ms), scaffolding gone; ten at once 22 ms.
- **Worse / weak:** finishing a work costs one whole refresh (about 0.8 s here); several finishing in the same moment
  share it. The test approves by the game's approve call, not by clicking the card's button.
- **Where the run is:** U1 published; next L2.

### v1.223 · Live fish: the rules, switched off (live goods L2)
- **What:** `LiveFish` (rules), joined to the daily sum in plot_field; Test tools switch, flags; saved.
- **Decided without asking:** the day's ways come from the daily sum; the live rules act them out (Claude's reading of
  "carriers are shared"): with live fish on, the daily sum spends no carrying work on fish, and fish loads use the
  town's own mules and carts (two porters where it has neither). **Boats go out at dawn (07:00), not 04:00**: this game's
  day starts at dawn, and a trip across the turn of the day would need the night boats' clock; home between 12:00 and
  14:30 as asked. Families shop at their nearest fish stall within food reach. Tuna stays on the daily sum. Shipped fish
  (routes, trade post) is not yet taken from the live stores (counted 0): to do with L6.
- **Checked:** `live_fish_test.gd` 24 checks (loads, stone spaces, 30 days to the last fish, slow against fast, no
  carrier, no way and a lane drawn again, a stall removed under a load, a shopper whose home went, a save mid-trip,
  spoiling); `trades_test` 141; all rule tests 0 failed; `--l2check` PASS (off: 89 of 89 fed; on, days 1 to 4: 89, 89,
  82, 81; every fish counted in both towns; save at 13:00 with loads on the road, loaded the same).
- **Not checked:** a side-by-side run of v1.217 against this build with the switch off (the off path skips every new
  rule, by its code, but no 30-day comparison was run).
- **Where the run is:** L2 published (off); next L3.

### v1.224 · The harbour matters (live goods L3, behind the live fish switch)
- **What:** parking at anchor / ramp / berth chosen by the quickest trip (`LiveFish.pick_parking`, `_live_park`);
  rowing time in data; route and outpost boats keep first claim on berths; berths must suit a gozzo; card line; no
  beached-boat loss with live fish; moorings never under a deck; courses checked every metre.
- **Decided without asking:** walking along a deck is counted as its length from the berth to the pier's root, added to
  the lane walk (the lane graph itself is not changed); a ramp holds one boat; anchoring takes 45 minutes of rowing.
- **Checked:** `live_fish_test.gd` 27 checks (anchored 15:40, ramps 14:55, a dock beside the store 14:40 for the last fish
  in the store); `breakwall_test` 15; `--l3test` PASS (a second pier beside the first; 10 days with live fish on, 110
  courses, none across a deck; 4 boats at berths, 2 anchored; the card line; every fish counted).
- **Part:** the boat is not drawn at the berth it uses; a house whose boat has no way out does not say so on its card;
  the picture of the three set-ups is the rule test's hours, not three pictures. 3 of 9 fishing boats in the test stay
  moored for want of a clear course past the new pier (drawing only).
- **Where the run is:** L3 published; next W1.

### v1.225 · Calm water behind breakwalls (live goods W1)
- **What:** `Calm` (24 rays to 90 m; land and breakwalls block, piers do not); open / half / calm; dock crane and quay
  hands and beached loading faster in calmer water (open = as before); fishing boats' unloading time with live fish;
  the parking choice counts it; tint while drawing; card words.
- **Decided without asking:** the plan's times (calm = plain, half = 1.5 times, open = twice) are turned round so that
  open water keeps today's time and calmer water is quicker ("a gain, not a fine on old towns"); the calm of a town's
  harbour is read at the head of its first dock; the tint is worked out when a corner is clicked (about 0.5 s here),
  not every frame. Water is not drawn flatter.
- **Checked:** `calm_test.gd` 7 checks; all rule tests 0 failed; `--w1test` PASS (the dock's berth open 0.54, half 0.17,
  calm 0.00 as walls go up; unloading 30 / 23 / 15 minutes; a beached boat lands 8 in calm water, 4 in open; the card;
  the Breakwall drawn by clicks with 13 squares tinted; calm inside it after a save and a load).
- **Worse / weak:** a corner click now takes about half a second longer while the tint is worked out.
- **Where the run is:** W1 published; next L5.

### v1.226 · See live fish happen (live goods L5, behind the switch)
- **What:** `LiveView` draws each live load (block + badge, joined when close); fish marks and the food panel's fish
  number read the live counts; the map's marks rebuild every five game minutes while fish is shown; family card lines.
- **Decided without asking:** a shopper's badge shows within 45 m of the camera or 40 px of the mouse; badges float
  4.5 m up and to the side of the carrier.
- **Checked:** all rule tests 0 failed; `--l5test` PASS (185 looks, 0 mismatches between the marks and the fish truly
  there; badges on the road; the family card).
- **Part:** no picture of a store house filling (no store house takes fish in the test town); the Production screen's fish
  graph still reads the daily records.
- **Where the run is:** L5 published; next U2.

### v1.227 · Materials carried to the house (live goods U2)
- **What:** set-aside goods carried in real loads before the building time runs; card counts and Call it off; map arrows,
  marks (what has come; red when no way) and moving loads for stone, wood, lime and tiles; saved.
- **Decided without asking:** the goods leave the stock at approval (that is the setting aside); two porters a town plus
  its mules and carts carry them, outside the daily carrying sum (Claude's reading of "the same allowance": not wired in
  yet, so food carrying is not touched); a cart may go anywhere (no step check yet); the builders' coin goes back on a
  call-off with the goods. Also: with live fish, families the daily sum would have fed fish shop first (L6 tuning).
- **Checked:** `works_carry_test.gd` 13 checks; all rule tests 0 failed; `--u2test` PASS (4 approved, one called off with
  its stone back; loads to the three houses; all carried in 0.5 game hours; all three up a level two days later).
- **Part:** loads do not come out of the daily carrying allowance; carts ignore steps for these loads.
- **Where the run is:** U2 published; next L6.

### v1.228 · Live fish on (live goods L6)
- **What:** the off/on comparison (`--l6test`), a day-change fault mended, shopper order tuned, the switch on.
- **Checked:** `live_fish_test.gd` 30 checks; all rule tests 0 failed; two-town and three-town games 30 days off and on:
  89 of 89 fed both ways, 0 spoiled, the same approval and coin; end of day +5% and +2%, game step +0.24 ms (cloud).
- **Also checked:** the scripted fresh-start game with live fish on: PASS. The freeze log names "live fish" as a part.
- **Not checked:** a separate one-town game; Adam's own PC; a run with Suggest plots "when asked" (scripted games keep
  "along every road", or the scripted town would stop growing).
- **Decided without asking:** turned the switch on, as the plan says to when every fish is counted and the tests pass.
- **Where the run is:** every chunk ticked or marked; the handoff is `claude/handoff-2026-12-16-live-goods-run.md`.

### v1.229 · Arrows like the agreed picture (live goods L1c, added by Adam on 16 Dec)
- **Order:** Adam added L1c "before L6" while the run was going; it was found when L6 had already been published (the
  re-read rule came in the same push). It was done next, as its own version.
- **The stubs' cause:** the short links from a house's or stall's door to the lane at either end of a way (most 1.3 to
  3.5 m, measured in the picture run); links of 3.5 m or less are no longer drawn. No trip is left out.
- **Checked by looking at `docs/progress/live-goods/L1c-side-by-side.jpg`:**
  - Thinner, a joined line a little thicker: **yes**.
  - Seen from high up, without the two ways touching: **yes** (sizes grow with the camera's distance).
  - A pale edge you can see, a faint dark outline, a clear gap between the two ways: **yes** at normal height; from high up
    the gap is narrow but there.
  - Smooth corners inside the lane, no sharp points, steps or overlaps: **yes** at the bends; at the junction by the
    dockhouse **yes**.
  - More chevrons, evenly spaced along the whole route, small and dark: **yes**.
  - One whole straight head, stopping just outside the building and pointing into it, on the ground, never on a roof:
    **yes** (dockhouse, fish stall, the potter's house); part of the dockhouse's head is hidden by its dark placeholder box.
  - No odd stubs: **yes**.
  - The white outline round the building's shape as seen on screen: **yes, in part**: round the dockhouse, thinner and
    fainter than the target; not visible on the small stalls from high up (first try: 0.12 m too thin; second: 0.35 m).
  - Both ways on one lane, a bend, a join, a slow (yellow) trip: **yes** (clay to the potter, effort 178, slow).
  - Badges on moving loads beside the new lines and round the bends: **not checked by picture** (they ride on the way
    as found, not the rounded one; close to it).
- **Tests:** `live_arrows_test` 27, `track_test` 47, all rule tests 0 failed.
- **Where the run is:** every chunk ticked or marked; the handoff is written.

### v1.230 · Trees (chat session, 16 Dec 2026)
- **What:** Adam's five trees in the game (README, "Trees (v1.230)"). This brings trees back after they were taken out in
  November; he asked for it.
- **Decided without asking:** where they go (olive terraces, marked woods, a light scatter elsewhere), how many, and sizes
  of 0.55 to 1 of the model; trees vanish where the town builds; the woods' green tint on the ground is left as it was;
  woodcutters do not fell them.
- **Checked:** all 78 rule tests pass; pictures before and after in `docs/progress/v1.230/`, browser and PC renderer. In the
  ready-made town 19 trees gave way to buildings. Working out the trees after a change takes about 5 ms; start-up 0.3 s.
  Frame time on the cloud's software renderer +8% to +18% in three island views.
- **Not checked:** frame rate on Adam's PC. The button was not clicked in a test.
- **Seen, not from this change:** on empty land with `--notrees`, `_ui` in plot_field.gd reads the households data before it
  is loaded (script error); with trees on it is loaded by then.
- **Worse / weak:** leaves in shade are dark; trees near the camera can hide what is behind them.


## Run: plot drawing (unattended, 16 to 17 Dec 2026; brief `claude/plot-drawing-plan.md`)
Rollback point: commit `86535b5` (v1.230 · Trees), tagged `before-plot-drawing` here; the tag could not be pushed from
the cloud session (GitHub refused the tag push), so it is named by commit. The switch "Draw plots" stays off until D5.
Side branches: the work in progress was kept on this session's branch `claude/sleepy-ptolemy-clebvj` (pushes to other
new branches are not allowed from here), not `run/draw-D1`.

### v1.231 · Draw plots: drawing a zone (D1; switch off)
- **What:** the new plot tool (README, v1.231). Rules in `plot_draw.gd`, input and drawing in `plot_field.gd`, buttons in
  `game_ui.gd`, numbers and words in `data/plot_draw.json`.
- **Decided without asking:** the round buttons while drawing go round the shape where they are furthest from its lines
  and the pointer, and hold still once the pointer comes within 120 points (the first tries put them under the next click
  or a line being pulled). Backspace also takes back a point but never puts the tool away. Leaving the tool drops a shape
  half drawn (Undo brings it back). The zone tint is a pale cream.
- **Checked:** `--drawtest` by real clicks in the saved scripted town: PASS (five points along a 68 degree bend, the first
  three on one lane edge; the finished outline has 52 corners on the lane edge, none off it by 0.01 m; X off and on;
  a line pulled into a dot; a dot pulled; the tick button; Ctrl+Z and Ctrl+Y; right-click and Esc; a square half over a
  house: no ground of the house in the zone). The tick took 27 ms. Pictures in `docs/progress/plot-drawing/D1-*.jpg`
  (bend, normal and high; round a house; a 44% slope, normal, high and low).
- **Mended on the way:** loading a save in a newly opened game with an outpost's boat out gave a script error every
  frame (`outpost_ends`: its rules were not read yet).
- **Not checked:** how it feels with a real mouse on Adam's PC. The test's waits include the cloud's slow software
  frames, so a whole tick-button press there takes seconds; the tick itself is 27 ms.
- **Worse / weak:** while drawing, a button can still sit where a far next point would go (pan or click past it).
  Godot exits with an abort message after every test run here; it did so before this run too.

### v1.232 · Draw plots: houses in the zone (D2; switch off)
- **What:** the planner fills a zone (README, v1.232); planned houses are stored with their zone.
- **Decided without asking:** planned houses are stored, not planned again each time (so a new zone or a road never
  shuffles them); the front bar is white (yellow when no road reaches it, from D4); back yards are not worked out in
  the quick planning runs while the switch is on (they come with the next full redraw, as they did).
- **Checked:** by real clicks (`--drawtest`): one whole side of a 90 m lane gives exactly the houses Suggest plots gives
  (7 of 7 at the same spots, none differ); a bend, a piazza edge and a 44% slope keep every house inside its zone.
  Rule tests pass. Side by side: `docs/progress/plot-drawing/D2-side-by-side-suggest-and-drawn.jpg`.
- **Tick:** 0.31 s headless in the cloud (aim was half a second); 0.46 to 0.69 s in the picture runs, where the
  software renderer shares the machine. Cloud numbers.
- **Worse / weak:** a zone along a short piazza edge got only one house (the piazza's own row rules). The round buttons
  by a ticked zone come in D3; until then planned houses are approved with the Approve plots brush.

### v1.233 · Draw plots: the buttons by a zone (D3; switch off)
- **What:** the round buttons by a ticked zone and on each planned house (README, v1.233).
- **Decided without asking:** small per-house buttons hide under 34 screen points; undo steps are not saved with the
  game (after a load, undo reaches back to the load); plus and minus work on the zone's longest run that allows it;
  a zone whose houses have all been approved or taken away is forgotten; a click on a zone's house picks the zone up.
- **Checked:** by real clicks (`--drawtest --drawfrom=D2`): PASS. Minus 5 to 4, plus back to 5 (127 ms); a corner pulled
  outwards keeps all 5 houses exactly where they were (re-planning 357 ms); Ctrl+Z back to the start and Ctrl+Y again;
  save and load: the same zones and houses; small hammer approves one (zone fixed), small bin takes one away, plus
  greyed out on the fixed zone; big bin 7 to 0, Ctrl+Z 7, big hammer approves the 7; Ctrl+Z back to just after the load.
  Rule tests pass. Rotate is checked in D4's zone (these zones have one side to face).
- **Mended on the way:** pulling a corner moved one house planned by Plus (its front stood a little into the lane edge's
  margin): a house now stays unless more of it would lie outside the new outline than before.
- **Worse / weak:** the per-house buttons are small (26 points) and crowd narrow houses when zoomed in only a little.

### v1.234 · Draw plots: houses before the road (D4; switch off)
- **What:** zones with no road, the hammer skipping unreachable houses, roads bending round planned houses (README, v1.234;
  DESIGN.md "A new lane goes round what is there" and "Drawing plots by hand").
- **Decided without asking:** a zone with no road faces its sides' straight runs (6 m or more), longest first; "within
  reach" = some part of the front within 2.5 m of a lane's edge or a piazza edge (1.6 m from the front's middle was too
  tight for a road kept 0.6 m off the houses); a house reached from behind turns round (front and back swap); the yellow
  front is the mockup's colour.
- **Checked:** by real clicks (`--drawtest --drawfrom=D4`): PASS. A zone on open ground: 5 houses, all with no road;
  rotate (4 sides): the fronts change; the big hammer skips all 4 and says why; a road drawn from the main road past the
  zone bends round them and runs over none; all 4 reached (1 turned its door to the road); the big hammer approves 4 and,
  with families waiting, all 4 get families. Rule tests pass.
- **Mended on the way:** rotate deleted its own zone (empty for a moment while it was planned again).
- **Worse / weak:** a road drawn right through a zone's houses with no room round them is refused, as roads already are
  near approved houses; the player then has to draw it past them. A whole zone turned to face its back looks the same as
  a fresh plan only from above.

### v1.235 · Draw plots: on (D5)
- **Switched on:** `"on": true` in `data/plot_draw.json`. Test tools "Draw plots: on" turns it off; so does `--noplotdraw`.
  Scripted games and tests keep it off unless they pass `--plotdraw` (they need plots along every road).
- **Mended in this version:** a click on the shape's first point now finishes it (it had been taken as a grab of that
  dot since v1.231; Enter and the tick worked).
- **Tests, switch off (the game as before):** all 78 rule tests pass; the P1 scripted test (Suggest plots by real clicks)
  passes (PASS, as at v1.230); the Change plots scripted test (`--plotedittest --freshdays=45`, as its README says) ends FAIL; its answers are the same as v1.230's own run of it for the 13 steps compared (corner dragged: "hand-made NO", Fewer and More: "outer corners in place NO"), so this fault was there before this run and is not caused by it. Worth a look in a later run.
- **Tests, switch on:** all 78 rule tests pass; the drawing test by real clicks passes in parts: D1 (`--drawupto=D1`),
  D2 and D3 (`--drawfrom=D2`; its lane-side check in an earlier run), D4 (`--drawfrom=D4`) and these D5 checks
  (`--drawfrom=D5`: a click on the first point finishes; a rectangle across a lane gives two zones). The whole test in
  one run was not repeated at the end (about an hour of the cloud's software rendering).
- **Measured in the three-town scripted game (cloud, headless; a picture run was sharing the machine, so they wander):**

  | | switch off | switch on |
  |---|---|---|
  | Finishing a short road (3 tries) | 1.98, 3.11, 3.13 s | 1.64, 1.63, 2.76 s |
  | The tick (five-point zone on a bend, 3 tries) | - | 0.33, 0.31, 0.30 s |
  | One press of minus / plus | - | 0.10 s each (6 tries, 0.096 to 0.105) |

  The aim was a tick within half a second here: it is about 0.3 s (0.46 to 0.69 s inside the picture runs).
- **Pictures beside the mockup, point by point (yes = it looks and works as the mockup / the plan says):**
  - D1: the plot button picks the tool, clicks before that do nothing new: yes. Points, tick, Enter, first point, at
    least three: yes. Snapping corners first to lane edges, piazza edges and house corners, with the mockup's distances:
    yes for lane edges (tested), piazza and house corners not tested one by one. Two points on one lane edge follow its
    curve: yes (52 corners on the edge, none off by 0.01 m). X off and on mid-shape: yes. Goes round built and planned
    houses, lanes, piazzas, buildings; cut in two = two zones: yes (a house; a lane). Hand pointer, pull a dot, pull a
    line: yes. Right-click back / away, Esc drops, Ctrl+Z / Ctrl+Y: yes (a right-drag moving the camera not tested).
    No houses while drawing, tinted ground, outline on slopes not sinking: yes (pictures D1-6 to D1-8).
  - D2: the planner fills the zone, rows inside it: yes. Same houses as Suggest plots along one side: yes (7 of 7).
    Every rule holds: yes (it is the planner). Corner houses face both roads: not checked (no corner zone was drawn).
    Plain plots, front marked, no stripes: yes. No paving for hidden houses: yes (none are hidden). Round a piazza as
    the planner does: yes. Nothing fits says why: yes. Several zones: yes.
  - D3: big hammer and bin, plus, minus, rotate, small hammer and bin: yes (rotate in D4's zone). Locked after one
    house: yes. Dragging does not shuffle: yes. Clicking an older zone picks it: yes. Fixed size on screen, small ones
    hide when far: yes by the code, the hiding not tested. Saved and loaded: yes.
  - D4: a zone away from roads faces one side, yellow front: yes. The hammer skips and says why: yes. A road bends round
    planned houses: yes. Houses stay; one reached from behind turns its door: yes (1 of 4). Families reach them: yes.
  - The look against the mockup's pictures: the same dashed white outline, cream tint, round white dots (yellow first),
    clay and dark round buttons with the same icons, orange planned plots with a white front bar (yellow with no road).
    The game shows it in 3D over the real ground; the mockup's height lines and steep shading are not in the game (not
    asked for).

### T1 · Lemon, date palm and oleander built and stored (no new version; not in the game)
- **What:** three new trees made in Blender the way the five were (`tools/kit/props/trees_new.py` and `trees_new_tex.py`,
  borrowing the `Tree` class of `trees.py` without changing it); files in `godot/kit/props/trees_new/`, listed in
  `godot/data/kit_trees_new.json`. Details, counts and weak points in `tools/kit/props/TREES.md`. Contact sheet with the
  five beside them at the same scale: `docs/progress/trees-new/contact-sheet.jpg`. Built by a helper agent in this run.
- **Counts (Trunk + Leaves, as the picture counts them):** lemon 3,194 (picture 4,180), date palm 4,570 (5,840), oleander
  3,636 (5,210); far leaves 716, 992, 736. Sizes: 5.9, 9.8 and 5.0 m tall (Claude's pick, from the real trees).
- **New files only, no game code changed.** The five existing trees' files are byte for byte as before. Each imports in
  Godot with no error. Download: about 1.8 MB more in the browser build once exported (4.6 MB of source files).

### v1.236 · Lemon trees, date palms and oleanders (T2)
- **What:** README v1.236. 41 lemons on the lemon terraces (the stick-and-blob stand-ins are gone where they are), 8 date
  palms by the piazzas and docks of the three-town game, 70 oleanders on sunny slopes. The five are where they were.
- **Speed (three-town scripted game, browser renderer on the cloud's software graphics, a frame, four views):** without
  the new trees 2.93 / 3.77 / 2.96 / 3.27 s; with them as first placed (full leaves to 85 m) 6.08 / 6.84 / 5.38 / 6.19 s:
  far too much. With Godot's own reduced leaves (Adam's hint) 2.97 / 3.48 / 2.97 s, but the trees went bare (it deleted
  the leaf cards; `docs/progress/v1.236/` has no picture of that, it was dropped). Kept: full leaves to 45 m, far leaves
  beyond: 3.25 / 3.35 s in the lemon and piazza views (+11% in the lemon grove, about the plan's tenth; the piazza view
  within noise). Cloud numbers; Adam's PC will differ.
- **Checked:** a save and a load keep every tree (340 before and after); rule tests pass; pictures `docs/progress/v1.236/`.
- **Worse / weak:** from 45 m the new trees show their far leaves, darker and rounder than near; the trees load about
  0.3 s more at start (three more models).

### v1.237 · Shade under the roof edges (E1)
- **What:** README v1.237. A narrow warm-dark line under the roof and a soft fade, last over every kind of wall, along the
  slope on kit-house gables; the old band goes when it is on.
- **Decided without asking:** line 0.22 m at 0.6, fade 0.8 m at 0.28, colour (0.42, 0.29, 0.21) (first tried at 0.42 / 0.2:
  too faint); late in the day = 16:00 (18:00 is already night in this game).
- **Checked:** pictures off and on round Cala del Ceppo's piazza on Adam's test town (`test/cala-town`, level 2 houses,
  houses from 32 m to 170 m away, a gable end, 10:00 and 16:00), browser renderer: `docs/progress/e1/`. Rule tests pass.
  The roof edge reads a little more clearly and the gable gets its shade along the slope instead of a flat darkening of
  the whole triangle; the walls do not look dirtier. The pictures were taken at strengths 0.5 to 0.6.
- **Not done / weak:** level 1 stone houses and level 3 were not pictured separately (the level 1 run broke off); no PC
  renderer stills; code-drawn houses keep a level band on gables; under a gable's cornice the line shows at eave height,
  where there is no roof edge, only the cornice. The effect is subtle: it may want to be stronger on Adam's screen.

### M1 and M2 · Graphics mockup at Cala del Ceppo, and the report (test only; no new version)
- **Where:** branch `test/cala-look-2` (from `test/cala-look`; never merge). Switches there: `STONE=1`, `STONETYPES=1`,
  `PBUMP=1`, `SMALL=1` (environment), `--env=ssao_light_affect:0.25`; E1's roof shade is in it. Report:
  `docs/reports/cala-graphics-report.pdf` (12 pages), pictures beside it in `docs/reports/cala-graphics/`.
- **Done:** lane weeds fixed; shallow-to-deep line tried (not fixed: it is the sea floor's own drop, SEA1's job); level 1
  stone bumps, dirt and variation; three stone types; plaster bump; ambient occlusion in sunlight; why there are no
  doors onto the piazza (the test piazza is 1 m higher than the houses' ground floors; read from the code); small things
  (two tries, partly placed). **Not done:** item 8, the fixed harbour places (new Blender pieces; a chunk of its own).
- **Cost:** +0.5% triangles; frame time within this machine's noise (cloud, software graphics).
- PC renderer pictures (Forward+ on software Vulkan), 10:00 and 16:00, from about 32 m to 170 m.

### v1.238 · Speed: quick fixes (F1)
- **What:** README v1.238. The 30-day scripted game (`--freshstart --freshdays=30`) saved at the end is byte for byte the
  same before and after (apart from the version and date). A first version that never planned again on a function
  change did change the game (the extra plan picked up approvals made since the last one, and later suggestions moved),
  so it now plans again exactly when the planner's inputs changed. Rule tests pass (households: a new check that step()
  gives what evaluate() gives when nobody moves up).
- **`--speedtest=pdfull`** (the two-town scripted game at day 100, 93 families; cloud machine, headless, with picture
  runs sharing it, so differences under about 20% are noise):

  Before F1 (v1.237):

  | action | ms | biggest parts (ms) |
  |---|---|---|
| an ordinary end of day | 1984 | town life 606, the families' day 398, the uphill map 305, buildings 299, yards 177, houses 83 |
| changing one house's function | 2077 | planning plots 1029, town life 261, the families' day 228, the uphill map 181, buildings 179, houses 94 |
| approving a plot, nobody waiting | 55 | live fish 0 |
| approving a plot with a family waiting | 957 | town life 256, the families' day 198, the uphill map 154, buildings 143, houses 96, yards 85 |
| the approve brush dragged over 3 plots, families waiting: rebuilds during the drag 3, at the end 0 | 2756 | town life 747, the families' day 584, the uphill map 463, buildings 368, houses 272, yards 251 |
| finishing a road of one point: rebuilds 1 | 1734 |  |
| placing a building (shrine: placed) | 897 | planning plots 785, town life 491, the families' day 387, the uphill map 312, buildings 283, yards 170 |
| finishing a road (20 m) | 1792 | planning plots 791, live fish 351, town life 243, the families' day 221, the uphill map 153, buildings 140 |

  After F1 (v1.238):

  | action | ms | biggest parts (ms) |
  |---|---|---|
| an ordinary end of day | 2083 | town life 583, the uphill map 436, the families' day 358, buildings 282, yards 202, houses 89 |
| changing one house's function | 1291 | town life 369, buildings 256, the uphill map 233, the families' day 192, yards 130, houses 80 |
| approving a plot, nobody waiting | 56 | live fish 0 |
| approving a plot with a family waiting | 1057 | the uphill map 245, town life 241, the families' day 220, buildings 132, houses 97, yards 85 |
| the approve brush dragged over 3 plots, families waiting: rebuilds during the drag 0, at the end 1 | 1072 | town life 251, the uphill map 159, the families' day 148, buildings 147, houses 98, yards 85 |
| finishing a road of one point: rebuilds 0 | 0 |  |
| placing a building (shrine: placed) | 875 | town life 258, buildings 161, the uphill map 154, the families' day 150, yards 85, houses 45 |
| finishing a road (20 m) | 2526 | planning plots 1132, town life 376, live fish 367, the families' day 271, the uphill map 225, buildings 219 |

- **Gains:** a function change 2.1 s to 1.3 s (no planning); the approve brush over three plots with families waiting
  2.8 s (three rebuilds) to 1.1 s (one); a one-point road 1.7 s to nothing. The end of day, approving one plot and
  finishing a road are unchanged here (F2 to F4 are for those).
- **Adam's PC report** (`docs/progress/pc-speed/report.md`) was not on `godot-v1` or a `pc-speed` branch when F1 was done.

### v1.239 · Speed: draw only what changed (F2)
- **What:** README v1.239. Five drawing steps skip themselves when their key is unchanged; the families' day always runs.
- **Measured first** (one quiet day in the two-town scripted game at day 100, cloud): the uphill map 176 ms, yards 92,
  yard life 145, buildings 146, ground cover and its followers 182; houses and lanes are small. Those five are the
  ones skipped.
- **The redraw check** (`--redrawcheck`) through the whole scripted game (100 days, building, upgrades, functions, lanes,
  piazzas, outposts, a second town; about 500 rebuilds) and after a save and a load (`--speedtest` with it): **no
  difference**. Two faults it found on the way and that were mended: the yards step also reads the paving strips, the
  lanes' looks and draws the house bases (added to its key); an outpost's daily state was in the key of steps that only
  need where things stand (they now use the places only). The check itself first gave false alarms (node names, and a
  later action running before it); it now compares at once, in the same rebuild.
- **Quiet days over the scripted game** (about 500 rebuilds): the uphill map skipped 371 times, the buildings 374, the
  yards, yard life and ground 304 each.
- **The game plays the same:** the 30-day scripted game's save is byte for byte the same as before.
- **An ordinary end of day:** about 2.0 s before F1, 1.26 s after the first keys, **0.76 s** now (cloud, headless): well
  under half. A function change 0.5 to 0.6 s (2.1 s before F1).
- **Still drawn every day:** the buildings when an outpost or a stall's stock changes (their key holds the whole state),
  the houses and lanes (small). Partial redraws near one changed house were not needed for the target and were not done.

### v1.240 · Speed: the families' day, faster (F3)
- **What:** README v1.240: the lane graph is built once and kept while its lanes and piazzas are the same.
- **Gain (cloud, headless):** the families' turn 108 to 85 ms a rebuild (the second town's trades 10 to 3 ms, the first's
  55 to 47 ms, the needs 37 to 30 ms); an ordinary end of day 757 to 643 ms; **30 days of play from the day-100 save:
  57.6 s to 22.0 s with two towns, 65.8 s to 24.3 s with three** (F2 and F3 together against v1.238).
- **The same game:** over those 30 days, two and three towns, coin, stock, families, levels and goods are the same to
  the last coin and fish; only the carriers' and the game's clocks differ, by thousandths of a second, because that run
  lets real frames pass between days. The 30-day scripted game (no real frames) is byte for byte the same.
- **Not done:** keeping way-finding between days for the trades' carriers, and the rest of the trades (47 ms) were not
  taken further: the day is already under half a second.

### v1.241 · Speed: a new road plans only its own island (F4)
- **What:** README v1.241: a road finished or deleted plans again only its own island; the other islands' plots, paving
  and yards stay exactly as the last plan left them.
- **Check:** 20 roads compared with the whole plan: houses the same on all 20; other islands untouched on all 20. Paving
  differs in small places (the whole plan moves the other island's paving by about 0.3 m on every road); three tries
  did not make it match, so only the easy half is kept. Rule tests 78 of 78 pass.
- **Gain:** small: planning 865 to 746 ms on a road; the whole action 2.74 to 2.55 s on average over the 20 roads.

### SEA1 and SEA2 · Clear sea at Cala del Ceppo (test only; no new version)
- **Where:** branch `test/cala-sea` (from `test/cala-look-2`; never merge). Report `docs/reports/cala-sea.md`, pictures in
  `docs/reports/cala-sea/`. Nothing changed on `godot-v1` or `main` but the report.
- **SEA1:** wider gentle shallows round Cala in the island's source file (`sea_floor.py` `shelf_spots`; land bit for bit the
  same), a softer greener sea colour, and a net of light that stays at the target's height. Three tries (too green, too
  vivid, kept). The harbour changes are listed in the report (deep berths start 9 to 30 m further out; a breakwall can
  stand 78 to 96 m out instead of 25 to 40).
- **SEA2:** a modelled piece of floor (boulders, stones, gravel, weed; `tools/look_test/cala_floor.py`) shown through the
  water, met along the line of sight and shaded by the sun from its height picture; shore rocks carry on below the water.
  Two tries. Cost at the target's view +7% frame time (cloud, no graphics card).
- **Weaker than the target:** darker, less red water; a fainter net of light that does not lie on the boulders; soft
  boulders close up.

### End of the run (17 Dec 2026)
- Every box in `claude/plot-drawing-plan.md` is ticked or marked. Handoff: `claude/handoff-2026-12-17-plot-drawing-run.md`.


## Run: roofs and shadows (unattended, 17 Dec 2026; brief `claude/roofs-and-shadows-plan.md`)
Work branch: `claude/cool-shannon-b4zhtq`, merged into `godot-v1` chunk by chunk.

### v1.242 · Tiled roofs, built (R1; switch off)
- Ported roof 2 from `test/cala-roofs` by hand into `scripts/roof_tiles.gd` (only mode 2 and the flat mode 1; no mode 3,
  no 4-at-once test code). Arrays filled straight, column profile worked out once, no clipping per tile.
- `tools/roof_check.gd`: 28 of 28 roof shapes clean (no hole above the eave, no tile corner more than 0.3 m off the roof).
  The eave line itself is left open, as on a real roof (the channels end 2.5 cm under the slope).
- Near roof build: 3.2 ms for an L-shaped house (cloud); mock-up about 17 ms. Built 4 ms a frame at most.
- Pictures (browser renderer, 1 pm): `docs/progress/roofs/r1-before-after.jpg` (off, on, on close up).
- Claude's picks: the chimney's bright orange top is dulled to the roof's clay when the tiles are on (as in the mock-up).
- Not covered: the tower houses and other placed buildings keep the old roof (that is R3).

### v1.243 · Tiled roofs on: near and far (R2)
- Swap at 90 m (Claude's pick after pictures at 50, 70, 100 m; the plan's start was 70 m, where the ridges still show a
  little against the flat roof). Margin 10 m. Flight stills 70 to 110 m: no pop seen (cloud stills; crawling or
  sparkling while moving can only be judged on Adam's PC).
- Triangles: town view +2% with R1 or R2; whole island +4% with R1, +0% with R2.
- Switched on (roofs.json `on`).

### v1.244 · Tiled roofs on the other buildings (R3)
- Listed in README v1.244. Code-drawn: show houses get the new roof (tiles bent with `crook.gd` corner by corner, rows not
  cut finer: Claude's pick, no gap seen in the pictures). Models: colour only (Claude's pick, as the plan says).
- Look out of place: the Blender models' roofs (store house, stables, cottages, church) are flat pictures beside 3D tiles,
  most visible close up; from 100 m they match. Pictures `docs/progress/roofs/r3-town.jpg` and `r3-town_w.jpg`.
- Slate: still works; the chapel's slates sit fine beside the new roofs.
- A whole town view shows no bright orange roof or ridge left.

### v1.245 · No haze by day (A1)
- Haze by day times 0.12 (Claude's pick: 0 left a slightly hard horizon in the far view in an earlier thought; 0.12 keeps
  the far islands soft). PC volumetric fog off by day. Pictures in `docs/progress/cala-look-game/a1-*.jpg`.
- Not checked: the PC renderer (Forward+) pictures for A1; only the browser renderer was pictured.

### v1.246 · Darker, grassier ground (G1)
- Three tries: 1 the test's numbers as they are: too dark and bluish-grey in the game's light (hillside (93, 101, 83) on
  screen against the test's (118, 111, 68)); 2 raised (1.3, 1.2, 0.9) and then yellower: ochre close up; 3 kept: raised,
  grass and scrub a little greener, eased back at dusk.
- **Weaker than the test:** close up the ground reads browner than "grassier" (the dry-grass picture dominates); from 170 m
  it is darker and richer, as asked. Adam may want it greener: `g1.grass` and `g1.scrub` in `data/look.json`.
- A bug found on the way: `Look.ground` ran before `data/look.json` was read; it now reads it first.

### v1.247 · Bushes on the hillsides (B1)
- Three tries: 1 too few (about 100: the tries were too sparse and too-steep ground was left out); 2 black dots, evenly
  spread; 3 kept: lighter greens, gathered in patches.
- Trees: `trees.json` unchanged, tree count unchanged. Bushes cast no shadow (cheap; Claude's pick).
- Triangles 2.10 M to 2.28 M at 170 m; ground cover rebuild +15 ms (cloud).

### v1.248 · Darker shade (S1)
- PC-renderer stills at 10, 13 and 16 h, high and at street level, from two sides of the town (cloud, software Vulkan).
- Darkest 2% at street level 43 → 37 (darker) → 33 (darkest). Nothing lost in black; windows and wall colour keep in
  the shade (pictures). Default "darker" as the plan says; Adam can pick by eye (Test tools "Shade").
- G1 looked again in the PC renderer: the darker ground is milder there than in the browser (brighter light).
- Not done: the grey flat light and 350 m shadow reach of the test copy (the plan said: only if wanted; kept as they are).

### v1.249 · Fishing houses upgrade to a tartana (Adam's correction, mid-run)
- Adam said mid-run that the fishing house goes from a gozzo to a **tartana**, not a leudo. Every reference in the fishing
  fleet (data, rules, drawing, words, F3 test, DESIGN.md) now says tartana. Old saves with a fishing "leudo" in a house's
  boats will not count it (old saves do not matter).
- Found on the way, older than this run: `--f3test` and `--berthtest` both FAIL at v1.241 too (the scripted upgrades are
  refused with an empty reason; "the Build button did not answer" in the berth test).

### v1.250 · Clear sea at Cala (SEA1)
- Two tries: 1 the look over a 160-320 m circle: a lighter patch showed in the deep water from 170 m; 2 kept: faded from
  100 to 480 m. A faint soft edge of the shelf itself still shows from 170 m at 13:00.
- Harbour table and the save behaviour are in README v1.250. Pier rules PASS with the new floor.

### v1.251 · Rocks in the sea at Cala (K1)
- Two tries: 1 white and small (the boulder material; too few out of the water); 2 kept: own grey material, sized for the
  depth. Still a little warm in colour in the browser renderer. Not pictured: the pier and breakwall through a group (the
  test checks them by numbers).
- Claude's picks: eight models, 432 triangles each; 47 rocks; the open channel at 30° (east-south-east), 12 m each side.

### v1.252 · Boulders and weed under the sea at Cala (SEA2)
- Two tries: 1 sides too steep (streaks) and dark rings at the rocks' feet; 2 kept: a little softer, less dark there.
  Still weaker than the target: some dark rings round the rocks' underwater parts, and the floor is busier and greener
  than the target's.
- **For later (the plan's idea):** a set of reusable boulder pieces for other coasts rather than one big picture each.

### v1.253 · Bumps and damp on stone houses (W1)
- One try, kept. The bump is clearest close up; at 80 m it hardly shows (as expected). Not checked: sparkle in motion.

### v1.254 · A mix of wall stones (W2)
- Claude's picks: shares 0.5 / 0.3 / 0.2; the third stone stone_wall_04 (CC0, Poly Haven). Ask Adam which to keep.

### v1.255 · New time: walking per real second (T1; switch off)
- `tools/t1_check.gd` PASS (see README v1.255). Old behaviour with the switch off is untouched in the rules (every new
  branch is behind `NewTime.on`).

### T0, before (measured on v1.254, the game as it was; no version published)
**Speed test** (`--play --speedtest=speed` on the day-100 save made by `--play --freshstart --freshquiet --pdsave=speed`;
two towns; cloud machine, headless; multiply by about 3.6 for Adam's PC):

| action | ms | biggest parts (ms) |
|---|---|---|
| an ordinary end of day | 573 | the families' day 223, buildings 143, houses 68, live fish 60, lanes 43, town life 17 |
| changing one house's function | 554 | town life 244, the families' day 98, yards 77, buildings 70, houses 42, lanes 19 |
| approving a plot, nobody waiting | 44 | live fish 0 |
| approving a plot with a family waiting | 758 | town life 292, the uphill map 148, the families' day 103, yards 77, houses 75, buildings 43 |
| the approve brush dragged over 3 plots, families waiting: rebuilds during the drag 0, at the end 1 | 1053 | town life 307, the uphill map 187, the families' day 128, yards 99, houses 94, buildings 51 |
| finishing a road of one point: rebuilds 0 | 0 |  |
| placing a building (shrine: placed) | 964 | town life 310, buildings 188, the uphill map 172, the families' day 126, yards 102, houses 41 |
| finishing a road (20 m) | 1716 | planning plots 742, live fish 417, town life 276, the families' day 187, the uphill map 157, buildings 128 |

**L6 30-day game** (`--play --freshstart --freshquiet --l6test`, and `--l6test=three` with the third town at Cala):

| | two towns | three towns |
|---|---|---|
| families fed (of 98) | 98 | 98 |
| hungry | 0 | 0 |
| fish spoiled in 30 days | 0 | 0 |
| approval | 84 | 73 |
| coin | 3350 | 3870 |
| first fish on a stall | 13:06 | 13:06 |
| a frame's game step | 0.59 ms | 0.69 ms |
| an ordinary end of day | 681 ms | 752 ms |
| most loads out at once | 4 | 4 |
| every fish counted | yes | yes |

(The three-town end of day is from the L6 game; the speed test's save has two towns.) Families at each level: printed by
the L6 game from T2 on (`_l6_line`); at the end of the fresh start: Porto Vecchio has houses at level 2 or more 23, 3+ 18,
4+ 3, 5 1 (78 families); Cala dello Spalmatoio 20 families at level 1. Triangles at the town view: 3.70 M (v1.243 on).

**Test towns** (`tools/t_towns.gd`: the live fish rules alone, 30 days, Claude's layouts; see the file): the new time off:

| town | families | fed (of family-days) | eating the spare | hungry | spoiled | first crate on a stall | trips a carrier a day | most loads out | ms a day | every crate counted |
|---|---|---|---|---|---|---|---|---|---|---|
| small | 20 | 600 of 600 | 0 | 0 | 0 | 12:05 | { "p1": 2.0, "p2": 1.0 } | 16 | 7.18 | yes |
| small (+60 m piers) | 20 | 600 of 600 | 0 | 0 | 0 | 12:05 | { "p1": 2.0, "p2": 1.0 } | 16 | 6.69 | yes |
| big | 60 | 1800 of 1800 | 0 | 0 | 0 | 07:16 | { "p1": 2.0, "mule": 0.77, "cart": 6.87, "p2": 0.96 } | 44 | 25.30 | yes |
| big (+60 m piers) | 60 | 1800 of 1800 | 0 | 0 | 0 | 07:16 | { "p1": 2.0, "mule": 0.77, "cart": 6.87, "p2": 0.96 } | 44 | 26.30 | yes |
| hilly | 30 | 900 of 900 | 0 | 0 | 0 | 12:45 | { "p1": 2.0, "mule": 3.0, "p2": 1.0 } | 24 | 12.98 | yes |
| hilly (+60 m piers) | 30 | 900 of 900 | 0 | 0 | 0 | 12:45 | { "p1": 2.0, "mule": 3.0, "p2": 1.0 } | 24 | 12.90 | yes |
| bad | 25 | 750 of 750 | 0 | 0 | 0 | 12:25 | { "p1": 2.0, "porter": 10.0, "p2": 1.0 } | 20 | 10.90 | yes |

### v1.256 · New time: the day's rhythm and the larder (T2; switch off)
- With the switch off: `--l2check` PASS. With it on, the test towns over 30 sunrises (every crate counted in all):

| town | families | fed (of family-days) | eating the spare | hungry | spoiled | first crate on a stall | trips a carrier a day | most loads out | ms a day | every crate counted |
|---|---|---|---|---|---|---|---|---|---|---|
| small | 20 | 600 of 600 | 0 | 0 | 0 | 09:50 | { "p1": 2.0, "p2": 1.0 } | 16 | 26.03 | yes |
| small (+60 m piers) | 20 | 600 of 600 | 0 | 0 | 0 | 10:45 | { "p1": 2.0, "p2": 1.0 } | 13 | 28.40 | yes |
| big | 60 | 1800 of 1800 | 654 | 0 | 0 | 07:15 | { "p1": 2.0, "cart": 3.0, "mule": 2.0, "porter": 1.03, "p2": 0.98 } | 36 | 148.16 | yes |
| big (+60 m piers) | 60 | 1800 of 1800 | 756 | 0 | 0 | 07:17 | { "p1": 2.0, "cart": 4.0, "mule": 2.48, "porter": 2.0, "p2": 0.98 } | 41 | 143.73 | yes |
| hilly | 30 | 900 of 900 | 296 | 0 | 0 | 07:16 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.99 } | 14 | 54.97 | yes |
| hilly (+60 m piers) | 30 | 900 of 900 | 360 | 0 | 0 | 07:18 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.98 } | 15 | 51.75 | yes |
| bad | 25 | 215 of 750 | 65 | 535 | 520 | 17:04 | { "p1": 1.03, "porter": 1.0, "p2": 0.15 } | 8 | 32.65 | yes |
- "Eating the spare" is common in the test towns because their catch exactly equals their families: a family that once
  missed a crate never rebuilds its spare. That is what the mark should say (no buffer left), but in a real town with
  a little surplus it will be rarer. To judge in play.

### v1.257 · New time: fish tested side by side and tuned (T3; switch off)
Test towns, the new time ON (rules alone, 30 sunrises; compare "T0, before" above, the new time off):

| town | families | fed (of family-days) | eating the spare | hungry | spoiled | first crate on a stall | trips a carrier a day | most loads out | ms a day | every crate counted |
|---|---|---|---|---|---|---|---|---|---|---|
| small | 20 | 600 of 600 | 0 | 0 | 0 | 09:50 | { "p1": 2.0, "p2": 1.0 } | 16 | 30.87 | yes |
| small (+60 m piers) | 20 | 600 of 600 | 0 | 0 | 0 | 10:45 | { "p1": 2.0, "p2": 1.0 } | 13 | 37.71 | yes |
| big | 60 | 1800 of 1800 | 654 | 0 | 0 | 07:15 | { "p1": 2.0, "cart": 3.0, "mule": 2.0, "porter": 1.03, "p2": 0.98 } | 36 | 143.31 | yes |
| big (+60 m piers) | 60 | 1800 of 1800 | 756 | 0 | 0 | 07:17 | { "p1": 2.0, "cart": 4.0, "mule": 2.48, "porter": 2.0, "p2": 0.98 } | 41 | 145.83 | yes |
| hilly | 30 | 900 of 900 | 296 | 0 | 0 | 07:16 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.99 } | 14 | 58.44 | yes |
| hilly (+60 m piers) | 30 | 900 of 900 | 360 | 0 | 0 | 07:18 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.98 } | 15 | 53.20 | yes |
| bad | 25 | 215 of 750 | 65 | 535 | 520 | 17:04 | { "p1": 1.03, "porter": 1.0, "p2": 0.15 } | 8 | 63.73 | yes |
| mixed | 32 | 900 of 960 | 90 | 0 | 0 | 07:07 | { "p1": 2.75, "p2": 1.0 } | 21 | 80.96 | yes |
| mixed (+60 m piers) | 32 | 900 of 960 | 90 | 0 | 0 | 07:07 | { "p1": 2.75, "p2": 1.0 } | 19 | 74.89 | yes |

- What happened against Claude's sums on paper: the small and big towns feed everyone (yes); the hilly town was expected
  to be about 2 crates short until it gets one more porter or a mule: it is fed, but a third of its family-days are on
  the spare (no buffer); the badly laid out town shows the shortage clearly (215 of 750 fed, 65 family-days on the spare
  first). Longer piers do not starve a sensible town.
- Two mends were needed (README v1.257); nothing was tuned in speeds, loads, wait_h or landing hours.
- **L6 30-day game, two towns** (`--newtime --l6test`), live fish on: fed 96 of 98, hungry 2 (the second town's fish is
  two crates short; its shellfish fed them on the daily sum), 0 spoiled, approval 84, coin 3370, a frame's game step
  1.50 ms (0.64 with the old time), the end of day 785 ms (709 with the old time: +11%), most loads out at once 10 (4
  before), every fish counted. Families at each level on day 144: L1 29, L2 14, L3 42, L4 8, L5 5 (the same as off).
- The end of day is about 10% slower; to be looked at again in T8.

### v1.258 · New time: a sunrise is a week (T4; switch off)
- t4_check PASS. The word pass runs over the game's panels twice a second only once the new time has been switched on.

### v1.259 · New time: every food carried live (T5; switch off)
- Three faults found and mended on the way: (1) foods with no carrying trip lost their daily-sum supply (only 40 families
  grew in the scripted game, 9 hungry); (2) families the daily sum fed beyond the reach could not choose those stalls;
  (3) a store house sent every food down every link, so lemons and shellfish sat on the fish stall (37 of 90 hungry with
  1,755 crates spoiled). After the mends, the L6 10-day game with the new time: 96 of 97 fed, every crate counted, 220
  crates spoiled in 10 days (more is made than one crate a family a sunrise can eat; it spoils at the stalls).
- **Speed test, day-100 save, two towns, averages of two runs (cloud):** an ordinary end of day 692 ms off, 784 ms on
  (+13%; but 72 ms of that is the test jumping the clock over the rest of the afternoon, which in play happens during
  frames: without it +3%); finishing a road 1949 ms off, 2144 ms on (+10%; live fish 476 to 511 ms, the rest is the
  planner's own spread between runs). A frame's game step in the L6 game 0.34 ms off, 1.83 ms on.
- Test towns, the new time on:

| town | families | fed (of family-days) | eating the spare | hungry | spoiled | first crate on a stall | trips a carrier a day | most loads out | ms a day | every crate counted |
|---|---|---|---|---|---|---|---|---|---|---|
| small | 20 | 600 of 600 | 0 | 0 | 0 | 09:50 | { "p1": 2.0, "p2": 1.0 } | 16 | 6.12 | yes |
| small (+60 m piers) | 20 | 600 of 600 | 0 | 0 | 0 | 10:45 | { "p1": 2.0, "p2": 1.0 } | 13 | 6.88 | yes |
| big | 60 | 1800 of 1800 | 718 | 0 | 0 | 07:15 | { "p1": 2.0, "cart": 3.0, "mule": 2.0, "porter": 1.03, "p2": 0.98 } | 36 | 42.58 | yes |
| big (+60 m piers) | 60 | 1800 of 1800 | 785 | 0 | 0 | 07:17 | { "p1": 2.0, "cart": 3.97, "mule": 2.5, "porter": 2.0, "p2": 0.98 } | 41 | 49.69 | yes |
| hilly | 30 | 900 of 900 | 296 | 0 | 0 | 07:16 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.99 } | 14 | 10.36 | yes |
| hilly (+60 m piers) | 30 | 900 of 900 | 360 | 0 | 0 | 07:18 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.98 } | 15 | 10.60 | yes |
| bad | 25 | 215 of 750 | 65 | 535 | 520 | 17:04 | { "p1": 1.03, "porter": 1.0, "p2": 0.15 } | 8 | 7.66 | yes |
  mixed: families by how many kinds they ate over their last 3 sunrises: { 2: 16, 3: 6, 1: 8 }
| mixed | 32 | 900 of 960 | 90 | 0 | 0 | 07:07 | { "p1": 2.75, "p2": 1.0 } | 20 | 9.04 | yes |
  mixed: families by how many kinds they ate over their last 3 sunrises: { 2: 14, 3: 5, 1: 11 }
| mixed (+60 m piers) | 32 | 900 of 960 | 90 | 0 | 0 | 07:07 | { "p1": 2.75, "p2": 1.0 } | 18 | 9.14 | yes |
- Most loads out at once in the L6 game: 74 (all foods); drawn as one MultiMesh, badges capped at 40.

### v1.260 · New time: food variety (T6; switch off)
- **Families at each level** (the L6 game: the scripted fresh start, then 30 days):
  - the old time (`--l6test`, day 141): L1 30, L2 10, L3 45, L4 8, L5 5;
  - the new time on (`--newtime --l6test`, day 152): L1 28, L2 16, L3 45, L4 8; no level 5.
  - Over the 30 days themselves, with the new time, no level sank at all (the same counts at the start and the end).
- **The one difference: no level 5 with the new time.** The fresh start reached one house at level 5 with the old time
  (5 families) and none with the new (the town levels at the end of the fresh start: old 23 / 18 / 3 / 1 houses at level
  2+ / 3+ / 4+ / 5; new 25 / 17 / 2 / 0). Level 4 and 5 ask for three kinds over three sunrises, and with one crate a
  sunrise only families near stalls of three foods manage it every sunrise. That is the rule as agreed; Adam may judge it
  too hard (question 3 in the handoff). Within Claude's bar ("no level sinks by more than one step without a reason
  found"): L5 drops one step to L4 with the reason above.

### T7 · Switch on, or not: **left OFF** (17 Dec 2026)
| check | result |
|---|---|
| every crate counted | yes: all test towns over 30 sunrises, and the L6 game (`every fish counted: yes`) |
| every sensible town fed | the six test towns: yes; the L6 game, two towns, 30 days: 96 of 97 fed (one family short) |
| the badly laid out town shows "eating the spare" first | yes (65 family-days on the spare; then 535 hungry) |
| every old test passes with it off | the L2 check and the L6 game pass with it off; `--f3test` and `--berthtest` FAIL as they already did at v1.241 (older faults) |
| the end of a sunrise no slower than T0 | **no**: speed test, day-100 save, two towns: 692 ms off, 784 ms on (+13%; +3% without the test's jump over the rest of the afternoon) |
- **Decision: the new time stays OFF.** It nearly passes, but the plan's bar is "no slower than T0" and it is up to 13%
  slower in the speed test, one family goes short in the 30-day game, and no house reached level 5 with it (T6). It is
  complete and can be tried any time with Test tools "New time" (or `--newtime`); everything is counted and drawn.
- Updated: DESIGN.md ("How time works: the new time"), godot/README.md, the house card's larder words (with it on: "In
  the larder: 2 crates of food", "At sunrise it ate: lemons").

### v1.262 · T8: the end of a sunrise, measured, then decided
**T0 against T8** (cloud, headless; an ordinary end of a sunrise; the new time as T7 left it: off):

| save | T0 (v1.254) | T8 (v1.262), new time off | T8, new time on |
|---|---|---|---|
| day-100 save, two towns (`--speedtest=speed`) | 573 ms | 692 ms (average of two; the run-to-run spread is about 10%) | 784 ms |
| three towns (the L6 game's end of day) | 752 ms | 772 ms | 788 ms |
| Adam's day-905 save (`--speedtest=late`, from branch pc-speed) | - | 1121 ms | - |

**Its parts on Adam's save** (`--speedtest=late`):

| action | ms | biggest parts (ms) |
|---|---|---|
| an ordinary end of day | 1121 | the families' day 472, buildings 235, houses 187, lanes 120, live fish 73, live fish: the day's plan 38 |
| changing one house's function | 1527 | the families' day 455, town life 419, yards 222, buildings 220, lanes 103, houses 99 |
| approving a plot, nobody waiting | 1293 | the families' day 475, houses 454, buildings 234, lanes 106, town life 9, the uphill map 3 |
| approving a plot with a family waiting | 2412 | houses 520, town life 476, the families' day 429, the uphill map 302, yards 283, buildings 270 |
| the approve brush dragged over 3 plots, families waiting: rebuilds during the drag 0, at the end 1 | 3920 | houses 513, the families' day 479, town life 455, the uphill map 345, buildings 311, yards 286 |
| finishing a road of one point: rebuilds 0 | 4 |  |
| placing a building (shrine: placed) | 2320 | the families' day 511, buildings 472, town life 432, the uphill map 364, yards 291, lanes 124 |
| finishing a road (20 m) | 5168 | planning plots 1974, live fish 1388, the families' day 881, houses 648, town life 457, buildings 415 |

**The families' day, split** (`--f3time`, day-100 save, one rebuild): getting the town's data 2 ms, the first town's
trades 60 ms, the second's 4 to 18 ms, the needs (all towns together) about 40 ms, the panel 5 ms; settling the families
on their plots (before) about 30 ms.

- **Over 150 ms, so tried** ("one town a frame", L in `claude/speed-review.md`): each town's trades worked out during the
  night, one town a frame, used at sunrise only if their input is exactly the same (a fingerprint of it). **The same
  game:** 30 sunrises from the day-100 save with it off and on give the same coin, stock, families, levels and crates
  (`--spreadtest=speed`, `--spreadnight`). **But little gain:** the night's own jobs (rent, upkeep, works, routes) move
  the stock before sunrise, so the night's work was used at 17 of 60 town-sunrises (`--spreadwhy`: "changed stock"),
  and the longest frame went from 840 to 792 ms. **Left off** (its own switch). Moving those jobs earlier would change the
  order of the night's jobs, which the plan forbids.
- **What is left, roughly, on Adam's PC** (cloud x 3.6): the first town's trades about 220 ms, a small town's 15 to 65 ms,
  the needs about 145 ms, settling about 110 ms: about 0.5 s of the families' day; buildings, houses and lanes about 1.9 s
  more on his late save.
- **The exact lines for Adam's PC** (run in the game's own window, not F5; put your own Godot path in):
  - `"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --freshstart --freshquiet --pdsave=speed` (once, makes the day-100 save)
  - `"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --speedtest=speed`
  - `"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --newtime --speedtest=speed`
  - `"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --speedtest=late` (with late.save in the saves folder)

### v1.263 · Right-click a food (F1)
- `--foodpicktest` PASS (three foods in the scripted town's panel at day 30; each tracked, marked, named, and off again).

### V1 · One test villager (files and pictures only; no version)
- `tools/kit/people/villager.py` (Blender, run with bpy) makes `godot/kit/people/test/villager.glb`: a 1920s Ligurian
  fisherman about 1.7 m tall (collarless off-white shirt, sleeves rolled; dark waistcoat; red wool sash; dark trousers
  rolled to the calf; dark shoes; red wool cap). **1,032 triangles, one material** (colours in the vertex colours), a
  skeleton of 16 bones, and a **walk made by hand** (24 frames, one stride, loops with no jump): the Universal Animation
  Library (Quaternius) is not in either repo and was not fetched here. Nothing of mine borrowed: no licence to note.
- Pictures: `docs/progress/people/v1-villager.jpg` (close up, beside a house door for size, from the game's usual height,
  and a row of 8 stills of the walk), `v1-close.jpg`, `v1-game-height.jpg`. Made by `godot/tools/villager_shots.gd`.
- Nothing in the game loads it; the block people stay.
- **A hundred on screen, honestly:** 1,032 triangles x 100 = about 0.1 M, small beside a town view's 3.7 M. The cost
  that matters on Adam's card is 100 skinned (animated) meshes: each is its own draw call with bone work. Usable for tens
  close up; for crowds the usual answers are fewer bones, one shared animation clock, Godot's visibility range swapping to
  the block people beyond about 60 m, or baking the walk into a texture (vertex animation) so a MultiMesh can draw them.
  Not measured on his PC.

### V1, second try: the library's walk (18 Dec 2026, after the run; Adam supplied the two zips)
- `tools/kit/people/villager_ual.py` builds the same fisherman on the **Universal Animation Library's own skeleton**
  (Quaternius, **CC0**, from `UAL1_Standard.glb` in Adam's zip; the zips are not in the repo), modelled in its T-pose and
  scaled to 1.70 m. So every animation of the library fits him. Kept in the file: Walk, Walk_Formal, Idle, Idle_Talking,
  Sitting_Idle, PickUp_Table, Push. **1,364 triangles, one material, 65 bones** (the library's, fingers included).
- `godot/kit/people/test/villager.glb` is now this one; the hand-made walk (`villager.py`) is kept for comparison.
- Pictures redone: `docs/progress/people/v1-villager.jpg` (close up, by the door, from the game's height, 8 stills of
  the library's walk). Note: Godot drops "_Loop" from the names on import and marks those animations as looping.
- With a hundred on screen: 65 bones each is heavier than the hand-made rig's 16; for crowds the fingers could be left
  out or a lighter rig used. Not measured on Adam's PC.

### The two "older failing tests" explained (18 Dec 2026, after the run)
- **`--f3test` (fishing-house boats):** the test was out of date, not the game. Since building works (U1, v1.222), paying
  for an upgrade starts the builders and the house moves up when they finish, so `_pay_upgrade` answers "not yet"; the test
  (from v1.213) read that as "refused" (with an empty reason, because the payment had gone through). The test now turns the
  builders off for itself (it tests the boats): **PASS**, including the tartana: paid (6 wood for it), a gozzo broken up,
  "1 gozzo and 1 tartana", and back to a gozzo on a drop.
- **`--berthtest`:** run in the wrong window size. At 1280 x 720 the test's clicks miss the buttons (the screen is laid out
  at 1600 x 900 and scaled); at 1600 x 900 it **PASSES** (pier drawn by clicks, the leudo route refused then set up and
  sailing). Nothing was wrong in the game. Written into `claude/engine-facts.md`.
- So neither was a fault in the game.

### v1.264 · A placeholder lighthouse (Z1; 18 Dec 2026)
- One try. Beside the houses it sits about three storeys high, under the five-storey red tower; the detail reads from the
  game camera and does **not** look too busy next to the houses (the same stone and plaster). The lantern glass is a flat
  grey-green; the plaster is a little greyer than the picture (the game's plaster, as the plan asked).
- Not done: a pier-end placement (piers only take harbour pieces); no light at night (looks only).
- Fresh start: PASS.

### v1.265 · The lighthouse at two heights (17 Dec 2026)
- Adam asked for two versions: built at 12 m, upgradable for free to 19.4 m. Done as a button on its card; no way back.
- Upgrade check: PASS.

### v1.266 · Osterias that each look different (OS1 to OS3, 17 Dec 2026)
- OS1 to OS3 published together as one version (Claude's pick): the pieces cannot be seen until the rule places them.
- Tests: `--ostest` on late.save PASS (30 fronts, 11 houses, 26 looks); after a load PASS; fresh start PASS.
- Pictures (PC renderer): `docs/progress/os/os3-six-osterias-pc.jpg` (labels say each one's level and pieces),
  `os3-dusk-pc.jpg` (the door lamps glow). The high views missed and are left out.
- Honest weak points: the test town's piazza is crowded with stalls and building scaffolding, so the fronts are
  partly hidden; the walls facing the piazza were all 3.6 to 6.6 m, so no very wide house was seen; no corner
  house dresses two sides; no sloping site with steps was among the six (steps are in the code, rise up to 1.45 m).
  The weakest pieces: the flat painted lettering can only be read close up, and the open door's dark room is plain.

### v1.267 · Cala piazza model, switch off (P1, 17 Dec 2026)
- Model, outline and height brought from test/cala-town by hand; data in piazza_models.json. Pictures in docs/progress/p1.
- Not scripted: place/save/load/remove with it on. With it on in late.save the plots round the piazza are laid out again.
- P2, P3 and P4 not done in this run: P2/P3 reach deep into roads and plots; for P4 the sea side of the outline could
  not be told from the outline alone, so no picture was made rather than a guessed one.

### v1.268 · Placeholder boatyards (Z2, Z3, 17 Dec 2026)
- Shed, half-built gozzo or tartana, props; ramp and rails by code. Pictures docs/progress/z2. Fresh start: PASS.
- No rule raises a boatyard to level 2 (looks only); Z3 shows with the service's level 2 or --boatyard2.

### v1.269 · Paler roofs, switch off (RC1, 17 Dec 2026)
- Same hue, lighter and softer; measured 55/35 -> 57/34 (lightness/saturation, all clay-coloured pixels). Pictures docs/progress/rc1.

### v1.270 · Free boatyard upgrade (18 Dec 2026)
- Button on the boatyard's card, as the lighthouse's. Upgrade check: PASS.

### v1.271 · Paler roofs on by default (19 Dec 2026)
- Adam chose it after seeing v1.269. One data change.

### v1.272 · A new build bar (19 Dec 2026, on Adam's PC)
- All of `claude/build-bar-plan.md`, B1 to B5, as one version. Build bar check: PASS. Details in `godot/README.md`.
- Worse or left: tools have no words on screen until hovered; several cards share a stand-in picture; stall cards look alike.
- **To do in the next cloud run: rebuild `godot-web/` and push to `main`** (this PC has no export templates).

### v1.273 · A smoother game (19 Dec 2026, on Adam's PC, unattended)
- Report with all the numbers: `docs/progress/smooth/report.md`. Pictures beside it.
- Checks: before and after taking turns; `--speedtest` with `--redrawcheck` on the late save: no difference; 93 days of the scripted game with `--redrawcheck` (stopped by a time limit, second town founded): no difference; 40 scripted days in v1.272 and v1.273: the same day by day;
  `--nearplantest` (first 2 of 20 roads, then out of time): no script error now, houses the same, the same small paving
  difference as v1.272. The browser-style renderer loads both shaders (looked at, not timed against v1.272).
- Worse: "smooth" is a touch softer than full when very close. The sea floor is no longer seen at all under 20 m of water.
- **Next: the freezes** (2.7 s at the end of a day, 6 s for an arrival on a new plot, 13 s for a road). Not mended.
- **Still to do: rebuild `godot-web/` and push to `main`** (this PC has no export templates).

### v1.274 · Shorter freezes (19 Dec 2026, on Adam's PC)
- Report with all the numbers: `docs/progress/freezes/report.md`.
- Checks: old and new taking turns, two rounds: all 90 digests the same; 40 scripted days: the same day by day (93 s to 48 s);
  `--redrawcheck` on the speed test: no difference. With the drawing spread, the check names only the olive press, which
  settles a moment after it is built.
- Worse: after a change the new look arrives a moment later, piece by piece, with several short hitches instead of one stop.
- Left: a road still stops the game for about 4 s (the planner), and so can a change that has the plots planned again.
- The export files are now on Adam's PC, so the website can be built there.

## v1.275 · Textured shrines (chat session, 19 Dec 2026)
- Adam asked for the wall shrine to get "the gozzo treatment" from his Gemini pictures, then for all four kinds to
  replace the house-front shrine (fronts only, nothing else changed), and for his photo of a roadside edicola to be the
  placed shrine for a basic town. Details: `tools/kit/props/SHRINES.md`.
- Decided without Adam: the stone pillar from his Gemini picture (`ShrinePillar`) is kept in the file but not used,
  since the edicola replaced it. The edicola's stock photo is not stored in the repo (it is watermarked and the repo is
  public); the painted saints are drawn by the script.
- Checked: Blender renders, a Godot test scene (PC renderer), the island town with the shrine placed (PC renderer,
  `docs/progress/shrines/`), and the approval, reach, piazza and separate-towns tests. Not checked on Adam's PC.
- What got worse: the roadside shrine is about 20,000 triangles (a church is 19,000) and the pack adds about 3 MB.
  Next to tune: the painted saints and the statues are simple close up.

### v1.276 · Scaffolding comes down (20 Dec 2026, on Adam's PC)
- Found on a copy of Adam's autosave: 34 finished works on houses already at that level. After the fix: 0 works, levels as saved.
- Upgrades still work: on the late test save 9 works under way went to 0 in two days, their houses level 1 to 2. `--u1test` could
  not run its check (no ready houses in 12 days).
- **Checks to run before every release from now on** (these two faults were missed because old was only compared with new,
  and scripted runs draw at once): load a real late save with upgrades automatic and look at works and levels; watch a new
  family's house go up in real frames (`--playtimes`, "sites" above 0).

### v1.277 · Movers at a walking pace (20 Dec 2026, on Adam's PC)
- Measured on a copy of his save: people 4.1 to 4.3, mules 4.5 to 4.6, carts 5.1 to 5.4 metres a second, by day and by night; the buttons go
  from 1.4 to 16. 214 trips worked out in about 0.1 s each time the pace changes.
- Waiting for Adam: which pace looks right. The people blocks are brown and hard to see on the lanes in shade.
- If he picks another pace, decide whether the new time's rule speeds (`time.json`) should follow it.

### v1.278 · People on the lanes, roads without the wait (20 Dec 2026, on Adam's PC)
- Adam picked 1.4 m/s and asked for four things in order: the road freeze, the roofless houses, the speed, real figures. All in one version.
- Checked on a copy of his autosave: full `--playtimes`, close-up pictures of people, mules and a cart, the starting view with all its roofs.
- Families fed over ten days with New time on: 100 to 108 of 129 at 4 m/s, 65 to 94 at 1.4. So a real walking pace in the rules
  needs a much longer day (210 s now) or carriers who bring more; not changed, New time stays off.
- Worse or simple: everybody wears the villager's one shape (waistcoat, cap with a bobble); the mule is a horse made smaller with long ears; nobody
  leads the mule; people pass through each other, and through stalls and steps beside a house; with "Draw plots" off a road still takes about 4 s to plan.
- The mule comes from `Horse.fbx` in Quaternius' Farm Animals pack (on Adam's PC, not in the repo); only the baked result is here.
- Next to tune: a few more kinds of people (old, child, priest), water jars in hand, somebody leading the mule.

### v1.279 · Boatyards always build (20 Dec 2026, on Adam's PC)
- Found in Adam's save: Cala del Ceppo had four paid orders unmoved for over 100 days though families were free, and a sea route using a
  leudo it does not own, which only "Boats free" allows. The switch is not saved and goes off at each start, so this is worked out, not seen.
- Checked on a copy of that save: real clicks on the Build button at each yard, then 7 days with the switch on and 7 with it off; every
  yard launched its boats, and the four stuck orders were finished.

## v1.280 · The catch counts up on the boat (chat session on Adam's PC, 20 Dec 2026)
- Fish shown on the map: the catch counts up on each boat while it fishes, then lands as before (details in `godot/README.md`).
- New roadmap started with Adam: `claude/roadmap-2026-12-20.md` (his items of 20 Dec, and notes on making every resource at its real place, with what Foundation does).
- Seen, not looked into: the game's window ends with a crash report (exit 139) when `--l5test` closes it on the PC; the test itself passes.

## v1.281 · Lemons from the trees (chat session on Adam's PC, 20 Dec 2026)
- Roadmap item A2's test good: a picker walks to the lemon ground, the count builds there and is carried home (looks only; details in `godot/README.md`).
- Adam's answers of 20 Dec are in the roadmap: 0.7 m/s is looks only; routes and the Port Vecchio harbour he will come back to.
- Claude's pick: looks only, not the rules, because lemons are still on the day's sum; the real version waits on the new time.

## v1.282 · A cleaner, softer town (chat session on Adam's PC, 20 Dec 2026)
- Adam asked for a look at what would improve the graphics most. A scripted camera (`--looktour`) took 17 views of his 105-family save; the list and his picks (clean view, town-edge ground, Gorgona, shadows, colours B) are in `godot/README.md`.
- Built: clean view, softer trade colours with roofs that differ, sea-bed pebbles on the dry beach, uncharted islands as far-off land, a softer and less violet shade. Looks only.
- What got worse: trade colours are closer together than before (two were moved to keep them apart); with the clean view a new player sees no resource marks until a tool is chosen.
- Not done: the plain slabs (slipways, the church's apron) and the flat lanes. Tune next: how far up the shore the pebbles reach, and the strength of the softening.
- Adam's question on fishing boats: in his save no fishing house has a leudo; levels 1 and 2 have gozzos, level 3 a gozzo and a tartana, level 4 two tartanas. Nothing changed; waiting for which he means.
- Test runs now go through `bb-tools/play-apart.sh`, which runs the working copy under its own save folder so Adam's saves and autosave are never written.

## v1.283 · Roofs one colour again (chat session on Adam's PC, 20 Dec 2026)
- Adam asked for the roofs as before: `house_vary` back to 0. The house card run (`claude/house-card-plan.md`) starts after this commit, tagged `before-house-card`.

## v1.284 · A roof colour for each island (chat session on Adam's PC, 20 Dec 2026)
- One roof colour per island (Palmaria and Gorgona grey, Claude's pick). Not done: the model roofs of placed buildings still clay on a grey island.

## v1.285 · House card run, HC1 and HC2 (chat session on Adam's PC, 20 Dec 2026)
- HC1: the card's facts as one dictionary (`house_facts.gd`), 51 rule checks; not published on its own.
- HC2: the Needs tab drawn after the mockup, on by default, old card behind "New house card: off" and `--oldhousecard`.
- What got worse: the card is far bigger than the old one (760 against 400 wide) and hides more of the town; the view slides once when it would cover the house.
- Left for later chunks: hover boxes and the upgrade under way (HC3), People and Function tabs (HC4), eating order and the full checks (HC5).

## v1.286 · House card run, HC3 (chat session on Adam's PC, 20 Dec 2026)
- Hover boxes on every need row; the upgrade box shows what has arrived and the time left while the builders are at work.
- The card uses its full allowed height. What got worse: it is now up to 680 tall at 1600x900 and covers most of one side of the screen.

## v1.287 · House card run, HC4 (chat session on Adam's PC, 20 Dec 2026)
- People and Function tabs in the new style, from what the game holds; four kinds of line left out (listed in the README).

## v1.288 · House card run, HC5 and the end of the run (chat session on Adam's PC, 20 Dec 2026)
- Eating order with the new time: soonest to spoil first. Full test run, late save in real frames, handoff written.
- Found, not changed: `sea_sets_test` fails 2 of 4; salted fish is given 1 sunrise by the spoiling rule with the new time.

## v1.289 · Cala piazza model, plan P2: fixed entrances (chat session on Adam's PC, 20 Dec 2026)
- Three entrances in data (level back way, south steps, east steps); roads are led to them or refused; cart roads by the level way only; plots kept clear in front; steps built with the piazza. The model's switch stays off.
- Test `--entrancetest` passes by real clicks. Not watched: people, mules and carts moving. Next: P3, P4.
- Questions for Adam: are the three entrances in the right places; is the look good enough to switch the model on.

## v1.290 · Half the walking pace (chat session on Adam's PC, 20 Dec 2026)
- People 0.7, mules 0.75, carts 0.875 m/s on screen; looks only. Trips too long for the day at that pace go just fast enough to be home by dawn (12 of 271 on Adam's late save, at most 0.96 m/s).
- Not measured: frame cost against the old pace. Not watched by hand.

## Piazza look run (cloud session, unattended, 20 to 21 Dec 2026; brief `claude/piazza-look-plan.md`)
Adam: "Please go ahead with these - unattended, overnight run" (the piazza and boat plan). Notes per chunk below.

### v1.291 · A smaller tartana (chunk B1)
- Done as the plan says: one number from the three models' lengths (0.721), used by everything that draws or sizes a tartana.
- **Decided without Adam:** the water a tartana needs at a berth shrank with it (2 m to 1.44 m), because the plan lists "the
  water depth it needs" among the things that must read the new size. This is the one rule that moved.
- **Decided without Adam:** the half-built tartana at the level 2 boatyard was left at 9 m (see `godot/README.md`).
- **Decided without Adam:** cargo pieces shrink with the deck.
- Found, not mended: `tests/fleet_test.gd` has a script error from the 17 Dec rename of the fishing leudo to a tartana.
- Pictures are from the browser renderer (a cloud session has no graphics card; the PC renderer runs here in software, slowly).

### v1.292 · Piazza walls of real stones (chunk PL1)
- Walls, cut walls and kerb of a levelled piazza are separate stones; two styles; switch in Test tools. Details in `godot/README.md`.
- The tag `before-piazza-look` could not be pushed from the cloud session (tags are refused): **the commit before PL1 is
  `5dcf193` (v1.291)**. Adam or a PC session can tag it: `git tag before-piazza-look 5dcf193 && git push origin before-piazza-look`.
- **Frame time:** Adam's late save is not in the repository, so it could not be played here. Old and new were timed taking
  turns in the same game (the script-built Porto Vecchio, day 6) on the cloud's software renderer: no difference above
  the noise at 30 m. The 170 m view timed out. A real measure on Adam's PC is still owed.
- **Decided without Adam:** default style in between at roughness 0.5; lean 7 cm a metre; cap stones 14 cm high and 50 cm
  deep, 3 cm above the old kerb level; colour a quarter the town's stone; stones stop being drawn past 170 m; no shadows
  from single stones.
- **What got worse:** from far off (80 m and more) the wall is darker than the old one and its top edge is less crisp.
  On Capraia's dark stone the wall is greyer than the golden Cala wall Adam liked.

### v1.293 · Piazza steps that look built (chunk PL2)
- Block stones along each step's edge, stone sides with a sloping cap, pots shrunk to fit a tread. Details in `godot/README.md`.
- **The cause of "bits sticking through", confirmed in a picture:** pots wider than a tread.
- **Decided without Adam:** the pots stay on the steps, shrunk to about 0.73 (the plan allowed leaving them out); the
  sides stand 10 cm above the treads with a sloping cap, not a stepped one; block stones are 19 cm deep so a strip of
  tread shows behind them (a tread is only 32 cm deep by the rules).
- **What got worse:** the sloping cap stones on the flight's sides look like separate tilted blocks, with small saw-tooth
  gaps between them. At 80 m and more the flight is darker than before. This is the part most likely to need a second try.
- **What lane steps would take (asked for in the plan):** `_draw_steps` draws each lane step as quads in the lane's own
  mesh. To match, it would call `StoneWall.row()` for every step's edge and `StoneWall.wall()` for the side walls it
  already draws, and hand the stones to one batch for each lane piece. The code for the stones is ready; the work is
  finding each step's edge line and side lines in `_draw_steps` (about 170 lines), the many more stones (every stepped lane
  in a hill town), and a distance cut-off so far lanes cost nothing. Half a day's run, with a frame time check on a big town.


### v1.294 · Piazza floors of slabs or cobbles (chunk PL3)
- Two new floors, slabs (default) and cobbles; a switch in Test tools; step treads are cobbles. Details and the "why it
  read as flat" finding in `godot/README.md`.
- **Decided without Adam:** slabs as the default (the plan's default); one stone set for all five town levels, with the
  earth, the paleness and the smoothness set by level; the floor's colour is set in data, not taken from the photo, and
  is a sandy stone for both floors; the well's own apron takes the same floor.
- **Found and mended:** the wall stones of v1.292 and v1.293 were too pale in the browser version only. The cloud's
  pictures for those two versions were mostly taken with the PC renderer, which was right, so it was missed.
- **What got worse:** the level 5 "marble" piazza is no longer marble: it is the same stone as the others, cleanest and
  palest. The slabs are crazy paving (irregular shapes), not squared flagstones. Where two layings meet, a few stones are
  cut short by a neighbour. Level 1 no longer looks like beaten earth with nothing on it: it is earth with stones in it.
- **Size:** the six new pictures add 1.8 MB: `index.pck` is now 94,736,452 bytes, 90% of the 104,857,600 limit. The next run that adds pictures should first look for old ones to drop.

### v1.295 · Piazza edges and wear (chunk PL4)
- Dirt and weeds at the edge, worn tracks from each entrance to the well, a ragged edge on piazzas that lie on the
  ground, loose stones at the wall's foot. Details in `godot/README.md`.
- **Decided without Adam:** an entrance is where a lane crosses or ends at the piazza's edge, plus the flight of steps;
  the weeds are colour in the joints, not separate plants; the ragged edge reaches 45 cm out; no ragged edge on a
  levelled piazza (its kerb is its edge).
- **Not done from the plan's list:** "in corners" has no rule of its own: a corner gets the same dirt as any edge.
  Dirt follows the piazza's edge only, so a house standing well inside the edge line gets no dirt at its own wall.
- **What got worse:** on a level 1 piazza the outer metre is nearly all earth, so the ragged stones hardly show there
  (they show from level 2 up). The worn track is drawn as a straight band with a wander; where two meet at the well
  they make a pale patch. Loose stones are small and easy to miss from the normal camera.
- The pictures of the piazza lying on the ground were made by switching levelling off in a town whose ground was already cut level: the grey and blue patch behind the well is that test's leftover, not the game.

### v1.296 · The new piazza stone, checked everywhere (chunk PL5)
- Piazzettas, an enlarged piazza, a piazza on the ground and Giannutri's pale stone all checked in pictures. Two faults
  mended (the floor ignored the island's stone; the well's apron could take the edge wear). The list of other stonework
  that now looks plain is in `godot/README.md`, pictures in `docs/progress/piazza-look/pl5/`.
- **Seen, not mine, not changed:** on Giannutri a palm stands in the middle of the script-built piazza (trees are not
  cleared from a piazza there). `--piazzettaonly` prints FAIL for "0 new plots face it" on the script-built town; to be
  checked against the old stonework in PL6.
- **What got worse:** nothing new seen in this chunk.

### v1.297 · Piazza look, checked and a cheaper floor (chunk PL6)
- The handoff is `claude/handoff-2026-12-20-piazza-look-run.md`: what was done, what got worse, Claude's picks, and seven
  questions for Adam as tick boxes with a picture beside each.
- Rule tests: 78 of 80 files pass. `fleet_test.gd` (known, from the 17 Dec rename) and `sea_sets_test.gd` (wave sets)
  fail; neither touches anything this run changed.
- The late save (the script-built game played to its end) in real frames, new and old taking turns twice: 3.45 s against
  3.38 s a frame on the cloud's software renderer, inside the noise; no works appearing after the load.
- `index.pck`: 94,751,620 bytes (90% of the limit).
- New in `claude/engine-facts.md`: the browser renderer reads a plain number in a shader differently from a colour.
- `DESIGN.md` has a new line on how a piazza looks. `claude/README.md` points to the handoff.
- **Still owed:** frame time on Adam's PC, new against old, in the widest view.
- Frame time, old and new taking turns three times each (software renderer): at 30 m the new floor cost 11%; the
  stone map now uses plain filtering and the gap is 4%. At 170 m the gap is 4% before and after. Turns of the same
  setting differ by 3 to 6%.


## Run: real carrying (unattended, from 21 Dec 2026; brief `claude/real-carrying-plan.md`)
### v1.298 · RC1 one speed and a 12 minute day
- Done as described in godot/README.md. Claude's picks: mule 2.1 and cart 2.45 m/s; even 24 clock hours with a faster
  night; anchovy boats 0.875 to 1.035 of the day; no x10 step.
- **Fresh start FAILS with Real carrying on** (passes off): the town grows too slowly for the 127-day script (route,
  dockhouse, over water, salted fish shipped not reached). Left for RC6's tuning; the game itself plays.
- The live_fish.json and time.json speeds are now spare while it is on (kept only so the switch off is v1.297).
### v1.299 · RC2 loads and who carries
- Loads, one boat table, the fisher and a child with the "fullest goes first" rule; check tools/rc2_check.gd matches
  Adam's two-family example. Part: stone in boats still takes 1 space. Claude's pick: one child on the boat leg.
### v1.300 · RC3 the figure you see is the rule
- Carriers always drawn with Real carrying on; numbers while fish is shown; child behind adult. --rc3shots check PASS
  (store house rises only on arrival; nobody out at 02:00). Part: empty walks back not drawn; no number at the landing.
### v1.301 · RC4 Deliver to
- Store house 13:32 against straight to the stall 10:41 for the first fish at a stall. Part: no mule legs, no store
  house stall choice, no dockhouse drop-off, no carts (they need the mule locks reworked: next session).
### v1.302 · RC5 map marks
- Done: white 0s hidden, red 0 kept, no shopper numbers, no larder marks. Part: carrier card, all-food right-click and
  graph line not built; the mule number not checked in a picture.
### RC6 (no version): speed and handoff
- End of a sunrise, speed.save, taking turns: off 315/301 ms, on 412/413 ms (cloud). Handoff:
  claude/handoff-2026-12-21-real-carrying-run.md. Not done: 30-sunrise tuning, mending the fresh start with it on.

### Continuing the run (22 Dec 2026, Adam: "work through the list until finished", medium effort)
- Adam asked why the first pass marked pieces as "part" without trying them. The answer, written here so it is kept:
  it put getting every chunk published ahead of finishing each, used the plan's "stop and say" line as leave to skip,
  and carried a "low effort" setting into an unattended run. Now each unbuilt piece gets its three real tries.
### v1.303 · RC1 x10 step, RC2 stone in boats
- x10 timed and kept (cloud, no drawing: 7.0 ms average, longest 23 ms). Stone 2 spaces in routes, founding, outposts.

### v1.304 · RC2 to RC6 finished
- Found on going back: (1) Real carrying had made every food live, not fish only; (2) the movers acted out the store house's
  fish runs a second time (the mules with no number); (3) the one rule covered only the boat leg; (4) people other than the
  fish carriers were out at night; (5) arrivals run on real seconds, so 3.4 times as many families came each sunrise, which
  is why the fresh start failed. All mended; the tables are in godot/README.md v1.304 and the handoff.
- The rules are event-driven now; the end of a sunrise is no slower than with the switch off (344 and 396 against 416 and 427 ms).
- An independent reviewer read the whole change against the plan before publishing; it found five faults, all mended and
  now played by `tools/rc_review_check.gd` and `--rc4card`: carriers of a store house leaving one at a time, a mule given on a
  card not counting until the next sunrise, the clock jumping when the switch is pressed in mid-game, "Night: looks only"
  starting the day at midnight, and x10 offered with the switch off. `tests/fleet_test.gd` still asked for a leudo (v1.249).

### v1.305 · New sack, fish crate and trough (chat session, 22 Dec 2026)
- Adam picked the Opus 5.6 models; swapped in under the old names, textures kept through `textured_slots`. Checked with
  before/after pictures and an 8-day fresh start (no script errors, records add up; too short to reach the test's goals, and the full run was not done). Details in godot/README.md.

### v1.306 · Ten new goods and harbour models (chat session, 22 Dec 2026)
- Ten more Opus 5.6 models swapped in under the old names. Same fresh-start results as v1.305. Details in godot/README.md.
- `index.pck` is 102.8 MB of the 104.9 allowed: the next textured pack needs room made first.

### v1.307 · New foam and open sea (sea round one, chat session, 22 Dec 2026)
- Details in godot/README.md. Built and judged from still pictures and short rows of frames; the movement needs Adam's eyes.
- What got worse: a little slower (cloud: 7% near the shore); some water looks shallower than it is; the outline where the ground meets the
  water is still slightly stepped close up; the small waves at Cala are strong enough to hide some of the floor.
- Tune next: the speed of the shore's wash, how strongly the small waves show (`sea3.chop`), number of glints.
- Next rounds agreed in outline (Adam, 22 Dec: visuals only for now): round two, shore waves that rise, break and run up the beach, with wet
  stones; round three, spray on exposed rocks and trails behind boats. Waiting, not to be built yet: three kinds of coast (gentle, steep,
  rocky), where every steep site must be reachable by road from a gozzo landing on the same island.
