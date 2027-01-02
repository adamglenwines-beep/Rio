# Progress

So a new session can pick up with "Read PROGRESS.md and continue". Read `CLAUDE.md` and
`DESIGN.md` first. Decisions made without the user (they asked not to be asked) are
recorded here with the reason.

**Latest version: see the last entry at the bottom of this file (an overnight series of builds
started at v1.23 on 10 Dec 2026). The newest entries are at the bottom (v1.18 onwards), and Claude's handoff notes and work order are in the `claude/` folder.**

**The notes of all earlier runs (8 to 31 Dec 2026) are in `docs/progress-archive/`, with an index in its `README.md`.**

## STAIRSHOW1: stairs that fit are seen while pointing (31 Dec 2026, v1.608)
- At a terrace's wall `stair_plan.gd` `offer()` looks for stairs along the wall while he points, 3 ms in a picture (`data/stairs.json` `along_wall.slice`), and keeps the answer for 0.6 m of wall (`same`). One click builds what is green. The side offered last is kept as long as it has room.
- There were no keys that turn stairs: R and T do now (as the game finds them, left, right). His own choice stays; without room it is red and the words name the way that fits; a click there opens that one as a plan and builds nothing.
- Checks: `tests/qa/terraces1.gd --do=show,straight,along,count` and `stairs_terrace.gd --do=plans` right. `stairs_terrace.gd --do=shapes` (2 not right) and `quays.gd` (22, run with extra flags) fail the same with the old code. `terraces1.gd --do=paths` ran out of its 4 minutes, all right until then; old code is as slow. Not run: `ramp`, `works`, `save`. No more than two game windows at once on Adam's PC: with four, the memory ran out.

## SHIP1: bigger ships for bigger towns (31 Dec 2026, v1.609, unattended)

Which ship calls goes by families and berth depth (`TradePost.ship_for`), looked at once a day. Decided without Adam: flour comes with the gozzo; all ships hold 40;
an order for a good the ship does not bring stays written down and is filled once the right ship calls. Not seen on his PC yet.

## Demo run, session 1a: FISH, EFFORT1, NUMBERS1, LOGI (from 2 Jan 2027)

Brief: Adam's sheet, `claude/jobs/DEMO-RUN-PLAN.md` and the `claude/jobs/DEMO-*.md` files. Session 1 is split in two at Adam's word: 1a is these four jobs, 1b (TIME1, ROTATE, TERR2, ENTRY, TEST1, TEMP1) waits until he has played 1a.
- **Rollback point: `c823dca`** (v1.609) on `godot-v1` and `main`. To go back: put the files of `c823dca` back as a new version.
- Checked before starting: no push to the repo since 31 Dec 10:07 UTC, so no other session is changing the game.
- **DEMO-FISH, v1.610:** the net was never thrown in a town of drawn plots: each boat came home 9 s early for every number in its house's name ("zone:12:1"), too soon for a throw. Mended in `fishing_day.gd`; EFFORT1.save 0 throws a day before, 3 now.
- **DEMO-EFFORT1, v1.611:** carriers walk the level at the rules' pace and slow down only where the way climbs; same arrival times (`live_view.gd` `paced`). EFFORT1.save: the fish family on the piazza 0.46 -> 1.40 m/s. Downhill in the rules: a question for Adam.
- **DEMO-LOGI, v1.612:** lemons go from the terrace straight to the stall or store house, no stop at home (built by a helper on claude/demo-logi, 6ed7c41). Cheese, salt, the way back: questions for Adam.
- **DEMO-NUMBERS1, v1.613:** door buyers no longer take the stall's fish, a fisher's own meal lands, "who made" counts the own share, firewood is no longer food on the cards, the map shows fish left at a door (helper on claude/demo-numbers1, b90387a). End of session 1a.

## Demo run, session 1b: TIME1, ROTATE, TERR2, ENTRY, TEST1, EFFORT2, LIGHT2 (from 2 Jan 2027)

Started at Adam's word ("Start 1b please", 2 Jan). TEMP1 is out of it, his word: "my pc won't be on for another week and I'll test everything then". He tests all of 1a and 1b in a week: the list is `claude/jobs/demo/TEST-NEXT-WEEK.md`.
- **Rollback point: `5527515`** (v1.613 and 1a's notes) on `godot-v1` and `main`.
- Publishing: to `godot-v1`, then `main` fast-forwarded to the same commit (Adam made `main` the repo's default branch on 2 Jan; GitHub's tests still run on pushes to `godot-v1`).
- **v1.614:** DEMO-TIME1 (1x after a pause), DEMO-TERR2 (Delete in the Terraces tool), DEMO-ENTRY (green door side), DEMO-TEST1 (sea floor at Cala always on, its buttons gone).
- **v1.615:** DEMO-ROTATE (R is the camera's; Shift + wheel turns what is in hand, a building to any angle in 15 degree steps). Helper on claude/demo-rotate, aed4a60. Five questions for Adam in the job file.
- **v1.616:** DEMO-EFFORT2 (going downhill costs nothing in the rules; the way back has its own time). Helper on claude/demo-effort2, 9341c42. EFFORT1.save: way back down 128.2 s -> 42.5 s. One question for Adam (reach of needs).
- **v1.617:** DEMO-LIGHT2 (Menu, Graphics, Light: the light sliders, Filmic or ACES, far haze from the sky; 39 Look switches listed for Adam to pick). End of session 1b.

## Demo run, session 2 (Screens): ICONS1, TOOM1, INFO, LOAD1, MUSIC1, MUSIC2, SOUNDS1 (from 2 Jan 2027)

Started at Adam's word ("Yes ok to start", 2 Jan, 10:59 PM Sydney), though he has not played session 1 yet: he can't play for a week. His word on MUSIC2: "Add the music straight away instead".
- **Rollback point: `8c2f789`** (v1.617) on `godot-v1` and `main`.
- Helpers, side by side: DEMO-INFO (claude/demo-info), DEMO-MUSIC1 and MUSIC2 (claude/demo-music), DEMO-LOAD1 and SOUNDS1 (claude/demo-loadgulls). ICONS1 and TOOM1 by the lead (they change the same buttons).
- **v1.618:** DEMO-ICONS1 (the bottom row in Adam's order; Cart road inside Roads, Fill a gap inside Build).
- **v1.619:** DEMO-TOOM1 (greyed-out buttons and Build tabs until the first well or cistern stands, with his hover words). Two questions for Adam.
- **v1.620:** DEMO-INFO (house card facts; claude/demo-info 0742d23), DEMO-LOAD1 and DEMO-SOUNDS1 (loading tips, shore gulls; claude/demo-loadgulls 09b0762), DEMO-MUSIC1 (song name, Skip, Remove, the list; claude/demo-music 328b130). DEMO-MUSIC2 stuck: the network settings refuse archive.org, Wikimedia Commons and Musopen. End of session 2.

## Demo run, session 2b (Rules and music): STORE, VEG, TERR3, TRADE2, MUSIC2, TERRPICK (from 3 Jan 2027)

Started at Adam's word (attached to the brief: STORE and TRADE2 "approved for build", VEG and TERR3 "you decide", TERRPICK "Go on", music sites allowed), 3 Jan 2027, about midnight Sydney. He can't play for a week.
- **Rollback point: `316621b`** (v1.620) on `godot-v1` and `main`.
- Five helpers side by side, each on a branch of its own: claude/demo-store, demo-veg, demo-terr3 (TERR3 then TERRPICK), demo-trade2, demo-music2. Joined together first as a trial: no conflicts, all 257 tests passed, fresh_start PASS. Then published one version a job.
- **v1.621:** DEMO-MUSIC2 (nine pieces from archive.org, 50 MB, three long; claude/demo-music2 6bd84ae).
- **v1.622:** DEMO-VEG (a plot helps 1 to 3 houses within 25 m with one kind of food; claude/demo-veg 51dcf5c). Three questions for Adam.
- **v1.623:** DEMO-TRADE2 (Send once on the dock card's Routes page; claude/demo-trade2 7664e86). Three questions for Adam.
- **v1.624:** DEMO-STORE (Store yard for Small and Medium, the store house on a plot for Large, outside goods only in yards; claude/demo-store 9ebd1ab). Six questions for Adam.
- **v1.625:** DEMO-TERR3 (flat fields, looser terrace walls, crops about 15 to 20% less; claude/demo-terr3 d170f3a). Four questions for Adam.
- **v1.626:** DEMO-TERRPICK (picking at the vines and olives, villager PickUp_Table as a stand-in; claude/demo-terr3 6965f77). Free UAL2 not downloadable: its file is on itch.io. End of session 2b.

## The week run: EFFORT3 (3 Jan 2027)

Adam's go for the week run: "Yes, start and keep going until I say stop"; his text for this job is in `claude/jobs/DEMO-EFFORT3.md`.
- **Rollback point: `2009fea`** (v1.626) on `godot-v1` and `main`.
- **v1.627:** DEMO-EFFORT3 (steps slow water carriers, stall sellers, pickers and shoppers as they slow carriers). Three questions for Adam in the job file, and the report on reach he asked for.

## The week run: ARCH2, the files (3 Jan 2027)

Adam: "Go ahead if safe". Moving only; details in `claude/jobs/ARCH2.md`.
- **Rollback point: `0db24110`** (v1.627) on `godot-v1` and `main`.
- **v1.628:** the screen's code in four files. **v1.629:** breakwalls and boat ramps in a file of their own. Then the four long notes in parts.

## The week run: session B, hints and exploring by ship (3 Jan 2027)

Adam's go: "Missing hints: Approve", "Explore by ship: Approve", "Start the week run: Yes, start and keep going until I say stop".
- **Rollback point: `3f76bdde`** (v1.629) on `godot-v1` and `main`.
- **v1.630:** HELP1 version 2, the four hints that never came up.
- **v1.631:** EXPLORE1 round 1, an island opens bit by bit as a boat sails round it.
- **v1.632:** EXPLORE1 round 2, he steers a boat himself with points on the water.
- **v1.633:** EXPLORE1 round 3, eight small finds. EXPLORE1 is done; its last round stays free for what he says after playing.
