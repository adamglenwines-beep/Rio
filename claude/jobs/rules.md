# The rules for building Borgo

From the old job list, word for word. Read this once at the start of a chat that builds. Where it says "this file" or "the boxes", the index `claude/jobs/README.md` and the job files are meant now. Some lines are about one day or one run in December 2026: what Adam says now goes above them.

<!-- old list 1-10 -->
# Plots, checks and cliffs run: the plan and checklist (Adam, 23 Dec 2026)

This file is the whole brief for the run. Do the next unticked chunk, tick it off here with its version, and carry on until every
box is ticked or marked. **A box with a dash, `[-]`, is parked: pass over it.** It gathers every review of 22 and 23 December and Adam's answers to them.
Live when this was written: **v1.339** (`10d8d9c`; the reports after it changed no game code). Fetch first and build on the newest
`godot-v1`.

**Adam is back and looks in often (25 Dec, 6:19 pm).** Show him first tries (see "Show Adam the first try" under the rules), but never stop and wait for him:
go on with something else. He still wants as much of this done as possible.

<!-- end -->
<!-- old list 12-46 -->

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

<!-- end -->
<!-- old list 68-187 -->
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

**Every other finished job is in `claude/archive/`, by subject. Look in its index, `claude/archive/README.md`, and read only the job you need.** The archive is not part of what is read after every chunk. When a job is finished: move it there word for word and add its line to the index.

**The finished parts, A to Y, are in `claude/plots-checks-and-cliffs-done.md`** (moved word for word on 27 Dec 2026), with the lines of "The order" and "Honest limits" that belong to them. No need to read them; look there when an open job names one.

<!-- end -->
<!-- old list 585-604 -->
## Rules from finished jobs that still hold

The jobs themselves are in `claude/archive/` (ARCH1, 30 Dec 2026). What they settled for good, in short:

- **Trips (N5b, Adam: "This is a rule for all pathfinding"):** everybody takes the shortest suitable trip. Stairs only when that makes the trip shorter; no preference for stairs.
- **Goods (O11):** every good is a crate that lies somewhere and is carried by somebody one can see. None is lost or doubled. Far-off carriers may be drawn cheaply or not at all, but they are always counted.
- **What keeps (O8, O9):** bread, lemons, oil, wine, pottery and clothing keep. Seafood spoils at 22:00 on the day after landing; salted fish never. What keeps must not pile up without end: makers rest at the town's limit, and their card says so.
- **Limits (LIM1):** no hidden reserves. Only the player's own "Keep back" holds makers back.
- **Stores (SH1):** what a store already holds is never thrown away. With nothing picked, the nearest that can.
- **One source for a number (TB1):** two screens that show the same thing read the same number.
- **Trade (TRADE1):** buying helps a town through; making it yourself pays.
- **Cottages (COT2):** level 2 at most, and only where no spring or well reaches.
- **Boats at night (LH1):** without a lit lighthouse they wait for daylight, fishing boats excepted.
- **The first landing stays quick (HARB1):** the first ramp and dock are never slowed down.
- **Fish (RINGS1):** never marked on the map.
- **Doors (KA6, KA7):** a big door stands on the ground; no stone steps run through a door.
- **Words (N32):** "Delete", never "take away". A big thing asks once first.
- **Graphics (GS1):** a bad setting never locks him out: "Back to as now" is always there.
- **Splitting code files (S2), for ARCH2:** moving only, nothing changed. One file at a time, each its own version, one clear subject a file. Only when no helper has unfinished work in it and no side branch waits. The scripted game's words, the tests, the redraw check and the speed are exactly the same before and after; if one is not, undo that file and go on.

<!-- end -->
