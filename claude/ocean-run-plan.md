# Borgo ocean run: the plan and checklist (agreed with Adam, 13 Dec 2026)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

The whole brief for the first ocean run in Claude Code. Every session reads it, does the next
unticked chunk, ticks it off here, and carries on. Live at the start: **v1.130 · Tidy-up** on
`main` and `godot-v1` (the depth run, `claude/depth-run-plan.md`, is finished).

The research behind this run is the "Borgo ocean deep dive" (12 Dec 2026), summarised below.
Adam rated the water and shoreline 3/10. The target is the Antz "Endless Ocean with Buoyancy"
demo and the approved paint-over: clear Mediterranean water, calm harbour, the **middle** wave
preset as default. Adam cannot watch it moving until Monday, so this run does only the steps
that hold up without his eyes. The moving shoreline waves and swash wait for a round he watches.

## How a session works
As `claude/depth-run-plan.md` "How a session works" (fetch, read `CLAUDE.md`, this file,
`claude/run-plan.md` for Setup / Checking / Publishing / REVIEW.md, `claude/engine-facts.md`,
`claude/waves-branch-2026-12-10.md`, the end of `PROGRESS.md`; mark `[in progress]`, build on
`run/<chunk id>`, check, merge, publish, `REVIEW.md` entry, tick `[x] v1.NN`, go straight on).
Never leave half a chunk on `godot-v1` or `main`. Adam is not watching: do not stop to ask; take
the most reasonable reading, note it in `PROGRESS.md`, carry on. Stop only before something that
cannot be undone. If a command is stopped or a message arrives mid-task, carry on unless it
plainly says stop. Only one session pushes at a time.

## Rules
- All the depth run's rules hold (three tries, no engine plugins, numbers in data, both
  renderers, v1.55 defaults, no force-push, Sheila palette, parked items stay parked).
- **Each step goes behind its own switch in Test tools** ("Sea: depth colour", "Sea: painted
  floor", "Sea: open-sea polish"), on by default only if it is clearly no worse in the fixed
  views; otherwise off, and say so. The old look must stay one click away.
- **Do not break the game rules that use the sea.** Boats steering round land (K2), building
  over shallow water by depth (X4), docks, the sea chart and boat buoyancy (`scripts/sea.gd`
  must do the same wave maths as the shader). Re-run every script test and the fresh-start game
  after each chunk.
- **The water stays solid** (so PC screen-space reflections keep working). Do not make it
  truly see-through.
- Use Emil J's MIT shader ideas where useful; keep `CREDITS.md` up to date.
- Before/after pictures of the harbour, a cove, the open sea and the far view, PC and browser
  renderers. Report frame time before and after each chunk in the browser build.

## Checklist
- [x] v1.131 **W1 · Depth-driven sea.** In `tools/island/make_island.py`, give the sea floor a steeper,
  varied drop: a few metres of turquoise shelf, then down to 15-30 m quickly, with rocky lumps
  and dark weed patches (Ligurian coasts drop steeply; the water is very clear). Bake a **depth
  map** next to the existing distance map (`ShoreMap`). Drive from depth instead of distance:
  water colour (turquoise over pale pebbles, rich deep blue beyond, not grey-green), reef shapes
  from the real sea floor, and the painted break line where wave height > 0.78 x depth. Rebuild
  all three islands. *Done when* the views show a steep drop to deep blue and X4 / K2 tests pass.
- [x] v1.132 **W2 · Sea floor painted inside the water.** The solid water shader works out the sea-floor
  colour itself from the island height grid and ground textures (pebble, sand, rock, weed) under
  each pixel, shifted slightly by ripples and depth, faded into the water colour by depth. Add
  **boat shadows on the sea floor** (hull outline shifted by sun direction x depth) and
  **caustics** (moving light nets, strongest at 0.5-3 m). *Done when* a harbour close-up shows
  the bottom, boat shadows and caustics, in both renderers.
- [x] v1.133 **W3 · Open-sea polish.** Wave sets (a slow envelope raising and lowering the long waves;
  `sea.gd` matches it), three clean ripple layers (broad swell, medium chop, fine glitter; never
  two copies of one texture at nearby scales, which caused the tartan), sun glitter (a
  micro-facet sparkle that catches the sun), and far sea fading into the horizon haze with the
  vertex waves dropped far out. *Done when* the open-sea and far views show sets, no tartan and
  a glitter path.

Later, not this run: shore waves travelling in from open sea, swash and wet sand, clump foam,
rock spray, light rippling on harbour walls, lingering foam and wakes, FFT.

## End of each session
Final message and `PROGRESS.md`: chunks finished with versions, what is in progress, what got
worse, frame times, download size, the live link
https://adamglenwines-beep.github.io/Rio/godot-web/ with the label to expect, and which
switches to flip to compare old and new water.
