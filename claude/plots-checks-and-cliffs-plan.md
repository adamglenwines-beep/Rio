# Plots, checks and cliffs run: the plan and checklist (Adam, 23 Dec 2026)

This file is the whole brief for the run. Do the next unticked chunk, tick it off here with its version, and carry on until every
box is ticked or marked. **A box with a dash, `[-]`, is parked: pass over it.** It gathers every review of 22 and 23 December and Adam's answers to them.
Live when this was written: **v1.339** (`10d8d9c`; the reports after it changed no game code). Fetch first and build on the newest
`godot-v1`.

**Adam is back and looks in often (25 Dec, 6:19 pm).** Show him first tries (see "Show Adam the first try" under the rules), but never stop and wait for him:
go on with something else. He still wants as much of this done as possible.

**There is no time limit (Adam, 25 Dec, 12:25 am: "Remove any request for code to stop").** The old limit, 5 pm on 25 December, is gone.
Go straight on from one chunk to the next, through Parts V and X, until every box in this file is ticked or marked.

**PC only.** No browser version, no web export, no live link (`CLAUDE.md`, "Workflow").

## Read first
1. `CLAUDE.md`, `godot/README.md`, `claude/engine-facts.md`, `claude/handoff-2026-12-23-stone-and-quay-run.md`.
2. `docs/progress/drawn-plots-review/report.md`: the drawn plots review. Its last section says where each fault is in the code.
3. `docs/progress/layout-review/report.md`: the layout review, with a picture of each change.
4. The code review of 23 Dec. It is not in the repo, so what matters from it is written into the chunks below.

**The two reports say trial code for their fixes was made in a private copy, and ten test "stories" with it. None of it is on GitHub
under a name that says so.** If this is the session that wrote them, use that code. If not, write it again from the reports.

## The pictures

| Where | What to take from it |
|---|---|
| `docs/mockups/plots/1-crossing-adam-purple-lines-MAIN.jpg` (this repo) | **Adam's target for how rows of houses fit together.** Left: the game now. Middle: the layout review's change. Right: the same with his purple lines on it. His words: "Little less chaotic / leans on shared walls a little more" |
| `cliffs/1-MAIN-grey-slanted-rock-under-stacked-houses.jpg` (private repo `Rio-reference`) | **The cliff target.** Adam chose it |
| `cliffs/2` to `cliffs/5` (same place) | Only what `cliffs/README.md` says to take from each |

The cliff photos belong to other people. **Never copy them, or any sheet that shows them, into this public repo.** Comparison sheets
that contain them go in `Rio-reference/progress/cliffs-2026-12/`. If `Rio-reference` is not attached to this session, work from the
words in chunk D1.

## What Adam decided (23 Dec)

**Drawn plots**
- Ctrl+Z keeps homes that have families in them, takes back the rest, and says so. *(His answer.)*
- A point catches a lane from 2.5 m, at any zoom. A shape where no house fits stays until he bins it. *(Not answered. Claude took
  the report's picks and told him so. List both in the handoff.)*

**Layout**
- Triangle beside a square plot, sliver at the end of a row, lanes that converge, scrap at the end of a back-to-back row: all "good".
- Sharp junctions and crossings: as his purple lines (B2 and B4).
- **Small loop: he strongly disagrees with the square block of four.** His reasons: far too uniform, does not follow the shape of the
  road, far too much wasted space. He leans 80% to today's ring, because it fits as many houses on as possible, though its shapes are
  "a little too uniform". **Do not build the block.**
- Stay exactly as they are: the inside of bends, large loops, houses round a piazza.
- **An approved or built house never moves, turns or changes shape.**

**Code review:** "Agree with all this", including its order.

**After the stone and quay run**
- Keep: the new people, the honey stone on the poorest houses, the new mooring, the narrow boat ramp, the quay's price.
- Terraces: bolder walls on the same ground. **Do not touch the vines**; they come later.
- Quay: curved edges next.
- Cliffs: they should look less like clumps of boulders. Photo 1 is the target.

## Rules for the run
- **Read this file again after every chunk** (fetch `godot-v1` first). Adam may add to it. Merge his changes in.
- Each finished chunk is its own published version: bump `VERSION`, commit on `godot-v1`, push, then push `godot-v1:main`. Where a chunk
  below says "tools only", push it without a new version. Never force-push. Nothing half done on `godot-v1` or `main`.
- Before the first change, write the starting commit in `PROGRESS.md` as the **rollback point**.
- **Three real tries a chunk, never more, whatever the chunk says** (Adam, 26 Dec). Then keep or publish the part that works, show him, mark the line `[part: why]` or `[skipped: why]`,
  and go on with other work. Another try only when he asks for one after seeing it. Go on to the next
  chunk that does not need it.
- **Show Adam the first try** (Adam, 25 Dec, 6:19 pm: "Yes"). For every chunk he judges by eye (looks, boats, people, sea: H2, P2, T1 to T4, V4, V5, V10 to V14, X1 to X4), as soon
  as the first try works and **before** a second round of mending: put one sheet of pictures (old beside new, his usual height and close; a row of moments or a short clip for a
  movement) in the run's own chat, with two plain sentences on what is not right yet and one question: good as it is, or what should change? Then go on with other work.
  - **His answer counts above a judge's.** If he says it is good, mend only what is broken and publish. If he has not answered when the chunk's turn comes round again, go on with
    the judges as before. Never hold a finished version back for his answer.
  - A chunk that is past its first round already: show him where it stands now. Rules, speed and tools do not need this.
- **The model follows the kind of work** (same message). Helpers that run tests and checks, take pictures, measure and time, lay out sheets, or write README texts and notes run on
  Sonnet 5.6 (`model: 'sonnet'`; see that it really is 5.6). Building, mending, judging, and anything that joins branches stays on Opus 5.6. **Small jobs of words and numbers go to Sonnet too** (Adam, 27 Dec, ticked: "Small jobs on Sonnet"): a text, a price, a limit, a box in a menu, an entry taken out, where a test or one
  look shows that it is right. Opus reads the change once before it is published. Not for looks, movement or rules that reach into other rules. Jobs in hand stay as they are. If a Sonnet helper's result looks
  wrong, have it done again on Opus. Leave helpers that are running now as they are.
- **Model painting goes to GitHub's machines too** (same message): the Blender bakes that run for minutes on this machine's four cores. Try it with the next one that comes up, the way
  C3 sends the game, with Blender kept between runs. The repo and its runs are public, so no photos and nothing from `Rio-reference` go along. If it does not work within about an
  hour, leave it and say why in `claude/engine-facts.md`.
- **Carry on by yourself after a usage limit resets: a trial** (Adam, 25 Dec, 8:37 pm: "Yeah, give it a try and we'll see if it works"). On 25 Dec the five-hour limit stopped this run at 4:47 am and it
  went on only at about 9:43 am, probably hours after the reset. Set this up now, beside the chunks in hand:
  - Book a message to **this same chat** with the session's own scheduling tool (`send_later`, if it is there), saying: "Carry on with claude/plots-checks-and-cliffs-plan.md from where you stopped."
    If you can see when the five-hour limit resets, book it for about 5 minutes after that. If you cannot, say so and do not guess one time: keep three booked, about 2, 4 and 6 hours ahead, because one
    that comes while the limit is still on may be lost. After each chunk, cancel the old ones and book them afresh, so that they never pile up.
  - **Try it once first:** book one for a few minutes ahead and see that it arrives. Tell Adam in the run's chat in one or two plain sentences whether it did. That shows only that messages arrive; whether one
    starts the run again after a real limit is known after the next one. Then write in `PROGRESS.md` when the run stopped, when it went on, and what started it, and tell him.
  - If a message comes while work is going on, change nothing and go on. When every box is ticked or marked, cancel what is still booked.
  - It is for the five-hour limit only. At the weekly limit, wait. Never buy or switch on extra usage. If there is no such tool, or it does not work, tell Adam and drop this.
- **Do not leave a job waiting that could safely be worked on now** (Adam, 26 Dec, 2:33 am: "if it can work on something else simultaneously safely, please do that. [...] it would have been even
  better if I didn't have to flag it"). Each time a helper ends, and each time you read this file again, go through **every** open box and start those that can run beside the ones in hand. Safe
  means all four:
  1. It needs no job that is still open (see under its title and in "The order").
  2. It changes no part of the game that a job in hand is changing. Go by files and functions, not by titles. A shared working copy is no reason to wait: give it one of its own. Other lines of
     one long file (`main.gd`) are no reason either: they are joined at the end.
  3. The machine has room. Long runs and pictures go to GitHub's machines. When helpers begin to stand in line for memory or cores here, start no more until they do not.
  4. Finished versions are still joined, checked and published one at a time, with nothing half done on `godot-v1` or `main`.
  "The order" decides only between jobs that would get in each other's way. In the line "Where it is" in `PROGRESS.md`, give every waiting job its reason in a few words, so that Adam sees it without
  asking.
- **Four rules that save usage** (Adam, 26 Dec, 1:47 am: "I will go with whatever you recommend"). They hold for every helper, those at work now too, and belong in every brief. The numbers are
  from `docs/reports/audit-2026-12-25/` and Claude's recount of its steps at the list prices:
  1. **Never wait longer than 4½ minutes in one go.** Cut a longer wait into pieces with one short look between them (done or not, one line). After 5 minutes a helper's whole conversation is
     read again at full price: that was more than half of what the net (H2) and V3 cost. Do **not** switch on the one-hour store for helpers as well (`subagentPromptCacheTtl`): both together
     cost more than the short waits alone.
  2. **Three tries at most** (above). P2, T3, V12b and V14 allowed four or five until now. The net's tries 3 to 5 were a third of its cost, for one point out of ten in how natural it looks.
  3. **A fresh helper takes over at about 250,000 tokens.** At the next natural break the old one writes down what is done, what is left, what was tried and did not work, and where everything
     lies, commits, and stops. The new one goes on from those notes.
  4. **Count again before this session closes:** `tools/run/job_audit.py` over the last few large chunks, the result beside the first audit. The records are only on this machine. The script now
     counts cheap re-reading at a twentieth of new reading, as the price list has it for Opus 5.6; the first audit used a tenth.
- **Keep the job log** (Adam, 27 Dec: "I do want to add new jobs to the log", with the model and effort, a still picture and the versions 1, 2, 3 where there are any; "I don't want to add huge usage, however").
  When a job from v1.459 on is finished, add one row to `docs/job-log/new-jobs.md` in the same push as the job. The columns are named there.
  - **Spend next to nothing on it.** One or two short lines a job. Use a picture that the job already has: link it, or put a copy 240 dots wide in `docs/job-log/pic/`. A still, never a film. Take no picture just for the log.
    **Versions 1, 2, 3 means the tries at one job** (Adam, 27 Dec: "when code or chat has been given an instruction to make an asset or make something, and it's given up to 3 or 1 or 5 rounds of attempt"), not the game's versions.
    For a job of looks with more than one try: before a try is changed, keep one still of it, the same view each time. At the end put them on one sheet, oldest left (`docs/job-log/tries/`, about 600 dots a try), and add one row to `docs/job-log/attempts.md`: what each try was like in a few words, and which was kept. KA3 (best of four) is the first.
  - Fill in working and waiting time and units with `tools/run/job_audit.py`, for several finished jobs at once, and always **before this session closes**: the records are only on this machine.
    What was not measured is "not recorded". Never guess.
  - Write the effort the helpers really ran at. The log never holds up a version, needs no judge and gets no version of its own.
- **Never wait on one command.** Give every game run a time limit. If it prints nothing for 5 minutes, stop it and find out why.
- Push work in progress to a side branch at least every hour, and say in `PROGRESS.md` where you are. If the session is cut off, the
  next one finds it and carries on from there.
- If a published version turns out to be broken, mend it or put the last good one back as a new version before going on.
- Where this plan is silent, take the most sensible reading, note it as a "Claude's pick", and go on.
- **Match the checks to the chunk.** Every chunk: the rule tests it touches. Plot chunks: the stories so far as well. The full sweep is
  after Part B, after Part D, during Part F, and in Z1.
- **Test the way Adam plays:** `--plotdraw --askplots`. Scripted runs turn both off unless told.
- Every number goes in data under `godot/data/`, with an "about" line in plain words. Every random choice is seeded from the place.
- Do not add a Test tools switch for a fault that is mended. The game already has over 100 old switches. Only the ones named below.
- Pictures: real ones from the game in the PC renderer, before and after, from the same place. Keep them in
  `docs/progress/plots-checks-cliffs/`.
- **Speed.** Adam's PC is a GTX 1050 Ti with an i7-3770. Time old and new taking turns. If a chunk costs over about 5% of a frame, or
  lengthens a whole-town redraw or ticking a shape by over about 5%, make it cheaper before going on. Never report cloud times as his.
- Old saves do not matter. Saving and loading within the same version must work.

---

## Part A: faults

- [x] v1.340 **A1 · Ctrl+Z keeps homes with families in them** (drawn plots fault 1; the worst fault found)
  - Ctrl+Z and the Undo button in the Plots tool put back the whole list of approved houses as it was, whatever has happened since. In
    tests that took away 6 homes with their families, and 5 cottages round a cistern that he never drew.
  - A home with a family always stays, cottages included. Houses nobody lives in go back to planned, as now.
  - A house comes back, by undo or redo, only where its ground is still free: not on a lane, building, piazza or other house.
  - Say what happened, for example: "Undone. 6 homes have families, so they stay."
  - `plot_draw.gd` `_put`, `plot_field.gd` `_zd_after_undo`.
  - *Done when* stories 3, 4, 5 and 10 of the report are in the game and pass.

- [x] v1.341 **A2 · A house always takes its new trade colour**
  - The label that decides whether a house is drawn again uses only the **first letter** of its trade, so woodcutter to winemaker looks
    like no change. `plot_field.gd`, the two places with `use.left(1)` (about lines 12951 and 12962). Use the whole trade name.
  - Look at the other cut-short parts of that label too (`wealth`, `look_stone`, `house_roof`). Mend any where two values share letters.
  - *Done when* a test changes houses between every pair of trades that share a first letter, and all of them change colour.

- [x] v1.342 **A3 · New game starts clean**
  - Two known leftovers: ground cleared with the older Change plots tool still refuses plots (`PlotEdit.reset()` is only called by a
    test), and the old town's garden walls stay on the empty ground (`_draw_backyards` stops early when there are no yards).
  - Make **one list** of everything New game must clear, used by `new_game()`, so that a new feature has one place to add itself.
  - *Done when* a test plays a town that uses every tool, starts a new game, and finds it the same as a first new game.

- [x] (tools only) **A4 · The test runner notices crashes** (tools only)
  - `tools/run/tests.sh` looks for the word "failed". A test that crashes, prints nothing or runs out of time counts as fine. Make each
    of those a fail, and print which it was.
  - Then mend the three known ones if it is simple: `piers_test` and `sea_lanes_test` pass and then crash while closing; `sea_sets_test`
    fails 2 of 4. If one is not simple, list it by name as known, so that the runner still shows it and still fails on any new one.

- [x] (tools only) **A5 · The picture check looks at houses** (tools only)
  - `--redrawcheck` compares lanes, yards, buildings, plants and ground, but not the houses. Add them: outline, height, trade colour,
    wealth, stone, roof and pieces.
  - It is very slow on a whole game. Make it quick enough to run on a late save before each release, or check a fair sample and say so.
  - *Done when* it finds the A2 fault with A2 taken out, and passes with it in. Add "run it on a late save before each release" to
    `CLAUDE.md`, in one line.

- [x] v1.343 **A6 · The way a lane is drawn no longer changes how many houses fit** (drawn plots fault 2)
  - The same lane gave 11 houses drawn one way and 5 the other. The report has the cause and the trial that worked: give the shape's edge
    and a hole's rim the same slack, and cut first the lane pieces that are joined to the edge.
  - *Done when* stories 1 and 2 pass and the 216-layout test gives numbers close to the report's.

- [x] v1.344 **A7 · Added pieces and paving stay** (drawn plots fault 3, and "fix this first" in the layout review)
  - `play.gd` (about line 171) empties `annexes` when a plot is approved, and `plot_draw.gd` (about line 85) drops the shape and its
    paving. They vanish at the next redraw. Keep both, save both with the town, and include the paving in the undo step. Binning a
    shape takes its paving with it.
  - *Done when* story 9 passes, before and after a save and a load.

- [x] v1.345 **A8 · Three smaller plot faults** (drawn plots faults 4, 5 and 6; one version)
  - Two houses on one spot. A shape where no house fits cannot be binned, and leaves paving behind. Plus and minus stop working on a
    strong bend.
  - Work out what plus and minus would do only when he points at them, so that a loop costs nothing at the tick.
  - *Done when* stories 6, 7 and 8 pass.

- [x] v1.346 **A9 · Small things in the Plots tool** (one version)
  - Points catch a lane from 2.5 m at any zoom (`plot_draw.json` `snap_min_m`). X still turns catching off.
  - A round button must never take a click meant for the next point: while a shape is being drawn, keep the buttons clear of the pointer
    and of the shape, or let a click there fall through to the ground.
  - Plus takes an added piece away for good. Minus should bring it back.
  - The message after plus counts only the part of the shape he picked. Say which part, or count the whole shape.
- [x] v1.375, v1.376 **A10 · Starting to draw a breakwall stops the game with an error** (Adam, 24 Dec, 11:46 pm, with a picture of the
  debugger; he approved the fix 25 Dec, 12:05 am). Small: do it at once, at the next commit of whatever is in hand.
  - What he saw: "Out of bounds get index '0' (on base: 'Array')" at `var foot: Vector2 = pts[0]`, `_walked` in
    `scripts/breakwall_way.gd`, with `long` = 0.0 and `pts` empty.
  - Cause (Claude, read in the code): while the wall is no longer than `land.stop` (1.2 m), as right after the first click, too few
    walking points are made (none, or one at just 1.2 m); `pts[0]`, or `pts[1]` just below, then fails. Came in with G5.
  - *Done when* starting a breakwall and holding the mouse still shows no error, wherever it starts; a rule test lays the preview
    at no length, 1.2 m and 1.3 m; and a late save in real frames prints no errors from the harbour code. His debugger also said
    Errors (329): put any errors a late save prints in the handoff.

## Part B: how houses fit together
One switch for the whole part, on by default: Test tools "Tidier rows", `--oldrows`. In the data, one on/off line for each chunk, so that
one can be turned off alone. It works in drawn shapes **and** in Suggest plots.

- [x] v1.347 **B1 · Row ends** (layout answers 2, 3 and 6)
  - The last house of a row takes in the triangle or scrap beside it. Where that would make it too wide, the last two houses share the
    ground, and both have four sides. Pictures 2, 3 and 6 of the layout review. Small gaps in the middle of a straight row close too.

- [x] v1.349 **B2 · Corner houses** (layout answer 1)
  - At a sharp junction the corner house grows to meet the rows on both sides. **Where two lanes cross, make one there too.** 60 m² at
    most. Adam left the 56 m² corner house in his picture as it was.

- [x] v1.350 **B3 · Lanes that converge** (layout answer 5)
  - One last house about as wide as its neighbours, then paving to the point. Needs A7.

- [x] v1.351 **B4 · Rows share one straight back** (Adam's purple lines; new, not in the layout review)
  - Look at his picture closely, then at `docs/progress/layout-review/1b-crossing.jpg`, which is the same ground.
  - **What his lines say:**
    1. Along a straight stretch of lane, the backs of the houses stand on **one straight line**. Today each stops at its own depth, which
       makes a jagged edge.
    2. Where the rows of two lanes come near each other, they run back until their back lines **meet**, and the houses share walls there.
    3. The leftover in the middle (the green +11) is taken in by the house that can reach it (the 23 m² one). What no house can take in
       stays as open ground. **This replaces the layout review's own pick of building it as a small block.**
    4. At the bottom, the 44 m² house is trimmed a little to the shared line, the 30 m² one grows back to it, and it shares a slanted
       wall with the house below.
  - He asked for "a *little* less chaotic", not for a grid. Keep different widths, and let the line change from one stretch to the next.
  - Limits: every rule on the size, depth and slope of a plot still holds. On a bend the back line bends with the lane, or the row is
    left as it is now: **inside bends, large loops and houses round a piazza stay as they are.** On steep ground some steps stay.
  - It must not cost homes: at most 1 in 50 fewer over the random layouts.
  - *Done when* the ground of his picture, laid out by the game, stands beside his picture, and there are six more places on Capraia, on
    flat, sloping and bent lanes, before and after, planned and built.

- [x] v1.352 **B5 · Small loops keep their ring of houses** (layout answer 4, changed by Adam)
  - Keep today's ring, following the road, with as many houses as now. Join each scrap in the middle to the house that can best take it
    in. That also makes the houses less alike, which he asked for.
  - Close the thin gaps where that is easy. What is left in the middle stays open ground or paving.
  - Use the loops in `docs/progress/layout-review/4b-loop-sizes.jpg` (12, 14, 15 and 18 m across) and `4-small-loop.jpg`.
  - *Done when* no size has fewer homes than now, and pictures show all five, before and after.

- [x] (tools only) **B6 · Check the whole of Part B** (tools only)
  - The layout review's 280 random layouts, off and on: houses, scraps, small plots, overlaps. The review's numbers are the ones to beat.
  - Approved and built houses never move: the review's test again. All ten stories. The full rule tests. A late save in real frames.

## Part C: the checks play Adam's way

- [x] v1.354 **C1 · The scripted game draws its own plots** (tools only)
  - The main check (`--freshstart`) turns Draw plots off and suggests plots along every road. Adam plays the other way. Run his way it
    stops at step 3 of 92, because it does not know how to draw a zone. So "PASS" can be printed while his game is broken.
  - Teach it to draw zones and approve them with the real tool and real clicks. The drawn plots review did this for 52 houses over 108
    days, so it can be done.
  - Make his way the **default**. Keep the old way behind a flag, and run it now and then.
  - Replace the broken `--drawtest` with the ten stories. Keep them in `godot/tests/qa/`, with one command that runs them all.

- [x] (tools only) **C2 · The tests run by themselves at every push** (tools only)
  - A GitHub workflow that runs the rule tests (about 3.5 minutes) at every push to `godot-v1`, and the ten stories if they run there. A
    push that changes only `.md` files or pictures runs nothing. No game build, nothing published.
  - If GitHub refuses a push that contains a workflow file, put the file in `tools/ci/`, say so in the handoff with the two steps Adam
    needs to add it by hand, and mark this `[part]`.

- [x] (tools only) **C3 · A trial: picture runs on GitHub's free machines** (tools only; added 25 Dec, 4:05 pm. Adam: "Yes please. Let's do a trial run of
  that."). **Start it before any chunk that has not been started yet, beside those in hand.** It is small, and it must not hold them up.
  - Why: the whole game in the PC renderer takes about 9 GB, so only one run fits on this machine at a time, and helpers have noted waits of 10 to 40
    minutes. GitHub's standard Linux machine has 4 cores and 16 GB, costs nothing for a public repo, and a free account may have 20 going at once.
    C2's tests run there already: v1.392's run began 2 seconds after it was made and had Godot, the game and the import ready 30 seconds later,
    as Godot and the import were kept from earlier runs.
  - Make one workflow of its own (`.github/workflows/pictures.yml`; leave `tests.yml` alone). It takes a commit, a picture script from `godot/tests/qa/` with
    its words, and a time limit. It draws in the PC renderer (Forward+) without a graphics card, the way it is done here. If this session may not start a
    workflow by hand, let a push to a branch named `pictures/...` start it, and delete that branch afterwards.
  - The pictures come back as files of the run (an artifact), kept a few days. A run's log could be fetched from a cloud session on 25 Dec; try a
    small file first. **Pictures never go into `godot-v1` by themselves**: the repo is about 2.7 GB already. The machine gets the right to read, no more.
  - His late save is not in the repo. Begin with a town the scripts make. If the late save is wanted there, look inside it first for anything personal
    (names, folders of his PC), because the repo and its runs are public. For the same reason nothing from `Rio-reference` goes there.
  - Measure on one commit with the same views, here and there: (1) minutes from asking until the pictures are in hand, split into waiting, setting up and
    drawing; (2) whether the pictures are alike enough to judge a look by; (3) the most memory used; (4) the same with three different runs at once.
  - If the pictures are alike and come sooner than here with the queue counted in, use it from then on for still pictures, old beside new, and long scripted
    games, and write how in `claude/engine-facts.md`. If not, take the workflow out again and say why.
  - Not for speed. No timing from there is ever called his PC's.
  - Three tries, then mark it `[skipped: why]` and go on.
  - *Done when* `docs/reports/pictures-on-github.md` says in its first line, in plain words for Adam, whether it is worth it, with the numbers below.

## Part D: the look

- [x] v1.366 **D1 · Cliffs of solid rock** (Adam's photos)
  - **APPROVED by Adam, 24 Dec, 6:26 pm: "Cliffs approved, great work", put them in the game.** He saw try 4 in
    `cliffs-try4-before-after.jpg` (commit `112b860`). No more tries at the look: keep it as it is in that picture, and mend only plain faults.
    Finish the checks and **publish it next**, as a version of its own, on by default, on all four islands.
  - The speed rule below still holds as the aim. Win time back only where it cannot be seen. If it is still slower than v1.339 after that,
    publish it all the same and give the numbers in the handoff (Claude's pick).
  - **What is wrong.** Adam: real cliffs "look less like clumps of boulders". That is what the code draws. `godot/tools/bake_cliffs.gd`
    `_rock` pushes the rock out in two sizes of block from a cell pattern (`cliff_look.json` `rock.shape`: 4.6 m and 1.9 m across), each
    with a dark gap round it and sharp faces (`facet` 0.85).
  - **What the photos show:**
    1. One solid mass. You see the whole face first and the cracks second.
    2. Long cracks, slanted and roughly side by side, some running nearly the full height of the cliff.
    3. Large, fairly smooth areas, with rougher ones between them.
    4. The big shapes are hollows, ribs and leaning faces. They are not lumps stuck on.
    5. Colour runs **down** the face in streaks: grey, cream, a little rust. The rock is a warm grey, not a blue one.
    6. Bushes in the cracks and hanging over the top edge.
    7. Broken rock at the foot, near the water. In photo 1 it makes a low, rough shelf.
  - **How, as a start.** Take out the cells. Build the shape from slow, large hollows and ribs; one slanted set of beds and long cracks
    with a direction that holds over a whole cliff and drifts slowly; and fine roughness in the picture rather than the shape. Keep the
    beds steep: they are in the real place (`Rio-reference/art-target-v2/cliff-strata-notes.md` has the reasons and a palette of greys).
  - **The "organ pipes" on the sheer west cliff** are most likely because the skin's points stand on a flat grid, half a metre apart as
    seen from above. A sheer face then gets very few points from top to bottom, and they stretch. Check this, then give steep faces points
    spread over the face itself.
  - **The plain grey strip** where rock meets terraces (`terrace_clear` 2.5 m): let the rock end in grass, soil and a few stones.
  - Single flat triangles must not show from 20 m.
  - Loose boulders only at the foot. None in a lane, plot, building or landing place, on a boat's way in, or where a quay or pier can stand.
  - **Drawing only.** The height map and every rule stay as they are. Rock still sinks away where something is built.
  - True caves and deep overhangs are not expected. Do not spend a try on them.
  - Speed: the present cliffs already made a close view about 13% slower. **The new ones must be no slower than v1.339, close and wide.**
    Aim to win some of it back.
  - All four islands. The old blocks stay behind `--blockcliffs`, with no new button.
  - Up to **four** tries for this one. After each, look at it beside photo 1, from Adam's usual height (about 150 m) and from 40 m, at
    midday and in the evening, and write down plainly what still falls short. *Done when* a fresh look at the pictures no longer says
    "pile of boulders".

- [x] v1.367 **D2 · Bolder terrace walls, same ground**
  - **Not approved yet. Adam, 24 Dec, 6:26 pm: he needs to play it himself to judge it.** He saw try 3 in `d2-terrace-walls.jpg` (commit
    `8bd93d0`). Finish the checks and publish it as a version of its own, **not together with the cliffs**, so that either can be rolled back
    alone. No more tries at the look before he has played it.
  - In the handoff, make it one of the first things to look at: where to stand, close and from 150 m, at midday and in the evening, and a
    tick-box question on whether the walls stay.
  - The target is `docs/mockups/stone-and-quay/18-cliffs-terraces-target-MAIN.jpg`: paler, thicker walls that you notice before the
    vines. `cliff_look.json` `wall`, `top`, `shade`; `scripts/terrace_walls.gd`.
  - Paler stone, a heavier top row, more depth, and shade at the foot that still shows in the evening.
  - **No change to the vines, the soil, the height of the steps, or which ground is terraced.**

- [x] v1.357 **D3 · Curved quay edges** (`scripts/quay.gd`, `quay_stone.gd`, `quay_tool.gd`, `data/quay.json`)
  - **Added 23 Dec: Adam wants to choose straight or curved while he draws, and to draw a little out into the water (G6).** Build D3 with those
    controls from the start, so that the quay is not made twice. G6 is then a check of what is left.
  - He clicks points as now. Gentle bends become one smooth curve. A sharp corner stays a corner (Claude's pick: from about 60°).
  - The face, cap stones, wet band, foam, paving, bollards and low wall behind all follow the curve, with no gaps or steps.
  - The rules follow the same line as the picture: size and price, where people walk, and where piers, ramps and boats join.
  - Small boats still lie nose in, square to the edge. A big boat needs a stretch straight enough to lie along, or that berth is refused.
  - The price stays as it is. `tests/quay_test.gd` grows with it.
  - *Done when* a curved quay at Porto Vecchio stands with boats, a pier and a dockhouse on it, survives a save and a load, and is pictured
    beside `docs/mockups/stone-and-quay/6-wide-target-quay-ramp-MAIN.jpg`.

- [x] v1.381 **D4 · Two faults beside the new cliffs, found by Adam while playing v1.368** (added 24 Dec, 10:12 pm). Small: do it as soon as the chunk
  in hand is done, as a version of its own.
  - Adam: "Cliffs look great! Stone is incredible". **Leave the cliffs' shape, stone and colours as they are. Leave the dark grey slabs too
    (the broken blocks, `cliffs.gd _grow`): he likes them and wants nothing changed with them.**
  - His pictures: `docs/mockups/cliff-faults/`. All are at Porto Vecchio, in and above the gap between the lane and the cliff behind the houses.
  - **1. Plants and small stones hang in the air** (`floating-1` to `-5`: agaves, grass, a bush, small pale stones). "Worst part is some
    vegetation floating in midair."
    - Cause (read in the code): the ground gives way under the rock in `field.gdshader` (`COLOR.a`, `SINK`), but `ground_cover.gd` and
      `hill_grass.gd` still set things down at `PlotField.height`. Only the trees ask `Cliffs.hangs` (`island_trees.gd`).
    - Everything these two scripts lay out (weeds, tufts, agaves, bushes, half-buried stones, path stones, grass blades) must stand on the
      ground **as it is drawn**, or not be there. The trees' limit of 2.5 m is far too loose for small things: a few centimetres already show.
    - Where the town makes the ground stand again (`cliff_gone`), plants may stand again. All four islands.
  - **2. A fine cross-hatch on the steep bank** between the lane and the cliff (`hatch-1`, `hatch-2`), in patches the shape of the ground's
    triangles. It shows when the sun falls on the bank and is gone when the bank is in shade.
    - Most likely cause, not tested: the ground shadows itself. The bank's points are lowered but its `NORMAL` is still that of the old
      ground, so the shadow offset pushes the wrong way. Prove it first (sun's shadow off: does it go?), then try giving the lowered ground
      its true slope. That may also mend the stretched rock picture there. Do not simply raise the shadow bias for the whole game: shadows
      would come loose from the feet of houses.
  - *Done when* a count over the late save on all four islands finds nothing more than 5 cm off the drawn ground, and pictures from his places,
    in the morning, at midday, in the evening and by moonlight, show no floating things and no hatch. Speed as before.

- [x] v1.381 **D5 · No log pile in front of a woodcutter's house** (added 24 Dec, 10:57 pm). Very small: do it between any two chunks, or in the same version as D4.
  - Adam, on a picture of Porto Vecchio in v1.368: "remove pile of logs from out the front of the woodcutters - this visual element not needed at front of
    house". There the pile lies on top of the outside staircase, across the door.
  - Cause, read in the code at v1.372, not tested: `_draw_trade_props` (`field_drawing.gd`) sets down what `props` in `godot/data/trades.json` names for each trade.
    Take the `woodcutter` entry out of `props`, and nothing else: a trade without an entry gets nothing.
  - **Only that pile.** The logs at the wood store, at the woodcutters' camp, on carts and in yards behind houses stay. So do the things in front of other trades' houses.
  - *Done when* a woodcutter's house, old save and new, has no logs at its front, and the wood store still has its own.
- [x] v1.376 **D6 · A long strip of roof tiles sticks out from a house and runs across the town** (Adam, 24 Dec, 11:31 pm: "see this weird
  line of tiles?"). Small: do it as soon as the chunk in hand is done. Porto Vecchio, v1.372: by day it starts at a roof right of the
  lime kiln; at night it is a thin black line in the air with a broken line under it on the grass.
  - Pictures: `docs/mockups/roof-strip/1-line-and-shadow-at-night.png`, `2-from-another-side.png`, `3-the-roof-it-comes-from-by-day.jpg`.
  - Likely cause (Claude, read in the code): `roof_polygon` in `scripts/kit_house.gd` finds each corner of the roof's outer edge with
    `_line_cross`. On a terrace one side is an eave (pushed out by the overhang) and the next may not be (0.02 or 0.14 m). When those
    two walls are nearly in line the crossing lands far off (bent 0.25 degrees, 0.55 against 0.02 m: about 120 m), and the slope and
    its tiles are laid out to it. `_line_cross` only guards walls that are exactly parallel. Make the fault happen first, then mend it.
  - *Done when* no roof on a late save, on any island, reaches far past its walls; a rule test with two nearly straight walls, one
    with an eave and one without, passes; and there are pictures of his house before and after.

- [x] v1.378 **D7 · Honey stone under houses of every level, not only Level 1** (Adam, 24 Dec, 11:42 pm: "honey stone for all level of
  houses", after "This base looks terrible comparatively"). Small: do it straight after D6.
  - Picture: `docs/mockups/honey-base/1-painted-house-grey-base.png` (a painted house on grey rubble with a grey band, beside a
    Level 1 house in the stone he likes).
  - Read in the code (Claude): `_kit_bases` in `scripts/field/field_drawing.gd` uses the Level 1 stone (`Look.level1_base`, no band)
    only when `house_bare(h)`, which is Level 1. Higher levels get the old rubble, tinted a little, and the band.
  - Claude's reading of his words: the base takes the Level 1 stone at every level (everything that is part of the base: corner
    stones, vents, any door in it), so moving up a level does not change it. Painted walls stay painted. Door and window surrounds
    stay as they are. Each island keeps its own Level 1 colour (honey on Capraia).
  - **The outside stairs up to a door take it too** (Adam, 25 Dec, 12:19 am: "the stairs should be honey stone"; he had marked them "Terrible" on
    v1.368). `_draw_steps` in the same file still draws them with the grey pieces of v1.24 (`kit/steps.glb`, `_kit_km`): the landing and every step,
    their sides in the island's Level 1 wall stone (`Look.level1_base`), their tops in its worked stone. **Stone only: leave their shape.** A better shape
    for them and for the low step at the door is being mocked up with Adam in chat, and comes here as its own chunk if he says yes.
  - *Done when* a painted house on a slope has the same base as a Level 1 house beside it, with no grey rubble and no grey band,
    and there are before and after pictures of one.

- [x] v1.377 **D8 · Deeper, less blue shade by day** (Adam, 25 Dec, 12:11 am: 'Go with the "shot 6, darker and less blue shade" lighting pass (2 of 4) for
  both angles, but dial back just a fraction of the shadow darkening, around 10–15% toward the "gentler" pass, without bringing back the
  blue tint.'). Small, and already written and tried: do it between any two chunks.
  - Pictures: `docs/mockups/light-pass/`, seafront and piazza, `-before` and `-after`, at 10:30 am, taken from v1.374 with the change in.
  - The change is `docs/mockups/light-pass/shade.patch` (made on v1.374: `git apply --3way`). It adds a fifth shade step, "deeper, less blue", to `s1` in
    `data/look.json` and makes it the one in use; `Look.shade_at()` in `scripts/look.gd`; `_apply_time` in `scripts/main.gd` uses it; and
    `tests/qa/light_shots.gd` takes the pictures. If S1 or another chunk has moved that code, do the same by hand from the numbers in the patch.
  - Measured on the shaded piazza: the shade is lighter than shot 6 by 11 to 15% of the way to the gentler version, and no bluer than shot 6.
    Keep both when touching it.
  - Shade only by day. It is full from about 9 am to 3 pm, then eases back to today's light by about 4:40 pm (mornings the same way round),
    because the town went too dark in the evening. *(Claude's pick; Adam was told.)* Evening and night stay as they are.
  - The Test tools button "Shade" already steps through all of them, so "softer (v1.282)" is the way back. Bring its hint up to date.
  - **V2 and V6 build on this.** V2: fade the corner shade from the strength this step sets, not from the old 2.2. V6: see the line there.
  - *Done when* the game opens with the new shade; the numbers at 5:18 pm and at night are the same as before; a rule test covers
    `Look.shade_at` at noon, 4 pm and night; and there are before and after pictures from both angles.

## Part E: faults left over from the stone and quay run
Each on its own. Skip one after two tries.

- [x] v1.348 **E1 · A half-drawn breakwall goes away** when he picks another tool.
- [x] v1.360 **E2 · People who carry have something in their hands.** They can look empty-handed now. Use the goods models the carts and boats
  use (`cart_loads.json`, `cargo.json`), small, held in front or on a shoulder. **Do not remake or recolour the people.** Far off, one
  simple shape is enough.
- [x] v1.362 **E3 · Boats pass through each other less.** About ten moments a day over all boats now. Try leaving and arriving times and slightly
  different ways first. No change to the catch or to trip rules.
- [x] (nothing to mend: its walk really is 0.1 too long) **E4 · The house that loses its water.** With "Open ground walking" on, 1 of 53 houses in the late save is too far from water. Find out
  why. If the way there is wrong, mend it. If the walk really is too long, leave it and say so.

## Part F: the inside of the code
Last, because it touches the most. **No other session may be working on the game while this part runs**: check that nobody else has pushed
to `godot-v1` in the last hour. Adam sees nothing new from it.

- [x] v1.353 **F1 · One walking map**
  - At least seven places ask for the walking map, and do not all give it the same facts. The one that decides which town a plot belongs to
    leaves out piazzas and boat ramps. One remembered map is not renewed when a piazza is raised (7 of 80 routes were out of date).
  - One function that makes and remembers the map from all the facts, and one list of what makes it out of date. Everything asks it.
  - Walks may shift a little. Count how many houses gain or lose water, market or church in the late save. More than 1 in 50 is a fault.

- [x] v1.359 **F2 · The tests move out of `main.gd`** (19,438 lines, about half of it tests and picture-taking) into files of their own. **Moving only:
  no change in what anything does.** Every flag still works.

- [x] v1.369, v1.370, v1.371, v1.372 **F3 · Split `plot_field.gd`** (17,549 lines), one piece at a time: boats and harbour first, then screens, then the daily rules, then
  drawing. **Moving only.** After **each** piece: the full rule tests, the scripted game with the same coin, goods, families and levels as
  before to the last number, and the A5 picture check. Commit each piece alone. If a piece does not give the same game after two tries, put
  it back and stop this chunk there. Part done is fine.

- [x] (tools only) **F4 · A list of the old switches** (a report; **take nothing out**)
  - `docs/reports/old-switches.md`: each "old" and "no" switch, what it brings back, whether anything still uses it, and keep or remove as a
    suggestion. Put the clear removals first and grouped, so that Adam can say yes to a group at a time.

## Part G: Adam's feedback on v1.339 (added 23 Dec, during the run)
Adam, 23 Dec: "add to end of run". Porto Vecchio, as he played it. In this order, each its own version, **with a picture of each before and
after**. If time runs short, these come before F3 (Claude's pick): they are things he sees.

- [x] v1.358 **G1 · People walk down a piazza's steps.** They drop instead.
  - Seen on the flight from the levelled piazza down to the shore by the slipway: one stride past the top they are at ground level and walk
    through the stairs.
  - Likely cause, from reading the code, not tested: `Movers._fine` (`movers.gd`) puts a point every 0.6 m along each way, and
    `movers_view.gd` takes each point's height from `PlotField.walk_y`. `walk_y` knows lanes, quay steps (`quays().steps_y`), the slipway and
    levelled courts, but not the flights that `pad_stairs(s)` returns (`[foot, foot height, top]`). So every point between top and foot gets
    the ground under the stairs.
  - Wanted: `walk_y` gives the stair's own height along each piazza flight, from `pad_y` at the top to the foot's height at the foot, within
    the flight's width, so that people and the follow camera go tread by tread, up and down. Check the piazza-to-quay flights too (kind
    "stairs" in the ways of `quay_tool.gd`), which may have the same gap.

- [x] v1.355 **G2 · No pot plants on piazzas.** All three rules in `dressing.gd` go: the pots on the paving ("piazza pots"), on the steps ("step
  pots") and round the well ("well pots"). Adam finds them visual clutter. **Leave the pots against house walls and on balconies
  (`facade.gd`) alone.**

- [x] v1.356, v1.361 **G3 · Check: does the well get buried, or vanish, when a piazza's level is raised?** Adam thinks he saw this but is not sure. Raise a
  piazza that has a well, in steps, and look. If the well stays at the old height or is hidden, make it stand on the new level, and keep its
  place walkable. Report what was found either way.

- [x] v1.363 **G4 · Breakwater: the rocks close round the sea end.** The rock armour leaves a hole at one corner of the head, where the dressed wall
  and the water show through. The rocks should wrap the whole head without a break.

- [x] v1.364, v1.365 **G5 · Breakwater: the land end comes down to the ground.** Where it meets the shore it stands as a square step up from the ground, so
  nothing can get on to it. It should come down gradually to ground level, or to the quay's level where it joins a quay, so that people,
  mules and carts can walk and drive along it. Its walking height and the lane network need to know about that slope (the same care as G1),
  and carts need a gentle enough grade.

- [x] v1.357 **G6 · Quays can be drawn curved as well as straight, and a little out into the water.** Goes with D3.
  - Today a quay is drawn in straight runs. Adam wants the choice of straight or curved **while drawing**, the way road drawing works in city
    builders such as Manor Lords: look at how such games let the player bend a road while placing it, pick the controls that fit this game
    best, and build it. No need to ask first.
  - The curved quay needs its stone, edge blocks, steps, bollards and walking surface to follow the curve.
  - His last line: "add in ability to draw them out into water a little".
  - **Tell Adam how to draw a curve when the version is reported.**

- [x] v1.379 **G7 · Fewer limits on where a quay can be drawn** (Adam, straight to this run, 25 Dec, midnight: "Loosen restrictions around where a
  quay can be drawn, including further away from shore, and a tiny bit more info shallow water please"). Do it as soon as the chunk in hand
  is done.
  - Claude's reading, for him to change: a quay's edge may stand **further from the water on the land side**, and **a little further out**
    over shallow water than the 10 m of v1.357; and the other refusals only stay where a quay really cannot stand.
  - The limits today (`data/quay.json`): the edge on ground at most 0.7 m above the water (two to five metres from it); at most 10 m out, in
    water up to 6 m deep; refused where more than 30% of it has a steep bank or a cliff behind, or more than 25% only water; corners up to
    120 degrees; 6 to 90 m long.
  - What stays: never over a house, an approved plot, a lane, a piazza or another building; never shutting a harbour in; never across itself.
  - A quay set back from the water must look right too: a low wall down to the ground in front, no gaps, no boats tied up on dry land,
    people and carts still get on to it.
  - *Done when* a count along the whole shore of the islands says on how much more of it a quay can be drawn (old numbers against new), a
    rule test holds the new limits, and there are before and after pictures: one set back from the water, one further out.

## Part H: the new gozzo (added 24 Dec, during the run)
Adam, 24 Dec: "add to end of job list, build in gozzo rework from other chat". Then, 10:55 am: "please add in
throwing the net, polished version". If time runs short, H1 and H2 come before F3 (Claude's pick): they are things he sees.

- [x] v1.368 **H1 · The new gozzo, with a man and a child aboard, rowing**
  - **APPROVED by Adam, 24 Dec, 9:49 pm: "Looks great, gozzo approved".** He judged it from `h1-new-gozzo.jpg` and `h1-rowing.mp4`, not yet in
    the game. Keep the boat, the crew and the stroke as they are; H2 builds on them. Mend only plain faults. No question about its look is
    needed in the handoff.
  - **Where it is:** branch `gozzo-new` (`b00ddc4`), folder `tools/kit/props/gozzo_new/`. It adds only that folder. **Read its `README.md`
    first.** Look at `pictures/`: the boat before and after, the crew, the grip, and `gozzo-rowing-clip.mp4`, the stroke he asked to have
    built in. `new_gozzo.gd.txt` and `game_test.patch` are mock-up code that reads files from a cloud folder. Use them to see how the parts
    fit, then build it properly, as the walkers are.
  - **Decided by Adam:** one man and one child in every fishing gozzo, the night anchovy boats included. The child never fishes, it only
    carries.
  - **As the game does now:** fishing boats use the rowing gozzo; routes, founding trips and outposts use the one with a sail. Keep that, and
    leave the sailing model as it is.
  - **What to build:**
    1. The new boat takes the place of the rowing gozzo wherever it is drawn: out fishing, moored, at a pier or quay, on the beach. Same
       size and waterline, and each boat keeps its colours. The sea must stay out of the hull (`sea.gd hull_shape` goes by material names),
       and the oars must not count in `_hull_half`.
    2. The crew is aboard only on a trip. A boat at rest is empty, with its oars laid inside. When it lands, the man and child who unload
       are the ones who were aboard: never two of each.
    3. He rows out and home, in time with the boat's own speed, and the oars rest while it fishes. The boats do not all row in step. At the
       faster game speeds the stroke is held to a pace that still looks natural. On pause he stops.
    4. The README says 56 full moments of him are too many to keep: use about 16, blended, as the walkers do. Light versions of the boat,
       man and child for far off.
  - **Claude's picks, suggested to Adam in the other chat and not settled by him** (all in data, say so in the handoff): the boat rows the
    same distance at about 1.4 m a second, walking pace, so 35 to 40 seconds each way at normal speed; it fishes for about 60 seconds; and
    each boat comes home at the moment its own fish lands. The rules land the fish between 9:00 and 10:30, but the boats that are seen come in
    between about 9:10 and 9:45 (read in the code, not watched), so a crew could be carrying fish while their boat is still at sea. No change
    to the catch.
  - **Not in this chunk** (Adam: "leave other things for now"): a lighter inside and thicker oars, splashes and ripples from the oars, a new
    sailing gozzo. The net is H2.
  - One switch, on by default: Test tools "New gozzo", `--oldgozzo`.
  - *Done when* there are pictures before and after from close, 40 m and his usual height, of boats rowing, fishing, moored and on the beach;
    a test shows that no crew is ashore while its boat is at sea; and the late save with all its boats out is within the speed rule above,
    old and new taking turns.

- [x] v1.406, v1.421 **H2 · He throws the net and hauls it in, polished** (needs H1)
  - **Adam wants a polished version, not a first go.** Take the time it needs. Up to **five** tries for this one.
  - **The net** (Claude's pick): the round throwing net of this coast, with lead weights round its edge. A record from Ameglia, near La
    Spezia, tells how it is used (https://sigecweb.beniculturali.it/sigec/item/print/ICCD5537527): gathered neatly over the left arm, the
    long line held in the right hand, cast out wide over the water; the leads carry it down, and the line closes it into a bag. Older nets
    were cotton or hemp, so an undyed or tan-brown cord, not nylon. About 5 m across when open.
  - **The whole movement, about 30 seconds at normal speed:**
    1. He lays the oars in and stands up, feet apart and knees soft.
    2. He gathers the net in folds over his left arm.
    3. He turns back, then throws. Hips and shoulders lead, the arms follow, and his weight goes from one foot to the other.
    4. The net leaves his hands, opens into a full circle in the air, and lands edge first with a ring of small splashes. It sinks out of
       sight and leaves a ring of ripples.
    5. He waits, with the line in his hand, looking at the water.
    6. He hauls hand over hand, leaning back. The net comes up closed, heavy and dripping.
    7. He swings it over the side and shakes the fish into the crate. The crate is empty on the way out and fills with each haul.
    8. He throws again, or sits down and takes the oars.
  - **What polished means here. Check every one, on every try:**
    - His hands really hold the net and the line, as they now hold the oars. The line runs from his hand to the net the whole time.
    - His feet stay planted. They do not slide or sink into the floor.
    - The net has real folds and weight (the cloth solver in `tools/kit/people/new/xpbd.c` is there). It never goes through him, the child,
      the boat or the oars.
    - No jumps. Each part starts in the pose where the last one ended, and so does going from rowing to standing and back.
    - The boat rocks a little with his weight. The child sits low, keeps clear and watches the net. It does not fish.
    - No two boats near each other throw at the same moment.
    - It reads from Adam's usual height (about 150 m): the circle of the net opening and the ring on the water can be seen.
  - **Time.** About 60 seconds of fishing gives two throws at normal speed. At faster game speeds he never moves faster than still looks
    natural: play fewer throws, and end cleanly. A boat never leaves with its net in the water. On pause everything stops, the net in the
    air too.
  - The night anchovy boats do the same by their lamp for now (Claude's pick; name it in the handoff).
  - **Drawing only.** The catch, the trips and every rule stay as they are.
  - **How** (a suggestion): make the movement beforehand and let the graphics card play it, not the processor, as Adam's processor is old. Keep more
    moments for the throw than for the wait. Only boats near the camera play it in full; far off, a light version. Count the memory it takes.
  - **Look at it as a film, not as single pictures.** For each try, film it from close, from 40 m and from his usual height, lay the throw out
    moment by moment in rows, write down the worst fault, and mend that first.
  - **If it is still not polished after five tries:** leave H1 as it is, with the oars at rest, as the default. Put the net behind the switch
    Test tools "Net throwing", off, and give Adam the clip to judge. If it passes, the same switch is on by default. Flags `--net` / `--nonet`.
  - *Done when* every point above passes, there is a clip `docs/progress/plots-checks-cliffs/H2-net.mp4` with rows of pictures beside it, and
    the late save with its boats out fishing is within the speed rule above, old and new taking turns.

## Part S: the old switches go (added 24 Dec, during the run)
Adam, 24 Dec, 3:49 pm: "Add to end of repo run: clear the old, recommended 127 switches".

- [x] v1.373, v1.374, v1.380, v1.384, v1.385, v1.386, v1.387, v1.388, v1.389, v1.390, v1.391 **S1 · Take out the 127 old switches that `docs/reports/old-switches.md` recommends: groups A to K** (that report's letters, not this
  plan's)
  - **Only groups A to K.** Leave L to Q ("in doubt") and "Should stay" alone, and every switch this run has added. "Pots by rule" (H) went in
    v1.355, so 126 are left.
  - **When:** after H2 and before Part T. Not while F3 is moving code: the two touch the same files. If F3 stops part done, S1 goes on with the
    code as it then is. Group H only after D2.
  - **How:** follow "For the session that takes them out" at the end of the report: where to look, and what to change with each group. The new
    way stays exactly as it is now. Only the switch, the old way behind it, its button, start flag, data line and help text go.
  - **The report was read at v1.346.** Look at each switch again before it goes. If something added since needs it, leave it in and say why in
    the handoff.
  - **One group, one version**, each committed alone, so that each can be rolled back and the job can be paused after any group. Order (Claude's
    pick, least risk first): K, J, I, E, B, D, G, C, F, A, H.
  - **After each group:** the full rule tests; the scripted game with the same coin, goods, families and levels as before to the last number;
    the A5 picture check, with **the same pictures as before the group**; Test tools opens and every button left in it works; and a search finds
    none of the names that went, except in old notes. Where a test compares old with new, keep the half that tests the new way.
  - If a group does not give the same game after two tries, put it back and go on to the next one.
  - Adam's yes to group C also answers three older questions, as the report says: the new shape of the piazza, lanes that meet a piazza at its
    corners, and no lanes over cliffs all stay for good.
  - Time a whole-town redraw and a frame before the first group and after the last, old and new taking turns. The report expects no difference
    he would notice.
  - Bring the report up to date: what went, in which version, and what is left. Shorten `TUNING.md` and `CLAUDE.md` where they name what went.
  - *Done when* every group is out or put back with a reason. If one is left over, come back to it at the end of the run.

## Part P: on foot from the boat (added 24 Dec, during the run)
Adam, 24 Dec, 10:29 pm, with a clip of Porto Vecchio on v1.368: "What do you think of this path? and the behaviour". Claude's answer was that the
crew leaves the pier by its side and wades across the bay. Adam: "bingo! well done / They should also be able to get out next to the pier or dock or
quay or anything else in the game in this sort of category that i missed", then "Anything we approve, you could also add to the code roadmap repo run".

- [x] v1.394 **P1 · Crews step out on to what they are tied up beside, and nobody walks through the sea**
  - Picture: `docs/mockups/boat-to-shore/1-now-red-wanted-green-MAIN.jpg`. **Red, roughly the way they go now:** off the side of the pier, through the
    sea past the boat on the ramp, up the steps, over the piazza, to the store house. **Green, what is wanted:** along the pier to the shore, then the road.
  - **Cause, read in the code at v1.371 and seen in his clip, not tested:** the walking map (`_hh_lanes`) holds the lanes, piazzas, boat ramps' ways, quays'
    ways and breakwalls, but **no piers and no docks**. A spot on a pier hooks on to the easiest lane within `max_off_lane` (30 m, `households.json`) in a
    straight line (`Households._hooks_work`), and nothing asks what lies between. `track_way` also falls back to a straight line when no way is found.
  - **What to build**
    1. **Piers and docks are part of the walking map**, as breakwalls already are: along the deck from the berth to the foot on the shore, round the
       dockhouse and its goods, over branches (a pier that starts from another pier) and bends. The foot joins the nearest lane, piazza or quay by the beach.
    2. **The same rule for every place where a boat can stop:** pier, dock, dockhouse, quay, breakwall if a boat may lie there, boat ramp, boatyard slip, beach, and
       a mooring buoy or anchor (they come ashore on the beach). Go through what `HarbourMaster` and `moorings()` can give, and write the list in the handoff.
       Crews step out **beside their own boat** on to the deck, quay or ramp, and get back in there. On a ramp they use the ramp, not the sea off the boat's end.
    3. **Nobody crosses deep water, anywhere, on any trip.** That includes the straight cut to a lane and the straight-line fallback. Up to the knee
       (about 0.4 m, Claude's pick) at a beach is fine. The same goes for water carriers, sellers, porters, shoppers, gatherers and mules, who use the same ways.
    4. Where the way from a pier's foot crosses a lane's low wall, leave a small gap in the wall, as for ramps and quays (Claude's pick).
    5. The goods arrows use `track_way`, so they must follow the same ways. **Do not change how the arrows look or where they start here: that is X4, straight after this.**
  - **The hours:** a berth's trip already counts the length of the deck plus the walk from the pier's foot (`_live_park`), so times should change little. The
    drawn walk and the counted walk must be the same way. Nothing may be cut off from a drop-off that it reaches today: if a place has no dry way at all,
    keep it working and name it in the handoff.
  - **When:** after S1, or between two of its groups, and before T3, whose crews need it. Never while a group is half out. It does not wait for T1 or T2.
  - Boats that slide up the beach by themselves are P2.
  - *Done when* a count over a whole day on the late save, all four islands, finds nobody in water deeper than the limit and nobody walking through a deck's rail or the
    dockhouse; a test holds that for each kind of place; the same fish reach the same places; and there are pictures and a short clip from Porto Vecchio
    of a pier crew and a ramp crew going from boat to store house and back. The late save is within the speed rule above.

- [x] v1.420 **P2 · They pull the gozzo up the beach, instead of it gliding up by itself** (needs P1)
  - Adam, 24 Dec, 10:41 pm: "other gozzo animation issue - they just glide up on the beach themselves". Claude described the movement below; Adam, 10:48 pm:
    "yes to your version". Points marked (Claude's pick) were not in that description.
  - Picture, from his clip on v1.368: `docs/mockups/boat-to-shore/2-now-glides-up-the-beach.jpg`. The boat swings round so close in that its hull seems to pass over a
    rock (6.2 s). It touches the beach with both still sitting in it (7.0 s). They vanish (7.6 s). The empty boat slides up by itself (8.2 to 10.0 s).
  - Where it is now: `_beach_boat` and the `ramp` part of the boats' sailing in `field_harbour.gd` (state "slide"), and `gozzo_new.gd` (`sail`, `ashore`).
  - **On a beach, coming home:**
    1. They row in until the bow touches the shore, then ship the oars. The boat keeps clear of the rocks as it turns and comes in, by its whole hull, not its middle.
    2. They climb out over the side into water no deeper than their knees.
    3. They pull the boat up **in short heaves**, over wooden rollers: the man at the bow, the child pushing at the stern. **The boat moves only while they heave**, a
       little each time, slowing to a stop between heaves. It never glides.
    4. They take the fish out and walk off with it. **Nobody disappears or appears:** the ones who rowed are the ones who pull and the ones who carry (P1's way).
  - **In the morning** the same the other way round: they push it down over the rollers, climb in, and row off.
  - **On a boat ramp:** a rope from the bow to a small hand winch at the top of the ramp. The man turns it, the child steadies the boat, and it comes up as the winch turns.
    The rope stays tight and joined at both ends. In the morning the rope is let out. The winch must not block the ramp's way to its piazza or lane.
  - **Hands and feet:** hands on the boat, the rope or the handle; feet planted while they push, no sliding and no sinking into the beach or ramp. The boat leans with
    the slope. The rollers lie under the keel while it moves and beside the boat afterwards (Claude's pick).
  - **Time:** about 10 to 15 real seconds at normal speed (Claude's pick), quicker and simpler at the faster speeds, stopped while the game is paused. **Drawing only:** the
    catch, the hours and the loads stay as they are, so the pulling has to fit between the boat's coming in and its first load leaving. If there is no room, bring the
    boat to the shore a little sooner.
  - A gozzo only. Tartane and leudi are not pulled up like this.
  - Far off, one simple pose is enough. Speed: the rule for H1.
  - Up to **three** tries, looking at a clip each time from close and from Adam's usual height. If the ramp's winch is not good by then, let them pull it up the ramp by
    the rope and say so. If neither is good, keep P1, leave the glide, and give Adam the clip to judge.
  - **When:** after P1 and before T3. The rest of the run goes on if it is stuck.
  - *Done when* there is a clip of a beach and a ramp, morning and homecoming, with rows of pictures beside it; a count over a day on the late save finds no boat moving on land
    with nobody at it, nobody in two places, no crew vanishing between boat and store house, and no hull through a rock; and the fish are the same.

## Part T: the tartana, the leudo and the sailing gozzo (added 24 Dec, during the run)
Adam, 24 Dec, 9:55 pm: "optimise the leudo and tartana boats in the game. Objective is to maximise visuals and performance", then "add to end of
run". On the two boats, 10:47 pm: "these aren't up to the same quality as the gozzo". So **the approved gozzo is the standard.**
He also asked which animations should go with them. The movements below are **Claude's picks**, told to him in chat on 24 Dec. He has asked for no
change to them, so go ahead with them. Read this file again before each T chunk in case he has.

**What is there now** (read at v1.369):
- Tartana 31,108 triangles at rest and 33,634 under sail, in 13 parts. Leudo 31,220 and 33,650, in 11 parts. Flat colours, no pictures. They were
  made on 11 Dec by `tools/kit/props/boats_sail.py`; notes in `tools/kit/props/BOATS.md`.
- The deck has fixed goods painted into the model: barrels and sacks on the leudo, crates of fish on the tartana. They are there even when the boat
  is empty, beside the real load that `_show_cargo` draws.
- A **fishing tartana** goes out and home with its sail rolled up, and nobody aboard.
- A **route boat** has its sail up at sea and rolled up at a berth, but it changes in one jump. **Outpost boats and the trading ship keep
  their sail up even when they are tied up.** Sails, tiller and rudder never move.
- The ropes are 1 to 2 cm thick, so they shimmer or vanish from the height Adam plays at.

- [x] v1.399 **T1 · A new tartana and a new leudo, lighter and better looking** (needs F3's boat pieces done)
  - **THE HULLS ARE APPROVED by Adam, 25 Dec, 12:06 am: "approved, and agree. Pop them in to the repo build list".** He judged them from
    `docs/mockups/big-boats/1-old-left-approved-new-right-MAIN.jpg`: left the boats in the game now, right the new hulls as they stood on the side branch at
    10:38 pm (`651d47d`), with the gozzo beside them. Drawn in Blender, not in the game. The hulls and painted sheets of `f570a9a` still match it.
    **Keep the shapes, the wood and worn paint, the deck gear and the colours of that picture.** No new design of the hulls: finish, check, publish.
  - **The colours are part of what he approved, and `big_boats.json` has others.** There the leudo gets a nearly black hull with a cream rail, and the tartana
    a white hull with bright blue trim. Every leudo would wear that, and every tartana that does not fish, because those boats are given no colours of their own.
    Change `colours` to the ones in the picture (`COL` in `tools/kit/props/big_boats/view.py`): tartana hull [0.20, 0.42, 0.52], trim [0.92, 0.88, 0.78]; leudo
    hull [0.86, 0.84, 0.78], trim [0.16, 0.36, 0.30], red inside as painted. Then make their little pictures in `icons.json` again. Fishing tartane go on
    taking their hull colour from the fishing boats' list (`hulls`, `trades.json`), as now.
  - **He agreed to this too:** the leudo's deck is bare unless it carries real cargo. The sails and ropes were not in the picture, so they are **not approved
    yet**. They must come up to the same standard, close up as well as from his usual height.
  - Do for them what H1 did for the gozzo. Start from `tools/kit/props/gozzo_new/` (shape, wood and paint, one baked sheet) and draw them as
    `gozzo_new.gd` does: painted planks with worn paint, wood grain, a stained waterline, real rope and iron, and canvas with seams, patches and a
    little weather. They must look like the same family of boats as the approved gozzo.
  - **Same size as they are drawn now.** Leudo as its model (19.2 m over all). Tartana **13.1 m over all**, Adam's own choice of 20 Dec. Build it at that
    true size, so that `boat_sizes.gd` works out a scale of 1, and so that people, rail, hatch, windlass and tiller are the right size for each other.
    Today the whole model is shrunk to 0.72, deck gear and all. Berths, buoys, depth and room stay as they are.
  - **They must be told apart at a glance from his usual height**, his complaint of 20 Dec. Tartana: a slim fishing boat, upright mast, nets and
    crates. Leudo: broad, a strongly rounded deck, the mast leaning forward, a big hatch and cargo. Two different sail colours are allowed
    (Claude's pick: pale canvas on the leudo, tan on the tartana).
  - **Only the real load on deck.** Take the painted-in barrels, sacks and fish away. The load comes from `_show_cargo` and the live catch: empty when
    empty. Measure the places in `cargo.json` again on the new decks.
  - **Lighter:** aim for under 10,000 triangles each with the rigging and sail, and no more than three parts drawn (boat, sail, people), with lighter
    versions for far off. Ropes: never thinner on screen than about one dot, and faded out with distance, so that they do not shimmer.
  - Mind the things that go by the model: material names for the hole in the sea (`sea.gd hull_shape`), `_hull_half` (not the yard, sail or
    bowsprit), the half-built tartana at the boatyard, the beached and moored versions, and the little pictures in `icons.json`.
  - One switch, on by default: Test tools "New big boats", `--oldbigboats`.
  - *Done when* there are pictures before and after of each, under sail and at a berth, close, from 40 m and from his usual height; one picture from the
    game with gozzo, tartana and leudo side by side, close, in which neither big boat looks poorer than the gozzo; and the numbers of triangles and parts,
    old and new.

- [x] v1.403 **T2 · They sail** (needs T1)
  - **The sail goes up and comes down.** Leaving: rolled up while it backs off its berth, then the long yard is hoisted and the sail opens. Arriving: it is
    gathered in before the berth. About 10 seconds each at normal speed. Never in one jump. **Tied up means rolled up**, for outpost boats and the
    trading ship too.
  - **The sail holds wind.** It fills, breathes slowly and flutters along its free edge. One wind for the whole game, in data, blowing the way the big
    waves run, so that sea and sails agree. The sail lies on the side away from the wind. When a turn takes the boat through the wind, it goes slack, flaps
    and fills on the other side in about 4 seconds. Heading close to the wind it is pulled in tight and flutters. It never fills backwards.
  - **The boat answers.** It leans a few degrees away from the wind, more when the sail is full, on top of riding the waves. It never leans at a berth.
  - **Somebody steers.** A man sits at the tiller, and man, tiller and rudder turn together with the boat's own turns. A second man handles the ropes: he
    hauls while the yard goes up and gathers the sail as it comes down. His hands really hold the rope, as the rower's hold the oars.
  - **A wake:** one flat strip of foam behind a moving tartana or leudo, short and soft, riding the waves and fading as it slows. Do it last, with its own
    switch. If it does not look right in two tries, leave it off. The larger sea work is not decided yet and may replace it.
  - **Drawing only.** No course, speed, hour, load or price changes.
  - **How** (a suggestion): sail, flutter and ropes bent on the graphics card, not the processor, as Adam's processor is old. The people as the walkers
    are drawn, few moments and blended. At faster game speeds nothing moves faster than looks natural: shorten it. On pause everything stops.
    Write it so that the sailing gozzo can use the same sail later, but **leave the sailing gozzo as it is** here. Its new hull is T4.
  - *Done when* there is a film of each boat leaving, turning through the wind and arriving, close and from his usual height; no boat is tied up with
    its sail set; and a check shows that sails, leaning and people change nothing in the rules.

- [x] v1.415, v1.419 **T3 · They work: the tartana's net and the leudo's cargo** (needs T2 and H2)
  - **The tartana fishes under sail.** In this way of fishing, called "a tartana" after the boat, one boat lay side-on to the wind with a large net stretched
    from two poles, one at the bow and one at the stern, and the wind on the sail pulled boat and net along (https://cris.unibo.it/handle/11585/153616).
    So: the poles go out, the net goes over the side, and the boat drifts slowly sideways, a few metres in all, with the net's lines tight. Then two men haul it
    in over the rail, hand over hand, the fish and tuna spill on the deck, and the crates fill as the catch number does. How the net was hauled is not in
    that source; two men by hand is Claude's pick. About 60 seconds for all of it. The drift must keep clear of other boats, piers and the shore.
  - **Who is aboard the fishing tartana** (Claude's pick, from Adam's rule for the gozzo): it is crewed by two families, so two men and two children, and
    the ones who carry its catch ashore are the ones who were aboard. The children do not fish. Nobody is in two places, as H1 checks.
  - **The leudo loads and unloads with its own mast.** The mast's lean was also used for loading and unloading, and wine went as barrels below deck and
    small barrels on it (https://sites.google.com/view/amicidelleudo/the-nuovo-aiuto-di-dio/the-leudi). At a berth: a rope from the mast lifts a barrel, or a
    sling of sacks, stone or timber, out of the hatch, swings it over the pier or quay, and sets it down. One man at the rope, one guiding the load. Loading is
    the same the other way round. The load on deck goes down or up as it does. A few lifts are enough, then they rest.
  - **On routes, founding trips and outposts:** two men on a tartana, three on a leudo and on the trading ship. They are only drawn, belong to no family
    and take no work from the town.
  - **Drawing only.** The catch, the hours, the loads and the coin stay as they are.
  - Up to **three** tries. If the net or the hoist is still not good, leave it off, keep T1 and T2, and give Adam the clip to judge.
  - *Done when* there is a clip of each, close and from his usual height, with rows of pictures beside it, and the checks of H1 (nobody in two places,
    the same fish) pass with tartane in the town.

- [x] v1.407 **T4 · The sailing gozzo gets the new gozzo's hull** (needs H1; comes last, after T3)
  - Adam, 24 Dec, 10:46 pm: "The sail is good, and we said a sail for trade routes, but its base model is now considerably worse than its counterpart".
    Claude described the fix below; Adam, 10:52 pm: "approved, add this to the repo runlist at the end please". Points marked (Claude's pick) were not
    in that description.
  - Picture, from his game: `docs/mockups/sailing-gozzo/1-new-and-old-side-by-side.jpg`. Left: the new rowing gozzo, approved. Right: the sailing gozzo, still
    on the old hull.
  - Where it is now: `gozzo_vela` (`tools/kit/props/boats_sail.py`, `gozzo_vela()`): the old hull with a mast, yard, sail and rudder. About 27,000 triangles
    with the sail rolled up, flat colours. Routes, founding trips, outposts and moored boats draw it (`model` in `routes.json`, `boats.json`, `outposts.json`).
  - **What to build:**
    1. **One hull for both boats:** the boat of `gozzo.res`, with its worn paint and wood grain, in place of the old hull. Do not change the rowing gozzo.
    2. **The mast, the long yard, the sail and the rudder with its tiller go on to it.** The sail keeps its shape: he likes it. The mast stands through the
       forward seat, which is in the same place on both hulls (`-0.44` in both scripts). The rudder must hang properly on the new stern.
    3. **Mast, yard, rudder and tiller get the same wood finish as the hull,** or they look plain against it. Ropes by T1's rule: never thinner on screen than about
       one dot, faded out with distance (Claude's pick).
    4. **Different colours, as the fishing boats have.** The game gives it none now, so every one is white and blue. Use the list the fishing boats use
       (`hulls` and `trim`, `trades.json`). A boat must not change colour when its sail goes up or down, or when it ties up (Claude's pick).
  - **Not in this chunk:** a crew aboard, and a sail that moves. The sail is up at sea and rolled up at a berth, as now. Build the rig so that T2's sail can go on it
    later. Its load, speed, courses and berths stay as they are. The net and the pulling up the beach (H2, P2) are not for this boat.
  - **Lighter:** aim for under 10,000 triangles with the rig (the new hull with its oars is about 7,000), with lighter versions for far off.
  - Mind the things that go by the model: the hole in the sea (`hull_key` and `hull_skin`), `_hull_half` (not the yard, sail, rudder or oars), the places for the load in
    `cargo.json` (they must sit on the new floor and seats), and the length of `gozzo_vela` in `kit_boats.json`: **`boat_sizes.gd` works out the tartana's size
    from it**, so the tartana must come out 13.1 m as before.
  - One switch, on by default: Test tools "New sailing gozzo", `--oldsailgozzo`.
  - Up to **three** tries.
  - *Done when* there are pictures before and after, with the sail up at sea, rolled up at a berth and on the beach, close, from 40 m and from his usual height; one
    picture with the rowing and the sailing gozzo side by side, as in his; one with three colours; no sea shows inside the hull; and the numbers of
    triangles, old and new.

- [x] v1.425 **T5 · A rope tossed on to a bollard** (Adam, 26 Dec, during the run; after H1 and P1)
  - Adam: "Afterwards, add in a rope toss onto the bollard things at either the quay or harbour or pier, your choose. Just lock one boat typr for ot the moment and
    do a round one."
  - So: **one boat, one place, one round**, then into the game for him to try. No second round before he has answered.
  - Claude's pick: the **fishing gozzo** that has its berth at a **quay**, because the stone bollards stand there and its man and child are aboard already. It comes in
    with its bow to the quay. A few metres off the man leaves the oars, goes to the bow, takes up a coil with a loop in its end, and tosses it over the bollard. The
    loop falls over the stone and settles, he pulls the boat in the last bit hand over hand, and makes the rope fast. That rope is then the mooring rope.
  - The boat is home at the same second as now, so nothing in the town's trade changes. In the morning he lifts the loop off, or the rope just goes, whichever is
    simple. A berth with no bollard in reach stays as it is. Only at the normal speed, when it can be seen; faster than that it ties up as now.
  - Movement made the way the net and the pulling-up were (H2, P2). One switch in Test tools, on by default. A real loop round the bollard at rest.
  - *Done when* a short film from close by and one from 40 m show it, hands on the rope, the loop round the stone, no jump where the thrown rope becomes the mooring rope,
    and a counted day shows nobody in two places.

**For all four:** each is its own version, so that each can be rolled back alone. The late save, and a town with a tartana and a leudo at sea, must be
within the speed rule above, old and new taking turns. Adam judges looks from pictures and film: put them in the handoff with one tick-box question each.
For T1 ask about the sails, the ropes and how the boats look in the game, not about the hulls again.

## Part W: starting a harbour build before the materials are in (added 24 Dec, during the run)
- [x] v1.393 **W1 · Commit a quay, pier or breakwater when short of materials, and have them delivered as they turn up** (Adam, 24 Dec,
  11:16 pm). His words: "if dont have enough materials to build big harbour items, eg quay/pier, can commit and have materials
  delivered as available (just like manor lords does castles, but in this case teh quay)".
  - Today all three take the whole price at once and refuse when short (`check` in `scripts/quay_tool.gd`; the pier and breakwater
    tests in `scripts/field/field_harbour.gd`). `deliver` in `scripts/founding.gd` already takes stone to a site a little each day.
  - When he commits one that is short, it stays as a marked-out site. Materials are carried to it as the town gets them, the way
    other goods are carried. It goes up bit by bit as they arrive, clicking it says what it still wants, and it works once complete.
  - Claude's picks, each easy to change: with enough in store it builds at once, as now. Only materials (stone, wood) can be short;
    coin is paid on committing, as now. Houses and upgrades get stone first, and the site takes what is left. Taking an unfinished
    one away gives back the usual share of what was actually put in.
  - Check: start each of the three with too little, and see it fill up over the days and then work.

## Part R: the Logistics button (added 24 Dec, during the run)

- [x] v1.395 **R1 · A Logistics button, and steps made into ramps so carts can use them** (Adam, 24 Dec, 11:46 pm: "need new button down
  bottom, logistics ... just 1 button for now, click on this button then steps and can change those stairs to a ramp", "so cart
  can go up it").
  - Picture: `docs/mockups/ramp-button/1-steps-he-means.png` (his example: the flights of steps from the quay up to the piazza).
  - A new **Logistics** button in the bottom tool bar. Inside it, one button for now: steps to ramp. Pick it, click a flight of
    public steps (quay steps, a stepped lane), and that flight becomes a ramp. Not a house's doorstep or the stair to its own door.
  - **How steep** (Adam, 25 Dec: make it longer so it "isn't excessively steep", if that does nothing "stupid with the graphics or
    the functionality"; he left the call to Claude). Today quay steps rise 0.19 m in 0.34 m (about 1 in 1.8, narrow ones 1 in
    1.3) and carts stop above `cart_grade` 0.2 (1 in 5). Claude's call, both limits in data:
    - Where there is room, the ramp is made longer than the steps and climbs 1 in 5. Carts then need no special rule.
    - Where there is less room, as long as fits but never steeper than 1 in 4. Carts may use these ramps too (an exception to
      `cart_grade` for ramps made with this tool only).
    - Where even 1 in 4 does not fit, the tool says why ("No room for a ramp here") and the steps stay.
    - On a quay the flight runs straight out from the land (`_flight_at`, `scripts/quay_tool.gd`), and 5 m straight out will not fit
      many quays. So turn it: a small level landing at the top, then down along the back wall, whichever way has room.
    - On a stepped lane the ramp keeps the lane's line and slope (longer would mean moving the lane and its houses: no). The
      same 1 in 4 limit.
  - Nothing daft (his condition): the ramp stays on the paving; covers no mooring, berth, bollard, door, other steps, lane or
    building; leaves at least 1.2 m of paving beside it (a narrower ramp if need be, still wide enough for a cart); has a wall
    under its open side, with no flicker against the paving; nobody walks through its side or off it; doors on a ramped lane
    still meet the ground; turning it back gives the same steps.
  - Claude's picks, for him to change: clicking a ramp with the tool turns it back into steps; no cost for now; kept in the save.
  - *Done when* the flights in his picture become ramps and go back (or the refusal says why); a cart takes such a ramp where the
    steps stopped it; rule tests cover 1 in 5, 1 in 4 and refused; there are before and after pictures by day, from above and
    from the water; and the handoff says how many flights on a late save convert and how many are refused.

- [x] v1.405, v1.408, v1.412, v1.414 **R2 · A ramp may end on open ground or a path, not only on a quay** (Adam, 25 Dec, playing R1: "A ramp doesn't need a key floor at
  its base. I'll often use it onto a key floor, but not always. Sometimes I'll just use it on to ground or a path, as in this image.")
  - Picture: `docs/mockups/ramp-button/2-ramp-to-open-ground.webp`: a flight from a piazza down to bare ground, with a paved way arriving at its
    foot. R1 refuses every such flight: "These steps lead down to open ground, where no cart goes. A ramp needs a quay at its foot."
  - Wanted: such a flight becomes a ramp like any other, on bare ground, on a lane, on a path or on paving that only touches part of its
    foot. That message goes.
  - The rest of R1 stays: 1 in 5 where there is room, never steeper than 1 in 4, else the tool says why; turning it back gives the same steps;
    kept in the save; nothing daft. On open ground the foot meets the ground **as it lies there**, also where it slopes: no gap, no step up,
    no foot buried in the ground; walls under its open sides down to the ground.
  - Claude's picks, for him to change: people use it at once. Carts use it as soon as a lane, a path or paving that carts may use reaches its foot; until then the tool
    says so in plain words and makes the ramp all the same. Drawing a lane to its foot joins the two.
  - *Done when* the flight in his picture becomes a ramp and goes back; the same on bare sloping ground, at a lane, and at a quay (as before); a cart takes
    one whose foot a lane reaches; people walk on it and not through it; rule tests cover each; pictures before and after by day.

## Part Z: finish

- [x] **Z1 · Checks and handoff** (done 26 Dec 2026: `claude/handoff-2026-12-26-plots-checks-cliffs-run.md`)
  - The full rule tests, the scripted game his way and the old way, the ten stories, the picture check on a late save, and a late save in real
    frames (`--playtimes`). Speed: v1.339 against the last version, taking turns.
  - `claude/handoff-<date>-plots-checks-cliffs-run.md`, in plain words. Adam is not a developer. In it:
    1. The version he should see, and the five things to look at first, with where to find them.
    2. What was done, part done and skipped, with why.
    3. What got worse.
    4. Every "Claude's pick", with the two drawn-plots answers he never gave at the top.
    5. How to turn off or roll back each part.
    6. **One speed check for his PC**: the exact steps, a few at most. His PC has not been timed since the new
       stone, cliffs, quay and people went in.
    7. Questions as tick boxes, with a picture beside each. He answers them in chat, so number them and keep them short.
  - Update `godot/README.md`, `PROGRESS.md`, `DESIGN.md` and `claude/README.md`.

## Part U: added late on 24 Dec (part of this run since 25 Dec, after Z1)
- [x] v1.392 **U1 · Game speed: pause, 1x, 5x and 10x** (Adam, 24 Dec, 11:09 pm). Buttons on the game screen, in easy reach, showing which is on.
  Pause stops time; 1x is today's normal speed; 5x and 10x run the whole game that much faster, with people, boats, carts and the rules
  keeping step (the same town after the same number of days at any speed).
  **Build on what is there** (Claude, read in the code at v1.372): the menu button "Families arrive: slow / fast / fastest / paused"
  already sets the speed of the game's clock, at 1x, 4x, 10x and stopped (`arrivals.speeds` in `data/play.json`; "fastest" shows only
  with Real carrying on). So this is mostly clear buttons for it in place of that misleading label, with 5x in place of 4x.
  **It should manage 10x** (Adam, 24 Dec, 11:10 pm): time it on a late save, and if it falls short, mend what holds it back, not only
  report it.
- [x] v1.382 **U2 · A palm grows up through a boat on the beach** (Adam, 24 Dec, 11:19 pm; seen at Porto Vecchio, v1.372). Palms are put
  outside the piazzas and by docks (`_palms` in `scripts/island_trees.gd`) and boats' places on the beach are chosen in `beach` in
  `scripts/mooring.gd`. Neither looks out for the other. Keep trees and boats' places clear of each other, for any tree.
- [x] v1.383 **U3 · The lamps beside house doors light the ground at night, like the kiln's fire does** (Adam, 24 Dec, 11:19 pm). Today the
  door lamp (`walllamp`, placed by `scripts/facade.gd`) only glows. Lamp lights are made once, at the start (`_lamp_lights` in
  `scripts/main.gd`), and only for lamps recorded with `Props.lamp_at`, which the door lamp is not. Lamps on houses built later
  need theirs when they are built. Real lights cost speed: time old against new as the run rules say (cloud times are not his),
  and if it costs over about 5% of a frame, make it cheaper (only lamps near the camera, or a painted pool of light).

## Part V: looks, sea and speed (added 25 Dec, after Z1)
Adam, 25 Dec, 12:19 to 12:25 am, on the open questions put to him in chat: windows at night: "rooms inside"; the sea: "go with your choices please"; the
looks and speed ideas in Claude's report of 24 Dec: "approve all of these". The reports are not in the repo, so what matters is written here.

**For all of Part V**
- **His PC will not be on reliably for some days. Never wait for it, and never ask for a timing in the middle.** Build everything in the cloud. Time old and new
  taking turns there, only to see whether a new version does more work; never report those times as his. Write **one** speed check for him in the handoff, a few steps,
  with one line for each switch below, so that a single visit settles which looks stay on.
- **V6, V7, V8 and V9 are PARKED** (Adam, 25 Dec, 1:58 pm: skip them for now, "if not yet started"). Do not start them, and take them out of any queue of helpers. A brief that is
  written but not yet worked on does not count as started. If real work on one had already begun when you read this, finish that one and say so in the handoff.
- V1 to V3 come first: they win back time that the looks then spend.
- Each look has one switch in Test tools, on by default, and pictures old beside new: his usual height (100 to 150 m), 40 m, and **a low view along the
  waterfront**, morning, midday, evening and night where it matters. Up to three tries each, unless it says otherwise. One version each.
- Drawing only. No rule, price, load or hour changes.

- [x] v1.398 **V1 · Mipmaps, and pictures packed for the graphics card.** 69 pictures used in 3D still have `mipmaps/generate=false` (35 in `textures/`, 34 in `kit/props`,
  counted at v1.374; the 21 in `ui/` stay as they are): cobbles, brick, plaster, painted wood, quay stone, shingle, setts, well paving. Switch them on. `noise.png` is
  shared by land, stone, sky, cliffs and sea, and averages worked out from it may shift: look before and after. Then pack what is only seen in 3D for the card
  (`compress/mode=2`; normal maps as normal maps): 53 of 350 are now. Compare smooth plaster close up, and leave out what gets worse. The rule in
  `claude/engine-facts.md` against packing was for the browser download, which is gone: change it.
- [x] v1.411 **V2 · Less painting where it cannot be seen.** (a) The soft corner shade (SSAO) fades out as he zooms out and is switched off once it cannot show; fade it by hand
  first, or it goes with a jump. (b) Try a copy without `discard` in the sea, ground and paving, timed; if little changes, leave it and say so. (c) Look for hidden work: the
  sky's light picture made again whenever the sun moves; the sea floor and the ground under the sea painted and then covered.
- [x] v1.400 **V3 · Shorter freezes.** A mark for each town that says something changed there, so that only that town is drawn again. Then cut the longest single step into
  pieces. The picture check (`tools/run/redraw_check.sh`) must find no old picture left standing.
- [x] v1.410, v1.416 **V4 · Sun shadows that follow the zoom.** They end 110 m from the camera, so from his height most of the town has none. The reach grows as he zooms out and shrinks as he
  comes in; close shadows stay as sharp as now. No visible jump.
- [x] v1.424 **V5 · Cloud shadows.** Large soft patches drifting slowly over land, roofs, trees **and** sea with the one wind (T2's; V7 is parked), the same patch across all of them. Gentle; none at night.
- [-] PARKED **V6 · Shade that takes some colour from the sky.** Shade facing the sky a little cooler, undersides a little warmer. He found the midday shade too purple on 20 Dec, so keep
  it slight. Put two strengths side by side in the handoff; the weaker one is on.
  **On 25 Dec he asked for shade "without bringing back the blue tint" (D8).** So start from D8 and measure the shaded walls of the piazza: if even the weaker strength
  makes them bluer than D8 does, leave V6 off and show both in the handoff for him to choose.
- [-] PARKED **V7 · One wind.** Washing, awnings, trees and vines move gently, bent on the graphics card (his processor is old), all by one wind in data, the one T2's sails use.
  Trunks, pegs and stems stay put, and nothing sways in step.
- [-] PARKED **V8 · Chimney smoke and gulls.** Thin smoke from some chimneys at mealtimes, leaning with the wind. A few gulls over the harbour, not in a flock that repeats.
- [-] PARKED **V9 · Painted decoration.** Painted window frames, corner stones and a false window here and there, flat on the plaster, as on the Ligurian coast. Only on some
  prosperous painted houses, never on bare stone, with calm wall left between. The wall already knows where its windows are (the fitted stains use it).
- [x] v1.417 **V10 · Houses meet the ground softly**, with the dirt, weeds and tufts that Level 1 houses have at their foot. Not Godot's "proximity fade": it makes walls
  see-through to the card.
  - **It has a target picture since 26 Dec, 1:56 am: `docs/mockups/house-foot/1-left-now-right-target-MAIN.jpg`.** Left: the game. Right: what Adam wants. He had Gemini change a mock-up of
    Claude's: "I feel like the lines were too dark on the image that you mocked up. [...] This is much closer to the target. Well, actually, I guess this is the target." If a helper is on V10
    already, hand it this now.
  - **The dark at the join is what he marked down, so get that right first.** Measured on his picture: right where wall and ground meet they are 25 to 45% darker than without it, never more than
    half. It fades out softly within about 20 to 30 cm, up the wall and out over the ground, is uneven, and has no hard edge. From his usual height it is a thin soft shade, never a drawn line.
  - Row by row: **1** a paved lane between plastered houses: a low, uneven stain of damp and dirt on the plaster, a few blades of grass in a corner, dirt in the joints beside the wall; the paving
    itself as it is. **2** a yard: the flat plain sand becomes earth and fine gravel, in sun and in shade, with more pebbles along the walls and one or two weeds in the corners. **3** a stone base
    on a slope: pale grass tufts singly or in twos, small flat loose stones, darker soil at the wall. **4** the seafront from his usual height: hardly more than the soft shade.
  - So it is for plastered walls, honey-stone bases and the bare ground of yards alike. Nothing in front of doors, on steps or on quays.
  - *Done when* a sheet shows the game's own four such places beside his picture, in sun and in shade. Show it to him, but do not wait for his answer (see "Show Adam the first try").
- [x] v1.409 **V11 · Windows at night: rooms inside.** He chose "Rooms inside" from the mock-up in `docs/mockups/windows-at-night/` (`poster.jpg` shows it). Up to **three** tries.
  - **Start it now, beside the jobs in hand** (Adam, 26 Dec, 2:33 am: "yes, please, if V11 can be added safely"). Its brief put it in V10's working copy (`wt/walls`), so it was waiting for V10: give
    it one of its own, from the newest `godot-v1`. It meets V2 only in `_apply_time()` in `main.gd`, in other lines.
  1. First, windows light and go dark at their own times: some never lit, families to bed at different hours, a few warm shades. Seeded from the house.
  2. Then a room behind the glass of lit windows and shop fronts ("interior mapping"): walls, floor, ceiling and one flat layer of furniture that shift as he moves. The six rooms are
     there as pictures with their places in `atlas.json`; `mockup-town.js.txt` has the shader. Kitchen, bedroom and parlour for homes, by wealth; fisher's room for fishing houses;
     osteria for the osteria; dining room for prosperous homes. Black gaps in the pictures (under the bed, a corner of the osteria) need filling in. A gramophone,
     armchairs and hanging electric lamps may be too modern for the game's time: replace them if so.
  3. By day the glass stays dark, with only a hint of the room close up. Nothing drawn beyond the distance where it can be seen.
  4. The soft glow the mock-up has on sills and paving is part of what he liked. It goes with U3's lamps: do not light the same ground twice.
- [x] v1.413 **V12 · Sea, first part: repairs.** (`shaders/water.gdshader`, `data/water.json`; read at v1.346, so check the places again.)
  1. The cream flecks go: `sea3.sparkle` makes them, they are added to EMISSION, and they shine even in shade. In their place small round glints, only where the sun falls.
  2. Darker sand under the shallows: they look yellow at Cala and milky at Porto Vecchio. Target: `docs/reference/cala-sea-target.jpg`.
     Here only the shared sand and Porto Vecchio; Cala's sand gets its final colour in V12b, together with the stones and the net.
  3. The dark blobs on Giannutri and Palmaria go (`rock_relief`, `rock_steep`).
  4. More mirror: `gloss` 0.15, towards 0.35. Soften the mirrored clouds in the same change, or grey smears appear.
  5. Keep: Cala's run from sand to turquoise to blue, the small ripples of v1.314, and how boats and piers sit in the water. Do not make the water clearer with real-life
     numbers: in a test Cala went emerald green. No single flat colour for the far floor: it wipes out the boulders.
- [x] v1.418 **V12b · Sea, the floor at Cala: dark stones, the net of light, and depth.** Straight after V12. Up to **three** tries. (Adam, 25 Dec, 12:30 to 12:44 am.)
  - **His words, on his target picture:** "I like the under water stones and their darker colour, and I've added Red to show the water effects." Then: "It also somehow
    looks more 3 dimensional."
  - **Look at these first, at full size:** `docs/reference/cala-sea-target.jpg` (the target, clean), `docs/reference/cala-sea-floor-key.jpg` (the target enlarged, with the
    letters used below, beside the game), `docs/reference/cala-sea-marked-2026-12-25.jpg` (his marks: the red is the net of sunlight on the bottom; and the game from 66, 100 and 150 m).
  - **The goal in one sentence.** Clear water over a floor that has a shape: big dark beds of stone, a winding lane of pale sand between them, sunlight moving over the sand in a
    net, and the surface plainly floating above it all.
  - **What must be seen, the most important first**
    1. **A, dark beds.** Boulders and weed gathered in large, joined-up dark shapes, 5 to 15 m across, with soft uneven edges. Not single stones spread evenly. Deep blue-green, nearly
       black in the gaps, and only the tops catch some yellow-green light. About 40% of the target's shallows is dark floor.
    2. **B, the sand lane.** Pale, calm, turquoise, with hardly a stone in it. The dark beds only read because this is plain. It is also the way in for the gozzi.
    3. **C, the net.** Rounded cells with soft, fairly wide lines, brightest where the lines meet, and darker round middles. A gozzo is six or seven cells long. Strong on sand in
       1 to 3 m of water, wider and fainter with depth, only a hint of it over dark stone, gone in the deep. It drifts and changes shape slowly. It never slides along as one sheet.
    4. **D, stones with a body.** Mixed sizes: many of 0.5 to 2 m, and a few single ones of 4 to 6 m. Each has a sunlit side, a dark side and a shadow on the floor beside it.
    5. **E, depth.** The same stones get bluer, dimmer and softer the deeper they lie, until the blue takes them. That shows the bottom sloping away.
    6. **F and G, two layers.** The boat's shadow lies on the floor, away from the hull. Ripples and glints lie on the surface. The two must never look like one picture.
  - **Measured on the pictures** (brightness 0 to 255 = 0.21 red + 0.72 green + 0.07 blue, middle value of each patch; the game at 66 m, v1.346, midday). The target was made by an
    image generator, so aim for the relations between the numbers and not for each number:

    | | target | game |
    |---|---|---|
    | sand lane | 118 to 121, colour (36 to 53, 141, 135) | 159 to 167, colour (127 to 162, 173, 122) |
    | stone beds, against the sand | 0.55 to 0.8 of it | about 0.85 of it |
    | the darkest gaps between stones | 0.4 to 0.5 of the sand | only one thin dark line along an edge of a stone |
    | one big boulder | lit top about 2.4 times its dark side | the top is as bright as the sand, so it hardly stands out |
    | bright lines of the net (95th percentile), against the sand | about 1.35 times | about 1.2 times |
  - **Why ours falls short** (read at v1.374; look again, the places may have moved)
    1. **Too few stones where he looks.** On 22 Dec he said Cala had too many rocks and that it looked as if no gozzo could land. `tools/sea/cala_floor.py` then thinned the boulders everywhere
       (`crowd * 0.7`) and cleared the floor in front of the beach (`clear` in `data/sea_rocks.json`: 34 m round (80, 62)). Inside that circle about 4% of the floor between 0.5 and
       6 m deep has stone on it.
    2. **The stones are hardly darker than the sand.** In `cala_floor_c.png` they are only about 24% darker (95 against 126). At 3 m about half of that is lost again in the water
       (`sea1.absorb`, green 0.16). So choose the stone colour by what reaches the screen, not by how the picture looks. The soft dark at their feet (`ao`) stops at 0.7 of full
       light, and is weaker still round K1's rocks.
    3. **The sand is too bright and too yellow** (`sea2.bright` 1.2, the `pale` and `base` colours in the script). That leaves the net no room to be brighter.
    4. **The net is drawn with the foam picture** (`foam_lace.png`), so its cells have straight sides and thin lines. And from his height the true-size net is not there at all:
       `caustic_fade` ends it where the camera is about 80 m off (worked out for a screen 1080 dots high), and one 3.5 times larger takes over.
    5. **No stone throws a shadow.** The shader lights their slopes, but only boats cast a shadow on the floor.
  - **How** (Claude's suggestions; anything that looks better and costs no more is welcome)
    1. **The floor picture first.** Give the script its own places for the beds and the lane. One bed on each side of the way in: for example round
       (104, 50), in 2 to 6 m of water, and round (62, 97), in 2.5 to 7 m, where the stones already there can be gathered and darkened. Then a deeper, looser row further out. Grow each bed as one shape with ragged edges, then fill it: big stones first, small ones between and at the edges, weed in the gaps.
    2. **A real net.** A small script (`tools/sea/caustics.py`) that sends parallel sunlight through a rippled surface on to a flat floor and collects where it lands, made to repeat without a
       seam. Two copies moving different ways, taking the darker of the two at each dot, make it change shape. Give it mipmaps, and let the true size stay for as long as a cell
       covers about 5 dots of the screen.
    3. **Shade, in this order.** First the painted kind: the gaps and the feet of the stones go down to about 0.35. Then shadows that follow the sun: the script works out from the height
       picture how high the stones stand in 8 directions round each dot, and the shader compares that with the height of the sun, in one or two lookups. Not a march towards the sun for every
       dot. If the moving shadows are not right in two tries, keep the painted shade.
    4. **Colours last**, on screen, in the water, after D8 and V12.
  - **Traps**
    - Do **not** change `clear` or `open` in `data/sea_rocks.json`. The rocks that stick out of the water use them too, and he does not want those back. This job is only about stones under the water.
    - **It must still look as if a gozzo can land.** Sand all the way from the landing beach (about (80, 62)) out to the open sea, at least 12 m wide, and K1's open way (30°, 12 m to each side) left
      clear. Every new stone's top is at least 1.2 m under the surface, and looks it: blue-green, no foam, no wet ring.
    - Looks only. Depths, berths, boat ways and where things can be built stay exactly as they are. Stones cleared for a pier or a quay (`sea2_cut`) still go.
    - Do not make the water clearer to show the stones: with real-life numbers Cala went emerald green. Keep the run from sand to turquoise to blue.
    - The sand picture repeats every 4 m and shows as a weave, and he has complained of cross-hatching. Break it up.
    - By the pier the pale water ends in one smooth curve (upper left of the game's half of the key picture). Find out why, and end it raggedly.
    - The dark ring round the rocks that stand out of the water was taken away on purpose on 22 Dec. Leave it away: the dark belongs between the stones of a bed.
    - Twinkling dots when the camera moves. Check a slow flight from 40 to 150 m.
  - **Speed.** No more picture lookups in the sea than before this job, counted in the cloud. There is one saving to pay with: the two larger nets are looked up (four lookups) even where their
    share is nothing.
  - **Check it like this.** Cala at midday from (76, 0, 72) yaw 112 pitch -52 at 66 m, and from (78, 0, 78) yaw 100 pitch -48 at 100 and 150 m, as in his picture; one lower view like the
    target's; and 8 am and 5 pm at 66 m. Put the target and the new picture side by side at the same boat length. Then let a fresh helper, who has not seen the work, answer from the pictures alone:
    Can you point to the dark beds and the lane between them? Where would a gozzo land? Which stone is deepest? Where is the sun? Is the net on the bottom or on the surface? If one answer
    is wrong or unsure, that is what the next try is about.
  - *Done when* the helper answers all five rightly at 66 and 100 m; the beds are 0.55 to 0.8 of the sand's brightness, and the gaps about half; the net can be seen moving in a clip of 10 seconds from 100 m
    (`docs/progress/`); a pier built over a bed leaves no stone through its deck; and there are pictures old, new and target in one row. One switch in Test tools, "Sea floor at Cala: dark
    beds", with v1.374's floor behind it.
  - **Honest limit:** about three quarters of the target from his usual height. The rest is painted light that a moving picture will not match. The net and the shadows are the likeliest to need the extra tries.
    The movement has to be judged by Adam on his PC.
- [x] v1.422, v1.423 **V13 · Sea, second part: waves and foam.** Lighter crests and darker dips, so that the swell reads from 100 m. Foam as broken lace in patches of 1 to 5 m, not solid white: about 14% solid in
  his target, up to 39% now. Foam round rocks arrives with a wave instead of switching on. Every island gets a floor picture with boulders and weed, made V12b's way (dark beds with lanes of sand, sand in front of every landing beach). **Calmer open sea** (Claude's pick; Adam left it to
  Claude): about 1.2 m from dip to crest on an ordinary day, about 2 m now, off this coast usually about 0.6 m. The boats must still bob. The old height is one number away.
- [x] v1.427 **V14 · Sea, third part: a living shore.** Up to **three** tries. Waves that turn to face the beach, break in short stretches with gaps and run up it; the wet band on sand and rock moves with
  them; calmer water in coves, behind headlands and behind breakwalls and quays built in play. The islands' ground never changes shape, so depth, distance and direction to the shore can be made
  once and stored in one picture (War Thunder's way). Wakes behind boats as flat strips of foam, one kind for all boats, in place of T2's if this is better.

## Part X: approved mock-ups (added 25 Dec, during the run)
Adam saw these as pictures made in a private copy of v1.374 and answered in chat on 25 Dec. Pictures and working code: `docs/mockups/approved-25-dec/`.

**For all of Part X**
- **The code in `code/` is a mock-up that draws the right picture, not finished work.** It was read against v1.374, no rule test has been run on it and it was never timed.
  Take from it the shapes, sizes, colours and the way it is worked out; write it properly where it belongs, numbers in `data/`. `hooks.diff.txt` shows where it was hung in.
  Copy nothing from it that only served the pictures (`lift`, `kinds`, `--stepmock`, `ghost` test prints). The files end in `.txt` so that Godot leaves them alone.
- One switch in Test tools for each, on by default, and one version each. Up to three tries. The new pictures should match the MAIN ones; the light has changed since (D8), so judge
  shape, stone and density, not the exact shade.
- Drawing only, unless it says so. The speed rules of Part V count here too: no more draw calls than now for steps (batch them, as `put` in `_draw_steps` does today), and old and new
  timed taking turns.

- [x] v1.396 **X1 · Outside stairs: a mix of plain ones and new ones with an aged iron rail**
  - Adam, choosing from three: "Mix 1 and 2 but can you make the iron rail colour just a little lighter? And or a little aged or rusted with a bit of patina".
    Picture: `1-stairs-and-low-step-MAIN.jpg` (top left: a plain one on the left, a railed one on the right; bottom right: the rail).
  - 1 is today's shape in honey stone, as D7 has made it. 2 is new: worn slabs a little proud of a solid stone side, the stone running into the house wall, no seams between steps, and a rail
    on the open side and across the closed end of the landing.
  - Which house gets which (Claude's pick): by the house's own seed, about half and half, never changing for that house; a door more than 1.7 m up always has the rail; none under 0.8 m.
  - The rail: no longer the kit's black (0.07). A weathered grey about 0.29, a paler bloom here and there, and rust in soft patches, not all over (`rail_iron_mock.gdshader.txt`). Only these
    rails: balconies stay as they are.
  - Which way the stairs go down, their length and the pots on them stay as now.
  - Code: `door_steps_mock.gd.txt`, mode 4, `n_high` branch.
  - *Done when* a hillside street shows both kinds, no step or rail goes through a lane, a neighbour's door, a window or a drainpipe, and there are pictures from 5 m, 15 m and his usual height.
- [x] v1.397 **X2 · The low step at a door faces the lane**
  - He marked the old one down ("not of the polish of a AAA game"): a block 1.3 m wide with a step off to one side, along the wall. The new one: one to three rows of worn slabs in the house's
    honey stone, facing the lane and wrapping round both ends, for doors up to 0.62 m above it. Higher doors are X1. Adam: "Yes, but no pots for now", so **no pots on these steps**.
    Doors level with the lane (under 0.05 m) stay exactly as they are, pots too.
  - Picture: same sheet, top right. Code: same file, the `low` branch.
  - It stands out up to about 1.1 m from the wall. Check that it does not block a narrow lane, that a neighbour's step does not run into it, and that people going in and out
    walk up it and not through it (**not checked in the mock-up**).
  - *Done when* a sloping lane has them at every low door with none of the old kind left, and somebody is seen going up one.
- [x] v1.402 **X3 · Real hill plants in place of the spiky clumps**
  - Adam on the first picture: "Yes, but fewer plants". `2-plants-MAIN.jpg` is the thinner one: **about as many plants as today** on the main island (11,137 against 10,943 at v1.374; the first
    picture had about 18,300). Do not go above that.
  - Mastic, myrtle, rock rose, rosemary, tree spurge and broom as leaf pictures on a few cards, straw-coloured oat grass, everlasting, thyme, small weeds, and an agave now and then (about 1 bush in 20). The
    same kinds grow together, smaller ones at the feet of some. **45 in 100 of today's bush places are left empty**, because a new bush is bigger.
  - Triangles for each plant, today against new: bush 239 and 112, scrub 242 and 24, weed 30 and 7, tuft 39 and 9. Leaves with holes cost painting instead, and bushes and scrub now cast a
    shadow: far ones need not. Mipmaps on, and the edge kept from thinning out with distance.
  - The leaf picture is ours: drawn by `leaves.py.txt` into `hill_leaves_mock.png` (2048 px or less in the game, packed for the graphics card as in V1).
  - The grass blades, stones, trees, vines and lemon trees stay as they are. Code: `plants_mock.gd.txt` (`switch`, with `fewer` on) and `hill_leaves_mock.gdshader.txt`; it goes into `scripts/ground_cover.gd`,
    which D4 has changed since. Plants still keep off lanes, houses, plots and cliffs, and still go when something is built there. All islands.
  - V7 (one wind) is parked, so these stand still like today's bushes. Leave them ready to be moved by it later.
  - *Done when* the three views in the picture look like it on every island, none hangs in the air, and one line for its switch is in the speed check for his PC.
- [x] v1.401 **X4 · Clearer goods arrows** (needs P1)
  - Adam: "Yes, add to Code's list". `3-goods-arrows-MAIN.jpg`: today on the left, new on the right. What changes:
    1. Fish starts at the boat's landing place, not at the fisherman's house (`landings` in the live plan).
    2. Ways that nearly match (within 1.7 m) become one line, however many trips share it. Two directions on one way lie side by side; one alone keeps to the middle.
    3. Lines lie on the ground (stairs and paving too) and show through roofs only faintly (about 0.4), so that he can still follow them.
    4. A small head at each place the goods reach, a dot where they start, and the small marks spaced along the way without piling up. All of it grows a little with distance.
    5. Lines start and stop outside the buildings.
    6. The numbers over places, boats and carriers never cover each other: one that would is moved up. While the camera or a carrier moves they must glide, not jump (**the mock-up
       was only looked at in still pictures**).
    7. A small key for the colours: "The carry is: easy, long, hard". It belongs with the banner that names the good shown.
    8. The white line round a building in use is one clean line of a few pixels round its whole shape (stencil; `outline_mask_mock` and `outline_line_mock`), not patches on its roof.
  - Code: `track_new_mock.gd.txt`. Colours and what they mean stay. No trip, load or hour changes.
  - The test town had only three fish trips. **Adam's complaint was five or six lines fanning out over a piazza**: try it on the late save, with fish and with "food".
  - Where a line still makes a strange detour (in the picture it goes into the lane's mouth and back), that is the walking way itself: say in the handoff which ones are left after P1.
  - *Done when* `track_test.gd` and `live_arrows_test.gd` pass with the new rules in them, redrawing the arrows takes no longer than now on the late save, and there are pictures from the
    late save at 30 m, 60 m and 120 m.

## Part Y: Adam's feedback on v1.417 to v1.422 (added 26 Dec, during the run; before Z1's last round)
His answers came in a document and in the chat. "Great / agree - please do: 1 walls, 2 sea floor, 3 rocking, 5 soft cloth, 6 evening shades." Evening shadows (v1.410, v1.416): "Keep, looks good."
**One version each, for this whole part and for T5 and V14 too** (Adam, 26 Dec): "Anything that you're working on, please show me a version 1 before proceeding to version 2, because
I'll give you feedback and direction." So: build one version, put it in the game, show it in the chat with what is not right yet, go on with the next chunk. No second version before he has answered.

- [x] v1.426 **Y1 · Boats lie quieter at a berth** (his words: "what jumped out was how much the boat was rocking"; "Keen to start with what's easy for now")
  - Every boat rides the waves in full and leans 1.6 times as much as the water, tied up or not. A boat that is tied up (quay, pier, dock, buoy) gets a small share of that, and slower.
  - At sea nothing changes. It must come to rest without a jump as it ties up. The hoist's plank, men and load follow by themselves. Calm water behind breakwalls comes with V14.
- [x] v1.429 **Y2 · How long it takes to berth, and no fish before that** ("keep pier or dock as instant, aim for quay 9.5, ramp 16, beach 20 (regardless of steepness) > that gives incentive to build.
  Fish doesn't unload until boat berthed")
  - Seconds at the normal speed, from the bow touching or the boat arriving: pier and dock 0, quay 9.5, boat ramp 16, beach 20 whether steep or gentle.
  - The catch comes ashore that much later in the day: a rule of the town, not only a picture. So it holds at every game speed and for boats that are not looked at.
- [x] v1.431, v1.432, v1.433 **Y3 · The houses' foot, softer and uneven** (after v1.417; his picture is the target)
  - The damp at the wall is wider and fainter (20 to 40 cm), creeps higher in some places and fades out in others. Weeds, tufts of moss and small stones along the seam, not everywhere.
  - Where paving ends at the dirt: no hard straight edge; sand between the outer stones.
- [x] v1.430 **Y4 · The sea floor, with more depth** (after V14; "good, but not great ... I would love if it could be pushed a little further")
  - Deep stones lose their sharpness and colour with depth, shallow ones stay crisp. The two dark clumps less solid. The net of light in two or three sizes that move at their own pace, fading with depth and
    distance. The foam at rocks and quays ragged, not an even halo. A touch more sky at low angles.
- [x] v1.428 **Y5 · The open sea less like a soft cloth, and the camera above the water** (after V14)
  - Finer ripples and sharper crests from high up; whitecaps in gusts with calmer, darker patches between them; glints in short streaks, not dots.
  - The camera never dips under the surface.
- **Also answered in the chat, 26 Dec:** "Y1 V14 Walls look good - agree" (quiet boats, waves at the shore); "Berthing animations pass" (with the small wish that became Y8); level lines in Gorgona's rock: "looks fine, leave as is" (Y10).
- **His answers, 26 Dec, 4:07 pm:** the berthing times (Y2) and the houses' foot (Y3) are good. The edging stones wait: "not sure because I also want to do a review of roads and lanes and junction points" (his review;
  nothing is built for it before he says so). Godot 4.8 is something he wants to talk about, not a job. And "Build" for the boat ramp, the bollards and the water in a pause:
- [x] v1.436 **Y6 · A boat ramp like his picture, and new bollards** (one version)
  - His pictures (a stone ramp, made for this game by an image tool): irregular setts, low kerbs of big stones on both sides that follow the slope, sides of rough stone blocks, two timber runners with iron straps,
    a flat landing at the top with a stone bollard and an iron ring at each side, and the lower third dark, wet and green. A second picture has the hand winch and a coil of rope at the top.
  - Bollards like his third picture: a stone mushroom head, a waist worn by ropes, a square foot, some with a few turns of rope. On quays, ramps, and wherever the old ones stood.
  - Everything that works on a ramp today goes on working: the haul with the winch, the sea washing up it, its joining a piazza, lane or quay, the rope tossed on to a bollard.
- [x] v1.434 **Y7 · Water that stops in a pause** (one version)
  - In a pause the sea, foam, net of light and the sea on ramps stand still, and boats with them. No jump when the pause starts or ends.
- [x] v1.437 **Y8 · At a quay he fades from the boat to the quay** ("rather than that being a sharp disappear, reappear ... a very short fade out, fade in? I'm thinking half a second. But I wouldn't want that to add to the
  berthing time")
  - About half a second in all, inside the 9.5 seconds. The fish is ashore at the same second as before.
- [x] v1.439, v1.441 **Y9 · A test: the rope toss kept as bones instead of finished points** (Adam, 26 Dec, evening: "ok - test rope toss, allowed up to 2 iterations, then pass to me for comment please"; at most two tries, straight after Y8)
  - Why: a crew's movement is kept as where each of 5,700 points is at every moment, about 110 MB for all of them. How the bones turn, with the graphics card bending the body, could take under a tenth of that.
  - Only the man who tosses the rope. His hands stay on the rope, his clothes keep their folds as well as can be, and the timing does not change.
  - The game goes on using the old way. The new one is behind a start word, until Adam has seen both side by side and says so. The hauling, the net and the bigger boats' crews are not touched.
  - Done when: old and new from close by, side by side, as pictures and a clip, with memory and time a picture for both, are in front of Adam. Then stop.
  - **Adam, 26 Dec, late:** "Bollard approved / Fade ashore approved / Boat ramp approved / Actually, everything approved to put in game. I'll look at it in detail later". So the bones are on for this man (v1.441); second versions of anything wait for his closer look.
- [x] v1.438 **Y10 · Lower mountains on Gorgona** (Adam, 26 Dec, with a picture: "add to the end of the run list, reducing the height of these mountains. I want to keep them impassable, so you have to sail from one landing
  site or town site to the other, but the height that they currently are looks a little bit unrealistic or comical"; one version, last before Z1's handoff)
  - Now: the top is 93 m on an island only 163 m across. Capraia, more than twice as long, is 74 m, Palmaria 40 m.
  - Claude's pick: about half as high (45 to 50 m at the top), a broad, uneven back with several tops instead of one horn, steep rock at both feet. Not one height all along.
  - **Nobody can walk or cart across, anywhere.** A count must show it: no way by land between the two springs by the game's own rule (steeper than 1.2 m up per metre for 4 m), no lane, no carrier, no person on foot, and
    a second town is still founded by boat.
  - The two plains, the coast, the springs, the fishing places, woods and quarry rock stay where they are. Rock faces, plants, sea floor, waves and shadows fit the new ground.
  - Only Gorgona. The other islands' heights stay.
  - Done when: before and after from his own view, from low over the sea and from both plains, with the counts, are in front of Adam. The sheet also shows one lower and one higher shape as plain pictures, for him to choose
    from. Then stop.
- [x] v1.440 **Y13 · The winch turns without stopping** (Adam, 26 Dec, late: "Make winching animation continuous instead of spurts, but slow winching so it takes same time overall")
  - Only the boat ramp, coming home. The boat comes up in one even pull, the crank and the drum turn evenly, slower than now; from the bow touching until the fish is out it stays 16 s.
  - The child keeps hold of the boat and his feet do not slide. The beach keeps its heaves. The morning is not changed.
  - One version, then his word.
- [x] v1.435 **Y11 · No water inside a moving boat** (Adam, 26 Dec, with a picture: "the sailing gozzo has water in its inside"; a fault, at once)
  - Done when: boats of every kind under way, looked into from above, are dry; before and after pictures.
- [x] v1.435 **Y12 · Hovering the coin shows the sums** (Adam, 26 Dec: "Of those things you flagged, change only hover to see the sums"; at once)
  - Only the hover panel. Not: other words on the bar, the count of houses, or the rents.
  - Done when: the lines (rent, running the buildings, running the town, trade and the rest) add up to the change shown, by a count.
- Not in this part, as he has not answered on them: the hoist's sway and settling load, the leaning man, the plank through the pier's rope.

## Part K: Adam's answers to v1.441 (added 26 Dec, after the run had ended)
His answers came in the document "Things to judge" and in the chat. **One version of each, then his feedback** still holds. Order: K1 first ("Can you do that as a priority?"), the rest side by side.

- [x] v1.446 **K1 · The rope man gets solid legs and better trousers** ("In some places, he looks like his legs or arms are hollow"; "Give the rope man solid legs and betters trousers as one version for me to judge"). The toss only;
  the same man in the net throw, the hauling, the winch and the rowing follows after his feedback.
- [x] v1.442 **K2a · Small ones he ticked**: a pause also stops cloud shadows, plants, smoke and lamps; cloud shadows stronger; his words for the coin's sums; the fade ashore about one second.
- [x] v1.443 **K2b · Bigger boats**: the leudo rocks less at its berth and its men fade in; tartana and leudo toss a rope too.
- [x] v1.444 **K2c · Terrace walls**: the new look a little weaker and more blended into the hill.
- [x] v1.445 **K2d · Old switches**: groups L and Q go.
- [x] v1.452 **K3 · Goods arrows that move, and tell the truth** ("Please also check that all goods are now live, and that if I change the delivery destination of the good, the arrows are updated and are a true representation of
  where the goods are actually moving").
- [x] v1.450 **K4 · A quay built stone by stone** ("Please do your best version of 3 and then move ahead with it").
- [x] v1.447 **K5 · The boat ramp's top lip softer**, less straight, where it joins nothing.
- [ ] (**go**, Adam, 27 Dec: "Move game to Godot 4.8 yes". Asked as: once the jobs in hand are done. So after K7, KA3 and KA9, in one version of its own; then give him the steps of `docs/reports/godot-4.8.md`) **K6 · Godot 4.8** ("I'd like to move to that or investigate moving to that"): investigate and report first; the game moves only when he can install 4.8 on his PC.
- [x] v1.453, v1.458, v1.459 **K7 · Terraces built by the player, first job** ("Draw one wall at a time. The walls are all standard height, so it will level out uphill from the wall to that standard height and make things above it just flat. It could be for
  vines, lemons, olives ... even ... houses"; "the map would start empty without any terraces"). A terrace icon, contour lines over the ground, one wall drawn at a time. **Fertility is a later, separate job.**

Waiting for his photos, build nothing yet: stairs that cut into the next house; drawing; roads and lanes.

### From Adam's other chat (26 Dec, 10:39 pm). Nothing here is urgent: it must not disturb what is in hand
If you already have any of this from Adam himself, it is the same thing: do it once.
- [x] v1.448 **K8 · Rooms behind the windows from his two Gemini sheets** ("Use combo of these 2 gemini rooms images please"). One version, then his feedback.
- [x] v1.451 **KA1 · The soft foot at Level 1 stone houses too** (Adam: "Soft edge level 1 is a go"). On open ground they have their strip of dirt, stones and grass. Where a bare stone wall meets **paving** there is nothing: `soft_foot.gd`
  `draw()` gives a bare house an empty part, and `_foot_open()` stops the strip at paving. Give them what painted houses got in V10 and Y3: the soft shade at the join, dirt in the joints, a few weeds, a faint uneven damp on the stone.
  Not in front of doors, on steps or on quays. One version, then his feedback.
  **Start it only when no helper and no game run is waiting for memory or cores** (rule 3 of "Do not leave a job waiting").
- **The rooms, full size:** `docs/mockups/windows-at-night/gemini-rooms-1-plain.jpg` and `gemini-rooms-2-grand.jpg`, 2304 x 1728 each, for the rooms job in hand ("Use combo of these 2 gemini rooms images please").
  Seen while looking at them: the ceilings came back as stairs or floors in both (keep the game's); some bottles, wine racks, jars and small barrels hang in the air in the far layer; the grand sheet's leather booths, mirrored bar, electric lamps,
  green desk lamp and swivel chair are later than 1850; its dining room has a window with daylight in it; the plain sheet's floors have shadows of furniture painted in.
- **The daytime piazza picture in his Word document** (it stands there twice, without a note): he answered "Copy only edges and stairs, oh and roads - i don't love the current view of the dirt". So not its paving or walls. This is an
  answer for the photo faults, not a go to build them.

**Two more, both "go"** (Adam, 26 Dec, 10:45 pm: "yes please, do best of 4 tries". He was asked: "Do you want me to add two things to Code's list: this joins and dirt job, to start after the quay and boat ramp jobs, and clearing finished
copies off its disk?")
- [x] (26 Dec: seven finished copies removed, all of it on GitHub first; about 17 GB free, it was 0.9; the rest go as their jobs end) **KA2 · go · Finished copies off the disk** (Code told him that about 0.9 GB was left). Between two jobs, never while a helper or a game run uses the copy. For each working copy: is its job finished, and is **everything** in it committed and on
  GitHub? Only then remove it, with its Godot cache and its test pictures. What is not on GitHub is pushed to the side branch first. Keep: the copies of jobs in hand, his saved towns, anything you are not sure of. Tell him how much is free afterwards.
- [ ] **KA3 · go · Everything you walk on joins up, and softer dirt beside it.** After K4 and K5, which change the same code, and with room in memory (as KA1). His marked pictures and the save: Rio-reference `briefs/adam-marked-up-2026-12-26`.
  **Best of four tries**: his word for this one job, over the rule of three. Judge each beside his pictures in his own saved town, keep the best, show him that one. Stop sooner if one already matches.
  - **In it:** pier and quay join without a seam; two flights that look like one count as one, so that they can become a ramp; the tangle of stairs at the piazza's corner; dirt with a hard edge over steps; lanes and piazzas that do not look
    joined; the unclear preview when a road is drawn to a piazza.
  - **Why it happens** (read in the code at v1.441, nothing was run): lane, piazza, quay and ramp each lay their own edge stones (`lane_stone.gd`, `_pad_stones()` in `field_drawing.gd`, `quay_stone.gd`, `ramp_join.gd`), each with its own list of
    where to leave them out. No one place knows where two of them meet. And `plots.snap()` catches only other lanes (2.5 m), not the edge of an ordinary piazza or a quay.
  - **Proposed:** one shared step before any stone is laid that finds every meeting place. Same height: no edge stones across it, and one paving runs over into the other. Different heights: one flight, side stones only on its outer sides.
    The road tool catches on piazza and quay edges and shows the opening it will make before he clicks. You know the code better: take another way if it does the same.
  - **Targets:** the big night picture for a road meeting a piazza (the road's outer wall runs on into the harbour wall in one line, nothing crosses the opening, slabs go over into cobbles bit by bit; **leave out** its street lamps, benches and beach
    steps). The daytime piazza: "Copy only edges and stairs, oh and roads". The right half of the stairs picture for where steps meet dirt.
  - **The dirt** ("i don't love the current view of the dirt"): the road's stones thin out into earth, the earth into grass, with pebbles and tufts, and no straight edge. No sheet of dirt over steps: it stops at their side, ragged. What draws that
    sheet was not found.
  - People, mules and carts still walk every join: the walking tests pass, and his saved town keeps its ways.

**Five more, all "go"** (Adam, 26 Dec, 10:48 pm: "Go.", to a list of these five). One version of each, then his feedback. After the jobs already queued, and with room in memory (as KA1). His marked pictures and the save: Rio-reference
`briefs/adam-marked-up-2026-12-26`. The causes were read in the code at v1.441; nothing was run.
- [x] v1.454 **KA4 · go · Small gaps beside quays are filled.** "Quay should take the "rule" as a soft rule and allow higher building elevation if it would fill in small gaps like this". The paving stops where the ground stands more than `rise_stop` (0.45 m)
  over the deck (`quay.json`). A small pocket shut in between the quay and a lane, piazza or steps is paved all the same; a real bank or a large open piece of ground stays as it is. After K4, before KA3.
- [x] v1.455 **KA5 · go · The boat ramp further out.** "Boat ramp has gone too far over road and into ground area"; "Where blue line is at the moment should pretty much be down here. So the boat ramp extends out into water more". The landing runs back up to
  `landing_max` (8 m) until it meets the ground (`harbour.json` slipway). Its inland edge belongs about where the water's edge is now, and the ramp reaches further into the water; the road behind it stays whole. Work out afresh where the boat
  rests, floats free and is hauled, and where the winch stands. After K5, before KA3.
- [x] v1.456 **KA6 · go · Big doors stand on the ground.** "These big doors don't make sense if they're not touching" (his note is cut off there). `facade.gd` gives a workshop its wide arched door without looking at the ground below. Only where the sill
  meets the ground; just above it, a small stone step ("Would make sense if small stone step", a "Minor issue"); higher up, another bay or no big door.
- [x] v1.457 **KA7 · go · No stone steps through doors.** In your list of his photos; the other chat has not seen a picture of it. The steps stop clear of the door, and the door can still be reached.
- [ ] **KA8 · go · The odd bright square on the paving** ("Weird square/?"), by a stone house. By its shadow, one piece of paving stands higher than the next: a guess from the picture. It should lie flush. If KA3 cures it, tick it there.
- [x] v1.449 **KA10 · go · The sunlight lace on the sea floor moves** (Adam, 26 Dec, 10:51 pm: "our sunlight lace doesn't move, it's static, but in real life it does have movement to it"; 10:58 pm: "yes, please add that sunlight lace improvement to
  codes run somewhere"). Small: numbers of the sea floor only, so it can go in between two jobs, before KA9.
  - **His clip:** `docs/reference/cala-light-lace-moving-2026-12-26.mp4`, 4.4 s, an AI film made from the game's own beach. "It's not perfect, but at least it shows you the sunlight lace". Take only how the lace moves; not its colours, foam or waves.
  - **Why it looks still:** it does change, but one round of its 16 pictures takes 36 s (`net_seconds` in `data/sea_beds.json`), and the second, larger net 1.7 times that. Measured on `sea_net.png`: after 1 s it is still 96% alike, half different only
    after about 4 s. In his clip the lines are half different after 0.5 to 1 s.
  - **Try first:** a round of 5 to 8 s. The lines part and meet. **And the whole lace travels** (put right 11:05 pm, after 48 stills from the middle of his clip; the first note said to leave `net_drift` slow, which was wrong): it goes slantwise
    towards the beach, about one mesh a second, roughly 0.7 m/s by the length of the gozzo (`net_drift` is 0.036 m/s now), while the stones under it stay where they are. Slower over the stones in the shallows, about 0.3 m/s. So let it travel the way the
    waves go, the two nets at slightly different speeds. A line can mostly be followed for about a second while it bends, joins and fades; the lace as a whole stays equally bright, it does not flash. It is an AI film: trust the way it moves more than
    the exact numbers. If the lines pulse as one picture melts into the next, make more moments (`nets.steps`, then
    `tools/sea/caustics.py`). It still stands still in a pause (Y7). All islands. Show him a short clip beside his, from his usual height and from close by. One version, then his feedback.
- [ ] **KA9 · go, the very last of all · Any placeable building can stand on a quay** (Adam, 26 Dec, 10:52 pm: "add something else to the codes run at the very end. The ability to put any placeable buildings on a key. So I can't place houses, but I
  could place any of the placeable buildings."; "key" is taken as **quay**: he dictates). As the code reads at v1.441, only the dockhouse is placed on one. Houses stay off quays. The building stands flat on the deck, wholly on it, its door towards the paving;
  people and carriers reach it; berths, ways, steps, ramps and piers stay free, and the ghost says why when it does not fit. A quay with a building on it cannot be taken away. A building that needs its own ground (a well on its spring, a mine)
  keeps that rule: list those for him. After KA3 and KA4. One version, then his feedback.

## Part N: Adam's feedback on v1.455 (added 27 Dec 2026, during the run)
From his Word document of 43 points and the chat after it. **All boxes here are "go"** (Adam, 27 Dec, 2:41 pm: "Add to code this I've flagged now in this message, and your approved items"), after the jobs in hand; what only waits stands at the
end, without a box. **The number after N is the number of his point.** His pictures by that number and two of his saves: private repo `Rio-reference`, branch `main`, `briefs/adam-feedback-2026-12-27` (read its README; **the saves never go to GitHub's machines**).
Where it says "read", the cause was read in the code at v1.455 and in his saves; nothing was run. You know the code better: take another way if it does the same. One version of each look, then his feedback.

- [x] done 27 Dec, eleven of twelve (the net's tries were gone) **JL1 · Save the tries before they are gone** (Adam, 27 Dec, for the job log). **Before Monday 28 December, 6 pm Sydney**: GitHub keeps a run's pictures for three days, and the first of these go at 6:24 pm. One helper on Sonnet, beside the jobs in hand; half an hour, then stop with what there is. No game run, no new picture, no judge, no version.
  - `docs/job-log/tries/runs.tsv` names 40 runs by their GitHub number, for nine jobs: `gh run download <number>`. For each job take one view that every try has, and make one sheet, oldest left, `docs/job-log/tries/<job>.jpg`. Do not look at more than one small sheet a job. A run or a view that is missing is left out.
  - From this machine, only if the folders are still there: the net (`out2` to `out5`), the terrace walls (`try1` to `try3`) and the sea cliffs (`try1`, `new`). None of Adam's own saved towns.
  - Then in `docs/job-log/attempts.md` put the link in place of "to come", or "not kept".

**Batch 1, screens and words.** Small. One helper, one or two versions for all of them.
- [x] v1.460 **N4 · A boat shows only the fish that is for the town.** It shows 6, then 4 are carried (3 + 1) and 1 waits in the boat: the family keeps 1. "This is misleading to player ... please instead just catch and display 5." Showing only: `LiveFish.aboard()` counts `own`; the catch, the family's
  meal and the times stay. The house card says that the family has eaten of its own catch.
- [x] v1.460 **N6 · Upgrades.** (a) A house that is ready shows its trade's picture beside the mark. (b) On the card, above "Upgrade every house when ready", a second box: "Upgrade every Lvl X house when ready", X = the level of the house that is open. (c) The marks are hidden unless a switch in the Menu shows them or
  a Shift key is held; **Shift and a left click on a ready house upgrades it at once.** Shift with Tab, and Shift with the approve brush, stay as they are.
- [x] v1.460 **N7 · Coin's hover panel:** "Net yesterday: +3 per day" in place of "Yesterday: +3." And the line "new homes" (`homes`) is what house upgrades cost: call it that.
- [x] v1.460 **N16 · Limits on the lime kiln's card.** "6 is too low." 6 is `keep_most` in `lime.json`. The town's limit for lime with - and + on the kiln's own card, the same setting as on the Production screen; and a higher start than 6 (Claude's pick: 20).
- [x] v1.460 **N23 · Boat House and Tall Boat House go** from the Build menu, with their data ("they don't do anything"; `households.json`: "for its looks: no rule yet"). `data/play.json` places them in a scripted town.
- [x] v1.460 **N28 · Ten save slots**, and the autosave.
- [x] v1.460 **N30 · Coin takes no room in a boat's hold** when a town is founded (now 5 coin take 1 space). The boat still says how much coin it carries.
- [x] v1.460 **N32 · "Delete", and a warning before loading.** Every "Take it away" and "take away" in the game becomes "Delete" (he pressed it thinking that the boat would sail, and lost his pier). A pier, quay, breakwall, store house, church or well asks once first. Loading a save, and New game, ask: save first, go on without
  saving, or cancel.
- [x] v1.460 **N33 · Tab goes only to islands that are charted** (`Chart.known`); Shift+Tab too.
- [x] v1.460 **N37c · The well's price for a new town.** It says "free", but the site wants 8 stone and 50 coin, and more stone to level a slope. Say that, with the numbers for the spot under the mouse.
- [x] v1.460 **N42 · The goal card counts one town.** "33 plots approved, 32 with a house" counts every town under the name Porto Vecchio (`field_screens.gd`, end of the hint). Only the town it names. (Whether houses on Gorgona belong to the wrong town as well: he is sending a save. Not part of this box.)

**Batch 2, faults.** Each stands alone.
- [x] v1.461 **N9 · A built house keeps its floor height.** ("agree") A new road up the hill behind a row made one house jump up a storey, on a blank wall with stairs that end at the neighbour (`09a` to `09c`). Read: `_floors()` takes the floor from the house's lane; a house by the piazza has none (`path` -1), so
  `lane_y_at()` takes the nearest lane, however high. An approved house keeps the floor it was given (kept with the house, as its door steps are). A new house without a lane of its own takes the ground or the piazza at its door, never a lane behind it. Test: his row, then the road.
- [x] v1.462 **N20 · Cart roads read the ground as it is shown now.** ("Cart road would read terrain after terrace, or what's now displayed rather than what previously existed.") Read: `CartRoads.map()` works on `Island.isles[i].h`, the island as it was made, so a flat that he built is still judged as the old slope.
  Terraces he builds and pulls down, piazzas, and anything else that changes the drawn ground must count: the check, the green, amber and red shading, the reason given, and the road's own height. Worked out again only round what changed. A terrace under a cart road cannot be pulled down, as with a house. Test: a slope that is refused, a
  terrace on it, the same line allowed. It belongs beside K7.
- [ ] **N25 · The stone base under a building on a slope is hidden with the spring rings.** His small mule stable hangs in the air (`25`). Found and seen in his town (v1.457, the cloud): the base is made, 4 m deep, but `services_changed()` puts it in `springs_mi`, the mesh of the blue spring rings, and
  `_apply_layers()` hides that mesh whenever no building tool is chosen (the clean view, v1.282). Everything else in the same `MeshBuilder` goes with it: pads, stall legs, footings over water. Only the rings belong to the layer; the stonework gets a mesh of its own, always drawn, and it casts a shadow. Before and after:
  `docs/mockups/gaps-and-slopes/item-25-missing-stone-base.jpg`. Test: no tool chosen, the base is there.
- [x] v1.461 **N38 · No sea through a piazza that is being built**, nor in the boxes view. Read: `sync_pads()` lists a town site's piazza at once and `_cut_pads()` cuts the ground away for it, while its paving is laid only when the town is founded (quays already wait for theirs). The boxes view hides the paving with the buildings
  (`services_node.visible`). Bare levelled earth until the paving lies; paving stays in the boxes view.
- [ ] v1.462 so far (N19) **N8, N19, N29 · Three for the jobs in hand.** With KA3: a house's back yard walls run out over the piazza (`08`), and a gap between road and quay that is open to the sea at one end stays a hole (`29`; KA4 fills only what is shut in). With K7: grey rubble next to his new terrace wall, after he
  drew the road on the left (`19`): one kind of stone where they meet. Tick this when all three are right.
- [x] v1.461 **N10 · The boulder behind the houses at Porto Vecchio goes** (`10`, the one in the red frame; the big cliff on the right stays). "Too restrictive for town planning." Ground there that can be built on.
- [x] v1.461 **N13 · The winch stands in the middle of the boat ramp's top** (`13`, the orange cross), its rope straight down to the bow. The boat stops short of it, and people and carriers pass on either side.
- [x] v1.461 **N43 · Gorgona's green stone less green** ("looks unnatural"): grey with a breath of green (`stone.json`, `gorgona`). Old beside new.

**Batch 3, boats and new towns.** N34 first.
- [x] v1.463 **N34, N36 · Boats sail at a real speed.** Read: every trip is counted in whole days (`Voyages.days_for`, at least 1; `reach` 300 m a day for a gozzo) and the boat is drawn along its course by the share of the day. When the day went from 210 to 720 s (v1.298 on), the gozzo went from 1.4 to 0.4 m/s; people
  walk at 1.4. Gorgona: 2 days of 3.5 minutes, now 2 weeks of 12. **A larger `reach` alone does not mend it**: one day is still 12 minutes.
  - One table of sailing speeds in metres a second at 1x, for founding, exploring, routes and outposts: **gozzo 2.5, tartana 3.2, leudo 4.0** (Claude's proposal, told to Adam). A trip takes its course's length by that speed, and what it brings is there when the boat is, not at the next dawn. Words: "there today, about 14:00".
  - How often a route sails, what it carries and costs stay. Fishing boats keep their own hours. Turns, wakes and lean must still look right at the new speed. The scripted game: say what changes in coin and growth.
- [x] v1.463 **N37 · A town being built can be sent goods.** (a) It is on the list of places for a route from the day its building begins. (b) By gozzo, if a boat can be beached there; not under a cliff, and then say so. (c) A second and third boat can go to the same site: `Send the loaded gozzo here` exists, but only
  on the site's own card while a boat is loaded, and he did not find it. Offer it on the dock's New town page too: "to <name>, still wants 4 stone".
- [ ] **N35 · Boats come ashore like boats** (`35`). "It looks like it runs along on tracks, or is driven like a car." In his clip a rowed gozzo keeps its speed almost to the berth and swings a quarter turn in half a second to a second, about its own middle, its bow always exactly on the line. **He filmed at 5x.** Take the way off over the last
  15 m or so, a wide bend begun early, the stern sliding a little outwards, one oar holding water while the other pulls, a last small push, a soft touch and a rock. At 1x and 5x; at 10x plainer. After N34, before anything else on boats' movement.

**Batch 4, new things.**
- [ ] **N11 · The boat ramp is built stone by stone**, as the quay is (K4). It takes one game day from the moment its goods are there.
- [x] v1.462 **N17 · Terraces are built stone by stone, and may be begun before the stone is there**, as quays are (W1, K4). With or straight after K7.
- [ ] **N1 · A fishing family without a boat fishes from the shore with a rod.** It feeds itself and one other family: 1 fish is carried to the stall or wherever its fish goes. Somebody of the family stands at the water near the house, casts, waits, lands a fish. When it gets a boat, it rows again.
- [ ] **N5 · Stairs you place yourself**, a button in Logistics (`05`). He clicks the edge of raised ground: piazza, quay, terrace, road. The flight shows before he clicks, says its price and why when it does not fit; it can become a ramp (R1) and be deleted. The goods arrows and everybody's ways use it at once. **After KA3**, which decides how such edges
  join. **"Please give your best of 4 attempts"**: his word for this one job, over the rule of three.
- [ ] **N41 · The night sky** (`41b` is the target: the sky only). Now `sky.gdshader` draws stars as square cells, few and large. Small round stars of many sizes and slightly different colours, a Milky Way with dark lanes, a little twinkle, fading at the horizon and in the evening and morning light, turning slowly with the night, behind the
  clouds. Not so bright that the town's windows lose. All of it in the sky's shader or one picture made by us; time it.
- [ ] **N12 · Music: three recordings to begin with**, no more. In the Menu a volume and an off switch. One piece, then some minutes of quiet, then the next; soft beginnings and ends; silent in a pause. The file beside its licence in `godot/music/`; composer, players, licence and link in `CREDITS.md` and in the game's own credits.
  1. **Paganini (from Genoa), Sonata Op. 3 No. 6, Andante**, violin and guitar, 2:27. Yiyang Shi and Yuan Cao. Creative Commons Attribution 3.0. File 123663 on https://imslp.org/wiki/6_Sonatas%2C_Op.3_(Paganini%2C_Niccol%C3%B2)
  2. **Braga, "Angel's Serenade"**, mandolin with orchestra, 2:40, a record of 1905 with its crackle. Valentine Abt. Public Domain Mark. https://commons.wikimedia.org/wiki/File:Valentine_Abt_-_AngelsSerenade1905.ogg
  3. **Vivaldi, "Winter", Largo**, 2:12. John Harrison with the Wichita State University Chamber Players. Creative Commons Attribution-ShareAlike 3.0: name them, and leave the recording as it is, under the same licence. Track 11 of https://archive.org/details/The_Four_Seasons_Vivaldi-10361
  If a page says something else about its licence than is written here, leave that piece out and tell him. He has not heard them yet: each must be easy to take out.

**Batch 5, slopes and gaps** ("go": his ticks in the chat, 27 Dec, afternoon). The pictures are the target: `docs/mockups/gaps-and-slopes/`, drawn over his own town at v1.457; `drawn-with.gd.txt` there is the script that drew them, rough but working (cutting the ground, walls, steps, crops). Not in hand yet: these are for after the break
(see "The next break" in "The order"). One version of each, then his feedback.
- [ ] **N26 · Placed buildings sit at the midpoint of their slope.** ("Yes, add it", to: "at the midpoint, cut into the hill behind and with a stone terrace in front, as in the mock-up".) `item-26-buildings-on-slopes.jpg`. After N25 and KA3.
  - The floor is halfway between the lowest and the highest ground under the building's outline. Now the chapel (`own_base`) takes the ground under its middle and its apron hangs in the air, and the small mule stable (`base_low`) takes the highest corner.
  - Where the hill stands higher it is cut away, with a low stone wall holding it back. Where it is lower, the building stands on a walled stone terrace of the town's own stone. In the mock-up: 0.5 to 0.75 m of paving at the sides and back, 2.9 m in front of the chapel, 1.15 m in front of the stable.
  - Steps from the door's side down to the ground. When the fall in front is too much for them (the stable: about 2 m, straight over the lane), a level way in from the side, where the hill is as high as the floor. People, mules and carriers really go that way.
  - The terrace is ground like any other: the rules' height, walking, plants, cart roads (N20) and the ghost before he clicks all know it, and it needs its room free of lanes, houses and other buildings. On nearly level ground nothing changes. Placed buildings only: no houses, wells, piazzas or harbour pieces. The
    churches and the lime kiln have their own way of sitting on a slope: leave them, unless they look wrong beside the others. No extra price for now (Claude's pick, told to him).
- [ ] **N14, N15 · One tool that fills the gaps between houses.** `item-14-small-pocket.jpg`, `item-15-larger-gap-from-the-lane.jpg`, `item-15-larger-gap-from-above.jpg`. After N26, which cuts and walls the ground in the same way. It also answers "The gaps left inside a ring of houses", further down.
  - He points at free ground that is shut in by houses, walls, lanes or a piazza; the gap is outlined; he clicks and chooses what fills it, each choice with its picture and price. The tool makes the small terraces, walls and steps by itself, and it can be deleted again.
  - **Small pocket** (up to about 15 m2): pots and a stone bench; fishing gear; a lemon tree and a bench. All three.
  - **Larger gap:** a cobbled court; a lemon garden; a vegetable plot. All three. **The vegetable plot is only for its looks for now** ("just visuals for now"): no new food, nobody works there, nothing is sold. The lemon garden and the court are for looks too (Claude's pick, told to him).
  - **"Informed by surrounding environment or buildings"** (his own words, added to the small pocket's choices). Taken as: what the tool offers first, and the pieces it puts there, follow what stands round the gap, and he can still choose another. By the harbour or fishing houses, nets and pots; by an osteria or a piazza, bench and flower
    pots; by lemon growers or gardens, the lemon tree. Colours, stone and pots follow the houses beside it. The same for the larger gap where it makes sense.
  - Doors, stairs, ways, the kiln's mouth and stalls stay free, and people can walk in from the lane. If he draws plots over a filled gap, it gives way, and the game says so. In the mock-up a pot stands a little inside the house wall and the handcart is in the way by the kiln: do better. Use the game's own plants where there are any.

**Waiting for Adam. Not jobs yet: build nothing of these.**
- **N2, the foam at the beach and the rocks:** his video is still to come. **N3**, how long foods keep. **N39, N40**, the screen for new towns and fleets (first a mock-up). **N21, N31**, hunger, cold and people without a home. **N22** rain. **N24** lamps, strings of lights and bunting. **N27**, the money, with upkeep for quays and
  breakwalls. To talk over, one at a time.

## The order
A1 to A9, A10 (at once, at the next commit of whatever is in hand), B1 to B6, C1, C2, C3 (now, beside the chunks in hand and before any not yet started), D1, D2, D3, D4 (as soon as the chunk in hand is done), D5 (between any two chunks), D6 (as soon as the chunk in hand is done), D7 (straight after D6), D8 (between any two chunks), E1 to E4, F1 to F4, G1 to G6, G7 (as soon as the chunk in hand is done), H1, H2, S1 (X1 and X2 between any two of its groups), P1, X4 (straight after P1), P2, W1, R1, R2 (at once: Adam asked for it while playing), T1, T2, T3, T4, Z1 (a handoff so far, then go on), V1, V2, V3, X3, U1, U2, U3, V4, V5, V10 to V14 (V11 at once, beside the ones in hand: Adam, 26 Dec; V12b straight after V12; V6 to V9 are parked), Y1 to Y10 (Y11 and Y12 at once), the handoff brought up to date.

- **The next break: a fresh Code chat** (Adam, 27 Dec, afternoon, ticked: "Fresh Code chat at next break"). It saves usage: most of the main chat's cost is reading its own long conversation again. **The break comes when KA3 with KA8 is out.** Until then go on as now. From then on finish what is in hand, start nothing new, and then:
  1. Everything is pushed; nothing is left only on this machine. JL1 is done, or its time is over.
  2. `tools/run/job_audit.py` over the last jobs and the job log filled in: those records are only on this machine.
  3. A handoff in `claude/`, short: what is out, what is open, what was tried and did not work, where things lie, and what Adam has said in this chat that is not in this file yet.
  4. **Cancel every booked "Carry on" message**, so that the old chat does not start beside the new one.
  5. Tell Adam in this chat that it is time, with the one or two lines to paste into the new chat, and stop.
  The new chat goes on with batch 5, the rest of Part N, KA9 and K6.
- **Move the finished work out of this file** (Adam, 27 Dec, ticked: "Move finished jobs out of plan"). This run does it itself, between two jobs, at a moment when no helper is changing this file: Parts A to Y, where every box is ticked or marked, go word for word into `claude/plots-checks-and-cliffs-done.md`, with one line here that says so.
  "Read first", what Adam decided, the rules, the open boxes, "The order", what is to be talked over and "Not in this run" stay; lines of "The order" and "Honest limits" about finished jobs go along. Nothing is thrown away. From then on a finished job moves over in the push that ticks it. No version.
- **Part N (27 Dec) comes after the jobs in hand** (K7, KA3 with KA8, KA9); its batches 1 and 2 may start beside them wherever the rule "Do not leave a job waiting" allows. N20 goes with K7, N17 after K7, N5 after KA3, N35 after N34. K6 (Godot 4.8) at a moment when nothing is half done.
- B3 needs A7. B4 needs B1 and B2. B5 needs B1. F3 needs A5 and C1. H1 comes after E3, H2 after H1, and neither while F3 is moving the boat code. S1 comes after H2, and never while F3 is moving code. T1 to T4 come last before Z1 (Adam, 24 Dec), in that order; T1 needs F3's boat pieces, T3 needs H2, T4 needs only H1, and none of them needs S1. P1 comes after S1 or between two of its groups, and before T3; P2 comes after P1 and X4; T1 and T2 may go on beside them. The rest stand alone: **if one is stuck, go on.**
- **Do not stop for the clock** (Adam, 25 Dec, 12:25 am). Keep half-done work on a side branch, push it often, and put nothing half done on
  `godot-v1` or `main`, so that a cut-off at any moment loses nothing.
- **Z1 is not the end.** It comes after T4 as a handoff on what is done so far. Then go straight on with U1 to U3 and Part V. Bring the handoff up
  to date after each third of Part V and at the very end.
- When every box is ticked or marked, fetch this file once more. If Adam has added something, go on with that.
- If usage runs out, everything pushed is safe. When it is back, read this file again and go on from the first unticked box, without asking.

## Honest limits (Claude, 23 Dec)
- Parts A to C are well understood. Most of their fixes were already tried once in a copy.
- B4 is new. It will probably need a second round after Adam has seen it.
- Cliffs: about 60 to 70% of photo 1 from the usual height, less close up. Curved quay: about 70% on the first go.
- F3 is large. Finishing one or two pieces is a good result.
- T1 is well understood after the gozzo: expect 80 to 90% of the ideal. T2: about 70 to 75%, the sail going through the wind being the hard part. T3: about 60%,
  and another round after Adam has watched it. 
- T4: expect 85 to 90% in one or two tries. Where the mast meets the seat and how the rudder hangs on the stern are the likeliest snags.
- X1 to X3: about 85 to 90% of the pictures at the first go, as the code that drew them is there. X4: about 80%; the moving numbers are the likeliest to need another try.
- P1 is a rule more than a look: expect two or three tries. Paths round a dockhouse and over branching piers are the likeliest to need the extra one.
- P2: hands and feet are the hard part. Expect about 70% of the ideal: convincing from the usual height, less so from very close, and another round after Adam has watched it.
- H2 is the hardest movement so far: a man, a cloth-like net and the water together. Expect 60 to 70% of the ideal from this run, and another
  round after Adam has watched it.

## To talk over with Adam later: not jobs (added 26 Dec, 2:02 am)
"I don't want you to act on those yet. These are things we'll just discuss later on." **Do not build, plan, mock up or look into these.** They are not open boxes.
- **An archway to walk through between houses.** "I'd like to create a archway to walk between houses."
- **The gaps left inside a ring of houses.** "I'd also like to fill in the gaps left inside a ring of houses." Until then his answer of 23 Dec on small loops stands (no square block). **Talked over since: N14, N15 now** (27 Dec). The answer on small loops still stands.
- **Upkeep for harbours and quays, or a limit on how much harbour can be built** (added 26 Dec, 2:22 am). "It's about Harbor and [quay] maintenance costs, or what the maximum amount of
  Harbor area that could actually be built is." As it is today, for that talk: each rent day a dock costs 1 coin, a boat ramp 1 and a dockhouse 2; quays, piers and breakwalls cost nothing to keep. One quay
  may be 90 m long at most, but there is no limit on how many.
- **Roads, stairs, piazzas and piazzettas that join up more smoothly** (added 26 Dec, 2:25 am). "Discussing roads and stairs and piazzas and piazzettas more seamlessly connecting to each other." **Talked over since: it is job KA3 now, "go"** (Adam, 26 Dec, 10:45 pm).

### Flagged by Adam for later (27 Dec 2026). Build nothing of these yet
- **The trade painted on a house.** After KA6, 12 of the 25 trade houses in his town have no big door, only a small blank sign. Asked whether the trade could be painted on the signs: "that's a great idea about painting on the house, let's flag it for later.
  We might add a decal similar to the Osteria sign". Not started before he says so.
- **The osteria's vine.** "improving Osteria vine thing. Discuss first later." Talk it over with him first; no trial, no plan before that.
- Still to be answered when he has time: height of a terrace wall (built with 2.4 m), all foods really carried although towns grow faster (built so), the 12 houses without a big door (built so).

## Not in this run
Vines, higher terrace steps, a broad boat ramp, the square block in small loops, changes to the people, mules or carts (the crews in H1, H2, P1, P2 and Part T are the exception), boat sizes, the parked
review of how houses are varied (roofs, windows, floor heights), spray, live carrying of more goods, taking out old switches other than groups A to K (S1).
Parked by Adam on 25 Dec: V6 (shade with sky colour), V7 (one wind for washing, awnings, trees and vines), V8 (chimney smoke and gulls), V9 (painted decoration).
