# Handoff to the new chat (30 Dec 2026)

Adam closed the chat early, because the usage was nearly gone. Adam: "please complete any jobs you've started. I'll move the remainder to a new chat."

## Read, in this order
1. `CLAUDE.md`. 2. This page. 3. `claude/plots-checks-and-cliffs-plan.md`: the list of jobs (take the block FINISH UP out once this chat has closed). 4. `claude/handover-2026-12-29-for-adam.md`: everything decided for him, and the questions still open.

## What is out since the last handoff's end
v1.577 gulls · v1.578 the map of light (off at first) · v1.579 fog of war over the unknown sea · v1.580 plots of four corners for chapel, store and cottage · v1.581 the game tells how smooth it runs · v1.582 a small store of stone and wood at the start · v1.583 the decorations as on his sheet · v1.584 three roadside shrines · v1.585 the tuna run.

## The last three that went out
**v1.586** harbour works (HARB1), **v1.587** the lighthouse (LH1), **v1.588** the feast, rounds 3 and 4 (FEAST2). v1.587 and v1.588 passed every part of the whole check. The stories run of v1.586 by itself hung on GitHub's machine and never ended; the same harbour works passed all 14 stories inside v1.587 and v1.588. v1.588 is the newest.
The scripted game's words, in order: v1.584 `3b7d28ba...` / `ed2148b1...`; v1.586 `f01aa924...`; v1.587 and v1.588 `74ff3072...`; with GROW1 `0cdbcfeb...`. Where the houses stand is the same in all.

## Added the same evening (30 Dec): v1.589 to v1.595 are out
v1.589 GROW1 · v1.590 PHOTO1 · v1.591 store houses and "Fill a gap" up to the sea · v1.592 COMING1 · v1.593 RINGS1 · v1.594 NEIGH1 (the look; on by default, switch in Menu, Graphics). v1.594 passed the whole check: 236 rule tests, 14 stories, 36 changes with 0 faults, a clean new game, the scripted game (words `6451d5a7...`, houses `ed2148b1...`). v1.591 to v1.593 were checked only inside v1.594.
- **v1.595 MIRROR1** passed the whole check: 237 rule tests, 14 stories, 36 changes with 0 faults, a clean new game, the late save, the scripted game (the same words as v1.594), and pictures with the neighbour town. Not timed on his PC with 14 steps, nor with the neighbour town. Its second round (the calmer, the clearer) is open.
- **v1.596 SMOOTH1** (step 2, first part; the plan's box stays open) passed the whole check: 237 rule tests, 14 stories, 36 changes with 0 faults, a clean new game, the late save, the scripted game (the same words as v1.594). In the cloud the longest picture after each of six buildings: 53 to 156 ms. Not timed on his PC.
- **v1.597 LIGHT2** (the first switch-on) passed the whole check: 237 rule tests, 14 stories, 36 changes with 0 faults, a clean new game, the late save, the scripted game (the same words as v1.594), and its own check of the map of light (a load, a new game, another town, night, off). Not timed on his PC. The -threads variant was left alone.
- **v1.598 CT2** passed the whole check: 237 rule tests, 14 stories, 36 changes with 0 faults, a clean new game, the late save, the scripted game on Capraia (the same words as v1.594), on Manarola (29 houses) and on Riomaggiore (15 houses), and the Menu, saves and fog of war on both lands. The sign "No new homes" no longer takes clicks. Not timed on his PC.
- **v1.597, one more fact:** on GitHub's machine without a graphics card the map of light still had one stop of 15 s when its shaders came from the disk (4 s is that machine's longest without the map). No measure for his PC, but look there first if it still stops.
- **v1.599 START1** passed the whole check: 238 rule tests, 14 stories, 36 changes with 0 faults, a clean new game, the late save, the screen by real clicks (28 of 28), wells anywhere on Capraia and Manarola, the Menu and saves on both new lands, and the scripted game on all three cards. Normal: the same words as v1.594. **Calm: PASS, over 300 coin on 6 days, most 738. Hard: PASS, on 5 days, most 426** (12 allowed; 13 and 38 days before the newer jobs). As Adam decided, that rule now counts for Normal only (`pile_cards` in `fresh_start.json`). The clean start check failed once on a list that fills itself twice a second (`GameUI._parts_left`, since v1.550): excused there, with the reason, and passed again.
- **v1.600 VEG1** passed the whole check: 239 rule tests, 14 stories, 36 changes with 0 faults, a clean new game, the late save, the scripted game (the same words as v1.594: that town has no gardens), and six days with and without gardens in the scripted town: 10% of the food in the big town; in the small one of 20 families 32%, and 47% once it has a lemon stall, more than the third DESIGN.md asks for: Adam decides. No records wrong. The pot in the icon was already terracotta on the branch. Mended in the join: what a town with gardens does at sunrise is worked out for the right day during the night (before, that work would have been thrown away).
- **v1.601, nine jobs at once (GOAL2, HEATHEN1, WINTER1, FIT1, SAIL1, IDLE1, PLOT1, NUM1, GOAT1; notes: `claude/api-jobs-notes.md`)** passed the whole check on GitHub's machines: 245 rule tests, 14 stories, 36 changes with 0 faults, a clean new game three times, the late save, the screen for a new game by real clicks, wells anywhere, and the scripted game (the same words as v1.594: nine jobs changed nothing in its days). **Failed at first and mended in the join:** `olive_press_test`, `hoist_test`, `marks_needed_test`, all three from GOAT1; and the clean new game, where PLOT1 and SAIL1 left something of the old town behind (see `godot/README.md`, v1.601). Not run on the joined copy: the jobs' own scripts in `tests/qa/`, the other lands, and HEATHENS! as a whole scripted game (on his PC that ended with FAIL on camp stone over its limit for 6 days; cause not looked for). Nothing timed. The cheesemaker's new wall colour was not looked at in the game.
- **Next: nothing begun.** Of the jobs once left alone on his word only SHADOW1 is still open. Still parked: BRUSH1, HELP1. Pesto (a part of VEG1) can be built now that there is cheese; nobody has asked for it yet.
- **Checks in parts:** the rule tests go in three parts and the late save in two, each on a machine of its own (about 10 minutes instead of 17). The results also stand on each run's public page, so the 60 questions an hour are not needed.
- **Not known:** the neighbour town, the camera's large picture and the row beside the clock are not timed on his PC. The neighbour town is heavy from close by.
- Checks on GitHub from his PC (no `gh` there): a branch `pictures/NAME` with `.pictures/request.sh` and `run.sh`; results are said as notices and read without signing in, 60 questions an hour. Ask once for all runs, not once for each.
- The branches `pictures/*` of this evening are only checks. Adam said "Do not delete anything", so they still stand.

## Parked jobs: one side branch each, all pushed
Nothing half done is on `godot-v1` or `main`. For each job the helper's notes, the README text and the publishing texts lie in `claude/parked-2026-12-30/` (`NAME-NOTES.md`, `readme-NAME.md`, `NAME-pub.env`, `NAME-hand.1/2/3`). The version numbers in them are guesses: put in the real ones. The first four are joined on top of one another, so take them in this order.

| Job | Branch | What works | What is left | What did not work, or falls short |
|---|---|---|---|---|
| GROW1, trees that take years: **OUT as v1.589** | `claude/parked-grow1` | everything; joined with tuna, harbour works, lighthouse and feast, the whole check is green (232 of 232, 14 of 14, 0 faults) | publish it: nothing else | in the scripted game about 10% of families are short of food around days 60 to 72; one rule of that game was loosened (`grow1-hand.2`) |
| MIRROR1, the harbour mirrors: **OUT as v1.595** | `claude/parked-mirror1` (on GROW1) | everything; joined check green except the rule tests, which were still running | rule tests on the joined copy, then publish | on the PC 0 ms from the usual height, 2.3 to 3.0 low over the harbour (088, 089; the aim was 2). Now 14 steps instead of 20: request 096 was to time it. By day softer than the picture Adam fell for |
| SMOOTH1, step 2, first part: **OUT as v1.596** | `claude/parked-smooth1` (on MIRROR1) | the stop after a building is mostly gone at 1x; whole check green on v1.583 | whole check on the joined copy (was running), then publish; requests 097, 098 time it | at 10x in a large town it helps about half the time. Eleven causes left, in order: end of `docs/reports/smooth.md` |
| CT2, Riomaggiore and Manarola: **OUT as v1.598** | `claude/parked-twotowns` | both lands, fog of war on them; helper's whole check passed on v1.581 with STORE1 | was in a last check after merging v1.583: run it once more, then publish. PC test `lands_test.gd` (days -30) is written | Riomaggiore's first valley is full with 15 houses; the "No new homes" sign swallowed clicks: see whether that is mended |
| START1, the screen for a new game: **OUT as v1.599** | `claude/parked-settings1` (on MIRROR1 and CT2) | the screen, four lands, Calm, Normal, Hard, wells anywhere; checks green on v1.583 and v1.584 | after CT2: whole check on the joined copy, publish | the scripted game passes on Normal only. Calm and Hard are played to the end, but coin lies about too long: 13 and 38 days, 12 allowed. Adam or the new chat decides whether that limit counts only for Normal |
| LIGHT2, the first switch-on: **OUT as v1.597** | `claude/parked-light2` | shaders are made ahead, so the stops of up to 2.9 s should go; the "land" stop too | whole check on the newest version, publish, time on his PC (days -31: `pc-tests/lightfirst_test.gd`) | the first time after an update the new light takes about three minutes to come. One stop at "given out" is left, cause not found. A variant with one more line in `project.godot` is `claude/parked-light2-threads`, to be timed |
| BRUSH1, brush marks on walls | `claude/parked-brush1` | the look, version 1; whole check green on v1.575 | was in its check after merging v1.583; run it again, then time it on his PC with the mended test (days -26) | 092: the marks cost 0.1 to 0.7 ms, but that version was 0.7 to 2.4 ms slower than v1.581 even with the marks off. Adam was at the PC, so it is not proved. **Settle this before publishing.** 093 does not count |
| HELP1, hints | `claude/parked-help1` | twelve hints, saved with the game, none in older towns; own tests | the four plays with and without hints are written down in its notes: finish the comparison; merge the newest version; whole check | played by the helper in four parts, not by real newcomers. If hints bring nothing: say so and leave them off |
| VEG1, vegetables people eat: **OUT as v1.600** | `claude/parked-veg1` | gardens, card, stall, icon; words unchanged | the clay pot in the icon is grey; merge the newest, whole check | a spare crate rotted at the garden's door: gardens now skip the door. Fills 4 to 7% of the food. Pesto waits for GOAT1 |
| GOAT1, goats and cheese: **OUT as v1.601** | `claude/parked-goat1` | rules, pen, herd, shed, cheese, icons are built | the last files went in as work in progress; look at the pictures, merge the newest and VEG1, speed old against new, whole check | nothing looked at by me yet |

**Tools of this chat** (publishing, checks on GitHub's machines, helpers' brief) lie in the same folder as `*.sh` and `JOBS.md`. They hold paths of this chat's machine: read them as recipes.

## His PC
Done and in the handover: 086 to 092. Laid and not to be started without a new word from him ("no more timings on my PC", 30 Dec): 094 and 095 (decorations), 096 (mirror), 097 and 098 (smoothness). The request files still lie there.

## Not begun: for the new chat
**ARCH1 is done (30 Dec, evening), and the old version notes and run notes went into archives too:** `claude/archive/`, `docs/version-notes/`, `docs/progress-archive/`, each with an index. ARCH2, the code files, only after the parked branches are joined. When a parked branch is joined and clashes in `godot/README.md`, `PROGRESS.md` or the plan: keep the short file and take only that job's own lines from the branch.

SHIP1, FAIR1, MASON1, PICK1, SQUARE1, COLOUR1 with PAINT1, DECO1 round 2, DECO2's trees, WASH1, PLANT1, HOUSE1, ROUGH1, HARD1, SHAPE1, EXPLORE1, STATUE1, GLASS1, CHIM1, SHADOW1 (a boat's two shadows), KILN1. Out: PHOTO1 v1.590, COMING1 v1.592, RINGS1 v1.593, NEIGH1 (the look) v1.594. Waiting for his word: HI1 and FPS1 (High, offer A or B), TOP20's five suggestions (`docs/reports/top-20.md`).

## What he said in this chat that counts from now on
- The shortest suitable trip for everybody; stairs only when that makes the trip shorter. Carts do not go over steps, mules climb.
- Nothing is filled in beside the sea. No pot plants on a piazza by itself.
- **Changed the same evening (v1.591):** "remove restriction of having storehouse too close to the sea, or fill in too close to the sea. shouldn't be able to go into water though." Seaside fillings only.
- Looks: version 1, then he judges. A question is only a question.
- Helpers: the model and effort are Claude's choice, never max; both are written down.
- Usage is counted for every version; "not recorded" where it is not known, never a guess.
- For all passion projects Claude is named in the credits.
- When he says yes to a job for his PC, High is the setting to test with.

## How his PC is reached
Only by the mailbox: a request in `pc-tests/requests/` of the private repo `Rio-reference`, a result in `pc-tests/results/`. The PC chat runs them. Do not ask him to switch the cloud connection on: he said no. His PC is off after 10 pm in Sydney. His saves and pictures stay in the private repo and never go to GitHub's machines.

## What did not work, or costs time
- Publishing in the same command as a merge that has not been looked at: nearly sent out a clash. Merge, look, then publish.
- GitHub's settings and tags cannot be written from the cloud.
- A cloud time is not a time of his PC: say which it is.
- A check of the brush marks on his PC looked at the wrong places in `town270`, because every save is called "pctest" there.
- A helper's branch joined on another unpublished branch saves checks, but then the order of publishing is fixed.
