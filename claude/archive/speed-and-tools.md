# Finished jobs: Speed, faults and tools

Taken word for word out of `claude/plots-checks-and-cliffs-plan.md` on 30 December 2026 (ARCH1; Adam: "YES! move finished jobs to archive"). Nothing here is to be built. The list of all of them: `README.md` in this folder.

## From: Part K: Adam's answers to v1.441 (added 26 Dec, after the run had ended)

- [x] v1.445 **K2d · Old switches**: groups L and Q go.

- [x] v1.533 **K6 · Godot 4.8** (**go**, Adam, 27 Dec: "Move game to Godot 4.8 yes". Asked as: once the jobs in hand are done. So after K7, KA3 and KA9, in one version of its own; then give him the steps of `docs/reports/godot-4.8.md`) ("I'd like to move to that or investigate moving to that"): investigate and report first; the game moves only when he can install 4.8 on his PC.

- [x] (26 Dec: seven finished copies removed, all of it on GitHub first; about 17 GB free, it was 0.9; the rest go as their jobs end) **KA2 · go · Finished copies off the disk** (Code told him that about 0.9 GB was left). Between two jobs, never while a helper or a game run uses the copy. For each working copy: is its job finished, and is **everything** in it committed and on
  GitHub? Only then remove it, with its Godot cache and its test pictures. What is not on GitHub is pushed to the side branch first. Keep: the copies of jobs in hand, his saved towns, anything you are not sure of. Tell him how much is free afterwards.

## From: Part N: Adam's feedback on v1.455 (added 27 Dec 2026, during the run)

- [x] done 27 Dec, eleven of twelve (the net's tries were gone) **JL1 · Save the tries before they are gone** (Adam, 27 Dec, for the job log). **Before Monday 28 December, 6 pm Sydney**: GitHub keeps a run's pictures for three days, and the first of these go at 6:24 pm. One helper on Sonnet, beside the jobs in hand; half an hour, then stop with what there is. No game run, no new picture, no judge, no version.
  - `docs/job-log/tries/runs.tsv` names 40 runs by their GitHub number, for nine jobs: `gh run download <number>`. For each job take one view that every try has, and make one sheet, oldest left, `docs/job-log/tries/<job>.jpg`. Do not look at more than one small sheet a job. A run or a view that is missing is left out.
  - From this machine, only if the folders are still there: the net (`out2` to `out5`), the terrace walls (`try1` to `try3`) and the sea cliffs (`try1`, `new`). None of Adam's own saved towns.
  - Then in `docs/job-log/attempts.md` put the link in place of "to come", or "not kept".

- [x] v1.462, v1.464 **N8, N19, N29** · done; its text is in `plots-checks-and-cliffs-done.md`.

## From: Part O: Adam's feedback on v1.464 (added 28 Dec 2026, 1:20 am)

- [x] v1.470 **O4 · go · FIRST OF ALL · Shorter and fewer freezes: over 75% of the frozen time gone** (back on the list 28 Dec, 1:19 am. Adam: "I approve code to do that ... I'd like to aim for removing over 75% of the frozen time. So you can try that up to 3 or 4 or 5 times if needed. If you get beyond that 75% on whatever pass, that's adequate, and park it.").
  - **Up to five tries for this job only** (his word; it goes above the rule of three). Stop at the first try that passes 75% and tick the box. If five do not get there, publish what works and tell him the share reached.
  - **The baseline, from his own freeze log of v1.464** (his PC, 27 Dec 10:58 pm to 28 Dec 1:13 am, two towns, mostly 10x; loads and opening left out): 1,137 freezes over 250 ms, **995 s stood still**. With 100 to 124 families: about **9 s frozen for each minute played, so the target is under 2.3 s**. v1.455 was far better: at 42 to 54 families 0.4 s a minute, against 4.5 in v1.464.
  - **Where the 995 s went** (each freeze shared out over its parts): the uphill map 47%, other game scripts 17%, "the rest" 12%, the families' day 8%, lanes 4%, houses 4%, drawing the picture 3%, live fish 2%, everything else 3%. **So the uphill map alone cannot reach 75%**: the next ones have to come down too.
  - **The uphill map** (353 freezes, about 1.4 s and then 1.8 s, in pairs). Often after "a house made bigger": one house grows, two stops follow; three houses in 12 s gave six. Read in the code, not run: `_uphill()` (`field_drawing.gd`) shares its work out over frames, but `_cut_out()` at its end does not: `_cut_pads()`, `banks.draw()` (`steps_bank.gd`) and `cut_faces.draw()` (`cut_face.gd`), both new in v1.464, run in one go and over the whole map. It is probably done twice for each change: once in the "uphill" step and again in `fit_fronts()` (KA7). Prove both first (`--f2why`).
    Ideas: do not cut the hill again when only a house's storeys changed and its outline and floor did not; only the island or the squares that changed; cut once for each change; share the rest over frames.
  - **"Other game scripts"** has no name in the log yet: 22 stops of over 1 s, and many of 170 to 260 ms after a rebuild. Give the pieces names in the freeze log first, then mend the dearest.
  - **Measure like with like:** the same save, the same days at 10x, v1.464 and the new version taking turns, frozen seconds for each minute played. `slot-8-day-122.save` is in the private folder named above (never to GitHub's machines, never into this repo). `tests/qa/freezes.gd` times single changes ("bigger", "day", "family"). The cloud can only say how much better new is than old. After it is out, ask Adam to play 20 minutes at 10x: his next freeze log says whether 75% is true on his PC. Tell him the cloud's share as the cloud's.
  - Nothing he sees or counts may change. Whatever would cost looks or rules: ask him first. Not part of this job: his pictures a second fall from about 30 to 17 as the town grows (49 to 122 families). Write down what you find about that and tell him.
  - His freeze log itself stays out of this public repo.

- [x] v1.487 **Stops · added by the run · Fewer stops** (his PC's test 6: more stops since v1.477; his words: "slowing the game down is a concern for me"). Nothing he sees or counts changes.

- [x] v1.505 **Stops2 · added by the run · The stop a moment after a road or a building.** Found while v1.497 was checked. Nothing he counts changes.

- [x] v1.506 **O15 · go · A test town of several hundred families** (Adam, 28 Dec, in the run's chat: "Yeah, probably add step 3 on the list"; he could get to 1,000 families and will share the game with people whose computers are weaker or stronger than his). After O11, or on the newest version if O11 is held back.
  - A made-up town, never his own, at about 250, 500 and 1,000 families. Measure at 1x and 10x: frozen seconds for each minute played, what an ordinary frame costs by piece (rules, carrying, people, houses, drawing), memory, loading and saving. Say what breaks first and at what size.
  - Measuring only: mend nothing here, change nothing he sees. A short report in `docs/reports/`, in plain words, the cloud's times called the cloud's. It is what he decides on C++ with (carrying only, or more).
  - **With a C++ test** (Adam, 28 Dec: "Remember as well we were going to do a C++ test, so this may also improve speed"). After O11's rules are settled, so that nothing is written twice. The part that costs the most computing by then (likely the live carrying,
    `live_fish.gd` and its helpers) is written once more in C++ on a side branch and played beside the GDScript one on the same towns: the check words must be exactly the same, and the report says how much faster it is, in `late` and in the test towns.
    **A test only: it goes into no version before he has seen the numbers and said yes.** Say also what it cannot help (drawing), and what it costs him (a compiled file for each kind of computer, and rules that are harder to change).
  - **Claude builds the towns, not he** (Adam, 28 Dec, about 3:25 pm: "ok you build it"; "if possible save yours and give me the save files"). By a script, the same layout at 250, 500 and 1,000 families, so that they can be made again for each version. **Save each as an ordinary saved game and give him the files,** with how to put them into a slot that is free, never over one of his own. Check the results against his own late towns too (this machine only).

## From: Part Q: the code itself, and tools for finding faults (Adam, 28 Dec 2026)

- [x] v1.488 **FR1 · go · A fault report with one key** (Adam, 9:47 am: "Add fault", to: one key keeps a picture, a copy of his town, where the camera was and his last few minutes of clicks). After O11 and O12 with O6. He finds faults by playing and sends screenshots; with this,
  Code opens his real town at the right spot.
  - **F1** (use another key if F1 is taken, and tell him). The picture is taken first, before anything opens over it. Then a small box with one line for a few words; Enter keeps it, and it may stay empty. The game stands still while the box is open and goes on
    at the speed it had. A short sign says that it is kept.
  - **One folder for each report** in the game's own data folder (`fault_reports/<date and time>/`): the picture; a save of the town, which takes none of his ten slots and leaves the autosave alone; and one small text file with his words, the version, the day and hour,
    the speed, the town, the camera, the tool in hand, what the mouse pointed at, the switches that are not as delivered, the last freeze lines, and his actions.
  - **His actions:** a list in memory of what he did in the last ten minutes or so, each with day, hour and place: tool chosen, built, deleted, function given, route set, speed changed. It is a list to read, **not a replay**: the game's clock follows the
    computer's speed, so the same clicks need not give the same town. Do not try to build a replay.
  - **Handing over:** in the Menu, one button packs all reports not packed before into one zip file and opens its folder. He puts that file in a chat. Nothing is sent by itself.
  - **For Code:** a start option that opens a report: loads its save, puts the camera there and stops the clock.
  - **Private:** reports hold his towns. They go to `Rio-reference` only, never into this public repo and never to GitHub's machines.
  - Pressing the key may stop the game for as long as a save takes, and no longer; keeping the list of actions must not be felt. Test: a report made in a late town opens again at the same spot with the same town.
  - Words and pictures as in the art guide: icon first, few words. One version, then his feedback.

- [x] **S1b · done 28 Dec (`docs/code-index.md`, 5013 functions; made anew with each version) · An index of the code, made by a script.** `tools/run/code_index.py` writes `docs/code-index.md`: every file in `godot/scripts`, its size, the first line of its own description, and its functions with their line numbers. Run it with each
  published version. One helper on Sonnet, low or medium; no judge, no version of its own. Helpers search it (`grep`), they do not read it whole.

- [x] v1.531, v1.532 **S2 · go, but only at the right moment · The biggest files split by subject** ("I also want to do 4 when advisable or when a good time to do so"). Six of 222 files are over 100,000 bytes: `field/field_drawing.gd`, `plot_field.gd`,
  `field/field_harbour.gd`, `field/field_screens.gd`, `main.gd`, `field/field_daily.gd`.
  - **The right moment is when all of these are true:** O11, O6 and O12 are out; no helper has unfinished work in the code and no side branch waits to be merged; and there is enough usage left to finish. Before K6, as versions of their own. If the moment does
    not come in this run, leave it open and say so in the handover.
  - **Why:** so that jobs beside each other clash less and a helper finds its place sooner. It saves little usage: reading code for the first time was 6% of V3 and 2% of the net. So do not cut finer than one clear subject a file, and leave the other 216 alone.
  - **Moving only, nothing changed.** One file at a time, each published by itself. The scripted game's check words, the tests and the redraw check must be exactly the same before and after, and the speed too. If one is not, undo that file and go on.

## From: Frame rate: the target (Adam, 28 Dec 2026, 12:12 pm: "whatever is industry standard is a good target to aim for")

- [x] v1.515 **CLICK1 · added by the run · The click in big towns** (a road or a building shows at once; from "what falls short" of O11).

- [x] measured, tables in the report **SURF1 · go · What the surfaces cost on his card, at each zoom** (Adam, 29 Dec 2026, 8:14 am: "Let's add measuring simple surfaces to the next PC run. Or at the very least understand our surface measuring cost at the moment from a variety of zoom levels."). **It only measures: no change of looks goes out by itself.**
  - **When:** a new request for his PC, after 017 to 022. Do not change, reorder or restart those: he may be running them now. Read their results first and leave out what they have answered. Have it ready beside the other jobs; put how to start it, and how long it takes, near the top of the handover.
  - **His PC is on now, for a number of hours** (Adam, 29 Dec, 8:29 am: "now's your chance to test that"). So get this request ready soon, beside the jobs in hand. He is asked to start `run.ps1` with `-Watch`, which picks up a new request by itself; if no results of 017 have come, it was not started. Do not change `pc_test.gd` in a way that alters 017 to 022 while they run. If the request needs Godot 4.8, the script must find it under `C:\Adam\Games`; use a version for 4.7.2 (v1.532 or older) if that is not sure.
  - **How:** at High, 1x, in `late` and in town270. Four heights: close by (22 m), usual (60 m), high up (120 m) and as far out as he can zoom. Old and new taking turns; the card's time and the processor's time apart. Say how much two equal runs differ, and call nothing a gain that is smaller. The shortest useful part first, so that he may stop early.
  - **Part 1, what surfaces cost today:** everything in one plain colour with the same shapes and shadows, against High. Then one group at a time made plain: walls, roofs, ground and paving, sea, leaves and plants. In the last parts test the sea lost its paint halfway and spoiled all that came after: check after each step that everything is back.
  - **Part 2, simple surfaces far off:** walls, roofs and paving that keep their picture and colour but leave out bumps (normal maps), depth (parallax) and other fine work. Try the change at two or three distances. More kinds of material can cost time too, so time the whole and do not add up parts. First find out what the shaders leave out by distance already.
  - **Part 3, people:** nobody drawn at all, against as now, in town270 by day. That is the most any simpler person could ever save.
  - **What comes out:** one small table (group by height, in ms) added to `docs/reports/late-town-frames.md`, best first, with pictures High beside simple for anything worth more than about 1 ms. He chooses.

## From: Part W: from the next run sheet, what is clear enough to build (Adam, 28 Dec 2026, 10:54 pm)

- [x] v1.528 **FIX1 · added by the run · Small faults from the "falls short" list of the handover.** Only plain faults, one by one, each with its own check: what deleting a building placed at a high level gives back; "Raise" on a dockhouse's card without room; "Short by 6 families" without a reason; boxes and messages that cover a card's head or the house; the old little pictures on the gap buttons; a gap that once cost 2 stone, not 1; ways that lead through a building.

- [x] v1.534 **REV1 · added by the run · A fresh reviewer plays what came out on 28 December** (v1.505 to v1.532), with real clicks and all of it together, and mends plain faults. Each job was checked by itself; nobody has looked at them side by side.

- [x] v1.530 **DAYEND1 · added by the run · The stop at the end of a day** is longer since the store house (v1.510): in a town of 271 families about 0.40 s on day 2 after loading where it was 0.24 (cloud). Back to what it was, or shorter.

## From: Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

- [x] v1.552, v1.553, v1.564 **FIRST1 · added by the run · No small stops the first time something is seen.** The graphics card prepares a thing's drawing program when it is first drawn (the sea chart 0.2 s; the first people with loads and a mule): find all such firsts in the first two days of play and have them drawn once, unseen, while the game opens. **His PC, 29 Dec (test 056): built on `wt-firstlook`, but no gain there: at High almost nothing waited for programs, and the game opened up to 1.4 s later. So it is not out.** What really stops: the cart-road tool 2.1 to 2.3 s, two house cards about 0.5 s, the function tool 0.25 s, the production screen 0.19 s. Those come first (FIRST2, same box); the programs only if a new game at High or "As now" shows a stop on his PC.

- [x] v1.550, v1.566 **FPS2 · added by the run, part of FPS1 · The processor's work in each picture at 1x.** His PC, v1.544: in the made town of 271 families a picture takes 87 ms though the card needs only 45; at Low still 66. In his late town the processor alone needs about 29. Find what it does in each picture, and mend it without a change in what is seen or counted. **C++ is allowed** (Adam, 29 Dec: "Can you please investigate ways to address the late town issue with processor. I support using C++ if it would help. Open to any idea that would help"). Report: `docs/reports/processor.md`.

- [x] v1.558 **EXE1 · go · Borgo as its own program.** A Windows program (Godot 4.8, release, Forward+) that he starts with a double click, without Godot. Its saves are the same ones he has now (the folder must stay the same), and the diary of freezes and the fault key still work. A script makes it again from any version. It must reach him by GitHub without a file over 100 MiB in the repo (a Release if the session may make one, else in parts or built on his PC by one double click). Measure it against the editor's run on his PC.

- [x] (no version: `docs/guide/README.md`) **GUIDE1 · go · A guide for Adam, for after the 31st.** Plain words, short: play and update; change prices, speeds and light himself (which file, which number, how to undo it); go back to an older version; make the program again; what is where; start a new Claude or another helper, with the first message to paste.

- [x] v1.562 **FAULTS4 · added by the run · Plain old faults met while testing.** Scaffolding half as high after a load, or far over the roof of a cottage; "New stonework" with a script error; the light sliders over "Dusk"; a wrong check of the Production screen.

- [x] docs/reports/top-20.md **TOP20 · go, measuring only · The twenty dearest things we draw.** "some assets are very large triangle counts or large drawing or processing burdens that we haven't yet optimised. Is there a way to identify which are the top 20 assets in this category and to quantify them", then "Please add to code list". **No model and no setting is changed in this job.** Its answer is a table; what is done about it is his choice.
  - **Not a list of model files.** That was counted in the project chat and misleads: a level 5 dockhouse has 33,320 triangles but is under 1% of the 3.8 million drawn in `late` from high up, and a shutter used 2,000 times may cost more. Count what is really drawn, in `late` and town270, from 22, 60 and 120 m.
  - **For each asset, four numbers:** its triangles times its copies in view, at the simpler shape Godot has swapped in at that distance; how many drawing orders it makes; how often it is drawn again for shadows; and the ms saved on his PC when it is hidden (card and processor apart). Rank by the last one.
  - **Also the pieces made in code or kept as `.res`** (cliffs, terraces, quays, roofs, boats, people, nets), not only `.glb` files. Give what an asset keeps in the card's memory beside it if that is cheap to find.
  - **Count in the cloud first** and pick about 30 to 40 candidates; only those are timed on his PC, turns swapped, at High and 1x. What saves less than two equal runs differ is timed together with its kind and marked so, never given a number of its own.
  - **Start from what is known** (`docs/reports/late-town-frames.md`): small parts of houses 5.8 ms, trees 0.7, people 0.6. Look at the small parts of houses first. `layer_test.gd` and `less_painting.json` have most of what is needed.
  - *Done when* `docs/reports/top-20.md` has the table, dearest first, with a small picture of each, one line on what could be done and what he would see of it, and a triangle limit to suggest for each kind of new model. If his PC is not on, publish the count, get the test ready and go on.

## From: the top of the list

- [x] (no version, notes only) **ARCH1 · go, the first job of the new chat (after the look at the shrines) · Finished jobs out of this list, into archive files.** Adam, 30 Dec, 6:21 pm, in the project chat: "YES! move finished jobs to archive - any benefit of moving them to separate archive files so it can read the ones it wants, not all of them?" About half of this list is finished jobs, and it is read again after every chunk. No game code changes, so no version and no game checks.
  - **How:** the part SPLIT, point 1, in `claude/next-run-sheet.md`. In short: about eight files by subject in `claude/archive/`, one index with a line for each job, every job moved word for word, counted before and after. Rules inside finished jobs that still hold stay here, together.
