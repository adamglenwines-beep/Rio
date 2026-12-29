# Plots, checks and cliffs run: the plan and checklist (Adam, 23 Dec 2026)

This file is the whole brief for the run. Do the next unticked chunk, tick it off here with its version, and carry on until every
box is ticked or marked. **A box with a dash, `[-]`, is parked: pass over it.** It gathers every review of 22 and 23 December and Adam's answers to them.
Live when this was written: **v1.339** (`10d8d9c`; the reports after it changed no game code). Fetch first and build on the newest
`godot-v1`.

**Adam is back and looks in often (25 Dec, 6:19 pm).** Show him first tries (see "Show Adam the first try" under the rules), but never stop and wait for him:
go on with something else. He still wants as much of this done as possible.

**UNATTENDED RUN, from 28 Dec 2:09 am (Sydney) UNTIL ADAM SAYS STOP ("keep working until I tell it to stop. That time might be 6 hours, it might be 6 days", 2:16 am). THIS GOES ABOVE EVERY LINE IN THIS FILE THAT SAYS TO WAIT FOR ADAM, ASK HIM, OR SHOW HIM FIRST.**
His words: "this is an unattended run. I won't be looking at the computer for 24 hours, and at the end of 24 hours, I'd like a completed job, or as best completed as possible on all the jobs. Where code needs to make decisions for me, I give it authority to, informing itself from the repo run and previous discussions or game files if needed, but then flagging for me in the handover notes where it's made assumptions on my behalf."
- **Ask nothing and wait for nothing.** Where a job says "ask him", "his feedback" or "wait for his answer": decide it yourself from this file, `claude/`, `docs/`, the game and his earlier words; take the choice nearest to what he has said, and the one easiest to change later; write it down; go on.
- **Pictures of a first try** still go in the chat, for him to see later. They hold nothing up. Judge the work yourself; for looks publish the first version that works (28 Dec, 9:08 am, below), and go to the next job. Do not go on polishing past what the job asks.
- **O12 is built, not only drawn:** make its mock-up, judge it against his words there, then build it with O6 after O11. Keep the mock-up pictures for him.
- **What his authority does not cover:** the lists "Not yet, build nothing", "To talk over with Adam later" and "Flagged by Adam for later" stay unbuilt. His saves and private pictures stay private. Nothing is bought, no extra usage switched on, no force-push, no branch of his deleted.
- **K6 (Godot 4.8) may be published while he is away: he has installed 4.8** (2:16 am). Still last, in a version of its own, when nothing is half done and everything passes on it. Keep the last version for 4.7.2 easy to find (its commit in the handover), and make the first line of the handover say from which version on he must open the game with 4.8.
- **The game must open and play at every published version** (in 4.7.2 until K6 is out, then in 4.8). A job that is not good enough yet stays on its side branch **and is worked on until it is**: there is no hour at which it is dropped. The limit of tries is for polishing looks, not a reason to leave O11, O12 or O6 unfinished: when a way does not work after three tries, take another way.
- **O4 cannot be proved without his PC:** go by the cloud's comparison, park it at 75%, and ask in the handover for 20 minutes of play at 10x.
- **When a usage limit stops you,** go on by yourself after the reset, as the rule "Carry on by yourself" says. Set that up now if it is not.
- **The handover: `claude/handover-2026-12-29-for-adam.md`.** Begin it now and add to it after every job, so that it is right **at any moment**: he may come back after 6 hours or after 6 days. Plain, short sentences. In this order: (1) what is finished, with its version and where to look; (2) **every assumption made on his behalf**, one line each: what was decided, why, and how to change it; (3) what is not finished and how far it is; (4) what he should try first; (5) questions for him, the arrow warning of O12 among them. (6) usage, as the rule "Count the usage after every finished job" says. When every box is ticked, go once more over the jobs whose **function** fell short of what he asked and better them (looks wait for his feedback); then say in the chat that the list is done, and rest. Start nothing that is not on the list.

**NEW, Adam, 28 Dec, 9:08 am. This goes above every line in this file that says otherwise.**
- **Function before looks.** "At the moment, unless stated otherwise, functionality trumps looks." When time or usage must be shared out, what makes the game work comes first.
- **Looks: make the first version that works, publish it, go on.** "1st version of looks then publish. I'll judge the look so far and offer advice on direction through feedback." So no second or third try for looks before he has
  answered, and at the end of the list no going back over looks by yourself. It counts for the jobs in hand too (N5, N26, O1 piece C).
  - A plain fault is not a matter of looks: a hole, something floating or going through a wall, a button that does nothing. Mend those before you publish.
  - Work on function (O11, O6, O12) still goes on until it works, up to three tries for each way.
  - In the handover, put a list "Looks for you to judge": version, where to look, one picture, and in one line what you would change next. Do not wait for his answer.
- **Read the art guide before any job of looks:** `docs/art-guide/README.md` (Adam, 28 Dec, 9:39 am: "Yes please"). It is short and mostly pictures. Put it in the brief of every helper who changes how something looks; the first version is then nearer to what
  he wants. It is a first draft: his newest word counts above it. When he says yes or no to a look, change its line there in the same push.
- **A fresh reviewer for the two big jobs, before they go out** (Adam, same message): **O11**, and **O12 with O6**. Not for small jobs, and not for looks: Adam judges those.
  - A helper who has not built any of it, Opus, high. It gets Adam's words for the job, the version to try and the list of what to look for, not the builders' own praise. It changes no code.
  - It plays as he does: a new town with real clicks, a poor town, a late town, two islands. For O11: no crate lost or doubled, nobody starves for want of carriers, building never stops for good, what the card, the graph and the arrows say is the same as
    what is seen, saving and loading in the middle of a trip, and the speed of the day 122 town. For O12 with O6: what he sets is what really happens, and it can be put back.
  - It writes down only real faults, worst first, each with how to see it again. The builders mend them. **One round;** a second look only at what was mended, and only if the first found something big. Two reviews were 27% of V3's cost.
- **Never rush a job to stay under a size limit, and never leave out a check for it.** See rule 3 of the four usage rules: 250,000 is a checkpoint now.
- **The order of the open jobs is new:** see the first line of "The order".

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
- **Three real tries a chunk, never more, whatever the chunk says** (Adam, 26 Dec). **Looks: one, then publish, then his feedback** (Adam, 28 Dec, 9:08 am). (O4 only: up to five, Adam, 28 Dec.) Then keep or publish the part that works, show him, mark the line `[part: why]` or `[skipped: why]`,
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
- **You choose the model and the effort for each job** (Adam, 28 Dec, 1:25 am: "I'm very happy for Code to decide what model and usage or effort it recommends", "for each of the jobs"). Where this differs from the line above, this one counts.
  - Before you start, go through the open boxes and give each a model and an effort, with the reason in a few words. Show him the list in the run's chat, short and in plain words, and go on without waiting for his answer. Change a choice when a job turns out harder or easier, and say so.
  - High for hard jobs (O4, O1), medium or low for simple ones. **Never max.** xhigh only for a job that is still short after two or three tries.
  - It holds for the helpers. The main chat's own setting is his (high now): tell him when you think he should change it.
  - Finish as quickly as possible, but as well as possible (his wish). Write the model and effort that were really used in the job log, as before.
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
  1. **Never wait longer than 4½ minutes in one go, all the waits of one answer added up** (the adding up: 28 Dec; two to four waits in one answer cost 8.8 of 42.1 units that night). Cut a longer wait into pieces with one short look between them (done or not, one line). After 5 minutes a helper's whole conversation is
     read again at full price: that was more than half of what the net (H2) and V3 cost. Do **not** switch on the one-hour store for helpers as well (`subagentPromptCacheTtl`): both together
     cost more than the short waits alone.
  2. **Three tries at most** (above). P2, T3, V12b and V14 allowed four or five until now. The net's tries 3 to 5 were a third of its cost, for one point out of ten in how natural it looks.
  3. **250,000 tokens is a checkpoint, not a stop** (Adam, 28 Dec, 9:08 am: "Yes"; it takes the place of the hard limit). Quality comes first.
     - **Every helper keeps a notes file from its first step,** and adds to it as it goes: what is done, what is left, what was tried and did not work, what Adam asked for in his own words, and where everything lies.
       Then nothing is lost when its conversation is shortened by itself (at about 365,000) or a fresh helper takes over. Read the notes again after a shortening.
     - **At 250,000:** nearly done, then finish properly, with every check. A lot left, then hand over at the next natural break: commit, notes complete, stop. Never in the middle of a change.
     - The fresh helper reads the notes and Adam's words for the job first, then the code it will change.
     - Do not set conversations to be shortened earlier. The app's own point stays as the safety net.
     - Read the parts of a file that matter, but follow every caller of what you change (`grep` for its name): a part read alone hides what leans on it.
  4. **Count again before this session closes:** `tools/run/job_audit.py` over the last few large chunks, the result beside the first audit. The records are only on this machine. The script now
     counts cheap re-reading at a twentieth of new reading, as the price list has it for Opus 5.6; the first audit used a tenth.
- **Count the usage after every finished job, not at the end** (Adam, 28 Dec, 2:46 am: "Yes, add it"). This run has no planned end, and the records are only on this machine.
  - Run `tools/run/job_audit.py` for the job as soon as it is out, fill in its row in `docs/job-log/new-jobs.md`, and push it with the job. **Write down the effort when a helper is started** (it was "not recorded" for v1.459 to v1.464), so that it is there at the end.
  - **In the handover, a part "Usage":** a small table with one line for each job: model, effort, time working and waiting, units, tries. Under it, in two or three short sentences, which jobs cost more than they should have, and why. Kept up to date with the rest of the handover.
  - A helper that went over 250,000 is named in the handover's usage table with its size. That is for counting, not a fault (28 Dec, 9:08 am).
  - No judge, no helper of its own: a script does the counting.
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
- **Screens speak in pictures** (Adam, 28 Dec, 2:16 am: "you tend to make it very text heavy. I want to get away from the text heavy. Text where essential but short text, not long sentences. Pictures are better"). For every card, menu, message and hover made or changed from now on: an icon, a colour or a number first; words only where a picture cannot say it, at most about five; a longer reason only on hovering, one short line. Never colour alone: a shape too.
- **Speed.** Adam's PC is a GTX 1050 Ti with an i7-3770. Time old and new taking turns. If a chunk costs over about 5% of a frame, or
  lengthens a whole-town redraw or ticking a shape by over about 5%, make it cheaper before going on. Never report cloud times as his.
- Old saves do not matter. Saving and loading within the same version must work.

---

**The finished parts, A to Y, are in `claude/plots-checks-and-cliffs-done.md`** (moved word for word on 27 Dec 2026), with the lines of "The order" and "Honest limits" that belong to them. No need to read them; look there when an open job names one.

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
- [x] v1.533 **K6 · Godot 4.8** (**go**, Adam, 27 Dec: "Move game to Godot 4.8 yes". Asked as: once the jobs in hand are done. So after K7, KA3 and KA9, in one version of its own; then give him the steps of `docs/reports/godot-4.8.md`) ("I'd like to move to that or investigate moving to that"): investigate and report first; the game moves only when he can install 4.8 on his PC.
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
- [x] v1.464 **KA3** · done; its text is in `plots-checks-and-cliffs-done.md`.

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
- [x] v1.464 **KA8** · done; its text is in `plots-checks-and-cliffs-done.md`.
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
- [x] v1.491 **KA9 · go, the very last of all · Any placeable building can stand on a quay** (Adam, 26 Dec, 10:52 pm: "add something else to the codes run at the very end. The ability to put any placeable buildings on a key. So I can't place houses, but I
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
- [x] v1.475 **N25 · The stone base under a building on a slope is hidden with the spring rings.** His small mule stable hangs in the air (`25`). Found and seen in his town (v1.457, the cloud): the base is made, 4 m deep, but `services_changed()` puts it in `springs_mi`, the mesh of the blue spring rings, and
  `_apply_layers()` hides that mesh whenever no building tool is chosen (the clean view, v1.282). Everything else in the same `MeshBuilder` goes with it: pads, stall legs, footings over water. Only the rings belong to the layer; the stonework gets a mesh of its own, always drawn, and it casts a shadow. Before and after:
  `docs/mockups/gaps-and-slopes/item-25-missing-stone-base.jpg`. Test: no tool chosen, the base is there.
- [x] v1.461 **N38 · No sea through a piazza that is being built**, nor in the boxes view. Read: `sync_pads()` lists a town site's piazza at once and `_cut_pads()` cuts the ground away for it, while its paving is laid only when the town is founded (quays already wait for theirs). The boxes view hides the paving with the buildings
  (`services_node.visible`). Bare levelled earth until the paving lies; paving stays in the boxes view.
- [x] v1.462, v1.464 **N8, N19, N29** · done; its text is in `plots-checks-and-cliffs-done.md`.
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
- [x] v1.469 **N35 · Boats come ashore like boats** (`35`). "It looks like it runs along on tracks, or is driven like a car." In his clip a rowed gozzo keeps its speed almost to the berth and swings a quarter turn in half a second to a second, about its own middle, its bow always exactly on the line. **He filmed at 5x.** Take the way off over the last
  15 m or so, a wide bend begun early, the stern sliding a little outwards, one oar holding water while the other pulls, a last small push, a soft touch and a rock. At 1x and 5x; at 10x plainer. After N34, before anything else on boats' movement.

**Batch 4, new things.**
- [x] v1.468 **N11 · The boat ramp is built stone by stone**, as the quay is (K4). It takes one game day from the moment its goods are there.
- [x] v1.462 **N17 · Terraces are built stone by stone, and may be begun before the stone is there**, as quays are (W1, K4). With or straight after K7.
- [x] v1.476 **N1 · A fishing family without a boat fishes from the shore with a rod.** It feeds itself and one other family: 1 fish is carried to the stall or wherever its fish goes. Somebody of the family stands at the water near the house, casts, waits, lands a fish. When it gets a boat, it rows again.
- [x] v1.490 **N5 · Stairs you place yourself**, a button in Logistics (`05`). He clicks the edge of raised ground: piazza, quay, terrace, road. The flight shows before he clicks, says its price and why when it does not fit; it can become a ramp (R1) and be deleted. The goods arrows and everybody's ways use it at once. **After KA3**, which decides how such edges
  join. **"Please give your best of 4 attempts"**: his word for this one job, over the rule of three.
- [x] v1.492 **N5b · go · Everybody takes the shortest suitable trip, placed stairs included** (Adam, 28 Dec: "people should actually walk on placed stairs", then: "No, PPL should only take stairs if it gives them a shorter trip. They should always try to find the shortest suitable trip. **This is a rule for all pathfinding**"). So no preference for stairs. The job: find walkers for whom a placed flight is the shorter suitable trip and who do not take it, and mend that.
- [x] v1.493 **N5c · go · The stop after placing stairs or a ramp, two ways side by side** (Adam, 28 Dec: "Try showing stairs at once and spreading load as you propose and also try the same with C++. This will give us a good comparison and direction"). About half a second today, a ramp up to 1 s.
  - **Way 1:** the stairs show at once; the rest of the work is spread over the next pictures (as v1.487). Same results. It may be published when it works.
  - **Way 2:** the finding of ways once more in C++ on a side branch, same results, timed beside way 1 and beside both together. **A trial: it goes into no version before he has seen the numbers and said yes.** It is the first part of O15's C++ test.
  - For him: one small table with the four (today, spread, C++, both) and what it tells about C++ for the rest of the game.
  - **Measured for this already** (chat, 28 Dec; facts only, no change to the job): `claude/next-run-sheet.md`, the table "What Claude measured" under STEPS. In short: `refresh(false, true)`, as terraces use, halved the usual stop (95 to 46 ms); the very first click after loading was the worst (545 ms), cause not known; the fountain and the cart shed are drawn again for nothing. The rest of that file is still not to be built. The timing script itself: `claude/stairs-click-timing.gd.txt` (how to use it is at its top).
- [x] v1.467 **N2 · The foam at the beach and the rocks, like Adam's pictures** (Adam, 27 Dec, 11 pm: "a marked improvement on ours"; go given with the pictures). Looks only: no boat, depth, wave height or rule changes. One version, then his feedback.
  - **His pictures:** `docs/reference/beach-foam-2026-12-27/`. Look at `00-all-twelve-in-order.jpg` first (the movement), then `00-close-front-holes-collars-web.jpg` (the foam from close by). `01` to `12` are the same stills at full size: open one only when you need it.
  - **What to take from them, the most important first**
    1. **One long front** (stills 4 to 7). The wave comes in as a smooth hump with a dark edge before it and hardly any white. It turns white first at the big boulders, then the white runs sideways until it is nearly one line along the beach. Ours breaks in short patches with gaps.
    2. **A front with thickness** (7 to 10): lumpy, solid white, with a scalloped edge towards the land and a little shade on it. It slows to about a third of its speed as it nears the beach. The white behind it grows from narrow to about three times as wide in a second and a half.
    3. **Holes that open and stretch** (10 to 12). Behind the front the white tears into holes that are longer in the direction the wave runs, not round.
    4. **A collar round each boulder** as the wave passes (7 to 12), wider on the side the wave comes from, and then **a web of thin threads that stays on the water** behind it while the front goes on. The web hardly moves.
    5. **The old wash line** (1 to 6): thin and white on the pebbles, slides back a little, breaks into threads that point down the beach, fades before the next wave is there.
  - **What not to take:** the film's greener water, its pebbles and its boulders. Keep our sea's colours, the floor and the lace of sunlight (KA10). **Not in this job:** water pouring over the boulders, splashes and spray. The film ends before the new wave is at its highest, so keep V14's own times for the sheet on the sand (`live.land.run`).
  - **Read in the code at v1.464, nothing was run. Claude's recommendations; take another way if it does the same:**
    - V14 already has the hard part: waves that turn to the beach, their arrival time everywhere, the sheet on the sand, wet sand. Build on `live_foam()` (`shore_sea.gdshaderinc`), `shore_on_sand()` (`shore_waves.gdshaderinc`) and the wash round rocks in `water.gdshader`. No new wave system.
    - Long front: `live.part` (0.42, 0.53) makes the gaps. Let the white start where the pattern is high and widen along the crest as the water gets shallower, so that the gaps close on the way in. Start beside boulders: the distance to rocks is in `wash_tex` already.
    - Holes: the foam picture is laid flat on the map and does not know the wave's direction. `gt`, worked out just above for `runs`, points along it. Turning the picture by it at every dot may tear or swim where the shore bends: try a few reads smeared along `gt`, or a second foam picture with long holes, laid in a few fixed directions and blended.
    - Thickness: from the same foam value, a small tilt for the light and a slightly darker, bluer rear edge. No real geometry.
    - Collar and web: both can come from `wash_tex` and the time since the crest passed. The collar opens outwards and thins; the web fades slowly in place, so nothing needs to remember the last picture.
    - The sea and the sand draw the front with two different pieces of code. Give both the same foam, so that no seam shows where the wave leaves the water.
  - **Where:** full strength on open beaches only. In coves, harbours and behind breakwalls the calm of V14 stays, and boats at berths and landing beaches must not lie in surf all day. Judge at Cala del Ceppo and on one open beach of another island.
  - **How far it can get** (Claude, told to him): about 70 to 80% of this look from his usual height, about half from close up. Do not spend tries on the last part of the close view.
  - **Speed:** the old rule holds, not over about 5% of a frame. The sea is one of the dearest things on his PC. Work the foam out only near land, and use the plainer foam from far off. One Test tools switch, "Sea: long foam fronts", so that he can time old and new himself (Claude's pick). Cloud times are not his.
  - **Show him:** a short clip of two whole waves (about 14 s, 1x) from his usual height and one from close up, old beside new, and a row of stills in the order of his sheet. Movement cannot be judged from one still.
  - **When:** after batch 5 and N35, or beside them if nothing else in hand changes the sea's shaders. Never at the same time as K6.
- [x] v1.472 **N41 · The night sky** (`41b` is the target: the sky only). Now `sky.gdshader` draws stars as square cells, few and large. Small round stars of many sizes and slightly different colours, a Milky Way with dark lanes, a little twinkle, fading at the horizon and in the evening and morning light, turning slowly with the night, behind the
  clouds. Not so bright that the town's windows lose. All of it in the sky's shader or one picture made by us; time it.
- [x] v1.465 **N12 · Music: three recordings to begin with**, no more. In the Menu a volume and an off switch. One piece, then some minutes of quiet, then the next; soft beginnings and ends; silent in a pause. The file beside its licence in `godot/music/`; composer, players, licence and link in `CREDITS.md` and in the game's own credits.
  1. **Paganini (from Genoa), Sonata Op. 3 No. 6, Andante**, violin and guitar, 2:27. Yiyang Shi and Yuan Cao. Creative Commons Attribution 3.0. File 123663 on https://imslp.org/wiki/6_Sonatas%2C_Op.3_(Paganini%2C_Niccol%C3%B2)
  2. **Braga, "Angel's Serenade"**, mandolin with orchestra, 2:40, a record of 1905 with its crackle. Valentine Abt. Public Domain Mark. https://commons.wikimedia.org/wiki/File:Valentine_Abt_-_AngelsSerenade1905.ogg
  3. **Vivaldi, "Winter", Largo**, 2:12. John Harrison with the Wichita State University Chamber Players. Creative Commons Attribution-ShareAlike 3.0: name them, and leave the recording as it is, under the same licence. Track 11 of https://archive.org/details/The_Four_Seasons_Vivaldi-10361
  If a page says something else about its licence than is written here, leave that piece out and tell him. He has not heard them yet: each must be easy to take out.

**Batch 5, slopes and gaps** ("go": his ticks in the chat, 27 Dec, afternoon). The pictures are the target: `docs/mockups/gaps-and-slopes/`, drawn over his own town at v1.457; `drawn-with.gd.txt` there is the script that drew them, rough but working (cutting the ground, walls, steps, crops). Not in hand yet: these are for after the break
(see "The next break" in "The order"). One version of each, then his feedback.
- [x] v1.486 **N26 · Placed buildings sit at the midpoint of their slope.** ("Yes, add it", to: "at the midpoint, cut into the hill behind and with a stone terrace in front, as in the mock-up".) `item-26-buildings-on-slopes.jpg`. After N25 and KA3.
  - The floor is halfway between the lowest and the highest ground under the building's outline. Now the chapel (`own_base`) takes the ground under its middle and its apron hangs in the air, and the small mule stable (`base_low`) takes the highest corner.
  - Where the hill stands higher it is cut away, with a low stone wall holding it back. Where it is lower, the building stands on a walled stone terrace of the town's own stone. In the mock-up: 0.5 to 0.75 m of paving at the sides and back, 2.9 m in front of the chapel, 1.15 m in front of the stable.
  - Steps from the door's side down to the ground. When the fall in front is too much for them (the stable: about 2 m, straight over the lane), a level way in from the side, where the hill is as high as the floor. People, mules and carriers really go that way.
  - The terrace is ground like any other: the rules' height, walking, plants, cart roads (N20) and the ghost before he clicks all know it, and it needs its room free of lanes, houses and other buildings. On nearly level ground nothing changes. Placed buildings only: no houses, wells, piazzas or harbour pieces. The
    churches and the lime kiln have their own way of sitting on a slope: leave them, unless they look wrong beside the others. No extra price for now (Claude's pick, told to him).
- [x] v1.495 **N14, N15 · One tool that fills the gaps between houses.** `item-14-small-pocket.jpg`, `item-15-larger-gap-from-the-lane.jpg`, `item-15-larger-gap-from-above.jpg`. After N26, which cuts and walls the ground in the same way. It also answers "The gaps left inside a ring of houses", further down.
  - He points at free ground that is shut in by houses, walls, lanes or a piazza; the gap is outlined; he clicks and chooses what fills it, each choice with its picture and price. The tool makes the small terraces, walls and steps by itself, and it can be deleted again.
  - **Small pocket** (up to about 15 m2): pots and a stone bench; fishing gear; a lemon tree and a bench. All three.
  - **Larger gap:** a cobbled court; a lemon garden; a vegetable plot. All three. **The vegetable plot is only for its looks for now** ("just visuals for now"): no new food, nobody works there, nothing is sold. The lemon garden and the court are for looks too (Claude's pick, told to him).
  - **"Informed by surrounding environment or buildings"** (his own words, added to the small pocket's choices). Taken as: what the tool offers first, and the pieces it puts there, follow what stands round the gap, and he can still choose another. By the harbour or fishing houses, nets and pots; by an osteria or a piazza, bench and flower
    pots; by lemon growers or gardens, the lemon tree. Colours, stone and pots follow the houses beside it. The same for the larger gap where it makes sense.
  - Doors, stairs, ways, the kiln's mouth and stalls stay free, and people can walk in from the lane. If he draws plots over a filled gap, it gives way, and the game says so. In the mock-up a pot stands a little inside the house wall and the handcart is in the way by the kiln: do better. Use the game's own plants where there are any.
  - **Not beside the sea** (Adam, 28 Dec, on the first pictures: "These mock-ups are good, but where you've got the vegetable garden going out into the ocean, I dislike. Nothing should appear there, it's too close to the ocean."): ground near the water is no part of a gap, for every filling.

**Waiting for Adam. Not jobs yet: build nothing of these.**
- **N3**, how long foods keep. **N39, N40**, the screen for new towns and fleets (first a mock-up). **N21, N31**, hunger, cold and people without a home. **N22** rain. **N24** lamps, strings of lights and bunting. **N27**, the money, with upkeep for quays and
  breakwalls. To talk over, one at a time.

## Part O: Adam's feedback on v1.464 (added 28 Dec 2026, 1:20 am)
His pictures and two saves: Rio-reference, branch `main`, `briefs/adam-feedback-2026-12-28/`. **Private: never into this repo, and the saves never to GitHub's machines.** Read in the code at v1.464; nothing was run.

**Answered, nothing to build:** boats at a real speed (N34) "Right as it is". Bare hills and the slower start: good. Terrace walls, 2.4 m and their speed: fine for now. The 12 trade houses without a big door: fine for now. Gorgona's stone, the winch, the upgrade marks, faster growth, rooms behind windows, moving sunlight: good. Terrace stone beside lanes: "adequate for now". The rest of v1.456 to v1.463: "all look good".

- [x] v1.479, v1.481, v1.485 **O1 · go · KA3, try 2** ("Mend the faults listed above and do a second try"; "Better, but some issues still found"). Before N5 and N26, which build on it. In pieces, a fresh helper for each (KA3's helpers grew too big).
  - **His new picture** (`ka3-road-over-the-steps-boxes-view.png`, `slot-9-day-75.save`): a lane ends as a thin sheet over the top of a flight of steps, with a dark gap under its edge; small dark slits at the side of the flight and in the cobbles where two pavings meet. Find that spot in the save first.
  - **The four known faults:** a slanting road at a quay ends in two flights turned against each other; the hole of 1 to 2 m in the outer wall round the piazza at Cala dello Spalmatoio; more tufts and flat stones in the earth beside steps, as in his target picture; the slits in the cut hill beside a house (`cut-face-slits-half-done.patch`).
  - Show him try 1 beside try 2, the same views, his new spot among them. Then his feedback: no try 3 without it.
- [x] v1.473 **O2 · go · The olive press is a house, not a building of its own** ("So wrong. For one it's far too big a footprint"; "actually just make it a new house type for now"; "add new assets or procedurally generated elements for this"). **Round 1 only, then his feedback.**
  - Its footprint and shape come from the ordinary house rules, as any plot's. It may go up to 3 storeys, but not outwards. Today it is a fixed building of 12 by 7 m, one storey (`main.gd`, "Press").
  - "Keep the icon where it is under placed buildings, but place one by selecting a house and colouring it in like we do currently." So its button stays among the placed buildings; pressing it starts choosing a house, as the house functions do. `osteria_house` (O1 of v1.215) is a pattern to follow.
  - **Not in the row of house functions:** "house function is currently at max display capacity" (`press-from-above-and-function-row.png`: the row runs off both sides at 1920 wide). Do not add the press to it. How that row is laid out is job O17.
  - It should be known as a press from the lane: for example the stone mill, pressing mats, oil jars, a wide work door where it meets the ground. They stand clear of doors and the lane.
  - Claude's picks, to be told to him: one press still serves 3 grower families, at the same price of 40 coin; the family of the house works the press. The big building is no longer offered. Old saves do not matter.
- [x] v1.471 **O3 · go · The rope man's new clothes for his other movements** ("Good. Give the other movements the same clothes"): rowing, hauling, the net. Clothes, legs and boots only; the movements he has passed do not change.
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
- [x] v1.474 **O5 · go · The production graph shows what is thrown out at the end of the day** (Adam, 28 Dec, 1:50 am: "the fish production graph also really needs to show how much fish is thrown out at the end of the day").
  - **It shows 0 now, and that is wrong.** Read in `slot-8-day-122.save`: in Porto Vecchio `live_fish` counts 1,783 crates of food spoiled out of about 7,400 (fish, anchovies, lemons and the rest together; 1,740 of them on stalls), while the records of days 101 to 122 say `lost` 0 for fish, anchovies and lemons, and put everything not eaten at home under "bought". `records.gd` takes the day from the daily sum (`work.goods`), not from what the live foods really did.
  - So: for each food carried live, made, eaten, sold, salted, sent away and **spoiled** come from the live count, for each good and each day. The live count has no spoiled for each food yet (`T.count.spoiled`, `spoiled_at` by place): give it one. Made = eaten + sold + salted + sent + spoiled + what is still there, to the last crate, with a test.
  - On the graph: thrown out in a colour of its own, in the main picture and not only in the small "Lost" one, and in words under it: **"Spoiled last night: 9 fish"** (his word, 1:54 am: "spoiled", not "thrown out"; so everywhere on this screen). The same for every food that spoils. The records are for each town, so both towns too.
  - Rules and numbers of the game do not change. One version, then his feedback.
- [x] v1.502 **O6 · go · Mules and carts carry mixed goods** (same message: "I want mules and carts to be able to carry a mixture of goods, so they don't have to carry, for example, 12 lemons. They could carry 4 fish, 4 lemons, 4 salted fish"). He wished for it on 15 Dec too.
  - **Read, not run:** a load may hold several foods already (`items` in `live_fish.gd` name the food of each crate, and `_store_pass()` fills up from a link's `goods`), but a trip has only **one** place to go to, and most stalls sell one food. So in play a load is of one kind. A mixed load therefore needs **a round with more than one stop**: load at the store house, first stall, next stall, back.
  - Claude's picks, to be told to him: the stops are stalls near each other or on the way, at most 3; what spoils soonest and the stall that is shortest go first; the room (mule 12, cart 36, stone 2 spaces) and the rule "who would leave fullest goes first" count the whole load; a market's daily cap holds at each stop. People may do the same if it costs nothing extra. The other way too: on the way to a store house one mule may empty several boats or makers near each other.
  - Foods first, as they are the goods carried live. Goods still on the daily sum (wood, stone, clay and so on) only where it is easy; otherwise say so and leave them for later.
  - A click on the carrier and the number over it show each kind ("4 fish, 4 lemons, 4 salted fish"). Goods arrows stay true for each good (K3).
  - A lane or stall taken away in the middle of a round: the rest goes on to the next stop, or back. Saving in the middle of a round works. No crate is lost or doubled: the count test of the live foods.
  - It must not bring the freezes back: time it against the version that O4 ends with.
- [x] v1.478 **O7 · go · The salting house takes the leftover fish, carried late in the day** (Adam, 28 Dec, 1:54 am: "Yes, let's try leftovers being carried late in the day"; he wants it to be a strong reason to build one, and to build it close to the markets).
  - **Now** (`works.json`, `Works.wants`): it takes one share from each fishing family **before** the catch reaches the stalls, 6 fish or nothing, with 2 salt. In his save (7 fishing families) the second house stands idle. That way of taking fish goes.
  - **New:** families shop first. Late in the afternoon, before the last call for trips, porters (or a mule that is free) carry the fish that would spoil that night to the nearest salting house in reach: from the stalls, and also from landing places and store houses. Fish that a family has set out for is not touched. What has arrived by the time fish spoils (22:00) is saved. Nothing teleports.
  - Any amount counts, not only 6. Claude's picks, all in data: up to 20 a day for each house; **1 salt for 2 fish** (Adam, 2:06 am: "use more salt in the recipe"; it was 1 for 3); fish, tuna and anchovies, not shellfish or lemons. Next morning it is salted fish, and it is carried to the store house. It stops when the town holds as much salted fish as its limit allows, or has no salt, and its card says so.
  - Its card says what it did: "Saved 9 fish last night. 4 spoiled: too far to carry", or no salt, or full.
  - A setting to salt part of the catch first, for export, was offered to him and he has not answered: **do not build it.**
  - After O5, so that he can see on the graph what it saves. One version, then his feedback.
- [x] v1.477 **O8 · go · Lemons do not spoil** (same message: "Lemons shouldn't perish"). `time.json` keeps.lemons is 2 sunrises now (that was Claude's pick). Make it never, as firewood and salted fish.
  - **They must not pile up without end:** his town picks up to 70 a day and families do not use them all. So growers rest while the town holds enough (Claude's pick: the town's own limit where limits are on, otherwise about three days of what it uses), and the grower's card says why. Old crates of one kind at one place are kept as one heap, so that the live count does not grow longer every day.
  - Small: numbers and words. Beside O5.
- [x] v1.477 **O9 · go · What keeps and what spoils** (Adam, 28 Dec, 2:06 am). Together with O8. Numbers and words, except for the makers' rest.
  - **All seafood spoils at one moment:** fish, anchovies, tuna and shellfish at 22:00 on the day after landing (`real_carry.json` fish.spoil_hour, spoil_days; the others go at the end of the day now). Salted fish never. O7 collects before that hour.
  - **Bread does not spoil** ("Remove bread as a perishable item").
  - **Olive oil and wine keep** ("They should keep"): `keeps_days` is 1 for them now, so what is not sold goes at the end of the day. Pottery and clothing have the same fault (day 122 of his save: 23 pottery, 32 clothing and 17 wine lost in one day): they keep too (Claude's pick, he was told).
  - What keeps must not pile up without end: makers rest at the town's limit, as the lemon growers do in O8, and their card says so.
- [x] v1.466 **O10 · go · The goods arrows glide three times as fast** (same message). `track.json` move.busy 1.3 to 3.9, move.idle 0.35 to 1.05. The looks only, not the carriers.
- [x] v1.482, v1.496 **O11 · go · Every good is carried live** (same message: "Change so all food and goods and resources, so wood, stone, clay, etc., are carried live"; "I would rather you just do it all and then I play it").
  - Today only the foods in `real_carry.json` live_foods are. Wood and firewood, stone, clay, lime, tiles, fibre and cloth, clothing, pottery, wine, oil, salt, grain, flour, luxuries and building materials still go by the daily sum (`trades.gd`, `carrying.json`). All of them become crates that lie somewhere and are moved by somebody you can see, by the rules the foods have: one speed, the loads (stone 2 spaces), who leaves fullest goes first, a count that never loses or doubles a crate. Makers are supplied, and works, building sites and boats are loaded, from what is really there.
  - **The biggest job of this part.** Cut it into steps, a fresh helper for each, on a side branch. **He gets it as one version when all goods are done**, not good by good. Play the scripted game against the old one: say what changes in coin, growth and hunger, and tune so that a town does not starve for want of carriers.
  - The graph (O5), the records and the arrows take every good from the live count.
  - **Speed decides whether it goes out.** Many more loads will be under way. Time his day 122 town at 10x against the version O4 ends with: no new freezes, not over about 5% of a frame. Far-off carriers may be drawn cheaply or not at all, but they are always counted.
- [x] v1.502 **O12 · go: mock-up, then build it (see UNATTENDED RUN at the top) · He decides who delivers where, on the map** (same message: "please add it to codes list for a mock-up"). Pictures made over the running game, in his town, day; from his height. His town's pictures go to `Rio-reference`. Beside other jobs; it changes no game code. **Then judge it yourself and build it** (he is away: see the top).
  - **Picture 1, "Deliver to":** he clicks a building, then "Deliver to". The rest of the map loses most of its colour; only the buildings that this good can go to keep theirs, each with a green, yellow or red mark for how long the trip is. Too far or not possible: faint, with the reason. One click chooses, and the normal view comes back with the goods arrows of that building. "Nearest" is a choice and **stays the default: a player who changes nothing sees no difference**.
  - **Picture 2, who may carry, in icons** (Adam's idea, 2:16 am; he has tried a clickable mock-up of it, 2:25 am: "Let's go with that for now"): beside each arrow of the good that is shown sits a small pill with three icons, **porter, mule, cart**. Each is in one of three states: **allow** (plain), **prefer** (gold, with a star), **forbid** (faded, with a **red** line through it, his word). **Not as a traffic light:** he took that back (2:30 am), because green, yellow and red are the length of the trip on the arrow. His example: porters forbidden, carts preferred, mules allowed.
    - From far off the pill shows only where he has changed something; hovering over an arrow, or coming close, shows it on the others. So a map nobody touched stays clean.
    - One click on an icon goes to the next state: allow, prefer, forbid. It works at once, no OK button. Right click on the pill: back to normal.
    - **Control and click on an icon: the same for every route of that good in this town** (go; he took Shift back, 2:30 am: "How about we just hold Alt or Control?"; Control, because Alt and dragging turns the view). All its pills change together, so that he sees it. Control keeps its other uses (undo, quick save, on the plots) wherever the pointer is not on a pill. Shift stays with upgrading houses only.
    - **Prefer** = goes first when it is free; the allowed ones step in when it is not. If two are preferred, they share, by the rule "who would leave fullest". **All allowed is the default**, as the game does it now.
    - The last one cannot be forbidden: the icon shakes and stays, so that no route is ever shut by mistake.
    - A cart where the way has steps: greyed, with a small stair on it; hovering says "Steps on this route". If the steps go, his earlier choice comes back.
    - The good's own icon and the trip's green, yellow or red stay on the arrow as now. No sentences anywhere on it.
  - **Leave out for now:** the warning on an arrow when goods wait. He wants to be asked about it again once he has judged the first version (see "To talk over").
  - What is there already: the "Deliver to" button on a house that makes a live food (it steps through the choices by name, `deliver_row` in `field_screens.gd`), mules locked to one building, a store house's own stalls.
  - Building it comes after O11, for all goods at once, **together with O6 (mixed loads)**, because a round with several goods has to obey the choice made for each of them. So O6 is built here, too.
- [x] v1.480 **O13 · go · Fertility by island** (his idea, after Manor Lords; "The fertility idea is great", "Agree with your fertility for now. Yes, happy with the table and your ideas", 2:30 am). After O11.
  - **All of it stands behind the terrace icon** (2:35 am), in two ways:
    1. **By itself:** he clicks a terrace crop there (olives, say), and the fertility for olives shows while that tool is in his hand. The same for lemons, vines and the salt pans.
    2. **A button of its own there, "Fertility":** a layer he turns on and off without building anything, "pretty much same as Manor Lords". It opens on one crop, with a small column of icons to go down: olives, vines, lemons, salt. One click changes the crop, a second click on the button (or Esc) puts the layer away. It stays on while he moves the view and goes to another island.
  - The ground turns green, yellow or red in a soft wash over the land. **Green** full harvest, **yellow** half, **red** cannot be planted. A shape beside the colour (full, half, crossed), for whoever cannot tell them apart. No resting of the soil.
  - **The table he agreed to:**

    | Island | Lemons | Vines | Olives | Salt |
    |---|---|---|---|---|
    | Capraia | some areas | some areas | none | none |
    | Gorgona | none | everywhere | some areas | none |
    | Palmaria | everywhere | none | some areas | yes |
    | Giannutri | none | some areas | everywhere | yes |

  - Claude's picks: "everywhere" = green, with some yellow high up; "some areas" = green patches of a clear size, yellow round them, red between, large enough and near enough to each spring that a town can live there; the same map in every game; numbers in the islands' data. The chart of an island shows by small icons what grows there, before he founds a town.
  - No olives on Capraia any more, so no oil from there: levels 4 and 5 need it by boat. The scripted game must still get a first town to level 3 without a second island; say what changed. Old saves do not matter. No island's ground is changed.
- [x] v1.483 **O14 · go · Salt pans, and dearer imported salt** (same message). After O13.
  - **Its button is behind the terrace icon too** (2:35 am), beside the crops.
  - A placed work by the sea, **large: about 600 square metres. He only clicks the place; the game finds the shape** ("rather than drawing the outline ourselves like a plot, I'd be happy for us just to place a salt pan area, and the game chooses how to fill it in that space"). Low stepped pools that follow the ground and the shore, at least about 8 m wide, at most 2 m from lowest to highest, round rocks and whatever stands there. The outline shows under the pointer before he clicks; where there is no room it says so with a red outline. Only where O13 allows salt: **Palmaria and Giannutri**. An island for salt is what he is after, so several side by side must look good. Measured: the largest pieces of such ground are about 2,570 m2 on Palmaria and 2,300 m2 on Giannutri.
  - Claude's picks, in data: two families work one; about 20 salt a day in summer, 10 in spring and autumn, none in winter; the pools look dry, wet or white by the season; small white heaps, wooden rakes, a hut. The salt is carried live to the store house and goes by boat to other towns, or is sold to the trading ship. Not timed on his card: keep the pools cheap to draw.
  - **Imported salt costs 3 coins instead of 1**, from the version in which the pans come. With 1 salt for 2 fish a salted fish would then cost 1.5 coins in bought salt and sell for 1, so salted fish sells for 2 (Claude's pick): bought salt leaves a little, salt of one's own leaves much more.
  - One version, up to three tries for its look.
- [x] v1.487 **Stops · added by the run · Fewer stops** (his PC's test 6: more stops since v1.477; his words: "slowing the game down is a concern for me"). Nothing he sees or counts changes.
- [x] v1.505 **Stops2 · added by the run · The stop a moment after a road or a building.** Found while v1.497 was checked. Nothing he counts changes.
- [x] v1.506 **O15 · go · A test town of several hundred families** (Adam, 28 Dec, in the run's chat: "Yeah, probably add step 3 on the list"; he could get to 1,000 families and will share the game with people whose computers are weaker or stronger than his). After O11, or on the newest version if O11 is held back.
  - A made-up town, never his own, at about 250, 500 and 1,000 families. Measure at 1x and 10x: frozen seconds for each minute played, what an ordinary frame costs by piece (rules, carrying, people, houses, drawing), memory, loading and saving. Say what breaks first and at what size.
  - Measuring only: mend nothing here, change nothing he sees. A short report in `docs/reports/`, in plain words, the cloud's times called the cloud's. It is what he decides on C++ with (carrying only, or more).
  - **With a C++ test** (Adam, 28 Dec: "Remember as well we were going to do a C++ test, so this may also improve speed"). After O11's rules are settled, so that nothing is written twice. The part that costs the most computing by then (likely the live carrying,
    `live_fish.gd` and its helpers) is written once more in C++ on a side branch and played beside the GDScript one on the same towns: the check words must be exactly the same, and the report says how much faster it is, in `late` and in the test towns.
    **A test only: it goes into no version before he has seen the numbers and said yes.** Say also what it cannot help (drawing), and what it costs him (a compiled file for each kind of computer, and rules that are harder to change).
  - **Claude builds the towns, not he** (Adam, 28 Dec, about 3:25 pm: "ok you build it"; "if possible save yours and give me the save files"). By a script, the same layout at 250, 500 and 1,000 families, so that they can be made again for each version. **Save each as an ordinary saved game and give him the files,** with how to put them into a slot that is free, never over one of his own. Check the results against his own late towns too (this machine only).
- [x] v1.500 **O16 · go · The furniture maker** (Adam, 28 Dec, 2:35 am: "you just decide for me for now"; earlier: "a building, like a residential building or house", furniture "consumed maybe only once a month"). After O11. Everything below is Claude's pick: list it in the handover.
  - **A house function, in the smaller menu of O17**, not among the placed buildings (this is how his words of 2:37 and 2:40 am are read; put it in the handover). The olive press stays among the placed buildings, as he said.
  - **Families from level 3 up want it** (confirmed by him, 2:37 am: "let's try it with level 3 houses"): one piece a month, that is every 4 sunrises. Levels 1 and 2 do not ask for it. A family without it does not fall a level and does not go hungry: it pays a little less rent, and it does not move up to level 4 until it has had a piece.
  - One piece takes 2 wood from the town's stock, carried live. One family makes 3 pieces a sunrise, enough for 12 families. It keeps, and the maker rests at the town's limit. Families fetch it at the maker's door, so no new stall is needed. Surplus goes by boat or to the trading ship, at 3 coins (tune with the scripted game).
  - **Nothing stands outside it** (his word, 2:37 am: "I don't want to see planks, workbench, or finished chairs outside"). The house looks as it did; only its function's colour and icon show what it is, as with the others.
- [x] v1.466 **O17 · go · The row of house functions takes less room** (Adam, 28 Dec, 2:40 am: "I meant not smaller placed buildings menu, I meant smaller building functions menu, because currently the building functions that exist take up the entire screen"; 2:37 am: "compress those so they don't take up as much space on the screen. Use Manor Lords as inspiration. It has icons that you can hover over"). **An earlier wording of this job was about the placed buildings: that was a misunderstanding, leave that menu as it is.** Before O2 and O16.
  - Today the 15 functions (`play.json` functions) stand in one row that runs off both sides at 1920 wide (`press-from-above-and-function-row.png`). **Now: small square icons only, close together, with no words on them,** in two short rows in the middle, about a third of the screen wide at most, with room for five more.
  - **The whole background of each icon is its function's own colour**, the one its houses are painted in on the map (Adam, 2:41 am: "color coded to their actual color"). The picture on it must stay clear on every colour, light or dark. The chosen one has a bright edge. A small number shows how many houses have it.
  - **Hovering** shows a small card: the name, what it makes as an icon, and one short line at most. What cannot be chosen for this house is dimmed, with the reason in a few words on hovering ("No olives near").
  - **In order of level, from left to right** (Adam, 2:41 am; he agreed to this table, 2:42 am), with a small gap between the groups and 1, 2, 3 or 4 small house marks above each, no words:
    1. home, fishing, woodcutter, quarry
    2. anchovies, lemons, plain cloth (fibre), baker
    3. winemaker, osteria, clothing workshop, clay digger, furniture maker (O16, when it is there)
    4. shellfish, potter, olive grower
    The order only says when a family first asks for the good. It locks nothing: every function can be chosen as early as now. The order stands in data. Use the icons there are; make missing ones in the same style. Keys stay as they are.
  - One version, with a picture of before and after.
- **Not yet, build nothing. To be talked over with him:**
  - **Better food for richer houses** ("a level 4 house or a level 3 house, for example, might want shellfish, but a level 1 house [...] might just want fish"). Level 4 asks for a delicacy already (shellfish or salted fish).

## Part Q: the code itself, and tools for finding faults (Adam, 28 Dec 2026)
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

## Part R: new cards, approved from mock-ups (Adam, 28 Dec 2026, 10:23 am)
Pictures and page sources: `docs/mockups/new-cards/` (`dock-routes.png`, `production.png`, `house-ready.png`, `house-not-ready.png`, `store-house.png`, `store-house-warnings.png`, `dock-boats.png`, `dock-boats-order.png`, `new-town-spring.png`, `new-town-too-few-boats.png`, `new-town-ready.png`; the `.dc.html` files give exact sizes, colours and fonts; their picture addresses do not open outside the canvas, use the game's own icons).
Pictures and icons first, few words, no long sentences (his rule of 28 Dec). Function before looks: a working first version, publish it, then he judges it. The numbers in the mock-ups are examples; show only what the game really holds.
- [x] v1.497 **UI1 · go · The dock card, Routes page.** As `dock-routes.png`: free and owned boats along the top, one row a route, the map with the routes on the right, and the picked route's controls under the map. It replaces today's rows of buttons on that page; everything they can do
  must still be possible (which store it loads from and lands in, by land, no-dock towns, new town sites). The Boats and New town pages are drawn and approved since 28 Dec, 3:44 pm: **UI5 and UI6 below**.
- [x] v1.497 **UI2 · go · The production screen.** As `production.png`: made against wanted in two bars for each good, a warning where it runs short, and on the right the picked good's line over time, how much is short and what would mend it. "To fix it" names only a cause the game really knows; with none known, leave the box out.
- [x] v1.508 **UI3 · go · The house card** (Adam, 28 Dec, 2:59 pm: approved). As `house-ready.png` and `house-not-ready.png` (page sources `house*.dc.html`). It replaces today's house card; everything that card can do must still be possible. The empty box under the title is a picture of the house itself; the town behind is not drawn.
  - Top to bottom: the kind of house and the town; "Level 2" under it; the picture, with the level as diamonds and the work picker at its right; the families, each with what it is doing; Market needs and Town needs as round pictures (whole gold ring = met, dashed red = not met, amber with 0 = met but none left at home); the "Upgrade to Level 3" bar; and under it "New needs at level 3".
  - The bar is **green when it can be upgraded**, dark when it cannot. Pointing at it opens the box beside the card: a green tick or red cross, the picture, and two columns, **Need** and **Have** (his layout; "5/4" confused him). Under a line, what is gained, in gold: families, and what the house makes more of a day. **The numbers in the pictures are examples (the +5 fish too): show the game's real ones, and leave a line out where nothing is gained.**
  - Pointing at a need opens the same box with where it comes from and how far it is, and an arc to that place in the town.
  - New: each family has a surname that it keeps (Ligurian ones, from a list in data), and its line says only what the game really knows it is doing.
- [x] v1.510 **SH1 · go · The store house: new rules** (Adam, 28 Dec, 1:27, 1:41 and 2:59 pm). With UI4, which is no use without it. All numbers in data.
  1. **Space.** Level 1 holds **100**, Level 2 **200**, shared by all goods; stone takes 2, everything else 1. So 100 of one good or any mixture. What an old or new game already holds above that is never thrown away: the store is over-full and takes nothing more in.
  2. **A range for each good:** below the low number it is fetched, and then up to the high one. Between the two nobody sets out for it only because it is not full.
  3. **Goods not allowed** here are not brought. What is there already stays until it is used.
  4. **Supplied by** and **Deliver to**: as many places as he likes on each (his words: "a generous cap"). With none picked it is as now: the nearest that can. Use what is there: "Deliver to" on the fishing houses (RC4), the store's stalls that can be switched off, **and what O12 has built by then. O12 and this card change the same setting: one system, seen from the map or from the card, never two.**
  5. **Full loads.** A carrier that fills a store waits until there is a full load for it (what it may empty on one round counts), **unless** the store has none of that good, the food would spoil that night, or the maker has no room left and would have to stop. This is for filling stores only, never for stalls. Why: a day's walk that brings back one fish.
  6. **Workers.** Porters, mules and carts can each be locked to this store (mules can already, C1). Level 2 gives 2 more porters' places (Claude's pick). What Level 2 costs: Claude's pick, like a house's upgrade.
  7. **It must play well untouched:** sensible ranges and everything allowed from the start, and one good must not be able to fill the whole store. Check one of his late towns with the new limit before it goes out: with 100 spaces a town may need a second store or Level 2, and its card has to say so ("Full"). If towns stand still because of it, raise the numbers and tell him.
  - **Not now** (his words: "skip this for now for ease and come back to later"): an Empty out button, and emptying before Delete.
- [x] v1.510 **UI4 · go · The store house card** (approved with UI3). As `store-house.png` and `store-house-warnings.png`. The space bar on the picture; goods as pictures with the amount and a small bar (green = the range, the mark = what is there; red number = below the low one; red circle = not allowed); allow all / none; Supplied by and Deliver to as round pictures with a +; porters, mules and carts with a lock; the upgrade bar as on the house card.
  - A good's box: the range with two handles, "Fetch below" and "Fill to" with - and +, and "Never store it here". Its arcs in the town: blue comes in, gold goes out, red = no way there.
  - After + he clicks the building in the town. Every place that can be picked lights up.
  - **A small tag over the store** while its card is open (Adam, 28 Dec, 3:12 pm; seen in Whiskerwood): the picture of each good that is wanted or coming, with two numbers, **"Requested 25"** and **"On the way 4"**. Requested = what is still wanted up to the high number and that nobody is bringing yet; On the way = what is being carried here now. Use his words, not "Inbound". A good with neither is not shown.
  - **The "!" at the top right** shows only when something is wrong; its box names the place or the good and the reason in two or three words ("Osteria: No way there", "Bread: No supplier", "Full").
- **Changed 10:39 am: all cards take the dark style of the new house card** (Adam: "I do love the current house card mock-up graphics style. Please apply that style to the other cards"). The layouts stay as approved; the cream colours do not. **The dark pictures are in** (28 Dec): `dock-routes.png` and `production.png` are the new ones. UI1 and UI2 may start in their turn.
- [x] v1.498 **UI5 · go · The dock card, Boats page** (Adam, 28 Dec, 3:44 pm: "approved as is"). After UI1, which makes the card. As `dock-boats.png` and `dock-boats-order.png`. It replaces today's lines of text; everything that page can do must still be possible.
  1. **The list:** every boat of the town and its job (free, fishing, on a route, at an outpost, exploring, founding, being built), with what it carries and when it is there or home. Boats doing the same thing share a row ("x3").
  2. **The map:** each boat where it really is now, with its time. Picking a row or a boat marks both. Under the map: "Take off route" for a route's boat, "Explore" for a free one, "Show me" moves the camera there.
  3. **Exploring:** an uncharted island is dimmed with a "?". Clicking it shows Need and Have, when the boat is home, and one button to send it.
  4. **Order a boat:** which town, which boat, how many, with Need and Have. Wood and coin come from the town that is picked, and its own boatyard builds.
  5. **A town without a boatyard cannot order** (his words: "can't order a boat if its town doesn't have a boatyard - is greyed out and hovering over says why"). Its row is grey and cannot be picked; pointing at it says "No boatyard". No other town builds for it. If no town has one, the order button is grey in the same way.
     The other reasons the game has for refusing (no free boatwright, orders full) grey it the same way, each with its own short reason.
- [x] v1.503 **UI6 · go · The dock card, New town page, with fleets** (same message; his points 39 and 40 of 27 Dec). After UI5. As `new-town-spring.png`, `new-town-too-few-boats.png` and `new-town-ready.png`.
  1. **Place first, in the real world:** the card steps aside, a small bar lists the islands with their free springs, and he clicks a spring. Its sign says what that site needs (more stone on a slope, as now). Then the card comes back. "Change place" does it again.
  2. **Then what to take:** Need, Have and Take for stone, coin, families, food and wood. What the site needs is filled in for him.
  3. **Then the boats, any mix** (his choice). The page works out how many are needed and says it in pictures ("3 gozzi or 1 tartana"), from the space **and** the seats. Read at `ae98824`: holds 24, 72 and 144, stone takes 2, coin 0, 3 family-days of food 1; seats 1, 3 and 5. Read them from the game, do not copy them here.
  4. **Too few boats, three ways** (he picked all three): order the missing ones (UI5's rule holds: no boatyard here, then grey with "No boatyard"); free a busy boat, from a list; or send what fits now and the rest later.
  5. **"Set sail"** is green when the boats are enough. The boats leave one after another and sail as a group. Each stays and belongs to the new town, as the game does already; the page says so.
  6. The old way (load first, then Build, Well) goes once this works. Today only one boat can be loaded at a time (`boat_load`); this needs a list.
  - **Claude's picks, he was not asked:** "Send what fits" takes stone and coin first, then as many families as have a seat, then food, then wood. A boat freed from a route while at sea can only be used once it is home; the page then says when.
  - **Done when:** a fleet of mixed boats founds a town with all it took; the numbers on the page are what really arrives; saved and loaded with the fleet at sea, it goes on.
- **When:** after KA9 and before N14 with N15 (Claude's pick; UI3, UI5, UI6, SH1 and UI4 too, function before looks). SH1 changes the live goods, so not beside O11, O6 or O12. They come out before S2 splits the big files.

## Frame rate: the target (Adam, 28 Dec 2026, 12:12 pm: "whatever is industry standard is a good target to aim for")
- **60 frames a second on an ordinary gaming PC of today**, in a full-grown town. Not testable on his PC or in the cloud: it needs someone with such a PC.
- **On his own old PC (i7-3770, GTX 1050 Ti): never under 30 in a late, full-grown town, and 40 is better** (Adam, 28 Dec, 1:27 pm: "sounds good. 40 is even better - and this comes from late game more so than early game"). No standing still. Measured at 1x speed with the clock running, in one of his late towns; an early town proves little.
- **He plays with the graphics at High** (Adam, 28 Dec, about 6:40 pm: "on my PC, play with graphics set to high, please, or the maximum graphics, because that's my preferred playstyle"). So his PC's tests run at High (v1.494 on), and the target above is judged at High, with "As now" beside it.
- **He updated his graphics driver on 28 Dec at about 1:27 pm.** Speed tests on his PC from before and after that do not compare fairly: run the old and the new version again on the new driver before saying one is faster.
- This is a goal for speed jobs and for O15's report, not a new job. O15 says how far off each of the two is.
- [ ] **HI1 · go · High faster, about 30 pictures a second in his late town, with as little visible change as possible** (Adam, 28 Dec, 10:25 pm, in the run's chat: "Yes"). Done together with FPS1. What cannot be seen goes out when it is checked; what he would see goes to him as pictures first.
- [x] v1.518 **LD1 · go · Less route planning after loading** (Adam, the same message: "Yes"). In a big town the ways of all boats are planned anew for 1.5 to 2.5 minutes after each load, and the first 20 to 60 seconds are slow. The same routes come out.
- [x] v1.513 **REST1 · added by the run · Second round: goods that did not arrive** (fish boats, furniture, families with mixed loads; from "what falls short").
- [x] v1.515 **CLICK1 · added by the run · The click in big towns** (a road or a building shows at once; from "what falls short" of O11).
- [x] v1.514 **LIM1 · go · Furniture stops at a limit of 20, no hidden timber reserve** (Adam, the same message: "Remove that please. Instead set a default limit on the furniture maker that that stop making furniture when there's 20 in the town. I can then tweak those numbers if I want, like we currently do with other goods"). The limit is the one goods have already ("Stop at"), set to 20 in every new town. The last 8 timber kept for building go too (Adam, a little later): only his own "Keep back" holds makers back.
- [ ] v1.520 so far **FPS1 · go, start tonight beside the others (Adam, 28 Dec, 10:08 pm: "I agree you start this tonight") · What costs frames in a late town, and how to get them back.** His words, 10:03 pm: "look at how to increase frame rate per second on late run? Look at what's costing it. Base this on what it learnt from my PC."
  - **His PC is off tonight. He may turn it on in the morning of 29 Dec.** So do the reading, the cloud work and the test versions first, and have one PC test ready and waiting by about 7 am Sydney. Write in the handover, near the top, exactly what he has to open or press for it to run, in the order he does it, and how long it takes.
  - **Start from what is known, do not measure it again:** `docs/reports/big-towns.md` and his PC's tests 011 to 014. At High in the late town the graphics card sets the pace; in the made towns at As now it is the processor.
  - **Test on his PC, at High and at 1x, in his late town and in town270:** the savings of test 012 **all together** (simpler shapes sooner, dark corners off, shadow edges, shadows, small things and people), because so far they are only added up; then v1.505 and v1.506 or newer in the big towns.
  - **Things hidden behind other things** (his question, 10:08 pm: "If we don't draw things on screen that the player isn't looking at, would that have an effect?"). Godot leaves out what is outside the picture by itself. What stands inside the picture but behind a house or a hill is a different thing: no occlusion culling setting was found in `project.godot`, and none in `main.gd`, `look.gd` or `orbit_camera.gd` (the other scripts were not searched). Check, then try it with houses and hills as simple blockers. It costs the processor something, so time both, from his usual height and from low down. From high up little may be hidden.
  - **Tilt-shift blur** (his question, the same message): it costs the card time and saves none by itself. Do not build it. If it is cheap to do beside the rest, time a simple one, so that he has a number.
  - **What comes out:** a short report, best first: what each step brings, what he would see change, how sure. Steps that change how High looks: pictures side by side, and he chooses. **This job looks and tests; it puts no change of looks out by itself.**
- [x] measured, tables in the report **SURF1 · go · What the surfaces cost on his card, at each zoom** (Adam, 29 Dec 2026, 8:14 am: "Let's add measuring simple surfaces to the next PC run. Or at the very least understand our surface measuring cost at the moment from a variety of zoom levels."). **It only measures: no change of looks goes out by itself.**
  - **When:** a new request for his PC, after 017 to 022. Do not change, reorder or restart those: he may be running them now. Read their results first and leave out what they have answered. Have it ready beside the other jobs; put how to start it, and how long it takes, near the top of the handover.
  - **His PC is on now, for a number of hours** (Adam, 29 Dec, 8:29 am: "now's your chance to test that"). So get this request ready soon, beside the jobs in hand. He is asked to start `run.ps1` with `-Watch`, which picks up a new request by itself; if no results of 017 have come, it was not started. Do not change `pc_test.gd` in a way that alters 017 to 022 while they run. If the request needs Godot 4.8, the script must find it under `C:\Adam\Games`; use a version for 4.7.2 (v1.532 or older) if that is not sure.
  - **How:** at High, 1x, in `late` and in town270. Four heights: close by (22 m), usual (60 m), high up (120 m) and as far out as he can zoom. Old and new taking turns; the card's time and the processor's time apart. Say how much two equal runs differ, and call nothing a gain that is smaller. The shortest useful part first, so that he may stop early.
  - **Part 1, what surfaces cost today:** everything in one plain colour with the same shapes and shadows, against High. Then one group at a time made plain: walls, roofs, ground and paving, sea, leaves and plants. In the last parts test the sea lost its paint halfway and spoiled all that came after: check after each step that everything is back.
  - **Part 2, simple surfaces far off:** walls, roofs and paving that keep their picture and colour but leave out bumps (normal maps), depth (parallax) and other fine work. Try the change at two or three distances. More kinds of material can cost time too, so time the whole and do not add up parts. First find out what the shaders leave out by distance already.
  - **Part 3, people:** nobody drawn at all, against as now, in town270 by day. That is the most any simpler person could ever save.
  - **What comes out:** one small table (group by height, in ms) added to `docs/reports/late-town-frames.md`, best first, with pictures High beside simple for anything worth more than about 1 ms. He chooses.

## Part S: from the talk on Foundation and Manor Lords (Adam, 28 Dec 2026, 10:39 am: "Love all your other points! Approved")
- [x] v1.507 **FS1 · go · The ground round a placed building is filled with things that suit it** (his words: placed buildings, "unlike procedurally generated buildings that fill the space", always have space round them). With N14 and N15, which fill the gaps between houses: one tool and one set of rules if that is simplest.
  1. When placed, a building sits tight against its lane, quay or neighbour where it can, so that less ground is left over. It must still be free to stand elsewhere.
  2. The ground left between it and a lane, house, quay or piazza near by is paved or walled to suit. Use N26's terraces; do not make a second system. Open country is not filled.
  3. Things stand on it. Store house: crates, barrels, sacks, a handcart. Church and chapel: a low dry-stone wall, a stone bench, a cypress. Mule stable and cart shed: a trough, hay, a cart. Others: Claude's pick, from models the game has.
  - Doors, walking ways, carriers' stops and lanes stay clear. No pot plants on a piazza. When something is built there later, the things make room by themselves.
  - Speed: they fade with distance and are drawn in groups. First version, publish, then he judges it. His example: a store house near the docks in his own save.
- **Later, not a job yet:** the crates by a store house show what it really holds.
- The new store house card and the new house card are drawn and approved: **UI3, SH1 and UI4 in Part R**.
- [x] v1.501 **TB1 · go · "Needed per day" in the top bar** (Adam, 28 Dec, 3:12 pm; seen in Whiskerwood). Pointing at food opens a small box: each kind of food as a picture with how much the town has, and under them **"Needed per day: 120"**. The same for every other good that families use up (firewood, wine, clothing and so on). In red when less than a day's worth is there. Take the number that the production screen calls wanted: one source, so that the two never disagree. Building goods show only what is there. Small; beside another job, any time after O11.
- [x] v1.489 **TR1 · go · Right-click a good in the top bar** to switch its tracking on or off (small; the tracking itself is there already). Beside another job, any time.

## Part T: graphics settings, and better plants and objects (Adam, 28 Dec 2026, about 5 pm)

His words: "Can you improve the graphic capabilities of those 3D assets? But maybe it's time we added in settings to the game graphics. Please add this to the repo run, for this run. Thanks." Both are for this run (Claude's reading of "this").

- [x] v1.494 **GS1 · go · Graphics settings in the Menu.** Beside the others at once: it touches the menu, the settings of the picture and little else. Claude's picks, list them in the handover:
  1. **Menu, "Graphics".** Ready-made levels (Low, Medium, High, and "As now", which is how the game looks today) and below them the single things: smoothness of edges, shadows (size, softness), size the picture is drawn at, effects of the picture (one by one, only those the game has), sea, how far off trees, plants, small things and people are drawn, most pictures a second, wait for the screen. Each works at once, with the picture in view, and says in a word what it costs ("heavy", "light").
  2. **"As now" stays the setting he starts with:** nothing he sees changes until he picks something. A level is advised for his card only after his PC has been measured (O15), and he decides.
  3. **A small counter** of pictures a second that he can switch on, so that he can see what a setting brings.
  4. Kept for the computer, not in the saved game. A bad setting can never lock him out: "Back to as now" is always there.
  5. What looks wrong or saves nothing is left out. Pictures of each level beside each other, from his usual height, for him to judge.
  - **Done when:** each setting really changes what the graphics card has to do (counted here; timed on his PC), works with real clicks, and is there again after a restart.
- [x] v1.499, v1.504 **AS1 · go · Better plants and objects.** After N14 with N15 is out (same files). His pictures: private repo, `briefs/better-assets-2026-12-28/` (Gemini's redrawing of our own 40 pieces: the look to aim for, not to be copied into the public repo).
  1. **Order:** potted flowers and vegetables, then the pots' clay, then wood, wicker and iron, then the green bench and the table with chairs (older shape). Those that look right already (stone bench, barrel, lemon basket, fish crate, rope, lemon tree) stay.
  2. **How:** leaves and petals as cut-out pictures on simple shapes, as the lemon tree has; surfaces painted here or from free (CC0) photos already in the project. Wood somewhat lighter and more bleached by the sun than in Gemini's pictures. The cactus of pot group C has pads that hang in the air: mend.
  3. **No heavier than today:** each piece at most as many triangles as now, few materials, timed old against new; then on his PC.
  4. The same pieces stand at houses, yards and stalls: look at those too. First version that works, publish, go on (looks rule). A sheet old beside new on white, and pictures in the town.
- **When:** GS1 now, beside the others. AS1 after N14. Both before S2.

## Part U: the stone pine (Adam, 28 Dec 2026, 10:35 pm)
- [x] v1.509 **TREE1 · go · The stone pine with real needles. ONE ROUND FIRST** (his words: "rather than doing 2 or 3 rounds, just do 1 round and then move on"). Make it, publish it, go on with the next job. **A second and third round only at the end of the list: see "Second and third rounds" in Part V.**
  1. **His needles:** private repo `Rio-reference`, branch `main`, `briefs/stone-pine-2026-12-28/` (read its `README.md`). He made the sheet for the game: the pieces cut out of it may go into this public repo, the whole sheet not.
  2. **Keep today's shape and trunk.** Only the needles change, and the light and dark in the crown: dark hollows between the clumps, a few thin places, small differences in green. The remade pine of 22 Dec was turned down as a downgrade, because its crown was heavy and solid.
  3. Cut out cleanly: the needle edges carry a slight purple tint from the background; make them green. The broad clumps of row 2 carry the crown, the tips of row 1 its edge; the brown sprig only here and there.
  4. **Three versions of the tree,** so that a wood does not repeat. The number of trees and where they stand stay as they are. The olive, cypress, fig, carob and lemon are not touched.
  5. Godot's own simplifying strips leaves off (see `tools/kit/props/TREES.md`): look at the tree from far off too, for bare or white crowns.
  6. **Speed:** no more triangles than today's pine (10,127), time old against new in a view full of pines, and add it to the next test on his PC.
  7. A Test tools switch, old and new. Pictures old beside new: his usual height, close by, far off. If the new one is plainly worse than today's, leave the switch on the old one and say so in the handover.
  - **When:** beside the others when it is safe, but SH1 with UI4 and FPS1 have the first claim. Before S2.

## Part V: closer to Manor Lords and his target picture (Adam, 28 Dec 2026, 10:36 pm)
His words: "add to do the looks and just really make what decisions it can." So decide what is open yourself, ask nothing, list it in the handover. **One round each first,** as for TREE1: make it, publish it, go on. **More rounds at the end, see "Second and third rounds" below.** The thinking behind it: LOOK and NUDGE in `claude/next-run-sheet.md` (these parts of that sheet are "go" now, the rest is not). Target picture: `Rio-reference`, `look-target-v4/`, never into this public repo. Look at the newest version first: the comparison was made with v1.455 to v1.464.
- [x] v1.511 **LOOK1 · go · Light sliders, so that he sets the light himself (NUDGE).** About six, in Test tools, working at once in his own town: how strong the sun is, how warm it is, how dark the shade is, how blue the shade is, how strong the colours are, how hazy it is. One key for old and new. "Keep this" writes his numbers down with a picture and packs them as FR1 does. Noon only at first. Nothing he sees changes until he moves a slider.
- [x] v1.512 **LOOK2 · go · The ground shows use (GROUND).** Worn earth at doors and along busy ways; plants in groups with bare ground between them. On top of N14, N15 and FS1, not a second system. Doors, lanes and carriers' stops stay clear; no pot plants on a piazza. The bare hills stay as they are (he said they are good). A switch, old and new.
- [x] v1.517 **LOOK3 · go · Calmer piazza stones (PATTERNS).** Smaller, and closer to each other in colour. A switch, old and new. **Leave the green stone houses alone:** on the last check sheet he called Gorgona's stone good.
- [x] v1.536 **LOOK4 · go · Four more light sliders, and a light of its own for morning and late afternoon** (Adam, 29 Dec 2026, 8:20 am: "Yep, agree. Build that in, please."). On top of LOOK1: the same panel, F2, "Keep this" and `light_set.gd`, not a second system. His aim: "to get the absolute most beautiful and impressive graphics we possibly can."
  1. **Sun height.** Lower = longer shadows, higher = shorter. It moves only where the sun stands, never the game's clock. Everything that follows the sun goes with it (shadows, cloud shadows, the glint on the sea, the sky's disc). How much a slider set counts still follows the hour, not the lowered sun, or the sliders would switch themselves off. Stop the slider before shadows break up or run past the reach they are drawn to.
  2. **Contrast.** Today it is fixed at 1.04 (`_apply_lighting`). Keep the ends mild: at neither end may the shade go solid black or pale walls solid white.
  3. **Brightness.** The exposure (`tonemap_exposure`), beside contrast, because moving one usually asks for the other.
  4. **Corner shade.** How strong the soft dark under eaves and at the foot of walls is (`corner_full`). It still fades out as the camera goes up, and stays off where Menu, Graphics has it off. Say so in its tip.
  5. **Three sets: morning, noon, late afternoon,** each with all ten sliders. Three small picture buttons where "12:00" is now: a click holds the sun at that hour and shows that set. In play the light glides from one set to the next, without a jump. Night stays as it is. A small button copies the set shown to the other two.
  - What he has already set in LOOK1 (`user://light.json`) becomes his noon set and is not lost. "Keep this" packs all three sets, with pictures of each, old and new.
  - With every slider at 0 the picture is exactly as today, at every hour. Pictures and icons first, one short word each; the panel must fit at 1280x720 and leave the town in view.
  - **Not in this job:** separate colour strength for sea, plants, roofs and walls (a bigger job; he has not said go), glow, sharpening.
  - **Speed:** the four use work the game does already, so next to nothing is expected. Time it, the low sun above all (longer shadows), and add it to the next test on his PC.
  - **When:** beside the jobs in hand where it is safe. Nothing in hand is stopped for it. One version, then he judges.
- **For all:** pictures old beside new, from his usual height and close by. His graphics card is over its budget at High already, so LOOK2 and LOOK3 may cost next to nothing: time them, and add them to the next test on his PC. If a new one is plainly worse or clearly slower, leave its switch on the old one and say so.
- **When:** tonight, beside the others when it is safe, with TREE1. SH1 with UI4 and FPS1 have the first claim. Before S2.
- **Second and third rounds (Adam, 28 Dec, 10:37 pm: "do a first round. If you've got time at the end of the run sheet, do a second or third round", and until he says stop).** When every other open job is out, or waits only for him or his PC, go back to TREE1, LOOK2 and LOOK3 (and LOOK1 if its sliders need it). At most three rounds each in all.
  - Look at the newest version from his usual height, beside the target, and mend the weakest thing first. If he has said something about it by then, his word goes first.
  - A round goes out only if it is better than the one before and no slower. If a round brings nothing you can see from his usual height, stop there. Keep the pictures of every round.

## Part W: from the next run sheet, what is clear enough to build (Adam, 28 Dec 2026, 10:54 pm)
His words: "Add anything that has enough information onto the end of code's run sheet for tonight." The details, his words and the "Done when" of each stand in `claude/next-run-sheet.md` under the name in brackets: read that part first. **Only these five are "go"; everything else on that sheet still waits for him.** Decide what is open yourself (Claude's picks there hold unless something below says otherwise), ask nothing, list it in the handover. One version each.
- [x] v1.516 **PL1 · go · Easier placing of buildings (PLACE).** All three: choose the level while placing, with the full price and the real size; right-click a button in the Build menu to visit those buildings in this town, one after another; thin green arrows to the others of the same kind (this town, the nearest five). The store house has levels too once SH1 is out.
- [x] v1.521 **ST1 · go · Stairs and ramps are built stone by stone (STEPS).** One minute at 1x in the game's time, whatever the length (his number). Pegs and rope first; people use them when the last stone lies; the town's work spread over many pictures, so that no stop comes at the end. "Steps into a ramp" the same way. N5c has made the click quick already: do not lose that.
- [x] v1.526, v1.529 **BW1 · go · Better breakwalls (BREAK).** Curved or straight, drawn as the quay is; a calm bay behind them, with one answer for the rule and the looks; **piers from anywhere on the wall: inside, outside and the end** (his answer of 10:08 pm). The waves keep coming from one side. May go out in two versions if that is safer: curves and piers, then the calm water.
- [ ] v1.522 so far; **the second half is built (`wt-food`, 5eaa91a3) and go: Adam chose A** **FOOD1 · added by the run · Two faults the finder showed.** A family that makes food eats only its own and so can never reach "2 or 3 kinds of food"; and the production screen sometimes names a wrong cause ("Keep back" with 790 in store, "Add fishers" where none are short).
  - **Adam, 30 Dec, 12:13 am, in the project chat: "A, more money".** That is A of the question about coin in the handover, part 5: put the mend (`wt-food`) in and leave the coin as it is, no higher running cost and no change to tax. Join it to the newest version, check it as usual, publish, and take the question out of the handover ("Waiting for you" 2, and part 5). What a finished town can spend coin on is a talk for later: build nothing for it.
- [x] v1.524 **LEAF1 · added by the run · Trees keep their leaves from far off.** From high up, at As now and lower levels, Godot's simpler copies strip leaves: the cypresses lose their foot. The new stone pine's cure for the other trees.
- [x] v1.528 **FIX1 · added by the run · Small faults from the "falls short" list of the handover.** Only plain faults, one by one, each with its own check: what deleting a building placed at a high level gives back; "Raise" on a dockhouse's card without room; "Short by 6 families" without a reason; boxes and messages that cover a card's head or the house; the old little pictures on the gap buttons; a gap that once cost 2 stone, not 1; ways that lead through a building.
- [x] v1.534 **REV1 · added by the run · A fresh reviewer plays what came out on 28 December** (v1.505 to v1.532), with real clicks and all of it together, and mends plain faults. Each job was checked by itself; nobody has looked at them side by side.
- [x] not in the game: hardly seen from his usual height **LOOK23C · third and last round of LOOK2 and LOOK3** (Adam: "a second or third round" at the end). A little less brown in the shade of a piazza; low grass tufts at the edge of trodden earth. Goes out only if it is better from his usual height and no slower.
- [x] v1.530 **DAYEND1 · added by the run · The stop at the end of a day** is longer since the store house (v1.510): in a town of 271 families about 0.40 s on day 2 after loading where it was 0.24 (cloud). Back to what it was, or shorter.
- [x] not in the game **TREE1b · second round of TREE1** (Adam: "a second or third round" at the end; nothing else is left to start).
- [x] v1.523 **LOOK2b · second round of LOOK2** (the same).
- [x] v1.525 **LOOK3b · second round of LOOK3** (the same rule as TREE1b and LOOK2b).
- [x] v1.527 **HC1 · go · Hand carts for the dockworkers (HANDCART).** 5 crates a trip, not up stairs (his words). Picks: every dockhouse worker has one, free with the dockhouse; where only stairs lead, he goes by hand with the load he has now. Use the model and the carts' rule that are there. Play the scripted game old against new and say what changes.
- [x] v1.519 **WHY1 · go, but only the part nobody sees (WHY) · The finder of the first cause.** One place in the code that follows the chain from an unmet need to its first cause, with the test towns that each have one fault put in on purpose. If it is not sure, it says only what it knows. **No new screen, no new words on a card, no camera jump:** how it looks is drawn with him first. The production screen's "To fix it" may take its cause from it only if its look stays the same.
- **When:** after everything that was on the list before, the first round of TREE1 and LOOK1 to LOOK3 included, and **before** their second and third rounds. Beside other jobs where it is safe. In this order: PL1, ST1, BW1, HC1, WHY1. S2 and K6 still come when nothing is half done, so after these; if usage is about to run out, these matter more to him than S2.

## Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)
His words: "add your terrace plan to the end of the run. I like all your stair ideas. Please go ahead and build all of those." Decide what is open, list it in the handover. One version each.
- [x] v1.537 **TH1 · go · The height of a terrace is his to choose.** His idea: "you draw the length and then click on a couple of different height options to see what they would look like, and then when you're happy, click to build the same icon that we use to build the plots. Later on, if you click the terrace icon, there could be an increase or decrease icon in that ... click on the terrace, and it would go back to the planning mode for that terrace."
  - **New terrace:** he draws the length as now; it stays on the hill as a plan, nothing built or paid. Small height buttons beside it: 1.6, 2.4 (the normal one, chosen at first) and 3.2 m. A click shows the plan at that height with its price and how much flat ground it gives. The build icon of the plots builds it; Esc or its cross drops it.
  - **One that stands:** terrace icon, then the new increase or decrease icon, then a click on the terrace: a plan again, in which he picks the height and clicks build. The old one stays and works until then.
  - A height that does not fit is grey, with the reason (rock, a lane, a house, another terrace: a higher wall below may not reach the one above). Higher costs only the stone more; lower gives back what pulling down gives back, for the part that goes. Plants that still fit stay; he is told before he builds if any would go. With a house or a cart road on it: no change, as it cannot be pulled down.
- [x] v1.538 **ST2 · go · Stairs he shapes, first part.** Small buttons beside the green stairs while placing, and again when he clicks stairs that stand (taking them away gets a button of its own there): **straight, left, right**; **a landing with a turn** (L and U); **width** narrow, normal, grand; **sides** open, low stone wall, iron rail. They stay stairs. His reason: "not necessarily for mechanics, partly so, but more so for looks, so once again people can really change the appearance of their town."
- [x] v1.545 **ST3 · go · Spiral stone stairs.** Little ground, slower, on foot only; people really walk round the curve. After ST2, with its buttons. (29 Dec, by the run: the steepness of ST4 is built with it, by the same helper; dressing and the arch are built beside it.)
- [x] v1.541 and v1.545 **ST4 · go · Stairs he shapes, second part.** Steepness (steep, normal, gentle: less ground against easier to climb); dressing (flower pots, a lamp, a small shrine on a landing), never in anybody's way; an arch over the stairs. After ST2.
  - **Target for the arch (Adam, 29 Dec, 8:09 am): the archway in Alassio, a watercolour of about 1860.** His words: "The archway nails something that I've been thinking about".
    Picture: https://commons.wikimedia.org/wiki/Special:FilePath/DV307_no.60_Alassio,_Italy_March_1860.png · its page: https://commons.wikimedia.org/wiki/File:DV307_no.60_Alassio,_Italy_March_1860.png (Frances Elizabeth Wynne, CC0).
    Look at it before you draw anything. What it shows (Claude's reading): a wide round arch in a thick wall of rough brown stone and brick, with a ring of flat stones or bricks set on edge round the opening; both ends run straight into
    the walls beside it, so that it looks grown into the houses and not put there; a second, lower arch further down the lane; and through both a view of the sea.
    The picture has a flat lane, not stairs: take the look of the arch from it. This is about ST4's arch over the stairs. The archway between houses under "To talk over with Adam later" stays there until he says so.
  - **For all stairs:** built stone by stone in one minute (ST1), Ctrl+Z, saving, New game, "Steps into a ramp" where it still makes sense. People take the shortest suitable trip, whatever is prettier (his rule); carts never over steps. If nobody will use them, say so before he builds only where that is sure.
- [x] v1.535 **HC2 · go · The dockworker's cart becomes an upright sack truck** (Adam, 29 Dec, about 8 am: "I agree with the sack truck"). The hand cart looks too big for 5 crates. Two small wheels, a tall wooden back with two handles, crates stacked upright, tipped back and pushed. "The 5 crates reaching head height, I agree that would look silly, but again, we don't need to visually represent the goods that are necessarily being carried. So I think give your best output as what would look sensible and look good." His idea for loads that do not stack: the top good in an open crate, closed crates below it; what he carries is told by clicking on him or the right-click track. Looks only: still 5 a trip, never over steps.
- [x] v1.542 **SEA5 · added by the run, part of HI1 · The sea for less, with the same picture.** Measured on his card (SURF1, 29 Dec): of 44 to 45 ms at High the sea takes about 4 at the usual height, 10 to 13 from high up and 31 to 35 zoomed right out. So far off most of its fine work cannot be seen. Only what leaves the picture the same goes out by itself; anything that shows is his choice, with pictures.
- [x] v1.540 **CHART1 · go · Zoomed far out, the picture becomes an old sea chart, round one** (Adam, 29 Dec, in the run's chat: "once we're zoomed out all the way, or almost all the way, potentially changing to a old C charting map style view, this might add a nice design element but also solve the problem of the C from high up." Then: "Happy for you to build round one of that and test it."; C = sea).
  - **The look:** an old Italian sea chart. Cream paper, inked coasts, hills in fine pen lines, a few ink waves, a compass rose and thin direction lines. His towns are small ink drawings that grow with the number of houses, their names in an old hand. His boats sail as small ink ships on dotted routes, where they really are. Islands not explored yet stay blank or show a faint coast with "unknown land".
  - **The change:** a short fade, about half a second, only when a house is no more than a dot. No flicker at the border: it goes back a little lower than it came.
  - **Use:** a click on a town flies there; a click on a boat tells its load and route.
  - **Speed:** under the chart the town and the sea are not drawn at all. Timed on his PC: zoomed right out the sea alone took 31 of 54 ms.
  - A switch in the settings, on at first. One version, then he judges.
- [x] v1.539 **EDGE1 · added by the run, part of HI1 · The softest shadow edges for less, with the same picture.** His PC showed that Godot 4.8 loses 4 to 6 ms a picture there. 16 looks a dot in place of 32, the edge as wide as before.
- [x] v1.544 **GROUND5 · added by the run, part of HI1 · The ground for less, with the same picture.** After the sea it is the dearest surface: 4 ms at the usual height, 7.5 to 8.4 close by (SURF1). And: after a big town is loaded, something keeps the processor busy for a while (65 ms a picture in the made town of 271 families, later 47): find it.
- [x] v1.543 **CHART2 · added by the run · No pause when the sea chart first appears.** His PC: about 0.2 s the first time (test 043).
- [x] v1.546 **BOOK1 · The town's book: a small book that writes itself, always true.** Adam, 29 Dec, after Claude named it as one of three things it would like to work on: "If you want to, please build the third into the game. Again, only if you want." The first family to arrive, a hungry week, the day a church stood finished: taken from what really happened in this game, saved with it, nothing invented, nothing to manage. Version 1, then he looks.
- [ ] v1.552, v1.553 so far **FIRST1 · added by the run · No small stops the first time something is seen.** The graphics card prepares a thing's drawing program when it is first drawn (the sea chart 0.2 s; the first people with loads and a mule): find all such firsts in the first two days of play and have them drawn once, unseen, while the game opens. **His PC, 29 Dec (test 056): built on `wt-firstlook`, but no gain there: at High almost nothing waited for programs, and the game opened up to 1.4 s later. So it is not out.** What really stops: the cart-road tool 2.1 to 2.3 s, two house cards about 0.5 s, the function tool 0.25 s, the production screen 0.19 s. Those come first (FIRST2, same box); the programs only if a new game at High or "As now" shows a stop on his PC.
- [ ] v1.550 so far **FPS2 · added by the run, part of FPS1 · The processor's work in each picture at 1x.** His PC, v1.544: in the made town of 271 families a picture takes 87 ms though the card needs only 45; at Low still 66. In his late town the processor alone needs about 29. Find what it does in each picture, and mend it without a change in what is seen or counted. **C++ is allowed** (Adam, 29 Dec: "Can you please investigate ways to address the late town issue with processor. I support using C++ if it would help. Open to any idea that would help"). Report: `docs/reports/processor.md`.
- [x] v1.547 **BOOK2 · The town's book, what Claude would change in it.** Adam, 29 Dec: "If YOU want to make changes to it, please go ahead." Two things: the middle years read like a list ("The first wine of our own ..."), and the first family should be a thread through the book. Words: `BOOK2` in the readme of its version.
- [x] v1.551 **DAY1 · One person's day: follow somebody.** Adam, 29 Dec: "I love this idea ... Please go ahead and build it ... Please, once again, decide any inclusions that you want to do. This is a passion project of yours." What Claude wants it to be is in `claude/one-persons-day.md`.
- [ ] **PAIR1 · added by the run, plain faults that DAY1 showed · Two people in one place, and the small jumps of the camera.** A boat's man and child stand in one another at the boat for about 4 seconds (`haul_day.gd`: 396 faults in `late`), `step_ashore.gd` reports 1, and the camera of DAY1 jumps up to 0.7 m at tight corners. Mend them without changing who walks when, or any number in the game. Paths that cut through a house: only find out why and what a mend would change.
- [ ] **BAKE1 · go (Adam, 29 Dec: "Sounds good"), after the mend for the hang at closing · The steepness of the bare hills comes with the game.** Adam's thought: why work it out for four islands when he looks at one? The hills never change, so nobody's PC needs to work it out: made once by a tool, stored as files in `godot/data/islands/`, read when a town opens. The same to the last bit as the sums give now. A test fails when an island's ground or the numbers in `cart_roads.json` change and the files were not made again. **His question, to be a test: a terrace changes the ground.** What is built is worked in over the stored hills, only round it, as today: build, change the height, take away, save and load; the colours and what a cart road may do equal a fresh working-out of the whole island each time. Time the reading first; if it is not clearly better than the sums, build his idea instead: only the island in view, the next one when the camera goes there.
- [ ] **CRED1 · go · The credits page: Claude's line and Adam's.** Adam, 30 Dec, 12:12 am, in the project chat: "Yes to credits wording". Use the two lines exactly as they were worded in the run's chat of 29 December ("Waiting for you", 3, in the handover). Change nothing else on the page, and take the point off "Waiting for you" when it is out.
- [ ] **NEW1 · go (NEWCOMER) · Agents play as a first-time player, to find where a new player gets stuck.** Adam, 30 Dec, 12:16 am, in the project chat: "Move NEWCOMER to approved list". The brief is the part NEWCOMER in `claude/next-run-sheet.md`; that part is a go, the rest of that sheet is not.
  - **First check that an agent can play the real game by clicking in the cloud,** with only the screen, the mouse and the keyboard. If it cannot after three tries, stop, write down why, and tick the box as "cannot be done here".
  - **Then the trial:** one agent, the newest version, a new game, the first 15 minutes of play, one loose goal. It must be a fresh helper who gets no code, plans, notes or hints. Count its usage.
  - **Only if the trial found something useful:** the three players of the brief, one after another or side by side as the machine bears.
  - **It is a report, not a mend:** `docs/reports/newcomer.md`, at most one page and mostly pictures: where they got stuck, worst first, how many of them hit it, and which finds may be the agent's own clumsiness. Put the link in the handover. Change nothing in the game because of it until Adam has said so.
  - Beside the other jobs; it touches no game files. It does not wait for WHY to show on the screen.
- **Six more, Adam, 30 Dec, in the run's chat: "All 6 approved". Later that night: credit Claude in the game's credits for every passion project ("They were your ideas and you should take the credit for them"): each joins the line "Claude's own ideas" when it is out; and "make use of as many free online cloud computers ... that you can legally and ethically use". His subscription ends on 31 December, so in this order, the ones he would miss most first; each goes out as soon as it is finished.**
- [ ] **EXE1 · go · Borgo as its own program.** A Windows program (Godot 4.8, release, Forward+) that he starts with a double click, without Godot. Its saves are the same ones he has now (the folder must stay the same), and the diary of freezes and the fault key still work. A script makes it again from any version. It must reach him by GitHub without a file over 100 MiB in the repo (a Release if the session may make one, else in parts or built on his PC by one double click). Measure it against the editor's run on his PC.
- [ ] **GUIDE1 · go · A guide for Adam, for after the 31st.** Plain words, short: play and update; change prices, speeds and light himself (which file, which number, how to undo it); go back to an older version; make the program again; what is where; start a new Claude or another helper, with the first message to paste.
- [ ] **BOOK3 · go · The town's book as a real book (Claude's passion project).** The game takes a picture by itself when something worth writing down happens, drawn like ink, and the whole book can be saved as a PDF to print. Claude decides what goes in.
- [ ] **WHY2 · go · "Say why" on the screen.** Job 1 in `claude/next-run-sheet.md`: the part that finds the cause is in since v1.519; show it: the real cause in the card, and one click that takes the player there. Look at the newcomer's report first (NEW1), if it is there.
- [ ] **FEAST1 · go · The feast of the patron saint (Claude's passion project).** One evening a year: lanterns along the harbour, the bell, boats out with lights, and people come down to the water. No reward and no points, no number in the game changes.
- [ ] **WINDOW1 · go · One window, all the years (Claude's passion project).** The player chooses a view; the game quietly takes the same picture every season, to leaf through later.
- [x] v1.549 **SOUND1 · The sound of the place.** Adam, 29 Dec: "please work on the sound of the place. I'd love to see what you come up with." Claude's own project; what it wants to be is in `claude/sound-of-the-place.md`.
- [x] v1.548 **MUS2 · More music by Italian composers.** Adam, 29 Dec: "add more music into the game. Before we selected some pieces from Italian composers. I think that's a great avenue and would like more of those, please." About eight to ten more, quiet and mostly slow, free to use also in a game that is sold; each easy to take out. Music only: it does not touch SOUND1.

## The order
- **Use up the usage that is left** (Adam, 28 Dec, about 6:35 pm: "I pretty much want you to be building continuously until usage runs out. I want to get every drop of value from my subscription"). His subscription ends on 31 Dec, he believes at midnight. So: as many
  jobs side by side as the machine bears, no pause between jobs, and stop only when the usage is gone or he says so. Because it may end at any moment: every helper commits often, finished work goes out at once, the hourly save to the side branch goes on, and `running.md` and the handover are
  always good enough for a new chat to go on from. The rules on waste stay. The next run sheet still needs his word before anything in it is built.
- **FPS1 (see "Frame rate: the target") starts tonight, 28 Dec, beside the jobs in hand** (Adam, 10:08 pm), so that its test is ready when his PC is on in the morning.
- **The order from 28 Dec, 9:08 am (Adam: "Yes"). It goes above every other line about order.** Finish what is in hand (O11, N26, N5, O1 piece C). Then: **O11 to its end, O6 with O12**, then **FR1** (the fault report), then O15 (it only measures), O16, KA9, **UI1, UI2 and UI3, then UI5 and UI6, then SH1 with UI4 (Part R)**, N14 with N15 **and FS1 (Part S)** (looks), **GS1 beside these at any time, AS1 after N14 (Part T)**,
  then **S2**, and K6 last. His week's usage may run out about Thursday or Friday, so what matters for play has to be out first. Another job may run beside these where the rule "Do not leave a job waiting" allows it, but it must not take
  a helper or the machine from O11, O6 and O12. **S1b, the index, any time now:** it is tiny.
- **Part O (28 Dec):** finish the job in hand first. **O4 has the first claim on the best helper and on the machine, but it does not stop the others** (put right 28 Dec, 2:43 am: "before anything else" here was read as one job at a time, against his rule "Do not leave a job waiting that could safely be worked on now"). **Start now, beside O4, every open job that does not touch its code,** as many as the machine and the usage limit bear; earlier runs had several at once. Likely ones: O17, O10, O3, N35, N11, N1, N41, N12, N2, and the mock-up of O12. Not beside it: O1, N25, N26, O5 to O9, O11. For O4's timings: count the game's own computing time (as `freezes.gd` does), send other game runs to GitHub's machines, or let the helpers here rest for the few minutes a timing takes. Finished versions still go out one at a time. Then O1 (it changes the same code as O4, `steps_bank.gd` and `cut_face.gd`, so not beside it), then O2 and O3 beside the rest wherever they do not change the same code. O1 before N5 and N26. K6 stays last (Claude's pick). **O5 to O11 come after O4** (they touch the live goods, whose speed O4 is measuring): O10, O5, O8 and O9 first, they are small, then O7, then O11, then O13, O14 and O16. O17 before O2 and O16; it needs none of the others. O12 (mock-up) as soon as there is room beside another job. O6 is built with O12, after O11.
- **The next break: a fresh Code chat** (Adam, 27 Dec, afternoon, ticked: "Fresh Code chat at next break"). It saves usage: most of the main chat's cost is reading its own long conversation again. **The break comes when KA3 with KA8 is out.** Until then go on as now. From then on finish what is in hand, start nothing new, and then:
  1. Everything is pushed; nothing is left only on this machine. JL1 is done, or its time is over.
  2. `tools/run/job_audit.py` over the last jobs and the job log filled in: those records are only on this machine.
  3. A handoff in `claude/`, short: what is out, what is open, what was tried and did not work, where things lie, and what Adam has said in this chat that is not in this file yet.
  4. **Cancel every booked "Carry on" message**, so that the old chat does not start beside the new one.
  5. Tell Adam in this chat that it is time, with the one or two lines to paste into the new chat, and stop.
  The new chat goes on with batch 5, the rest of Part N, KA9 and K6.
- **Done on 27 Dec, once; goes on with each finished job: Move the finished work out of this file** (Adam, 27 Dec, ticked: "Move finished jobs out of plan"). This run does it itself, between two jobs, at a moment when no helper is changing this file: Parts A to Y, where every box is ticked or marked, go word for word into `claude/plots-checks-and-cliffs-done.md`, with one line here that says so.
  "Read first", what Adam decided, the rules, the open boxes, "The order", what is to be talked over and "Not in this run" stay; lines of "The order" and "Honest limits" about finished jobs go along. Nothing is thrown away. From then on a finished job moves over in the push that ticks it. No version.
- **Part N (27 Dec) comes after the jobs in hand** (K7, KA3 with KA8, KA9); its batches 1 and 2 may start beside them wherever the rule "Do not leave a job waiting" allows. N20 goes with K7, N17 after K7, N5 after KA3, N35 after N34. K6 (Godot 4.8) at a moment when nothing is half done.
- **Do not stop for the clock** (Adam, 25 Dec, 12:25 am). Keep half-done work on a side branch, push it often, and put nothing half done on
  `godot-v1` or `main`, so that a cut-off at any moment loses nothing.
- When every box is ticked or marked, fetch this file once more. If Adam has added something, go on with that.
- If usage runs out, everything pushed is safe. When it is back, read this file again and go on from the first unticked box, without asking.

## To talk over with Adam later: not jobs (added 26 Dec, 2:02 am)
"I don't want you to act on those yet. These are things we'll just discuss later on." **Do not build, plan, mock up or look into these.** They are not open boxes.
- **An archway to walk through between houses.** "I'd like to create a archway to walk between houses."
- **The gaps left inside a ring of houses.** "I'd also like to fill in the gaps left inside a ring of houses." Until then his answer of 23 Dec on small loops stands (no square block). **Talked over since: N14, N15 now** (27 Dec). The answer on small loops still stands.
- **Upkeep for harbours and quays, or a limit on how much harbour can be built** (added 26 Dec, 2:22 am). "It's about Harbor and [quay] maintenance costs, or what the maximum amount of
  Harbor area that could actually be built is." As it is today, for that talk: each rent day a dock costs 1 coin, a boat ramp 1 and a dockhouse 2; quays, piers and breakwalls cost nothing to keep. One quay
  may be 90 m long at most, but there is no limit on how many.
- **Roads, stairs, piazzas and piazzettas that join up more smoothly** (added 26 Dec, 2:25 am). "Discussing roads and stairs and piazzas and piazzettas more seamlessly connecting to each other." **Talked over since: it is job KA3 now, "go"** (Adam, 26 Dec, 10:45 pm).

- **A warning on a goods arrow when goods wait for a carrier** ("9 fish waiting for a mule"). Adam, 28 Dec: "Skip the clear warning on the arrow for now, but ask me about it again at the end of the repo once I've judged the first version." **So ask him, once he has judged the first version of O12, and name it in the last handoff of this run.**

### Flagged by Adam for later (27 Dec 2026). Build nothing of these yet
- **Foam that is remembered** (Adam, 28 Dec: "Wait until new foam judged"). Only if he finds the foam of v1.467 (N2) too flat close by. The idea is from Cozywater (github.com/LeanEntropy/cozywater, MIT, made for three.js; `docs/shore.md`, "Foam the water carries"):
  a small map round the camera keeps the foam; the water carries it up the sand and back, and it thins into a web as it fades. Borrow the idea, not the code. It costs time on the graphics card: time it on his PC first.
- **The trade painted on a house.** After KA6, 12 of the 25 trade houses in his town have no big door, only a small blank sign. Asked whether the trade could be painted on the signs: "that's a great idea about painting on the house, let's flag it for later.
  We might add a decal similar to the Osteria sign". Not started before he says so.
- **The osteria's vine.** "improving Osteria vine thing. Discuss first later." Talk it over with him first; no trial, no plan before that.
- Still to be answered when he has time: height of a terrace wall (built with 2.4 m), all foods really carried although towns grow faster (built so), the 12 houses without a big door (built so).

## Not in this run
Vines, higher terrace steps, a broad boat ramp, the square block in small loops, changes to the people, mules or carts (the crews in H1, H2, P1, P2 and Part T are the exception), boat sizes, the parked
review of how houses are varied (roofs, windows, floor heights), spray, live carrying of more goods, taking out old switches other than groups A to K (S1).
Parked by Adam on 25 Dec: V6 (shade with sky colour), V7 (one wind for washing, awnings, trees and vines), V8 (chimney smoke and gulls), V9 (painted decoration).
