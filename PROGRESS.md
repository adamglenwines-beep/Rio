# Progress

So a new session can pick up with "Read PROGRESS.md and continue". Read `CLAUDE.md` and
`DESIGN.md` first. Decisions made without the user (they asked not to be asked) are
recorded here with the reason.

**Latest version: see the last entry at the bottom of this file (an overnight series of builds
started at v1.23 on 10 Dec 2026). The newest entries are at the bottom (v1.18 onwards), and Claude's handoff notes and work order are in the `claude/` folder.**

**The notes of all earlier runs (8 to 23 Dec 2026) are in `docs/progress-archive/`, with an index in its `README.md`.**

## Run: plots, checks and cliffs, v1.340 on (from 23 Dec 2026)
Brief: `claude/plots-checks-and-cliffs-plan.md`. One line per chunk here; details per version in `godot/README.md`.
- **Rollback point: `4469e29`** on `godot-v1` (the plan itself). The last game code before the run is `10d8d9c`, v1.339, which is also
  where `main` stood. To go back to the game as it was: put the files of `10d8d9c` back as a new version.
- 23 Dec, during the run: Adam added six points on v1.339 ("add to end of run"). They are Part G of the plan.
- **A1, v1.340:** Ctrl+Z keeps homes with families. Stories 3, 4, 5 and 10 now play in the game (`tools/run/stories.sh`) and pass.
- **A2, v1.341:** a house always takes its new trade colour (the redraw label uses whole words).
- **A3, v1.342:** New game leaves nothing of the old town: one list of what goes back (`scripts/new_game.gd`), used by loading too; a test plays a full town, starts a new game and finds it the same as a first new game. The scaffold of a house that is gone goes too.
- **A5, no version (tools only):** the picture check looks at every house too (outline, height, wall colour, wealth, stone, roof, pieces), and runs on a late save in about two minutes: `tools/run/redraw_check.sh <slot>`. With A2 taken out it finds the old wall colours (2 of 25 changes), with A2 in it passes (25 changes, 3,217 houses looked at). `--redrawcheck=20` looks at the houses at every rebuild and draws everything again at one in twenty. Found on the way: without a window Godot forgets where plants and stones stand, so in the cloud the old check compared nothing there; it now runs in a window.
- **A4, no version (tools only):** `tools/run/tests.sh` counts a test as failed when it crashes, hangs, runs out of time, prints nothing or never gives a total, and says which; four at a time, a summary at the end; `tools/run/tests_check.sh` proves it on 16 made-up tests. All three known failures are mended: 89 tests, 89 passed. The two crashes had one cause, and it was in the game too: **every game since v1.216 crashed as it closed.** Mended; `closing_test` opens and closes the whole game to keep it so. What not to do is in `claude/engine-facts.md`.
- **A6, v1.343:** the ground is cut from the edge of a shape inwards, so a lane may be drawn from either end and a loop before or after its road: the same houses (stories 1 and 2; 216 made-up layouts drawn three ways: 31 differed by five or more, now 1; 9% more houses). Undo of an approval on a bend no longer loses a house.
- **A7, v1.344:** an approved house keeps the pieces added to it and the paving between it and its neighbours, through a new lane, a new day, undo and redo, a save and a load (story 9). The late save's picture check: 0 faults.
- **A8, v1.345:** no more second house on top of a first, plus and minus work on rows that turn a corner, shapes without houses can be binned; stories 6, 7 and 8 (fail on v1.339, pass now); the 216 layouts give the same 3,450 houses
- **A9, v1.346:** points catch a lane from 2.5 m at any zoom, the round buttons keep clear of the next click, minus brings added pieces back, the message counts the part and the whole shape; story 11 (fails on v1.339, passes now)
- **B1, v1.347:** the last house of a row takes in the scrap beside it, or shares the ground with its neighbour; small gaps in straight rows close. 96 made-up layouts: scraps 107 -> 76, houses 1,539 -> 1,542, overlaps 6 -> 0. Approved houses never move (310 of 310). All 11 stories pass. Switch "Tidier rows", `--oldrows`.
- **C2, no version (tools only):** GitHub runs the 89 rule tests and the 11 stories by itself at every push to `godot-v1` (`.github/workflows/tests.yml`). GitHub took the file, and the first run is green (5 min 40 s). A push with only notes or pictures runs nothing. Nothing is built or published.
- **E1, v1.348:** a half-drawn breakwall, pier, piazzetta or building outline goes away when another tool is picked. 32 of 32 checks with real clicks (11 of 31 on v1.339); 12 rule tests.
- **E4, no version (tools only):** looked into, nothing to mend. The house at the south end of Porto Vecchio's shore lane walks 140.1 to the well and the limit is 140. With "Open ground walking" people go round the bread stall and the clothing stall instead of through them, 0.85 m more, and this house had only 0.76 to spare. The way is the shortest clear one. Moving either stall, or a cistern nearby, gives it water again. Its card rounds, so it reads "140 away. The limit is 140."
- **B2, v1.349:** At a sharp junction the corner house grows until it meets the rows on both sides, and a crossing gets one in both of its sharp corners. 69 scraps in 96 layouts (107 with the old rows), 1,543 houses (1,539). No house with a wall under 2.4 m.
- **B3, v1.350:** Where two lanes come together slowly, the row ends in one last house about as wide as the others, and the ground from there to the point is paved. 1,542 houses in 96 layouts (1,539 with the old rows), 69 scraps, no overlaps.
- **B4, v1.351:** the backs of a row stand on one straight line and the rows of two lanes run back until they meet (Adam's purple lines). 1,544 houses over 96 made-up layouts (1,539 before), 44 scraps (107), no overlaps. Mended on the way: paving round a lane's dead end was lost when its houses were approved.
- **B5, v1.352:** each scrap in the middle of a small loop goes to the house that can best take it in; as many homes as before or more (14 m across: 5, was 4; 15 m: 6, was 5), scraps 8 -> 0. All of Part B is on now.
- **F4, no version (tools only):** `docs/reports/old-switches.md` lists the 224 switches that bring an old way back: 127 can go (in groups A to K, for Adam to say yes to a group at a time), 56 are in doubt, 41 should stay. Nothing was taken out. The switches this run adds go on the list at the end of the run.
- **F1, v1.353:** everything that needs a way on foot asks one map, made from one list of facts; one list says what makes it out of date (0 of 80 ways out of date after ten kinds of change; raising a piazza used to leave 45). No house in the late save gains or loses water, market or church. Five Test tools buttons now say what is on in a game just started.
- **B6, no version (tools only):** the whole of Part B checked. The review's 280 made-up layouts, old rows -> tidier rows: 4,465 -> 4,475 houses, 336 -> 118 scraps, 769 -> 723 plots under 24 m², 19 -> 0 overlaps (the review's own numbers for its trial: scraps 606 -> 319, small plots 1,054 -> 900, overlaps 71 -> 33, houses 4,979 -> 4,918). A tick of a shape takes 777 -> 769 ms in the cloud. Approved houses never move: 312 approved, 572 planned round them, none moved. All 11 stories, all 90 rule tests, the picture check on a late save (25 changes, 3,217 houses, no fault) and the late save in real frames (no building works that were not there before; the same as v1.339) pass. `--playtimes=<slot>` now also works with `--headless`.
- **C1, v1.354:** `tools/run/fresh_start.sh` plays a whole game Adam's way: plots drawn, ticked and approved with real clicks (104 days, 14 shapes, 59 houses; the same numbers every run) and says FAIL when any of that is broken (tried with seven kinds of break). It found two faults, both mended: a pause started the wait for the next family again, and a shape carrying on a row from its last house round a bend got no houses. The old way: `--old`.
- **G2, v1.355:** G2: the pots on a piazza's paving, on its steps and round its well are gone (25 in the late save), with their rules and the button "Pots by rule". Pots at house walls, on sills, balconies and shop fronts stay. 91 of 91 rule tests, the scripted game his way the same to the last number.
- **G3, v1.356:** G3: Adam was right: a well kept the height it was placed at, so each press of Raise put it 0.5 m down in the paving, and lowering left it in the air (a shrine too); a new well on a slope stood off its paving by 0.7 to 1.4 m. Now what stands on a piazza goes with it. 0 of 135 looks wrong (before: 26); 91 rule tests, 12 stories, the scripted game the same to the last number.
- **D3+G6, v1.357:** D3 with G6: a quay's edge is drawn straight or curved, stretch by stretch (buttons or V), and up to 10 m out from the land; stone, edge blocks, bollards, paving, steps, foam, boats, piers, ramps and dockhouses follow it. 91 rule tests, 12 stories, 45 of 45 checks with real clicks, the scripted game the same to the last number.
- **G1, v1.358:** People, mules and the follow camera go up and down a piazza's flight tread by tread; before, they stood up to 1 m under it. The flight by the slipway in the late save is walked and drawn at the same height to the centimetre.
- **F2, v1.359:** the tests and picture-taking that were half of main.gd are in 14 files of their own in tests/play/; moving only, compared word for word; nothing new to see. The number behind the treads (G1) is in data
- **E2, v1.360:** people on foot now have what they carry in their hands: buckets, crates of fish, sacks, wood on the shoulder, baskets of what they have picked. The people themselves are not touched: with empty hands they are drawn exactly as before.
- **G3, v1.361:** two more faults of raised and lowered piazzas, found with real clicks: "Enlarge the piazza" left the hill's grass over the new paving until the level changed, and a piazza by the shore could be lowered until the sea came up through it. A new check looks at a piazza from its first well to saved and loaded: 63 looks, 0 wrong.
- **E3, v1.362:** before they sail, the boats' ways for the day are laid out so that they keep clear of each other: in the late save two hulls overlapped 20 times a day, now 4 times, for at most 2 seconds. No catch, load, price or trip changes. A new game also starts clean of what people last carried.
- **G4, v1.363:** the boulders of a breakwater go all the way round its outer end; the hole at one corner is gone. A second fault found on the way: a breakwater with a corner shot a long brown beam out over the sea. Rule test over 288 walls.
- **G5, v1.364:** a breakwater meets the lane, the ground or the quay in a gentle slope that people, mules and carts can use; the walking height and the lane network know it; it can start from a quay; the words beside the mouse say who can go out on it. All rule tests, 12 stories, the scripted game with the same words.
- **G5, v1.365:** five faults a second look at v1.364 found: rocks on the wrong side of a breakwater from a quay, where it may start, what the words beside the mouse say, when its quay may go, and a click that opened the wrong card. 94 rule tests, 12 stories, the scripted game with the same words.
- **D1, v1.366:** the sea cliffs are one solid mass of leaning slabs with long slanted cracks, on all four islands (approved by Adam on 24 Dec, try 4). Looks only. 94 rule tests, the scripted game with the same words, the picture check on the late save, a clean start; as fast as v1.339 within the noise in the cloud.
- **D2, v1.367:** the walls of the farm terraces are paler, thicker and built of single stones in rows, with a heavy top row and shade at the foot that still shows in the evening. For Adam to judge by playing; a version of its own, so that it can be rolled back alone. 94 rule tests, the picture check on the late save, a clean start; as fast as before within the noise in the cloud.
- **H1, v1.368:** the small fishing boat is new; a man rows it out with a child in the stern, they fish, row home, and the same two carry the fish ashore. Each boat has its own hours and is home in the second its fish lands; catch, coin and meals are as before (scripted game with the same words). Full sweep after Part D on cliffs, walls and gozzo together: 96 rule tests, 12 stories, the scripted game his way and the old way, the picture check, a clean start, the late save in real frames.
- **F3, v1.369:** boats and harbour moved out of plot_field.gd (18,134 lines) into scripts/field/field_harbour.gd, first of four pieces. Moved, not rewritten: all 1,103 pieces are word for word the same. 96 rule tests, the scripted game with the same words, the picture check.
- **F3, v1.370:** the screens (panels, cards, buttons, hints, words) moved out of plot_field.gd into scripts/field/field_screens.gd, second of four pieces. Moved, not rewritten. 96 rule tests, the scripted game with the same words, the picture check.
- **F3, v1.371:** the daily rules (families, work, goods, coin, day by day) moved out of plot_field.gd into scripts/field/field_daily.gd, third of four pieces. Moved, not rewritten. 96 rule tests, the scripted game with the same words, the picture check.
- **F3, v1.372:** the drawing of lanes, walls, piazzas, yards and building sites moved to `scripts/field/field_drawing.gd`, the last of four pieces. `plot_field.gd` has gone from 18,134 lines to 5,140. Moving only; all tests, the scripted game and the picture check as before. F3 is done.
- **S1, v1.373:** group K of the old switches is out: 19 start words that asked for what is long on by itself. Same game, same pictures (first of eleven groups).
- **S1, v1.374:** group J of the old switches is out: fourteen rules that could be switched off only in a data file. Same game, same pictures (second of eleven groups).
- **A10, v1.375:** starting to draw a breakwall no longer stops the game with an error (the wall has no length yet right after the first click); rule test and real clicks with the mouse held still
- **D6+A10, v1.376:** the long strip of roof tiles across the town is gone: no corner of a roof may lie further than 1.2 m from its house (counted on two towns and 230 made-up streets: 37 m before, 0.73 m now). And a late town played for five days with the debugger on prints no errors; Godot's 391 pieces of advice about style no longer fill its list.
- **D8, v1.377:** Adam's light, "shot 6" dialled back 10 to 15 %: shade by day is darker and warmer, full from about 9 am to 3 pm; evening and night as before. The way back: Test tools, "Shade", "softer (v1.282)".
- **D7, v1.378:** the base under every house, its corner stones, vents and base door are the island's Level 1 stone at every level, and so are the outside stairs (sides in the wall's stone, tops in its worked stone); painted walls and the stone round doors and windows stay. Drawing only. Before and after: docs/progress/plots-checks-cliffs/d7-honey-stone.jpg.
- **G7, v1.379:** a quay's edge may stand further back on the land, 16 m out over the water instead of 10, in water of 8 m instead of 6, and be dug into a steep bank; a click where no edge can stand counts as the nearest place where it can. Along the shores of the four islands a 14 m quay can be drawn at 215 of 222 places (97 %), before at 124 (56 %). Before and after: docs/progress/plots-checks-cliffs/g7-quays.jpg.
- **S1, v1.380:** group I of the old switches is out: the old haze, no colour grade, no soft dark edges and the darker steps of shade. Same game, same pictures (third of eleven groups).
- **D4+D5, v1.381:** plants, grass, stones and trees beside the cliffs stand on the ground as it is drawn (a count over the late town on all four islands finds none more than 5 cm off it); the fine cross-hatch on the cut banks is gone; a woodcutter's house has no log pile in front. DESIGN.md brought up to date for the newest chunks.
- **U2, v1.382:** no palm is planted where a boat could be drawn up, and every tree gives way to a boat's place on the beach: 213 places counted, none has a tree on it (4 had before).
- **U3, v1.383:** each lamp by a house door throws a warm pool of light on the wall and the paving, from dusk to dawn, with a new house at once; it costs nothing one can measure here. Mended with it: the three other islands' cliffs no longer glow at night (since v1.125).
- **S1, v1.384:** group E of the old switches is out: cards, top bar and panels. Same game, same pictures (4th of eleven groups).
- **S1, v1.385:** group B of the old switches is out: paving and stalls. Same game, same pictures (5th of eleven groups).
- **S1, v1.386:** group D of the old switches is out: boats and harbour. Same game, same pictures (6th of eleven groups).
- **S1, v1.387:** group G of the old switches is out: the sea's first looks. Same game, same pictures (7th of eleven groups).
- **S1, v1.388:** group C of the old switches is out: lanes, piazzas and where houses go. Same game, same pictures (8th of eleven groups).
- **S1, v1.389:** group F of the old switches is out: houses, yards, roofs and piazza stone. Same game, same pictures (9th of eleven groups).
- **S1, v1.390:** group A of the old switches is out: people, the poorest houses and mooring. Same game, same pictures (10th of eleven groups).
- **S1, v1.391:** group H of the old switches is out: ground, hills and plants. Same game, same pictures (the last of eleven groups).
- **U1, v1.392:** four buttons beside the clock (Space stops and goes on); the rules go by the game's own clock in equal steps, so the town is the same after the same days at any speed. 10x is held on the late save in the cloud but for the freeze at a day's end (V3's work). 103 rule tests, 12 stories, picture check, clean start and the late save in real frames all pass. The scripted game has new words since then: 8d6a1c53ea210fd09fd4222e3b91856d, houses 74c248fb559c4cd658f6efc761f1aea7 (families no longer arrive by real seconds).
- **W1, v1.393:** a quay, a pier or a breakwall can be begun when the town is short of stone or wood. Stakes and a rope mark it, its words say how far it is, and what the town can spare is carried there each day until it stands. Houses, their upgrades and what you told the town to keep come first. A house you clicked "Upgrade" on while the town could not pay now moves up by itself when it can. Checks: 104 rule tests, 12 stories, the picture check (25 changes, 0 faults), a clean start, the late save in real frames, the scripted game with the same words as v1.392, and by real mouse `tests/qa/harbour_sites.gd`.
- **P1, v1.394:** boats' crews step out beside their own boat, along the pier, dock, quay or ramp; water carriers, sellers, mules and carts go round deep water too. Counted over a day of the late town: 16 people in deep water and 71 through a railing before, none now.
- **C3, no version (tools only):** a trial of picture runs on GitHub's free machines: worth it. The same 15 pictures of the late town come back in 7.5 minutes instead of 33 with the queue here, they look the same, and three or six runs at once do not slow each other down. Used from now on (docs/reports/pictures-on-github.md; how: claude/engine-facts.md).
- **R1, v1.395:** Logistics button (key J): a click on public steps makes them a ramp carts can use, a click on the ramp gives the steps back. The third doubter found walkers dropping off the ramp's head; mended, with a check by hand (123) and a rule test (489).
- **X1, v1.396:** outside stairs: about half have worn slabs, a solid stone side and an aged iron rail, the others stay plain; they keep clear of lanes, doors, windows and pipes; passers-by walk round them. The judge passed it in its second round.
- **X2, v1.397:** a door 5 to 62 cm over its lane has one to three rows of worn stone that face the lane, no pots on them; counted on two grown test towns and both saves: none runs into anything (one of 163 by 5 cm in a third).
- **Carrying on by itself after a usage limit (Adam's trial, 25 Dec):** a test message booked with `send_later` for 10:01 UTC arrived at 10:01:30. The limit of 24 Dec: stopped 17:48 UTC, reset 18:50, work went on at 22:41, started by a
  scheduled message booked earlier (nearly four hours late). Since then an hourly check-in runs besides, and a message is booked for a few minutes after each reset (the next: 25 Dec 13:47 UTC). What a real limit does with them: still to be seen.
- **V1, v1.398:** every picture used in 3D has smaller copies for far off and nearly all are packed for the card: about half the room there. In the cloud, without a card, a frame is 5 to 10% dearer; what a card makes of it only Adam's PC can say. The judge passed it in the second round.
- **T1, v1.399:** T1 done (v1.399): the new tartana and leudo, built like the approved gozzo; 109 rule tests, 12 stories, scripted town the same day by day
- **V3, v1.400:** V3 done (v1.400): a change draws only its own island, and long work goes on over several pictures; 110 rule tests, 12 stories, scripted town the same day by day, 4020 comparisons with a town drawn afresh
- **X4, v1.401:** X4 is out as v1.401: the lines of a good shown on the map start where the goods really start, share a lane as one line, and their numbers no longer cover each other. Try 5 of the net is being filmed; Adam saw tries 1 to 4 side by side at 12:54 UTC.
- **X3, v1.402:** X3 is out as v1.402: rounded bushes, rock rose, spurge, broom and dry tufts in place of the spiky clumps, about a third fewer than before; 112 rule tests, 12 stories, scripted town the same, picture check 0 faults. Two small faults of X4's goods arrows mended with it. Adam asked for ramps that end on open ground (R2, 14:22 UTC): being built.
- **T2, v1.403:** T2 is out as v1.403: tartana and leudo hoist and gather their sails, lean, turn through the wind, two men aboard, a short wake; 114 rule tests, 12 stories, scripted town the same, clean start 0 left over, picture check 0 faults. Hill plants cast no shadow further than 45 m (cheaper from 100 m up).
- **Not a chunk, v1.404 (Adam in chat, 26 Dec, made there):** zooming out brings up a round icon at every resource spot, whatever tool is chosen: from about 200 m, full at 430 m. The clean view had hidden them since v1.282. Fish, vines, clay and olives have pictures in place of blank discs; the tick for rings and signs is remembered. The run goes on from v1.405.
- **R2, v1.405:** R2 is out as v1.405: a piazza's steps become a ramp wherever they come down (beach, slope, lane, quay); people use it at once, carts once a lane or quay reaches its foot. Of 80 sloping places tried 51 take a ramp, 29 are refused with the reason; 116 rule tests, 175 checks played by hand, 12 stories, scripted town the same, clean start 0 left over, picture check 0 faults. A judge is still looking.
- **H2, v1.406:** H2 is out as v1.406, switched on (Adam, 25 Dec: "try 5 is a pass"): the man in the gozzo stands, throws a round net, hauls it in and empties it into the crate. 13 throws in a fishing day on the late save, 0 faults, neighbours at least 3 s apart; drawing only (the scripted town is the same with it on and off). Not proven cheap: in the cloud the usual height is 18% dearer in every second turn, most likely the cloud's own fault; his PC decides (speed check in the handoff).
- **T4, v1.407:** T4 is out as v1.407: the boats of the trade routes, founding trips and outposts have the new gozzo's hull with a mast, each in its own colours. 7,687 triangles in 3 parts instead of about 28,000 in 10; tartana still 13.1 m; 118 rule tests, 12 stories, clean start 0 left over, scripted town the same. The first judge's two faults (too little cloth in the rolled-up sail, four names missing in the clean start list) are mended; a second judge is still looking.
- **R2, v1.408:** R2's faults, found by its judge after v1.405 was out, are mended in v1.408: a lane drawn to a ramp's foot no longer moves the ramp, makes it vanish or adds a second flight; the same steps come back with the second click (28 of 28 ramps with lanes at many angles; before, 30 of 44); nothing can be built over a ramp; the pit beside a ramp at a narrow piazza is paved over. 118 rule tests, 12 stories, picture check 0 faults, clean start 0 left over, played tests 159 and 123 checks, scripted town the same. A second judge is still looking.
- **V11, v1.409:** V11 done: windows light up one by one and go dark at bedtime, with a room behind the glass and light on sill, shutters and paving. Passed its second judge; every check as before.
- **V4, v1.410:** V4 done: the shadows of the sun and the moon reach as far as you see, however high the camera is. Passed its judge; late in the afternoon the hill's own shadow now lies over the town, which Adam is asked about.
- **V2, v1.411:** V2 done: Godot no longer makes its drawing programs twice (155 fewer stops at the first pictures of a late game), and the soft dark in corners is not worked out from about 200 m up. It looks the same. Passed its second judge.
- **R2, v1.412:** R2 mended again: deleting a lane that ends at a ramp gave script errors and could take the ramp away; now the ramp stays. People take the ramp instead of stepping over the wall beside it.
- **V12, v1.413:** V12 done: round glints only where the sun falls, darker sand under the shallows, broken rock instead of dark blobs, no pale patches or grey smears. No extra cost in the cloud. Passed its second judge.
- **R2, v1.414:** R2's last judge passed it; three of its small points mended in v1.414.
- **T3, v1.415:** first half done, the net: the tartana lies side-on to the wind, two men put a net out between two poles, haul it in and heave the bag of fish aboard. Passed its second judge.
- **V4, v1.416:** second round: the same shadows from high up with a quarter to 70% fewer drawings; the hillside behind the waterfront has some too.
- **V10, v1.417:** soil, weeds, stones and a stain of damp where painted walls meet the ground, yards of earth and gravel. Put in as it stands on Adam's word (26 Dec); he gives his answer after playing.
- **V12b, v1.418:** dark beds of stone and weed round a lane of sand, a net of sunlight on the floor, depth. Put in as it stands on Adam's word (26 Dec); he gives his answer after playing.
- **T3, v1.419:** second half: hoist and crews on boats that carry goods. Put in as it stands on Adam's word (26 Dec); he gives his answer after playing.
- **P2, v1.420:** in heaves over rollers; up a ramp with a hand winch; in the morning they walk down from their door. Put in as it stands on Adam's word (26 Dec); he gives his answer after playing.
- **H2, v1.421:** Two leftovers: made faster in mid-throw he works as fast as the day runs (0 faults, 1,871 before); at the fast speed the child walks to the stern while the gozzo is pulled up.
- **V13, v1.422:** First part: waves 1.2 m instead of 1.9 m from dip to crest, the swell reads from above, foam as a broken web that comes with the wave. The second part, sea floors for the other islands, is being made.
- **V13, v1.423:** V13's second part: beds of stone and weed along the shores of all four islands, plain sand before every landing beach; none under steep cliffs.
- **V5, v1.424:** V5: large soft shadows of clouds drift with the wind over land, roofs, trees, boats and sea by day.
- **T5, v1.425:** a fishing gozzo at a stone quay: the man tosses a loop over the bollard and pulls the boat in; first version, for Adam to look at
- **Y1, v1.426:** tied-up boats lean about one degree in place of up to seven and settle in four seconds; first version, for Adam to look at
- **V14, v1.427:** waves come in one by one, break in stretches, run up the sand and draw back; calmer in coves and behind breakwalls; small boats leave a wake; first version, for Adam to look at
- **Y5, v1.428:** out at sea small sharp waves, white caps and streaks of sun in patches that drift with the wind; the camera stays above the water; first version, for Adam to look at
- **Y2, v1.429:** fish is ashore only when the boat has berthed: pier and dock at once, quay 9.5 seconds, boat ramp 16, beach 20; first version, for Adam to look at
- **Y4, v1.430:** stones crisp at the beach, softer and bluer with depth; the dark beds broken up with sand; the net of light in two sizes and in patches; first version, for Adam to look at
- **Mended on the way to Y3, v1.431:** the game could close by itself, without a word, when lanes, piers or buildings changed (since v1.394; rare). Found by the "new game" check of Y3, where it happened every time: 24 of 24. Several processors wrote heights into one list at once. Mended, with a test that watches it; rule tests 136 of 136, stories 12 of 12, the scripted game the same to the last number.
- **Y3, v1.432:** the thin dark line at the foot of the walls is gone, the damp climbs unevenly, weeds and loose stones stand in small groups, and where paving ends at open ground sand lies in the joints and over the outer stones. Adam agreed with the direction (26 Dec); his first look at the version in the game is still to come. A redraw of the whole town takes 1 to 2 % longer. Claude's picks: lanes with edging stones keep them; piazzas, quays and steps stay clean. Picture: `docs/progress/plots-checks-cliffs/y3-house-foot.jpg`.
- **Y3, v1.433:** a fault of v1.432 mended: black gaps between the outermost stones where the ground lies lower beside a lane. No change of the look. Rule tests 137 of 137. Picture: `docs/progress/plots-checks-cliffs/y3-gaps-closed.jpg`.
- **Y7, v1.434:** press pause and the sea, the beaches, the ramps and the boats come to rest within 0.4 seconds; before, only the people and the clock stopped. Dots of water that changed in 3 seconds of a pause: 196,549 before, 32 now at a boat ramp. 138 rule tests, stories, redraw check and scripted game pass. First version, waits for Adam's word: clouds' shadows, plants, smoke and lamps still move.
- **Y11+Y12, v1.435:** Adam's picture of a sailing gozzo with water in it: the strip of foam a moving boat leaves behind (small boats have it since v1.427) began at the bow and was drawn inside the hull; now it is left out there, in every small boat, and a pale bar behind the stern is gone too. Pointing at the coin in the top bar now lists what came in and what went out yesterday; the lines add up to the change shown (late save: +13). Rents and the rest of the bar unchanged, as he asked. 138 rule tests, stories, redraw check, clean start and scripted game pass.
- **Y6, v1.436:** the ramp is laid of single worn stones between rows of big blocks, with two old timbers, a wet weedy foot, bollards, rings, a coil of rope and a trestle winch, after Adam's pictures; every stone bollard of the island is new too. How it works is unchanged. Also mended: sea water in the stern of a boat drawn up a ramp or a beach (Y11). 139 rule tests, stories, redraw check, clean start and scripted game pass; about 2 % more triangles with four ramps in view, not timed on his card. First version, waits for his word.
- **Y8, v1.437:** at a quay or a pier the man and child no longer vanish and appear in one picture: a quarter of a second out in the boat, a quarter in on the quay with the fish in hand, inside the 9.5 seconds, the fish ashore at the same second as before. 140 rule tests, stories, redraw check, clean start and scripted game pass on top of v1.436. First version, waits for Adam's word: close by the fade is made of fine dots.
- **Y10, v1.438:** the highest top is 46 m in place of 93, a broad uneven back with three tops, valleys and bushes; a wall of rock 20 to 30 m high still stands along both plains, so no lane, walker or cart crosses and the second town is founded by boat. Nobody on foot can climb a rock wall slantwise any more, on any island. 140 rule tests, stories, redraw check, clean start and scripted game pass. Adam on the level lines in the rock: looks fine, leave as is. First version, waits for his word on the height.
- **Y9, v1.439:** the man who tosses his rope can be drawn from how his bones turn: 0.59 MB in place of 6.22, about 8.5 ms in place of 6.5 to draw him on a machine without a graphics card, and a blind judge could not tell the two apart in 38 pairs. Off unless started with --bonetoss; without it nothing changes, dot for dot. One try of two used, stopped for Adam's comment. 141 rule tests, stories, redraw check, clean start and scripted game pass.
- **Y13, v1.440:** on a boat ramp the crank turns evenly and the boat comes up in one steady pull, 0.7 m a second, in the same 16 seconds as before; the child steps along with his hands on the rail. Beaches keep their heaves. 141 rule tests, stories, redraw check, clean start, scripted game and the hauling day pass. First version, waits for Adam's word.
- **Y9, v1.441:** the man who tosses the rope is drawn from bones, a tenth of the memory, same look and same seconds; on because Adam wrote "everything approved to put in game". 141 rule tests, stories, redraw check, clean start, scripted game and a day of tosses pass.
- **K2a, v1.442:** pause, cloud shadows, coin words and a slower fade ashore, as Adam ticked.
- **K2b, v1.443:** the bigger boats rock less at a berth, their men fade in and out, and one of them tosses the bow rope.
- **K2c, v1.444:** the terrace walls a little weaker and blended into the hill.
- **K2d, v1.445:** switch groups L and Q are gone; nothing changes in play.
- **K1, v1.446:** solid legs, trousers, boots and shirt for the man who tosses the rope; one version for Adam to judge.
- **K5, v1.447:** the boat ramp's upper end is worn, uneven and lies in the ground.
- **K8, v1.448:** twelve rooms behind the lit windows, cut from Adam's two Gemini sheets at full size.
- **KA10, v1.449:** the net of sunlight on the sea floor travels towards the shore.
- **K4, v1.450:** a quay goes up stone by stone; best of three ways.
- **KA1, v1.451:** bare stone houses get the soft foot where they meet paving.
- **K3, v1.452:** goods arrows move and follow Deliver to; all food is really carried.
- **K7, v1.453:** a Terraces button; one wall at a time, flat ground behind it.
- **KA4, v1.454:** scraps of ground shut in beside a quay are paved.
- **KA5, v1.455:** the boat ramp reaches further into the water; the road behind it stays whole.
- **KA6, v1.456:** no big door hangs in the air any more.
- **KA7, v1.457:** a piazza's wall stops at a house; no stone or earth in doorways.
- **K7, v1.458:** vines, lemons and olives on your own terraces; growers work there, pickers walk round the walls. The map without its old terraces is still to come.
- **K7, v1.459:** all islands start as bare hills; wine, lemons and oil come only from terraces the player builds. The scripted game builds its own; its check words are new on purpose (77c16434, houses faaefb46).
- **N4+N6+N7+N16+N23+N28+N30+N32+N33+N37c+N42, v1.460:** eleven changes to screens and words from Adam's list of 27 December. All six checks pass; the scripted game's words are new (32b64a4b).
- **N43+N13+N10+N38+N9, v1.461:** five faults from Adam's list of 27 December. All checks pass; the hill plants test had a made-up lane without worn ground beside it, mended.
- **N20+N17, v1.462:** terraces go up stone by stone and can be begun short of stone; cart roads read the ground as it is now; one stone where wall and lane meet (N19). All checks pass; the scripted game's words are new.
- **N34, N36+N37, v1.463:** a gozzo reaches Gorgona in under 3 minutes at 1x (it was 24), the words give the hour, exploring boats are seen at sea, and a town being built can be sent goods. All checks pass; the scripted game's words are new.
- **KA3+KA8+N8, N19, N29, v1.464:** lanes, piazzas, quays, piers, ramps and steps find each other before a stone is laid: one paving runs into the next, a drop gets one wall or one flight; the hill no longer lies over steps; the road tool shows the opening and steps it will make.
- **N12, v1.465:** Vivaldi's Winter (slow movement) and Braga's Angel's Serenade of 1905, 3 to 6 minutes of quiet between; volume, switch and credits in the Menu. The Paganini is left out: its site asks a person to pass a test.
- **O17+O10, v1.466:** the house functions are small squares in their own colours, in two rows, ordered by level; a click changes the chosen house; the goods arrows glide three times as fast.
- **N2, v1.467:** on open beaches a wave breaks as one long thick front with holes torn behind it, collars and a web round the rocks, a thin line left on the sand; switch in the test tools.
- **N11, v1.468:** a new ramp is a building site for one game day: stakes and rope, walls and fill, stones from the foot up, timbers, paving, winch; then the boat moves in.
- **N35, v1.469:** boats lose their way before their place, come in on a wide bend where there is room, touch softly and rock; no jump from the mooring. Where the fishing ground is right by the berth there is no room for a bend yet.
- **O4, v1.470:** about 96% of the frozen time is gone on Adam's PC (12.3 to 0.55 seconds in each minute, his late town, 10x); the hill is cut once and in pieces, the trades are worked out ahead. The town ends the same.
- **O3, v1.471:** the fisherman has his solid legs, trousers, boots and shirt at the oars, with the net, on the beach and at the winch too; half the file size.
- **N41, v1.472:** small round stars of many sizes, a Milky Way with dark lanes, turning slowly through the night; clouds thinner at night.
- **O2, v1.473:** the big press building is gone; its button now chooses a house, which gets a FRANTOIO board, and a mill, screw press, jars or mats where there is room.
- **O5, v1.474:** made, eaten, sold, salted, sent and spoiled come from the crates themselves, for each food and each day; 'Spoiled last night: 9 fish' under the graph.
- **N25, v1.475:** the stonework under placed buildings was hidden together with the spring rings; it has a mesh of its own now, always drawn, with a shadow.
- **N1, v1.476:** he walks to the shore near his house, casts, waits, lands 2 fish a day and carries them himself: one for his family, one for the town. With a boat he rows again.
- **O8+O9, v1.477:** only seafood spoils, at 22:00 the day after it is landed; makers and growers rest when the town holds about three days of what it uses, and their card says so.
- **O7, v1.478:** families shop first; from 15:00 leftover fish is really carried to the nearest salting house, and what is there by 22:00 is saved: one salt for two fish, up to 20 a night for each house.
- **O1, v1.479:** where two lanes meet and a third goes down in steps, the steps stay open with a low wall beside them; the hill cut for yards has faces of earth, so nobody looks into it.
- **O13, v1.480:** with a crop in the terrace tool the land turns green (full harvest), yellow (half) or red (does not grow); a Fertility button there shows it for any crop on any island. No olives on Capraia any more.
- **O1, v1.481:** a road that heads for a quay comes down by its own steps and is level before the paving; the gap in the lane's wall at Cala dello Spalmatoio is closed, with two steps before it.
- **O11, v1.482:** steps 1 and 2 of 9: the same rules, worked out only where something changed; whoever carries fish to a salting house is seen again.
- **O14, v1.483:** behind the terrace icon: click a place by the sea on Palmaria or Giannutri and the game finds the shape of the stepped pools; two families make 20 salt a day in summer. Imported salt costs 3, salted fish sells for 2.
- **N26, v1.484:** it cost 90 coin and worked, but nothing was drawn since v1.473. Now it stands there, and it turns when you turn it by hand.
- **O1, v1.485:** the earth beside steps has tufts of the hill's own grass in the seam, flat stones sunk in the earth and small chips. With this, all of O1 is out.
- **N26, v1.486:** placed buildings stand halfway up their slope: cut into the hill behind, on a walled stone terrace in front, with a way in. You see it before you click.
- **Stops, v1.487:** the extra stops his PC measured since v1.477 are mended: ways are found ahead, a few in each picture; houses are built unseen over several pictures. Same results.
- **FR1, v1.488:** F1 keeps a picture, a copy of the town, a few words and the last ten minutes of actions; the Menu packs the new ones into one zip file. Code can open a report at the same spot.
- **TR1, v1.489:** right-clicking a good in the top bar was in the game already; its tip now says what the next right-click does.
- **N5, v1.490:** Logistics has a second button, Stairs: point at the edge of a piazza, quay, road or terrace, see the steps, click. Everybody uses them at once.
- **KA9, v1.491:** 24 kinds of building from the Build menu can stand on a quay. Point at the paving: the ghost shows the exact spot, or says why there is no room.
- **N5b, v1.492:** After you place stairs or make a ramp, carriers and shoppers look for their shortest way at once. Carts go their own way, never over steps.
- **N5c, v1.493:** Place stairs or make a ramp: they stand there at once and the picture hardly stops. The town follows over the next two seconds.
- **GS1, v1.494:** Menu, Graphics: Low, Medium, High or As now, and thirteen single settings. The game looks as before until you pick something.
- **N14, N15, v1.495:** Bottom bar, Fill a gap (key U): click a gap between houses and choose one of six fillings. Nothing is filled in beside the sea.
- **O11, v1.496:** Stone, timber and every other good is carried through the town, crate by crate. Building sites are supplied before your eyes.
- **UI1, v1.497:** Click the dock: a new card with your routes on a sea map. The production screen shows made against wanted for every good.
- **UI5, v1.498:** Click the dock, Boats: every boat, where it is and what it does; explore and order from the same page.
- **AS1, v1.499:** Look closely at any window box, balcony or potted plant: leaves and flowers cut from your own pictures.
- **O16, v1.500:** A new house function: a furniture maker. Families from level 3 up want a piece about once a month.
- **TB1, v1.501:** Point at food, firewood or the new pot in the top bar: what there is, and what a day needs.
- **O12, v1.502:** On a house's card, Deliver to opens on the map: click the place. Click a porter, mule or cart beside an arrow to prefer or forbid it. Mules and carts carry several goods on one trip.
- **UI6, v1.503:** Click the dock, New town: pick a spring on the map, choose what to take and which boats, and send several at once.
- **AS1, v1.504:** Vegetable plots, crates, baskets, barrels, carts, stalls, benches and cafe tables have real leaves, wood grain, weave and iron.
- **Stops2, v1.505:** After a road, a shrine or a changed house the game no longer stops about a second later; in a town of 271 families that stop was more than a second.
- **O15, v1.506:** Big towns run smoother at 10x: about half as many slow pictures in a town of 633 families. The C++ test is done and is in no version.
- **FS1, v1.507:** Placed buildings stand closer to lanes and houses, with paving and things that suit them where the ground is level; a church's bare terrace is paved.
- **UI3, v1.508:** The house card is new, as in the approved picture: dark, at the left, families with names, needs as round pictures, and a box beside it with the details.
- **TREE1, v1.509:** Stone pines wear the needles from your sheet, in three crowns with dark hollows and gaps; Test tools switches between new and old.
- **SH1, v1.510:** A store house has room for 100 (200 at level 2), fetches a good below one number and fills to another, waits for full loads, and has a new card with its own routes and workers.
- **LOOK1, v1.511:** Test tools, Look, Light sliders: six sliders for sun, warmth, shade, blue shade, colours and haze, at once in your own town. F2: old and new. Keep this packs your numbers.
- **LOOK2, v1.512:** Bare earth before doors, where lanes meet and between houses; small plants in groups. Test tools, Worn ground, switches between new and old.
- **REST1, v1.513:** A fish boat takes what the town will not eat, instead of sailing empty while fish rot; families fetch furniture even on a day without food.
- **LIM1, v1.514:** Furniture makers stop when 20 pieces lie in the town; you change the number where you change the others. No timber is kept back except by your own number.
- **CLICK1, v1.515:** In a big town a road or a building shows at once after the click; the rest follows over the next pictures. A new lane is a pale strip for a moment, until it is paved.
- **PL1, v1.516:** Choose a building's level while you place it, right-click a Build button to visit those you have, and thin arrows show where the nearest ones stand.
- **LOOK3, v1.517:** The stones of the piazzas are a third smaller and closer to each other in colour. Test tools, Piazza stones, switches between new and old.
- **LD1, v1.518:** The ways of people, carts and boats are saved with the game: after a load a big town is slow for about 10 seconds, not 40 to 60.
- **WHY1, v1.519:** Nothing to see or count has changed. Under the hood the game can now follow a missing good back to its first cause; how it is shown is drawn with you first.
- **FPS1, v1.520:** With the dark corners on, sea, ground, walls and rock are worked out once a picture, not twice; the sea looks only at boats in view. You should see no difference. How much it brings on your PC, the waiting test says.
- **ST1, v1.521:** Click stairs or Steps into a ramp: pegs, rope and a heap of stone, then it grows stone by stone in one minute at 1x. People use it when the last stone lies.
- **FOOD1, v1.522:** "To fix it" names the real cause and says nothing where nothing is short; "Keep back less" only when what you keep back is what stopped them.
- **LOOK2b, v1.523:** Bare earth is pale and dusty now, with ragged grass at its edge, and short trodden ways join doors that lie near each other. Test tools, Worn ground: tracks.
- **LEAF1, v1.524:** Cypress, olive, fig, carob and oleander no longer lose leaves when you look from high up. From your usual height at High nothing changes.
- **LOOK3b, v1.525:** The calm floor is no longer one pale sheet: worn paler ways between stalls and stairs, darker along the walls and under the stalls.
- **BW1, v1.526:** Breakwalls curve like quays (V changes between curved and straight). Piers start anywhere on a wall: inside, outside or the end. The calm bay comes next.
- **HC1, v1.527:** Dockhouse workers push a hand cart: 5 crates a trip, not 3, but never over steps. Where only steps lead they carry 3 by hand.
- **FIX1, v1.528:** A dockhouse is not raised where there is no room. Boxes and messages keep off the house and the cards' heads. Families without a good: the reason is there.
- **BW1, v1.529:** A wall across the waves makes a calm bay: no foam, no breaking waves, and boats unload twice as fast. What looks calm is calm. Coves follow the same rule.
- **DAYEND1, v1.530:** The game stood still for 0.1 to 0.3 seconds each evening in a big town. Now under a tenth of a second, and nothing you count has changed.
- **S2, v1.531:** Nothing changes in the game. The two biggest files of code are now eight, one subject each, so that jobs beside each other clash less.
- **S2, v1.532:** Nothing changes in the game. The six biggest files of code are split by subject now. This is the last version for Godot 4.7.2.
- **K6, v1.533:** Open the game with Godot 4.8 from now on. It looks and plays the same. The first start prepares all pictures again: some minutes, once.
- **REV1, v1.534:** A fresh helper played the 28 versions of 28 December together. Four plain faults are mended.
- **HC2, v1.535:** Dockworkers push an upright wooden sack truck in place of the big hand cart. Still 5 a trip, still no steps.
- **LOOK4, v1.536:** The light panel has morning, noon and late, each with ten sliders. Nothing changes until you move one.
- **TH1, v1.537:** You choose how high a terrace is, see it on the hill first, and can change one that stands.
- **ST2, v1.538:** Stairs get picture buttons: seven ways to go, three widths, open, walled or railed sides. Stairs that stand can be changed.
- **EDGE1, v1.539:** High's softest shadow edges ask less of the graphics card and look the same.
- **CHART1, v1.540:** Zoomed far out, the picture becomes an old sea chart with your towns and boats on it.
- **ST4, v1.541:** Stairs can have an arch, a lamp, a small shrine and flower pots, each on or off by itself.
- **SEA5, v1.542:** The sea costs the graphics card less from every height and looks the same.
- **CHART2, v1.543:** The first time you zoom out to the sea chart, the picture no longer stands still for a moment.
- **GROUND5, v1.544:** Close to the ground the game asks a little less of the graphics card and looks the same.
- **ST3, v1.545:** Stairs can wind round a stone post, and every stair can be steep, usual or gentle.
- **BOOK1, v1.546:** Each town has a small book that writes itself, and everything in it is true.
- **BOOK2, v1.547:** The town's book reads less like a list, and the first family runs through it.
- **MUS2, v1.548:** Eight more pieces by Italian composers, ten in all, and each game begins with a different one.
- **SOUND1, v1.549:** You hear the place you look at: the sea, the wind, work, the piazza, the bell.
- **FPS2, v1.550:** Much less work for the processor in each picture; nothing seen or counted has changed.
- **DAY1, v1.551:** Click somebody who is walking and go with them through their day.
- **FIRST1, v1.552:** The Map's all food, the cart-road tool and the house cards open at once.
- **FIRST1, v1.553:** Closing the game soon after a town has opened no longer hangs.
- **CRED1, v1.554:** The credits open with Adam, then Claude and its own ideas.
- **PAIR1, v1.555:** Families, porters and a father with his child no longer walk inside one another.
- **BAKE1, v1.556:** What never changes is no longer worked out on your PC.
- **FOOD1, v1.557:** A fishing family now buys bread and lemons too, and leaves as much fish to the town.
- **EXE1, v1.558:** Borgo can be made into a Windows program that starts with a double click, without Godot.
- **LIGHT1, v1.559:** The light by day comes from Adam's target picture; the shade is no longer violet.
- **WHY2, v1.560:** The real cause in one short line, on the card, over the free plots and in the list; one click goes to the cure.
- **FEAST1, v1.561:** One evening each summer a town with a church sets lights on the water. Nothing announces it.
- **FAULTS4, v1.562:** Plain old faults mended: scaffolding after a load and round cottages, and two in Test tools.
- **WINDOW1, v1.563:** The town's book draws in ink and can be printed; one view of the town is kept once every season.
- **FIRST1, v1.564:** The Pier tool, the house boxes, saving, the production screen and most cards open without the picture standing still. On Adam's PC: 21 of 56 stops over 0.1 s before, 1 now.
- **BOOK3, v1.565:** The book's drawings of a town on another island show its terrace walls too. That was the last piece of the printed book.
- **FPS2, v1.566:** After a load the people's ways that were saved with the town are kept, also on Windows, so a big town is up to speed sooner. Fewer small stutters in big towns.
- **LIGHT3, v1.567:** Shade without plum all day, a bluer sea in the morning, lighter shade in the hill's shadow early and from 14:00 on. The light of v1.559 stays one click away.
- **CT1, v1.568:** Menu, New game: Vernazza. The real lie of the land at its real size: the harbour behind its hook of rock, the castle's rock, the valley of the main street. A new game otherwise stays Capraia.
- **CHART3, v1.569:** A monster lies beside each island nobody has charted, and fades once it is charted. Two dolphins, a crowned siren and two heads that blow the wind are always there.
- **DECO1, v1.570:** A Decorations tab in the Build menu: bunting, strings of lights, lamp posts, wall lamps, pots and eight kinds of tree. Free, placed at once, lit at dusk. Round 1 of up to 5.
- **TRADE1, v1.571:** The trading ship also sells lemons, wine, oil, pottery, clothing and furniture, dearer than it buys them. The trading post has a new card in pictures and numbers.
- **FEAST2, v1.572:** Whoever sets a light bends down for it, in a family the child; people look after the lights, turn to each other, and a few sit by the water. The lights gather and part in the breeze. Rounds 1 and 2 of up to 4.
- **GOAL1, v1.573:** The next step in one short line with a picture; a click puts the tool in the hand. Then what the town lacks now. What the homes cost in stone and wood is shown before they are approved.
- **COT2, v1.574:** With the plots in hand, ground no well reaches turns grey. With a cistern in hand, green is where homes can come and yellow is too far from the market. Cottages stop at level 2 for good.
- **AHOY1, v1.575:** When a boat sights an island a ship's bell rings twice and a green button comes up at the right edge. A click takes you there.
- **BOAT1, v1.576:** After a load the boats' courses are worked out a little in each picture instead of all at once, and so are the carriers' long ways.
- **GULL1, v1.577:** Three to seven gulls follow a boat with fish aboard until the fish is ashore; a few sit on posts, walls and ridges by the fish stall. None at night.
- **LIGHT2, v1.578:** Test tools, Look, 'Map of light': sunlit walls throw warm light onto the shaded side of a lane. Off at first; Adam judges.
- **FOG1, v1.579:** The fog of war of strategy games: a calm cover over all sea nobody has seen. Your boats open it as they sail, and it stays open. Nothing tells where an unknown island lies.
- **YARD1, v1.580:** Chapel, store house or cistern in hand: two pictures over the bar. The right one lays the building on a plot you draw with four clicks; the bigger the plot, the more gets in.
- **SMOOTH1, v1.581:** Menu, Graphics: beside the pictures a second now the slowest 5%. The log beside your saves writes down every stop over a tenth of a second and what it was made of. Step 2 mends them.
- **STORE1, v1.582:** Every new town begins with 8 stone and 12 wood. A later town gets them from the old one with the stone for its well: 16 stone, 12 wood and 50 coin in all.
- **DECO2, v1.583:** The first ten decorations are modelled anew after Adam's sheet: four lamps, two kinds of bunting, the string of lights, lemon and bay in a pot, the post. A click with a piece in hand no longer stops the game for long.
- **SHR1, v1.584:** With a shrine in hand: three small pictures, stone, plastered or with a gate, all at the old price. The old one drew 20,584 triangles, the new ones about 1,066.
- **TUNA1, v1.585:** In spring weeks 2 to 4 and the first week of summer a tartana brings 7, 10, 10 and 7 tuna a day in place of 5. A small fish beside the season says so. Salt in the salting house keeps what is too much.
- **HARB1, v1.586:** A quay, a pier and a breakwall grow from the land outward: 1 sunrise for a short pier, 4 for a quay of 40 m, about 16 for a breakwall of 100 m, which takes three times the stone. A roped yard stands beside the work.
- **LH1, v1.587:** Without a lit lighthouse a boat that would tie up after dark lies off the harbour with its lamp lit until first light. With one it comes in at any hour. A free grown-up keeps the light.
- **FEAST2, v1.588:** Rounds 3 and 4: whoever still works steps softly round the people by the water, and families no longer walk through one another. Sitting down is softer, and a lantern warms the faces a little.
- **GROW1, v1.589:** A year is 16 sunrises. Lemons bear after one, olives after two, vines a third in the second year and all in the fourth. A bar on the terrace card shows how far they are; until then the family carries for the town.
- **PHOTO1, v1.590:** A camera button (F3): the panels go, a slider moves the light only, one click saves a large picture, another puts it in the town's book, Esc brings everything back. Made in Claude Duet, joined and checked here.
- **Up to the sea, v1.591 (Adam, 30 Dec):** store houses and "Fill a gap" may go right up to the water, never into it. The shore is a gap of its own with three new seaside fillings.
- **COMING1, v1.592:** A row beside the clock shows what is coming: the trading ship, the tuna, a feast, an exploring boat. The nearest first; a click goes there.
- **RINGS1, v1.593:** Fish is never marked on the map. Rings, tints and signs of other finds show only when a tool or a line of the goal box needs them.
- **NEIGH1, v1.594:** A finished town stands on a rock of its own off Porto Vecchio, in sight from the first moment. The look only: no trade yet. Menu, Graphics switches it off.
- **MIRROR1, v1.595:** Look low over calm water near land: houses, boats and piers lie on it, broken by ripples, and at night the lit windows and lamps as long streaks. Switch: Menu, Graphics, Mirror on the water; off at Low.
- **SMOOTH1, v1.596:** Setting down a building stood the game still for a quarter to half a second in a large town; at normal speed that is mostly gone. The first seconds after a load are a little smoother.
- **LIGHT2, v1.597:** Switching on 'Map of light' (Test tools, Look) should stop the game far less: its shaders are made ahead while the old light stays. The first time after an update that takes about three minutes; the button counts along.
- **CT2, v1.598:** Two more towns of the Cinque Terre from real heights: Menu, New game on. Riomaggiore at 70% with room for two boats on its shore, Manarola at real size with room for three.
- **START1, v1.599:** The game opens with four lands and Calm, Normal or Hard, mostly pictures. Change: the store at the start, and wells on springs or anywhere. What you chose is saved with the game.
- **VEG1, v1.600:** Every vegetable plot of 'Fill a gap', and the garden of the cottage with its own cistern, now gives food: vegetables. The family eats first, the rest is sold at the lemon stall. Click a garden to see who tends it.
- **GOAL2, HEATHEN1, WINTER1, FIT1, SAIL1, IDLE1, PLOT1, NUM1, GOAT1, v1.601:** Nine jobs in one version: goats and cheese, one single plot with its house in sight, dark at 16:30 in winter and 19:30 in summer, boats slow until the sail is up, the next town level in the goal box, a game without Faith, panels that fit and scroll, why a carrier stands still, one "Wanted" everywhere. Notes: `claude/api-jobs-notes.md`.
- **TERR1, v1.602:** Walls, stairs, roads and paths join at terraces; a fourth wall height of 4.8 m; stairs along the wall where straight ones have no room; houses and roads no longer mix up the ground above and below a wall. Notes: `claude/api-jobs-notes.md`.
- **Crash fix, v1.603:** Plots right after the first piazza no longer closes the game; started with F5, choosing another land opens it. Not settled: the game also closed once after Roads, which never happened here. More: `godot/README.md`, v1.603.
- **BRUSH1, v1.604:** Brush marks on painted walls, version 1, on when the game opens. May cost speed on his PC (not proved, cause not found); switch: Test tools, Look, "Brush marks". Notes: `claude/parked-2026-12-30/brush1-NOTES.md`.
- **DECO1 round 2 and SHADOW1, v1.605:** Ten new decorations (washing line, two benches, oars, lobster pot, rope, nets, barrel, crate, geraniums) in a menu of two rows; one shadow for a boat, not two. Not timed on his PC. Notes: `claude/shadow1-joining.md`, README v1.605.
- **ROUGH1, HELP1, a small rain (RAIN1), four-click plots, v1.606:** Rough days when boats wait outside calm water; hints in a new game; rain for the looks, off at first; the fourth click finishes a plot shape; brush marks in Menu, Graphics. The job list is split: `claude/jobs/README.md`. Not timed on his PC. README v1.606.
- **LOAD1's loading screen, wet roofs (RAIN1's second part), the R key, the gulls, the manual, v1.607:** An old painting while the game opens or a town is loaded; roofs, paving and walls darker in the rain; R turns what is in hand and leaves the camera alone. New: `docs/manual/README.md`, `docs/COME-BACK.md`. Not timed on his PC. README v1.607.
- **FLAT1, STAIRSHOW1, GOATS1, the tool bar without Approve plots, STONELIM1 (no fault), v1.608:** Flat cobbles in Fill a gap; stairs along a terrace's wall seen while pointing; young goats; approving by the red hammer or the key O. Left on its branch, unfinished: `claude/buoy-rows`. Not timed on his PC. README v1.608.
- Where it is: The run closes: what is open stands in the newest handoff in claude/.. Work in progress goes to the side branch `claude/amazing-carson-6ziqxe`.
- What waits, and why: Adam approved every first version on 26 Dec ("everything approved to put in game. I'll look at it in detail later"); any second version waits for what he says then. Whether clouds, plants, smoke and lamps stop in a pause is his to say; edging stones wait for his review of roads and lanes; Godot 4.8 and what a small town earns are talk only. Bones for the other crews: not asked for.
- 26 Dec, late: Adam's PC went black once with v1.433 on an empty island (the graphics driver stopped answering). Short black flashes were there before that day; Adam is updating the driver and checking the cable. Nothing in our shaders can run on for ever (looked through; `claude/engine-facts.md`, last section). If it comes back only in our game: a run with `--accurate-breadcrumbs`.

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
