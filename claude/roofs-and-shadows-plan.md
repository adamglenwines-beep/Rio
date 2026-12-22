# Roofs and shadows run: the plan and checklist (Adam, 17 Dec 2026)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

This file is the whole brief for the next Claude Code run. Every session reads it, does the next unticked chunk, ticks it off
here, and carries on until every box is ticked or marked. Details marked "Claude's pick" are ones Adam has not checked; list
them in the handoff. Live when this was written: v1.241. Fetch first and build on the newest `godot-v1`.

## What Adam wants
- **The new 3D tiled roofs in the real game** (roof 2 of the mock-up, "real 3D ridges"). He approved it on 17 Dec.
- **A near and a far roof:** roof 2 close up, the flat painted roof 1 far away. He agreed to this on 17 Dec.
- **Darker shadows.** He saw that this is the biggest difference left from his picture.
- **The clear sea at Cala del Ceppo in the real game** (SEA1 and SEA2 from the test copy). He said yes on 17 Dec, evening, with
  these choices: keep SEA1's colours and net of light; keep the wider shallows, but narrower; keep SEA2's boulders and weed, but
  crisper; Cala only for now.
- **The test town's rocks in the real game, in the sea at Cala** (17 Dec, evening: "Can we put these in the game and on the roadmap?"). The
  rocks only, not the new piazza model (that came later: see Part P, 18 Dec).
- **The rest of the Cala look in the real game** (17 Dec, evening): darker and grassier ground, no haze, and more bushes on the hillsides.
- **Three small jobs from the graphics report** (17 Dec, evening): soft dark edges in corners, bumps and damp on stone houses, and a mix of wall
  stones. This lifts his earlier "stone is parked" for house walls only.
- **Right-clicking a food shows that food on the map** (17 Dec, evening), as the last job but one.
- **A new way for time to work** (17 Dec, evening, chunks T0 to T8; agreed in a chat that night). One sunrise counts as a week; food comes
  in crates; people walk at a believable speed; the daily rhythm stays on screen. All behind one switch until tested. Details in the T section.
- The roofs' colour is **noted for later, not for this run** (see "Noted, not to be done yet").

Target picture: `docs/reference/cala-roof-target.jpg`. Mock-up pictures: `docs/progress/roofs/mockup-high.jpg`, `-mid.jpg`,
`-close.jpg`, `-shadows.jpg`. The working mock-up is on branch `test/cala-roofs` (never merge it: it sits on other test patches).
Copy the code across by hand: `godot/scripts/roof_test.gd`, `godot/shaders/roof_test.gdshader`, the changes in `kit_house.gd`,
and the `LOOKS` part of `_shots` in `main.gd`. `tools/look_test/README.md` on that branch says how to run it.

## Rules for the run
- As in `claude/plot-drawing-plan.md` and `claude/live-goods-plan.md` ("Rules for the run", "Running unattended"). Setup, checking
  and publishing are in `claude/run-plan.md`. Read `CLAUDE.md`, `DESIGN.md`, `claude/engine-facts.md` and the newest handoff first.
- **Read this file again after every chunk.** Adam may add to it.
- Each chunk is its own published version, with its own switch in Test tools, its numbers in a JSON file under `godot/data/`, and a
  flag to start without it. Off = exactly as v1.241. Old saves do not matter.
- **Adam's PC is the one that counts, and it is slow.** GeForce GTX 1050 Ti (4 GB), Intel i7-3770. His own speed test
  (`docs/progress/pc-speed/report.md` on branch `pc-speed`) found 18 to 30 frames a second, held back by the graphics card, and
  building work about **3 times slower than the cloud**. Multiply cloud building times by 3 before judging them.
- The cloud has no graphics card: never report its frame times as if they were his.

## The order
R1 the new roofs. R2 the near and far swap. R3 everything else with a tiled roof. A1 no haze, G1 the ground, B1 bushes: these come before the shadows, as they change how light and dark everything looks. S1 darker shadows. SEA1 the clear water at Cala, K1 the rocks in the sea, SEA2 the boulders on its sea floor. W1 stone walls, W2 a mix of stones. T0 to T8 how time works (added 17 Dec, evening; in that order). F1 right-click a food (**last but one**). V1 one test villager. Then, added 18 Dec, in the order Adam chose: **Z1** the placeholder lighthouse (done), **OS1 to OS3** the osterias, **P1 to P4** the Cala piazza as a 3D model, **Z2 and Z3** the placeholder boatyards. Then the checks at the end.
**Publish R1 switched off.** Switch it on when R2 is done.

---

- [x] v1.242 **R1 · The new 3D tiled roofs on houses** (switch off until R2)
  - On every house that has a clay roof: round ridges for each column of tiles, painted rows, open tile ends at the gutter, round
    tiles along the top and down the edges, mortar under them so nothing shows through. As `mode == 2` in `roof_test.gd`.
  - Leave out "every tile a shape" (mode 3) and the 4-kinds-at-once test code.
  - Sizes in the mock-up: column 0.34 m, row 0.50 m, round part 0.80 of a column, 0.105 m high. Keep the fade that melts tiles into their average
    colour before they can flicker.
  - **The shape of the roof does not change**, so reach, plots, walls, gutters, chimneys and the roof edge shade (E1) stay as they are.
  - Works on every roof the planner can make: plain, L-shaped and corner houses, wedges, triangles, annexes, country cottages if they use
    the same roof. A cut slope must have no holes and no tile standing out past the edge.
  - **Palettes:** today `_palette_env` sets three roof colours (`tile_a`, `tile_b`, `tile_c`) and the new roof has five. Work the
    five out from the palette's three, so the Colours button still changes the roofs. For the default palette use the mock-up's five.
  - **Building time.** In the mock-up 34 roofs took about 0.6 s in the cloud, so roughly 0.05 s a house on his PC, and hundreds
    of houses would freeze a load for 15 s or more. Make it at least 3 times quicker: fill arrays straight, with no function call per corner; keep a
    house's roof when its key has not changed (houses already do this); on a load or a palette change, build a few roofs a frame and show
    the flat roof until each is ready. A palette change should only set colours, not build roofs again.
  - *Done when* pictures from the mock-up's views match roof 2, a test walks every roof shape and finds no hole or stray tile, approving a house
    adds no freeze over 50 ms in the cloud because of its roof, and the building time before and after is in the handoff.

- [x] v1.243 **R2 · Near and far roofs, then switch on**
  - Roof 2 near, roof 1 (flat, painted, same colours and tile numbers, `mode == 1`) far, by `visibility_range` with a margin, the way
    `island_trees.gd` swaps its leaves. Start at 70 m (Claude's pick) and choose the distance where the swap cannot be seen.
  - The chimney, gable walls and the boards under the eaves are in the same mesh in the mock-up. Split them off so they are not built or
    swapped twice. The far roof's shadow should match the near one's.
  - Godot only makes its own reduced versions when a model is imported, so it does nothing for these roofs. Do not turn it on for them:
    it stripped the leaves off the trees (`claude/engine-facts.md`).
  - *Done when* pictures just either side of the swap look the same, a slow flight past the town (a row of stills) shows no pop and no
    crawling or sparkling, and the triangles drawn are reported for v1.241, R1 and R2 at close, town and whole-island views.
  - Then switch both on.

- [x] v1.244 **R3 · Everything else with a tiled roof**
  - List what else shows clay tiles (church, dockhouse, stables, sheds, stores, placed buildings) and how each is made: some use
    `roof.gdshader`, some have a picture on a Blender model.
  - The ones drawn in code get the new roof. For Blender models only match the colour (Claude's pick); say in the handoff which
    ones then look out of place, with a picture.
  - **Slate roofs** (`roof_slate`, flat slates) keep their flat look. Check they still work and sit well beside the new roofs.
  - *Done when* a picture of a whole town shows no bright orange roof or ridge left by accident.

**A1, G1 and B1: the rest of the Cala look** (Adam, 17 Dec, evening). He gave it a "1000000% yes" on 16 Dec. Picture: `docs/progress/cala-look/before-after.jpg` on
branch `test/cala-look`. Never merge that branch. Compare its files with v1.230 (`f447ee6`) to see each change; its JSON files were also saved in
another layout, so compare the values, not the lines. Everywhere on the islands, not only at Cala. Each has its own switch.

- [x] v1.245 **A1 · No haze, stronger colours**
  - In the test: `env.fog_enabled = false` by day, in `_apply_time`. Change the haze only here. The grey shade light and the longer shadow reach that
    sat beside it belong to S1, if they are wanted at all.
  - Far islands and the edge of the sea must still look far away. If they look cut out or show a hard edge, keep a very thin haze far off only.
  - *Done when* pictures close up, at 170 m and of the whole island, at 10 am, 1 pm and late, show clearer colours with a good horizon.

- [x] v1.246 **G1 · Darker, grassier ground** (browner than the test close up: see PROGRESS)
  - The colours are in `field.gdshader` (grass, dry grass, earth, scrub, terrace soil and green, rock, sand, trodden ground, and a slow light and dark
    patchiness). Put the numbers in data. Leave out the piazza's own floor and its weeds (`ground.gdshader`): they belong to the piazza model.
  - It must work with the Colours button, and at dusk and night without going black. Lanes, plot outlines, drawn zones and map marks must stay easy to
    read on the darker ground.
  - *Done when* before and after pictures on all the islands, at the same hours as A1, match the test's ground and nothing is lost in black.

- [x] v1.247 **B1 · More bushes on the hillsides, and no more trees**
  - **Adam says the number of trees is right. Keep `trees.json` as it is.** Most of the "bushes" in the test picture were really small trees: it raised the
    scattered trees from 64 to about 410. Do not copy that.
  - Get the same look from bushes: low, rounded Mediterranean scrub in loose patches, thicker on steep and unused ground. The test also
    raised `plants` in `ground.json` (scrub 0.05 to 0.22, 1.4 to 3.2 plants a square metre, drawn to 260 m, not 120). Start far below those numbers,
    since they would be heavy for his card; a few light bush models used again and again may be cheaper. Not round green balls.
  - None on lanes, plots, piazzas, terraces or anything built; they go when he builds, as the trees do. Building must not get slower.
  - *Done when* the hillsides look as green as the test from 170 m, the tree count is unchanged, and triangles and cloud frame time
    before and after are in the handoff.

- [x] v1.248 **S1 · Darker shadows**
  - Adam: "I also want to make our shadows darker." Why they look weak now: soft extra light fills every shaded place, so shade never gets dark.
  - What worked on the test copy, at 1 pm: flat light times 0.65; the two fill lights (`fill`, `bounce`) times 0.5; shadow blur 1.4 to 0.9;
    `ssao_light_affect` 0 to 0.2; sun times 1.05. The darkest parts went from 34 to 26 (his picture 23; 0 is black).
    Sunny parts hardly changed. At 2 pm, flat light times 0.4 was too much: the piazza went gloomy.
  - **The real game's light is not the test copy's.** The test copy has no haze, grey flat light at 0.50 and a 350 m shadow reach; the real game has
    violet flat light at 0.62, haze and 110 m. Use the numbers above as the aim, not as settings to copy. Change only the old lighting
    (his default), by day, through `_apply_time` and `_lighting_base`. Night and lamps stay as they are.
  - **Soft dark edges in corners** (Adam ticked this from the report, 17 Dec): this is the `ssao_light_affect` change above. The report liked 0.25. Give it
    **its own switch**, as it may slow his graphics card.
  - A1 has already taken the haze away by now, and G1 has darkened the ground, so judge the shade again from there.
  - Keep some blue in the shade. No wall in shade may lose its colour or its windows.
  - Put a "Shade" slider or three steps (as now, darker, darkest) in Test tools, so Adam can pick by eye on his own PC. Default: darker.
  - **Always picture at 10 am, 1 pm and 4 pm**, and from two sides of the town. At 10 am the sun is behind the camera at Cala and shadows
    hide behind the houses, which is why the first mock-up looked flat. 1 pm is nearest to his picture.
  - *Done when* before and after pictures at those hours, high up and at street level, show darker shade with nothing lost in black, and
    the darkest-parts numbers are in the handoff.

## Also in this run (Adam may add to this)

Added 17 Dec, evening. Do these after S1, because S1 changes the light the sea is judged in. Read first: `docs/reports/cala-sea.md` and the
SEA1 and SEA2 parts of `claude/plot-drawing-plan.md` (their rules still hold: the water stays solid, no speckle, no shimmer, nothing that
visibly repeats, the land does not move). Target: `docs/reference/cala-sea-target.jpg`. The working test is on branch `test/cala-sea`:
**never merge it**, copy the code across by hand. Each has its own switch in Test tools and a flag. Up to three real tries each.

- [x] v1.250 **SEA1 · Clear water and gentler shallows at Cala, in the real game**
  - Keep the test's colours, its net of light at height, and its slower fade into deep blue. The test copy has different light, so match
    what is seen on screen, not the numbers in the files.
  - **Narrower shallows than the test.** The test sloped out for about 120 m and faded back by 180 m. Aim for about half: a slope of about
    60 m, fading back by about 90 m (Claude's pick). There must still be no hard line between turquoise and navy, close up or from 170 m.
  - Change the sea floor round Cala only, in the island's source file (`shelf_spots`). Every land height and the coastline stay exactly as they are.
  - Do not change the rules for piers, berths or breakwalls. Make the report's table again for the narrower floor: how far out each depth
    starts, how much longer a pier must be for a leudo and for the biggest boats, and which deep berths are lost.
  - **Harbours already built at Cala:** say what happens to a pier, dock, berth or breakwall in a saved game whose water is now shallower. A boat
    must not be left sitting on the sea floor. Old saves may break, but the game must not crash or do it silently.
  - *Done when* before and after pictures from the report's cameras, at 10 am, 1 pm and late, show the clear water with no hard line; the land
    check passes; the harbour table is in the handoff; and the harbour tests pass.

- [x] v1.251 **K1 · The test town's rocks in the sea at Cala, in the real game** (after SEA1, before SEA2)
  - In the test, the rocks are one mesh called `Rocks` inside `godot/kit/test/piazza_ceppo.glb`, made by `rock()` in
    `tools/look_test/asset3.py` on `test/cala-sea`. They were only ever placed for that one test town. **Bring across the rocks, not the piazza.**
  - **That mesh has about 191,000 triangles, too many for Adam's graphics card.** Make about 8 different rocks the same way (Claude's pick) as
    small models, and use them again and again, turned and scaled, so many are drawn at once. They are imported models, so Godot makes
    their reduced far versions itself (`claude/engine-facts.md`). Aim for under 20,000 triangles for all of Cala's rocks at town view.
  - **Only in the sea, never on the shore** (Adam, 17 Dec). Every rock stands on the sea floor with water all round it. None on the beach, the
    bank or any dry ground. (The test also had some on the land and along its sea wall; leave those out, and do not copy its places.)
  - At Cala they take the place of the code-made boulders from `_island_boulders`, so take those away there, the ones on its shore too. The
    rest of Capraia and the other islands keep theirs. Put the numbers in data, so other coves can have the new rocks later.
  - **Place them by the real sea floor**, after SEA1's new shallows: in loose groups, big and small together, most of them standing out of the
    water, close in and a little way out, with gaps. Always leave open water from the cove to the open sea.
  - **Rocks stay when something is built there** (Adam, 17 Dec). Take away only the ones that get in the way. They never stop him building:
    - *Boats steer round the big rocks*, as they do round piers: add the rocks' outlines to `SeaLanes.set_blocks`, grown by the same distance a
      boat keeps off a pier. Mind its 5 m squares: a small outline can miss every square's middle and block nothing.
    - *Piers, docks, slipways and breakwalls:* rocks stay under and round them. None may poke up through the top; take away or lower those.
      None where a boat ties up or on a boat ramp.
    - *Houses and other buildings at the water's edge:* a rock showing through a wall or the floor is fine and the building never moves or
      changes shape for it. Take one away only if it blocks a door or steps, covers a window or comes through the roof.
    - A rock must never be why a harbour is shut in: if a new pier or wall would leave boats no way out only because of rocks, take rocks away.
  - *Done when* pictures from the report's cameras show the water at Cala as rocky as the test; no rock stands on dry ground; a pier and a
    breakwall built through a group of rocks keep the rocks round them, with none through the top; a boat's course is seen to bend round a big
    rock; a test finds no rock in a berth or on a course; and the triangles before and after are in the handoff.

- [x] v1.252 **SEA2 · Boulders and weed on the sea floor at Cala, in the real game**
  - Keep the test's way of doing it: a modelled floor pictured from straight above (colour and height), shown by the solid water shader.
    Remake it to fit SEA1's narrower shallows.
  - **Crisper boulders.** In the test they were soft close up. Aim for clear edges and bright sunlit tops, as in the target, and let the net of
    light lie on the boulders too. Try sharper height and colour pictures first; go finer than 10 cm a dot only if it is needed, and report the memory.
  - **Use K1's rocks** for the ones that stick out of the water, so that each carries on below it with no cut-off line. If a rock is cleared because
    something was built there, its part below the water must not be left looking odd.
  - Every boulder's top stays at least 0.8 m under the water, so no boat sails through one. Check this against piers and breakwalls too:
    no boulder may show through one.
  - It fades into the ordinary floor with no visible edge. **Cala only.** Do not start on other coasts. The idea for later is a set of reusable boulder pieces.
  - *Done when* separate boulders and weed show through the water from above and at a slant, they hold together close up, and side by side pictures
    (target, SEA1, SEA1 with SEA2) are in the handoff.

**Cost of all three:** Adam's graphics card is already the slow part. Give each switch's cloud cost as a rough guide only. If a chunk adds more than
about 5% to a frame in the cloud, make it cheaper before switching it on. In the handoff, give him plain steps to compare frames a
second at Cala with SEA1, K1 and SEA2 on and off.

**W1 and W2: stone house walls** (Adam ticked both from the graphics report, 17 Dec, evening). The working code is on branch `test/cala-look-2` (`plaster.gdshader`,
and the `STONE` and `STONETYPES` lines in `main.gd`). Never merge it: copy by hand. House walls only: steps, house bases, retaining walls and
terraces stay as they are, since those stone changes are still parked.

- [x] v1.253 **W1 · Bumps and damp on stone houses**
  - Bare stone gets the bump picture already in the files (`stone_wall_n.jpg`), roughness that varies, a damp darker foot, faint streaks under the
    sills, and a slightly different stone size and colour from house to house.
  - It must look right with E1's roof edge shade and S1's darker shade: no wall goes black. Check for sparkle while the camera moves.
  - *Done when* before and after pictures of level 1 houses, close up and at 80 m, in sun and in shade, look less like a flat print.

- [x] v1.254 **W2 · A mix of wall stones**
  - Each bare stone house takes one of three stones, always in its own island's colour (`Origins.tint`). A house keeps its stone for good.
  - Two are settled (Claude's pick): the present one, which is also the country cottage's wall stone he likes best, so use it most; and `wall_stone_c`.
  - The report found the third, `rock_face_03`, too rough for a wall. Try one calmer CC0 stone in its place, note the licence, and use
    only the two if it doesn't look right.
  - *Done when* a picture of a level 1 street shows the mix and it still looks like one town. Ask Adam which stones to keep.

**T0 to T8: how time works** (Adam, 17 Dec, evening; he took all of Claude's recommendations from a chat that night). Do these after W2 and
before F1, in this order. Read first: `godot/data/live_fish.json`, `coin.json` (`rent.every_seconds`, `day`), `trades.json`, `households.json`,
`trade_post.json`, `godot/scripts/live_fish.gd`, `live_tick` and `_play_tick` in `plot_field.gd`, `claude/live-goods-plan.md`,
`claude/handoff-2026-12-16-live-goods-run.md`, `claude/next-roadmap-discussion-2026-12-14.md` (later ideas: do not block them) and
`docs/progress/pc-speed/report.md` on branch `pc-speed`.

**Why.** Carriers walk 2,400 effort a game hour (`live_fish.json speed`). A game hour is 16.5 real seconds by day and about 2 by night
(`coin.json`: 210 s a day, `night_from` 0.88), so people move about 145 m a second by day and 8.4 times faster at night. That speed exists only
so fish can get from the boat to the 19:00 meal within one short day.

**What was agreed (the whole idea, in one place):**
1. One sunrise to sunrise on screen (still 210 s at normal speed) counts as **a week** in the rules. Counts that run by the day keep their numbers.
2. One food icon is **a crate that feeds one family for that week**. Every family eats **1 crate a sunrise, at every level**.
3. **Variety, not volume:** level 2 needs 2 different kinds over its last 2 sunrises; level 3 and up need 3 kinds over their last 3.
4. **No 19:00 meal.** Families eat at sunrise from the larder. The larder holds 2 crates: this sunrise's and **a spare**.
5. People walk at **a believable speed, per real second**, the same by day and by night. A trip can carry on into the next sunrise.
6. **Nobody starts a new trip after dusk.** A trip under way finishes. The town goes home at dusk; at night only anchovy boats move, lamps lit.
7. Fishing boats **land 9:00 to 10:30** (they go out at dawn, 07:00).
8. The top bar shows **"early June" / "late June"**, not a date. 4 sunrises a month, 2 to each half.
9. Unsold fresh food spoils at the end of the sunrise after it lands or is made. In the larder it is eaten, not spoiled.
10. **All foods**, not only fish: fish, anchovies, tuna, shellfish, lemons, bread and salted fish (the goods with `need: food` in `trades.json`).
11. Spreading the end-of-day work: **measure first, then decide** (T8).

**Rules for the T chunks:**
- **One switch for the lot:** "New time" in Test tools, `godot/data/time.json` (`on`), flags `--newtime` / `--nonewtime`. It stays **off** until
  T7's checks pass. Off = the game exactly as before T1, every old test passing.
- Every number in `time.json` (or the file it belongs to): speeds, landing hours, larder size, variety sunrises, spoiling, calendar words.
- **Do not touch:** the reach limits in `households.json` (how far food may be), the plot planner, roofs and every look chunk above, boat routes,
  voyages and the trade post (beyond what T5 says), stone, wood, cloth and pottery (they stay on the daily sum and the daily carrying
  allowance), the arrival clock (real seconds), rent and upkeep amounts, the 210 s day, night lights and anchovy boats' look, the block people.
- **The end of a sunrise must not get slower.** Each chunk runs `--speedtest` on the day-100 save (two and three towns) and puts the table in
  `PROGRESS.md`. If a chunk adds more than 10% to an ordinary end of day, or to finishing a road, make it cheaper before going on. On Adam's PC
  multiply cloud times by about 3.6 (his save at v1.235: 7.2 s; the cloud at v1.237: 2.0 s).
- Trips are 30 to 40 times longer, so **many more loads are on the road at once**. Report the most loads out at once and the badges drawn.
  His graphics card is the slow part: draw loads cheaply (one MultiMesh, as `movers_view.gd`), never a node with a label per load.
- Up to three real tries a chunk, as in "Running unattended". If a chunk cannot be made to work, keep the switch off and say so.

- [x] (no version) **T0 · Measure the game as it is now** (tables in PROGRESS.md, "T0, before")
  - Before changing anything, on the newest `godot-v1`: `--speedtest` on the day-100 save (two and three towns), and the L6 30-day game
    (`claude/handoff-2026-12-16-live-goods-run.md`: fed, hungry, fish spoiled, approval, coin, first fish on a stall, a game step, end of day, most
    loads out at once, every fish counted). Also: families at each level on day 130, and frames' triangles at town view.
  - Add **three test towns** to the scripted game, for T3 onwards (Claude's pick for the layouts, inside the game's reach limits):
    a small flat town (20 families, stall by the harbour, no store house); a big spread-out town (60 families, 2 store houses, 3 stalls up to 150
    effort from them, 2 mules, 1 cart, 2 porters); a hilly town (30 families, store house at the harbour, stall 12 m up the hill, steps, 1 mule,
    2 porters). Each **also with piers 60 m longer** (the sea near Cala may get wider shallows). Run all six with live fish as it is now.
  - No version is published for T0. Write the tables in `PROGRESS.md` as "T0, before".
  - *Done when* the tables are there and the six towns run.

- [x] v1.255 **T1 · Walking per real second** (new time switch, off)
  - With the switch on, a trip of E effort takes E ÷ speed real seconds at normal speed, whatever the hour; game speed (fast) scales it as it
    scales the clock. Start: person 4, mule 4.3, cart 5 effort a second (Claude's pick: the old ratios; about 3 times a real walk). The pictures
    (Movers, load badges, arrows' green/yellow/red) must match the rules.
  - Live fish keeps its 5-minute steps; trips just get their arrival times from real seconds. Mend anything that assumed a trip ends the same day
    (the L6 fault: carriers kept times across the turn of the day and stayed "busy" all the next day).
  - *Done when* a test sends the same trip at 10:00 and at 22:00 and both take the same real seconds; with the switch off every old test passes.

- [x] v1.256 **T2 · The day's rhythm and the larder** (fish only, switch off)
  - Boats land 9:00 to 10:30, spread over the fishing houses (`home_from`, `home_to`; drop `out_h`, never used). Anchovy boats keep their night trip.
  - No new trip of any kind starts after dusk (`coin.json dusk_hour`) or before dawn; trips under way finish.
  - No meal hour. At sunrise each family eats 1 crate from its larder. Larder 2 crates. A family that ate its spare shows **"eating the spare"**
    on its house card and as a mark on the map (yellow), a sunrise before it goes hungry (red). A shopper still on the way home at sunrise counts as home.
  - Who shops first: families with an empty larder, then those on their spare, then the rest (this replaces `others_from_h`).
  - Spoiling: fresh food left in a store house or on a stall spoils at the end of the sunrise after it landed (`fresh_days` 1, as now).
  - *Done when* the L2 to L6 tests pass with the switch off, and with it on every crate is still counted (`balance`) over 30 sunrises.

- [x] v1.257 **T3 · Fish at the new speed: test side by side and tune** (switch off)
  - Run the six T0 towns, the L6 30-day game and the badly laid out town (far store house, no mules, one porter), off and on. For each: fed,
    eating the spare, hungry, spoiled, first crate on a stall, trips per carrier per sunrise (fisher, shopper, mule, cart), most loads out at once,
    end of day, a game step.
  - **What should happen** (Claude's sums on paper, 17 Dec): the small and big towns feed everyone; the hilly town is about 2 crates short until it
    gets one more porter or a mule; the badly laid out town shows the shortage clearly. Longer piers make trips longer but should not starve a
    sensible town.
  - Tune only speeds, load sizes, `wait_h` and landing hours, in that order. Never reach limits.
  - *Done when* every sensible town is fully fed with the switch on, the bad town shows "eating the spare" before anyone goes hungry, and the
    table is in `PROGRESS.md`. If a sensible town cannot be fed in three tries, say which leg is the bottleneck and leave the switch off.

- [x] v1.258 **T4 · A sunrise is a week: the calendar and words** (switch off)
  - The top bar shows the month half, "early June" or "late June" (Claude's pick: start in early April), 4 sunrises a month. No exact date.
    Data: `time.json calendar`. No seasons yet, but keep the month where seasons could read it later.
  - Words that mean a sunrise say "week" with the switch on (rent day becomes rent week, "for 2 days" becomes "for 2 weeks" and so on).
    Numbers stay: rent and upkeep, production, selling caps, approval's 2 low sunrises, the trading ship every 2, boatyard 2/4/6, building works 1,
    boat routes and voyages 1 to 2, records, autosave.
  - Keeping: lemons keep 2 sunrises with the switch on (they keep 7 now, which would be 7 weeks; Claude's pick). Salted fish and wood never spoil.
  - *Done when* a picture of the top bar and of a house card with the switch on is in `docs/progress/time/`, and a test checks the month after 8 sunrises.

- [x] v1.259 **T5 · Every food carried live** (switch off)
  - Anchovies, tuna, shellfish, lemons, bread and salted fish go through the same rules as fish, as crates. Nothing in the rules may say "fish".
    Where each starts: anchovy boats land by dawn; shellfish gatherers carry from their spot; lemon growers from the terraces; bakers from the oven
    (how much bread is made stays the daily sum; only its carrying is live); tuna and salted fish from wherever the game puts them in stock now.
  - **One plan for all foods:** ways are found once per town and shared by every food, never once per food. Finishing a road must not get more
    than 10% slower than T4.
  - Families fetch one crate per trip, choosing the kind their variety needs most (T6), else the nearest. Fish taken by boat routes and the
    trade post: take it from the live stores now, for every food.
  - *Done when* every crate of every food is counted over 30 sunrises, the six towns are still fed, the end-of-day and road times are within
    10% of T4, and right-clicking a food (F1 later) has live loads to show.

- [x] v1.260 **T6 · Food variety for levels 2 and up** (switch off)
  - With the switch on, `food2` = 2 different kinds eaten over the family's last 2 sunrises, `food3` = 3 kinds over the last 3. The larder keeps
    a short record of what was eaten. Still 1 crate a sunrise at every level.
  - *Done when* families at each level on day 130 are reported off and on, and no level sinks by more than one step in the L6 game without a
    reason found (Claude's pick for the bar; report it either way).

- [x] (v1.261, left off) **T7 · Switch on, or not**
  - Run everything again: the six towns, the L6 game, the bad town, `--speedtest`. Switch the new time **on** only if every crate is counted, every
    sensible town is fed, every old test passes with it off, and the end of a sunrise is no slower than T0. Otherwise leave it off and say why.
  - Update `DESIGN.md` (how time works), `godot/README.md` and the live goods card words.
  - *Done when* the decision and its table are in `PROGRESS.md`.

- [x] v1.262 **T8 · The end-of-sunrise freeze: measure, then decide** (tried; switch off)
  - Measure an ordinary end of a sunrise with the new time as T7 left it, on the day-100 save, two and three towns, and on `late.save` from
    branch `pc-speed` (his own save at day 905) if it loads. Split it into its parts as the pc-speed report did.
  - **If the families' day part is still over 150 ms in the cloud** (about half a second on his PC): spread it over the night, one town a
    frame (L in `claude/speed-review.md`). Nothing moves at night now, so the night is the place for it. The order of the night's jobs must not
    change, and 30 sunrises must give the same result to the last coin and crate as without spreading. Behind its own switch.
  - Do not cut the work into finer slices than a town in this run. Say what is left and roughly what each town's piece would cost on his PC.
  - *Done when* the before and after table is in `PROGRESS.md`, with the exact `--speedtest` lines for Adam's PC.

- [x] v1.263 **F1 · Right-click a food to show that food on the map** (keep this the last chunk but one, just before V1)
  - Adam: "Show the icon you click on - if right click lemons, it should show lemons - so can right click on food in the hover menu that drops down."
  - Today a right-click on food in the top bar always shows fish (`bar_goods` in the bar's data: food is fish).
  - In the panel that drops down from food, each food's picture and number (`Food_<key>` in `_bar_fill_hover`, `game_ui.gd`) takes a right-click and
    tracks that food (`Track.toggle`). A second right-click turns it off. The tracked one is marked in the panel, and the banner names it.
  - The panel must stay open long enough to move the mouse into it and click. Put a short line in it saying that you can right-click a food.
  - Right-clicking the food heading itself still shows fish (Claude's pick).
  - **Foods carried live show their moving loads** (after T5, with the new time switched on that is every food). A food still on the daily sum
    shows what the game knows: who makes it, where it is kept and sold, and how much. Never make up moving loads.
  - *Done when* the click test right-clicks every food in the panel, sees the right good tracked each time, and sees it turn off again.

### Always the last chunk
**Anything Adam adds to this run goes in front of V1, not after it** (Adam, 17 Dec, evening). Before starting V1, read this file again and do every other
unticked box first.

- [x] (files only) **V1 · One test villager, made in Blender** (files and pictures only, not in the game)
  - Adam wants to see the standard before deciding on proper people. **The plain block people stay in the game as placeholders for now.**
  - One simple grown-up villager in clothes that fit a 1920s Ligurian fishing village, about 1.7 m tall, in the game's style. Most players see people from a
    middle distance, so shape, clothes and walk matter more than face and hands. Keep it light, because his graphics card is slow: aim
    for under 3,000 triangles and one material (Claude's pick).
  - Give it a skeleton and a walk that loops with no jump. Adam has the free Universal Animation Library (Quaternius, Standard version) and
    it has walks in it. If it is not in the repo and cannot be downloaded, make a simple walk by hand and say so. Note the licence of anything used.
  - Keep the files in `godot/kit/people/test/`, loaded by nothing in the game. Up to three real tries.
  - *Done when* the handoff has pictures close up and from the game's usual height, beside a house door for size, a row of stills of the
    walk, the triangle count, and an honest note on how it would hold up with a hundred people on screen.
  - Ask Adam: keep this style, change it, or leave people as blocks.

---

## OS · Osterias that each look different (Adam, 18 Dec, 7:15 am: "the next item")

**Do this next.** The lighthouse (Z1) is done. If you are part way through a chunk (P1, say), finish and publish that chunk, then do OS1 to OS3, then go
back to the rest of Part P. It is about the osteria **house function** (O1, v1.215). What it does in the game does not change; only its looks do.

**What Adam wants**
- New pieces from his pictures, built and put straight into the game (he does not need to approve pictures first).
- The game chooses which pieces each osteria gets, from the size and shape of the building and the space in front, with a little chance, so
  **each town's osteria looks a little different**.
- Perhaps different pieces at different house levels.

Pictures (Adam, made with Gemini): `docs/reference/osteria/osteria-asset-sheet.png` (the pieces) and `osteria-scene.png` (how it looks together, and
the doors standing open). How it looked at v1.214: `docs/progress/v1.215/pc/`. It had no door on the piazza side, no sign, and metal café tables.

- [x] v1.266 **OS1 · The new pieces** (Blender, the "gozzo treatment", as in the earlier prop packs)
  - Arched tavern doors in a stone surround, closed and standing open. Start from the kit's `archdoor_1800_ground` and `archdoor_2400_ground`.
  - Hanging sign on an iron bracket, with grapes. Two or three shapes.
  - Long signboard for over the door. Three or four wordings: "Osteria con Cucina", "Osteria", "Vino e Cucina", "Osteria del Porto"
    (the last three are Claude's picks). Real, sharp lettering, not copied from the picture.
  - Wooden table with two benches. Barrel table with two stools. These replace the metal `cafe_set` at osterias.
  - If there is time: chalkboard, wicker wine jars, bottle crate. **Not now:** the pergola (Adam will send better vine pictures), the woodshed, the
    hanging chillies, and the sheet's building, shutters, balcony, chimney and roof.
  - Reuse what the game has: `awning` (add two or three stripe colours), `barrel_group`, `wine_cask`, `pot_herbs`, `pot_geranium`, `planter`.
  - Keep them light, because his graphics card is slow: under 3,000 triangles each, sharing materials (Claude's pick).
- [x] v1.266 **OS2 · The game chooses the pieces**
  - **Make it a general "shop front" rule in data, not one for osterias only.** A Sali e Tabacchi and other shops will use it later. Each shop type has a
    list of pieces; each piece has its size, where it goes (wall, over the door, beside the door, out on the paving), the least wall width and
    clear space it needs, the house levels it belongs to, and how likely it is.
  - **Every osteria always has** a door people can use and one sign. The rest fills whatever space is left, the most important first.
  - **Space decides first, then chance.** A narrow house gets the hanging sign, a short awning and perhaps a barrel table. A wide one gets the long signboard,
    tables and barrels. A corner house may dress both sides.
  - **The choice stays the same** for a house: worked out from its place on the map, so it does not change on a redraw, a load or a new day. It may
    change when the house is upgraded.
  - **Towns differ:** the rule looks at the osterias already there and avoids giving two the same sign, awning colour and main furniture.
  - **The door on sloping ground:** in the v1.214 picture the piazza was well below the ground floor. Add steps where needed. If a door cannot fit, use the
    nearest wall that can take one. If none can, say so in the handoff; do not leave a door hanging in the air.
  - Nothing may stand on a lane, in an entrance, on a stall, in the well's clear space or inside another house. People must still get past.
  - **By house level** (Claude's picks, for Adam to check; all in data):
    1. Level 1: door, plain hanging sign, barrel table. Rough and simple.
    2. Level 2: adds an awning or a wooden table with benches, and a pot or two.
    3. Level 3: the long signboard, more tables, stacked barrels.
    4. Level 4 and 5: the grape sign, the smartest awning, planters and flowers, lamps by the door, and a warm glow inside at night.
       The pergola joins here later.
- [x] v1.266 **OS3 · Show it** (see PROGRESS: corner houses one side only, no glow inside)
  - Pictures (PC renderer, close and from the usual height, one at dusk) of at least six osterias: a narrow, a middle and a wide house, a corner, a sloping
    site, and levels 1, 3 and 5. Put them side by side on one sheet so that Adam can see how much they differ.
  - A button in Test tools, "Osteria: try another look", that picks again for the osteria he has clicked.
  - *Done when* a test makes 30 osterias over different houses and every one has a door and a sign, nothing overlaps or floats, at least 15 different
    looks come out, each stays the same after a save and a load; and the fresh-start game still passes. Say honestly which pieces look weakest.

Everything goes behind one switch, "Osteria fronts", **on** from the start, since he asked for it straight in the game. Off = as before.

---

## Z · Placeholder lighthouse and boatyard (Adam, 17 Dec, 23:45; added here 18 Dec)

**Order (Adam, 18 Dec): Z1 the lighthouse (done), then OS1 to OS3 the osterias, then Part P the piazza, then Z2 and Z3 the boatyards.** The notes here are for all
three Z jobs.
**Looks only.** No function, no cost, no workers, no upgrade rules. These are placeholder models that can be placed and
seen. Every choice is Adam's unless marked "Claude's pick".

The source pictures were made by Adam with Gemini on 17 Dec. They are in `docs/reference/placeholder-models/` (added 18 Dec);
its README says which picture is for which job.

- [x] v1.264 **Z1 · Lighthouse (placeholder)** (not on pier ends yet: see PROGRESS)
  - Source: the plain tower on a flat base (no rocks, no keeper's house): `z1-lighthouse-USE-THIS.png`.
  - Claude's picks for changes:
    1. Turn the picture into a 3D model with an image-to-3D tool, or model it simply in Blender if that fails twice.
    2. The weathervane becomes a plain arrow with no letters (the picture's letters are scrambled).
    3. If the railing or the glass lamp room comes out broken, make them simple solid shapes. They only need to read from
       the game camera.
    4. Size it to the game's houses: about two and a half to three house storeys tall. Not a giant.
    5. Keep the colours to the game's own stone and plaster look, not the picture's brighter render.
  - Placed from the Build menu as a free placeholder on a cliff top or pier end. The ground is fitted under it by code, as
    other buildings are. No light, no function.
*The "Z is done when" checks below the boatyards are for the lighthouse too.*

---

## P · Cala del Ceppo's piazza as a 3D model (Adam, 18 Dec)

The look test is done (16 Dec). This is the next stage: bring the piazza model into the real game and prove that roads, houses and
people work with it. **Cala only, level 1 look only.** Finished art comes after this, and then the other springs.

**What Adam decided (18 Dec)**
- Keep the test piazza's shape (a half circle with a straight sea wall) and its height (2.3 m above the sea, about 1 m higher than now).
- Roads join only at **fixed entrances**, and at least one is level, because carts can't use steps.
- The slipway, dock stairs and wall walkway get fixed places in the sea wall **later, not now**. Leave room for them.
- It goes into the real game **behind a switch that is off**, so he can judge it first.
- From 16 Dec: the enlarge, raise and lower buttons go for this piazza, and there are no pots on it (they floated).

**Where the test is.** Branch `test/cala-town`; never merge it. Read `tools/look_test/README.md` there and
`claude/cala-look-handoff-2026-12-16.md` first. Copy across by hand: `godot/kit/test/piazza_ceppo.glb` (built by `asset2.py`),
`godot/data/ceppo_outline.json`, and the ideas in `_as_asset`, `_draw_asset` and `_shape_piazzas` in `plot_field.gd`. The test's patches are
hard-coded: write them again properly, with the numbers in data. Take the version from `test/cala-town`, not `test/cala-look`:
the sea rocks at Cala are already in the game (K1), so do not bring a second set.

- [x] v1.267 **P1 · The model in the game** (switch off) (see PROGRESS: place/load/remove not scripted)
  - A well placed at Cala's spring gets this model, its outline and its height. Every other spring stays as now.
  - The ground is shaped to meet it, with no gaps, floating edges or sea showing through. The well and its five looks still stand on it.
  - Hide the enlarge, raise and lower buttons for this piazza, and say why on the well's card in a few words.
  - K1's rocks, SEA1 and SEA2 still look right against the new sea wall.
  - *Done when* it can be placed, saved, loaded and removed with the switch on; with the switch off the game is exactly as before; and there
    are before and after pictures from 170 m, 80 m and close up.
- [x] v1.289 **P2 · Fixed entrances** (20 Dec; mules and carts not walked by script: see `godot/README.md` v1.289)
  - Claude's picks, for Adam to check: three entrances. One level way in at the back for carts, and one on each side where the coast lanes
    arrive. Their places, widths and heights are in data. If the land makes a side one need steps, the steps are part of the piazza.
  - A road drawn to the piazza snaps to the nearest entrance. While a road is being drawn, the entrances show.
  - A road drawn at any other part of the edge is led to an entrance, or refused with the reason.
  - Houses never block an entrance.
  - *Done when* a test draws roads by real clicks to every entrance and to a closed part of the edge, and people, mules and carts all
    get on and off (carts by the level way only).
- [ ] **P3 · The town works round it** (not done in the 17 Dec run)
  - Houses line the edge as in the test (31 houses, no gaps). Doors and arches should face the piazza: the test showed none. See whether
    M1's report found the cause (`docs/reports/cala-graphics-report.pdf`); if not, find it and say so. Fix it here if it is small.
  - Stalls: two of nine were refused in the test for being too close to the well (shellfish, salted fish). Make room for all nine.
  - People, mules and carts walk on it at the right height. Reach, markets, carrying, the dock, piers and ramps near it still work.
  - **Town level:** the piazza is about 278 m² and can no longer be enlarged, but Parish asks for 350 m² and Borgo and Città for 700.
    Piazzettas already count towards the total (v1.189). Check that Cala can still reach 700 with piazzettas, and have the town card say
    that this is how. If there is no room for enough of them, do not change the rule: report it to Adam.
  - *Done when* the fresh-start game runs 30 sunrises at Cala with the switch on and does no worse than with it off; all of it is
    saved and loaded; and the cost in triangles and frame time is in the handoff (cloud numbers, and say so).
- [ ] **P4 · Room for the harbour later** (not done: needs the map to tell the sea side) (a note and a picture only; build nothing)
  - Mark on a picture of the sea wall where the slipway (two possible places), the dock stairs and the walkway would go. Check no
    entrance or house from P2 and P3 is in their way. Adam picks from it later.

**In the handoff ask Adam:** is the look good enough to switch on; are the three entrances in the right places; frames a second at Cala with the
switch on and off; and which spring to do next.

---

## Z, continued · The boatyards (after Part P)

The notes at the top of Part Z are for these too.

- [x] v1.268 **Z2 · Boatyard level 1 (placeholder)**
  - Look target: the level 1 scene (open shed, half-built gozzo with bare ribs on props, timber, winch): `z2-boatyard-level1-USE-THIS.jpg`.
    The shed is `z2-shed-alone-USE-THIS.jpg` and the props are `z2-z3-prop-sheet-USE-THIS.jpg`.
  - Pieces as separate models: the open stone shed with a tiled roof (the shed-alone picture), the half-built gozzo on props,
    and props from the prop sheet (timber stack, sawhorses, barrels, rope, winch, wood shavings).
  - The ramp and the launch rails are built by code down the real shore slope to the water. The models never bring their own
    ground, ramp or water.
  - If the bare ribs come out messy, use a finished gozzo hull on props instead (Claude's pick).
- [x] v1.268 **Z3 · Boatyard level 2 (placeholder)**
  - Look target: the level 2 scene with the open-fronted shed: `z3-boatyard-level2-USE-THIS.jpg`. Do not copy the picture's decked ship, its mast, or the dormer
    windows and balcony from the other version.
  - Pieces: a bigger stone workshop, a broader half-built tartana on props (open fishing boat, no deck house, no mast), and
    more of the same props.
  - Same rule: ramp and rails by code.

*Z is done when* each model has been placed in the real game, with PC-renderer pictures from the normal game camera, next to
houses; the handoff says honestly whether the detail looks too busy beside the existing houses (if it does, simplify the
material before going on); and a fresh start still passes. Old saves do not matter.


---

## RC · Paler, softer roof colour (Adam, 18 Dec: "do roofs as optional on/off, add to end of roadmap")
Last in line, after Z3.
- [x] v1.269 **RC1 · Paler roofs, with a switch** (off)
  - What Adam said (17 Dec): "their roofs are a little bit lighter, like a little less red or orange or something." Measured then (1 pm, two
    sunlit roofs, the darker-shade mock-up against his picture): the hue is the same (about 22 degrees); his are a little lighter (lightness
    53 to 57, ours 50 to 52) and less strongly coloured (saturation 38 to 44, ours 44 to 48). So: paler and softer, not a different colour.
  - Measure again first, now that S1's darker shade is in (same spot and hour, PC renderer), then set a second set of the five clay colours in
    `data/roofs.json` that matches his picture. Every palette follows (its five are worked out from its three, as now).
  - **Optional:** Test tools "Roof colour: as now / paler", a flag, and `on` in data. Off = the roofs exactly as now. Claude's pick for the default:
    off, until Adam has seen it.
  - Also the Blender models' clay (R3's colour match) and the spring hut follow the switch.
  - *Done when* before and after pictures (high and at street level, 1 pm) and the measured numbers against his picture are in the handoff.

---

## Noted, not to be done yet
- **Roof colour (Adam, 17 Dec):** now scheduled as RC1 at the end (18 Dec). "their roofs are a little bit lighter, like a little less red or orange or something. Note that,
  we'll come back to it." Measured on two sunlit roofs at 1 pm, the darker-shade mock-up against his picture: the hue is the same (about 22 degrees). His
  is a little lighter (lightness 53 to 57, ours 50 to 52) and less strongly coloured (saturation 38 to 44, ours 44 to 48).
  So the change would be paler and softer, not a different colour. **Do not change it until he says so.** S1 will shift how it looks,
  so compare again after S1.
- Darker chimneys with open tops, as in his picture. Perhaps as a small Blender piece.

## Not in this run
The harbour places in the piazza's sea wall (P4 only marks them), finished art for the piazza, and piazza models anywhere but Cala. The new sea anywhere but Cala, waves washing in round
the rocks, and new sparkles on the water. Stone on steps, house bases and
retaining walls: parked by Adam. From the T section: seasons, meat, new preserved foods, proper walking people in the game, stone, wood,
cloth and pottery carried live, and a longer or shorter day on screen (it stays 210 seconds).

## End
Stop when every box is ticked or marked. Write a handoff in `claude/` and update `claude/README.md`: what was done, what got worse, the switches,
every "Claude's pick", before and after pictures, and these things for Adam to check on his PC: the frames a second with the new roofs on and off,
whether the roofs flicker while the camera moves, the frames a second at Cala with the new sea on and off, and the same
with the bushes and the soft dark edges on and off. None of these can be checked in the cloud.

For the T section the handoff also gives: the T0 and T8 tables side by side; the three test towns' results; every "Claude's pick"; whether the
new time switch ended on or off and why; the exact `--speedtest` lines for his PC (with "run it in the game's own window, not F5"); and these
tick-box questions for Adam:
1. Does the walking speed look right?  [ ] yes  [ ] too slow  [ ] too fast
2. Did you notice "eating the spare" in time to fix a shortage?  [ ] yes  [ ] too late  [ ] didn't see it
3. Does the food variety rule feel fair for moving up a level?  [ ] yes  [ ] too hard  [ ] too easy
4. Is "early June / late June" right in the top bar?  [ ] yes  [ ] change: ____
5. Is the end of a week still a freeze on your PC?  [ ] no  [ ] short  [ ] still long: ____ seconds
