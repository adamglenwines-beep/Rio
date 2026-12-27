# Handoff to the new chat (27 Dec 2026)

**Start here.** The whole brief is `claude/plots-checks-and-cliffs-plan.md` (short now: the finished parts are in `plots-checks-and-cliffs-done.md`).
Live: **v1.464**. Adam's word on 27 Dec: "After these jobs finished, pause. I'll move to a new chat to save usage." The old chat has stopped and starts nothing more.

## What to do next, in this order
1. **Batch 5 of Part N:** N25 (stone base missing under a building on a slope), N26 (buildings sit at the midpoint of their slope), N14 and N15 (one tool that fills the gaps between houses).
2. **The rest of Part N:** N35 (boats come ashore like boats), N11 (boat ramp stone by stone), N1 (rod fishing), N41 (night sky), N12 (music), N5 (stairs you place yourself; Adam: "Please give your best of 4 attempts").
3. **KA9** (any placeable building can stand on a quay).
4. **K6** (Godot 4.8) in one version of its own, at a moment when nothing is half done. Read `docs/reports/godot-4.8.md` first. The tried code is commit `3e8493a1` (fetch Rio's side branch `claude/affectionate-johnson-630bz1` first; it was made on v1.441, so lay it on anew).

Read the plan again before each job: Adam adds to it from another chat. **One version, then his feedback:** "show me a version 1 before proceeding to version 2".

## What is out since the last handoff (`handoff-2026-12-26-plots-checks-cliffs-run.md`, up to v1.441)
- v1.442 to v1.459: Part K (rope man's legs, moving goods arrows, quay stone by stone, rooms behind windows, the ramp's lip, terraces built by the player, a map without terraces, doors on the ground). `godot/README.md` has a section for each.
- v1.460: eleven changes to screens and words. v1.461: five faults. v1.462: terraces go up stone by stone, cart roads see them, one stone at the lane. v1.463: boats at a real speed, goods to a town being built.
- v1.464: everything you walk on joins up, and softer earth beside steps (KA3, with KA8, N8 and N29).

## Said by Adam in this chat and not in the plan
- Before building anything new that needs his PC: ask first.
- On usage: a new chat is for saving usage; do not start one yourself.
- He asks in questions often. A question is only a question: answer it, build nothing.
- He was told, honestly, that nothing has been timed on his graphics card since v1.441.

## Open, seen while working (none is an open box unless the plan says so)
- **Boats:** route boats now sail 2.5 m/s where they did 4.8 (Adam had asked for faster boats: tell him, and ask whether it is right). A boat jumps from its mooring to where it sets sail (N35). Boats at berths 3 m apart touch. Only 4 units a day land on a beach.
- **Terraces:** no masons at a wall going up. After Esc, Ctrl+Z no longer takes back a wall that was begun. In a town with nobody, a wall begun short of stone waits for ever. A small flat patch where steps cut a terrace wall. The cliffs keep the old terrace shape.
- **Piazza on a hill:** a saw-toothed shadow on a new earth bank at about 11 in the morning; stakes stand away from its edge on steep sites.
- **Screens:** the "upgrade" words overlap where houses stand close. Saving over a full slot asks nothing. W A S D moves the view while a question is open. The Morning routes line is wider than the screen with four routes.
- **Hills:** thin dark level streaks (probably `sun_reach.gd`). Giannutri and Palmaria look plain from close by.
- **Pace:** a new town is slower in weeks 2 to 4 than before the bare map. Lime for 20 is much for a young town.
- `godot/tests/qa/breakwater.gd`: 4 of 62 checks fail (the cart on the breakwall), already so on v1.458. It is not part of the usual run.
- Nothing timed on a real graphics card. Never call cloud times his PC's.

## Checked before v1.464 went out
161 of 161 rule tests, 13 of 13 stories, redraw check 3953 houses with 0 faults, clean start 0 left over, scripted game passed, a late save played with 0 script errors. All in the cloud.

## Waiting for Adam (none stops the work)
- **Delete the branch `pictures/run`** on github.com/adamglenwines-beep/rio/branches: a saved game of his lies in its history by our mistake (26 Dec). Our own try at deleting it was refused. `pictures/run2` may go too (nothing of his is in it); the next picture run makes it again.
- Terrace wall height, 2.4 m or lower. How fast they go up. The look of the bare hills, and the pace of the first weeks.
- Whether 12 trade houses without a big door are fine. The trade painted on a house and the osteria's vine: **talk first, build nothing**.
- His photos of stairs, roads and lanes; his Slot 3 save (N9) and the save of his Gorgona town (N42); how the game runs on his PC.

## What was tried and did not work
- **The joins (KA3):** Adam allowed four tries. This is try 1, built in pieces, judged and mended. Before starting another, get his feedback. What another try would take up, from the judge: a road that comes down at a slant ends in two flights turned against each other; a hole of 1 to 2 m in the outer wall
  of the road round Spalmatoio's piazza; more tufts and flat stones beside steps; a short row of caps left between pier and lane; one house in the late save has a window where its wide door was. A low wall stays along shore roads. The redraw after a lane changes takes about a tenth longer.
- Begun and not finished: slits the size of a hand where one cut in the hill runs into another beside a house's foot (4 in one test town, none in the late save). The half-done change is `handover/2026-12-27-ka3/cut-face-slits-half-done.patch` in `Rio-reference`. Small; take it along with his feedback on KA3.
- Helpers of KA3 grew to about 365,000 tokens each, over the 250,000 of the rule: it is the dearest job since the net but one. Cut such a job in more pieces, a fresh helper for each.
- Merging a branch that was begun before a squashed publish: git sees every line as new. Use `n/join.sh` (it lays the branch on with the right starting point).
- Stories on GitHub's machines stick now and then at the checkout: after 8 minutes stop that run and play them here in two halves.
- A made-up lane in a test must have worn ground beside it, as a real lane has, or the hill plants test fails and looks like a fault of the game.

## Where things lie
- **Tools for publishing and checking:** `Rio-reference`, branch `claude/affectionate-johnson-630bz1`, folder `handover/2026-12-27-tools/`, with a `README.md` that says how to put them back. They are not in the public repo, because one of them holds a list of what must never leave the machine.
- **Adam's pictures and saves of 27 Dec:** `Rio-reference`, branch `main` (`briefs/adam-feedback-2026-12-27/`; the pictures of 26 December are in `briefs/adam-marked-up-2026-12-26/` on the other branch). **Private. His saves never go to GitHub's machines and never into the public repo.**
- **Pictures and scripts of KA3 in his own town:** `Rio-reference`, same branch, `handover/2026-12-27-ka3/`. Notes and pictures of his town go there and never on a branch of the public repo (some notes did until 27 Dec; they are off the branch, not out of its history).
- **Half-done work:** Rio, branch `claude/affectionate-johnson-630bz1` (each save of it is one commit; Godot 4.8 is commit `3e8493a1`).
- **Earlier tries, in pictures:** `docs/job-log/attempts.md`. Minutes and units of each job: `docs/job-log/new-jobs.md`.
- **Check word of the scripted game** on v1.464: `706ae6a272969863fc11c9440e597b95`, where the houses stand `d6e3b29416bbffc1269bf6e82671f160`.
