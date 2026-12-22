# Piazza look run: the plan and checklist (Adam, 20 Dec 2026)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

**Added 20 Dec, 10:57 pm: chunk B1, a smaller tartana. It comes first.**

This file is the whole brief for the piazza look run. Every session reads it, does the next unticked chunk, ticks it
off here, and carries on until every box is ticked or marked. Do not ask Adam anything and do not wait for a yes.
Details marked "Claude's pick" are ones he has not checked; list them in the handoff.

Live when this was written: v1.289. Fetch first and build on the newest `godot-v1`.

## What Adam wants
The best look the **code-drawn** piazza can give. His verdict on 20 Dec: the Cala del Ceppo piazza model looks better but
works badly; the code piazza works well but looks bad. So the code piazza stays, with all its rules, and takes over what
made the model look good.

- **Look at this first:** `docs/mockups/piazza-look/adam-notes-2026-12-20.jpg`. Top: Porto Vecchio's code piazza with his
  three complaints. Bottom: the Cala model, whose sea wall he likes.
- His complaints, in his words: "Piazza stone too flat and not detailed enough". "This stone too flat and too perfectly
  square" (the retaining wall and its cream cap). "Steps don't look as good and don't flow like real steps (eg bits
  sticking through them)". On the Cala wall: "These stones look better".
- He named three things as the most important: **paving, walls, edges.**
- **Nothing about how the piazza works may change**: its outline, height, entrances, enlarge, raise and lower, stalls,
  reach, houses round it, lanes joining it. This run changes only what is drawn.

## What Adam decided (20 Dec)
1. **Walls are built from real separate stones**, as the Cala model's sea wall is, not a stone picture on a flat box.
2. Wall stone style: he was unsure between "rough dry-stone" and "in between". **Build both from the same code**, with one
   number for roughness, and show the same wall both ways. The default is "in between" (Claude's pick): rough rows, stone
   sizes vary, but it still reads as built by a town. Fully rough dry-stone is a farmer's terrace wall.
3. Paving: he was unsure between small cobbles everywhere and big slabs on the piazza with cobbles on steps and lanes.
   **Make both** and show the same piazza floor both ways. The default is slabs on the piazza, cobbles on the steps
   (Claude's pick): a small pattern over a wide floor is what reads as tiles now.

Reference photos he was shown (not in the repo; described so no one has to guess):
- Paving: large uneven flat stones, hand-sized to half a metre, rounded edges, set in sandy mortar, leaves and grit in
  the joints. And a Ligurian village square of worn grey slabs of mixed sizes with grass growing in every joint.
- Steps and walls: a long flight where **each step has a row of big block stones along its front edge and small cobbles
  behind**, grass in the joints; beside it a dry-stone wall of pale stones of many sizes, and a low parapet with a rough,
  lichen-covered top.

## Rules for the run
- As in `claude/live-goods-plan.md`, "Rules for the run" and "Running unattended". Setup, checking and publishing are in
  `claude/run-plan.md`. Read `CLAUDE.md`, `godot/README.md`, `claude/engine-facts.md` and the newest handoff.
- **Read this file again after every chunk.** Adam may add to it.
- Adam is watching usage. Small checks for small chunks: pictures, the rule tests the chunk touches, one build per
  published chunk. The full sweep comes once, in PL6.
- Every number goes in data (a new `godot/data/piazza_look.json`, with an "about" line in plain words).
- Pictures are real pictures from the game, PC renderer, never renders made outside it. For every chunk take the same
  four views, before and after: Adam's own view (close and low, across the paving to the wall and steps, as in the top
  of his picture), 30 m, 80 m and 170 m. Keep them in `docs/progress/piazza-look/`.
- **Speed is part of the job.** Adam's PC has been slow in big towns. Measure frame time before PL1 and after every chunk
  on a copy of his late save (`--playtimes`, as in `CLAUDE.md`) and in the widest view. If a chunk costs more than about
  5% of frame time in a wide view, make it cheaper before going on (see `engine-facts.md` on many copies of one piece:
  one batch per wall, `lod_bias`, a visibility range). Past a distance the old flat wall may stand in for the stones.
- A wall, a flight of steps or a floor must look **the same after a redraw, a save and a load**: every random choice is
  seeded from the piazza's own id and the place along the wall, never from the clock.
- Old saves do not matter.

## Going back
- One switch, "Piazza stonework: new / old", in Test tools, `"on"` in `piazza_look.json`, flag `--oldpiazza`. Off = the
  piazza exactly as v1.289. It goes **on** at PL1 and stays on, so Adam sees each chunk.
- Tag the last commit before PL1 `before-piazza-look` and push the tag.

## What is there to build on (read from the code at v1.289; check it, do not trust it)
- `godot/scripts/plot_field.gd`: `_draw_pad` draws the levelled piazza's stonework (kerb ring, retaining wall, apron, the
  flight of steps) as flat quads with the `rubble` picture. `_paving_mat` makes the floor's material. `_draw_steps` draws
  the steps on lanes. `piazza_shape.gd` and `levelling.gd` hold the outline and heights.
- The floor already has bumps: `ground.gdshader` with a colour, normal and height picture for each town level
  (`towns.json` `levels`: `c`, `n`, `h`, `tile_m` 3.0 to 3.2 m, `depth` 0.02 to 0.05). So the floor's fault is not
  missing bumps. Find out in PL3 what it really is: the pictures themselves, their size on the ground, the repeat, the
  depth being too small to see, or all of these.
- `terrace_walls.gd` already lays thousands of wall pieces as copies of a few shapes (`engine-facts.md`, v1.48 and
  v1.49). Read it before writing the stone wall.
- `data/dressing.json` `steps` puts a small pot on every second tread. This is the likely cause of the "bits sticking
  through" the steps. Confirm it before changing it.
- `data/stone.json`: each town's stone has a colour by where it was quarried, and W2 (v1.254) mixes wall stones.
- The Cala model (`_draw_piazza_model`, `data/piazza_models.json`, Part P of `claude/roofs-and-shadows-plan.md`) stays
  behind its switch, off. **P3 and P4 are parked** (Claude's reading of Adam's verdict; he has not said so in those
  words). Do not work on them in this run. Its sea wall is a useful picture of the target, nothing more.
- Test flags from earlier runs: `--services=kind:x:z:pad` makes a levelled piazza; `--placeat=kind:x:z` places through
  the game's rules.

## Chunks

- [x] **B1 · A smaller tartana** *(done, v1.291: 0.72 of the model, 13.1 m; the berth depth it needs went from 2 m to 1.44 m with it; the boatyard's half-built hull, already 9 m, was left alone)* (Adam, 20 Dec, 10:57 pm; added after the rest. Do it first: it is quick and stands alone.)
  - Adam: the second ship looks too much like the third. In `data/kit_boats.json` the gozzo is 7.06 m long, the tartana
    18.2 m and the leudo 19.19 m. He wants the tartana **halfway between the gozzo and the leudo: about 13.1 m**.
  - His choice of method: **shrink the whole model** evenly (about 0.72 of its size now). Do not rebuild it in Blender.
  - One number in data, used everywhere a tartana is drawn: afloat, sailing, beached, at a berth, on a ramp, on a voyage,
    and the half-built tartana at the level 2 boatyard. Work the number out from the three lengths, so it stays halfway
    if a model changes.
  - Anything that reads the tartana's size (berth length, room at a pier, the water depth it needs, where it sits on the
    waterline, where its crew and cargo show) must read the new size.
  - What it carries and who may own one stay as they are. Ask Adam in the handoff whether a smaller tartana should carry less.
  - Not part of the piazza switch. Publish it as its own version.
  - *Done when* one picture shows a gozzo, the tartana and a leudo side by side at a pier, before and after, and a
    tartana is shown at a berth, beached and at the boatyard.
- [x] **PL1 · Walls of real stones.** *(done, v1.292. The tag could not be pushed from the cloud: the commit before PL1 is `5dcf193`. Frame time was measured old against new on the cloud's software renderer only, not on Adam's late save, which is not in the repository. Enlarge is checked in PL5: the test town refused it.)*
  - A new script (for example `stone_wall.gd`) that builds a wall along any line, between a bottom line that follows the
    ground and a top height, out of separate stones laid in rows. It takes a few stone shapes (Claude's pick: eight to
    twelve, made by code or by a tool in `tools/`, rounded corners, 30 to 80 triangles each) and lays copies of them.
  - Each stone differs a little in length, height, depth, tilt and colour. One number, `roughness`, runs from neat rows
    (0) to dry-stone (1). Styles in data: `in_between` (default) and `dry_stone`.
  - Rows are level, stones break joint with the row below, corners get bigger stones, and the wall **leans back a
    little** as real retaining walls do. Behind the stones is a plain dark backing, so no gap ever shows daylight.
  - The top is a row of rough flat cap stones that overhang a little. This replaces the sharp cream block.
  - Stones take the town's own stone colour (`stone.json`), with the stone-to-stone variation on top.
  - Use it for the piazza's retaining wall and its kerb in `_draw_pad`. The outline and heights the rules use do not move.
  - *Done when* the four views show Porto Vecchio's wall (or a test piazza like it) old, `in_between` and `dry_stone`
    side by side; frame time is measured; and enlarge, raise and lower each redraw the wall correctly.
- [x] **PL2 · Steps that look built.** *(done, v1.293. The bits sticking through were the pots, wider than a tread: now shrunk to fit. Treads get their cobbles in PL3.)*
  - The piazza's flight in `_draw_pad`: each step has a row of block stones along its front edge (PL1's stones), and a
    tread behind it. Treads are a little uneven in depth and not perfectly level. The sides of the flight are the same
    stone wall, and the flight meets the retaining wall with no gap and no sharp flat edge.
  - Nothing pokes through a step. Find the cause of the "bits sticking through" in Adam's picture and fix it; if it is
    the pots, each pot stands wholly on one tread, at that tread's height, or is left out.
  - People must still walk up and down it at the right height.
  - Lane steps (`_draw_steps`) are **not** in this chunk. Say in the handoff what it would take to give them the same look.
  - *Done when* the four views show the flight before and after, with a villager on it.
- [x] **PL3 · Paving.** *(done, v1.294. Why it read flat: the shader pulled the picture toward one even colour, the height trick and bumps faded by 45 m, one 3 m picture repeated, and no stone differed from the next. One stone set for all levels, earth set by level.)*
  - First find out, and write down in a few lines, why the floor reads as flat when it already has bump pictures.
  - Two new floors, each with colour, bump and height pictures: **slabs** (large uneven flat stones, 0.3 to 0.8 m, sandy
    joints) and **cobbles** (small rounded stones, for step treads and as the other choice for the floor). Sources: free
    photo-scanned sets with a licence that allows it (CC0, as the pebbles from Poly Haven; add them to
    `data/credits.json`), or pictures made by a tool. Import them lossy, as `engine-facts.md` says, and watch the size
    of `index.pck`.
  - Hide the repeat: no pattern should be findable at 30 m or 80 m. Stones differ in colour from one to the next.
  - `piazza_look.json` `floor`: `"slabs"` (default) or `"cobbles"`, with a Test tools button to flip it. Step treads use
    cobbles either way.
  - Town levels keep meaning something: the level 1 floor is the roughest (earth showing between stones), higher levels
    tidier. Claude's pick: one stone set, with the share of earth and the neatness set by level. Say what you did.
  - *Done when* the four views show the same piazza old, in slabs and in cobbles.
- [x] **PL4 · Edges and wear.** *(done, v1.295. Corners have no rule of their own; weeds are colour in the joints, not plants. Amounts in `piazza_look.json` `wear`.)*
  - Dirt: the floor darkens within about a metre of walls, house fronts and the kerb, and in corners.
  - A paler, smoother worn track from each entrance to the well.
  - Grass and small weeds in the joints near the edges, thinning toward the middle. None on the worn tracks.
  - The drawn edge of the floor wobbles by a few centimetres and the outermost stones overlap the ground, with a strip of
    dirt, grass and a few loose stones where floor meets ground. **Only the drawing moves**: the edge the rules use for
    houses, lanes and stalls stays where it is, and no house wall shows a gap.
  - A few loose stones at the foot of the retaining wall.
  - All of it by rule and seeded, the same on every piazza and piazzetta, with amounts in data.
  - *Done when* the four views show before and after, and houses round the piazza still meet the floor cleanly.
- [x] **PL5 · Everywhere else the same stone shows up (short).** *(done, v1.296. The floor now takes a share of the island's stone. The list and pictures: `godot/README.md` v1.296, `docs/progress/piazza-look/pl5/`. No boat ramp stood in the test towns.)*
  - Check piazzettas, a piazza that is not levelled, a piazza after enlarging, and a second town on another island with a
    different stone colour. Fix what looks wrong. List any other stonework that now looks out of place beside the new
    walls (house bases, lane retaining walls, boat ramps, terrace walls) with a picture of each. Do not change them.
- [x] **PL6 · Checks and handoff.** *(done, v1.297. Handoff: `claude/handoff-2026-12-20-piazza-look-run.md`. A real frame time on Adam's PC is still owed: the cloud has no graphics card.)*
  - The full rule tests. The late save in real frames, with the switch on and off, taking turns. Frame time in the widest
    view, on and off. The size of `index.pck`.
  - A handoff, `claude/handoff-<date>-piazza-look-run.md`: what was done, what got worse, Claude's picks, and the questions
    below as tick boxes with a picture beside each.

## Questions for Adam in the handoff
- Should the smaller tartana carry less?
- Wall style: in between, or dry-stone?
- Floor: slabs, or cobbles?
- Is the wall's lean and the cap right?
- Should lane steps, lane retaining walls and house bases get the same stones next?
- Is the Cala piazza model now dropped for good, or kept for later?

## Honest limits (Claude, 20 Dec)
- Expect about 80% of the reference photos' look from the normal game camera. Zoomed right in, as in Adam's top picture,
  is the hardest view and will fall short of that.
- Steps are the least certain part. Plan on a second try after Adam has seen them.
- Rule-placed dirt, weeds and stones look good everywhere but never as composed as a hand-made model.
