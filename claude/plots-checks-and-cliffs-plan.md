# Plots, checks and cliffs run: the plan and checklist (Adam, 23 Dec 2026)

This file is the whole brief for the run. Do the next unticked chunk, tick it off here with its version, and carry on until every
box is ticked or marked. **A box with a dash, `[-]`, is parked: pass over it.** It gathers every review of 22 and 23 December and Adam's answers to them.
Live when this was written: **v1.339** (`10d8d9c`; the reports after it changed no game code). Fetch first and build on the newest
`godot-v1`.

**Adam is back and looks in often (25 Dec, 6:19 pm).** Show him first tries (see "Show Adam the first try" under the rules), but never stop and wait for him:
go on with something else. He still wants as much of this done as possible.

- [ ] **ARCH2 · only if it helps, and later · The big code files split again.** Adam, 6:18 pm: "consider splitting files again (like before) if of benefit / gotten too large". `field_harbour.gd`, `game_ui.gd` and `field_live.gd` are over 100,000 bytes again. **Not while the parked side branches of `claude/handoff-2026-12-30-to-the-new-chat.md` wait to be joined:** moving code under them would make every one of them clash. After that by S2's rules, and only where coming jobs work in those files. Details: SPLIT, point 2.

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

**Every other finished job is in `claude/archive/`, by subject. Look in its index, `claude/archive/README.md`, and read only the job you need.** The archive is not part of what is read after every chunk. When a job is finished: move it there word for word and add its line to the index.

**The finished parts, A to Y, are in `claude/plots-checks-and-cliffs-done.md`** (moved word for word on 27 Dec 2026), with the lines of "The order" and "Honest limits" that belong to them. No need to read them; look there when an open job names one.

## Part K: Adam's answers to v1.441 (added 26 Dec, after the run had ended)
His answers came in the document "Things to judge" and in the chat. **One version of each, then his feedback** still holds. Order: K1 first ("Can you do that as a priority?"), the rest side by side.

Waiting for his photos, build nothing yet: stairs that cut into the next house; drawing; roads and lanes.

### From Adam's other chat (26 Dec, 10:39 pm). Nothing here is urgent: it must not disturb what is in hand
If you already have any of this from Adam himself, it is the same thing: do it once.
- **The rooms, full size:** `docs/mockups/windows-at-night/gemini-rooms-1-plain.jpg` and `gemini-rooms-2-grand.jpg`, 2304 x 1728 each, for the rooms job in hand ("Use combo of these 2 gemini rooms images please").
  Seen while looking at them: the ceilings came back as stairs or floors in both (keep the game's); some bottles, wine racks, jars and small barrels hang in the air in the far layer; the grand sheet's leather booths, mirrored bar, electric lamps,
  green desk lamp and swivel chair are later than 1850; its dining room has a window with daylight in it; the plain sheet's floors have shadows of furniture painted in.
- **The daytime piazza picture in his Word document** (it stands there twice, without a note): he answered "Copy only edges and stairs, oh and roads - i don't love the current view of the dirt". So not its paving or walls. This is an
  answer for the photo faults, not a go to build them.

**Two more, both "go"** (Adam, 26 Dec, 10:45 pm: "yes please, do best of 4 tries". He was asked: "Do you want me to add two things to Code's list: this joins and dirt job, to start after the quay and boat ramp jobs, and clearing finished
copies off its disk?")

**Five more, all "go"** (Adam, 26 Dec, 10:48 pm: "Go.", to a list of these five). One version of each, then his feedback. After the jobs already queued, and with room in memory (as KA1). His marked pictures and the save: Rio-reference
`briefs/adam-marked-up-2026-12-26`. The causes were read in the code at v1.441; nothing was run.

## Part N: Adam's feedback on v1.455 (added 27 Dec 2026, during the run)
From his Word document of 43 points and the chat after it. **All boxes here are "go"** (Adam, 27 Dec, 2:41 pm: "Add to code this I've flagged now in this message, and your approved items"), after the jobs in hand; what only waits stands at the
end, without a box. **The number after N is the number of his point.** His pictures by that number and two of his saves: private repo `Rio-reference`, branch `main`, `briefs/adam-feedback-2026-12-27` (read its README; **the saves never go to GitHub's machines**).
Where it says "read", the cause was read in the code at v1.455 and in his saves; nothing was run. You know the code better: take another way if it does the same. One version of each look, then his feedback.

**Batch 1, screens and words.** Small. One helper, one or two versions for all of them.

**Batch 2, faults.** Each stands alone.

**Batch 3, boats and new towns.** N34 first.

**Batch 4, new things.**

**Batch 5, slopes and gaps** ("go": his ticks in the chat, 27 Dec, afternoon). The pictures are the target: `docs/mockups/gaps-and-slopes/`, drawn over his own town at v1.457; `drawn-with.gd.txt` there is the script that drew them, rough but working (cutting the ground, walls, steps, crops). Not in hand yet: these are for after the break
(see "The next break" in "The order"). One version of each, then his feedback.

**Waiting for Adam. Not jobs yet: build nothing of these.**
- **N3**, how long foods keep. **N39, N40**, the screen for new towns and fleets (first a mock-up). **N21, N31**, hunger, cold and people without a home. **N22** rain. **N24** lamps, strings of lights and bunting (now a go: DECO1). **N27**, the money, with upkeep for quays and
  breakwalls. To talk over, one at a time.

## Part O: Adam's feedback on v1.464 (added 28 Dec 2026, 1:20 am)
His pictures and two saves: Rio-reference, branch `main`, `briefs/adam-feedback-2026-12-28/`. **Private: never into this repo, and the saves never to GitHub's machines.** Read in the code at v1.464; nothing was run.

**Answered, nothing to build:** boats at a real speed (N34) "Right as it is". Bare hills and the slower start: good. Terrace walls, 2.4 m and their speed: fine for now. The 12 trade houses without a big door: fine for now. Gorgona's stone, the winch, the upgrade marks, faster growth, rooms behind windows, moving sunlight: good. Terrace stone beside lanes: "adequate for now". The rest of v1.456 to v1.463: "all look good".

- **Not yet, build nothing. To be talked over with him:**
  - **Better food for richer houses** ("a level 4 house or a level 3 house, for example, might want shellfish, but a level 1 house [...] might just want fish"). Level 4 asks for a delicacy already (shellfish or salted fish).

## Part Q: the code itself, and tools for finding faults (Adam, 28 Dec 2026)

## Part R: new cards, approved from mock-ups (Adam, 28 Dec 2026, 10:23 am)
Pictures and page sources: `docs/mockups/new-cards/` (`dock-routes.png`, `production.png`, `house-ready.png`, `house-not-ready.png`, `store-house.png`, `store-house-warnings.png`, `dock-boats.png`, `dock-boats-order.png`, `new-town-spring.png`, `new-town-too-few-boats.png`, `new-town-ready.png`; the `.dc.html` files give exact sizes, colours and fonts; their picture addresses do not open outside the canvas, use the game's own icons).
Pictures and icons first, few words, no long sentences (his rule of 28 Dec). Function before looks: a working first version, publish it, then he judges it. The numbers in the mock-ups are examples; show only what the game really holds.
- **Changed 10:39 am: all cards take the dark style of the new house card** (Adam: "I do love the current house card mock-up graphics style. Please apply that style to the other cards"). The layouts stay as approved; the cream colours do not. **The dark pictures are in** (28 Dec): `dock-routes.png` and `production.png` are the new ones. UI1 and UI2 may start in their turn.
- **When:** after KA9 and before N14 with N15 (Claude's pick; UI3, UI5, UI6, SH1 and UI4 too, function before looks). SH1 changes the live goods, so not beside O11, O6 or O12. They come out before S2 splits the big files.

## Frame rate: the target (Adam, 28 Dec 2026, 12:12 pm: "whatever is industry standard is a good target to aim for")
- **60 frames a second on an ordinary gaming PC of today**, in a full-grown town. Not testable on his PC or in the cloud: it needs someone with such a PC.
- **On his own old PC (i7-3770, GTX 1050 Ti): never under 30 in a late, full-grown town, and 40 is better** (Adam, 28 Dec, 1:27 pm: "sounds good. 40 is even better - and this comes from late game more so than early game"). No standing still. Measured at 1x speed with the clock running, in one of his late towns; an early town proves little.
- **He plays with the graphics at High** (Adam, 28 Dec, about 6:40 pm: "on my PC, play with graphics set to high, please, or the maximum graphics, because that's my preferred playstyle"). So his PC's tests run at High (v1.494 on), and the target above is judged at High, with "As now" beside it.
- **He updated his graphics driver on 28 Dec at about 1:27 pm.** Speed tests on his PC from before and after that do not compare fairly: run the old and the new version again on the new driver before saying one is faster.
- This is a goal for speed jobs and for O15's report, not a new job. O15 says how far off each of the two is.
- [ ] **HI1 · go · High faster, about 30 pictures a second in his late town, with as little visible change as possible** (Adam, 28 Dec, 10:25 pm, in the run's chat: "Yes"). Done together with FPS1. What cannot be seen goes out when it is checked; what he would see goes to him as pictures first.
- [ ] v1.520 so far **FPS1 · go, start tonight beside the others (Adam, 28 Dec, 10:08 pm: "I agree you start this tonight") · What costs frames in a late town, and how to get them back.** His words, 10:03 pm: "look at how to increase frame rate per second on late run? Look at what's costing it. Base this on what it learnt from my PC."
  - **His PC is off tonight. He may turn it on in the morning of 29 Dec.** So do the reading, the cloud work and the test versions first, and have one PC test ready and waiting by about 7 am Sydney. Write in the handover, near the top, exactly what he has to open or press for it to run, in the order he does it, and how long it takes.
  - **Start from what is known, do not measure it again:** `docs/reports/big-towns.md` and his PC's tests 011 to 014. At High in the late town the graphics card sets the pace; in the made towns at As now it is the processor.
  - **Test on his PC, at High and at 1x, in his late town and in town270:** the savings of test 012 **all together** (simpler shapes sooner, dark corners off, shadow edges, shadows, small things and people), because so far they are only added up; then v1.505 and v1.506 or newer in the big towns.
  - **Things hidden behind other things** (his question, 10:08 pm: "If we don't draw things on screen that the player isn't looking at, would that have an effect?"). Godot leaves out what is outside the picture by itself. What stands inside the picture but behind a house or a hill is a different thing: no occlusion culling setting was found in `project.godot`, and none in `main.gd`, `look.gd` or `orbit_camera.gd` (the other scripts were not searched). Check, then try it with houses and hills as simple blockers. It costs the processor something, so time both, from his usual height and from low down. From high up little may be hidden.
  - **Tilt-shift blur** (his question, the same message): it costs the card time and saves none by itself. Do not build it. If it is cheap to do beside the rest, time a simple one, so that he has a number.
  - **What comes out:** a short report, best first: what each step brings, what he would see change, how sure. Steps that change how High looks: pictures side by side, and he chooses. **This job looks and tests; it puts no change of looks out by itself.**

## Part S: from the talk on Foundation and Manor Lords (Adam, 28 Dec 2026, 10:39 am: "Love all your other points! Approved")
- **Later, not a job yet:** the crates by a store house show what it really holds.
- The new store house card and the new house card are drawn and approved: **UI3, SH1 and UI4 in Part R**.

## Part T: graphics settings, and better plants and objects (Adam, 28 Dec 2026, about 5 pm)

His words: "Can you improve the graphic capabilities of those 3D assets? But maybe it's time we added in settings to the game graphics. Please add this to the repo run, for this run. Thanks." Both are for this run (Claude's reading of "this").

- **When:** GS1 now, beside the others. AS1 after N14. Both before S2.

## Part U: the stone pine (Adam, 28 Dec 2026, 10:35 pm)

## Part V: closer to Manor Lords and his target picture (Adam, 28 Dec 2026, 10:36 pm)
His words: "add to do the looks and just really make what decisions it can." So decide what is open yourself, ask nothing, list it in the handover. **One round each first,** as for TREE1: make it, publish it, go on. **More rounds at the end, see "Second and third rounds" below.** The thinking behind it: LOOK and NUDGE in `claude/next-run-sheet.md` (these parts of that sheet are "go" now, the rest is not). Target picture: `Rio-reference`, `look-target-v4/`, never into this public repo. Look at the newest version first: the comparison was made with v1.455 to v1.464.
- **For all:** pictures old beside new, from his usual height and close by. His graphics card is over its budget at High already, so LOOK2 and LOOK3 may cost next to nothing: time them, and add them to the next test on his PC. If a new one is plainly worse or clearly slower, leave its switch on the old one and say so.
- **When:** tonight, beside the others when it is safe, with TREE1. SH1 with UI4 and FPS1 have the first claim. Before S2.
- **Second and third rounds (Adam, 28 Dec, 10:37 pm: "do a first round. If you've got time at the end of the run sheet, do a second or third round", and until he says stop).** When every other open job is out, or waits only for him or his PC, go back to TREE1, LOOK2 and LOOK3 (and LOOK1 if its sliders need it). At most three rounds each in all.
  - Look at the newest version from his usual height, beside the target, and mend the weakest thing first. If he has said something about it by then, his word goes first.
  - A round goes out only if it is better than the one before and no slower. If a round brings nothing you can see from his usual height, stop there. Keep the pictures of every round.

## Part W: from the next run sheet, what is clear enough to build (Adam, 28 Dec 2026, 10:54 pm)
His words: "Add anything that has enough information onto the end of code's run sheet for tonight." The details, his words and the "Done when" of each stand in `claude/next-run-sheet.md` under the name in brackets: read that part first. **Only these five are "go"; everything else on that sheet still waits for him.** Decide what is open yourself (Claude's picks there hold unless something below says otherwise), ask nothing, list it in the handover. One version each.
- **When:** after everything that was on the list before, the first round of TREE1 and LOOK1 to LOOK3 included, and **before** their second and third rounds. Beside other jobs where it is safe. In this order: PL1, ST1, BW1, HC1, WHY1. S2 and K6 still come when nothing is half done, so after these; if usage is about to run out, these matter more to him than S2.

## Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)
His words: "add your terrace plan to the end of the run. I like all your stair ideas. Please go ahead and build all of those." Decide what is open, list it in the handover. One version each.
- **Six more, Adam, 30 Dec, in the run's chat: "All 6 approved". Later that night: credit Claude in the game's credits for every passion project ("They were your ideas and you should take the credit for them"): each joins the line "Claude's own ideas" when it is out; and "make use of as many free online cloud computers ... that you can legally and ethically use". His subscription ends on 31 December, so in this order, the ones he would miss most first; each goes out as soon as it is finished.**
- **Adam's answers, 30 Dec, about 8:50 am, in the run's chat. Five new jobs, all go, side by side:**
- [ ] v1.570 so far **DECO1 · go, up to 5 rounds · A Decorations button, and plenty to put round the town.** Adam, 30 Dec, 8:53 am, in the project chat: "Decorations button. Can add bunting, string lights, standing lamposts, lamps on buildings, lots of decorations around town, trees, trees in pots. Please, go to town! 5 iterations permitted. All assets must be high quality, but do 2 versions tops of each - I'll hand over to Gemini an asset sheet and get it to refine them". Read as: up to five rounds for the whole job, and no single piece made more than twice. This goes above "Looks: one, then publish" and "three real tries". It takes over N24. What is not in his words below is a pick made for him: list it in the handover.
  - **The button:** "Decorations" in the Build menu, with a picture for each piece and hardly any words. Free, no upkeep, nothing in the game's numbers changes. Placed at once, no building works. Turn, delete and Ctrl+Z work as for other things; the piece stays in the hand for the next one. Saved with the town.
  - **What he named:** bunting; strings of lights; standing lamp posts; lamps on buildings; trees; trees in pots.
  - **Also ("lots of decorations", "go to town"; choose from these and add your own):** pots and pot groups, big oil jars, benches, a vine over a lane, washing across a lane, flags on poles, nets and floats on a wall, an old anchor, barrels with flowers, a bird bath, a small statue. The period is loose on purpose, about 1860 to 1960, so electric strings of lights are fine. Shrines have their own place in the menu already.
  - **Look first at what is there, and do not make it twice:** `lamp_post`, `lamp_post_arm`, `walllamp`, `dock_lamp`, `pot_tree`, the pots of AS1, the lemon he approved, the pine of TREE1, the lanterns of FEAST1.
  - **How they are placed:** bunting and strings of lights go from one click to a second (wall to wall over a lane, or from a post), hang in a curve, and stay above heads and carts. Wall lamps snap to a wall, clear of doors, windows and shutters. Things on the ground follow the slope and never stand where people, mules or carts walk: red there. If a house, lane or wall that carries a piece goes or changes, the piece goes with it or moves to fit; nothing is left in the air.
  - **At night:** lamps and strings light up with the others at dusk. A real light for every bulb is too dear for his card: glowing bulbs, a soft pool on the ground, and only a few real lights near the camera. Time a town with 200 pieces on his PC, old against new, by day and by night. If his PC is not on, get the test ready and go on.
  - **Rounds:** 1, the button and his own six kinds, published as soon as they work. 2, the wider choice. 3 to 5, better placing, the night, and second versions of the weakest pieces. Stop earlier if nothing is left worth doing. His feedback between rounds counts above this; never wait for it.
  - **The asset sheets, wanted early, straight after round 1:** `docs/mockups/decorations/`, PNG. Only the game's own models: each piece alone, whole, from the same three-quarter view, in even light, on plain light grey, well apart, with a short name and a number under it. At most 9 to a sheet, about 2300 px wide, one more sheet for each later round. Beside them `for-gemini.md`: a short text to paste with a sheet (same pieces, same places, same view, same shapes and size; better surfaces and detail; no new writing). Say in the run's chat and in the handover where they are.
  - **Added, 30 Dec, about 9:20 am, for round 2** (his notes: "Shipwrecks for decoration", "Add in statue maker"): an old gozzo rotting on a beach, and the bare ribs of a bigger ship in shallow water (`boat_frame` is a start). They may lie on a beach, on rocks and in water down to about 1.5 m: the only decorations that may. And two or three statues on a plinth for a piazza. The statue maker himself is not a go yet.
  - **What comes back from Gemini** goes into the private repo `Rio-reference`, `briefs/decorations-2026-12-30/`: the look to aim for, not to be copied into the public repo. Working from it is a new job, once he says so; it is not one of these rounds.
- **Adam's notes of 28 and 29 December, gone through with him on 30 Dec, about 9:20 am, in the project chat.** He sent a page of ideas and then said: "Things you have enough info for can start now". The seven below were clear enough and are **go**, one version each. His other ideas, with Claude's suggestions, stand in `claude/next-run-sheet.md` under IDEAS: those are **not a go**. What is not in his words here is a pick made for him: list it in the handover.
- [x] v1.601 **SAIL1 · go · Slow until the sail is up.** "Change sailing: ships are slow until sail unfurled." Today the sail is set in about 10 seconds once a boat is 9 m clear, while it gathers way over 12, so one hardly sees that the one brings the other.
  - Pushed off or under oars she makes about a quarter of her speed (pick); as the sail opens she gathers way; near the harbour the sail comes in and she slows.
  - **The whole trip takes as long as it does now** (`sea_speeds.json`): no route, hour or price changes. Every kind that has a sail, the trading ship too.
- [x] v1.598 **CT2 · go · Riomaggiore and Manarola.** Adam, 30 Dec: he circled the parts he likes on a picture of the real heights; "you can use that as a rough guide. If that would split a cliff in two, I'll let you decide what would look natural, whether or not it just ends in a complete vertiginous drop into the sea, or you step it off, is up to you. Shrink to 70% sounds great" (Riomaggiore; Manarola at its real size). "Can you have that so it's a varying shore length? So for example, one port might have space for 1 or 2 boats, the other one might have space for 2 or 3." He wants small towns where the ground is the limit, so that players choose their buildings with care. How Vernazza was made: `tools/island/VERNAZZA.md`.
- [ ] v1.583 so far **DECO2 · go · The decorations as on the sheet Gemini refined.** Adam, 30 Dec: he sent the sheet back, and to "Shall I remodel the decorations to match your sheet, in that order?" he said "Yes please". The order: lamps, bunting, string of lights, pots and the wooden post first; then the trees, one kind at a time, because leaves cost his graphics card most. The sheet is private: Rio-reference, `briefs/decorations-2026-12-30/`: the look to aim for, modelled anew, not copied into this repo. The pieces keep their names, sizes and places, so what he has placed stays.
- [ ] **WASH1 · go · Washing that hangs like cloth.** Adam, 30 Dec, 12:32 pm, in the project chat, of his Gemini sheet and Claude's proposal for it: "Sounds good, approved". In a picture of a lane today's washing is stiff, flat and grey. One version, published, then he judges. The sheet is private: `Rio-reference`, `briefs/washing-2026-12-30/`, on its `main` branch (fetch it first): the look to aim for, modelled anew, not copied into this repo.
  - **Approved from the sheet:** 1 and 2 (sheets, single and layered; the most useful, they show from his usual height), 3 (striped tablecloth), 6 (tea towels, for short lines), 9 and 10 (shirts, trousers, apron), 11 (cloth over a balcony rail, on the game's own railing). Number 5 as plain woven cloth, not terry towels. **Not now:** 4 quilt, 7 lace, 12 wall rack.
  - **Colours:** the sheet is too beige and would vanish on cream walls. Add faded blue, brick red and white.
  - **Shape:** soft folds, a curved lower edge, a sagging rope, wooden pegs. Shirts are the riskiest: they must not look like card. If they do, leave them out and say so.
  - **Who has it:** poor and getting by houses. **None on prosperous fronts** (today `rich` 0.03 in `kit.json`, `washing.chance`: make it 0; `poor` 0.3 and `middle` 0.14 may stay: pick). The balcony cloth follows the same rule.
  - **What is there:** `kit/washing.glb` (LineA, LineB, 618 triangles, one width stretched from window to window) placed by `facade.gd`; the yards' washing in `yards.json`. Both get the new cloth. Stretching must not pull a shirt wide: space the pieces along the line instead.
  - **A gentle sway,** in the shader, from the game's one wind (`wind.gd`), still while the game is paused. For washing only: the rest of V7 stays parked.
  - **Light on his card:** folds up close, Godot's own simpler shapes further off. Time `late` old against new. If DECO1's "washing across a lane" is in, it uses these pieces.
  - *Done when* old and new stand side by side in a lane, close and from his usual height, with a poor, a getting by and a prosperous house.
- **Two more looks jobs, Adam, 30 Dec, 12:46 pm, in the project chat: "All approved, all technical decisions deferred to you as the expert".** Pictures: private repo `Rio-reference`, `main` branch (fetch it first), `briefs/house-look-2026-12-30/`; read its README, it says which parts of the pictures are mistakes. The look to aim for, modelled anew, not copied into this repo. The how below is Claude's pick: change it where measuring says so, and list it in the handover.
- [ ] **PLANT1 · go · The last paper flowers, the little trees, a little grass.** One version, published, then he judges.
  - **The flower pot on the balcony** in his picture looks like folded green and pink paper. AS1's flowers (v1.499, v1.504) are better. Find where the old kind still stands and put AS1's there: first see whether it is an old piece or an old version of the game.
  - **The little round trees in pots** (`pot_tree.glb`, Bay, 1,441 triangles) are solid green balls: leaves as cut-out pictures, an uneven edge, no more triangles than now. The lemon stays.
  - **Clay pots:** a clear rim and bands, small differences in colour. In the surface where it can be.
  - **Grass at the foot of lane walls,** less than in the picture, mostly on quiet lanes, only near the camera, never in front of a door or where people walk. Use the tufts there are. It follows the Picture setting.
  - **The cobbles stay as they are.** The ground is the dearest surface close by (8 ms).
  - *Done when* old and new stand side by side in a lane, close and from his usual height, and `late` is timed old against new.
- [ ] **HOUSE1 · go, but as a test only · New corner stones, balcony, arch, window frames and shutters.** On 22 Dec he found almost all of v1.311's remade house pieces worse in the game, and they came out. So: **new pieces beside the old ones, shown on test houses; no house in the town changes until he has said yes.** This goes above "publish the first version of looks". Do not start from v1.311's pieces.
  - **The test houses,** old and new side by side in the same light, easy for him to reach in the game, and as pictures: a poor or getting by stone house, a prosperous stone house, a rich plastered house, a coral one, a harbour building.
  - **Corners by house:** style 10 on poor and getting by stone houses (few holes, honey stone); 8 on prosperous stone houses; 5 on rich plastered houses; 6 on harbour buildings; 12 on a few coral or red houses only. Long and short stones take turns, each goes round the corner as one block. They stand out only 2 to 3 cm, worn edges, thin sandy mortar, no dark gaps. All the kit's corner angles.
  - **Balcony:** a slab with a moulded edge on scroll brackets shaped like number 10. Prosperous: the carving of number 2 as a bump picture (normal map) on that shape, fading out with distance. Others: the plain bracket. No parallax: it costs several looks for each dot and cannot change the outline. The railing stays.
  - **Arch:** real stone joints and a keystone; a little more shape is allowed, there are few.
  - **Window frames:** the simple shape stays; cracks, chips and warm stone in the surface. The glass stays.
  - **Shutters:** worn paint, grain and iron hinges in the surface, no new triangles. Today an open leaf has 872, its slats modelled: try flatter slats. **Colours stay as they are;** the wear follows wealth.
  - **Speed is his big worry** ("I don't want speed hugely affected"): one shared stone picture for all of it, no more drawing orders for each house. Before he is asked, build `late` with the new pieces everywhere on the side branch and time it on his PC, old against new, turns swapped, close by, usual height and from high up. **Limit: 1 ms.** Over it, make it simpler. If TOP20 is out, use its numbers. If his PC is not on, get the test ready and go on.
  - *Done when* the test houses are in a published version, the times are written down, and the handover asks him, piece by piece (corners, balcony, arch, frames, shutters), which go into the town.
- [ ] **CHIM1 · go · Chimneys that show the house's level, and smoke in winter.** Adam, 30 Dec, 1:10 pm, in the project chat, of Claude's proposal: "let's tie this to house level, eg 1 to 5 etc. can then read a houses LEVEL from its roof". One version, published, then he judges. It takes over the chimney smoke of V8. Pictures: private repo `Rio-reference`, `main` branch (fetch it first), `briefs/chimneys-2026-12-30/`: the look to aim for, modelled anew, not copied into this repo.
  - **By level, never by wealth** (his words: it is not realistic that getting by houses would change their chimneys). So H3's brick stack for poor houses (`plain_poor`) no longer decides the chimney; its timber ends under the gable stay. The five shapes are picks:
    - **1:** a short, square brick stack, open at the top, much as H3's now.
    - **2:** the same height in plaster, with two clay tiles leaning together on top.
    - **3:** a plain plaster shaft with a small tiled cap on four posts. No moulded ledge.
    - **4:** taller, a one-step ledge, a larger tiled cap.
    - **5:** his Gemini picture: a stepped ledge, plaster posts, a big tiled cap, a lead strip where it meets the roof.
  - **To be told apart from his usual height,** by outline and height, not by fine detail. That is the point of the job. If two look alike from there, make them differ more.
  - **Cottages have their own** (they stop at level 2): a short stack in the cottage's own rough stone with a flat stone slab on small stones; at level 2 a little taller, with two leaning tiles.
  - The chimney changes when the building work of a new level is done. If a house ever goes down a level, its chimney follows (pick), or the roof would say something wrong.
  - Real curved tiles only on the cap's ridges and edge, where the outline shows; the rest in the surface. Plaster paler than now, with soot under the ledge and streaks; the house's own wall colour still shows. On slate roofs the cap is slate. Small differences in height, turn and soot from house to house. BRUSH1's strokes stay on plastered ones.
  - **Speed:** follow `docs/reports/top-20.md`: at most 300 triangles close by (level 4 and 5: 500, pick), 100 from 40 m, 20 from 100 m; one shared picture, 1 or 2 paints; a shadow in one simple piece as now (`SunReach.box`). No more drawing orders for each house than today.
  - **Smoke only in winter** (his words). **At most 15% of the town's houses at once, to start** (his words); the number goes in data, easy to change. Picks: rounded down, but one house at least; only homes with a family living in them; mostly morning and evening; the houses take turns, not all starting together. Lime kilns keep smoking whenever they burn and do not count.
  - **The look:** not `kiln_smoke.gd`'s hard-edged puffs, which look like paper cut-outs here. Thin, soft, faint puffs that start inside the opening, never beside the shaft, lean with the game's one wind (`wind.gd`), spread and fade. About 4 to 6 puffs a chimney (pick), none from far away, still while the game is paused. The kiln's own smoke stays as it is.
  - A switch in Test tools for the chimneys, old and new, and one for the smoke, with "smoke now" so that he need not wait for winter.
  - *Done when* the five levels and the two cottages stand side by side, close and from his usual height; no more than 15% smoke in a big winter town and none in the other seasons; and `late` in winter is timed old against new, chimneys and smoke apart. If his PC is not on, get the test ready and go on. If the smoke is too dear, fewer houses smoke, not fewer pictures a second.
- **Two more, Adam, 30 Dec, about 10:57 am, in the project chat:**
- **Four jobs from published studies: Adam, 30 Dec, in the morning, in the project chat.** He had been shown six studies and said of four of them (help for newcomers, tapping pictures, life in a square, the tuna): "3 to 6 is probably the most interesting, with number 4 of those being probably the most interesting of the lot. Happy for you to run with how you implement these." Number 4 is HELP1. All four are **go**, one version each, then he judges. The studies with their numbers, and how far to trust them: `docs/research/README.md`, part 1. How the jobs are done below is Claude's pick: list it in the handover. **Part 2 of that page is not a go.**
- [x] v1.606 **HELP1 · go, after GOAL1 · Help at the moment it is needed.** No tour, no manual at the start, nothing locked. GOAL1 mends the goal box; this adds small hints beside the thing itself, each the first time it is needed.
  - **A hint** is a picture and at most about eight words, with a short arrow to the button, the house or the spot on the ground. One at a time. It goes when he does the thing or clicks it away, and does not come back. It never lies over a button or another text, never stops the game and never moves the camera.
  - **When:** by need, not by the clock. The finder of WHY2 (`first_cause`) knows what holds a town up: use it. Start from where the four newcomers of NEW1 got stuck (`docs/reports/newcomer.md`), at most twelve hints in all. Surely: nothing is drawn yet; plots are drawn but not approved; homes wait for wood or stone; a family has no work; the first catch has no stall; the first house that may grow; the first "too far"; the first cart that steps stop; and **"Rest the mouse on things"**, once, if he has not done so in the first minutes (three of the four never found out).
  - **Who sees them:** on in a new game, off in every town saved before, so that Adam's own towns stay quiet. "Hints" in the Menu switches them on and off and can start them anew. No help button beyond that: in the study it did harm in one game.
  - All in one data file: the need, the place, the picture, the words.
  - **Measure it as the study did:** the newcomers of NEW1 again, the same start, 15 minutes each, with hints and without (the impatient one and the one who rarely plays; all four if the usage bears it). Count the minutes to the first family, the families at the end, how often one was stuck for more than a minute, and who would have given up. If hints bring nothing, say so and leave them off: in the study's two simpler games they brought nothing either.
  - *Done when* a new game can be played to ten families without a hint that is wrong or late, an old save shows none, and the comparison stands in `docs/reports/newcomer.md`.
- [ ] **PICK1 · go · Choose the light by tapping pictures.** A button in the panel of the light sliders: the view he is looking at, nine times, small, each in another light. He taps the one he likes best, nine new ones come round it, and after some five rounds he presses "Keep this" as now. Closing it changes nothing. One step back is always possible.
  - **The method** is the study's: through the best picture so far and the place where something better is expected lies a flat sheet in the space of the sliders, and the nine are points on it. If that is too much for one version: the best stays in the middle, the other eight lie round it on a sheet turned by chance, and the circle gets smaller each round. Read the licence of the authors' code before taking a line of it; the idea is enough.
  - **What it turns:** the ten sliders of the hour he is at (morning, noon, late), inside their own limits, so that no picture can be broken.
  - **The pictures are the real game,** taken small one after the other (480 x 270 is enough) and shown as they come. Aim for a round in about a second and a half on his PC.
  - Keep the search in a file of its own that knows nothing of light, so that it can serve other looks later (the sea's colours, stone).
  - *Test it without him:* a robot with a secret set of numbers taps the nearest picture each time. In nine of ten tries it should be clearly nearer after eight rounds than with pictures made by chance.
- [ ] **SQUARE1 · go · People linger in the piazza.** Today people only cross it with a load or come for water. As with the feast, it is drawing and walking only: no number of the game changes, nothing is saved, and nobody is taken from work (only families of whom nobody is out).
  - **How many and how, from the study:** at any moment about 43% of the people in the piazza stand, lean or sit; the others pass through. Two in three alone, 28% in pairs, a few in threes or more. On broad steps only half are alone. Two who stand together turn to each other. In data, with the study's name.
  - **When (picks):** some in the morning at the stalls, few at noon and then in the shade, most from about four until dusk, nobody at night. At most 24 in one town, and about one family in six at the best hour.
  - **Where:** at the edges, never in the middle and never where carriers walk: the rim of the well, steps, benches, a wall to lean on, the church's steps, beside the stalls.
  - **Poses:** those of FEAST2 (v1.572: people who bend, turn and sit), and what the free movement library he has holds (Quaternius, `CREDITS.md`), before making any. For how people rest and talk there: `Rio-reference`, `paintings/`, 08 and 10 (Signorini, Riomaggiore, 1892 to 1894).
  - They come from their own door and go home. "People in the piazza" in Test tools switches it off.
  - *Done when* counts at five hours of a day in `late` are within a tenth of those shares, a day with it and one without give the same saved game, and there are pictures of the morning, noon and the late afternoon.

## From the next run sheet, moved over (Adam, 30 Dec 2026, about 11:20 am)
He ticked all seven on a card in the project chat, and "Next, before looks jobs" for their place. The thinking behind each is in `claude/next-run-sheet.md` (START, GROVES, IDEAS 1, 2, 3, 6, 12). Where the two differ, this list counts. "Pick" = Claude's choice, his to change: put each one in the handover.

- [x] v1.599 **START1 · go · Game settings when a new game begins.** "Game settings at start, similar to how manor lords does it". Today "New game" clears the island and starts at once.
  - One screen, pictures first, hardly a word: three big cards, **Calm, Normal, Hard**. One click and Start. Under "Change", rows of small picture buttons; changing one makes it "My own".
  - Rows for now: starting supplies (little, normal, double) and wells (springs only, anywhere; his wish of 27 Nov). The island, if more than one can start a game: check first. FAIR1 adds its rows.
  - **Show a row only when what it changes is in the game.** No seasons, rough seas, sinking ships or hunger yet: those are not a go. So Calm, Normal and Hard differ only by these rows (pick: Calm double, Normal normal, Hard little). Do not promise sinking ships on the card. (Since about 1 pm ROUGH1 and HARD1 are a go: they bring their own rows and pictures later. Nothing changes in this job.)
  - The choice is saved with the game and shown in the Menu. A new game never carries over the last one's choice (`new_game.gd` has the one list of what is cleared).
  - *Done when* Normal plays exactly as today's new game; each setting survives saving and loading; it works through the real menu by clicks; the fresh start passes on all three cards.
- [ ] **SHIP1 · go, after LH1 (the same boats) · Bigger ships for bigger towns.** "Size of town dictates what goods can be imported. Kind of like how manor lords locks goods".
  - Count **families**, not the town's level (picks: 12 and 40). Every town: a trading gozzo with grain, salt, stone and wood. From 12 families and a berth deep enough for it: a tartana, also clay, lime, fibre, wine, oil, lemons, pottery. From 40 families and a berth for a leudo: also furniture, clothing, and the luxuries.
  - Goods in `data/trade_post.json` that are named in none of these: put each with the ship that fits, and say so.
  - What no ship brings yet is grey, with a picture of the ship that would, and the families it wants.
  - **Nobody may get stuck:** whatever a small town needs to reach 12 families has to come by the gozzo. A ship that called once does not stop calling because a few families left (pick: only below three quarters of the number).
  - It is about buying. What a town sells goes on as today, with every ship.
  - *Done when* a town of 5, one of 15 and one of 45 families each get their own ship and list; the fresh start reaches 12 families.
- [ ] **FAIR1 · go, after START1 · How his own towns share goods: freely or by fair trade.** First version without a mock-up (he was told so). Players are divided on it, so the player chooses at the start.
  - **Free sharing** is today's game and stays the normal setting. With it the player picks how many towns share: 1, 2, 3, 4 or all. The first town is not counted (pick). When a town is founded and places are left, ask with two pictures: "Sharing" or "Its own city". Between sharing towns goods go freely; with every other town it is fair trade.
  - **Fair trade:** a route has two sides, what goes and what comes back, worth the same. A small pair of scales, pictures and one number a side. Worth = what the trading ship pays (`trade_post.json` `sell`); a good without a price there needs one, in the same file.
  - **Payment may be goods, coin or both, up to all of it in coin** (Adam, 30 Dec, 11:25 am: "can just pay in coins if wanted, so could be 100%"; this replaces the half of 11:21 am). The player chooses on the route what comes back: a load worth 20 can be paid with goods worth 20, with 20 coin, or with a mix. Coin goes from the purse of the town that receives the load to the purse of the town that sends it. The scales show the coin as its own small pile. Is the purse too empty, the load shrinks to what can be paid. The same on Calm, Normal and Hard (pick). Where goods come back, the boat brings them home on the same trip. Is one side short that day, both shrink to match. No debts.
  - **No way round it:** a route can send coin too (`routes.gd` `is_coin`). Between towns that trade fairly, coin sent for nothing would be free help by the back door: it has to be matched like any other load.
  - **Free help for a new town depends on the setting** (Adam, 30 Dec, 11:19 am: "if a player build a town and just 11 families that get free help forever in a hard setting if they chose fair trade that doesn't make sense"). Only under fair trade. The founding cargo is always free. After that (picks):
    - **Calm:** free until it has 12 families, with no time limit.
    - **Normal:** free until it has 12 families or for its first year (16 sunrises), whichever comes first.
    - **Hard:** no free help.
    - Its own row under "Change" with these three choices, shown only when some town trades fairly. Once help has ended it never comes back, also when families leave. The route shows it with a small picture and the sunrises left; a warning 4 sunrises before the end, because the route then needs goods coming back.
    - On Hard a new town must still be possible: it can sell its own goods from the first day, buy from the trading ship, and the gap in coin holds. If the scripted game cannot get one going, say what is missing and do not quietly add help.
  - The choice is fixed for the whole game (pick).
  - *Done when* free sharing with all towns runs exactly as before; under fair trade no route gives away more than it gets, apart from the new town rule; a town kept at 11 families loses its help after 16 sunrises on Normal and never has any on Hard; a town founded under fair trade reaches 12 families in the scripted game on all three; land routes follow the same rule.
- [x] v1.601 **WINTER1 · go, small · Dark earlier in winter, later in summer.** "MAYBE change day length based on seasons". **Only the light:** dark about an hour and a half earlier in winter and later in summer, spring and autumn between. Working hours, spoiling time and every number stay as they are. LH1's "after dark" follows the real light. LIGHT2 and the light sliders have their own times of day: look at both first. A switch in Test tools.
- [ ] **MASON1 · go, after HARB1 · A stonemason, and upkeep in stone and wood.** "Stone wood upkeep of piers harboursv quays etc, keep stonemasons relevant".
  - Once a year, after winter: a twentieth of the stone in piers, quays and breakwalls, a tenth of the wood (picks). A new trade, the stonemason, fetches it and mends: one family for about 200 stone built.
  - Not mended: gaps and weeds, and unloading a quarter slower. **Nothing ever falls down,** and mending puts it right.
  - A small harbour (pick: under 40 stone) needs none, so that a young town is left alone.
  - The production screen counts it, and the harbour's card shows it as a picture with a number.
  - *Done when* a big harbour with a mason stays whole over two years, one without gets slower and recovers, and the fresh start passes.
- **Four more from published studies: Adam, 30 Dec, 11:22 to 11:24 am, in the project chat,** after he had seen the trial pictures: "the mirror and brush marks are incredible. It's the best thing I've seen in quite some time"; "Two and one are absolutely amazingly incredible, and I really, really want to move forward with those as priorities"; on the study of what feels smooth: "that's fascinating, keen to move forward with that". The studies: `docs/research/README.md`. The trials with their shader text: `docs/research/trials.gd` (v1.568, for still pictures in the cloud). **The pictures to aim for** are private: `Rio-reference`, `briefs/studies-2026-12-30/`. How the jobs are done below is Claude's pick: list it in the handover.
- [x] v1.604 **BRUSH1 · go, a priority · Brush marks on painted walls.** The painted walls are quite flat today (`plaster.gdshader`: "flat: no bumps"). In the study people took a brushed surface for real 77% of the time, a smooth one 27%. Aim for `brush-marks.jpg`.
  - Strokes of a broad lime brush laid criss-cross, and a wall that is not quite even, so that the sun catches them. Where the lime lies thicker it is a little lighter.
  - **Every house its own hand:** direction, strength and evenness from the house's seed; stronger on worn walls, finer on rich ones. In the trial all walls slant the same way.
  - On chimneys, side walls and plastered placed buildings too. Not on stone, brick, window frames or corner stones; it stops where the plaster has fallen off.
  - **Light on his card:** in the trial every dot looks about 16 times into the noise picture. Bake the strokes into one small picture of bumps (a tool in `tools/`), so that two looks are enough. Aim: under 0.5 ms at his usual height and under 1 close by.
  - It fades out where a dot of the screen covers more than about 5 cm, without a flicker while the camera moves. A wall must not get darker or lighter on the whole.
  - *Done when* it is out with pictures of the morning, noon, the late afternoon and a lamp-lit night, from close by and from his usual height. The timing on his PC goes in with the next tests; if it is dearer than the aim, make it lighter without asking.
- [ ] v1.595 so far; the 2nd round (the calmer, the clearer) is still to do **MIRROR1 · go, a priority · The harbour's water mirrors houses, boats and piers.** In the study the mirror was what people missed most in deep water; ours shows only the sky. Aim for `mirror-morning.jpg`.
  - **NEW, Adam, 30 Dec, 3:29 pm: the calmer the water, the clearer the mirror** ("Yes very happy for water to get clearer as it gets calmer, love it"). One answer for calm, the game's own (`calm.gd` `share()`, by which the sea is already painted): at `calm_below` or less the mirror is whole; from there it gets fainter and more broken; from about `half_below` on there is none (pick). So a breakwall makes a clear mirror. As the map stands with nothing built, Porto Vecchio is about 0.3 to 0.5 near its shore, so a faint one; Cala del Ceppo is open sea, so next to none. **If the first version is nearly out, publish it as it is and make this its second round, in the new chat.** Do not hold up FINISH UP for it.
  - **How strong:** as calm water really mirrors from that side, and so much less of its own colour: about 4% seen from 38 degrees above, 14% from 20, 40% from 8. Where nothing is found, the sky as today.
  - **Where:** calm water near land. Where the look is steep there is almost nothing to see, so the work is left out: **from his usual height it must cost nothing.**
  - **How:** the trial follows the look on after the water through the finished picture, with up to 64 steps a dot. Get along with about 20. If that does not look good for its time, try the other way: a small second picture of the harbour, seen from under the water's face, made every other picture. Take what looks best for its time.
  - **The weak spots,** known from other games: what lies outside the picture or behind a boat cannot be mirrored. Let it fade softly into the sky: no hard edge beside the end of a row of houses, nothing that jumps while the camera turns, no grain.
  - **At night** the lit windows, the lamps and the lights of the feast must lie on the water too, as long broken streaks.
  - The sea is then painted after everything else: look at nets, smoke, glass, the inside of boats, foam and the sea chart.
  - Aim: at most 2 ms on his PC at High from low down. A row "Mirror on the water" in Menu, Graphics; off at Low.
  - **Rounds:** the 1st version goes out as soon as it is right in pictures, up to two more after it.
  - *Done when* there are pictures from low down, half high and his usual height, in the morning, at noon, in the evening and at night, a row of pictures while the camera turns, and the time on his PC.
- [ ] v1.596 so far **SMOOTH1 · go, after BOAT1 · No stops: steer by the slowest pictures.** The study: the usual picture says little about how smooth a game feels, the slowest 5% nearly all; people were content when those ran at some 80% of the pace aimed at. (Measured from 60 a second up. Here it is a guide.)
  - **The yardstick first, small:** the freeze log writes a plain line every minute already. Add to it the usual picture, the slowest 5% and the number of stops over 100 ms, and a sum when he closes the game; write down stops from 100 ms on, not 250. The counter in Menu, Graphics shows the slowest 5% beside the pictures a second. So every evening he plays becomes a measurement.
  - **One fixed round for his PC,** the same every time, about five minutes at High in `late` and town270, at 1x and at 10x (he plays much at 10x): load, look round, zoom in and out, a whole day with its evening, night and sunrise, an autosave, a new family, a house that grows, each big card once, one building placed.
  - **Then mend the stops, longest first.** Known: the boats' courses after a load (BOAT1), 1.1 s in `late` and 0.45 s in town270 at 1x (tests 077, 078), a big town drawn anew when a family comes (25 to 140 ms), the first 20 seconds after a load.
  - **Aim** (picks): after loading, no picture over 100 ms in those five minutes in `late` at 1x, and the slowest 5% at no less than 80% of the usual pace.
  - No look, rule or number of the game changes. From now on every report on speed names the slowest 5% beside the usual picture.
  - *Done when* `docs/reports/smooth.md` has the round before and after, and what is left with its cause.
- [ ] **COLOUR1 · go, after BRUSH1, in one piece of work with PAINT1 · The real house colours of the Cinque Terre, as a second set.** **Adam, 30 Dec, 11:57 am: "Have the game start with our default Borgo colours, not the colours that came from the Cinque Terre study."** So today's colours stay the ones in use, in a new game and in every town he has; the real ones are there to be chosen. Numbers for every trade: `docs/research/house-colours.json`. His town in them: `colours-west.jpg`, `colours-harbour.jpg`.
  - The trade still sets the colour of the wall. `trades.json` `colours` gets the second set beside today's, each with a name and its own `soften` and `vary`; one word says which is in use: **"borgo" from the start.** Everything that asks for a trade's colour reads it there (walls, shutters of bare stone houses, the Functions row), and it can change while the game runs.
  - *Done when* with Borgo every house looks exactly as before; with Cinque Terre his town and a new one are in pictures in the morning, at noon, in the evening and at night; and two neighbours of one trade never show the same shade.
- [ ] **PAINT1 · go, in one piece of work with COLOUR1 · The player chooses the house colours.** **Approved by Adam, 30 Dec, 11:57 am, after he had tried the page: "This is great, love it, approved, ready for moving to the game ... all this is approved to add to the current run sheet and add into the game."** His wish, 11:39 am, in the project chat: "it'd be great as well if we could add under graphics or options or settings the ability for players to choose the colors they want their houses to be ... Potentially going into a paint style selector ... that'd be their own personal library. So if one player wanted the default colours, they could just tick box that. If they wanted the default colours from the paper study, they could tick box that, or they could click a customise option and then choose the colour they want their fishing house and so on to be."
  - **The page he approved** (his own town in a picture, everything can be clicked): `Rio-reference`, `briefs/studies-2026-12-30/paint-page/`, with a README and two pictures. Build it like that.
  - **A row "House colours" in Menu, Graphics,** three tick boxes: Borgo (ticked from the start), Cinque Terre, My own. "My own" opens the paint page.
  - **The paint page** stands at the side like the Graphics page, so that the town itself is the preview: every click paints it at once. Pictures, hardly a word: one small house for each kind with its trade's icon and in its colour, the kinds that stand in this town first; under them the paint pots: the 24 colours measured in the Cinque Terre, then the game's own, then one pot to mix any colour. Click a house, click a pot.
  - "My own" begins as a copy of the set that was ticked before. Undo, "Start again from" Borgo or Cinque Terre, and the eye: while it is held down the town shows the Borgo colours.
  - **One colour is chosen, the game makes five shades of it,** so that neighbours are never quite alike. In linear light, with lime white (0.925, 0.895, 0.83): as it is; 10% lime; 22% lime; each channel to the power of 1.1; 5% lime and 4% darker. Plain homes are the most: they take up to eight pots.
  - **Kept with the player, not with a town:** a file of its own beside the graphics choice, the same in every town and new game. Several own sets, up to six, each a card with a strip of its colours: that is the library.
  - **Paint at once:** set only `tint` in each wall's material, a few houses in each picture. Tried in a copy of v1.568: 58 houses in 0.3 s in the cloud, and it looked the same as building every house anew. Bare stone houses show their colour on the shutters. All that shows a trade's colour follows (the Functions row).
  - **One single house may have a colour of its own** ("Only this one" in the page he approved): click a house in the town, "Only this one", a pot. It belongs to "My own" and shows while that is ticked, as in the page. It is kept with the town, stays when the house gets another trade or a higher level, and is gone when the house is pulled down or all of its kind are painted (picks). What is built on to a house goes with it.
  - *Done when* the three choices, a set of one's own, undo, one single house and a new game (Borgo ticked) work, the choice is still there after closing the game, a single house still has its colour after loading, and there are pictures of the page beside the town.

## Adam's other eight ideas from his notes (30 Dec 2026, about 1 pm): all a go
To "Shall I put all eight ideas on the running Code list now?" he answered on a card in the project chat: **"All eight, and nothing waits"**. The thinking behind each is in `claude/next-run-sheet.md` (IDEAS 4, 5, 7, 8, 9, 10, 11, 13). Where the two differ, this list counts. One version each, then he judges. "Pick" = Claude's choice, his to change: put each one in the handover.

- [x] v1.606 **ROUGH1 · go, after LH1 (the same waiting) · Rough seas, and what a breakwall is for.** "Breakwall: add in rough seas, maybe connected to weather. If no breakwall, ship would then need to wait until seas more calm". "Stackable penalty then if no lighthouse and no breakwall [...] Benefit then if have both".
  - **When (picks):** one sunrise in autumn, one in winter, one in about every second spring, none in summer, none in the first eight sunrises of a game. Which one hangs on the game's own number, so that loading does not change it.
  - **It is seen coming:** from noon the day before, a red flag at every dock, pier head and boat ramp, and a small one beside the season in the top bar. No message.
  - **That day:** where a berth is not calm (`calm.gd`, `band()`) no boat comes in, goes out or unloads. Where it is calm all goes on as usual, if the other end is calm too. This holds for the trading ship as well. Fishing boats, shellfish gatherers and anglers stay home everywhere (pick): that day a town eats what keeps.
  - It is LH1's waiting with a second reason. Both must be over before a boat comes in.
  - **Nothing is lost:** no boat, no load, no dropped trip. A boat far out sails on; she only cannot come in where it is not calm.
  - **The look:** higher waves, more white caps, spray on cliffs and breakwalls, louder surf; behind a breakwall it stays calm. The same shader with other numbers (`docs/research/README.md`, "one number for the wind"). No rain: WEATHER is still to be talked over. Time rough against calm on his PC.
  - "Rough sea tomorrow" in Test tools, so that he need not wait for autumn. A row in START1's settings: none, or ships wait. The card Calm has none.
  - *Done when* a town with a breakwall works on, one without waits and has lost nothing a day later, the two waits stack, a town of ten families gets through the day without hunger, and the fresh start passes.
- [ ] **HARD1 · go, after ROUGH1 and START1 · On Hard, ships can sink.** "Add in hard mode, where ships can sink".
  - **Only with START1's card Hard,** or its row under "Change" (ships wait, ships can sink). On Calm and Normal nothing ever sinks. From this job on the card Hard may show it: a picture, hardly a word.
  - **His choice, 30 Dec:** when the red flag is up his boats **"Wait, unless I send them"**. So on Hard a route, an exploring boat or a founding boat stays in port by itself that day, also behind a breakwall. A button at the route and at the boat sends her all the same, for that one day, and shows the danger before he clicks.
  - **The danger (picks):** a boat at sea on a rough day sinks 1 time in 5 (gozzo), 1 in 10 (tartana), 1 in 20 (leudo); half of that if the harbour she makes for is calm and its lighthouse is lit. Drawn once for each boat and day: loading does not change it.
  - A boat that is far out when the flag goes up makes for the nearest calm harbour or sheltered bay and waits there. Only if she cannot be there by dawn is she in danger.
  - **What is lost:** the boat and what is in her. **The crew always comes home,** a day later. The trading ship never sinks.
  - **The wreck stays** where she struck (DECO1's wrecks), and the day stands in the town's book. One picture in the news, with the way there.
  - *Done when* some hundred rough days played by script give those shares, on a rough day no boat leaves port that he did not send, everybody comes home, and Normal plays as without this job.
- [x] v1.600 **VEG1 · go, after YARD1 is out · Vegetables and basil that people eat.** "Oh where did we get up to with vege plots and herb gardens. Basil surely is an essential ingredient". Today every vegetable and herb is for looks only.
  - **His choice, 30 Dec: "All vegetable plots"** count: the garden of YARD1's cottage and the vegetable plots of "Fill a gap", those that stand already too.
  - **One new food, vegetables:** one more kind beside fish, bread and lemons (`time.json` `foods`, `own_food.gd`), so it helps a home to two and three kinds of food. A crate feeds a family for a sunrise, as a fish does. Sold at the lemon stall and the market stall, no new stall (pick).
  - **Who tends it:** the cottage's family; a filled gap: the nearest home, beside its own trade, at most one garden a home (picks). With nobody there is no harvest, and the card says so.
  - **How much (picks):** a crate each sunrise for every 60 m² of garden, at most two; half of that in winter. The family eats first and sells what is left. Carried like every good.
  - **Fishing stays the backbone.** In a town that has filled every gap it can, vegetables should feed about a third at most. Is it more, lower the yield and say so.
  - **Pesto (pick, small):** an osteria in a town with a garden, olive oil and cheese (GOAT1) serves it, and homes of level 3 and up that eat there pay a little more rent. No new good to carry. Is GOAT1 not out yet, leave it for later and say so.
  - The card shows a picture, the crates a sunrise and who tends it. The production screen counts it.
  - *Done when* a cottage lives on its garden and sells the rest, vegetables can be a town's second kind of food, the production records add up, and the fresh start passes.
- [x] v1.601 **GOAT1 · go, after YARD1 is out (the same tool) · Goats and cheese.** "CHEESE!!!"
  - **A goat pen, the fourth building on a plot of four corners** (`own_plots.json`). Its ground is **not** levelled: goats like it steep, so it may lie where the others are refused (pick: up to about 1 m a metre). A dry-stone wall, a gate, a low shed on a small level floor, a trough, hay.
  - **Goats:** one for about every 40 m², three to twelve (picks). They graze, walk about, climb on a rock, lie down at noon and stand in the shed at night. One model with few movements, made as the mule was. Time twelve of them on his PC.
  - **Who works it:** a family with a new house function, the cheesemaker, within reach of the pen, as a lemon grower needs his trees. One family to a pen (picks).
  - **Cheese:** a crate each sunrise for every four goats (pick). One more kind of food, and it does not spoil: good for winter and for rough days. It also does as the delicacy of level 4, and the trading ship buys it for 1 coin (picks).
  - **The look: Adam's sheet, 31 Dec, 6:03 am ("yes").** Private repo `Rio-reference`, `main` branch, `briefs/goats-2026-12-31/` (`goat-sheet.jpg`, README). The look to aim for, not copied into this repo. If it cannot be opened, go by these words. Bring what is built already nearer to it; do not start again.
    - **Goats:** one shape, four coats, mixed in a herd: brown with dark legs and a dark stripe along the back (the main one); grey; cream; brown with white patches. Curved horns, slim legs, short rough coat. Poses: standing, grazing, lying with the legs folded, front feet on a rock. **No kids:** later.
    - **Shed:** low, open in front, slate roof with plain slate along the ridge (no red tiles), rough honey stone as the cottages have, not neat bricks. **Wall:** the game's own dry stone. **Gate:** simple upright slats between two posts.
    - **Trough:** one worn stone block. **Hay:** one simple heap, no loose straws. **Cheese crate:** pale round cheeses, hardly any straw.
  - *Done when* a pen stands on ground the other three refuse, a family makes cheese and the town eats it, no goat leaves the pen or stands in a wall, all is there after loading, and the fresh start passes.
- [ ] **EXPLORE1 · go, FOG1 is out; after LH1, SAIL1 and SHIP1 (the same boats) · Explore by ship himself, up to 4 rounds.** "Explore islands by moving ship yourself only see small part of island (and blocked by high mountains) until whole mountain has been circumnavigated". "Shift click to set up waypoints, clicking on mini map too".
  - **The way:** pick a boat (dock card, Boats, or click her) and Shift-click points on the water: in the usual view, on the small map or on the old sea chart. A thin dashed line shows them, Backspace takes the last one back, Enter or a button sends her. After the last point she sails home by herself (pick). Today's "send her to the north-east" stays as the easy way.
  - Points may lie under the cover, and nothing about them gives the land away. Is there land in the way, she stops off it: "Land ahoy!" (AHOY1).
  - **What she sees:** FOG1 opens a whole island as soon as a boat is there. New: it opens only as far as one sees from the boat (pick: about 120 m, never behind higher ground). The far side stays covered until she has been round. On the chart the coast is inked in as she passes.
  - What is open can be used at once: a spring he has seen he can settle. An island counts as charted when nine tenths of its coast is seen (pick).
  - **Eight to ten small finds** along the coasts and at sea, each once: a wreck with some crates, a chest of coin, a whale, a sea cave. A picture in the town's book and at most a small gift; no new rules (picks). Round 2 or later.
  - *Done when* a boat sent round an unknown island by clicks uncovers it piece by piece, nothing shows before, the easy way still works, and it is not felt on his PC.
- [ ] **STATUE1 · go, after DECO1's round 2 (its statues) and MASON1 (the same stone) · A statue maker.** "Add in statue maker".
  - A house function for homes of level 3 and up, like the furniture maker (pick): 4 stone, or 1 Portoro, for a statue every 4 sunrises. It is carried to a store house like every good.
  - **What it is for:** a statue from the Decorations button takes one from the store and costs no coin; without one it costs coin (pick: 20). The trading ship buys them for 12 coin (pick). Portoro makes a dark one.
  - It leaves the town's reserve of stone alone (`limits.gd`) and stops at three statues in store (pick).
  - *Done when* stone becomes statues that are carried, sold and set up, and one that is taken away goes back into the store.
- [ ] **SHAPE1 · go, after YARD1 is out · A building that takes the shape he draws.** "Ability to free hand draw single building. Place 4 corners like manor lords and it puts a building that matches the footprint formed".
  - **First the store house only** (pick). It is made like a house, so the house builder can raise walls and roof over any shape of four corners. A church or a dockhouse is one fixed model and would stretch badly.
  - A third picture beside YARD1's two: the building fills the shape. The same four clicks and the same preview. The wide green door looks at the lane, few small windows, stone walls. From about 5 by 6 to 12 by 18 m, one storey (picks).
  - **It does and costs what a store house does today,** plus stone for its walls by their length (pick). Whether a bigger one should hold more: his answer was **"Decide after I've tried the plots"**. So do not build that; ask him in the handover.
  - *Done when* ten odd shapes on flat and sloping ground each get a store house without a gap or a roof hanging in the air, it works as today's does, and he has pictures of five of them. Then he says which come next.
- [ ] **GLASS1 · go, after SHIP1 · A glass furnace.** "Maybe add in glassmaker, ala murano glass".
  - Today luxuries (glass, lace, spices) come only by ship, and level 5 homes want them. With SHIP1 they reach towns of 40 families. This lets such a town make glass itself. As he said of wine: "All the more rewarding when you can then produce it yourself".
  - **A placed building, like the lime kiln,** for a town of 40 families: 80 coin and 10 stone (picks). A round furnace under a tiled roof, smoke by day, a red glow at dusk, bottles before the door. A smaller town sees it grey, with the families it wants.
  - **Hungry for firewood:** 6 wood and 1 lime for 2 glass a sunrise (picks). Sand comes from the beach and is not counted. It has a limit like the other works.
  - **Glass does for level 5 what the ship's luxuries do,** at the same stall. The trading ship buys it for 3 coin (pick).
  - *Done when* a town of 40 families serves its level 5 homes without the ship, and the game says why when the wood runs out.

## Added by Adam, 30 Dec 2026, 3:00 pm: for the NEW chat, not for the one that is finishing up
- [x] v1.601 **PLOT1 · go · Draw one single plot, and see its house while drawing.** "ability to draw single plot. This would calculate the house that would fit the area as player draws or resizes, rather than waiting for final click to then draw houses like the current plot builder".
  - A second way beside today's "Plots", which stays as it is. One plot, one house.
  - From the moment there is a shape, the house that would stand there is shown and follows the pointer, also when a corner of the finished plot is pulled later. Too small, too steep or in the way: red, with the reason as a picture or a few words.
  - The outline follows at once, the house a moment later: YARD1's tool works this way already (`own_plot_tool.gd`, `own_plots.json` `step_m`, `each_ms`). What is shown must be the house that gets built (pick: the same planner for both).
  - *Done when* ten odd shapes, flat and sloping, each get exactly the house that was shown, and pulling a corner causes no stop he can feel in a late town.
- [x] v1.601 **HEATHEN1 · go, after START1 (its settings screen) · "HEATHENS!": a game without Faith.** "Add option to game HEATHENS! It removes the need for Faith".
  - A row in the settings of a new game, named **HEATHENS!**. Off unless chosen (pick).
  - On: no family at any level asks for a shrine, chapel or church; Faith leaves the top bar, cards, goals and hints, and neither adds to nor takes from approval.
  - **Do not miss:** town levels 2, 3 and 4 ask for a shrine, a chapel and a church as their landmark (`towns.json` `town_levels`). With it on, these three landmarks fall away and the other demands stay (pick).
  - Shrines and churches can still be built, for looks. Nothing takes Faith's place for now; Paganism is only an idea of his.
  - *Done when* a town without any of them reaches the Borgo level with it on, and a game with it off plays as before.
- [x] v1.605 **SHADOW1 · go, for the new chat (Adam, 30 Dec, in the run's chat) · One main shadow for a boat, not two.** On a picture of the harbour: "What's happening with the shadows here? The boats seem to have two shadows." To the answer below: "Please add it to the next run for a new repo job."
  - **Why there are two:** the near one is the engine's own shadow on the face of the water; the far, soft oval is drawn on the sea floor by `shaders/water.gdshader` ("shadows of boats", `shadow_amount`, `shadow_soft`, `beds_boat`), where the slanting sun puts it. Both are about equally dark, so they read as a mistake.
  - **What to do (Claude's suggestion, which he said yes to):** where the water is clear and shallow, the shadow on the face of the water, masts included, becomes much fainter, and the one on the floor stays: the boat seems to float over its shadow. In deep, dark water the shadow on the face stays as it is. Piers, rocks and houses: look what the same change does to them, and leave them as they are if it looks worse.
  - Version 1, then he judges. No reference picture is needed to begin; if he sends one, it is look-only. Compare before and after in the morning, at noon and in the evening. Time it on his PC: it should cost nothing to speak of.
- [ ] **KILN1 · go, very low priority: after everything else · Softer smoke at the lime kiln.** To the handover's question he said "Yes, as very low priority job". Softer edges, some shade, a little see-through (`smoke.json`, `kiln_smoke.gd`). If CHIM1 makes better smoke first, use that. One version.
- [-] **LOAD1 · remembered, NOT a go yet: do not build before Adam says so · A loading screen and a menu screen with old paintings.** Adam, 31 Dec, 1:10 pm: "add it to job list so we remember it". His idea of 29 Dec: whole paintings of Italy, or parts of them, on the loading and menu screens (not framed on the sides of buildings).
  - **There already:** 24 old paintings in the private repo `Rio-reference`, folder `paintings/`; its README names each artist, licence and link. They are small copies, too small for a sharp full screen.
  - **Claude's two picks:** loading: Hermann Corrodi, a village on the Ligurian coast (3500 pixels wide on Wikimedia Commons, open sky for a title). Menu: Paul Fischer, Rapallo, 1912.
  - **Waits for:** his go, and the full-size files, which he downloads himself because Wikimedia refused them to Claude. Check each picture's licence on its own page before it goes into this public repo.
  - **With it:** the credits and thanks page he wants, with Reddit user Time_Cat_5212, who shared the paintings, and a place kept for the developer of Alpenwelt.
- [-] **OPEN1 · remembered, low priority, later: NOT a go yet · With F5 the game waits for the player to choose.** Adam, 31 Dec, 3:44 pm: "Seems game chooses what to open (when opening with F5). Should instead wait for me to choose what I want".

## From the six players (Adam, 30 Dec 2026, 3:17 pm): all a go, for the NEW chat, not for the one that is finishing up
On 30 December six agents played, each sure that Borgo is one kind of game: a city builder, logistics, supply chains, trading, only there to look pretty, only there for the sea. Claude told him what it would do about each complaint. He: "Agree with everything else you've said", "Add approved items to list".
**His own words are in quotes; the rest is Claude's proposal that he agreed to, and "pick" marks what was chosen for him.** What they wrote, their pictures (called "logistics 017" and so on) and what was checked: private repo `Rio-reference`, `briefs/players-2026-12-30/README.md`. New cards and rows: pictures first, hardly a word. **Prices, and what money is for, stay parked: he balances them later.**
**The four jobs from Claude Duet are joined (Adam, 30 Dec 2026):** PHOTO1 v1.590, COMING1 v1.592, RINGS1 v1.593, NEIGH1 v1.594. NEIGH1 is the look only, on by default with a switch in Menu, Graphics; its trade and growth are still to do.

- [x] v1.601 **FIT1 · go, small, the first of these · Panels fit and scroll, and the best screens have a door.** Four of six met it.
  - The wheel over an open panel scrolls that panel and never zooms the world (Menu, trading post, production list). Seen in v1.565 and still in v1.574.
  - Nothing runs off the screen or lies under the tool bar at 1600 x 900 and in his window (1920 x 1061): the list of keys in the Menu, the list "Cannot go on", and a single long warning. Let a script open every panel and look for text outside the window or under another panel.
  - The tool bar keeps its place when a line of help comes: the buttons moved up by about 45 dots, and the next clicks missed.
  - **The town's name opens the town's own panel** (levels, needs, perks, "Upgrade every ready house"). Today only the tiny well does, and the name goes to the next town: that moves to the small arrow beside it; Tab stays (pick).
  - **The boats' number in the top bar opens the dock window.** Today it only moves the camera. More than one dock: the nearest to the view (pick). No dock yet: as today.
  - *Done when* the script finds nothing outside, and both screens open with one click from the top bar.
- [x] v1.601 **GOAL2 · go, small · After the last goal comes the next town level.** Today the box says "every goal reached. The village is yours to grow", while the town's own panel wants three more things for the next level.
  - The box names the next level and shows what it still wants, as pictures with have / need, from the same numbers as the town's panel. A click opens that panel. What holds the families up (GOAL1) stays under it.
  - At the top level (Città) it says so once, and then only what holds the families up.
- [x] v1.601 **IDLE1 · go · Why a carrier stands still, and what a route has brought.** "Mules say why they stand still, but not on main page as text popup. It might be in logistics view or similar".
  - **In Logistics (pick):** a row for each porter, mule, cart and boat: its picture, its load, from where to where; or why it stands: waits for a full load, kept for one building, nothing to fetch, no way there, night, no room. While this view is open, a small picture over each one that stands, in the town too. **Never text over the town, and nothing outside this view.**
  - The words are there (`real_carry.json` `words`), and the rule behind most of it: who fills a store waits up to 72 hours for a full load (`store_house.json` `loads`). The player saw 54 crates wait beside 3 free mules and never met that reason.
  - "Carriers busy" only when really none that may take it is free: it was said with 3 of 7 mules free. Two of those may have been kept for the dock: then say that.
  - In the same view: how many crates waited, over the last eight weeks, as a small graph.
  - **Each route in the dock window:** trips made and crates delivered in the last four weeks. "New route" shows how much of a good lies here and what the other town is short of.
  - "Supplied by" and "Deliver to": the pictures keep their places while one chooses. They changed places at each click, and two links went to the wrong house.
  - Who carries what does not change.
- [x] v1.601 **NUM1 · go · Production says one thing.**
  - **"Wanted" is one number everywhere.** For the same good in the same week the list said 51 and the chain 11.
  - **Red means one thing: families go without.** Clothing stood red with 40 made and 23 wanted. When enough is made and it does not arrive (no seller, no carrier), that gets a mark of its own.
  - A day that is not over does not count as "nothing made": every food showed 0 from morning to evening.
  - "There are enough makers" never stands beside "Short by 11" (`cards.json`): name what really holds it up. "Nobody makes it here" never, when makers stand idle: show them idle, with the reason.
  - **"Change work"** shows for each trade what one family makes and uses, how many work at it here and how many the town could use; and why a grey one is grey.
  - After a change a small sign says when it will show. Measured: made stayed at 40 for two weeks, then came to 50, then to 60 as the new houses filled. The player gave up a week too early.
  - **A wrong reason to mend:** where a crop does not grow in the soil at all (`sown_area` 0), the card says "A lane stands on most of it" and the warning "Make its wall longer". In his Porto Vecchio a lane stands on 42 of 501 m2 there. Say that this crop does not grow there, and which one would (`Terraces.lack`, `terrace_tool.gd` `card_over`). In a new town it hardly happens, since planting there is refused: words only, no more work than that.
  - Nothing that is made, eaten or carried changes.
- [x] v1.594 **NEIGH1 · go · THE LOOK ONLY; trade and growth are still to do · A neighbour town across the water.** "add 1 on screen town with a mix of level 2 and 3 houses, smallish, but visible from start so player can see them without the fog of war - I also want this to serve as example to player of what an upgraded city can look like and how beautiful it can be. They have needs, and player can trade goods with them for money or other goods. Their city can grow if we meet their needs. This isn't explained, only shown if we watch. Can grow to max level 4 and max 13 houses. I don't want this unplayable city to impact my graphics card or processor performance on late game. If easier, can make their city static and it never grows, or anything that is a bit of a cheat here."
  - **Made in Claude Duet, joined on 30 Dec 2026.** The look only: standing still, no trade or growth yet. Its files come to be joined later.
  - **First version: standing still, beautiful, and one can trade with it. Second version: it grows** (pick). So he has it soon, and growth can fall away if it costs too much.
  - **Where (pick):** on a small rock of its own in the sea before Porto Vecchio, near enough to stand in the opening view or one small turn from it. It is no island in the rules: nobody can build, settle or explore there, it does not count among those to be found, and it takes no spring, stone or ground from the player. The sea round it is open from the first day (`unknown_sea.json` `sight`), and boats find their way round it. Other lands to start on (Vernazza) get theirs later.
  - **The cheat:** a picture of a town, not a town. No families, no houses in the rules, nothing of it in the sums of a day. One small table holds what it has, what it wants and how far it has grown. Each stage is one finished model, put together once by a tool with the game's own house builder and welded into as few pieces as it can be, with a plain one for far off and its lit windows at night. Its people (six at most), smoke and moored boats only while the camera is near (pick: 80 m).
  - **It has to be the prettiest town in the game:** read `docs/art-guide/README.md`. A small harbour, a piazza with a fountain, a church, pots, washing, string lights at night.
  - **Trade:** it stands on the dock's map, and "New route" can choose it, with every boat, a gozzo too. Its card is pictures: three goods it wants this season, how many crates of each, and two or three it gives. For coin at first, at the trading ship's prices (`trade_post.json`), until he balances. Goods for goods with FAIR1's scales, as soon as those are out. It takes no more than a set number of crates a season (pick: 40).
  - **Growth, the second version (picks):** 8 houses at the start, at level 2 and 3; at most 13, at most level 4. When in one season at least two of its three wants were met, scaffolding stands there for two sunrises and then the next stage. It never shrinks. **Nothing says so:** no message, goal, hint or help text.
  - **Time it on his PC at High before it goes out,** `late` with it and without it in turns: at most 1 ms a picture while it is in view (pick), nothing that can be measured while it is not, and no difference at the end of a day. Over that: fewer details; if that is not enough, tell him the number and let him choose.
- [ ] **CITY1 · go, after SHIP1, FAIR1 and NEIGH1's first version · Big cities beyond the map.** "Other large cities to trade with are off map and only reachable with highest level ship. It's a 4 day return trip, so that would mean they'd return in a different season yeah?"
  - **Yes: exactly one season later.** A season has four sunrises (`real_carry.json` `seasons`). A leudo that leaves in the second week of summer is home in the second week of autumn.
  - Genova, Livorno and Napoli (pick), drawn at the edge of the old sea chart. Only the leudo goes there. She sails off the map and comes back; while she is away nothing is drawn or worked out for her but the day of her return.
  - "New route" shows the city, what goes, what comes back (a good or coin), and two small pictures: the season she arrives in and the season she is home in. **What the city wants when she arrives counts,** two sunrises after she left (pick). So one can plan ahead.
  - Each city wants other goods in each season, always the same ones, so that a player can learn them (pick). Prices are stand-ins in one data file, until he balances.
  - LH1, ROUGH1 and HARD1 count for her as for every other boat.
  - *Done when* a leudo sent in each of the four seasons is home in the next one with the right load, also after saving and loading in between.
- [ ] **SEA6 · go, but only after Adam has judged MIRROR1 · Sparkles, dusk and foam.** "Ocean sounds incredible, but agree my graphics card might be the limiter".
  - **Sparkles:** facing a low sun, a few fat white bars with a halo lie on the swell (ocean 035). Real: a broken road of very many tiny flashes towards the sun, without a halo.
  - **Dusk:** the harbour stays bright blue when the houses are dark (ocean 037, pretty 060). It should take the colour of the sky and darken with it. Look first at what MIRROR1 has already changed.
  - **Foam:** the same "eye" and "leaf" of foam lie at the same boulder after each wave, in another season and in another game (ocean 012, 013, 015). Try the cheap way first: each wave shifts and turns the drawing. "Foam that is remembered" (flagged below) stays flagged.
  - Three switches, each timed on his PC at High: at most 1 ms each (pick). What costs more is not put in; tell him the number.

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

## The order
- **The six players' jobs (Adam, 30 Dec, 3:17 pm):** for the new chat. He gave no place in the order, so these are picks. **FIT1 at once, beside whatever comes first:** it is small and helps everybody. RINGS1, GOAL2 and PHOTO1 are small too: beside others, wherever they do not change the same files. Then NEIGH1's first version, IDLE1 and NUM1, with the jobs of function. CITY1 after SHIP1, FAIR1 and NEIGH1. SEA6 when he has judged MIRROR1. COMING1 waits for his yes to a picture. If the usage runs out, the last ones fall away.
- **PLOT1, HEATHEN1, KILN1 (Adam, 30 Dec, 3:00 pm):** for the new chat. PLOT1 with the jobs of function, HEATHEN1 as soon as START1 is out, KILN1 last of all.
- **SHADOW1 (Adam, 30 Dec, afternoon):** for the new chat, with the jobs of looks.
- **His other eight ideas (Adam, 30 Dec, about 1 pm: "All eight, and nothing waits"):** after the seven of 11:20 am and before every looks job that has not started (pick). "Nothing waits" means: do not wait for his verdict on YARD1. What one needs from another stays: **ROUGH1** after LH1; **HARD1** after ROUGH1 and START1; **VEG1, GOAT1 and SHAPE1** as soon as YARD1 is out; **EXPLORE1** after LH1, SAIL1 and SHIP1; **STATUE1** after DECO1's round 2 and MASON1; **GLASS1** after SHIP1. Of those that can start, in this order: ROUGH1, HARD1, VEG1, GOAT1, EXPLORE1, STATUE1, SHAPE1, GLASS1. Beside others wherever the rule "Do not leave a job waiting" allows it. If the usage runs out, the last ones fall away; put nothing half done on `godot-v1`.
- **WASH1 (Adam, 30 Dec, 12:32 pm)** is a looks job: after BRUSH1, MIRROR1 and the seven from the next run sheet, or beside them where the rule "Do not leave a job waiting" allows it. It never holds up a job of function.
- **PLANT1 and HOUSE1 (Adam, 30 Dec, 12:46 pm)** stand in the same place in the order as WASH1: PLANT1 first (small), then WASH1, then HOUSE1. HOUSE1 waits for BRUSH1 and COLOUR1 if they hold the same shader files.
- **CHIM1 (Adam, 30 Dec, 1:10 pm)** is a looks job in the same place in the order: after WASH1, before HOUSE1 (pick). It touches `house.gd` and `kit_house.gd`: not at the same time as another job that holds them.
- **BRUSH1 and MIRROR1 (Adam, 30 Dec, 11:24 am: "I really, really want to move forward with those as priorities"): start both now, beside what is in hand.** They come before every open job that is not in hand, the seven of 11:20 am included: they are looks, but he asked for these two by name, and they only change the painted walls' and the sea's shader. BRUSH1 is the quicker one. If LIGHT2 or FOG1 hold the same shader file, join when they are out, but do the work now. **SMOOTH1** when BOAT1 is back; its round on his PC goes in with the next tests. **COLOUR1 with PAINT1** as soon as BRUSH1 is out, by one helper, beside others: he has approved the page.
- **The seven from the next run sheet (Adam, 30 Dec, about 11:20 am: "Next, before looks jobs"):** what is in hand goes on. Then, before every looks job that has not started: **START1, SHIP1 (when LH1 is out), GROW1, FAIR1, HARB1, MASON1.** HELP1 and what he asked for by name with a time keep their place. WINTER1 is small: beside the others, when LIGHT2 is back. Side by side where they do not change the same files. If the usage runs out, the last ones fall away; put nothing half done on `godot-v1`.
- **The four jobs from published studies (Adam, 30 Dec, in the morning):** **HELP1 as soon as GOAL1 is out,** before looks that still wait: he finds it the most interesting of them. PICK1 and TUNA1 beside it wherever the rule "Do not leave a job waiting" allows. SQUARE1 when FEAST2's last round is out, or beside it if they do not change the same files. GOAL1 is out (v1.573), so HELP1 can start now. DECO1's asset sheet and all that is in hand keep their place. If the usage runs out, the last ones fall away.
- **TOP20 (Adam, 30 Dec, about 10:57 am):** the count may run in the cloud beside the others; its test on his PC goes in with the next tests there. It does not go before DECO1, TRADE1 or LH1.
- **His notes of 28 and 29 December (30 Dec, about 9:20 am):** YARD1 is joined as soon as it says "ready to join": he wants to try it. TRADE1 and LH1 come next (function before looks), then AHOY1, SAIL1, CHART3 and GULL1. All of them after this morning's five jobs and DECO1's first round, or beside them where the rule "Do not leave a job waiting" allows it. If the usage runs out, the last ones fall away.
- **DECO1 (Adam, 30 Dec, 8:53 am)** starts beside the five jobs of this morning as soon as there is room. **Round 1 and its asset sheet come before later rounds of FEAST2 and LIGHT3,** because he needs the sheet to work with Gemini and the usage ends on the 31st.
- **LIGHT1 comes first of all open jobs that are not in hand** (Adam, 30 Dec, 12:30 am: "a priority job"). It is small: numbers in one file, then looking. **LIGHT2** after it: EXE1 and GUIDE1 keep their place before it, because he needs them by the 31st; beside WHY2 and the others where there is room; before PAIR1, BAKE1, FEAST1 and WINDOW1 where there is not.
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
- **From 30 Dec, 3:00 pm, all in `claude/next-run-sheet.md` now:** towns that specialise (SPEC: design approved, low priority, next run), areas to grow and cut trees (WOODS, to talk over), the store house's yard (YARD, to talk over). MIRROR1 goes on as written.
- **Published studies, what is left to talk over** (`docs/research/README.md`; BRUSH1, MIRROR1, SMOOTH1 and COLOUR1 came out of it and are jobs): one number for the wind that sets waves, white caps and foam together; shadows from simple shapes close by too; hills that slow people as much as in the study.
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
Parked by Adam on 25 Dec: V6 (shade with sky colour), V7 (one wind for washing, awnings, trees and vines), V9 (painted decoration). V8 is no longer parked: its gulls are out (GULL1), its chimney smoke is in CHIM1.
