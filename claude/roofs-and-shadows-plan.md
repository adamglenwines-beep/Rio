# Roofs and shadows run: the plan and checklist (Adam, 17 Dec 2026)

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
  rocks only, not the new piazza model.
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
R1 the new roofs. R2 the near and far swap. R3 everything else with a tiled roof. S1 darker shadows. SEA1 the clear water at Cala, K1 the rocks in the sea, SEA2 the boulders on its sea floor. V1 one test villager, **always last**: anything Adam adds later goes in front of it. Then the checks at the end.
**Publish R1 switched off.** Switch it on when R2 is done.

---

- [ ] **R1 · The new 3D tiled roofs on houses** (switch off until R2)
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

- [ ] **R2 · Near and far roofs, then switch on**
  - Roof 2 near, roof 1 (flat, painted, same colours and tile numbers, `mode == 1`) far, by `visibility_range` with a margin, the way
    `island_trees.gd` swaps its leaves. Start at 70 m (Claude's pick) and choose the distance where the swap cannot be seen.
  - The chimney, gable walls and the boards under the eaves are in the same mesh in the mock-up. Split them off so they are not built or
    swapped twice. The far roof's shadow should match the near one's.
  - Godot only makes its own reduced versions when a model is imported, so it does nothing for these roofs. Do not turn it on for them:
    it stripped the leaves off the trees (`claude/engine-facts.md`).
  - *Done when* pictures just either side of the swap look the same, a slow flight past the town (a row of stills) shows no pop and no
    crawling or sparkling, and the triangles drawn are reported for v1.241, R1 and R2 at close, town and whole-island views.
  - Then switch both on.

- [ ] **R3 · Everything else with a tiled roof**
  - List what else shows clay tiles (church, dockhouse, stables, sheds, stores, placed buildings) and how each is made: some use
    `roof.gdshader`, some have a picture on a Blender model.
  - The ones drawn in code get the new roof. For Blender models only match the colour (Claude's pick); say in the handoff which
    ones then look out of place, with a picture.
  - **Slate roofs** (`roof_slate`, flat slates) keep their flat look. Check they still work and sit well beside the new roofs.
  - *Done when* a picture of a whole town shows no bright orange roof or ridge left by accident.

- [ ] **S1 · Darker shadows**
  - Adam: "I also want to make our shadows darker." Why they look weak now: soft extra light fills every shaded place, so shade never gets dark.
  - What worked on the test copy, at 1 pm: flat light times 0.65; the two fill lights (`fill`, `bounce`) times 0.5; shadow blur 1.4 to 0.9;
    `ssao_light_affect` 0 to 0.2; sun times 1.05. The darkest parts went from 34 to 26 (his picture 23; 0 is black).
    Sunny parts hardly changed. At 2 pm, flat light times 0.4 was too much: the piazza went gloomy.
  - **The real game's light is not the test copy's.** The test copy has no haze, grey flat light at 0.50 and a 350 m shadow reach; the real game has
    violet flat light at 0.62, haze and 110 m. Use the numbers above as the aim, not as settings to copy. Change only the old lighting
    (his default), by day, through `_apply_time` and `_lighting_base`. Night and lamps stay as they are.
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

- [ ] **SEA1 · Clear water and gentler shallows at Cala, in the real game**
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

- [ ] **K1 · The test town's rocks in the sea at Cala, in the real game** (after SEA1, before SEA2)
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

- [ ] **SEA2 · Boulders and weed on the sea floor at Cala, in the real game**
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

### Always the last chunk
**Anything Adam adds to this run goes in front of V1, not after it** (Adam, 17 Dec, evening). Before starting V1, read this file again and do every other
unticked box first.

- [ ] **V1 · One test villager, made in Blender** (files and pictures only, not in the game)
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

## Noted, not to be done yet
- **Roof colour (Adam, 17 Dec):** "their roofs are a little bit lighter, like a little less red or orange or something. Note that,
  we'll come back to it." Measured on two sunlit roofs at 1 pm, the darker-shade mock-up against his picture: the hue is the same (about 22 degrees). His
  is a little lighter (lightness 53 to 57, ours 50 to 52) and less strongly coloured (saturation 38 to 44, ours 44 to 48).
  So the change would be paler and softer, not a different colour. **Do not change it until he says so.** S1 will shift how it looks,
  so compare again after S1.
- Darker chimneys with open tops, as in his picture. Perhaps as a small Blender piece.

## Not in this run
The rest of the Cala look (ground, plants, piazza model): still on the test branches. The new sea anywhere but Cala, waves washing in round
the rocks, and new sparkles on the water. Stone changes: parked by Adam.

## End
Stop when every box is ticked or marked. Write a handoff in `claude/` and update `claude/README.md`: what was done, what got worse, the switches,
every "Claude's pick", before and after pictures, and three things for Adam to check on his PC: the frames a second with the new roofs on and off,
whether the roofs flicker while the camera moves, and the frames a second at Cala with the new sea on and off. None of these can be checked in the cloud.
