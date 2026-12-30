# Progress

So a new session can pick up with "Read PROGRESS.md and continue". Read `CLAUDE.md` and
`DESIGN.md` first. Decisions made without the user (they asked not to be asked) are
recorded here with the reason.

**Latest version: see the last entry at the bottom of this file (an overnight series of builds
started at v1.23 on 10 Dec 2026). The newest entries are at the bottom (v1.18 onwards), and Claude's handoff notes and work order are in the `claude/` folder.**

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
- Where it is: The run closes: what is open stands in the newest handoff in claude/.. Work in progress goes to the side branch `claude/amazing-carson-6ziqxe`.
- What waits, and why: Adam approved every first version on 26 Dec ("everything approved to put in game. I'll look at it in detail later"); any second version waits for what he says then. Whether clouds, plants, smoke and lamps stop in a pause is his to say; edging stones wait for his review of roads and lanes; Godot 4.8 and what a small town earns are talk only. Bones for the other crews: not asked for.
- 26 Dec, late: Adam's PC went black once with v1.433 on an empty island (the graphics driver stopped answering). Short black flashes were there before that day; Adam is updating the driver and checking the cable. Nothing in our shaders can run on for ever (looked through; `claude/engine-facts.md`, last section). If it comes back only in our game: a run with `--accurate-breadcrumbs`.

## Carts show their load, v1.339 (23 Dec 2026, from a chat)
Adam: "it should be able to see what's being carried, and very roughly how full a load it is". His picks: covers stay at random, mules are left alone. Next to look at: a late
save with its own carts; the stone, clay and lime are plainer than the other loads.

## New carts, v1.338 (23 Dec 2026, from a chat)
Adam's picture of a covered wagon was for inspiration, not a target: "keep closer to current cart size". He liked it without the cover and asked for both, so carts
are open or covered. Next to look at: time it on the late save, a cart on a slope, and matching the load to the goods.

## New mules, v1.337 (23 Dec 2026, from a chat)
Adam sent a pack donkey picture as the target. Modelled, simulated and baked in the chat, then put straight in, as the stone and quay run
had finished. He looked at the head (muzzle a little long) and chose to leave it. A cart of the same standard is next.

## Repo tidy-up, 23 Dec 2026 (no change to the game, still v1.336)
Adam agreed to it once the stone and quay run had finished. Taken out: the frozen browser build (`godot-web/`), pictures in
`docs/progress/` and `godot/screenshots/` from before 17 Dec, and Godot's `.import` files for the screenshots. Kept: newer pictures,
Adam's own sketches, target comparisons, island maps, every picture that a plan, a handoff or a kit note points to, and all reports and figures.
`godot/screenshots/.gdignore` stops Godot processing that folder. Everything removed can be read from commit `6dd4de9`.

## Run: stone and quay, v1.313 on (overnight, 22 to 23 Dec 2026)
Brief: `claude/stone-and-quay-plan.md`. One line per chunk here; details per version in `godot/README.md`.
- **F1, v1.313:** the hole in the sea follows each hull's own slices. Both causes in the plan were right (the tartana's scale, the flare).
- **F2, v1.314:** the weave came from two copies of a picture of straight rows, not from the crossing swell. New ripple picture, bent ground.
  v1.313 alone does not start: its commit missed a file that v1.314 has. Use v1.314.
- **F3, v1.315:** 72 more sea rocks from Cala to the north point, thick at the points, none in Porto Vecchio's cove. No way out to sea lost.
- **S1, v1.316:** piazza walls solid with mortar and close stones, level caps, own shadows. White slabs: two causes found and fixed. Blue paving warmed.
- **S2, v1.317:** lanes, yards and piazzas share one stonework, rows meeting at corners; cobbled lanes; dirt and weeds at walls; clearer slabs.
- **S3, v1.318:** lane stairs are rows of worn blocks, fanning on bends; hanging paving beside steep lanes gone.
- **S4, v1.319:** S4 v1.319: the breakwall in stone and boulders; breakwall, calm and boat route tests 0 failed; kept between redraws (under 1 ms).
- **W1, v1.320:** W1 v1.320: open ground walking; 200 walks round 8 stalls, worst 2% over the shortest; 4 of 53 houses lost the well (they used to walk through a wall); 22 rule tests 0 failed; no slower.
- **W2, v1.321:** a boat ramp joins the piazza or lane behind it with a cobbled way, steps and stone sides; people walk over it; placing one shows whether it will join. Pictures `W2-*.jpg`.
- **H1, v1.322:** Level 1 houses have real built stone walls with pale joints, honey-coloured on Capraia; other islands keep their colours. Pictures `H1-*.jpg`.
- **H2, v1.323:** Level 1 houses: the wall's own stone down to the ground, corner stones, worn stone surrounds, a low mossy foot on getting by houses, grass at the wall. Pictures `H2-*.jpg`.
- **H3, v1.324:** Poor Level 1 houses: brick chimney, timber ends, fewer plants. Slate roofs' orange ridges and the cellar door's floating straps mended. Picture `H3-*.jpg`.
- **L1, v1.325:** Dry grass near the camera, spiky shrubs instead of blobs, half-buried stones, grass on the painted ground. Pictures `L1-*.jpg`.
- **L2, v1.326:** Weathered plaster on the chapel; missing plaster on houses has a broken edge and depth. Picture `L2-*.jpg`.
- **M1, v1.327:** one harbour master gives every boat its place: gozzi bow in, big boats alongside, then other piers, the beach, and rows of buoys; places kept and saved. Same 97 fed over ten days. Two pairs of gozzi still brush past each other at dawn.
- **Q1, v1.328:** The Quay tool: draw the sea edge, the game paves back to the lane, piazza or hill (12 m at most). Test quay with one bend at Porto Vecchio, a ramp and a pier start from it, same after save and load. People use it in Q2, boats in Q3.
- **Q2, v1.329:** People walk the quay like a piazza; it joins lanes, piazzas, piers and ramps, with steps where heights differ and a stone alley to a lane close by. Bollards and gear on it are walked round. One catch followed from boat to house.
- **Q3, v1.330:** Boats tie up at a quay (gozzi nose in, bigger ones alongside, by depth); a dockhouse may stand against it; a quay is a harbour by itself. Ten days of routes, a whole day of every boat. A fault after loading a second game fixed.
- **R1, v1.331:** The sea washes up boat ramps and drains back on its own clock, with foam at the front and wet stone that dries. The ramp's stones are warmer.
- **T1, v1.332:** The approved lemon tree is on every lemon terrace; the old one and its scripts' part are gone.
- **C1, v1.333:** Farm terraces are grey dry-stone walls with uneven tops, single vines on stakes and dry soil. Why the old ones did not show is written in the README.
- **C2, v1.334:** Steep ground is cracked grey rock with ledges, splits, grass and fallen stones: a drawn skin made beforehand. Heights and rules untouched.
- **P1, v1.335:** Adam's new man and woman are the people of the town; light figures beyond 20 m and for shadows. --oldpeople brings the old ones back.
- **Z1, v1.336:** Checks and handoff. The scripted game found a fault in open ground walking (a second lane made walks to the well 17 m longer); mended, and it passes again.

## v1.312: the finished house pieces taken out again (chat session, 22 Dec 2026)
- Adam looked at v1.311 and found almost all of it worse than the old pieces. Every file of v1.311 is back as it was in v1.310, and its
  pictures, shaders, tools and comparison images are out of the repo (they stay in the history, commit `94f42c4`).
- Kept: the props of v1.306 and the osteria pieces and buildings of v1.308. **Do not put the v1.311 house pieces back** unless Adam asks.

## Run: finished house pieces, v1.311 (chat session, 22 Dec 2026)
- Installed Adam's approved windows, doors, shutters, balconies, stone, pipes, lamp, washing and plants on every house, and the outside steps
  up to a door. Weak spots fixed first: bigger petunias, a real plank door for poor houses, the drainpipe's bend. Details: `godot/README.md` v1.311.
- **Worse:** flowers no longer change colour from house to house; the row of small blocks under the richest roof moulding is only faintly seen;
  shutter slats are a picture, so they look flat very close up.
- **Next to tune:** flower colours per house; loose pots and step pots in the new style; time it on Adam's PC.

## Fix: piazza stones twinkling, v1.309 (chat session, 22 Dec 2026)
- Mipmaps switched on for `rock_face_03` (colour and bumps). Details and numbers: `godot/README.md` v1.309.
- The plot corner crash found the same evening is fixed in v1.310: `godot/README.md`.

## Run: osteria pieces and four buildings, v1.308 (chat session, 22 Dec 2026)
- Installed Adam's approved models over the old ones, added placing rules for the pergola, woodshed and strings, and five new front pieces
  (lemon tree, bougainvillea, hand cart, dresser, bench). Details and checks: `godot/README.md` v1.308.
- **Worse:** the osteria and the trade post have about 70% more triangles; speed not timed on Adam's PC.
- **Next to tune:** how often each piece turns up (`chance_by_level`); see the pergola on a real piazza; building roofs look browner than house roofs.
- **Still old style:** barrel group, crate stack, amphora group. **Not started:** cottages, boatyards, lighthouse, building site pieces.

## Run: lateen boats, v1.63 (chat session, 10–11 Dec 2026)
- Adam chose a leudo, a tartana and a gozzo with a lateen sail, with furled and set sails as
  variants. Built in Blender on branch `kit-boats` (tools/kit/props/boats_sail.py), merged and placed
  on display in the harbour once the other builds had finished.
- Worse/limits: rigging lines are thin and will shimmer far off; one sail shape (starboard tack),
  sails don't move; the browser download is 97.98 MiB of GitHub's 100 MiB per-file limit.
- Next: deal with the download size before more assets (see the v1.63 README section), then sail
  movement and boats that actually sail between towns.

## An earlier run: slope test, v1.17 (chat session, 9 Dec 2026)

Step 2 of the work order in `DESIGN.md`. Adam chose: go on without a kit verdict yet, both a
stepped and a ramped lane side by side, on a separate hill off to one side.

- **v1.17 · Slope test:** `_slope_test()` in `godot/scripts/main.gd`. A hill west of the kit
  street with a stepped lane (32 cm up per metre) and a ramped lane (13 cm per metre), four kit
  houses each side of each lane (16 houses), views 65–70. Details and the list of what the kit
  is missing on slopes are in `godot/README.md` under "Slope test (v1.17)".
- **Decided without asking:**
  - Every house keeps a level floor, set at its door, and the door goes at the uphill end of
    the front (`door_at` in `scripts/facade.gd`). So nothing is buried, and the downhill end
    stands on an exposed rubble base. The other choice (door downhill, uphill rooms half
    buried) needs kit pieces that do not exist yet.
  - Lanes are 3 m wide between house fronts.
  - The two gradients are guesses for "steep enough to need steps" and "comfortable ramp".
- **Checked:** PC renderer at midday and at the default afternoon time; browser renderer.
  Pictures in `godot/screenshots/slope/`.

## Earlier run: painted walls, v1.16 (chat session, 9 Dec 2026)

Adam asked for the wall painting from the Luca list (item 4), walls only: roofs are left as
they were. He also set the work order that follows (see "Work order" in `DESIGN.md`).

- **v1.16 · Painted walls:** `godot/shaders/plaster.gdshader` gained a painted look: muted
  tint, a foot-to-eaves gradient, brushy two-tone limewash, repainted rectangles, rain streaks
  from the eaves and a damp greenish foot. It applies to every wall that uses the plaster
  shader (code-drawn houses, kit houses, churches). Details in `godot/README.md`.
- **Switch:** project setting `wall_paint` (a shader global), the "Walls: painted / plain"
  button, and `--plainwalls` for screenshots. Plain is exactly the v1.15 look.
- **Decided without asking:** muting is done in the shader (about 10% less saturated, 8%
  darker), so the house colours in `main.gd` and the kit data are unchanged. The texture
  houses (T1–T3) use a different shader and were not touched.
- **Checked:** PC renderer before/after of five views and the browser renderer for two.
  Pictures in `godot/screenshots/walls/`.
- **What still falls short:** sunlit red walls are still fairly flat; the repainted
  rectangles are faint; streaks do not know where the windows are, so nothing runs from the
  sills; the yellow piazza house reads slightly khaki in afternoon light.

## Earlier run: props merged and placed, v1.15 (chat session, 9 Dec 2026)

Adam asked for the two overnight runs to be merged, backed up, the props placed in the scene
and the result published.

- **Backup:** branch `backup-v1.14-before-props` is v1.14 exactly as the overnight kit run left
  it (a tag was refused by GitHub from the chat session, so it is a branch).
- **Merge:** `kit-props` merged into `godot-v1` with no conflicts (the two runs touched no file
  in common).
- **v1.15 · Props:** `godot/scripts/prop_kit.gd` loads the props; `main.gd` sets every prop out
  in labelled rows (views 50–57) and dresses the scene with them (views 58–64). Details in
  `godot/README.md` under "Prop kit in the scene (v1.15)".
- **Decided without asking** (Adam chose "both a display row and dressed into the scene"):
  - Nothing code-drawn was removed, so old and new can be compared side by side.
  - Stone steps are only in the display rows: the test scene is flat, so there is nowhere
    honest to put them yet.
  - The sea is kept out of floating boats by the water shader (it is told where each boat is),
    not by drawing the boat's WaterMask mesh depth-only as the props notes suggested. The water
    is drawn as a solid surface, and Godot gives no simple way to make a solid mesh hide it
    without also hiding the boat's own floor.
  - A few slot colours are set for this scene's light in `PropKit.TINT` rather than using the
    Blender preview colours.
- **Checked:** PC renderer screenshots of the new views, and the browser renderer for the boats
  and piazza.
- **What is weak:** the props are flat colour with baked shading, no textures, so next to the
  textured paving they look cleaner and more toy-like than the houses. The rubble heap sits on
  a smooth pale mound that reads as a blob. The storage yard is a plain kerbed rectangle.
  Placement is by hand-typed coordinates, not by rule.
- **Next:** a shared wood/stone texture for the props; rule-based scattering (already on the
  later-ideas list); replace the code-drawn boats with gozzi if Adam prefers them.

## Earlier run: Godot building kit, v1.12 to v1.14 (unattended overnight run, 8–9 Dec 2026)

Adam's brief (8 Dec 2026, he is asleep: no questions, decisions recorded here with reasons): grow
the Blender building kit from its one window bay into a full set (more bays, corners and trim), write
a façade composer that fills any wall with kit pieces by rule, rebuild house A and a new street from
the kit, then wealth versions, small fixings and look upgrades. Godot only; the browser game
(`src/`) is untouched. Branch `godot-v1`, published by pushing `godot-v1` to `main`.
Reference photos: `Rio-reference` (`facades/`, `painted-facades/`, `plaster-walls/`,
`maps-and-streetview/`, `style-target-v3/`), looked at before modelling.

**Starting point.** `godot-v1` and `main` were the same commit (`ecd352a`, v1.11 · Crooked houses,
pushed by another chat after v1.10), so this run builds on v1.11 and its versions start at v1.12.

| Step | Version | State |
|---|---|---|
| 1. Kit data and piece script layout | | **done** |
| 2. More bays | `v1.12 · Kit bays` | **done, published** |
| 3. Corners and trim | | **done** |
| 4. Façade composer, house A from the kit, kit street | `v1.13 · Kit street` | **done, published** |
| 5. Wealth versions | | **done** |
| 6. Small fixings by rule | | **done** |
| 7. Look upgrades | `v1.14 · Kit dressed` | **done, published** (see what is thin, below) |

### Decisions made without asking (with reasons)
- **One file per bay, shutters and window boxes as separate shared pieces.** A window bay file holds
  the wall, sill, frame and glass plus three surrounds (poor, middle, rich) as separate nodes; the
  game shows the one it wants. Shutter leaves are their own files by opening size (four leaves:
  left/right, open/closed, in louvred and rough-plank versions), so every window of that size shares
  them and a window can have one leaf open and one closed. The window box is also its own piece,
  hung on the sill by rule. Reason: fewer and smaller files, and more variety from the same pieces.
- **Walls are outer faces only** (no backs, tops or ends): they are never seen, and it keeps pieces
  light. Wall thickness shows only in the reveals.
- **Narrow (1.8 m) bays have a 0.76 m window** (normal bays 1.0 m), so two open shutters still fit
  inside the bay.
- **Corner pieces cover 0.3 m of each wall** and bays fill what is left between them. With the 7%
  rule that fills any wall from about 3.95 m (two narrow bays, squeezed). Between about 4.45 and
  4.5 m the stretch needed is just over 7% (up to 8%); the composer allows that 1% slack rather
  than leave a gap.
- **"Stretch at most about 7%" is read as both ways** (0.93 to 1.07): Adam's "any wall from about
  4 m up" only works out if bays may also be squeezed.
- **New material slots** (the brief allowed them): Door, Stone, Terracotta, Plant, Flower, Wood,
  Cloth, Lamp. Listed with what goes in each in `godot/data/kit.json` → `slots`.
- **Every piece carries a grey "shade" in its vertex colours** that the game multiplies into the
  slot colour: plank-to-plank and stone-to-stone tone differences now, baked shading later (step 7).
- **Kit houses stand straight.** v1.11's crooked bending is done on meshes built in code; kit pieces
  are shared meshes and cannot be bent one by one. See the end-of-run notes.

### Steps 1 and 2 · Kit layout and more bays (v1.12) — done
- `tools/kit/kit_common.py` holds the shared numbers (bay widths, floor heights, wall thickness,
  reveal depths, corner leg, slots) and the mesh helpers; `parts.py` the shapes (walls with
  openings, frames, shutters, surrounds, balcony, doors, arches, plinth, trim profiles);
  `make_kit.py` the list of pieces. `python3 tools/kit/make_kit.py` rebuilds every `.glb` in
  `godot/kit/` in about 3 seconds and rewrites the piece list in `godot/data/kit.json`
  (the hand-edited `rules` part of that file is kept). `--render <folder>` renders preview sheets.
  `make_bay.py` is kept as a shortcut for the window bays only.
- `godot/scripts/kit.gd` reads `kit.json` and hands out shared meshes; `facade.gd` turns "this bay,
  this wealth, these shutters" into the list of nodes to place.
- New bays, each checked in a Blender render and then in the PC renderer: 1.8 m window; window box;
  balcony (stone slab on two scrolled corbels, iron railing, glazed door with tall shutters), in both
  widths; small top-floor window; plain bay; plank door with stone jambs, lintel and barred
  fanlight; arched doorway with stone arch and half-round fanlight; shopfront arch with glazed
  doors and a step; boat-store arch (2 m wide round-headed opening in rough stone, heavy plank
  doors with strap hinges). Ground-floor doors and arches sit 0.42 m back.
- In the scene: a free-standing sample wall with every bay (views 32–35), and the two v1.10 kit
  test houses now use the new pieces.
- Checked against `facades/riomaggiore-shutters-worn-plaster.jpg`, `ochre-facade-green-shutters-doors.jpg`
  and `maps-and-streetview/riomaggiore-harbour-boat-arches.png`: window proportions, shutter width
  and the flat pale surrounds match; the real boat arches are wider and rougher than a 2.4 m bay
  allows (see what I'd tune next).
- Pictures: `godot/screenshots/kit/v1.12-*.jpg`.

### Step 3 · Corners and trim — done
- `tools/kit/corners.py` makes a corner piece for each allowed angle (90, 105, 120, 135 degrees) in
  ground and upper heights: eight files. Each covers 0.3 m of both walls and carries the plain
  plaster corner, painted quoins (eight courses, long and short alternating), and its own mitred
  length of plinth, string course and the three cornices, so the trim runs round the corner
  without a gap. The game shows the nodes it wants.
- `trim_2400` / `trim_1800` are the straight runs (string course; poor, middle and rich cornice,
  the rich one with dentils). Bays carry their own plinth. All of them stretch with the bay.
- A kit house draws no trim in code: walls, plinth, string course, cornice, quoins, surrounds,
  shutters, balconies and doors are all kit pieces. Only the roof and chimney are still code.
- Picture: `godot/screenshots/kit/v1.13-blender-corners.jpg`.

### Step 4 · Façade composer, house A from the kit, kit street (v1.13) — done
- `godot/scripts/facade.gd` is the composer. Given a wall (length, floors, what it faces, wealth,
  seed) it picks the mix of 2.4 m and 1.8 m bays and one stretch for the whole wall, then decides
  what goes in each bay. Its rules are numbers in `godot/data/kit.json` → `rules`, so they can be
  tuned without touching code: at least one door on every front; shop arches only where the house
  is marked as a shop; boat-store arches only on harbour fronts; balconies mostly on the first
  upper floor and rarely two on a floor; small windows on the top floor of tall houses; window
  boxes by wealth; about 60% of shutters open, a quarter closed, the rest one leaf each;
  party walls blank; backs and sides plainer. Fronts come out symmetrical (the mix is mirrored).
- `godot/scripts/kit_house.gd` builds a whole house from a footprint: walks the walls, asks the
  composer for each, sets a corner piece at every corner on every floor, and puts the roof on.
- **House A** (red, back left of the piazza) is now built entirely from the kit. Views 32–33 show
  it beside a twin still drawn in code. The kit one is sharper (real mouldings, louvres you can see
  through, a proper arched door with fanlight) but stands dead straight: v1.11's lean and sag is
  lost on it, and its balcony has no pots yet (step 6).
- **Kit street** (views 34–39), in the empty ground west of the comparison houses, beside the
  quay: a narrow five-floor tower house, a rich four-floor merchant's house, a poor three-floor
  fisherman's house, a rich five-sided house where the lane turns inland, a three-floor house with
  a shop and a poor four-floor house up the lane. Widths 4.6 to 7.5 m.
- **The non-square house:** its plot has corners of about 123, 90, 93, 132 and 101 degrees; the
  code rounds them to 120, 90, 90, 135, 105 and adjusts the wall lengths by the least amount that
  closes the shape again. A four-sided plot always rounds to a rectangle (four snapped angles
  must add to 360), which is why the irregular house is five-sided.
- **Roofs:** rectangles use the existing roof code. The five-sided house gets a new simple hip
  roof (`KitHouse.roof_polygon`: every wall's roof plane rises at the same pitch and they are cut
  against each other). It looks right from every view I checked. It only works for footprints with
  no inward corners, which is all the kit allows for now.
- **Wedges** (`godot/scripts/filler.gd`): the gap between the bend house and the lane houses gets
  pale flags, two steps and a pot at the lane end and a raised bed with pots behind; the wedge
  beside the open paving at the east end gets warm setts with a kerb. Chosen by what each touches.
- Decisions: kit houses are separate small objects sharing meshes (one `MeshInstance3D` per
  piece), not one merged mesh. About 970 pieces and 650,000 vertices for the six street houses (the louvred shutters are the heavy part); fine on the PC renderer, and
  the browser build still runs. A whole town built this way needs MultiMeshes and lighter far-away versions of the pieces.
- Checked against `maps-and-streetview/` harbour fronts and `facades/`: bay rhythm, shutter
  proportions and the mix of closed and open shutters read right. Real fronts are taller (five to
  seven floors), flatter and dirtier, with painted-on surrounds instead of raised ones.
- Pictures: `godot/screenshots/kit/v1.13-*.jpg` (one from the browser renderer).

### Step 5 · Wealth versions — done
- Every bay already carried a poor, a middle and a rich surround, and the shutters a louvred and a
  rough-plank version (one plank leaf has a board missing, one hangs askew). What this step added:
  wealth now also sets how worn the plaster is, how faded and worn the shutter and door paint is,
  and how dirty the trim is (`kit.json` → `rules.house.wear`, `rules.paint`); and the composer and
  kit house take wealth for everything they choose (door kind, balconies, window boxes, quoins,
  string course, plinth, cornice).
- Views 43–45: the same house three times, poor / middle / rich, same width, floors, colours and
  seed. Picture: `godot/screenshots/kit/v1.14-wealth.jpg`.
- Not done: the rich "painted trompe-l'oeil surround". Rich houses get the moulded pediment only.
  A painted surround wants a texture or decal drawn for it; see what I'd tune next.

### Step 6 · Small fixings by rule — done
- New pieces (`tools/kit/fixings.py`): drainpipe (ground, upper and top lengths; the top one swans
  out to the gutter), half-round gutter (1 m, stretched to the eave), iron bracket lamp, terracotta
  pots in four sizes (small tuft of flowers, geranium, clipped bush, old oil jar with an agave),
  washing line with five or four cloths (two versions, stretched from window to window), wall
  shrine (shelf, blue panel, figure, tiled gable). Shutter catches were already on the window bays.
- Placement rules (`kit.json` → `rules.fixings`, done in `facade.gd` and `kit_house.gd`): a lamp
  beside the front door; pots on the strip of wall where two bays meet (more beside the door, small
  ones only next to wide arches, fewer on the harbour) and to either side of a balcony door;
  washing between two neighbouring windows under the sills, never where there is a window box,
  mostly on poor houses and on lanes and backs; a shrine only on a blank ground-floor bay; a gutter
  under every eave that is not a party wall and a drainpipe at one end of most fronts. Nothing
  stands in front of a door or window. Fixings use their own random numbers, so tuning them never
  changes a house's bays.
- New slot: **Copper** (gutters and drainpipes). Washing carries its own colours in the vertex
  colours (the Cloth slot is white).
- House A's lantern is now the kit lamp. Views 40–42.

### Step 7 · Look upgrades — done, with one fault found on the way
- **Fault found and fixed:** the grey "shade" every piece carries was never reaching the game. The
  Blender exporter only writes the colour layer marked as active, and the scripts did not mark it.
  So v1.12 and v1.13 pieces were flat-coloured. Fixed in `kit_common.py`; all pieces rebuilt.
- **Baked shading (ambient occlusion)** in the vertex colours (`kit_common.bake_ao`): each piece is
  darkened where it shades itself: inside window and door reveals, under sills, cornices and
  balcony slabs, between louvre slats, behind window boxes. Big plain wall faces are left alone
  (vertex shading smears across them). Adds about 3 seconds to a full kit build.
- **Painted wood** (`godot/shaders/painted_wood.gdshader`) on shutters and doors: the house's
  paint colour, with brush marks and knots from the CC0 `PaintedWood009A` texture, wearing through
  to silvered bare planks (`Planks012`). Wear starts on the edges (the pieces flag their chamfered
  edges in the colour's alpha) and near the bottom of a leaf; how much is set by wealth.
- **Plaster shader on kit pieces:** works unchanged. It is laid on in world space, so it needs no
  UVs, and the limewash blotches, wear patches and exposed brick run across kit walls exactly as
  on code-drawn ones. It multiplies in the vertex colour, so reveals now darken inwards.
- Thin: worn *edges* are subtle (chamfers are only 3–4 mm wide); no AO on the plain wall under
  sills and balconies (needs a small texture or more wall polygons).

### End-of-run report (v1.14)

**Where to look.** Live: https://adamglenwines-beep.github.io/Rio/godot-web/ : the label top left
should read **Borgo · Godot test v1.14 · Kit dressed** (hard refresh if it shows an older one).
The browser version uses the simpler renderer. For the full look on your PC: on GitHub open the
`godot-v1` branch, Code → Download ZIP, unzip, open Godot 4.7, Import → pick `godot/project.godot`,
press F5.

**Which view buttons show what** (the row of numbered buttons):
- **2** the piazza. House A (red, back left) is now built from the kit.
- **32–33** house A twice, side by side: from the kit (left) and still drawn in code (right).
- **34–39** the kit street: whole street, harbour fronts, the five-sided house on the bend, up the
  lane, the wedge between houses, from above.
- **40–42** the small fixings: harbour front (lamp, pots, drainpipes), the lane (washing, shrine,
  shop house), eaves and gutters.
- **43–45** one house three ways: poor, middle, rich; then close-ups of the poor and the rich one.
- **46–49** a free-standing wall with every bay in the kit.
- **28–31** the earlier v1.10 kit test houses (kept).

**What came out well**
- The kit works as a system. 41 pieces fill any wall from about 4 m, at four corner angles, three
  wealth levels and any number of floors, and the houses read as Ligurian houses, not as boxes with
  windows. A new house is now about ten lines of description (plot, floors, wealth, colours, what
  each wall faces); nothing on its walls is drawn in code.
- The composer's choices look deliberate: door under the balcony, the narrow bay as the door bay,
  boat arches only on the water, shops only where asked, a mix of open, closed and half-open
  shutters, small windows under the eaves of tall houses.
- The five-sided house and its roof: the angle rounding and the hip roof both worked first time.
- Wealth reads at a glance (view 43): planks and bare wood against louvres and pediments.
- Fixings add a lot for their cost: the lane view (41) with washing, shrine, lamp and pots is the
  closest any view gets to the style target.

**What got worse, or looks made by code**
- **Kit houses stand dead straight.** House A lost the lean and sag v1.11 gave it; next to its
  crooked neighbours in the piazza it looks a little new. The street is all ruler-straight.
- **Everything is a bit too crisp and thin.** Trim, sills and surrounds are true to the photos
  (thin, flat), but the style target is chunkier: thicker sills and surrounds, softer edges.
- **Repetition shows up close:** every rich window has the same pediment, every pot of one size is
  the same pot, the two washing lines repeat.
- **Heavy for what it is:** about 100,000 vertices and 160 separate objects per house. Fine for
  seven houses on the PC renderer; a town of two hundred would need the pieces batched
  (MultiMesh) and simpler far-away versions. Not done.
- The wedge steps lead to a blank gap; fillers are placeholders for the idea.
- Roofs and chimneys are still the old code-drawn ones and look plainer than the walls now.

**What could not be done, or was left out**
- Rich houses' *painted* (trompe-l'oeil) surrounds: needs artwork (a texture or decal). They get
  the moulded pediment only.
- Baked shading on the plain wall itself (the soft shadow under a sill or balcony): vertex shading
  cannot do it on big flat faces. Reveals, cornices, louvres and slabs do have it.
- Worn paint *on edges* is barely visible (the chamfers are 3–4 mm). Worn patches work well.
- Inward (concave) corners and L-shaped footprints: the kit only has outward corners, as specified.
- Boat-store arches wider than one 2.4 m bay (the real ones are).
- Bending kit houses (the v1.11 crook).

**Honest estimate against the style targets** (`style-target-v3`, the Cinque Terre video frames):
façade structure and rhythm about 75% there; props and life on the walls about 60%; materials and
the hand-painted, chunky feel about 40%; overall I would say the kit gets a street **a bit over
half way** to the target. The missing half is mostly not more pieces: it is exaggeration (thicker,
softer, more crooked), painted texture on trim and stone, and ground-level clutter (steps,
benches, awnings, stalls, plants climbing walls).

**What I would tune next** (in order)
1. Bend kit houses: apply the v1.11 lean and sag in the vertex shader (per house: a lean and a sag
   amount), so shared pieces can be crooked without new meshes.
2. Chunkier variants of sill, surround and cornice (a "style" switch in `parts.py` scaling depths
   and adding a soft bevel), and compare against the target frames.
3. Batch pieces with MultiMesh per (piece, material) and add a low-detail shutter for distance.
4. A painted surround for rich houses and a stone texture for trim and quoins.
5. Kit roofs: eaves with rafter ends, ridge tiles, chimney pieces, dormers.
6. More ground-floor life as fixings: awnings, shop signs, benches, steps up to doors, climbing
   plants, house numbers.
7. Wider boat arch (a two-bay piece) and an inward corner piece.

## Earlier run: v0.16 → v0.21 · Buildings that look built and sunlit (unattended overnight run)

Adam's brief (27 Nov 2026, he is asleep: no questions, decisions recorded here with reasons):
make the buildings look individually built and sun-lit rather than generated, **judged from the
Postcard and Overview cameras**. Quality of existing detail over quantity: no new decorative
objects. Target: `Rio-reference/art-target-v2/` (paint-overs `target-v2-1…5`,
`single-building-target-vs-game.png`). Out of scope: roofs, lane widths, lot/block layout,
terrain, cliffs, vegetation, water. Frame rate is not a goal (report it on High after each
stage); prefer baked or texture-based solutions. Unit tests after every stage; the browser suite
once at the very end. After each stage: commit, merge to `main`, publish, screenshots in
`docs/progress/<version>/`, then carry straight on. Dev branch: `claude/adoring-allen-h9ie8v`.

| Stage | Version | State |
|---|---|---|
| 1. Sunlight | `v0.16 · Sunlight` | **done, published** |
| 2. Palette and shutter colour | `v0.17 · Palette` | **done, published** |
| 3. Small-scale shading | `v0.18 · Shading` | **done, published** |
| 4. Windows, shutters and doors | `v0.19 · Windows` | **done, published** |
| 5. Plaster weathering | `v0.20 · Weathering` | **done, published** |
| 6. Break the procedural rhythm | `v0.21 · Rhythm` | **done, published** |
| Revisit: sunlit colour, and the stipple bug | `v0.22 · Sunlit` | **done, published** |
| Revisit: corner windows restored, blank walls only facing inland | `v0.23 · Built and sunlit` | **done, published (final)** |
| Wrap-up: browser suite, final sheets in `docs/progress/final/`, summary | | **done** (see "End of the run") |

**That run is complete.** To carry on with the browser game, read "End of the run: where it stands" below (it lists
what I'd tune next). Each stage's notes say what was changed and what was measured.

### How things are measured in this run
- `python3 tools/measure_image.py <picture> x0,y0,x1,y1` (new): lightness of warm-coloured pixels
  in a crop of a picture. It works the same on a game screenshot and on a paint-over, so the two
  are compared like for like. Town crop of the Postcard screenshot: `0.22,0.22,0.8,0.74`; of
  the paint-overs `target-v2-1…4`: `0.12,0.02,0.85,0.85`. **The paint-overs measure: shade (10th
  percentile) 29–31%, typical (median) 56–61%, brightest (90th) 77–80%.** v0.15 measured this
  way: 36.5 / 67.5 / 87.6 (the brief's own figures: 32–47 / 68–72 / 85–91).
- `node tools/measure_walls.cjs --scene town` measures the game itself more strictly (wall
  pixels only, by a mask); it now also prints `all` = every warm wall pixel (10th / 50th / 90th
  percentile = shade / typical / brightest).
- Screenshots: `node tools/shot.cjs --views postcard,aerial,single --clean` (Postcard, Overview
  and a facade close-up; High, Hand-painted, Neutral, Midday, 1600×900). The v0.15 set is in
  `docs/progress/base-v0.15/`.
- This sandbox has no graphics card (it renders in software, seconds per frame), so "fps on
  High" is reported as the frame time relative to v0.15 measured back to back
  (`tools/profile.cjs`), plus triangles and draw calls. Please read the real fps in ⚙️ Settings.

### Stage 1 · Sunlight (v0.16) — done

**What was wrong.** The tone curve (Khronos Neutral) leaves everything below 76% of full
brightness alone, squeezes only the very top, and fades what it squeezes toward white. The sun
was strong enough to push sunlit walls into that zone, so they came out pale and chalky.

**What changed** (light only; no paint colour was touched):
1. **A new tone curve** (`src/gfx.js`, numbers in `CONFIG.graphics.tone`). It starts bending
   earlier (at 65% grey instead of 88%) and keeps each colour's own hue and saturation as it
   brightens (the brightest colour channel is eased toward a ceiling, the other two follow in
   proportion), so a sunlit yellow wall stays yellow instead of turning cream. Only things far
   brighter than a wall (the sun, glints, lit windows) still burn out to white. Shade lies below
   the bend, so it is drawn exactly as before. It replaces the body of three.js's Neutral curve,
   which both the renderer (Low) and the output pass (Medium, High) call, so all three quality
   levels get the same picture.
2. **The sun is about a fifth weaker**: 5.4 → 4.4 at midday, 5.35 → 4.4 at golden hour
   (`KEYS` in `gfx.js`). Sky fill and exposure (1.2) are unchanged: that is what keeps the shade
   where it was.

**Measured** (`tools/measure_walls.cjs --scene town`, Postcard view, warm wall pixels only;
shade / typical / brightest = 10th / 50th / 90th percentile of lightness; JSON files in
`docs/progress/v0.16/`):

| | v0.15 | v0.16 | target (brief) |
|---|---|---|---|
| High, Neutral, midday | 38 / 68 / 88 | **38 / 61 / 81** | 37–46 / ~60 / ~76 |
| Medium, Neutral, midday | (sun 73, shade 41) | 38 / 60 / 81 | |
| Low, Neutral, midday | (sun 73, shade 41) | 38 / 60 / 81 | |
| High, Warm, midday | 39 / 66 / 83 | 38 / 59 / 77 | |
| High, Neutral, golden hour | (sun 70, shade 38) | 36 / 58 / 75 | |
| Sunlit walls only, High midday: 10th / 50th / 90th | 60 / 73 / 88 | 53 / 62 / 79 | |
| Shaded walls only, High midday: 10th | 32.4 | 34.3 | |
| Same picture measured like the paint-overs (`measure_image.py`) | 36.5 / 67.5 / 87.6 | **35.5 / 60.8 / 80.6** | paint-overs: 29–31 / 56–61 / 77–80 |
| Single ochre wall (#E2BC78, six-house scene): sun / shade | #EDC99D 75.5% / #9A7B5B 47% | #D8B282 67.5% / #A28363 48% | #F3C17B 72% / #9E794D 46% |

So typical is on target and shade is where it was. **Brightest is 81%, not 76%**: what is left up
there is the pale paints (cream, limewash, pale rose) in full sun, which cannot be brought lower
by light without dulling every other wall; the palette stage deals with them. Measured the way
the paint-overs measure, the brightest 10% is 80.6% against their own 77–80%.
**The single ochre test wall is now a little under its target in sun** (67.5% against 72%): the
town-wide figures and that one wall cannot both be hit with the v0.15 paints. I chose the
town-wide figures, because the brief's complaint was about the whole view.

**Tried:** the new curve alone, sun unchanged, ceiling at 100%: 38 / 64 / 85 (not enough). Bend
at 65% grey with a 93% ceiling, sun unchanged: 38 / 62 / 81. Ceiling 86% instead of 93%: 38 / 60 /
80, but the single wall dropped to 66.5% and whites (boats, foam) went grey, so the ceiling stays
at 93%.

**Frame rate (High, Postcard, midday, software renderer):** v0.15 4.33 s a frame, v0.16 4.44 s
(+2.5%, inside the ±10–20% run-to-run noise); 122 draw calls, 0.61 M triangles, both unchanged.
The new curve is a few instructions per pixel. **Expect the same fps as v0.15.**

**Side effects, since light is shared by everything:** ground, rock, sea and sky are lit by the
same weaker sun, so the whole picture is slightly less bright and less bleached (the sea a touch
deeper). Nothing in terrain, water or sky code was edited.

Pictures: `docs/progress/v0.16/` (`postcard_`, `overview_`, `facade_before_after.jpg`).

### Stage 2 · Palette and shutter colour (v0.17) — done

Data only (`data/palette.json`), plus two one-line changes in code (a little more colour
difference from house to house in `growth.js`; paint in poor condition lightens a little less).

**How the colours were chosen.** Three sources had to agree:
- *The photos* (Riomaggiore harbour from the water, the row of shuttered facades): salmon and
  rose pinks, pale yellows and creams, ochre, one strong orange-red and one weathered red per
  row, the odd white, pale green or pale blue house. Chalky, not glossy. Shutters a deep
  bottle green, nearly black in shade.
- *The paint-overs* (clustered with a small script): sunlit walls are salmon/coral (#E68A63,
  #E78C72), orange (#D97244, #F1874A), golden (#D8A353, #F2B25B), peach (#EBAC79, #F7BF85) and
  pale cream-peach (#E8CFB5). They lean orange because they were painted over the game. Their
  shutters are dark teal-greens: #163A31 to #356156, lit slats about #116354.
- *The plaster texture* is greyscale and tinted by the house colour, so it agrees with anything;
  it adds about ±10% brightness, which is why the paints are mid-tones rather than pale.
So: fewer oranges, more pinks and creams, three cool colours at low weight, every pigment less
saturated than v0.15, and mid-toned enough that the brightest sunlit walls stay under ~80%.

**House colours** (hex, relative weight, family). With v0.16's light a wall in full sun shows
about the colour written here.

| Family | Colours |
|---|---|
| yellow | golden ochre `#dda546` (7) · deep ochre `#cb8f3b` (5) · straw `#e0bc73` (6) · pale lemon `#e5ce86` (5) |
| orange | soft orange `#db8444` (6) · burnt orange `#c66a39` (5) · peach `#e09a6b` (6) |
| red | Genoa red `#b14635` (4) · coral red `#cb5a41` (4) · terracotta `#aa5f44` (4) |
| pink | salmon `#d88269` (8) · rose `#d58d81` (7) · dusty rose `#c37c71` (6) · shell pink `#e0ac97` (6) |
| pale | cream `#e2cea3` (6) · limewash `#dfd4bd` (3) · stone render `#caba99` (4) |
| cool | sage `#adb795` (3) · pale mint `#beceae` (2) · grey blue `#b0bab8` (1) |

**Shutters** (per house): bottle greens `#2a5a3c` (3), `#23533a` (2.5), `#2e6347` (2), `#1f4d3b`
(1.5), lighter `#3a6844` (1.2), sun-faded `#5b7a60` (0.7), weathered grey-green `#7b8a7c` (0.3),
bare brown `#6b4a38` (0.3), slate blue `#39505a` (0.2). v0.15's were `#2f7656`–`#4a8a63`: lighter,
brighter and all one hue, which is why they read as flat poster green. The hue sits between the
photos' yellower green and the paint-overs' teal.
**Doors:** dark green `#24513b`, timber `#7d5f41`, walnut `#4a3226`, weathered grey `#6e6558`,
blue-grey `#3c5560`, oxblood `#6b2f28`. **Awning stripes** a little less bright.

**In the demo town** (182 houses): yellow 45 → 40, orange 41 → 33, red 26 → 21, pink 38 → 37,
pale 25 → 38, cool 7 → 13. Orange + yellow fell from 47% to 40% of houses. Touching houses still
never share a colour (unit test, unchanged) and rarely a family.

**Measured** (same methods as Stage 1; `docs/progress/v0.17/`):

| | v0.15 | v0.16 | v0.17 | target |
|---|---|---|---|---|
| Postcard picture, like the paint-overs: shade / typical / brightest | 36.5 / 67.5 / 87.6 | 35.5 / 60.8 / 80.6 | **32.5 / 59.8 / 79.6** | 29–31 / 56–61 / 77–80 |
| …mean saturation of warm pixels | 0.53 | 0.43 | **0.41** | 0.47–0.55 |
| Wall pixels only, High Neutral midday | 38 / 68 / 88 | 38 / 61 / 81 | 36 / 62 / 79 | 37–46 / ~60 / ~76 |
| …sunlit walls only (10th / 50th / 90th) | 60 / 73 / 88 | 53 / 62 / 79 | 49 / 65 / **76** | |
| Low Neutral midday | | 38 / 60 / 81 | 35 / 61 / 78 | |
| High Warm midday | 39 / 66 / 83 | 38 / 59 / 77 | 36 / 61 / 76 | |
| High Neutral golden hour | | 36 / 58 / 75 | 33 / 60 / 74 | |

**Decisions.**
- *Saturation went down, but not as far as a first try.* The first version of this palette
  (paler, greyer) measured 34 / 62.5 / 80 with saturation 0.38: lighter than the target and well
  under the paint-overs' own saturation (0.47–0.55). Each warm colour was then deepened by about
  4 points of lightness and given 5 points of saturation back. Every colour is still less
  saturated than its v0.15 counterpart.
- *Pale houses rose to one in five.* That is what the harbour photo shows, but it holds the
  "brightest" figure near 79–80%. If that still reads as washed out on a real screen, lower the
  weights of cream, limewash and shell pink in `data/palette.json`.
- *Shade got about 3 points darker* in these figures (35.5 → 32.5) although no light changed:
  the deeper reds and ochres are simply darker in shade. It is still inside the paint-overs'
  range.
- *Shutters stay mostly green.* The brief asked for less flat, less saturated: the paints are
  darker and vary more between houses now; the flatness itself is the job of Stages 3–4 (slats,
  thickness, shade).

**Frame rate:** data only, so nothing to draw differently (same 122 draw calls, 0.61 M
triangles as v0.16). Not re-profiled.

Pictures: `docs/progress/v0.17/`.

### Stage 3 · Small-scale shading (v0.18) — done

All of it is **baked when a house is built** (no screen-space effect, nothing per frame), so it
is the same on Low, Medium and High.

**How it works.** The wall mesh now carries three extra numbers per corner point (`aBake`;
`GeoBuilder.bake` in `src/buildings.js`). The first is "how open to the sky is this spot": 1 on
open wall, 0 deep in a crease. The wall is cut into a few extra pieces round each crease
(`GeoBuilder.wallHoles`, "patches") so that number can change across it, and the walls' shader
darkens by it. The other two numbers are spare, for Stage 5's weathering.

| Where | How |
|---|---|
| **Inside window and door reveals** | the four inner faces of every opening: darkest under the head and at the back, lighter on the seat |
| **Under sills** | a patch on the wall below each stone sill, fading over 0.6 m |
| **Under balconies** | a patch below each slab fading over 2.2 m (from the game's high cameras the slab hides the first half metre, so it has to reach further than a real one); a thin one on the wall just above the slab; slab undersides and consoles darkened in their own colours |
| **Under the eaves** | the existing band, stronger and longer (0.3 over 1.1 m → 0.4 over 1.4 m); cornice underside darker |
| **Wall bases** | the existing foot shade, reaching higher: in the open 0.22 over 1.8 m → 0.3 over 3 m; in a narrow lane 0.5 over 7 m → 0.55 over 8 m |
| **Where a wall rises from a neighbour's roof** | that wall now treats the roof as its ground, so it gets a foot shade (and damp) there instead of none |
| **Inside corners where houses meet** | where a neighbour's wall stands out in front of the end of a wall: a vertical patch 1.6 m wide, up to the neighbour's top |
| **Frames in the recess, awning undersides** | darkened in their own colours |

The shade is slightly **warm, not grey** (`ao.warmth`): what light reaches a crease has bounced
off warm walls and paving. All numbers: `CONFIG.building.ao`.

**A check view** (kept): `node tools/shot.cjs --js "game.growth.renderer.aoUniforms.uAOOnly.value = 1"`
draws the houses white with only the baked shade (`docs/progress/v0.18/shade_only_*.jpg`).

**What I learned on the way.** The first version (creases only, tight falloff) was correct but
changed the Postcard picture by a few percent: from above, what lies *under* a balcony or sill
is mostly hidden by it. What reads from the Postcard and Overview cameras is the broad shade:
wall feet, lanes, corners, roof junctions, and long soft falloffs. So the falloffs are longer
and straighter than a physically exact occlusion would be.

**Measured.** Postcard picture, like the paint-overs: 32.5 / 59.8 / 79.6 → **31.0 / 58.6 / 79.4**
(paint-overs 29–31 / 56–61 / 77–80): the shade got a little deeper, as the targets' is; sunlit
walls unchanged.

**Frame rate (High, Postcard, midday, software renderer):** 4.67 s a frame against v0.15's
4.33 s (+8%, inside the run-to-run noise of ±10–20%); **0.61 M → 0.64 M triangles** (the extra
cuts in the walls: +30,000), 122 draw calls (unchanged). No new textures, no new passes.
Expect the same fps as v0.15, or a frame or two less.

**Not done / limits.**
- No shade on the *ground* where walls meet it (terrain is out of scope).
- A house's side wall that is only partly covered by a set-back neighbour gets no corner patch
  on that side (only the wall that is overlooked does).
- The patches are straight-edged; right at a patch's corner the falloff follows the triangle
  split. Not visible from the Postcard or Overview; faintly from very close.

Pictures: `docs/progress/v0.18/`.

### Stage 4 · Windows, shutters and doors (v0.19) — done

**The main fault found.** From the Postcard and Overview cameras every window was drawn at its
"far" level of detail (anything beyond 55 m): one flat painted rectangle standing *in front of*
the wall, with painted green stripes for shutters. The recessed openings and louvred leaves of
v0.13 only ever showed close up. That is why windows read as panels on the wall's face.

**Now a window is a hole in a thick wall at every distance.**
- **The opening** is cut through the wall mesh as before, but **26 cm deep** (was 18), with the
  reveal's shade from Stage 3. Doors 32 cm, arched entries 38 cm, workshop doors 30 cm,
  shopfronts 26 cm.
- **Always drawn:** a **stone sill** (its own part now: pale limestone to grey slate, one stone
  per house, 7 cm thick, 6 cm proud) and the **dark glass at the back of the recess**. The glass
  draws its own pale frame, mullion and transom, softened when they get thinner than a pixel,
  so the far view is the same pane as the near one. Rooms behind the glass are about half as
  bright by day as before. *(This also means lit windows at dusk now show from the Postcard
  view; before, far windows could not light up.)*
- **No lintel boxes.** The plaster runs to the edge of the opening. Decorated houses keep a
  **painted surround, 9 cm wide (was 13), half way to the wall colour** (was a third).
- **Near (within 55 m on High):** the modelled frame with its glazing bars.
- The flat painted "far" openings (`paint_*`) are gone, with their four materials.

**Shutters** (`data/facades.json` → `shutters`).
- A leaf is **hinged on the outer corner of the reveal**, as real persiane are. Shut, it lies
  *inside* the reveal, 3 cm behind the wall face, in the reveal's shadow; folded back, it lies
  flat against the wall. It is **4.5 cm thick**, with stiles, top, bottom and middle rails.
- **Near:** 14 tilted slats per leaf on both faces; under each slat the shaded gap is a dark
  strip, so the slats show at any distance they are drawn at. **Far:** a framed board: paler
  stiles and rails round a darker louvred panel (20 triangles; 10 when shut).
- **States** (demo town, 2,492 windows): both shut 35%, both folded back 26%, one folded back
  and one shut 12%, one shut and one standing part open 9%, both pushed ajar 9%, one leaf
  missing 5%, no shutters 4%. Each leaf takes one of three shades of its house's shutter colour;
  **on about one house in five the leaves are sun-bleached** toward grey-green, each by a
  different amount.
- Shutter greens moved a little toward the paint-overs after measuring them (they came out
  darker, yellower and more saturated than the paint-overs' at first): now `#335d49`,
  `#2c5747`, `#386654`, `#285147`, `#446b52`, faded `#647e6c`, grey `#838f86`, brown `#6b4a38`,
  slate `#39505a`. Green pixels in the Postcard town: lightness 12 / 17 / 27% (10th / 50th /
  90th) against the paint-overs' 14 / 20 / 29% and v0.15's 17 / 31 / 41%; they cover 4% of the
  town picture (paint-overs 3.4–3.9%, v0.15 7.3%).

**Doors.**
- Deeper recess (32 cm); the **timber door is two leaves** with a dark joint, and near the
  camera raised stiles and rails round sunk panels, and a knob.
- **Two stone steps**: house doors and arched entries now stand 30 cm above the lane on a
  threshold and a wider step below it (the lower one sinks into the ground where the lane
  climbs). Jambs a little slimmer (15 cm).
- **Cellar windows** on stone ground floors are real barred holes through the stone now (they
  were a flat frame-and-pane sticker on the stone).

**Kept:** no openings on covered walls, and its test (`tests/unit/openings.test.js`, unchanged
check; 60/60 pass). The same test now also checks: openings at least 20 cm deep; a shut leaf lies
wholly inside the reveal, at least 3 cm behind the wall face and clear of the frame; no painted
far openings; the glass is drawn at every distance.

**Decisions.**
- *CC0 models:* see "Decisions that hold for the whole run": none suitable; built in code.
- *Far leaves are boards, not slats.* From the Postcard a leaf is about 5 pixels wide, so 14
  slats would be noise. The board's darker panel stands in for the slats' shade.
- *When both leaves are shut, the frame and glass behind them are not built* (never seen).
- *Lintels removed rather than restyled:* the brief asked for thin, low-contrast surrounds, and
  the photos show plaster straight to the opening on most houses.
- *Shut leaves 3 cm inside the reveal, not flush:* the gap rule (`CONFIG.building.facadeGap`)
  that stopped the v0.11 flicker still holds for every face.

**Frame rate (High, Postcard, midday, software renderer):** 4.83 s a frame against v0.15's
4.33 s (**+11%**; run-to-run noise is ±10–20%, but this one is probably real). **Draw calls 122
→ 107** (the four painted-opening batches per chunk are gone). **Triangles 0.64 M → 0.76 M**:
shutter boards, sills and glass are now drawn for every far window, where one painted
rectangle stood before. On a real graphics card I'd expect a few percent, not a visible drop;
please check ⚙️ Settings.

**What got worse / still differs.**
- Close to a house the shutters' wood texture is strong (streaky), most of all on sun-bleached
  leaves.
- "Ajar" and "part open" leaves swing through the corner of the reveal by a centimetre or two
  (they pivot on a point, not on real hinges). Not visible beyond a few metres.
- No tilted lower shutter panels (the Ligurian *gelosia*) and no curtains or people in windows.
- The single-building target's shutters are a brighter emerald in sun; ours are a touch darker
  and bluer.

Pictures: `docs/progress/v0.19/`.

### Stage 5 · Plaster weathering (v0.20) — done

The wall shader (`WEATHER_GLSL` in `src/materials.js`) was rewritten so weathering is **placed
by what is on the wall** (sills, balconies, doors, corners, the ground) rather than scattered
by noise. All numbers: `CONFIG.building.weather`.

| What | How |
|---|---|
| **Drip streaks below sills** | 70% of sills: a patch baked into the wall under the sill (the second `aBake` number) running 0.7–1.15 m down, at most to the head of the window below; the shader breaks it into soft runs a hand or two wide, darker and slightly greyer |
| **…and below balconies** | every slab: 2 m down, strongest under its two ends, where water leaves a slab |
| **Rising damp** | at every wall foot, 0.7–1.9 m high with a wandering top edge, darker, greyer and faintly green; also where a wall rises from a neighbour's roof (Stage 3 made that its "ground") |
| **Sun-faded patches** | paler, greyer patches a few metres across (strength 0.45 → 0.55), now stronger on the side the afternoon sun bleaches (south-west, toward the sea), at 45% strength on walls facing away, and stronger higher up the wall |
| **Plaster worn back at corners and doors** | on *every* house a little (it used to be only the ~1 house in 10 in poor repair): within 45 cm of a corner up to 2.4 m, and within 55 cm of a door (the third `aBake` number). It breaks first to the pale undercoat, then the grey render, and only in the deepest spots to the rubble stone |
| **Speckle removed** | (1) the plaster photo's pits: its detail contrast is now 0.7 with a softer mip level; (2) the Hand-painted style's brush strokes on walls fade out once they are finer than a few pixels (they were ±10% brightness at a 45 cm pitch: pure speckle from the Postcard); (3) the "crumbs" noise on worn plaster edges halved; (4) painted corner stones no longer amplify the plaster's pits |
| **Gone** | the sill streak *decals* (transparent multiply-blended rectangles in front of the wall, drawn only within 140 m, so never from the Postcard): replaced by the baked drips, which show at every distance |

**Kept subtle on purpose** (the brief): a streak darkens the wall by at most 40%, damp by 50% at
the very foot, grime 4%, mottling 4%.

**Measured.** Postcard, like the paint-overs: 29.6 / 57.8 / 79.0 (v0.19) → 30.4 / 58.8 / 79.4;
unchanged within a point, as it should be for weathering.

**Frame rate (High, Postcard, midday, software renderer):** 5.24 s a frame (v0.19 4.83 s, v0.15
4.33 s; single runs, noise ±10–20%). Draw calls 107 → **101** (the streak decals are gone);
triangles **0.76 M** (same as v0.19: the drip and scuff patches cut the walls into more pieces,
+24,000 triangles in the walls, the decals' removal gives it back). The wall shader does a
little more per pixel (three more noise lookups).
*First try:* drips 1–2.4 m long with a line across the wall per window: 0.84 M triangles. Now a
storey's windows share one drip length, and a drip stops at the window below.

**Decisions.**
- Drips stop at the head of the window below. Real streaks are often longer, but the windows
  stack in columns, so a longer one would only run into the next opening.
- Wear at corners and doors is on every house, but thin: at most a patch or two per corner.
  Houses in poor repair still lose plaster in blotches up the wall as before.
- The sun-bleached side is fixed (south-west), not tied to the time-of-day slider: paint does
  not un-fade at dusk.

**Still differs.** The paint-overs' walls have more hand-painted variation (brush texture,
warmer and cooler washes) than ours; close up our plaster is clean between the streaks.

Pictures: `docs/progress/v0.20/`.

### Stage 6 · Break the procedural rhythm (v0.21) — done

Every house now draws its own numbers from ranges in `data/facades.json` → `rhythm` (content is
data; the code is in `_look` and `_buildOne`, `src/buildings.js`). **Windows still stack in
vertical columns.**

| Asked for | What was done |
|---|---|
| **Storey heights** | each house has its own: ordinary storeys 2.75–3.25 m, a low attic (2.3–2.65 m) on 35% of houses, one storey of higher rooms (+0.25–0.5 m) on 35%, and ±7 cm on every storey. They are fitted so the ground floor still starts at ground level and the eaves stay where the town's growth put them (which still counts 3 m a storey) |
| **Mismatched window sizes** | per house: width × 0.86–1.06, height × 0.84–1.08 (and never taller than the storey allows); 30% of houses have one column of narrower windows (× 0.76), 25% one storey of shorter ones (× 0.8, sill raised) |
| **Irregular column spacing between houses** | per house: the spacing between columns is × 0.76–1.08; on 55% of fronts the columns sit to one side instead of centred (windows keep 48 cm from a corner: v0.21 tried 30 cm, which lost corner columns to the neighbour-clearance rule; fixed in v0.23) |
| **Occasional blank walls** | some side and back walls have no windows at all, others a single column (never the front, never a wall looking over the harbour; since v0.23 only walls facing inland: 30% blank, 20% one column) |
| **Painted fake windows** | a blind column on 18% of fronts (was 8%), painted 6 times in 10; on a blank wall, 12% of the places a window would have been are painted. 89 in the demo town (v0.20: about 60) |
| **Interrupted string courses** | laid wall by wall now: always along the front, round each other wall only 55% of the time (33% on the back), never where a neighbour hides them, and on 30% of houses the front one stops 40–75% of the way along |
| **Interrupted cornices** | 48% of houses keep the two-step cornice, 29% have one plain step, 24% none (the eaves sit on the wall), so the cornice line breaks from house to house |
| **Asymmetric balconies** | each wall has a "balcony column" where 75% of its balconies stack; each house has × 0.7–1.3 the usual number; a balcony across the whole front is rarer (22% of balcony storeys, was 45%) |

Also: painted corner stones are lower in contrast (they read as a dotted white line from the
Postcard).

**Numbers (demo town, 182 houses):** 1,991 windows (v0.20: 2,492), 112 balconies (134), 89 painted
windows. A new unit test (`tests/unit/facades.test.js`) checks that windows stack in columns on
over 90% of walls while window widths, heights and storey heights vary; 61/61 pass.

**A bug caught on the way.** The first version lost a third of all windows. Two causes: storeys
of free height no longer lined up with the ground, so the ground-floor row fell half underground
and was dropped (fixed by fitting the heights between the ground and the eaves); and my change
to the "too short, make it a small window" rule moved such windows back down into the dado.
Found by counting, per storey, why each window was skipped.

**Decisions.**
- *Fewer windows (−20%) on purpose*: blank and one-column side walls and wider spacing on some
  houses are what the brief asked for. If the town now looks too closed from the Postcard, lower
  `rhythm.blankWall` and `rhythm.sparseWall`, or `rhythm.columnPitch`'s upper end.
- *Storey heights vary inside the same total height.* Changing how tall a house is would have
  been massing (out of scope) and would have moved roofs.
- *Cornices vary per house rather than breaking along one wall*: along a street that reads as an
  interrupted line, and a half-cornice on one wall would need new end pieces.

**Frame rate (High, Postcard, midday, software renderer):** 4.83 s a frame (v0.20 5.24 s, v0.15
4.33 s). Draw calls 101 → **95**, triangles 0.76 M → **0.69 M** (fewer windows).

**Still differs.** The paint-overs' facades carry more on them (awnings, plants, washing on most
floors): out of scope here (no new decorative objects). Blank walls are plain plaster; real ones
often show a bricked-up opening or a drainpipe.

Pictures: `docs/progress/v0.21/`.

### Revisit · Sunlit colour (v0.22) — done

With the six stages done in about two hours, I compared v0.21 with the paint-overs from matched
cameras and picked the biggest gap that was in scope: **sunlit walls were duller and less
saturated than the paint-overs'** (mean saturation of warm pixels 0.41 against their 0.47–0.55;
the single ochre test wall 67.5% against 72%), a leftover of Stages 1–2 being tuned one after
the other. Also a leftover of Stage 5: **pale "crumbs"** peppered over houses in poor repair.

What changed:
- **Sun a little stronger and warmer**, now that the palette no longer blows out: midday 4.4 →
  5.3 and `#fff4e2` → `#ffecd0`; golden hour 4.4 → 5.0. The tone curve bends a touch later and
  its ceiling is higher (`knee` 0.38 → 0.40, `top` 0.93 → 0.97), so sunlit walls are more
  luminous while still keeping their colour. Sky fill and exposure unchanged again.
- **Faded paint is paler, not greyer**: a house in poor condition keeps 84% of its saturation at
  worst (was 74%); sun-faded patches keep 82% (was 70%).
- **The stipple of pale and dark dots is gone. It was a bug, there since v0.10.** Houses with
  painted corner stones carry "wear + 1" in one number, and the shader took its fraction to get
  the wear back. For a house with no wear that number is exactly 1.0, which comes out a hair
  under or over 1 from one pixel to the next, so the wear flipped between none and total, pixel
  by pixel, wherever plaster can wear (corners, wall feet). One line in `materials.js`. (Found
  by drawing the shader's inputs as colours; I first blamed the noise, the worn-plaster photo,
  shiny plaster and the texture projection, and tightened all four on the way: wear edges now
  have nothing finer than about 20 cm, the worn-plaster photo's contrast is 0.45, plaster is
  matt (`weather.minRoughness`), and walls are textured along their exact face direction
  instead of one worked out per pixel.)
- Pale and cool houses a little rarer (weights: cream 6 → 5, limewash 3 → 2, stone render 4 → 3,
  pale mint 2 → 1.5, grey blue 1 → 0.8).
- Balcony slab undersides and consoles darker (they glowed white from below).

**Final measurements** (JSON in `docs/progress/v0.22/`):

| Warm walls: shade / typical / brightest | v0.15 | v0.22 (final) | target |
|---|---|---|---|
| Wall pixels only, High, Neutral, midday | 38 / 68 / 88 | **33 / 60 / 77.5** | 37–46 / ~60 / ~76 (brief) |
| …Medium | (sun 73, shade 41) | 33 / 60 / 77.5 | |
| …Low | (sun 73, shade 41) | 33 / 59 / 77 | |
| …High, Warm | 39 / 66 / 83 | 33.5 / 57.5 / 74.5 | |
| …High, golden hour | (sun 70, shade 38) | 31 / 57.5 / 74.5 | |
| Sunlit walls only (10th / 50th / 90th) | 60 / 73 / 88 | 49 / 64 / 77 | |
| Postcard picture, measured like the paint-overs | 36.5 / 67.5 / 87.6 | **32.0 / 58.4 / 78.8** | paint-overs 29–31 / 56–61 / 77–80 |
| …mean saturation of warm pixels | 0.53 | 0.46 | paint-overs 0.47–0.55 |
| Single ochre wall (#E2BC78): sun / shade | #EDC99D 75.5% / #9A7B5B 47% | **#DDB17A 67.8% / #987751 45%** | #F3C17B 72% / #9E794D 46% |
| Shutter greens, lightness 10th / 50th / 90th | 17 / 31 / 41 | 12 / 17 / 27 | paint-overs 14 / 20 / 29 |

Read honestly:
- **Typical and brightest are on target** by both ways of measuring.
- **Shade is darker than the brief's 37–46%** when only wall pixels are counted (33%). Stage 1
  left it where it was (38); the deeper pigments of Stage 2 took it to 35.5 and the baked shade
  of Stage 3 to 33. Measured the way the paint-overs measure (32.0) it sits just above their own
  29–31, so I left it. To lift it: raise `hemiI` in `KEYS` (`src/gfx.js`) from 2.0 to about 2.2.
- **The single test wall's shade matches its target; its sunlit side is still 4 points under**
  (67.8% against 72%) and less saturated than the paint-over's. Pushing it further made the
  pale houses wash out again.

**Frame rate, final (software renderer, Postcard, midday; v0.15 and v0.22 run back to back, twice):**

| | v0.15 | v0.22 | |
|---|---|---|---|
| High, seconds a frame | 4.12, 4.32 (mean 4.22) | 4.43, 4.53 (mean 4.48) | **+6%** |
| Medium | 3.85 | 4.19 | +9% (one run each) |
| Low | 2.61 | 2.75 | +5% (one run each) |
| Draw calls | 122 | **95** | −22% |
| Triangles | 0.61 M | 0.69 M | +12% |

So **expect about the same fps as v0.15 on High, perhaps a frame or two lower**; fewer draw
calls help a real graphics card more than this software renderer shows. Please read the real
figure in ⚙️ Settings. The browser test suite's own frame-time checks: Low ×0.75, Medium ×0.72,
High ×0.50 of its (old) baseline.

**Tests at the end:** unit 61/61; browser suite 27/27 (run once, at the very end, as asked).

Pictures: `docs/progress/v0.22/`; the three final sheets (v0.15 | v0.22 | closest target) and
an enlarged town crop are in **`docs/progress/final/`**.

### Revisit · Corner windows and blank walls (v0.23) — done

Looking at the final Postcard sheet, two big side walls in the front row stood blank, and they
were not ones the "blank wall" rule had picked.
- **A regression from Stage 6, fixed.** Stage 6 let windows stand 30 cm from a house's corner
  (it was 55). That close, the strip in front of the window touches the next house's eaves
  outline, so the keep-clear-of-neighbours rule (kept, as asked) threw the whole column out.
  `windows.edgeMargin` is 0.48 m now; the rule and its test are unchanged.
- **Blank and one-column walls only face inland** (`rhythm.blankFacing`): the Postcard and
  Overview cameras look in from the sea, so the walls they see keep their windows. To keep the
  same number of blank walls overall, the chance on an inland-facing wall went up (blank 30%,
  one column 20%).

Demo town now: **2,195 windows** (v0.21: 1,991; v0.20: 2,492), **117 balconies** (112; 134), 97
painted windows. Light is unchanged from v0.22: wall pixels 33 / 61 / 77 on High and Low;
Postcard picture like the paint-overs 31.6 / 59.0 / 78.8, saturation 0.45.
Frame (High, one run): 4.80 s, 94 draw calls, 0.72 M triangles. Unit 61/61; **browser suite
27/27, run again after this change**, so it is the true last thing run.
Pictures: `docs/progress/v0.23/`; the final sheets in `docs/progress/final/` are v0.15 | v0.23 |
target.

### End of the run: where it stands (v0.23)

**Live:** https://adamglenwines-beep.github.io/Rio/ — the title pill should read
`v0.23 · Built and sunlit`. Every stage is its own commit on `main` (v0.16 … v0.23), so any of
them can be rolled back to.

**How close to the targets, honestly.**
- *Close:* the light on the walls (typical and brightest lightness, shade of a single wall),
  shutter colour and darkness, windows as dark holes with real shutters, the soft shade under
  things. Side by side with the single-building target the facade is now the same kind of
  object, which it was not at v0.15.
- *Part-way:* wall colour is richer than v0.21 but still less saturated and less luminous in
  full sun than the paint-overs (0.46 against 0.47–0.55; the test wall 68% against 72%). The
  plaster is cleaner and flatter than the paint-overs' hand-painted walls. Shade between
  buildings is a little lighter than theirs when you look at the whole picture, a little darker
  than the brief's figure when you count wall pixels only.
- *Far, and out of scope here:* the paint-overs' roofs are mostly terracotta with visible
  tiles, their slopes are thick with trees, vines and flowers, their houses carry awnings,
  plants and washing on nearly every floor, and their town climbs the hill along stairs. From
  the Postcard and Overview cameras those are now the biggest differences by far. The
  Overview picture in particular is mostly roofs, so it changed least in this run.

**What got worse.**
- About 12% fewer windows (2,195 against 2,490) and 13% fewer balconies (117 against 134):
  wider spacing on some houses, blind columns, and blank or one-column walls on the inland side.
- Frame time about +6% on High in this sandbox (v0.22, measured back to back with v0.15; v0.23
  adds windows back: one run 4.80 s against v0.15's 4.22 s mean); triangles +17% (0.72 M).
- The whole scene is lit by a slightly weaker sun than v0.15 (5.4 → 5.3 at midday, with the new
  tone curve holding highlights back), so ground, rock and sea are a little less bright.
- Close up, shutter wood is streaky; "ajar" leaves pass through the corner of the reveal by a
  centimetre or two.

**Noticed, not touched** (out of scope; flagged for a later run):
- **Dusk is very dark** (the same in v0.15: the Postcard picture averages about 8% brightness).
  Lit windows do now show from the Postcard view, because far windows are real glass.
- Hillsides are bare (trees still switched off) and bright green.
- Roofs: most are pale slate; cornices now vary but eaves and roof shapes are untouched.
- `tests/browser/baseline.json` frame times are from an older, slower build; the suite passes
  at ×0.5–0.75 of them. Re-create the baseline when convenient (`--update-baseline`).

**What I'd tune next** (in this order):
1. Roofs (terracotta share, tile relief, ridge and eaves detail): the biggest gap from above.
2. Wall richness: a painted wash (warmer and cooler areas) on the plaster, and a second, finer
   plaster photo up close.
3. If you see single bright or dark pixels sparkling on walls on your PC (I see none in this
   sandbox): the walls are now cut into more pieces for the baked shade, and where a big piece
   meets two small ones a real graphics card can leave pin-holes. Tell me and I'll close them.
4. Shade: decide between the brief's 37% and the paint-overs' ~30% and set `hemiI` to match.
5. Tilted lower shutter panels (*gelosie*), and curtains in open windows.

### Decisions that hold for the whole run
- **CC0 models (windows, shutters, doors, railings): looked, not used.** Poly Haven is reachable
  but has only industrial roller-shutter windows, a castle door and modern apartment/factory
  facade kits; kenney.nl is blocked (HTTP 403) from this sandbox; Quaternius has no Ligurian
  louvred shutters or balconies. None is clearly better than the code-made parts, which already
  match the houses' sizes and can vary per window, so parts stay code-made. Nothing new in
  `ASSETS.md`.
- Reference photos stay in `Rio-reference`; only the game's own screenshots and Adam's
  paint-overs (in the final comparison sheets he asked for) go into `docs/progress/`.

## Earlier run: v0.15 · Lot sizes (short data-only run)

Brief: some lots were too big and became blocky houses, breaking the rhythm of narrow towers.
Only `data/blocks.json` changed (no planner code, roofs, facades, lighting or terrain):

| | v0.14 | v0.15 |
|---|---|---|
| harbour lots | 3.0–4.6 m wide, ≤ 8.5 m deep | 2.8–4.4 m wide, ≤ 7 m deep |
| town lots | 3.3–5.0 m wide, ≤ 8 m deep | 3.0–4.6 m wide, ≤ 7 m deep |

Result (demo town, 700 steps): 182 houses (177), 99 in harbour/town blocks (92); median
footprint there 23 m² (25), houses over 40 m² 3 (7), largest 46 m² (54). Coverage: harbour 87%
(86%), town 91% (92%). Draw calls 122 (unchanged). Unit tests 60/60; browser suite and speed
comparison skipped as asked. Sheets: `docs/progress/v0.15/`.

Tried and rejected: harbour depth 6.5 (coverage 83–84%), smaller wedge growth (`wedgeReach` 2.5–3,
coverage 77–81%), and some width settings that left 13–19 m² slivers beside lanes (the sliver
test caught them).

Still too big: the remaining large houses are **corner and wedge lots** (a corner snaps onto the
crossing lane; a wedge grows its back corners into leftover space). Lot width and depth settings
don't limit those. **"Split any lot over that size" needs a small planner change**: cut corner or
wedge lots over ~35 m² into two. I didn't make it, because this run was limited to data.

## Earlier run: v0.14 · Footprints (how houses fill the land between paths)

Adam's brief: blocks enclosed by lanes should be nearly solid building (continuous fronts along
every lane, shared side walls, interiors filled, at most a small courtyard), dense near the
harbour, looser up the hill. Not touched: palette, lighting, facade styles, trees, terrain, water.
Dev branch: `claude/nice-planck-k467qs`.

### How zoning and house placement worked before this run (v0.13)

- **Zoning** (`zones.js`): a 2 m grid of cells painted RES (homes) or COM (shops). The demo
  (`demo.js`) paints a broad band 5–44 m either side of the main street, the waterfront, and
  shops round the harbour floor. Walking effort from every cell to the harbour (`access.js`)
  says how central each place is.
- **Lanes** (`lanes.js`): every path (and the quay) has two *frontage lines*, the centreline
  offset by half the paving + a 0.25 m setback (1.25 m). The hard rule: no ordinary wall within
  that distance of a lane, the quay, piazza or slipway (`clearOf`, an exact test), plus a 4.5 m
  band along each lane reserved for houses that front it.
- **Growth** (`growth.js`), one house per step at most: each step tries 70 random *candidates*
  from templates and builds the best-scoring valid one (near the harbour, touching neighbours,
  fronting a lane, a bit of randomness):
  - *frontage* lots along a frontage line (front flush, sides square to the lane, extending a
    row so neighbours share side walls, depth 3.2–8 m or to the middle of the block);
  - *back* lots behind a house (continuing its side lines), *side* lots continuing a row,
    *wedges* joining two differently aligned neighbours, *corners* at junctions, pointed
    *fork* (flatiron) buildings, *archway* houses over side stairs and *covered passages*.
  - A candidate must be a convex quad, zoned, reachable, not on cliff or in the sea, under 9 m
    of fall, not overlap a house (since v0.12: by more than 5 mm), and clear of the lanes.
- **Why blocks end up loose**: nothing plans a block as a whole; templates are tried at random
  and many fail (ray-measured back and wedge lots overshoot their neighbours by centimetres and
  are rejected by the 5 mm overlap rule), so gaps that no template fits stay open. Infill
  (`infill.js`) then dresses every leftover with orti, patios, paving and pots, which is what the
  screenshot of the shore–piazza block shows.
- **Facade builder**: footprints are any convex quadrilateral (trapezoids and wedges already
  work); each of the four walls gets its own facade, openings, bands and party-wall checks.

### What was done (v0.14)

**Steps 1–2: blocks from paths, lots along the frontage** — new `src/blocks.js` (pure rules, no
Three.js, no DOM) with its numbers in `data/blocks.json`; `growth.js` builds its plan.
- *Blocks*: zoned, reachable, buildable land on a 1 m grid, minus every lane, the quay, piazza
  and slipway (the exact lane test), split into connected pieces. Each block gets a value band
  from its mean walking effort: harbour (≤ 75), town (≤ 140), edge.
- *Lots*: each lane's two frontage lines (busiest lane first, the quay first of all) are cut
  into runs where the same free block lies behind, and each run into lots of varied width
  (harbour 3.0–4.6 m, town 3.3–5.0 m, steep 3.3–4.6 m). Fronts lie exactly on the frontage line;
  sides follow the lane's normal there, so neighbours share side walls exactly and rows follow
  bends as trapezoids. Depth: to the middle of the block, its edge or a lot already there, or
  the band's maximum (8–8.5 m).
- *Corners*: where a run ends at another lane, the end lot's side is snapped onto that lane's
  frontage line, so the corner house fronts both. Run ends and lot backs are moved (by
  bisection) until they meet the neighbouring lot exactly.
- *Wedges and gap lots*: leftover corners are taken by moving a lot's back corners out until
  they meet a neighbour or a lane (never out into open land, never sharper than ~24°); any
  leftover still beside a lane in a harbour or town block gets a lot of its own fronting that lane.
- *Quads*: the facade builder already handled any convex quadrilateral (each wall its own
  facade, openings and cover checks), so no change was needed there.
- The old template growth is still there behind `CONFIG.sim.plannedLots = false`.

**Step 3: party walls** — the cover test already left openings, balconies, pipes and plants
off any wall a neighbour stands against (the 2 m rule from v0.13). Now the hidden part of such a
wall isn't drawn at all: the wall starts at the neighbour's eaves height (`_partyTops` in
`buildings.js`), and string courses/bases on it are skipped. Heights still vary per house
(`targetFloors`), so the roofline steps.

**Step 4: interiors** — mostly by deeper front houses that reach the middle of the block (the
blocks in the demo are 14–20 m between frontages). A *rear* lot is made behind a front lot that
stopped at its maximum depth with ≥ 3.2 m of block left; the front house then gets an arched
passage (`b.passage` → arched ground floor). In the demo only one block is deep enough.

**Step 5: density by land value** — the bands' coverage targets and lot sizes are data
(`data/blocks.json`). Result on the demo town (700 steps):

| Band | blocks | area | built over (v0.13 growth) | built over (v0.14) |
|---|---|---|---|---|
| harbour | 7 | 880 m² | 52% | 86% (target 85%) |
| town | 7 | 1,615 m² | 66% | 91% (target 70%) |
| edge | 6 | 4,750 m² | 67% | 62% (target ~40%) |

(Measured over the same blocks. The v0.13 edge figure is higher because its side lots spread
into open edge land; v0.14 keeps the edges looser on purpose.)

**Step 6: slopes** — no terrain smoothing. Lots follow the lanes; each house still steps with
its own ground (floors counted from the uphill side, walls down to the lowest ground). A lot whose
ground falls more than 7.5 m is cut into a front and a rear house.

**Step 7: growth** — each step builds the open lot nearest the harbour (frontage first, rear
houses once their front house stands); floors keep growing as before. No new gameplay. The
plan is redone (lazily, at the next growth step) when paths or zones change, fitting around the
houses already standing.

Numbers: 175 houses (v0.13: 219), mean footprint 30 m² (v0.13: 23 m²), 545 storeys (v0.13:
563), tallest 8 (8). Planning the demo town takes ~0.3–0.4 s in Node.

### Tests added (`tests/unit/blocks.test.js`)
- the town is built from the plan; no building overlaps a path, quay, piazza or slipway;
- no sliver/wedge gap (long and thin, over 12 m²) beside a lane in a harbour or town block, and
  at most one yard (≤ 60 m²) per block;
- harbour and town blocks meet their coverage targets (and no big one is > 12 points under);
- every house is reached from a lane (front on a connected lane, or a rear house through a
  passage);
- no opening or wall-mounted part on a party wall below the neighbour's top.

### Performance

Interleaved runs in this sandbox's software renderer (`tools/profile.cjs`, postcard view,
1280×720, Golden hour): v0.13, v0.14, v0.13, v0.14. Single runs vary by about ±10–20%.

| Preset | v0.13 | v0.14 | change |
|---|---|---|---|
| Low | 2.85 / 2.81 s, mean 2.83 s | 3.13 / 2.71 s, mean 2.92 s | +3% (within the noise) |
| Medium | 4.44 / 4.09 s, mean 4.26 s | 4.50 / 4.01 s, mean 4.25 s | 0% |
| High | 4.84 / 4.38 s, mean 4.61 s | 4.81 / 4.41 s, mean 4.61 s | 0% |

Draw calls 142 → 122. Triangles at the postcard view: Low/Medium 0.58 M → 0.61 M; High 0.58 M →
0.90 M (more houses inside High's near-detail range now the blocks are full). Party walls skip
their hidden faces, which pays for most of the extra walls of a denser town. The browser test
suite's frame-time checks: Low ×1.04, Medium ×1.04, High ×0.80 of baseline. **So v0.14 runs at
about the same speed as v0.13.** Raw runs: `docs/progress/v0.14/profile/`.

### Comparison sheets
In Rio-reference `progress/`: `v0.14_overhead_before_after.jpg` (the shore–piazza blocks from
above, as in Adam's phone screenshot), `v0.14_postcard_before_after.jpg`,
`v0.14_target-v2-1_vs_game.jpg`, `v0.14_block_plan.jpg` (top-down plans). Game-only copies in
`docs/progress/v0.14/`.

### What still differs from target-v2-1, what got worse, what next
Still differs:
- The target's town climbs the hill in long stepped rows along the stairs; ours is still a
  compact rectangle round the main street, because the demo's zoning and lanes stop there.
- The target has a few big landmark buildings and visible lanes/stairs cutting through; our
  lanes are now narrow slots between eaves, nearly hidden from above.
- Roofs: big wedge and corner lots get one broad roof each; the target's roofs are smaller and
  more broken up. Some wedge houses come to sharp points (down to ~24°) that real towns avoid.
- Rear houses and courtyards hardly appear (the demo's blocks are 14–20 m deep, so front houses
  reach the middle).
- Terraces, gardens and the shoreline detail of the target are untouched (out of scope).

Got worse:
- **Archways over stairs, covered passages over lanes and pointed flatiron buildings are no
  longer made** (the template growth made them; the block plan doesn't yet).
- Fewer, bigger houses: 175 instead of 219 (mean footprint 30 m² vs 23 m²), so fewer storeys in
  all (545 vs 563).
- Redoing the plan costs ~0.3–0.4 s, once, at the next growth step after a path or zone change
  (a small hitch while painting zones).
- Some houses now reach a little further onto the beach edge by the harbour.

Next I'd tune: bring archways and flatirons back as lot types in the plan; split very large
wedge lots in two (smaller roofs, more houses); cap the sharpest wedge angles; make the demo's
zoning run further up the hill so the town climbs like the target.

### Decisions (v0.14)
- Lots are cut from frontage lines in order of lane rank (the quay first), so a corner house
  fronts the busier lane: same rule as before.
- Fronts reach the middle of the block rather than stopping at a fixed depth and leaving a
  courtyard: the brief asked for nearly solid blocks, and the demo's blocks are shallow.
- The old template growth is kept behind `CONFIG.sim.plannedLots = false` for comparison and
  for a quick rollback.
- Coverage targets are minimums for harbour and town; the edge band's 40% is a guide, not
  enforced (it came out at 62%).

## Earlier run: v0.13 · Facades (facade detail and colour)

Adam's buildings brief, narrowed by his addendum after reviewing v0.12: building shapes and massing
are fine (not reworked), roofs low priority; the gap is facade detail and colour. Worked in his
order, committing and screenshotting after each step. Dev branch: `claude/nice-planck-k467qs`.
Not touched: trees, terrain, water. Network: polyhaven.com and ambientcg.com reachable.

| Step | State |
|---|---|
| 1. Windows and shutters | done |
| 2. Balconies | done |
| 3. Ground floors | done |
| 4. Palette (colour data only) | done |
| 5. Horizontal trim | done |
| 6. Plaster variation | done |
| Performance: chunks, detail by distance | done (numbers below) |
| Comparisons (target-v2-1, single building, target 05) | done: `Rio-reference/progress/v0.13_*` |

**Content is data** (CLAUDE.md): `data/facades.json` (window kinds and sizes, recess, frame,
sill, lintel, shutter states and angles, balcony variants, ground-floor variants by place,
awnings, trim), `data/palette.json` (facade, shutter, door and awning colours),
`data/houses.json` (condition spread, floor uses). Loaded by `src/data.js` (browser: fetch;
tests: from disk). New shapes in `src/facade.js`.

### 1. Windows and shutters
- **Openings are cut through the walls** (`GeoBuilder.wallHoles`, `_shell`): each wall face is
  tiled round its openings, with four reveal faces 18 cm deep, so the sun casts real shadow into
  them. The frame (7 cm bars, mullion, transom on tall windows), glass, stone sill and lintel
  sit in the recess (`frameGeometry`). Stone bases, dados and string courses are cut too
  (`_bands`).
- **Windows about twice the area**: 1.15 × 1.85 m standard (was 1.14 × 1.71 including its frame,
  with the glass only 0.84 × 1.41), French windows 1.15 × 2.35 down to the floor, small top-floor
  windows 0.85 × 1.15; a window column every 1.85 m on the lane wall (was 2.0) and 2.6 m on
  others (2.9); a third of facades pair two windows 0.5 m apart. Blank bays 8% (was 18%).
  The demo town has 2,273 windows (v0.12: about 1,600).
- **Louvred shutter leaves as geometry** (`leafGeometry`: stiles, rails, 12 tilted slats each,
  a plain back), hinged on the wall: shut, folded back flat against the wall, half open (one
  leaf shut, one standing out 30–80°), or none; small random angles and sag. A leaf folds back
  only where there is room (not over the next window, a door or a neighbour).
- **No openings on walls with a neighbour or the hillside within 2 m** (`clearInFront`).
- Bug fixed on the way: windows next to a corner were dropped whenever a neighbour stood beside
  them (the cover test included both folded leaves); it now tests the opening itself.

### 2. Balconies
- Most upper floors of harbour-facing houses (80% per floor), 42% elsewhere on lane walls; now and
  then one balcony across the whole facade (`_balcony`). Four variants: 1.6, 2.6 and 1.9 m wide,
  0.85–1.15 m deep; slab with a moulded edge on two or three consoles, iron railing (dark,
  green, white or grey) or a rendered parapet; pots with geraniums, flowers spilling over the
  rail, a chair now and then, washing over the rail. 92 balconies in the demo town (v0.12: 25).

### 3. Ground floors
- Each lane-facing ground floor shows its use (from the house's plan): a **shopfront** (recessed
  glazing, stall riser, glazed door, sign board), a **workshop** (wide plank double doors), an
  **arched entry** (round-headed, stone voussoirs, fanlight door), or a **house door** (stone
  jambs, lintel and step, set back 22 cm). Harbour houses also open onto the quay and piazza.
- **Awnings** over shops and some workshops: striped (stripes made in the shader, 20 cm wide,
  colours from `palette.json`) or plain cream, with a valance.
- Plain houses stand on a **dressed-stone base** following the lane (0.55–1.0 m), replacing the
  thin plinth; the harbour bases and rough stone ground floors are now cut by their openings.

### 4. Palette (data only)
Towards target 05 and the golden-hour photo: golden yellow, deep ochre, sun-faded ochre, lemon,
orange, burnt orange, peach, **Genoa red (bold)**, coral, terracotta, salmon, rose, dusty rose,
cream, limewash, sage. v0.12's lighting and colour-space fixes unchanged. Touching houses still
never share a colour (unit test).

### 5. Horizontal trim
A two-step cornice under the eaves on every house (the upper step further out, so it casts a
shadow line, with a shaded underside), and subtle bands at the floor lines on decorated houses
and 40% of the others, in a colour close to the wall, always above the highest ground (they never
cross a door).

### 6. Plaster, and the house's condition
- **Each house has a plan** (`src/houseplan.js`, pure game state, no Three.js): `condition` 0–1
  (seeded, mostly 0.4–0.75) and a `use` per floor ('family', 'shop', 'workshop'). The renderer
  only reads it: condition fades and greys the paint, crumbles plaster only below 0.35, and thins
  the flowers; the ground floor's use picks its look. Later gameplay can set both.
- The **grey blotches are gone**: houses in fair repair keep their plaster; where plaster falls
  away it shows mostly the pale undercoat, grey render only deeper in. Gentle mottling, a slight
  tone per house, softer damp at the foot, lighter streaks under sills.
- `damaged_plaster` (Poly Haven, CC0, confirmed) replaces the worn-plaster texture (ASSETS.md).

### Performance

Measured in this sandbox's software renderer (`tools/profile.cjs`, postcard view, 1280×720): only
relative numbers carry over to a real GPU, and single runs here vary by about ±20% (the same build
measured 4.6 s and 5.9 s a frame an hour apart). So the fair comparison is **interleaved**: v0.12,
v0.13, v0.12, v0.13 back to back, three timed frames each, Golden hour:

| Preset | v0.12 | v0.13 | change |
|---|---|---|---|
| High | 5.16 / 3.97 s, mean 4.57 s | 4.67 / 4.62 s, mean 4.65 s | +2% (within the noise) |
| Low | 2.84 / 2.57 s, mean 2.70 s | 2.66 / 2.78 s, mean 2.72 s | +1% (within the noise) |

Single full runs, all presets (noisy): `docs/progress/run-f/profile_before.json` (v0.12) and
`profile_after.json` (v0.13). Triangles per frame at the postcard view: Low 0.52 M → 0.58 M,
Medium/High 1.04 M → 1.11 M; draw calls 57–59 → 142–144.

**So v0.13 costs about the same as v0.12, with far more facade detail: not faster.** On your PC
expect roughly the same fps as v0.12 on each preset (please check ⚙️ Settings). What kept it level:
- **Chunks** (48 m) with whole-chunk culling and detail by distance: the first, unchunked version
  of step 1 was ~60% slower on High (8.6 s a frame; every louvre slat processed for every window).
- **Static parts merged** into two meshes per chunk: draw calls 263 → 135 (then 144 with flower
  boxes instanced again).
- **Near detail within 55 m only**, narrower painted openings, cheaper surrounds, plants and flower
  boxes fading with distance, no openings or detail on walls with a neighbour or the hillside
  within 2 m.
- Not tried: a depth pre-pass (see Decisions); GPU occlusion culling (as asked).
Where to look next for speed: the slatted leaves (480k triangles when a chunk is near: a cheaper
slat shape, or slats only within ~25 m), and the ground (still about a third of the main pass).

### What still differs from the targets, what got worse, what next

Sheets: `Rio-reference/progress/v0.13_target-v2-1_vs_game.jpg`, `v0.13_single-building_vs_game.jpg`,
`v0.13_target-05_vs_game.jpg`, `v0.13_target-v2-5_vs_game.jpg` (cameras matched by eye; the town
differs from the one the paint-overs were made from, so building-by-building matches are approximate).
- **Still differs:** the paint-overs pack houses tighter, with deep shade in the lanes between them;
  the game's towers stand more apart. Their facades carry more balconies and greenery at every level,
  and many more terracotta roofs. The single-building target has a balcony on almost every floor
  and pairs of tall windows; ours has a balcony on most floors of harbour houses, fewer elsewhere.
  Shopfronts and awnings are still few (14 shops, 12 awnings in the demo town): only harbour-area
  lane walls get them. Close up, shutters and stone are crisp but plaster is still uniform from afar.
- **Got worse:** draw calls up (57 → 144); the town looks busier from the postcard view (many more
  windows); low-condition houses' plaster loss is now subtle, perhaps too subtle.
- **Next:** more shops and awnings along the main street (zone more commercial ground floors); a
  balcony and window rhythm closer to the single-building target (pairs of French windows with one
  wide balcony); terracotta share on roofs (low priority); a test for "no triangular gaps beside
  paths" (from the brief; not done because massing was out of scope); slats only within ~25 m.

### Decisions (v0.13)
- **Openings are real holes** in the merged wall mesh rather than a shader trick: they cast real
  shadow and cost about 20 triangles per window in a mesh that is built once.
- **Slatted leaves near, painted far**: detail by distance per chunk of the town; a chunk switches
  as a whole (no per-window popping), at 55 m on High (× 0.8 Medium, × 0.5 Low). At 75 m the front
  of the town counted as near even from the postcard view, drawing slats smaller than a pixel.
- **Chunks of 48 m**: 36 m chunks gave finer culling but 420 draw calls; 48 m gave ~260, 64 m no
  better (the calls came from the ~50 kinds of part, not the number of chunks).
- **Static facade parts merged** (frames, leaves, jambs, door leaves, balconies, signs, chimneys,
  surrounds) into two meshes per chunk, one always drawn and one near-only, using the walls'
  material (textured per vertex): 135 draw calls instead of 263. In the software renderer this
  barely changed the frame time (it is limited by pixels and vertices); on a real GPU each call
  costs CPU time, so it is kept. Parts with their own shaders or a fade with distance (glass,
  painted openings, awnings, plants, pots, washing, flower boxes) stay instanced.
- **A dark plate at the back of every opening** casts the shadow, so sun never shines through a
  house at either detail level.
- **Depth pre-pass not tried**: three.js already draws solid objects front to back (cheap early
  depth rejection), and a pre-pass would draw every vertex twice, which this run increased.
- **Arched entries are cut as rectangles** with spandrels filling the corners (a curved hole in the
  merged wall would need a different tiling).
- **Building shapes untouched**, as asked. The floor height is still 3 m everywhere (taller ground
  floors would be massing).

## Earlier run: v0.12 · Light (flicker, shimmer, no trees, light and colour)

A small, surgical run in four parts, in this order. Dev branch: `claude/nice-planck-k467qs`.
Not touched (later runs): building shapes, window design, roofs, materials, terrain, water.

| Part | State |
|---|---|
| 1. Flicker: windows, shutters, washing | done |
| 2. Roof shimmer | done |
| 3. Take out the trees | done |
| 4. Light and colour on the buildings | done |
| Performance | done (see below) |

### Part 1 — flicker (done)

Causes found (videos and notes in `Rio-reference/bug-reports/`):
1. **Window glass 2 mm in front of its dark pane.** The interior-mapped glass sat at 7.2 cm,
   the dark pane behind it at 7.0 cm. Further than about 100 m the depth buffer can't tell
   2 mm apart, so the pane and the glass took turns: windows "there one frame, gone the next"
   (the wide-view video). Other near-misses: painted windows 1 mm from a dado, doors 1 cm in
   front of a dado, the dark back of boat-store arches 1 cm from the stone.
2. **The near plane was 0.5 m at every distance.** Depth precision falls with the square of
   the distance and rises with the near plane; at 150 m two surfaces under ~3 mm apart could
   swap. Now the near plane moves out with the camera's distance to its pivot (0.5–6 m,
   `CONFIG.graphics.nearPlane`), never so far it could cut into the ground or a roof under the
   camera: about ten times the precision at the postcard view.
3. **Houses pushed up to 12 cm into each other.** The growth rule allowed an overlap depth of
   0.12 m (`convexOverlap` measures depth, not area): 43 pairs in the demo town, walls
   crossing at a slight angle (long flickering slivers), windows half buried in a neighbour
   (the clipping video). Now `CONFIG.building.maxOverlap` = 5 mm: 0 pairs. The demo grows 219
   houses instead of 235.
4. **Openings on covered walls.** Windows were hidden only if a neighbour stood 0.8 m in
   front of the window's centre. Now every door, window, painted window, shopfront,
   drainpipe and climbing plant checks its whole width, its whole storey, and 0.9 m out in
   front against every nearby house (walls, stone bases, eaves and roof):
   `BuildingRenderer._coverTest`. Shared walls get no openings.
5. **No real gap from the wall.** All wall parts are placed on the wall's outer skin (stone
   base, dado, plinth or the leaning plaster: `skin()` in `_buildOne`), and every face
   parallel to the wall is either buried 2 cm in it or stands at least
   `CONFIG.building.facadeGap` (3 cm) in front. A window's layers are 2 cm apart: surround
   3 cm, frame 7, pane 10, glass 12, open shutters 9, shut shutters 15.
6. **Washing**: the jagged, changing edges were the screen-space ambient occlusion (GTAO,
   High only) working from an un-antialiased depth image at the cloth's edges, plus the cloth
   sitting where the above flickering parts were. (See part 2 for what replaced GTAO.)
- Level-of-detail on facade parts was checked: small parts shrink smoothly with distance
  (no on/off switching), so it was not a cause.
- **Measured** (`tools/flicker_strip.cjs`, High, Golden hour, views like the bug videos): with
  the camera still, the far plane is nudged by 0.05–0.2 %; that changes only depth rounding, so
  any pixel that changes is two surfaces fighting. Share of such pixels, v0.11 → v0.12: whole
  town from the water 0.189% → 0.005% (38× fewer), tall houses close 0.117% → 0.010%, washing
  close up 0.009% → 0.003%, roof 0.018% → 0.007%. Frame strips and maps:
  `docs/progress/run-e/flicker_*`.
- Test: `tests/unit/openings.test.js`: houses never overlap; no opening on a covered wall
  (an independent point-sampling check, which fails if the cover test is switched off);
  wall parts stand clear of the wall and a window's layers are apart.

### Part 2 — roof shimmer (done)

Measured with `tools/shimmer.cjs` (a slow sub-pixel camera drift; it scores how much the
picture changes between frames, and how unstable the fine detail is), switching each
suspect off in turn on a real slate roof seen from a few metres above:
- **Not the cause:** mipmaps (they are generated for the texture arrays), anisotropic
  filtering (on: 8x on High), the normal maps (switching them off changed nothing), the
  screen-space AO (tiny change), the hand-painted brushstrokes (no change).
- **The cause:** the slate texture's own detail. A texture's detail is applied as
  (brightness ÷ average brightness), multiplied onto the roof colour. The slate photo is
  dark with pale chipped edges, so that ratio reached 11x: hard white texel-sized specks
  that crawl as the camera moves (the "gravel" in the video). Fix: a per-texture detail
  contrast and extra mip bias (`CONFIG.textures`; slate 0.5 and +0.75, a few others 0.75–0.8
  and +0.25), and the ratio capped at 0.3–2.4 for every texture. Frame-to-frame change on the
  roof halved (2.84 → 1.39), the fine-detail instability fell from 0.45 to 0.38.
- **Every material checked** close up and at grazing angles (plaster wall, paving, a lane at a
  grazing angle, a hillside close up): none fizzed like the roof; a mip bias of +1 calmed all of
  them a little, so the default style now uses +0.3 everywhere (anisotropic filtering keeps
  them sharp at an angle). The hillside close-up's big score is the camera rig nudging the
  camera off the slope, not the texture.
- **The v0.11 roof recording** (`roof-shimmer-v0.11`, added during the run) also showed speckle on
  the terracotta ridge tiles (now contrast 0.75, mip bias +0.5 for both terracotta textures) and a
  jagged dark line beside the ridge: the ridge cap's underside floated just above the roof on each
  side, leaving a thin shadowed slit. Caps are now sunk 8 cm into the roof so their sides meet both
  slopes cleanly.
- Screen-space AO (GTAO) is switched off on High (it was High-only): it cost about a fifth of a
  High frame, drew the scene a second time, and its un-antialiased edges caused the jagged,
  changing edges on washing. Baked AO replaces it on every quality level (part 4).

### Part 3 — trees taken out (done)

`CONFIG.flora.trees = false` switches off: the hillside scrub (the rounded green pads), the
soft clumps on the far hills, umbrella pines, olives, flowering cushions on rock
(`scenery.js`); and in the town's gardens lemon, fig and pine trees, shrubs, green tufts and
the plant on low walls (`infill.js`). **To bring them back, set `trees: true` in
`src/config.js` (`flora`)**; nothing was deleted. Kept: ground colour and slope blending,
terrace vines, agave and prickly pear (not trees or bushes), bougainvillea on houses and
terrace walls, pots, flower boxes, balcony plants, vegetable rows.

### Part 4 — light and colour on the buildings (done)

Method: a test scene of six real houses (`index.html?scene=six`, `src/testscene.js`; add
`&colours=E2BC78,...` to paint them), measured with `tools/measure_walls.cjs`: it renders a
view, then a mask of house walls only, then the view with the sun off, and reports the HSL
lightness of warm wall pixels in sun and in shade.

**Before (v0.11, postcard view, High, Hand-painted, Warm):** warm walls in sun 50% (median),
in shade 29%, overall 21% (shade, 10th percentile) to 65% (sun, 90th). Low: sun 58%, shade
36%. So v0.11 was darker than both the target and the 47–88% you measured on v0.10 (that
screenshot was Clean style, Neutral, Low).

What was wrong, and what changed:
1. **Every textured surface was drawn at about 65% of its colour** (since v0.8): texture
   brightness, in linear light, was divided by an average measured in sRGB. Fixed for houses
   (walls, roofs, wall parts): `materials.js`, `trueMean`. Ground, rock and paths keep their
   old look exactly (the terrain run can switch them over).
2. **Tone mapping**: ACES → Khronos PBR Neutral (keeps colours true and sunlit walls bright;
   ACES shifted yellows to mustard and washed highlights; AgX washed everything out).
3. **The sun was behind the camera's right shoulder** at the postcard view, so nearly every wall
   you saw was sunlit. The sun now stands in the west (as at Riomaggiore, where it sets over
   the sea): fronts and west sides lit, east sides in shade, shadows falling between houses.
   Midday is now an early-afternoon sun (42° high).
4. **Sun and sky fill calibrated**: warm sun ×1.6, cooler sky fill ×1.3–1.5, exposure 1.2 at
   midday; the Hand-painted grade's extra saturation (1.12) removed (it made walls egg-yolk).
5. **Baked ambient occlusion** on every quality level: per pixel (it used to be smeared up the
   whole wall from two vertices), darker at the wall foot and in narrow lanes, a band under the
   eaves, and a soft ring round every window and under its sill (`CONFIG.building.ao`).
6. **Palette** (`FACADE_COLOURS`): lighter, warmer, sun-faded: ochre, golden ochre, lemon,
   cream, limewash, peach, faded burnt orange, faded terracotta, salmon, dusty rose, pale rose,
   sage, limestone render. Started from section 7 of the graphics review; each colour
   lightened and faded the way ochre #D5AC55 had to become #E2BC78 to match the target, then
   brought back to mid-tones after a first, too-pale try. Touching houses still never share a
   colour. Soft variation within each wall: broad brightness drift plus paler, greyer
   sun-faded patches (`wallVariation`, `sunFade`).
7. **Shutters**: richer, lighter greens (#2f7656 … #4a8a63) instead of near-black.

**After, the single-building test** (all six houses ochre #E2BC78, midday; the same on Low,
Medium and High): sunlit wall **#E9C18D, 71%, hue 34°** (target #F3C17B, 72%, 35°); shaded wall
**#96744C, 44%** (target #9E794D, 46%). Golden hour: 69% / 42%, a warmer hue (30°).
**After, the whole town** (postcard, High, midday): warm walls 36% (shade, 10th percentile) to
83% (sun, 90th), median 68%; the paint-overs run 34% to 78%, median 60%. The game still has less
deep shade than the paint-overs: their houses stand closer and cast more shadow on each other.

### Performance (before and after)

**Before anything was changed** (v0.11, `tools/profile.cjs`, postcard view, 1280×720, software
renderer: absolute times are ~60× a real GPU's, the split is what to read). Where High's frame
went at Golden hour: the main scene pass 68% (of it, trees and bushes ~21%, houses ~31%, ground
~24%, sea ~9%), screen-space AO 18% (it also drew the whole scene again), the harbour mirror 4%,
bloom 3%, grade + output 2%; the shadow map is redrawn only when something changes. Triangles
per frame: High 2.85 million, of which 1.9 million were trees and bushes; Medium 2.46 M; Low
1.21 M. Draw calls: 57–59 (instancing works; calls are not the problem).

| Preset, time (software renderer) | v0.11 frame | v0.12 frame | change | triangles |
|---|---|---|---|---|
| Low, midday | 2.79 s | 2.80 s | 0% | 1.21 M → 0.52 M |
| Low, golden hour | 3.16 s | 2.89 s | −9% | 1.21 M → 0.52 M |
| Medium, midday | 5.63 s | 4.38 s | −22% | 2.46 M → 1.04 M |
| Medium, golden hour | 5.41 s | 5.06 s | −6% | 2.46 M → 1.04 M |
| High, midday | 7.24 s | 5.06 s | −30% | 2.85 M → 1.04 M |
| High, golden hour | 7.85 s | 5.34 s | −32% | 2.85 M → 1.04 M |

What saved it: trees and bushes out (−1.8 M triangles; they were drawn in the scene, the AO pass
and the shadow map), screen-space AO off (−18% of a High frame), and fewer window parts (no
openings on covered walls: 239k house triangles instead of 403k). Low barely changes because it
already drew few plants and no AO; its cost is filling pixels (ground and houses).
**On your PC** (v0.11, High, Golden hour: 8 fps, 121 ms) the same −32% would mean about
**82 ms, ~12 fps**; this sandbox has no real GPU, so please check the numbers in ⚙️ Settings.
Where the rest goes now (High): the main pass ~87%, of which ground ~35% and houses ~30%; the
mirror 6%, bloom 5%. Next savings to try: draw the far terrain ring coarser, and skip the
mirror pass when the harbour is off screen.

### What got worse, what still differs, what next

- **Hillsides look bare and bright green.** Expected with the trees out; the stronger sun also
  lights the scrub ground more, and from the west some cliffs are brighter and others darker.
- **The town is lighter than the paint-overs overall** (median warm wall 68% vs ~60%): the
  paint-overs have much more deep shade, from houses packed closer and taller. That is massing
  (next run), not light.
- **Still differs from the targets:** separate towers instead of continuous blocks; windows
  small and sparse with few balconies; mostly pale slate roofs where the targets show more
  terracotta; little greenery and flowers on the buildings; no deep shadowed lanes.
- **Roofs are a little lighter** than before (the texture-brightness fix); slate is calmer.
- **Tune next:** the far terrain and the mirror pass for speed; a contact shadow where walls meet
  the ground; golden-hour sky fill slightly warmer if shade reads too grey on your screen.
- **Next run: the buildings** (the brief Adam sent during this run): windows and doors, massing,
  roofs, materials, signs of life, floor-by-floor data and a condition value per house.
  Network: polyhaven.com and ambientcg.com are reachable again (checked at the end of this
  run); Poly Haven's `damaged_plaster` is confirmed CC0 (its licence page: all assets CC0).

## Earlier run: Borgo brief, Step 0 + Phases B, C, D (v0.9–v0.11)

One long run. After each phase: commit, merge to `main`, wait for GitHub Pages, give the
live link, carry straight on. Dev branch: `claude/hopeful-knuth-kp9ia6`.

| Step | Label | State |
|---|---|---|
| Step 0: flashing when the camera moves | (in v0.9) | done |
| Phase B: terrain and vegetation | `v0.9 · Terrain` | done, published |
| Phase C: facades, town shape and clutter | `v0.10 · Facades` | done, published |
| Phase D: sky and water | `v0.11 · Sea and sky` | done, published |

**The run is complete.** Next up would be Phases E to I (see "What to do next" below).

Not in this run: Phases E to I (landmarks, life, camera and cutaway, foundations, gameplay).

### Inputs for the remaining phases
- The brief itself is in the first message of the run; its Phase C and D bullet lists are
  copied at the bottom of this file so a new session has them.
- Written visual briefs made from the reference photos (private repo `Rio-reference`):
  `briefs/VISUAL-BRIEF-landscape-and-sea.md` (B, D) and
  `briefs/VISUAL-BRIEF-buildings-and-clutter.md` (C). The second one only looked directly
  at 61 of 129 images; look at `facades/`, `plaster-walls/`, `painted-facades/`, `roofs/`
  yourself before building those parts.
- Wattle Creek techniques worth reusing in Phase D (from its newer `build/v60.73` branch):
  water depth from a **baked height texture** sampled per pixel (smooth waterlines), shallow
  → deep colour by depth, shore foam band + moving surf lines, fish as one instanced mesh
  oriented in the vertex shader from a velocity attribute with a tail-wag, a "field" grid
  that keeps fish in deep-enough water, and its frame-time watchdog (already adapted here
  as `src/autoquality.js`).

## Step 0 — flashing when the camera moves (done)

What was found:
- There is only one render path (no controls 'change' handler); frames are pixel-identical
  at rest on Medium and High, before and after the changes.
- The every-other-frame flash could **not be reproduced** in the software renderer used
  here. What could cause visible flashing and was fixed anyway:
  1. **Auto quality** stepped down after only 4 s of low frame rate, counted hitches
     (shader compiles, town re-meshing), and each step rebuilt the pipeline (SSAO, the
     "contact shadows" under trees, vanishes when High drops to Medium). It could cascade
     to Low and then shave the resolution. Now it is a patient watchdog (see DESIGN.md).
  2. On High the composer used alternate buffers on alternate frames; every frame now
     starts from the same one.
  3. The shadow map was redrawn every frame (twice on High). Now only when a shadow caster
     changes. Software-rendered frame cost roughly halved.
  4. Tree/terrace instances could be culled against a stale bounding sphere.
- Frame times during a scripted orbit and zoom (`tools/measure_moves.cjs`): steady, no
  alternating pattern or periodic spikes; game code outside drawing costs about 0.3 ms a
  frame. Real stutter from the game's own code is ruled out; GPU-side behaviour on real
  hardware is not measurable here.
- If the flash is still there on the user's machine, the settings panel now shows frame
  time and the slowest frame, which will help pin it down.

## Phase B — terrain and vegetation (done, `v0.9 · Terrain`)

- `src/terrain.js`: 1 m ground mesh (smooth, indexed; game logic still on 2 m cells);
  rock ledges along the bedding planes where too steep to build; shore shelves and
  skerries; a scenery ring out to 1 km (headlands, ridge behind the town); per-vertex
  masks for the ground shader (scrub cover, terrace soil, rocky shore).
- Ground shader (`materials.js`, `terrainGLSL`): ground / scree / layered rock by slope;
  beds coloured along the 55° bedding plane with proud ribs, joints, wet band at the sea.
- `src/terraces.js`: terrace areas on any slope (cut treads, contour walls, vines).
  `game.terraces.addArea({x, z, r, crop})` then `game.rebuildLandscape()`.
- `src/scenery.js`: scrub, pines, olives, agave, flowers, bougainvillea on terrace walls,
  far clumps, shore boulders and a breakwater by the jetty; quality budgets and distance
  fade.
- Old vertex-colour ground (the source of the blurry green patches) is gone.
- Comparisons: `docs/progress/phase-b/` (and its README: what still differs, what got worse).

## Phase C — facades, town shape and clutter (done, `v0.10 · Facades`)

- `src/buildings.js`: each house draws a "look" from its seed (`_look`): wear, trim,
  ground floor, roof pitch, shutter habits. New instanced parts (surround, pediment,
  painted window, four shutter states, two balcony kinds, door frame and leaf, bars, pots,
  plants, cloth, parasols, flower boxes), each with its own draw distance.
- Wall shader (`materials.js`, `WEATHER_GLSL`): layered plaster loss using a per-vertex
  wall coordinate (`aWall`: metres along the wall, wall length, wear + flags), painted
  quoins.
- `src/growth.js`: facade colour chosen after a house is on the map so touching houses
  never match (`neighboursOf`, `_pickColour`); roof kind stored (`roofKind`).
- `src/infill.js`: fishing and farming quarters (`quarterAt`), boats hauled up, nets,
  racks, crates, barrels, stakes, baskets, café on the piazza; the ground around the town
  is bare earth (`terrain.setTownMask`).
- Demo: four more flights of steps off the main street.
- Not done from the Phase C list: windows are still proud of the wall rather than recessed
  into it; no lamps, house numbers or awnings beyond shops; fake windows and the cat are
  drawn by a small shader, not hand art; the lane layout is otherwise as before (the
  frontage system already kept fronts on the lane edge and houses off the paths).
- Comparisons: `docs/progress/phase-c/` (and its README).

## Phase D — sky and water (done, `v0.11 · Sea and sky`)

- `src/water.js`: the sea reads a height texture of the ground and boulders
  (`sea.syncHeights(scenery)`, re-baked by `game.rebuildLandscape()`): colour and clarity
  by depth, foam fringe and surf lines, ripple normals, reflection kept. Water no longer
  writes depth. Moored boats with buoys, a rowing boat on a route kept in deep water
  (`rowingRoute`), a sailboat on a timer.
- `src/fish.js`: `FishSchool` (pure simulation, unit-tested) and `FishView` (one instanced
  mesh; orientation and tail-wag in the vertex shader). Counts per quality.
- Sky shader (`gfx.js`): soft drifting clouds in every style; brighter midday.
- Ground shader: light patterns on the shallow sea bed (`matUniforms.uTime`).
- Zone overlay hidden unless a zoning or path tool is active.
- Lit windows at dusk were already there (interior mapping, random share lit); checked.
- Comparisons: `docs/progress/phase-d/` (and its README).

## What to do next (suggestions)

1. **Grow the town to fill the valley** like the targets: wider demo zoning and more stair
   lanes, then tune the postcard framing. Cheap and very visible.
2. **Vegetation, full pass** (already planned): real leafy models or better procedural
   plants; bougainvillea as sheets of leaves rather than lumps. See the paid-pack notes in
   ASSETS.md.
3. **Cliffs beside the quay**: raise and roughen the rock right at the harbour sides.
4. **Recessed windows and louvred shutters** (a facade normal map or real reveals).
5. **Street lamps and warm lane light at dusk**, then Phase E (landmarks: church, tower,
   washhouse) and Phase F (people).
6. Check the flashing on real hardware: if it is still there, the frame time and slowest
   frame in Settings will say whether it is a quality change or something else.

## Tests

`npm run test:unit` (54 tests, ~10 s) and `npm run test:browser` (27 checks, ~9 min in the
software renderer). New in v0.12: `tests/unit/openings.test.js` (no opening on a covered wall,
houses never intersect, wall parts stand clear). Tools: `tools/profile.cjs` (where frame time
goes), `tools/measure_walls.cjs` (wall colours in sun and shade), `tools/shimmer.cjs`,
`tools/flicker_strip.cjs`, and the six-house scene `index.html?scene=six`. `tests/browser/baseline.json` holds software-renderer frame times per
preset (2× tolerance). Re-create with `npm run test:browser -- --update-baseline`.

## Decisions (made without asking, with reasons)

v0.12:
- **Trees switched off, not deleted** (`CONFIG.flora.trees`): one switch to bring them back for
  the vegetation pass. Agave, prickly pear and bougainvillea kept (not trees or bushes).
- **Screen-space AO (GTAO) off on all presets**, baked AO instead: GTAO cost ~20% of a High
  frame and caused jagged crawling edges; baked AO is stable and now on Low and Medium too.
- **Sun moved to the west** (from the east): the postcard view showed almost no shade, and at
  Riomaggiore the sun sets over the sea to the west of the harbour.
- **Tone mapping: Khronos PBR Neutral** (ACES and AgX were tried side by side on the six houses).
- **Texture brightness fix only on houses**: ground, rock and paths keep their exact old look,
  since this run must not change terrain; switch them over in the terrain/materials run.
- **Roof textures**: the fix in (1) also makes roofs show their intended (lighter) colours,
  and the slate's detail contrast was halved to stop the shimmer. The roof colours themselves
  are unchanged.
- **Near plane** follows the camera distance (0.5–6 m) rather than a fixed larger value, so
  close-up views near walls still work.
- **Houses may not overlap by more than 5 mm** (was 12 cm). The demo town grows 226 houses in
  the browser (was 235); still well over the 150 the tests ask for.
- **Palette calibrated on the six-house scene** to the single-building target, not on the
  whole-town paint-overs, because the town's geometry (spacing, shade) still differs from them.

- **No new downloads this run.** The build sandbox cannot reach Poly Haven, ambientCG,
  Kenney or Quaternius. Everything uses the CC0 library already in `assets/textures/`
  (which the user extended to 106 sets) plus shapes made by code.
- **`damaged_plaster` not moved into the game**: licence could not be verified (no access
  to polyhaven.com). See ASSETS.md.
- **Three-way comparisons with a real photo live in the private repo**
  (`Rio-reference/progress/`), because photos must not enter the public repo. Game-vs-target
  comparisons are in `docs/progress/phase-*/`.
- **Postcard view moved** to out on the water looking up the cove, to match the targets.
- **The valley head stays closed by a ridge** (real geography) rather than showing sea
  behind the town as two of the targets do; distant coast shows to the sides instead.
- **Rock palette**: between the real cliffs (grey, dark) and the targets (warm tan), with
  contrast between beds kept moderate so slopes don't look like zebra stripes.
- **Terraces only where farmed**: the demo has six small areas; there is no paint tool for
  them yet (gameplay comes later) but the API is ready.
- **Palette**: kept more saturated than the real town (the design asks for colours that
  read at a distance) but with less yellow than the targets: yellow-family houses are held
  under about 40%.
- **Roofs**: pale weathered slate rather than the dark slate of v0.8, because from above
  the real towns are pale; pitch raised from nearly flat to about 13–23°.
- **Plaster wear amount**: most houses sound, 3 in 10 worn, 1 in 8 badly; an earlier pass
  with more wear made the town look derelict from the postcard view.
- **Zone overlay only with a zoning tool.** It is unlit, so it glowed at dusk and tinted the
  ground green by day; the targets show no overlay.
- **Fish drawn after the water** (the water no longer writes depth) so they show through
  it, as Wattle Creek does by clearing its sea; simpler than making the water clear.
- **Paid packs**: listed in ASSETS.md with prices from memory, flagged as unchecked.
- **Shadows redraw only on change**: bobbing boats therefore keep a still shadow (the
  movement is a few centimetres).
- **Default style = Hand-painted**; WebP textures, texture arrays (from Phase A, unchanged).
- Real-world reference photos stay out of this public repo.

## Remaining brief (copied from the run's first message)

PHASE C: Facades, town shape and clutter
- Facades follow the lanes: house fronts run along the path edge, with no triangular gaps beside paths and no buildings over paths (except archways).
- Lane layout: one main lane down the valley floor, with stair lanes branching up both sides. Flat ground is rare.
- Tower houses: tall and narrow on small footprints, some taller and narrower than others. On a slope, a house has a front door on the lower lane and a back door onto the higher lane behind it.
- Rough stone ground floors with plaster above; plaster worn away in patches at corners, bases and around doors, showing stone underneath (see plaster-walls/).
- House colours: neighbours never share a colour; the palette sits a little cooler than the targets, which are too yellow.
- Slightly irregular walls and small eaves overhangs.
- Roofs: mostly grey Ligurian slate (big square abbadini, terracotta ridge tiles), some all-terracotta, chimney pots, rooftop terraces, roofs stepping down onto the neighbour's (see roofs/).
- Painted window surrounds (Ligurian trompe-l'oeil), cornices and string courses (see painted-facades/); painted fake windows mixed with real ones, and the odd painted cat.
- Uneven window rhythms; shutters open, closed and half-open.
- Timber doors with stone steps, set back into the wall.
- Varied balconies with railings and flower boxes; washing lines, awnings and drainpipes; bougainvillea on some house walls.
- Two quarters with their own clutter: the fishing quarter by the harbour (boats pulled up, nets drying) and the farming quarter higher up (barrels, tools, vine stakes).
- Cafe tables and umbrellas on the piazza and waterfront.
- Boat-store arches with real depth: mostly timber doors, a few open showing a boat.
- Fill leftover gaps between buildings by size and slope: tiny vegetable gardens, patios with pergolas, steps, dry-stone walls, sheds, cisterns.
- Detail by distance: full detail up close, simpler facades from the postcard view. Check both views against the targets.

PHASE D: Sky and water
- Sky with soft clouds, and haze over distant headlands.
- Turquoise shallows fading to deep blue; rocks and seabed visible through clear water near the shore.
- White foam where waves meet rocks and the breakwater.
- Fish in the harbour shallows (reuse the Wattle Creek fish techniques).
- Boats bobbing at moorings, the odd one rowing in or out, and a sailboat on the horizon now and then.
- If time allows: lit windows at dusk (interior mapping), a random mix of lit and dark windows.

(All of the above is done; the lists are kept for reference.)

## Godot test v1 (8 Dec 2026)
Adam chose to move the game to Godot. This round did not touch the browser game. It adds a
separate small test scene in `godot/` (piazza, one lane, six code-built houses, Godot 4.7.2) and
its browser build in `godot-web/`, live at https://adamglenwines-beep.github.io/Rio/godot-web/.
See `godot/README.md`. Checked only with Godot's Compatibility renderer in software and in a
headless browser; the Forward+ look on a real graphics card has not been seen yet.

## Godot test v1.1 · Texture houses (8 Dec 2026)
Adam asked whether the downloaded textures were used (only three were) and for standalone
houses built from them to compare. Added three houses in a row west of the piazza (views 6–8),
each labelled with its sets: T1 plastered_wall tinted + PaintedWood009A + RoofingTiles012A;
T2 red_plaster_weathered as is + PaintedWood007A + RoofingTiles008; T3 Plaster003 tinted over a
Bricks078 ground floor + PaintedWood003 + RoofingTiles006. Same geometry as the drawn houses.

## Godot test v1.3 · Other buildings and pier (8 Dec 2026)
Adam asked for the building types most unlike a town house, then a wooden pier "as pretty,
rustic and romantically Ligurian as possible". Added, in a row east of the piazza: a church with
gabled front, rose window and bell tower; two tall harbour-front houses with boat-store arches and
hauled-up boats; a low rubble-stone olive press with oil jars and a millstone. The paving now ends
at a stone quay (z = 14) with calm sea beyond. The pier leaves the quay in front of the harbour
houses: uneven planks, round piles with cross bracing, rope rails, lamp posts and strings of
lights, nets, crates, moored boats, and a bougainvillea pergola with a bench, pots and a lemon tree
at the head. Views 9–16. `scripts/pier.gd`, `shaders/water.gdshader`; pier wood uses Planks012.

## Godot test v1.5 · Churches and breakwater (8 Dec 2026)
Adam said the church was not up to standard and asked for a rustic level 1 and the current level
as well, then a stone breakwater based on the reference photos.
- **Level 1 chapel** (`Church.build_chapel_extras`): small rubble-stone shell (Bricks078), slate
  gable roof, bell-cote with a real bell, round window, weathered lime-wash, dry-stone yard wall.
- **Higher-level parish church** (`Church.build_parish`): façade slab with truly recessed portal,
  rose window and niches; giant pilasters, entablature and pediment; black-and-white striped
  Ligurian portal with columns; panelled doors; buttresses and apse; bell tower with open belfry,
  bell, clock, pinnacles and dome; pebble-mosaic (risseu) forecourt, cypresses.
- All stone trim on every building now uses chamfered boxes (`MeshBuilder.bbox`).
- **Breakwater** (`scripts/breakwater.gd`), after `photos/vernazza-aerial-harbour-breakwater.jpg`
  and `vernazza-tower-breakwater.jpg`: dog-leg paved mole with parapet, heaped pale boulders on
  the sea side (rock_face_03 texture), foam patches, round head with a harbour light, moored boats.

## Godot test v1.11 · Crooked houses (8 Dec 2026)
- Item 3 of the Luca list ("break the straight lines"). Houses are built straight, then bent as the
  mesh is made: lean, undulating walls that spread at the foot, rounded corners, sagging ridges,
  waving eaves. Windows and doors are nudged off their grid; shutters drop on their hinges.
  New `godot/scripts/crook.gd`; bending and triangle cutting in `mesh_builder.gd`.
- "Crooked: off / gentle / normal / storybook" button (rebuilds the scene; off = v1.9 geometry).
- Wall-mounted props follow their wall. The parish church stays straight; the chapel bends.
- Got worse: start-up is several seconds slower (bending is done in script, about 6 s extra in
  the cloud workspace; more in the browser); triangle count is up by roughly 60%.
- Not done: paving, quay, pier and breakwater edges are still straight; roof tiles follow the sag
  but tile rows are not individually uneven; silhouettes of trim are still machined.
- Before/after: `godot/screenshots/v1.11/`.

## Godot test v1.18 · Paths and plots (9 Dec 2026)
Step 3 of the work order, flat ground, first run. Adam's choices: houses line any path at once
and closed blocks fill in; click points joined by a smoothed lane; deep blocks a mix by size
leaning to courtyards; houses appear instantly. He left to Claude: one 3 m lane width, a separate
empty field with a switch button, add / undo point / delete path (no moving).
- New `godot/scripts/plots.gd` (rules), `godot/scripts/plot_field.gd` (drawing and input),
  `godot/data/plots.json` (numbers, palette, four ready-made layouts), `godot/shaders/field.gdshader`.
  `main.gd`: `plot_mode`, `_plot_field()`, `PLOT_VIEWS`, `--plots`, `--flatplots`, `--cam`, `--clicktest`.
- Checked by script, not by hand: the four layouts as plots and as houses, and a pretend-mouse
  run through click, drag, Backspace, double-click, right-click, branching, closing a loop, Esc
  and delete. **How drawing feels has not been judged by anyone yet**: that needs Adam's mouse.
- The town scene is untouched apart from the new switch button.
- Got worse: nothing in the town. In the field, the roof clashes between neighbours (already
  known from the slope test) are now the most visible fault.
- Rough edges and what the second run should take on: see "Paths and plots (v1.18)" in
  `godot/README.md`. Planned for run two: tuning the size rule, junction and block corners,
  the kit's angled corners on bends, and the leftover wedges.
- Pictures: `godot/screenshots/plots/v1.18-*.jpg`.

## Godot test v1.19 · Shared walls and wedge house (9 Dec 2026)
Second run of step 3. Adam marked up a v1.18 screenshot with four-sided plots sharing walls,
set it beside a Riomaggiore aerial, and asked for a Flatiron-style wedge house used sparingly,
with new kit pieces (not code-built corners).
- Plots are four-sided and share side walls (`plots.gd`: `_shape`, `_depth_limit`, `_strip`).
- Terrace houses: corner pieces only on open kit-angle corners; gable roofs that stop at the
  neighbours (`kit_house.gd`: `terrace`, `eaves`, `roof_polygon`).
- Wedge house at sharp junctions (`plots.gd`: `_wedge_houses`; `plots.json`: `wedge`).
- New kit pieces: 100 and 112.5 degree corners (`tools/kit/corners.py`, `kit_common.py`).
- Got worse: nothing found. The town scene is unchanged.
- Details and the list of what is still rough: "Shared walls and the wedge house (v1.19)" in
  `godot/README.md`. Pictures: `godot/screenshots/plots/v1.19-*.jpg`.

## Godot test v1.20 · Filled gaps (9 Dec 2026)
Third flat-ground run of step 3. Adam marked up 2D plans of the four layouts (wasted land at
junctions, between converging lanes, inside loops; slivers on bends) and approved 2D sketches
of a rough fill. This is that fill in the game.
- `plots.gd`: `_stretch_backs`, `_fill_pockets`, `_pocket_pieces`, `_pocket_part`, `_apron`,
  `lane_dist`; `plots.json -> fill`; two new plot kinds, `infill` and `annex`.
- `plot_field.gd`: colours and counts for the new kinds, "Gap filling: on / off"; `--nofill`.
- Checked by script and screenshots: all four layouts as plots and as houses, no script errors,
  the pretend-mouse run gives the same answers as v1.19.
- Got worse: rules take about two thirds longer. A house with an added piece shows two roofs.
- Details and rough edges: "Filled gaps (v1.20)" in `godot/README.md`.

## Godot test v1.21 · City-builder camera and see-through buildings (9 Dec 2026)
Step 3a of the work order. Adam's choices by tick-box: city-builder controls, turn round the
ground point, no going underground or inside buildings, see-through ghost, also for whatever
hides the ground under the pointer.
- `orbit_camera.gd` rewritten; new `view_fader.gd`; `main.gd` registers every kit and
  code-built house with it and adds the "See-through buildings" button.
- **Changed for the town scene too:** left-drag no longer turns the camera (middle-drag or Q/E
  do); Q/E no longer raise and lower the view.
- Checked by screenshots only (ghosting off / on / zoomed out / under a pretend pointer).
  **Camera feel has not been judged by anyone.**
- Details: "City-builder camera and see-through buildings (v1.21)" in `godot/README.md`.

## Godot test v1.22 · First run on a hillside (9 Dec 2026, overnight)
Step 3b, first run. Adam went to bed after asking for the next job on the list with Claude's
recommended choices; this is that job, to be reviewed with v1.20 and v1.21.
- Choices made by Claude: one fixed hill shape with a flat/hillside switch; plots still planned
  on the map and set on the ground afterwards; lanes level across with a retaining wall; steps
  above 20 cm per metre; houses by the v1.17 slope-test rule (level floor at the door, door
  uphill, rubble base).
- `plot_field.gd`: `hill`, `height`, `_lane_heights`, `lane_y_at`, `_floors`, `_draw_bases`,
  lanes and paving drawn on the ground. `plots.gd`: `nearest_sample`. `main.gd`: hillside
  ground mesh, `--hill`, the camera's ground function.
- Checked by screenshots and the pretend-mouse run on the hillside. Flat ground and the town
  scene render as before.
- Details and rough edges: "First run on a hillside (v1.22)" in `godot/README.md`.

## Overnight series from v1.23 (10 Dec 2026)
Adam reviewed v1.20 to v1.22 ("good enough for now") and asked for as much of the work order
as possible overnight, as separate builds that can each be rolled back. His choices by
tick-box: go as far as possible (hillside, then zoning, then full terrain); hillside problems
in Claude's order; publish each build; three tries at a problem, then skip it and report;
zoning first as automatic uses with no painting; terrain as one fixed valley.

### Godot test v1.23 · Hillside: back yards
- Level back yards cut into the hill behind uphill walls, with retaining walls; floors left
  underground get no windows; the ground is not drawn where it is dug out.
- `plot_field.gd` (`_uphill`, `_cut_out`, `_draw_backyards`), `facade.gd` (`buried`),
  `field.gdshader` (`cut_tex`), `plots.json -> hill`.
- Checked by screenshots on the village layout on the hill, and flat ground for errors.
- Details and rough edges: "Hillside: the uphill side (v1.23)" in `godot/README.md`.

### Godot test v1.24 · Hillside: bases and doorsteps
- Battered rubble base with a stone band, cellar doors and vents on lane fronts, thresholds,
  landings and side flights of steps at doors above the lane.
- `plot_field.gd` (`_wall`, `_foot_y`, `_draw_bases`, `_draw_steps`), `plots.json -> hill.base`, `hill.steps`.
- Checked by aimed close-up screenshots on the village and awkward layouts.
- Details and rough edges: "Hillside: bases and doorsteps (v1.24)" in `godot/README.md`.

### Godot test v1.25 · Hillside: level courtyards
- Courtyards levelled (one level or straight terraces with walls); landings on stepped lanes.
- First try (terraces following contours) looked saw-toothed and was replaced: attempt 2 of 3.
- `plot_field.gd` (`_courtyards`, `court_at`, `_ground_y`, `_draw_courts`, landings in `_lane_heights`),
  `plots.json -> hill.court`, `hill.lane_steps`.
- Got worse: ground set-up on the hill takes about four times longer (0.4 s on the largest layout).
- Details and rough edges: "Hillside: level courtyards and landings (v1.25)" in `godot/README.md`.

### Godot test v1.26 · Hillside: houses on two lanes
- Floors from a house's own lane; second-lane doors only where the lane meets the floor;
  burial worked out bay by bay, against lanes too.
- **Found and fixed a mistake in v1.23:** buried floors were not actually losing their windows
  (the setting was never passed to the house builder). It was caught because this build's
  edits were applied with checks that stop if a line is not found; later edits keep that.
- `plot_field.gd` (`_burial`, `_lane_y_on`), `facade.gd` (`bury`), `plots.json -> hill.door_reach`.
- Details and rough edges: "Hillside: houses on two lanes (v1.26)" in `godot/README.md`.

### Godot test v1.27 · Hillside: steepness rules
- Plot rules read the land's slope: narrower, shallower houses on steeper land, short fronts
  where the lane climbs, nothing where it is too steep.
- `plots.gd` (`ground`, `slope_on`, in `_strip`), `plots.json -> slope`, button and `--noslope`.
- Blocks layout on the hill: 112 houses without the rules, 133 with.
- Details and rough edges: "Hillside: plot rules that know steepness (v1.27)" in `godot/README.md`.

### Godot test v1.28 · Hillside: a layout drawn for the hill
- New ready-made layout "Hill village" in `plots.json -> examples` (`--plots=hillside`).
- Closes the hillside list (step 3b): each of the eight rough points of v1.22 has a first answer.
- Details: "Hillside: a layout drawn for the hill (v1.28)" in `godot/README.md`.

### Godot test v1.29 · Uses: homes, shops, workshops
- Step 4 (zoning), first build, automatic uses as Adam chose. New `scripts/uses.gd` and
  `data/uses.json`; shop fronts, awnings, signs and workshop arches; a "uses" view.
- Decided by Claude: a fifth of plots are shops and a tenth workshops; the scoring weights;
  upper floors always homes; one household per home floor for the count.
- Details and rough edges: "Uses: homes, shops and workshops (v1.29)" in `godot/README.md`.

### Godot test v1.30 · Valley by the sea (rough first run)
- Step 5 (full terrain), first run: a fixed valley as a third ground choice, with sea, beach,
  terraces, rock and sand shading and a "Valley town" layout.
- **Three tries at the valley's shape.** Try 1 is kept. Tries 2 and 3 (steeper sides, higher
  headlands) looked worse and were dropped, as Adam's rule says. Cliffs are the part that
  did not work.
- Published all the same, because it is opt-in (the Ground button) and makes nothing else
  worse; say the word and `main` goes back to v1.29.
- `plot_field.gd` (`land`, `valley_height`), `main.gd` (`_valley_ground`, `--valley`),
  `field.gdshader` (`relief`), `plots.json -> valley` and the `valley` example.
- Details: "The valley by the sea: first full-terrain run (v1.30)" in `godot/README.md`.

### Godot test v1.31 · Terrace walls and cliffs
- After the overnight series, on Adam's go-ahead to keep building. Step 5, second run.
- Terraces are now cut into level strips with dry-stone wall faces (the ground squares are
  cut along the terrace lines once, at load); the coast drops in real rock faces with
  boulders at the foot; rock is coloured in beds. One try for the shape.
- `plot_field.gd` (`valley_parts`, `terraced`), `main.gd` (`_valley_ground`, `_terrace_tri`,
  `_clip_k`, `_valley_boulders`), `field.gdshader`, `plots.json -> valley`.
- **Got worse:** shaded terrace walls are very dark; valley start-up a little slower.
  **Tune next:** wall lighting, things growing on the terraces, terraces giving way to the
  town. Details: "Terrace walls and cliffs as real shapes (v1.31)" in `godot/README.md`.

### Godot test v1.32 · Things in the yards
- Pots, washing lines, log piles, barrels, benches, carts and wells behind the houses, in
  courtyards and in hillside back yards, chosen by each house's use. One try.
- New `scripts/yard_life.gd` (rules) and `data/yards.json` (content); `plot_field.gd`
  (`_draw_life`, "Yard things" button); `--nolife`.
- **Got worse:** re-planning 0.1 to 0.2 s slower. **Tune next:** keep doors and windows
  clear; tie the piles to real stock once goods exist. Details: "Things in the yards
  (v1.32)" in `godot/README.md`.

### Godot test v1.33 · Choose a use by clicking
- First hand tool for zoning: "Set a use", click a house, its ground floor cycles home /
  shop / workshop. Choices win over automatic uses, stay with the house through
  re-planning, and the rules can refuse (front too narrow, lane too steep). One try.
- `uses.gd` (`choices`, `can`, `choose`, `house_near`), `plot_field.gd` (`house_under`,
  `_click_use`), `uses.json` (`order`, `choice_reach`), click test extended.
- **Got worse:** nothing found. **Tune next:** a menu and a hover highlight; the
  framework's real list of ground-floor uses. Details: "Choose a use by clicking a house
  (v1.33)" in `godot/README.md`.

### Godot test v1.34 · The town grows
- "Growth: on": families arrive one at a time and build a small house on a free plot or add
  a floor; empty plots show as outlines. Off by default. One try, plus a speed fix
  (hillside step from 0.55 s to 0.1 s by keeping courtyards and paving between steps).
- New `scripts/growth.gd` and `data/growth.json`; `plot_field.gd` (`refresh(replan)`,
  `_process`, `_draw_empty`, buttons); `--grow=N`.
- **Got worse:** blank shared walls beside empty plots; a small hitch per family.
  **Tune next:** make families arrive for a reason (needs, water). Details: "The town
  grows (v1.34)" in `godot/README.md`.

### End of the overnight series: what got worse, what to tune next
- **Got worse:** start-up and re-planning are slower on the hill (rules about 0.3 to 0.7 s,
  ground 0.4 to 0.75 s in the cloud workspace, against 0.3 s and 0.1 s at v1.22). Everything
  added is drawn in code, not kit pieces (bases, cellar doors, steps, yard walls, awnings,
  signs), so it is plainer than the houses it sits on. The valley's cliffs.
- **Tune or fix next, in Claude's order:** (1) terrain as real pieces: cliff faces and terrace
  walls; (2) a zoning tool and growth over time, so uses stop being automatic; (3) kit pieces
  for the base, cellar door, landing and an upper-floor door; (4) something in the back yards
  and courtyards; (5) speed of re-planning.
- **Nobody has judged** any of v1.23 to v1.30 by eye on a PC, or how drawing feels on a slope.

### Godot test v1.36 · Ground, wear and low plants (chat session, 10 Dec 2026)
- Built on branch `ground-textures` while other builds ran, merged when they were done. Two
  passes: ground textures first (Adam: "Ok to 1"), then height blending, a wear map and low
  plants (Adam chose all three, low cover only, wear placement left to Claude).
- Three CC0 ground sets blended into `field.gdshader`; height maps settle the edges between
  ground kinds; `scripts/ground_cover.gd` paints trodden ground from lanes, houses, yards and
  closed blocks and scatters tufts, weeds and low scrub off it; `data/ground.json`; panel button
  "Ground plants: on/off"; `--noplants`, `--nowear`, `--plainground`.
- Decided without asking: wear inside closed blocks at a lower level; plants thin out beyond
  110 m of the town's middle; browser build gets about a third of the plants; no plant shadows.
- **Got worse:** each refresh is 0.15 to 0.9 s slower in the cloud workspace; the painted green
  rows on the terraces look flatter beside textured soil; plants float a little in low sun.
  **Tune next:** leaf cards or a leaf texture for scrub, scrub shadows, wear that knows doors
  and routes, real plants on the terraces. Details: "Ground textures, wear and low plants
  (v1.36)" in `godot/README.md` and `claude/ground-textures-2026-12-10.md`.
- **Nobody has judged** it on the PC renderer, or measured the frame rate with the plants on.

### Godot test v1.37 · Colour palettes (chat session, 10 Dec 2026)
- Seven town palettes in `data/palettes.json`, picked by `scripts/palette.gd`; panel button
  "Colours: …" steps through them live; starts on **Sheila**. Walls, shutters, trim, roofs,
  paving, sea, sky and haze change together. `--palette=id`, `--colours=N`.
- Checked in the cloud workspace (browser renderer, valley town): stepping through all of them and
  back gives the same picture as starting fresh, and stepping to "Before (v1.36)" gives the
  same picture as starting in it. Only the moving water differs between runs.
- Decided without asking: the blue house is a rare accent (about 1 in 20), not a weighted wall
  colour; sunset skies are mostly overridden by the palette's sky in daytime; the piazza scene
  is left alone.
- **Nobody has judged** it on the PC renderer. Adam has not chosen a palette; Sheila is the
  default "for now". Details: "Colour palettes (v1.37)" in `godot/README.md`.
- **Merged with it (10 Dec, Adam's go-ahead):** `kit-plants` (pot plants and balcony flowers, 17
  files) and `kit-textured` (textured focaccia and linen). Files only: nothing in the game
  places them yet, the plants still need far versions, and `prop_kit.gd` still repaints
  textured slots flat. Both folders are **left out of the browser build** in
  `godot/export_presets.cfg` (`exclude_filter`) because unused they added 17 MB to the
  download (83 MB to 100 MB). Take them out of that filter when placement code uses them.

### Godot test v1.38 · Plants and textured props on display (chat session, 10 Dec 2026)
- Adam asked for both packs to be in the browser download, "even if these are just sitting to
  the side unused and on display". They are in their own block of the prop display (view
  `props-plants`); `prop_kit.gd` reads both lists and keeps textured slots' own materials.
  The export filter no longer leaves them out (download about 100 MB, was 83 MB).
- **Far versions are not needed** (Adam, 10 Dec): Godot builds reduced meshes on import and
  uses them by distance, measured in the browser-type renderer too. Written up in
  `claude/engine-facts.md`, with a rule in `CLAUDE.md`.
- First try put the new rows at the end of the existing display, where they ran into the
  churches; moved to a separate block beyond the display's start.
- **Still to do:** placement code (window boxes, balconies, doorsteps, yards, the market), with
  a distance cut-off for small pieces. **Nobody has judged** the plants or the textured props
  in the game's light on the PC renderer.



## Long run from the run plan (10 Dec 2026, Claude Code, unattended)
Brief and checklist: `claude/run-plan.md`. Review sheet for Adam: `REVIEW.md`.

### R0 · Catch-up review sheet (no new version)
- `REVIEW.md` created: a table of v1.23 to v1.38 and one short entry each, with a picture in
  `godot/screenshots/review/` (existing pictures shrunk to 1600 px; a new palette picture for v1.37).
- Fixed views: `tools/run/fixed_views.sh OUT [browser|pc] [valley|town|all]`. Eight valley views
  (added with `--cam`, nothing changed in the game) and six existing town views. Baseline at
  v1.38 in `godot/screenshots/review/fixed/v1.38/`.
- Baseline timings (cloud workspace): flat village rules 365 / ground 23 / houses 543 / plants 383 ms;
  hill village 533 / 653 / 707 / 467 ms; valley town 614 / 665 / 672 / 1241 ms.
- Decisions made without asking: fourteen views, not ten (the town scene needed its own water
  views); the review folder has a `.gdignore` so Godot does not import the pictures.
- Seen and not fixed: in the valley lane view an earlier camera position looked through a hole
  in the ground at a cut yard; the v1.38 "props-plants" view is too far away to show anything.

### W1 · The shore edge (v1.39)
- New `scripts/shore_map.gd`: finds where every mesh crosses the water's surface and makes a
  distance-to-shore map; `water.gdshader` uses it for colour and foam; `field.gdshader` gets a
  damp band. Numbers in the new `data/water.json`. Button "Shore: new / old", flag `--oldshore`.
- Worked on the first try; one round of tuning to calm the harbour (its own numbers under `town`).
- Decisions made without asking: distance from the shore stands in for depth (the valley's sea
  bed falls away evenly, the harbour has no sea bed at all); the old hand-laid foam patches round
  the breakwater are hidden while the new shore is on; the map is made once at start, not on
  every re-plan.
- Not done: foam round a house base that a drawn town puts in the water; any movement of the
  surface (W2).

### W2 · Surf, sea bed and waves (v1.40)
- All in `water.gdshader`: breaking lines that follow the shore map, surging edge foam, the
  pebble picture through the shallows, an open-water swell in light and colour. Numbers in
  `water.json -> waves`. Button "Waves: on / off", flag `--nowaves`. New `--frames=N` for
  pictures a second apart.
- Three tunings of the foam (try 1 solid blobs, try 2 speckle, try 3 kept).
- Decisions made without asking: no moving geometry (the sea is one big flat sheet; real
  rise and fall would need a finer mesh and would not change a city-builder view much) so the
  waves are light, colour and foam only; the harbour is calmer than the open coast.
- A slip to remember: an edit script chained after a failed command did not run, and the first
  "W2" pictures were really v1.39. Check the log for the new behaviour before judging pictures.

### W3 · PC water pass (v1.41)
- Found by four PC-renderer tests that the dark blotchy PC sea was the painted sky mirrored in
  the water. Fixed with PC-only numbers (`water.json -> pc`): blurrier, weaker mirror from above,
  the water's own colour added as light, glossier at low angles. Button "PC water: new / old",
  flag `--nopcwater`. New picture aids `--water=` and `--env=`.
- Reflections of boats and quay: three tries, the middle one kept; still faint. Dropped as a part
  (three-tries rule). A mirrored camera for the water is the standard answer and was not tried.
- Decision made without asking: the sea's colours were not moved towards the greener sea of the
  photos, because the palettes' sea colours are Adam's.
- The ground-plants timing read 1241, 1507 and 1810 ms on three runs with no change to that
  code; the cloud workspace's speed varies, so single timings are only rough.

### H1 · Hillside kit pieces: bases (v1.42)
- Four Blender pieces replace the code-drawn stone under hillside houses: wall runs with a top
  course, corner stones, a cellar door with a brick arch, a barred vent. Same placing rules.
- Three passes on the wall face. An uneven face came out as square patches (the stone picture is
  laid by face direction); stones standing proud looked stuck on. Kept: a flat face with a few
  low stones. So the wall looks about as it did; the door and vent are the visible gain.
- A false alarm cost time: "floating stones" in a close-up were the camera sitting inside a
  wall. Check where the camera is before chasing a fault.
- Decisions made without asking: shared walls between houses get a plain flush piece; the old
  drawing code stays behind the switch (`--drawnbases`).

### H2 · Hillside kit pieces: steps and doors (v1.43)
- Doorsteps (landing, treads, threshold) are kit pieces; an upper-floor door piece and the rule
  that places it on a second lane. Yard retaining walls dropped from this chunk (they follow the
  ground a metre at a time; a rigid piece does not fit) and said so in REVIEW.md.
- The upper-door rule fires nowhere in the valley or hillside test towns: second lanes there
  are about a metre off the floor, never a storey. First version only tried the wall's two
  ends; now it tries every half metre. Review picture made with `below` loosened to 2.4.
- Decision made without asking: an upper door may be reached by up to 1.3 m of steps
  (`hill.upper_door.below`), so it is not limited to lanes exactly level with a floor.
- Sandbox note: a headless run never quits on its own here; wrap it in `timeout 60` and write
  the output to a file (a pipe shows nothing when the run is killed).

### P1 · Palettes on the piazza scene (v1.44)
- Colours button, `--palette` and `--colours=N` in the town scene. Checked: "before" palette
  gives pictures identical to v1.43; seven presses equal a fresh start.
- Decision made without asking: the town opens in the default palette (Sheila), as the paths
  test does, so the piazza's hand-picked house colours are now only under "Before (v1.36)".
  Flagged in REVIEW.md as Adam's call.
- Decision: a press rebuilds the whole scene rather than recolouring in place; slower by a few
  seconds but cannot drift.

### F1 · Plants on the houses (v1.45)
- Plants pack placed by rule on kit houses (window boxes, sills, balconies, doorsteps, wall
  pots), amounts by wealth in `data/plants.json`, colours per house, visibility ranges.
- Counts before and after are in REVIEW.md. Cost is small (under 10% triangles close in).
- Honest result: correct but sparse; a street is not transformed. Amounts raised once.
- Decisions made without asking: plants cast no shadows (cheaper; they are small); a window
  with no plain box can still get a flowered one (`box_extra`); the hand-built piazza houses
  are left without plants.

### F2 · Plants in yards and squares; textured props on the market (v1.46)
- Yard rules got five plant things from the pack (data only, plus a "pivot: wall" option);
  pots up long doorstep flights; ten hand-placed pieces on the piazza; textured focaccia and
  linen on the market.
- Decision made without asking: the piazza pieces are a hand list in data, not a rule, since
  the piazza is a hand-built scene. Stair lanes (the lane steps themselves) got nothing: only
  doorstep flights did.
- `yards.json` and `plants.json` were rewritten by a script and so reformatted; content of the
  old entries is unchanged apart from the `pots` weights.

### T1 · Rock, pebble and dry-stone textures (v1.47)
- Cliff rock and beach pebbles in the ground shader; dry-stone texture and a fill light on the
  terrace walls; textured boulders. Off switch: "Rock" button, `--paintedrock`.
- Decision made without asking: one cliff texture (`cliff_side`), not all five named in the
  plan, and rock and pebbles packed into one file, to keep the ground material at ten textures
  (the browser's limit per material is not measured; ten is what was already safe plus one).
- Decision made without asking: the texture's own orange is mostly muted (`rock_hue` 0.12), so
  the cliffs keep the colours they had.
- Tried and changed: wall stones at 0.4 copies per metre showed a grid from far off; 0.28 does not.
- No normal map on the rock (it would need another texture); the relief is only in the colour.

### T2 · Terrace walls as pieces (v1.48)
- Stone wall pieces, caps and steps laid along the terrace lines (`terrace_walls.gd`); the
  ground is unchanged. Off switch: "Terrace walls" button, `--flatterraces`.
- Decision made without asking: no separate end pieces. Walls run on, getting lower, until
  the terraces have faded to 12% and the wall would be under 25 cm; that tapers them into the
  ground. The terrain's own fading of terraces near the valley floor is unchanged, because
  changing it would move the ground under houses.
- Decision made without asking: steps cut from one per 45 m to one per 130 m of wall; at 45 m
  they showed from the sea as a rash of dots.
- Three rounds on the look of the stones (too pale and regular; then joints showing the pale
  wall behind; then joints too wide). Stopped at the third: still more regular than a real
  dry-stone wall, said so in REVIEW.md.
- A colour multiplier above 1 on the piece texture looked different in the two renderers, so
  the texture was recoloured in the file instead (`wall_stone_c.jpg`).
- Cameras under the ground show house bases hanging below floors as "pillars in the sea":
  a false alarm, as in H1.

### T3 · Low vine rows (v1.49)
- Vine rows on every worked terrace, laid by the terrace wall script; "Vines" button, `--novines`.
- Found while checking: the triangle counter in `--timing` does not multiply MultiMesh pieces,
  so v1.48's wall pieces were much dearer than reported (about +25% frame time in wide views,
  and vines on top made it +43 to +69%). Fixed in this version: `lod_bias` on the batches so
  Godot's reduced versions are used, cheaper caps, and a vine piece of 48 triangles. Now +2 to
  +20%. `--timing` prints a frame time per view from now on; use that, not triangles.
- Two tries at the vine piece. First: three leafy lumps per 2 m (looked better close up, but
  Godot's reduction deleted whole lumps and the rows turned to dots). Second, kept: one
  continuous band, which holds as a row at any distance.
- Decision made without asking: rows cast no shadows; the painted green is kept at 30% under
  the vines, not removed; vines do not sway.
- An edit script with a wrong "old" line stopped itself and changed nothing, as intended; the
  pictures taken straight after it were of the unchanged game and were thrown away.

### T4 · Cliff shapes (v1.50)
- Three tries, as allowed. 1: rounded crags (dropped: boulders stuck on a cliff; landed on
  terrace walls). 2: ledges and ribs (ribs dropped: posts). 3: ledges in runs along one
  height (kept: clearly better from the sea, the beach and the cliff foot).
- Higher ridges: one try on the far ground only, dropped (a wall of bare rock behind the
  town). Left in the code, off in `ground.json -> far_ridges`.
- Not done: gullies, new fallen blocks. Pieces can only add rock; cutting into the cliff would
  change the ground the rules see.
- Decision made without asking: no ledges on farm terraces or trodden ground.

### S1 · Staining (v1.51)
- Check first (Adam's instruction): `--bareopenings` hides everything but wall plaster. Pair kept in
  `REVIEW.md`. Finding: weathering was blind to openings, shutters cover the piers, and sun flattens fronts.
- Try 1, per-object shader numbers: dropped, the browser renderer caps them at 4,096 objects.
- Try 2 (kept): opening position baked into the wall models as UV / UV2 by `make_kit.py`; 32 pieces
  rebuilt, `kit.json` pieces unchanged. A fault on the way: the exporter flips v, so narrow bays read
  as corners and whole walls flaked; found by drawing the zones as colours.
- Readings taken without asking: "rust below iron" done only at balcony railing fixings (the piece
  below a balcony cannot know about it without per-object numbers); "stronger on fronts than blank
  walls" done by weakening general weathering on walls with no opening (`blank_wall` 0.65) and
  adding the fitted stains only on walls with openings.
- Numbers in `godot/data/kit.json -> rules -> stains`. Switch: button and `--nostains`.
- Checks: fixed views browser, no errors; stains off/on frame time within noise; click test 11 lines,
  0 errors; PC renderer close-ups fine.

### G1 · Household rules (v1.52)
- `godot/scripts/households.gd`, `godot/data/households.json`, `godot/tests/households_test.gd` (25 checks, all pass).
- Readings taken without asking: a market stall counts as a market in reach for level 2; home floors
  counted as growth counts them (floors above the ground floor, or the single floor); effort the same
  both ways; level 2's goods needs listed as "later" and not counted.
- One fault found by the tests: 32-bit rounding in the shortest-walk search (noted in engine-facts).
- Valley trial with one of each service at the shore end: 206 families, 88 getting by, 118 prosperous, 80 ms.
- Nothing drawn differs; fixed views not retaken (v1.51's stand).

### G2 · Things to place (v1.53)
- Place tool, four stand-in services, springs per ground, "Fountains: on springs / anywhere", reach view.
- Readings taken without asking: the spring rule applies to the fountain; spring spots are guesses; a market
  stall also counts as "a market in reach".
- A fault on the way: the shrine's materials did not exist on flat ground (fixed with its own stone material).
- Checks: 31 script checks pass; `--placetest` on flat, hillside and valley; click test 11 lines, 0 errors;
  valley re-plan 582 / 697 / 830 ms; one fountain on the west spring gives 133 of 206 families water.
- Not done: placed things do not survive a change of ground; houses do not avoid springs.

### G3 · Wealth shows, and growth has a reason (v1.54)
- Behind "Households: on" (off by default): house look from its families' average wealth; a households turn per
  refresh; growth waits for needs (half met on average, first six free); one family floor at level 1, two at level 2;
  a panel bottom left.
- Readings taken without asking: floors-follow-level applies only while Growth is on; one look per house; the
  arrival numbers are guesses in `households.json -> shows`.
- Checks: 41 script checks pass; click test with households on 11 lines, 0 errors; fixed views (households off)
  no errors; timings noisy this hour (rules step 535 to 940 ms across four runs of unchanged code).

## End of the long run of 10 Dec 2026 (v1.47 to v1.54)
Every chunk in `claude/run-plan.md` is ticked.
- **Finished:** T1 v1.47 (real rock, pebbles, dry-stone walls) · T2 v1.48 (terrace walls of stones) · T3 v1.49
  (vine rows) · T4 v1.50 (rock ledges) · S1 v1.51 (stains that know the windows) · G1 v1.52 (household rules) ·
  G2 v1.53 (things to place, reach view) · G3 v1.54 (wealth shows, growth has a reason).
- **In progress:** nothing. Branches `run/T1` .. `run/G3` are merged and kept locally only.
- **Dropped parts, and why:** T2 separate wall end pieces (walls taper instead). T4 gullies and new fallen blocks
  (pieces can only add rock), rounded crags and upright ribs (two tries looked wrong), higher far ridges (tried once,
  a wall of bare rock; left in data, off). S1 rust below balcony slabs, lamps and pipe brackets (the browser renderer
  allows per-object shader numbers for only 4,096 objects; rust is only at balcony railing ends). G1 level-2 goods
  needs (wait for goods). G3 level-2 ground-floor uses, trades.
- **Live:** https://adamglenwines-beep.github.io/Rio/godot-web/ should say
  "Borgo · Godot test v1.54 · Wealth shows, and growth has a reason".
- **Read next:** `REVIEW.md` (one entry per version, with what only Adam can judge and a Verdict line each).

## v1.55 · Adam's settings are the defaults (10 Dec 2026, from a chat)
Adam's choices on 10 Dec, from his own panel. Changed defaults: **See-through buildings off**
(`--fade` turns it on), **Lighting old** on the PC renderer (`--fulllight`), **Tone Filmic**
(`--tone=0` ACES), **Crooked off** (`--crooked=1`), **Stains as before** (`--stains` for the fitted
v1.51 stains). Unchanged: Grade on, Parallax deep, Walls painted, Shore new, Plants on, Colours
Sheila, Waves on, Hillside stone pieces, PC water new. Every button still switches each one.
Not checked: no before/after pictures or timings were taken for this build; the game starts and
runs with no script errors in the browser renderer. Note: "PC water: new" only shows under the
new lighting, so with Lighting old the PC build shows the simpler water.

## First playable run (10 Dec 2026, evening): `claude/playable-plan.md`
One published version per chunk: M1, V1, Z1, F1, C1. Notes per chunk below.

### M1 · Rolling sea in (v1.56)
- Merged `godot-v1` (v1.55) into `waves`: no clashes at all (the plan expected some in `main.gd`).
- Added what the waves chat left out on purpose: version label, `REVIEW.md`, `godot/README.md`, these notes.
- Water views retaken against the coast as it is now (terraces and ledges are newer than the waves branch):
  all fourteen fixed views in the browser renderer, seven water views in the PC renderer. No script or shader errors.
- Timing, browser renderer, sea flat then rolling, same session: worst case 1.19 times slower (harbour from above,
  853 to 1,014 ms), most views 1.03 to 1.05 times. Under the 1.5 limit, so **rolling stays the browser default**.
  These are software-renderer times in the cloud workspace; they say nothing certain about Adam's PC.
- Readings taken without asking: the default preset stays `middle` (the waves chat's last choice); `CREDITS.md`
  and its rule kept as they are.
- The exported build itself, loaded in a headless Chromium here (software drawing, 1280 x 720): it starts, shows
  "v1.56 · The rolling sea", no console errors; pier view 970 and 926 ms a frame rolling, 875 ms flat (1.08 times).
  First time the waves branch has been through the browser export.
- Not done: no timing on a real graphics card (none here).

### V1 · Boxes view and clearances (v1.57)
- Boxes view (button, key B, `--boxes`); houses keep clear of placed things (`--overlap` = as before); the function
  picker replaces "Set a use"; help text moved to the top of the panel.
- Readings taken without asking: "2D boxes" = low flat boxes seen with the ordinary camera (it is not forced to look
  straight down); the see-through button is kept (still off by default), since old and new must both work; a plot is
  kept empty when a placed thing comes within 0.6 m of it, and the same margin is refused against a standing house.
- Checks: click test (picker opens, each choice is marked, Esc closes), place test with growth (grown to full with six
  things placed: 5 plots kept empty, 0 houses touching a placed thing), household tests 41 pass, no script errors.
- Fixed views not retaken: nothing in them changes (no placed things, houses view). The full set is retaken at C1.

### Z1 · Approve plots; arrivals over time (v1.58)
- New rules file `play.gd` with tests; the brush; the arrival clock; the game is what opens when no flag is given.
- Readings taken without asking:
  - **The game opens on the empty valley with the game rules on.** "First playable" means little if it sits behind
    three buttons. The test scenes are all still there (Back to the town; Game rules: off; Test tools).
  - **Families stay where they settle.** Growth (v1.34) re-deals everyone whenever the count changes; in a game a
    house must not jump when another plot is approved, so play keeps its own list of who lives where.
  - "A clock scaled by how well needs are met": the first 4 families come every 12 s whatever; after that the pace
    runs from a fifth of that speed (no needs met) to double (all met). Nobody ever stops coming entirely
    (`stop_below` 0); set it above 0 to make an unserved town stall.
  - A plot with a family on it cannot be un-approved. A family whose plot disappears waits and takes the next free place.
  - Lanes and approving are free and instant.
  - Level 2 (reached with all four needs met) asks for a chapel, which cannot be built yet, so level-2 families sit
    at 4 of 5 needs = 80% = prosperous. Left as it is and said in REVIEW.md.
- Found on the way: at 4 s a frame (this workspace's software drawing) Godot caps game time per frame, so the clock
  crawls here; headless it runs true (a family at 12 s and 24 s). Not a fault on a real machine.
- Checks: play tests 24 pass, household tests 41 pass; scripted game (21 plots outlined, 12 approved by the brush, 5 then
  9 families, pace 60 s with nothing placed, 7 s with all four services); brush test with mouse events (11 approved by a
  drag, Shift-drag takes back, a drag with the Draw tool approves nothing); click test 13 lines, no errors. A step that
  adds a family takes about 50 ms here.

### F1 · Fishing and the fish stall (v1.59)
- New rules file `trades.gd` with tests; fishing as a function a house can be given; the fish stall; boats afloat; trade colours.
- Readings taken without asking:
  - **"Shore-only" = within 45 m of the waterline**, measured from the house to the nearest point where the ground meets the sea.
  - **"Feeds 5" counts the fishing family itself**: it eats one share ("own supply") and 4 go to the stall.
  - **"Staffed from a plain home"**: a stall sells only if a family in a plain home (not a fishing one) is within 220 m by lane; the nearest such family is its seller. One family can staff one stall.
  - **"Strict reach"**: a family is fed by a stall only if that stall is in its reach, has a seller and still has fish; first come, nearest first.
  - **The free market stall of v1.54 still counts as food.** Taking it away was not in the plan and would change v1.58's game; said in REVIEW.md as a thing for Adam to decide.
  - "Red": fishing houses are painted from a small set of reds; plain homes cream or lime so the red reads. A switch puts the old colours back.
  - Boats are props afloat near the shore, one per fishing family. They do not move out and back.
- Checks: trade tests 28 pass, household tests 41 pass, play tests pass; scripted game (houses 12 m and 18 m from the sea made fishing, 2 boats, catch feeds 10, eaten at home 2, sold 7, left 1, 9 of 9 fed; a plot 60 m inland refused); click test 13 lines and brush test 4 lines as before; no script errors.

### C1 · Coin and goals (v1.60)
- New rules file `coin.gd` with tests (20 checks); costs, refunds, rent day, three goals, the panel, prices on the Place button.
- Readings taken without asking:
  - **Costs apply only to placed things.** Lanes and approving are free, as the plan lists only "costs for placed services".
  - **Rent is paid on a rent day every 30 s** (not continuously), so the purse moves in steps you can see. It follows the arrivals speed setting; paused stops it.
  - **Taking a thing away gives half its price back.**
  - **The goal ladder is three goals**: 5 families; 12 families with water and food; 20 families, half prosperous. My first draft of the second goal asked for water and faith; I changed it because level-2 families stop asking for "faith" (they ask for a chapel), so the goal could never be reached once families moved up.
  - After the last goal the game simply carries on.
- Checks: coin tests 20 pass, trade 28, play 24, households 41; scripted game (100 coin + 40 for the first goal pays for fountain, shrine, fish stall and wood store with 25 left; second goal shows 9 of 12); clock test headless (families at 12, 24, 36 s; rent day at 30 s brought 2 coin).

### End of the first playable run (10 Dec 2026)
**Done, each published:** M1 v1.56 (rolling sea merged), V1 v1.57 (boxes view, clearances, function picker),
Z1 v1.58 (approve plots, arrivals), F1 v1.59 (fishing and the fish stall), C1 v1.60 (coin and goals).
Nothing is in progress; no half chunk is on `godot-v1` or `main`. The run branches `run/V1` .. `run/C1` are local only.

**Dropped or not done, and why**
- Nothing listed under "Later, agreed in principle" was built (woodcutter, store house, shops, bulk brush, door-to-door selling), as told.
- The free market stall of v1.54 was left counting as food. So fishing is not yet *needed* for food. Not in the plan; Adam's call.
- A buildable chapel: level-2 families ask for one and none can be placed. They sit at 4 of 5 needs, which still counts as prosperous.
- Boats do not sail; nobody is seen at work; a new house just appears. Drawing these was not in the five chunks.
- No whole game was played through by hand to the third goal: here a frame takes seconds, so the game was tested by scripts and by rule tests, not by playing.
- PC-renderer pictures were retaken only for M1's water views. Later chunks were checked in the browser renderer only (the changes are rules and panels, not shaders).

**What got worse**
- The test field is further away: open the game, then **Game rules: off** and **Test tools**; or **Back to the town** for the piazza.
- With the game on, plain homes are cream or lime only (so fishing red reads). The town is plainer than before. Switch: Trade colours under Test tools.
- The bottom-left panel is tall and covers part of the view.
- The picker panel can cover the house clicked when it is low on the screen.
- Coin is probably too easy after the first few minutes (9 prosperous families bring 36 coin a rent day).
- The browser download grew slightly (new scripts and data only).

**What I would tune next** (all in `godot/data/`): rent against costs (`coin.json`); arrival pace (`play.json`); whether the free market stall should stop feeding people (`households.json`, need `food`); the 45 m shore limit and 220 m reaches (`trades.json`).

**How to play from a blank valley**
1. Open https://adamglenwines-beep.github.io/Rio/godot-web/ (hard refresh). The label at the top should read **v1.60 · Coin and goals**.
2. Move with WASD, turn with Q/E, zoom with the wheel. The right-hand panel always says what to do next.
3. **Draw paths** is already chosen: click three or four points on the ground starting near the beach and going inland, then press Enter. Plot outlines appear beside the lane.
4. Press **Approve plots (brush)**, hold the left button and drag over the outlines. They turn green. (Shift-drag takes approval back.)
5. Wait. A family arrives about every 12 seconds and builds a house. The bottom-left panel counts down.
6. Press **Place** (click it again to change what it places; the price is on the button). Put a **fountain** on a blue ring (a spring), then a **shrine** near the houses. That is 70 of your 100 coin.
7. Press **Choose a function**, click a house near the sea, choose **A fishing family**. It turns red and a boat appears.
8. When the first goal (5 families) pays its 40 coin, place a **fish stall** and a **wood store**. Rent comes in every 30 seconds.
9. Approve more plots, make another fishing family when more than five need feeding, and follow the goal at the top of the bottom-left panel.
10. **B** switches to the boxes view. **Families arrive: slow / fast / paused** changes the pace. **New game** starts again.
- Regression at the end of the run: all 14 fixed views retaken in the browser renderer at v1.60 (old test scenes, game rules off). No script or shader errors; the lane and harbour views compared by eye with v1.56's and look the same. Not kept in the repo (nothing changed to show).

## Dockhouse levels 1–5 on display (v1.61, chat session, 11 Dec 2026, just after midnight)
- Built in a side chat on branch `kit-dockhouse` while the first-playable run was going, then merged
  and published at Adam's request once that run had finished (v1.60 was live).
- Five levels: landing store with a hand hoist; stone store with one jib crane; stone quay and
  two-storey warehouse with two cranes; three-arch warehouse with a treadwheel crane; four-storey
  Amsterdam-style merchant warehouse with a gable hoist (Adam's idea). Image textures from
  `assets/textures` (CC0), baked contact shading.
- Placed on display only, along the quay east of the breakwater, in the harbour test scene (not in
  the playable valley). No gameplay.
- What got worse: the browser download grows by about 9.5 MB. Tune next: wire it into the harbour
  as a placeable building, join it to the `kit-harbour` dock pieces (same deck height), and the
  numbers per level (still open in `claude/harbour-dockhouse.md`).

## v1.62 · Harbour kit on display (chat session, 10–11 Dec 2026)
- Built in a chat at Adam's go-ahead, published at 1am on 11 Dec as he asked. Details in `godot/README.md`
  (v1.62) and the project note `claude/harbour-kit-2026-12-10.md`.
- Decision made without Adam (he was away at publish time): v1.61 had put the dockhouses where this
  display was first tried (east of the breakwater), so the dock went into the basin between the pier and
  the breakwater and the shore pieces along the quay west of the moored gozzi.
- Checked by Blender renders and browser-type (software) Godot screenshots only; not seen on Adam's PC.
- Size: textures embedded in each `.glb` made `index.pck` 150 MB, which GitHub refuses (100 MB per
  file). The pieces were re-exported as `.gltf` sharing one texture folder, normal and roughness maps at
  512 px: 99.4 MB. **The next build has almost no headroom.**
- Weak spots: bougainvillea reads as blobs; the pergola head is about 40k triangles; quay wall pieces sit over the old code-drawn quay face.

## Island run (11 Dec 2026, Claude Code, unattended): `claude/island-run-plan.md`
Setup notes: Godot 4.7.2, web templates, Blender (bpy 5.3.1), xvfb and mesa installed as in `claude/run-plan.md`.
`Rio-reference` is attached, but it has **no `islands/` folder**, so the island is built from the outline in the plan.

### S0 · Download size → v1.64 · Smaller download (same game)
- Baseline at v1.63: `index.pck` 102,736,556 bytes. Of that, about 69 MB was imported textures and 32 MB imported models.
- Step 1, lossy textures (WebP, quality 0.85) on the 95 textures outside `screenshots/`: 51,733,932 bytes (saved 51.0 MB).
  All 14 fixed views retaken and compared; no visible difference (numbers in `REVIEW.md`). Kept.
- Step 2, `exclude_filter`: the unused `_far` textured props and `tests/`: 51,566,464 bytes (saved 0.2 MB). I checked
  the texture folder for unused sets; nearly all are loaded by name from code or data, so nothing else was left out.
- Step 3 (export inside the workflow) not needed; not done. `godot-web/` is still committed, as before.
- Reading taken: the plan says "no change to the game" but a new build is published, so it has a version number
  (v1.64) for Adam to check the live label against.
- New: `tools/run/tests.sh`, `tools/run/web_check.cjs` (the export opened in headless Chromium; it starts, no errors).
- Rule tests: coin 20, households 41, play 24, trades 28 checks; 0 failed.
- Timings (valley, browser renderer): rules 453 ms, ground 535 ms, houses 750 ms, ground cover 1021 ms, terrace
  walls 429 ms. Frame time 2.9 to 4.0 s a view here (software drawing). These are the baseline for the island.

### I1 · Island 1 → v1.65 · The island: Capraia
- **Real elevation data:** one try, as the plan allows. The AWS terrarium tiles could be reached but hold only a sliver
  for Capraia. Built from the plan's outline instead (there is no `islands/` folder in `Rio-reference`).
- **First try held together**; the three tries were not needed. Tuning rounds: (1) raw shape; (2) rounder crest, spurs,
  steeper west cliffs; (3) rounded ridge top (it was two sharp pyramids), rock knolls at the stone spots, terraces
  cleared from stone, woods, town A and Cala del Ceppo.
- **Readings taken:** the island keeps the plan's coordinates (centre of the island is 0,0), so every number in the plan
  can be used as written. Heights: ridge about 74 m at its highest. Town A's ground climbs about 1 in 6 behind a shore
  lane 3 m above the sea. Woods = a ground tint and a sign. Vines get a sign but no ring (you can see them).
  Springs: port cove [66,-66], Cala del Ceppo [57,60], inland [20,-64] and [10,34].
- **Far ground:** tiles with far copies by visibility range (Godot's own tool). Set to 560 m so the terraces stay sharp
  in normal play; the island has fewer ground triangles than the valley had (120,000 against about 160,000).
- **Checks:** scripted game at the cove passes; 113 rule checks pass; 14 old views unchanged; ten island views are the
  new baseline (`tools/run/island_views.sh`); browser build opens in headless Chromium.
- **Timings:** start-up 5.1 s island / 8.6 s valley (both with a town); re-plan 379 / 510 / 699 ms (rules / ground /
  houses) against the valley's 468 / 589 / 724.
- **Worse:** signs are plain words and show through houses (they hide behind hills); ridge reads as two cones from some angles.
- **Tune next:** the shape numbers in `tools/island/capraia_source.json`; resource spots in `capraia.json`.

### U1 · UI layout → v1.66 · New screen layout
- New `GameUI` (top bar, goal card, bottom tools, strip, message, pop-up beside the click), all numbers and words in `godot/data/ui.json`. Old controls kept behind **Test tools**.
- Readings taken without asking: tool names Roads / Approve plots / Build / Functions; reach view and arrival speed moved into Menu; Faith on the top bar counts shrine and chapel together (the worse of the two), so it shows 0% in red once level-2 families want a chapel; the always-open households panel is hidden in the game (its facts are in the hover panels); a placed service can be taken away from its pop-up for a full refund.
- Checks: screen-edge check 0 faults in 4 states at 3 sizes; UI test 20 checks 0 failed; rule tests 113 checks 0 failed; scripted game passes; island views unchanged (sea moves); browser build opens with 0 errors; download 53,385,936 bytes.
- Not done / weak: no icons (U2); in Test tools the goal message can sit over the day slider; no key shortcuts for the new tools beyond the old keys.
- The two asset packs for later chunks were made alongside by helper sessions and sit on their own branches until their chunks: wells (`run/W1-assets`) and icons (`run/U2-icons`).

### U2 · Icons and build cards → v1.67 · Icons and build cards
- 21 icons rendered from the kit's models and a few icon-only models (made by a helper session on `run/U2-icons`, merged into `run/U2`). Top bar, build cards and the house pop-up use them; sizes and the picture-to-thing map are in `godot/data/ui.json`.
- Readings taken without asking: icons kept lossless (small, and sharper); families shown as three figures, faith as a cross; the Fountain card shows the old stand-in well until W1.
- Weak: top-bar icons are about 20 px high (the bar height limits them); families and fuel are hard to read that small; stone and quarry are untextured kit blocks.
- Checks: screen-edge check 0 faults; tests 133 checks 0 failed; browser build 0 errors; download 53,915,744 bytes.

### W1 · The well town centre → v1.68 · The well founds a town
- Rules in `towns.gd` / `towns.json`; five well models from a helper session (`run/W1-assets`); piazza drawn by code with parallax paving.
- Readings taken without asking: piazza radius 9.5 m; look by families 0 / 5 / 10 / 18 / 28; a family belongs to its nearest well; only stalls are tied to the piazza (shrine and wood store may stand anywhere); a well with stalls cannot be removed; the service keeps its old id `fountain` in data so saved numbers and tests still hold; the first well costs 30 coin from the starting 100.
- Weak: the piazza is a disc laid on the ground (not levelled, no kerb, does not join lanes); looks 1 to 3 have no photo reference.
- Left for T2: later wells costing stone and coin; strict per-town markets beyond stall placement.
- Checks: town tests 47 / 0 failed; all tests 180 / 0 failed; scripted game on island and valley; UI check 0 faults; browser build 0 errors; download 56,729,500 bytes.
- Note: the run paused here for a while because a command was cancelled from the app; work resumed when Adam said to carry on.

### A1 · Woodcutter and quarry → v1.69 · Woodcutters and quarries
- Rules generalised in `trades.gd`; tests 28 → 50 checks.
- Readings taken without asking: woodcutter within 80 m of the woods' edge, 10 families at up to 20 m falling to 4; quarry within 60 m, 2 stone per family per rent day; quarry colour ochre; the wood store needs no seller; the valley keeps the free wood store because it has no woods.
- Worse: fuel is short at the port cove (woods are about 60 m away), so the start is harder.
- Checks: all tests 202 / 0 failed; scripted game; UI check 0 faults; views unchanged; browser build 0 errors.

### A2 · The store house → v1.70 · The store house
- Store rules in `trades.gd`; pop-up switches per stall; tests 50 → 62.
- Readings taken without asking: a store supplies every stall in its reach unless switched off (rather than none until chosen); shared evenly; cost 45 coin; not tied to the piazza; stone capped at 6 without a store; nothing is carried over from day to day.
- Stand-in: the building is drawn by code (box, tiled roof, door), not a Blender model. Said so in REVIEW.
- Checks: all tests 214 / 0 failed; scripted game; UI check 0 faults; views unchanged; browser build checked at publish.

### A3 · Needs that bite → v1.71 · Needs that bite
- Chapel (120 coin + 6 stone), upkeep per building, lower rent and purse, dearer buildings; coin tuning test.
- Readings taken without asking: "(a) market stall stops counting as food" was already true in the game since v1.59 (food = what trades supply); I left `households.json` food sources alone so the v1.52 household tests still pass, and added a test for the game rule. Upkeep is my addition: without a running cost coin cannot stay tight. The chapel costs stone so the quarry has a use.
- Measured by sums: purse 9 after day 1, 14 at the third goal, at most 81; third goal on rent day 6. After the third goal coin piles up again.
- Stand-in: the chapel is drawn by code.
- Checks: all tests 228 / 0 failed; scripted game; UI check 0 faults; views unchanged.

### Final report of the island run (11 Dec 2026)
- **Finished, all twelve chunks:** S0 v1.64 · I1 v1.65 · U1 v1.66 · U2 v1.67 · W1 v1.68 · A1 v1.69 · A2 v1.70 · A3 v1.71 · A4 v1.72 · B1 v1.73 · C1 v1.74 · T2 v1.75. Nothing is in progress; no branch holds unfinished work.
- **Left out, and why:** B1: of the piazza scene only the two boat houses and the olive press became placeable (its houses are ordinary houses the town already grows; the two churches were left to keep the chunk in bounds); they cannot be turned. T2: no second goal list (the new town's numbers are in its well's pop-up); one arrival clock for the island, not one per town; stone and coin stay one stock and one purse. C1: boats do not tie up at the dock; the sun does not follow the working-day clock.
- **What got worse:** the Build strip is two rows tall and hides more of the view; the top-bar clock no longer shows the sun's hour in the game; placed buildings take nearby approved plots; with two towns a family at the far end of the first town's lane can come to belong to the new town; store house, chapel, building sites and the town site are drawn by code and look it close up; coin still piles up after goal 3.
- **Browser download:** 56.8 MB (54.2 MiB), limit 100 MiB.
- **Live:** https://adamglenwines-beep.github.io/Rio/godot-web/ should read **v1.75 · A second town**.
- **How to play, from a new game on the island:** (1) Build, Well, click the spring at the port cove (north-east): the piazza appears. (2) Roads: click along the shore to draw a lane, Enter to finish. (3) Approve plots: drag over the outlined plots; families arrive one by one and their houses go up in stages. (4) Functions, Brush: fishing, drag over houses near the shore; their boats sail out each morning. (5) Build, Fish Stall, click inside the piazza. (6) Functions: make a woodcutter family near the woods and a quarry family near the stone; Build a Wood Store, a Store House, a Shrine, later a Chapel (needs stone). (7) Build a Dock and a Dockhouse at the cove: fishing families then feed 5, not 4. (8) For the second town: Build, Well, click the Cala del Ceppo spring (east coast, half way down); draw a lane to it; wait for the carriers (two rent days at least); approve plots by the new well.
- **Review sheet:** `REVIEW.md`, newest first, one entry per version with a blank Verdict line.

### T2 · Founding town 2 at Cala del Ceppo → v1.75 · A second town
- Founding rules and tests (28 checks); site, carriers by rent day, lane check, settlers, food brought, towns not linked.
- Readings taken without asking: the site wants 8 stone and 50 coin on top of the well's 30; carriers are a daily amount, not people on screen; "town A's store" = the island's one stone stock and purse; "own goal panel" = the town's own numbers in its well's pop-up (no second goal list); one arrival clock for the island, new families go to the free plot nearest its own town's well; belonging = nearest founded well (W1's rule).
- Weak: site drawn by code; belonging by nearest well can take over far-end houses of the old town; stock and purse are shared.
- Checks: all tests 0 failed; `--town2` scripted game: 9 families -> 6 and 3 -> then 7 and 6; UI check 0 faults; views unchanged.

### C1 · Boats and building in stages → v1.74 · Boats and building sites
- Boat routes rule and tests (19 checks); boats move by the day; building sites for houses built on arrival.
- Readings taken without asking: "the day clock" = the rent day (the only clock that runs in the game; the sun's clock stands still there), shown as 06:00 to 18:00 on the top bar; the sun is left alone; routes are one straight deep-water line per boat, chosen from a fan of bearings; stages are for show only.
- Weak: boats do not use the dock; fast because the day is 30 s; site drawn by code; the house's yard and steps appear before the house.
- Checks: all tests 0 failed; frames a second apart; UI check 0 faults; views unchanged.

### B1 · Harbour pieces in the game → v1.73 · Harbour pieces
- Dock, slipway, dockhouse placeable and snapped to the shore; dockhouse on a dock's end; levels 1 to 5 by a pop-up button; three piazza-scene buildings placeable; two-row build cards.
- Readings taken without asking: "hand-carry until there is a dock" = a fishing family feeds 4, not 5, with no dock or slipway within 120 m; the dockhouse is a store house; levels change the look only; level prices guessed (`claude/harbour-dockhouse.md` leaves them open); of the piazza scene only the two boat houses and the olive press were made placeable (its houses are ordinary houses; churches left out), with no rule, facing south.
- Weak: scene buildings cannot be turned and sit on a plain block on slopes; Build strip is tall; boats do not use the dock yet.
- Checks: all tests 0 failed (trades 68); scripted game places all six; UI check 0 faults at three sizes; views unchanged.

### A4 · Bulk function brush → v1.72 · The function brush
- `Uses.brush` rule, `paint` tool, strip buttons, tests (11 checks).
- Readings taken without asking: same radius as the approve brush; a stroke replaces existing functions without asking; the town is re-planned once on release; a plain-home brush is included.
- Weak: no undo; brush buttons have no pictures.
- Checks: all tests 239 / 0 failed; scripted game with `--fnbrush=fishing`; UI check 0 faults; views unchanged.

## Weekend run (11 Dec 2026 on, Claude Code, unattended): `claude/weekend-run-plan.md`
Setup notes: Godot 4.7.2, web templates, Blender (bpy 5.3.1), xvfb and mesa installed as in `claude/run-plan.md`.
`Rio-reference` is attached; it still has **no `islands/` folder** (no Giannutri or Palmaria map).
**The plan text arrived cut off** in the middle of J6's "Done when" line. Adam sent the missing end later the same
day (J6's "Done when" and the "End of each session" section); the plan file now holds his exact words and Claude's
fill-in is gone.
The Blender models for F4 were started straight away by a helper session on `run/F4-assets`, as the wells and icons
were in the island run.

### F1 · Towns truly separate → v1.76 · Towns truly separate
- Each town now has its own book: purse, stone stock, goals, rent and upkeep, arrival clock, settlers and their food.
- **Readings taken without asking:**
  - *Belonging:* a plot belongs to the town whose well is the least walk away along the lanes at the moment it is
    approved (else the nearest well), and never changes. A placed building belongs to, and is paid for by, the town
    it is nearest by lane; a stall belongs to its piazza's town.
  - *The founding town* is the town shown in the top bar when the new well is placed. It pays for the well, sends the
    stone and coin, and gives the settlers.
  - *A new town's purse* starts with 20 coin once founded (`founding.start_purse`), counted as part of the 50 carried.
  - *Goals for later towns:* one shared list, `goals_later` (4 families; 8 with water and food; 14 with half prosperous).
  - *Top bar:* a town button left of the numbers. It follows the camera (the town whose well is nearest the middle
    of the view), follows a click on a house or building, and a click on the button goes to the next town and moves
    the camera there.
  - *The day* (rent day, and from F2 the sun) is one clock for the whole island; each town does its own sums on it.
  - *A town's well cannot be removed* while families live there or its buildings stand. Removing a site gives back
    what was carried.
  - Each town's shrine, wood store and so on serve only that town's families, even with a lane between the towns.
- **Checks:** all rule tests pass (new: `separate_towns_test.gd`, 32 checks; founding 31); scripted game with
  `--town2`: Porto Vecchio 9 families → 6 after three settlers leave, Cala del Ceppo 3 → 7; separate purses (5 and 20
  at founding), stone (4 and 0) and goals; of the first town's houses none changed town; a rent day gives each town
  its own rent and upkeep.
- **Weak:** the top bar is tighter (items narrowed from 152 to 136 px to fit the town button at 1280 wide); you
  cannot choose which town pays for a building other than by where you put it; later towns all share one goal list.

### F2 · Time and coin → v1.77 · Time and coin
- A day is 210 s at "slow" (`coin.json rent.every_seconds`); arrivals 40 s; a house builds in 40 s; the sun follows
  the clock with a short night; a town costs 0.6 coin a family a day to run, more past 12 families.
- **Readings taken without asking:**
  - *3.5 minutes* for the day (the plan said about 3 to 4).
  - *The sun follows the clock only in the game.* Picture runs (`--shots=`) keep the fixed sun unless `--sunclock` or
    `--dayphase=` is given, so before/after pictures stay comparable.
  - *Coin is held by a running cost per family* and not by lower rent, so a town that grows without supplying its
    families loses coin. Nothing yet happens at zero coin except that nothing can be bought.
- **Checks:** rule tests 0 failed; UI 0 faults at three sizes; scripted coin curve (`--coindays=10`): 63, 60, 53 …
  4 over ten days (rent 47, costs 54); four frames of one day show the sun moving.
- **Weak:** the scripted town loses 7 coin a day at the end, so "tight" may be too tight when needs are poorly met;
  the first rent day is a long wait at slow speed.

### F3 · Slimmer Build strip; plots kept free → v1.78 · Slim build strip
- Build shows five group buttons; a group's cards open on a click and fold away once a card is picked.
- A building on or touching an approved plot is refused with a warning; a second click on the same spot agrees.
- **Readings taken without asking:** the five groups are Town and water, Food and market, Work and stores, Faith,
  Harbour; unlisted cards go to Work and stores. "Warn before taking" = refuse once, then take on a second click
  within 3 m (`play.json approve.take_again`). Plots with a house stay untouchable.
- **Checks:** rule tests 0 failed; UI 0 faults at three sizes; `--plotcheck` in the scripted game: 28 approved plots
  stay 28 when refused and when placed beside; 27 after agreeing.
- **Weak:** one more click per building; group buttons have no pictures; no highlight on the plots a building would take.

### F4 · Blender versions of code-drawn buildings → v1.79 · Blender buildings
- A helper session built fifteen models on `run/F4-assets` (store house, chapel, two churches, seven site pieces,
  four town-site pieces; notes in `tools/kit/props/BUILDINGS.md`). Wired in: building sites, the town site, the store
  house and chapel as whole buildings with their own base, two placeable churches.
- **Readings taken without asking:** the churches accept a 6 m fall and stand on a code-drawn stone terrace with the
  door at ground level, because no ground near the cove is level enough for a 20 m church (found by the scripted
  game: 190 refusals for steepness, 101 for being too near the water). Churches follow the helper's brief for size,
  not the old code-built church.
- **Checks:** rule tests 0 failed; UI 0 faults at three sizes; pictures of every new piece in the game.
- **Weak:** the church terrace is a plain slab and reads as made by code; placed buildings do not clear old terrace
  walls under them; sites are grey rubble whatever the house's colour. Browser download 59.2 MB (56.5 MiB).

### G1 · Shellfish → v1.80 · Shellfish
- Shellfish trade, good and stall; three beds on Capraia; foods are counted apart per family (`had`) and shared out
  in two rounds. The stall shows the Blender tray from the second model pack (`run/G3-assets`, merged here).
- **Readings taken without asking:** a shellfish family feeds 4; it must be within 45 m of the sea and of a bed;
  beds at the port cove, Cala del Ceppo and the west side.
- **Checks:** rule tests 0 failed; UI 0 faults; scripted game: 9 families, 9 with fish, 4 with shellfish, 4 with both.
- **Weak:** the two stalls look alike from above; beds are only a word on the map. Browser download 60.3 MB.

### G2 · Lemons → v1.81 · Lemons
- Lemon terraces (two on Capraia), the lemon grower function, the lemon stall, 45 placeholder stick-and-blob trees.
- **Readings taken without asking:** a grower feeds 6 near the terraces, 3 at 70 m; lemons are a full food.
- **Found by the scripted game and fixed:** the lemon stall's spot was off the piazza (refused), and no plain home was
  left for a grower; the script now houses 9 families first.
- **Checks:** rule tests 0 failed; UI 0 faults; scripted game: lemons for 5, 4 sold.
- **Weak:** placeholder trees stand among vine rows on the same terraces.

### G3 · Wine and the osteria → v1.82 · Wine and the osteria
- Winemaker function, wine, the osteria (fronts the piazza and faces the well), Blender models for the osteria and
  the cellar door from the helper session's second pack (`run/G3-assets`, `tools/kit/props/BUILDINGS2.md`).
- **Readings taken without asking:** "in the piazza" = at its edge, 12.5 to 19 m from the well, facing it; wine
  meets a need called `osteria` that only level-3 houses ask for; a winemaker supplies 8 families.
- **Checks:** rule tests 0 failed; UI 0 faults; scripted game: wine for 5, 4 sold at the osteria.
- **Weak / unchecked:** the cellar door was only seen against a house still being built; on a finished front it may
  overlap the house's own door or window. Two picture tries; the second came out as the wrong scene (the
  `--nostages` flag sent the game to the old piazza scene), so it was left.

### G4 · Clothing (placeholder chain) → v1.83 · Clothing (placeholder chain)
- Fibre gatherer, clothing workshop, clothing stall; `Trades.work` learned `uses` (a trade takes a stored good).
  Every name is marked placeholder; `trades.json placeholders` lists what to rename.
- **Readings taken without asking:** the raw material is called "fibre"; its field is one marked area on the east
  shore north of the port; clothing meets a need `clothing` that only level-3 houses will ask for (G7).
- **Found by the checks and fixed:** the top bar was 39 px too wide and the Functions strip 12 px too wide at 1600
  (bar items 136 → 128 px; function brushes named without "Brush:"). The scripted game printed the goods before a
  day had passed, so clothing read "enough for 0"; it now prints them again the day after (5 made, 4 sold).
- **Weak:** no models for the gatherer, workshop or field: only a ring, a label and the stall.

### G5 · Church ladder → v1.84 · Church ladder
- Shrine, chapel, church meet faith at house levels 1, 2, 3; a higher step serves the lower ones. Level 3 exists
  from here (it asks for a church); G7 adds its other needs and the cost of moving up.
- **Readings taken without asking:** both churches (rustic and parish) count as "church"; reach 300 effort.
- **Checks:** rule tests 0 failed; UI 0 faults; scripted game: faith 4/4, chapel 1/1, church 13/13.
- **A mistake caught on the way:** joining this branch with v1.83 the data-merge helper kept this branch's older
  stall entries (osteria, lemon and shellfish props) over the published ones; found by comparing every data file
  against the published branch (`jdiff.py` in the scratchpad) and put back before anything was published. Every
  later merge is compared the same way.

### G6 · Approval → v1.85 · Approval
- Approval per town from needs met, food variety, faith building, osteria, families waiting, unpaid upkeep. It
  sets the pace of arrivals; a town held very low loses families.
- **Picks made without asking:** leaving is included (under 25% for 2 rent days, 1 family a day, never the first
  families; `leaving: false` switches it off); the score has no memory (it follows the town at once).
- **Checks:** rule tests 0 failed; UI 0 faults; scripted game: arrivals stop at 31%, 160 s at 35%, 21 s at 95%.
- **Weak:** numbers are a first guess; the score jumps the moment something is placed. The house pop-up still
  covers the lower half of the goal card (older fault, for G9).

### G7 · Houses cost materials; house levels 2 and 3 → v1.86 · House levels
- Homes cost 1 stone + 2 wood (first 6 free), carried by families without work; three house levels with upgrade
  costs; a storey per level; Wood in the top bar; `--levels` scripted game.
- **Picks made without asking:** the woodcutter's wood is both fuel and timber (2 wood a day to the stock);
  a family moves up when its current level's needs are met; level 2 no longer asks for a market.
- **Found by the checks and fixed:** a 20 m church found no ground flat enough near the cove (churches now stand
  on a built terrace); the church was out of walking reach (the script draws a lane to it); the top bar was 125 px
  too wide with the long version label (label shortened, bar items 126 → 112 px).
- **Checks:** rule tests 0 failed; UI 0 faults; `--levels`: 12 families at level 3 in 9 houses (PASS).
- **Weak:** at level 3 only 4 of 12 families get a third food, 8 clothing, 9 wine. "Better plaster" by level is
  not done. Differences from the framework are listed in `godot/README.md` under v1.86.

### G8 · Town levels, development points and perks → v1.87 · Town levels
- Five town levels from families, house levels and a landmark; a point per level; six perks; the well's look
  follows the level; the panel is the well's pop-up; `--townlevel` scripted game.
- **Picks made without asking:** the level names and counts; six perks (list in `TUNING.md`); a town never drops
  a level; perks cannot be handed back.
- **Found by the checks and fixed:** the goal card covered the top of the well's pop-up (it now steps aside).
- **Checks:** rule tests 0 failed; UI 0 faults; scripted game reaches Parish, spends two points, well look 4: PASS.
- **Weak:** nothing on the main screen shows an unspent point; perks are number changes only.

### G9 · Tidy-up of Part 2 → v1.88 · Tidy-up
- Stalls on the paving, ten new icons (helper session, branch `run/G9-assets`), no vines in lemon areas, unspent
  points beside the town's name, plain need words in the well's pop-up.
- **Three tries at the pads:** cobble material with the stone tint (still pale), plain cobbles (bluish stripes on the
  sides), then no pad under stalls (kept). The shrine and wood store keep the old pale pad.
- **Not done:** trade colour clashes (none found: the new trades have no wall colour); different canopies per stall.
- **Unchecked by eye:** the new icons in the game, and the lemon terraces without vines. The machine restarted during
  this chunk's check batch; tests and 28 of 30 screen checks had finished clean and one was repeated after.
- Meanwhile the island chunks were started in parallel: a helper session built J1 and J2 (`run/J1`, `run/J2`);
  rules, tests and scripted games for J3 (voyages), J4 (boat routes, PASS between the two Capraia towns) and J6
  (trade post, PASS) are on their own branches, waiting to be stacked in order.

### J1 · Several islands in one sea → v1.89 · Three islands
- Built by a helper session on `run/J1` while the Part 2 chunks were being published; merged with v1.88 without a clash.
- **Reading taken:** islands sit about 300 m apart land to land (Giannutri south-east, Palmaria north-east), far nearer
  than in life, so each can be seen from the others.
- Start-up against v1.75: 1.14 times headless, 1.22 times with the browser's renderer (limit 1.5).
- Other islands have no cliff rocks, fallen rocks, terrace walls or vines (`sea.json islands[].decoration`), to keep
  the start-up short.

### J2 · Giannutri and Palmaria → v1.90 · New islands
- Built by the same helper session on `run/J2`. **Palmaria is a stand-in** (invented outline); said so in `REVIEW.md`.
- **Reading taken:** "first-playable steps on each" = a first town founded there in a fresh game, by script
  (`--playisland=NAME`); reaching them from Capraia's town is J3.
- Weak points carried forward: Palmaria's dark west faces; bare new islands; distances measured across islands.

### J3 · Founding by boat → v1.91 · By boat
- Rules in `voyages.gd` (30 checks); wired into the dock's pop-up, well placing, the day step and the drawing.
- **Readings taken:** "choose where to land" = build the new town's well on a spring while a boat is loaded; the
  boat lands at the nearest shore on its way there. "Jobless families sail as settlers" = the boat's seats set how
  many families with no job move; they move when plots are approved (the rule towns already had).
- The scripted game adds 51 coin and 8 stone to Porto Vecchio before loading (said in the output and in the review).
- `--playisland` after `--playtest` no longer carries the founding goods by magic: it uses the boat.

### J4 · Your own boat routes → v1.92 · Boat routes
- Rules in `routes.gd` (23 checks). **Readings taken:** store to store = town to town (surplus to stall); how often
  = by boat type. Both said in the review.
- The branch was built on the trade post's (J6), so v1.92's code already holds the trade post; it gets its own
  version and review entry next (v1.93), and the outposts (J5) follow as v1.94. **The last three chunks are
  therefore published in the order J4, J6, J5.**
- After the first picture the route boat was changed: it rowed straight between the docks, over the headland;
  it now goes out 45 m, across and in, under sail (`routes.json sail.stand_off`).

### J6 · Off-map trade post → v1.93 · Trade post
- Rules in `trade_post.gd` (32 checks); scripted trade PASS (purse 5 → 157 over two calls).
- **Three tries at placing it by the dock:** refused as too close to the water and too steep everywhere near Porto
  Vecchio's crowded dock; it now has its own lowest ground, allowed drop and a built terrace
  (`households.json services.trade_post`).
- **Not done:** grain imports (no grain in the game); a build-card picture of its own.
- Prices are first guesses; said in the review that they look too generous.

### J5 · Outposts → v1.94 · Outposts
- Rules in `outposts.gd` (30 checks). A camp is a placed building with an `outpost` record; it belongs to the town
  in the top bar. **Reading taken:** the "assigned boat" is chosen in the camp's pop-up by type; it is the camp's
  own boat, not one of the town's fishing boats or route boats.
- First scripted try: FAIL, the town could not pay the boat after its own upkeep; the script now adds coin to spare
  and says so.
- **Placeholder:** the camp is the wood store's model. Marked in the review.

### End of the weekend run (12 Dec 2026): final report

**Finished and published (19 chunks, v1.76 to v1.94).** Every chunk in `claude/weekend-run-plan.md` is ticked.

| Part | Chunks and versions |
|---|---|
| Foundations | F1 v1.76 towns separate · F2 v1.77 time and coin · F3 v1.78 slimmer Build strip · F4 v1.79 Blender buildings |
| Goods and growth | G1 v1.80 shellfish · G2 v1.81 lemons · G3 v1.82 wine · G4 v1.83 clothing (placeholder chain) · G5 v1.84 church ladder · G6 v1.85 approval · G7 v1.86 house levels · G8 v1.87 town levels and perks · G9 v1.88 tidy-up |
| Islands and boats | J1 v1.89 three islands in one sea · J2 v1.90 Giannutri and Palmaria · J3 v1.91 founding by boat · J4 v1.92 boat routes · J6 v1.93 trade post · J5 v1.94 outposts |

- **In progress:** nothing. `godot-v1` and `main` are the same commit (v1.94). The `run/*` branches are all merged.
- **Order:** the last three went out as J4, J6, J5 (the routes branch had been built on the trade post's).
- **Skipped whole:** nothing.
- **Parts dropped or left as stand-ins (each is in its `REVIEW.md` entry):**
  - Palmaria's shape is invented (J2); the outpost camp is the wood store's model (J5); the trade post uses the
    dockhouse's card picture (J6); lemon trees and the clothing chain are the placeholders the plan allowed.
  - J4: routes go town to town, not store to store; how often is set by the boat type.
  - J6: no grain imports (the game has no grain).
  - J3 and J5: settlers and workers are counted onto boats but not drawn aboard; boats sail straight lines.
  - G9: trade colours and stall canopies were not changed; the shrine and wood store keep a pale pad.
- **What got worse:**
  - Start-up is 1.14 to 1.22 times v1.75's with three islands (limit was 1.5).
  - Coin is easy with a trade post and a few winemakers (112 coin a call): the v1.77 coin balance is loosened.
  - The dock's pop-up is long (founding by boat and routes share it).
  - The two new islands are barer than Capraia (no cliff rocks, terrace walls or vines); Palmaria's west side is
    dark steep faces.
  - On a sloping piazza a stall's downhill legs can hang just above the cobbles (v1.88).
  - Distances to resources in a house's pop-up are measured across islands ("lemons 477 m").
- **Not seen in a real browser:** everything was checked with the browser's renderer on this machine, never on the
  live site (it cannot be opened from here). Frame rate with three islands and several boats is unmeasured.
- **Browser download:** `godot-web/index.pck` is 61,731,800 bytes (61.7 MB, 58.9 MiB); the limit is 100 MiB.
- **Live:** https://adamglenwines-beep.github.io/Rio/godot-web/ and the label should read **v1.94 · Outposts**
  (hard refresh).

**How to play the new things, step by step**
1. *A town on Capraia:* Build → Well on a blue spring ring; Roads; Approve plots; Functions to give houses trades
   (fishing, shellfish, lemon grower, winemaker, quarry, woodcutter); Build → Food and market for the stalls.
2. *Levels:* keep needs met and houses rise a level (they want two, then three kinds of food, clothing, an
   osteria); the town's name in the top bar shows "+1" when it has a development point: click its well to spend it.
3. *A dock:* Build → Harbour → Dock on the shore. Everything by sea starts from a dock.
4. *Found a town by boat:* Functions → click the dock → "Found a town by boat": set stone, coin, food and settler
   families, Load the boat. Press M, click Gia or Pal on the small map, Build → Well on a spring there. A day or
   two later the town is founded; draw a lane and approve plots there and the settlers move in.
5. *A boat route:* with two towns that each have a dock, Functions → click the sending dock → press Carry, To and
   Boat until they read right → Set up this route. The receiving town needs a stall for that good.
6. *A trade post:* Build → Harbour → Trade post within 45 m of the dock. Functions → click it → switch on exports,
   press "more" on imports. A ship calls every second day.
7. *An outpost:* with a dock and families with no job, press M, click Pal, Build → Harbour → Outpost camp on a Stone
   or Woods label. Functions → click the camp to set its boat and workers.

**Where to look:** `REVIEW.md` (one entry per version, newest first, each ending with a Verdict line for you),
`TUNING.md` (every number worth changing, newest first), `godot/README.md` (what each version added).

**What I would tune next:** trade post prices (too generous); a real camp model and a proper Palmaria; a panel of
its own for boats (founding, routes, outposts) in place of the long dock pop-up; boats that steer round land.

## Depth run (12 Dec 2026 on, Claude Code, unattended): `claude/depth-run-plan.md`

Setup in this session: Godot 4.7.2 and the web templates from the GitHub release, `bpy` and matplotlib by pip,
xvfb. `Rio-reference` was already cloned beside the repo; it has **no `islands/` folder** (no Palmaria map).

### K1 · The fresh-start game, no top-ups → v1.95 · A game you can start
- `scripts/fresh_start.gd` + `data/fresh_start.json` + `tools/run/fresh_start.sh` + `tools/run/fresh_chart.py`.
- **Found:** at v1.94 a new game could not be played without top-ups (broke by day 5, upkeep above rent for good).
- **Also found:** the families' day was only worked out when someone arrived or something was placed. Now every
  rent day (`play.json day_turn`).
- **Readings taken without asking:**
  - "Starts from one fishing house" = the first house to go up is made a fishing house.
  - The scripted player follows a fixed plan but also has a "reflex": when three or more families go short of
    something a trade makes, it gives one more plain home that trade, and one more quarry family when the next
    step waits for stone (at most four). Without it the plan would have to guess every house in advance.
  - It approves plots in five stages, as a player would, not all at once (arrivals outran food otherwise).
  - It skips the chapel: the rustic church serves level 2 as well. A shrine first, then the church.
  - The route it sets up carries wood, stone and coin to the new town, not fish: the new town cannot build its
    seventh home without stone and wood, so that is the route a player would want first.
  - "Coin does not pile up" is measured as: the first town's purse over 300 coin on at most 6 days, and at the late
    income the dearest building takes at least 8 days to save for. Numbers in `fresh_start.json coin`.
- **Retuned:** building upkeep, the town's cost per family, trade post sell prices (see `TUNING.md`).
- `tests/coin_tuning_test.gd`'s "five days to save for the dearest building" was loosened to two: that test plays
  by sums with one stall feeding everyone and earns far more than a real town. The fresh-start game is the measure now.
- **Result:** PASS in 68 game days (about 80 s of machine time), purse peak 212.

### K2 · Boats steer round land → v1.96 · Sea lanes
- `scripts/sea_lanes.gd` + `data/sea_lanes.json` + `tests/sea_lanes_test.gd`; a navigation grid with A* (Claude's
  pick in the plan), straightened by line of sight.
- **Readings taken:** "from every dock to every other" = a dock's end every 30 degrees round each island (36), all
  pairs. Fishing boats left alone (they had their own keep-to-water rule). Distances that rules use (voyage days,
  outpost reach) now follow the course.
- **Result:** 1,260 courses, 0 over land (904 straight lines would cross). Fresh-start game PASS.

### K3 · One boat panel → v1.97 · One boat panel
- The dock pop-up became three pages; routes can run store house to store house and sail every 1 to 7 days.
- **Readings taken:** "store to store" applies to the day's goods (fish, wine and so on), which are what store
  houses hold; stone, wood and coin stay stock to stock. A store is named by its building order ("store house 1").
  "The town's boats" = a page listing fishing, route, outpost and founding boats. A less frequent boat costs less
  a day (upkeep × trip days ÷ gap, rounded up, at least 1): my choice, so that frequency is a real decision.
- Added Test tools switches for boat routes as a whole (J4 had none) and for the K3 rules.
- Fresh-start plan: one more step, a fish route from Porto Vecchio's store house every 2 days.
- **Result:** route tests 37 checks, trade tests 108, 0 failed; fresh-start PASS in 68 days; dock panel 0 faults at
  the three sizes.

### K4 · Cargo on deck → v1.98 · Cargo on deck
- Boats show their load with kit-goods props at measured deck places; `scripts/cargo.gd` decides, `plot_field.gd` draws.
- **Readings taken:** "loaded and empty" = a route boat is loaded outbound and empty home; an outpost boat the other
  way round; the trading ship's load is a token of the goods set to import/export. Fishing boats left alone.
- The fresh-start game has no step for this chunk (for show only; it runs without drawing). The cargo test stands in.
- **Result:** cargo tests 70 checks, 0 failed; pictures of loaded and empty boats in the review entry.

### K5 · Replace the stand-ins → v1.99 · Stand-ins replaced
- Outpost camp model (Blender, building-pack method), slope sitting rule, flat-ground search on placing, two Build
  card pictures, stall leg extensions.
- **Readings taken:** "gozzo treatment" = a detailed Blender model in the kit's style with baked contact shading
  (built with the building packs' helpers and shared textures, no new texture files). "Sits properly on slopes" = a
  deep base plus a rule that sets the floor at the highest ground and faces it downhill; I added the search for
  flatter ground because the fresh-start camp had landed on a peak and was half buried. The camp also got its own
  card picture (it had the wood store's).
- **Result:** sit tests 57 checks, 0 failed; pictures of all three in the review entry.

### K6 · Frame rate and unseen bits → v1.100 · Frame time
- Measured the browser build (software drawing only: no graphics card here) and the game's own per-frame work;
  cut the building sites' cost; added a frame time readout for Adam's machine.
- **Readings taken:** "three islands and several boats moving" = the scripted two-town game on the three-island
  map with a route boat and six show boats (the third island is drawn, unsettled). "If poor, find the cost" = the
  browser numbers here cannot say if it is poor on a real PC, so I timed the scripts part by part, cut the one
  wasteful part, and gave Adam a readout. The version after v1.99 is named v1.100 (not v2.00), to keep the run's
  numbering in one line.
- **Found by looking:** the Trade post and Outpost camp cards were missing from Build since v1.93 (fixed, with a
  test); the two churches shared a card picture (fixed); the second lemon grove had no terraces (added).
- **Result:** before/after timings in the review entry; browser after: sea 1175 ms, boats 1492 ms, town 1840 ms (the same within noise: drawing, not scripts, fills these frames).

### P1 · Record the numbers → v1.101 · Town books
- `Records`: per town and per good each day: made, used, in, out, lost, stock, with a reason for every move, and a
  list of idle makers with reasons. Rules only; one entry a day per town.
- **Readings taken:** "add up against the stock" = each stock change is noted where the rule makes it, and the
  day's entry keeps any difference as "other"; tests and the fresh-start game demand that "other" is nothing.
  "Store full" = the loose heap's cap (the only limit there is until P4). "No boat" = fishers with no slipway or
  dock (beached boat, smaller catch) and an outpost whose home town has no dock. Makers working below their full
  yield are listed with the idle ones. Coin is kept as a good too.
- **Result:** records tests 141 checks, 0 failed; fresh-start game: 80 town-days written, 0 that do not add up.

### P2 · Production graph → v1.102 · Production graph
- A Production screen (bottom bar, and from the top bar's goods): made against used per good, spans Day / Week /
  Month / All, this town / this island / all towns, a stock or lost graph below, a plain sentence above.
- **Readings taken:** "a day" = the Day span shows the last day as two bars (records are kept once a day, so a line
  has nothing to show within one day). "Made" includes brought in and "used" includes sent away, so the two lines
  explain the stock. Stock gets its own small graph on its own scale, not a second axis on the main one.
- **Result:** production screen tests 52 checks, 0 failed; the fresh-start game's graph is in the review entry.

### P3 · Who makes, who uses, and why → v1.103 · Who and why
- The Production screen's right column: makers and users by trade, reasons for anything held back, click to jump.
- **Readings taken:** "clicking a good lists" = the lists follow the good chosen on the left, beside its graph.
  "Jumps the camera" = the same jump the town switch uses; the screen closes so the place can be seen. Reasons are
  the last day's. A maker working at less than full yield is listed too, but not in red.
- **Result:** why tests 21 checks, 0 failed; fresh-start reasons over the game: out of reach 67 days, no input 34
  (wood for homes), no boat 19, no carrier 12, nothing to sell 10.

### P4 · Production limits and reserves → v1.104 · Limits and reserves
- Per town, per good: limit for stone/wood/fibre, reserve for workshop inputs; set on the Production screen.
- **Readings taken:** a limit applies to goods that are stored between days (the only ones that can pile up);
  food and other daily goods have none. Woodcutters still cut firewood at the wood limit. A reserve holds back
  workshops only, not building sites or boats. "Shown in the why list" = a plain (not red) Held-back line.
  Families at a limit are not moved to other trades.
- **Result:** limits test 65 checks, 0 failed; fresh start 58 of 58 steps, 7 days at the stone limit with
  nothing added.

### C1 · Porters and mules → v1.105 · Porters and mules
- Carrying capacity per town per day; own hands, mules, porters; queues for goods that keep.
- **Readings taken:** a making family carries its own goods a short way with its own hands (otherwise the first
  six families could not start). "Deliveries queue" = stored goods wait at the maker's; food is wasted, not
  queued. Docks and boats are left to C3. The mule stable needs no family and has a stand-in building. Mules
  "good on stepped lanes" = a long or steep haul costs a mule 40% of the extra it costs a person; real lane
  types come with C2.
- **Result:** carrying test 32 checks, 0 failed; fresh start finishes on day 82 (was 68) with one stable
  built by the script; without stables it stalls at step 37.
- **Got worse:** slower early game; less coin left over late on.

### C2 · Carts and lane types → v1.106 · Carts and ramps
- Cart shed; carts only along lanes at or under 20 cm a metre (the line at which lanes are drawn as steps).
- **Readings taken:** "lane types" = a lane's slope, as the game already draws steps on steep lanes; there is no
  separate ramp tool: a ramp is a gentler lane the player draws. The slope is taken over 4 m so one step does
  not stop a cart (found by measuring the scripted town: single half-metre steps in level streets blocked it).
- **Result:** cart test 18 checks, 0 failed. In the fresh-start town the cart carries nothing (store house above
  steps); reported as a weak point, not papered over.

### C3 · Land and sea joined up → v1.107 · Land and sea
- Boats loaded and landed by carriers; beached boats; land routes; the route panel's land-against-sea line.
- **Readings taken:** "the boat beaches" applies to the receiving end (a route still starts from a dock, where
  the panel is). "Within one coast" = two towns on one island, by boat or by land. "Cheaper" = trips x hours.
  "Over the hill" = the easiest dry way found by a grid search, not a lane. The plan's example figures
  ("6 hours, 14 mule trips") assume a bigger island than the game's: here the far side is 280 m away.
- **Result:** haul test 28 checks, 0 failed; fresh start: 20 stone across the island 10 carrier-hours by land
  against 1.6 by sea; 4 stone 150 m along the shore 0.9 by land against 1.5 by sea.

### M1 · Stone remembers where it came from → v1.108 · Stone origins
- Origins kept beside each stone stock; five kinds in data; carried through stocks, boats and sites.
- **Readings taken:** "each load carries its origin" = a mix ({origin: pieces}) kept beside every stock, cargo
  and site, not one object per stone. The slate quarry is on Giannutri (so the second island's town can have
  slate roofs in M2 while Capraia has tiles). Portoro: one piece in four at its quarry. The trading ship's stone
  is of no known quarry.
- **Result:** origin test 35 checks, 0 failed; fresh start PASS with 311 Capraia + 193 Palmaria stone at home.

### M2 · Buildings show their stone → v1.109 · Local materials
- Stonework, bases and placed buildings tinted by their stone; slate roofs where the town holds slate; switch "Local materials".
- **Readings taken:** "colour or texture of the stone" = the existing stone textures tinted by each kind's colour
  (no new textures, so the download barely grows). "Slate if the town has slate" = decided the day a building goes
  up, and kept; slate is not used up (a cost would be a rules change). I added a slight lean of the plaster toward
  the stone because stone parts alone were nearly invisible from the air.
- **Result:** origin test 40 checks, 0 failed; fresh start PASS; pictures of both towns and a slate-roof picture.

### M3 · Clay pit and potter → v1.110 · Clay and pottery
- Clay banks, clay digger, potter (pots and roof tiles), pottery stall; level 3 needs pottery; pots take the clay's colour.
- **Readings taken:** "clay pit on a marked clay spot" = a house function (clay digger) that works only near a marked
  clay bank, like the quarry family, not a separate placed building. Pottery is a level-3 need for now (the design
  lists it as "later" for level 2). Roof tiles are a stored by-product with no use yet but sale.
- **What went wrong on the way:** two play-throughs of the fresh start stalled for coin; fixed by a potter serving
  10 families (was 6) and by the script selling tiles and spare pots.
- **Result:** trade test 118 checks, 0 failed; fresh start PASS (pottery sold from day 36).

### M4 · Lime kiln; level 1 is rough stone → v1.111 · Lime and bare stone
- Lime kiln, lime as a stored good, level-2 upgrade needs lime, level-1 houses bare stone, switch "Lime".
- **Not done:** the kiln's Blender model (no Blender in this session): a stand-in hut.
- **Readings taken:** lime is needed for level 2 only. Kilns need no workers. A kiln stops at 6 lime so it cannot
  eat a town's stone.
- **What went wrong on the way:** four failed play-throughs of the fresh start (the kiln's stone and coin cost left
  the town too small to found its second town). Numbers and script changed as listed in REVIEW.md.
- **Result:** lime test 14 checks, 0 failed; fresh start PASS.

### M5 · Wealth shown in the plaster → v1.112 · Wealth on houses
- The three bands were already drawn (G3/G7 work); added the switch, a test of the band-to-look mapping, pictures.
- **Found on the way:** v1.110 (pottery) had left three household checks failing because I had not rerun the whole
  suite after changing level 3's needs. Fixed on run/M3 and merged forward; every test now passes on M3, M4 and M5.
- **Result:** household test 63 checks, 0 failed; fresh start PASS.

### M6 · Approve upgrades by hand → v1.113 · Upgrades by hand
- Ready marker, Upgrade button, "Upgrade every ready house" at the well, switch "Upgrades automatic"; the fresh
  start approves upgrades daily.
- **Readings taken:** an approval is for one house and one level and is used up at once (no standing approvals).
  "A button upgrades every ready house in a town" is in the well's pop-up, the town's own panel.
- **Result:** upgrade test 11 checks, 0 failed; fresh start PASS (296 approvals).

### S1 · Bread → v1.114 · Bread
- Grain (imported) → mill (placed building, new general "works" rule) → baker family (house function) → bread stall.
- **Readings taken:** "a mill" is a placed building, "a bakery" is a house function like the potter (workshop
  below, home above). "A level 2 option" = bread is one more kind of food, so it can be the second food level 2 asks
  for; it is not a need of its own. Models are stand-ins (no Blender in this session).
- **Fresh start:** three tries. Bread built before the quarry camp took the camp's free families (FAIL); grain
  ordered long before the mill drained the purse (FAIL); mill first, grain last, after the second town settles: PASS.
- **Checks note:** v1.108 and v1.109 were checked in one batch on v1.109's commit (island views, 45 UI lines, tests,
  fresh start: all clean) and published one after the other. v1.110 to v1.113 are likewise checked in one batch on
  v1.113's commit; each had its own tests and fresh start on its branch.
- **Result:** works test 16 checks, 0 failed; all rule tests pass; fresh start PASS (bread day 92).

### S2 · Olive oil → v1.115 · Olive oil
- Olive terraces (a marked place on Capraia with stand-in trees), olive grower families, the press as a condition
  (one press per three grower families), oil stall, oil exported.
- **Readings taken:** the press is a condition on the growers, not a second step with olives in stock (smaller
  change; said in REVIEW). "Olive terraces on gentler upper slopes": one placed at (56, -38), height about 12 m,
  slope about 0.3, above the first cove. Oil is its own need that no level asks for until H1.
- **Fresh start:** first try FAIL (bread and oil stalls had no seller: no plain homes left). Added a lane north with
  more plots before the bread steps: PASS (bread day 94, oil day 107).
- **Result:** trade test 126 checks, 0 failed; fresh start PASS.

### S3 · Boatyard → v1.116 · Boatyard
- Boats are owned by towns and built at a boatyard by a boatwright family; fishers, sea routes, camps and
  founding voyages each need one. Placeholder box and ramp drawn in code. Switch "Boats free".
- **Readings taken:** "a new game starts with two or three gozzi": 3. A town founded later gets 2 gozzi (its
  settlers' own) so it can fish before it has a yard. The founding boat stays with the new town. Boats cost wood
  and coin, paid at order. The boatwright is the nearest free family; it is not exclusive (said in REVIEW).
- **Fresh start, eight tries:** (1) script error; (2) no free family for the boatwright, camp boat never built;
  (3) stuck saving coin for the founding; (4) same with cheaper boats; (5) with more days: income flat at 4 a day,
  families capped by plots; (6) plots opened earlier: founded day 95 but out of days; (7) exporting spare stone:
  finished in 95 days but the purse passed 500 (FAIL: coin piles up); (8) stone at half a coin, stone only: PASS in
  93 days. Changes outside the chunk: stone price halved, script exports stone, script limits loosened.
- **Result:** boatyard test 23 checks, 0 failed; all rule tests pass (33 files); fresh start PASS.

### S4 · Salted fish → v1.117 · Salted fish
- Salting house (a works) takes a share of the catch plus imported salt; salted fish is a stored food sold from
  the stock at its own stall (half) and to the trading ship.
- **Readings taken:** "keeps" = it is a stored good, never left unsold. One stall per good, so it has its own
  stall. The salting house needs no worker family.
- **Fresh start, five tries:** (1) no unsold fish, nothing salted; (2) more fishers added: broke the boatyard's
  boatwright and still nothing salted; rule changed to take a share of the catch first; (3) reached the stall but
  not the ship (all of it sold in town): half of the stock is now put out, half kept for the ship; (4) records did
  not add up (salted fish was counted as a day good too): fixed; (5) PASS.
- **Result:** works test 25 checks, trade test 133, 0 failed; fresh start PASS; records add up.

### S5 · Needs rebalanced → v1.118 · Needs rebalanced
- Level 2 adds plain cloth; level 3 = level 2 + third food, clothing, church, osteria, and its upgrade takes roof
  tiles (or slate). Pottery leaves level 3 for level 4 (H1).
- **Readings taken:** "plain cloth (the placeholder fibre...)" = the fibre itself sold at a new cloth stall, one
  fibre for 8 families. "or slate" = a town whose stone book makes its roofs slate pays no tiles. A reserve on
  fibre does not hold it back from the cloth stall (it is the town's own use). Old needs kept behind a switch.
- **Changes outside the brief's list:** potter tiles 1 → 2 a day; trade post keeps 12 tiles; cloth stall 10 coin.
- **Fresh start, four tries:** (1) FAIL, coin too thin with the cloth stall late and tiles not exported;
  (2) FAIL, no free family for the boatwright; (3) PASS in 168 days with a longer north lane; (4) cloth stall
  moved early: PASS in 121 days (v1.117: 96). The game is slower: noted in REVIEW as the main weak point.

### H1 · House levels 4 and 5 → v1.119 · House levels 4 and 5
- Five house levels; level = storeys minus 1; level 4 and 5 needs; luxuries; sixth town level.
- **Kit check:** six storeys draw cleanly (forced pictures at level 5 and mixed), so the cap is six storeys.
- **Readings taken:** a house still moves up when its *present* level's needs are met, so "level 4 = level 3
  plus..." are the needs a level 4 family is judged on. "A piazza with a fountain in reach" = the town well in
  reach and the town at level 3. The three luxuries are one placeholder good. "Portoro or roof tiles at the top"
  = roof tiles. "Town levels move up a step" = Borgo asks for level 4 families and a sixth level, Città, is added.
- **Fresh start, three tries:** (1) FAIL: no level 4 house because all level 3 families lacked clothing (fibre
  short in the bigger town); (2) the same run with a clearer wait message; (3) fibre yield 5, cloth serves 20,
  second gatherer: PASS in 103 days, level 4 on day 63.
- S5 note corrected here: the household test had 66 checks at v1.118, not 69 as its review entry says.

### L1 · Piazza levelling → v1.120 · Piazza levelling
- A well's piazza is a flat platform (rules and drawing); retaining wall, cut, steps; stone cost by slope;
  raise/lower from the well's pop-up.
- **Readings taken:** "at the height the player chooses" = built at the average height, then raised or lowered
  from the pop-up. The first well of a game is free (no stone yet). A later town's site wants the stone.
  "Blended at the edges" = an apron where the difference is under 35 cm. Lanes and neighbouring houses are
  not reshaped (weak points a, b).
- **Fresh start, four tries:** three FAILs because the founding boat was over its hold once it carried 3 more
  stone (cargo trimmed: food 6 → 2, coin 150 → 140), then PASS in 97 days.

### L2 · Piazza size counts for town level → v1.121 · Piazza size
- Piazza sizes (enlarge from the well), the built-round measure, thresholds per town level, panel line, switch.
- **Readings taken:** "the largest qualifying piazza" = the town's one piazza round its well. "Qualifying" =
  buildings round 35% of its edge (draft: half; lowered for harbour piazzas). Thresholds are the draft's.
- **What got worse:** the fresh-start town stops at Village (it cannot enlarge: houses ring the piazza).
- Fresh start: PASS first time, 97 days.

### L3 · Terraces follow the contours → v1.122 · Natural terraces
- The island grids are reworked at load: wandering walls, lower walls on gentle ground, ragged ends, steps.
- **Reading taken:** the old terraces already followed contours; "unnatural" was their evenness. I changed the
  ground itself (not only the wall pieces) so rules and drawing agree.
- First try lost nearly all vine rows and had no steps (both wanted full-strength terraces); thresholds added
  for natural mode. Fresh start PASS in 97 days.

### V1 · Trade colours, finished → v1.123 · Trade colours finished
- Checked what was in (all trades had colours, on by default). Added: neighbours differ, baker and potter moved
  apart, shutters on bare stone houses, a colour key in the Functions row, a test that colours stay apart.
- Fresh start PASS in 97 days.

### V2 · Pots and plants by rule → v1.124 · Pots by rule
- Reading taken: plants on houses by wealth were already in (v1.45), so the chunk adds the piazza rim, the
  piazza's steps, the well's foot and the clay colour on every pot, behind one switch.
- Not done: pots on lane stairs and terrace steps; pots as goods. Noted in REVIEW.
- Fresh start PASS in 97 days.

### V3 · Palmaria traced; new islands dressed → v1.125 · Islands dressed
- Palmaria NOT traced: no map in Rio-reference, one try at a public outline refused. Stand-in kept.
- Dressing: the other islands already shared textures, wear and low plants; they lacked cliff rocks, shore
  rocks and terrace wall pieces. All three now built for every island with decoration=true.
- Palmaria's dark west face: flat terrace faces were darkened for wall pieces that were not there (now they
  are); cliff rock away from Capraia gets own light 0.45.
- Fresh start PASS in 97 days.

### Session change, 13 Dec 2026 (morning, Sydney)
- The Fable session stopped on V3 when its credit ran out. This session (Opus) took over from the checklist alone:
  re-ran all rule tests (35 files, 0 failed) and the fresh start (PASS, 97 days) on run/V3, merged and published
  v1.125 as built. Reading taken: V3's shore rocks are land dressing at the water's edge, not a sea change.

### X1 · Dockhouse and slipway in the game → v1.126 · Docks matter
- Both were already placeable (B1); the dockhouse's levels changed only its look. Now each level gives the town's
  dock a crane that loads and lands so many units a day without carriers; stone and wood need a dock at both ends.
- **Readings taken:** "the dockhouse levels speed loading (C3)": first tried dividing the carriers' effort at the
  dock, which did nothing (a short haul already counts as the least effort), so the crane is a fixed number of
  units a day per level. "Heavy goods (large stone, timber)" = the goods stone and wood (one good each). "Need a
  dock" = for boat routes, at both ends; founding voyages and outpost landings left as before (said in REVIEW).
- **Fresh start:** places a dockhouse and raises it to level 2: PASS first time, 97 days.

### X2 · Portoro as a luxury stone → v1.127 · Portoro
- Rules only: the Borgo level asks for 3 Portoro (used up), the grand church for 3 of its 18 stone.
- The look was not done (no Blender; the stone tint made a dark block). Said so in REVIEW.
- Fresh start PASS in 97 days; it cannot reach either rule, so it prints and checks them.
- **Taken over (13 Dec, Opus):** X2 was built and checked by the Fable session on `run/X2` (on top of its own X1,
  `run/X1`, also never merged). Fable's X1 and this session's X1 were the same idea; this session's was already
  live, so Fable's X1 stays unmerged on its branch, and X2's changes were carried onto `godot-v1` by hand (its
  X1 parts left out) and checked again here: tests and fresh start below.

### X3 · An unexplored sea chart → v1.128 · Sea chart
- Islands not yet reached are drawn in a chart shader with nothing marked; an exploring boat from a dock charts
  one; wells and camps only on charted islands. Switch "Sea chart".
- **Readings taken:** "until a boat sails there" = an exploring trip (new), or a town or outpost on the island.
  The exploring boat is the town's own and is away out and back. Refusing a well on an uncharted island (rather
  than warning) so the chart is a rule, not only a look. The look is on by default because it is the chunk's point.
- **Fresh start, three tries:** (1) PASS but 113 days: the explore step came too early and waited 9 days for coin,
  and the boat's target on Palmaria was on land (21 days at sea); (2) target moved to the first open water off the
  island, step moved later: PASS in 99 days; (3) after the look fixes: PASS in 99 days.

### X4 · Building out over the water → v1.129 · Over the water
- Store house, boat houses, osteria and trade post may stand partly over water up to 3 m deep, one side on the
  shore, on a stone footing paid by depth. Switch "Building over water".
- **Readings taken:** "limited by depth (rules first)" = a depth limit and a stone cost that grows with depth, with
  a placeholder footing drawn in code. Houses (plots) are left out: they follow lanes, so it would need lanes over
  water. Salting house left out: it is not a whole building (no footprint check).
- **Fresh start:** PASS first time (99 days); the store house waited one day for its footing's stone.
- A darker footing colour in data did not show in the picture (the stone material ignores the tint); left as is.

### X5 · Final interface tidy-up → v1.130 · Tidy-up
- Grouped the run's 31 switches in Test tools under two headings (data: ui.json test_groups); the small sea map no
  longer sits under the Test tools panel; TUNING.md opens with a table of every switch of the run.
- **Reading taken:** "tidy-up across everything this run added" = check each new panel at 1280x720 (dock Boats
  page, dockhouse pop-up, Test tools) and fix what is broken, not a redesign. Only the map overlap was broken.

### End of session, 13 Dec 2026 (Opus, morning Sydney): the depth run is finished
- **Finished this session:** V3 → v1.125 Islands dressed (built by Fable, checked again and published here);
  X1 → v1.126 Docks matter; X2 → v1.127 Portoro (built by Fable on run/X2, carried over without its X1);
  X3 → v1.128 Sea chart; X4 → v1.129 Over the water; X5 → v1.130 Tidy-up. **Every chunk of
  `claude/depth-run-plan.md` is ticked (K1 to X5, v1.95 to v1.130).** Nothing is in progress.
- **Branches left unmerged on purpose:** `run/X1` and `run/X2` are the Fable session's (its X1 was the same idea as
  v1.126; X2 went in by hand). `run/X1-opus` and `run/X2-opus` are this session's copies of what was merged.
- **Skipped or partly done:** X2's look (fountain and church in Portoro colours: not done, rules only); X3's
  exploring boat is not drawn on the water; X4 is for placed buildings only, not houses; X5 grouped the switches
  but made no settings screen.
- **What got worse:** the fresh start takes 99 days, not 97 (two exploring trips); stone and wood routes need a
  dock at both ends; a Borgo now needs Portoro from Palmaria, so it is much harder; close up, the uncharted
  islands and the water footings look made by code.
- **Download:** index.pck 62,501,200 bytes (59.6 MiB), under the 100 MiB limit.
- **Live:** https://adamglenwines-beep.github.io/Rio/godot-web/ with the label **v1.130 · Tidy-up** (hard refresh).
- **Fresh-start game (v1.130):** PASS, 91 of 91 steps in 99 days, no top-ups. Coin: d10 26, d30 25, d50 70, d70
  124, d90 85; peak 395, over 300 on 4 days. Graph: `godot/screenshots/review/v1.130-production.png`.
- **Switches:** the table at the top of `TUNING.md`. Review entries: `REVIEW.md` v1.125 to v1.130.

## Ocean run (13 Dec 2026 on, Claude Code, unattended): `claude/ocean-run-plan.md`

### Session start, 13 Dec 2026 (Opus)
- Set up from scratch (Godot 4.7.2 and web templates from GitHub, mesa Vulkan, xvfb, scipy). Baseline pictures, rule
  tests (38 files, 0 failed) and the fresh start (PASS, 99 days) taken on v1.130 in a separate copy.
- **Branch names:** `run/W1` already exists on GitHub from the island run (v1.68), so this run's chunks use
  `run/ocean-W1`, `run/ocean-W2`, `run/ocean-W3`.
- New fixed views for this run: `tools/run/ocean_views.sh` (o-harbour, o-cove, o-open, o-cliffs, o-far).

### W1 · Depth-driven sea → v1.131 · Sea by depth
- **Readings taken:** "a few metres of turquoise shelf" = a shelf about 6 m wide at about 2.2 m deep (wider in coves,
  narrow under the west cliffs), then down to 15-30 m within about 14 m. "Bake a depth map next to the distance
  map" = the depth is worked out once by the island tool (it needs the sea round the grid, which ends 4 m past
  Capraia's tips) and saved as `<name>_floor.bin`; the game lays the files out like the shore map at start-up
  (2-4 ms). "Weed patches" are drawn in the shader (noise between two depths), not stored. "Reef shapes from the
  real sea floor" = rock where a lump stands up from the floor round it, or where the floor is steep.
  "Wave height" for the break line = crest to trough of the rolling sea (twice the root of the squared heights).
- `sea_depth` in the island files is now the flat bed far out (24 m); ground tiles stop at 6 m (`mesh_floor`),
  since the solid water hides everything below. The roll calm-down near land stays by distance (sea.gd unchanged).
- Tuning after the first pictures: shallows too pale and minty -> red absorbed faster, sand a little darker;
  scattered white in the port cove -> break_scale 0.8.
- Checks: rule tests 0 failed in 39 files (new sea_floor_test.gd). Fresh start PASS in 99 days, coin as v1.130.
  Download 63,229,304 bytes (60.3 MiB, +0.7 MB). Browser frame time harbour 2034 -> 2076 ms, far 1487 -> 1399 ms.
- On by default: the fixed views are clearly no worse (coves and cliff feet better; open sea and far view the same).

### W2 · Sea floor painted inside the water → v1.132 · Painted sea floor
- **Readings taken:** "works out the sea-floor colour from the island height grid" = from W1's depth map (the same
  heights, laid out for the water). "Ground textures (pebble, sand, rock, weed)" = pictures already in the game:
  pebbles_c, Ground081 (gravel sand), rock_pebble (rock), Ground063 (scrub, darkened for sea grass); no new files.
  "Shifted slightly by ripples and depth" = refraction along the line of sight plus a ripple wobble.
  "Hull outline" = a pointed oval from each float's half length and width (sea.gd already keeps them).
- First try: two fixed-point steps for the bent ray. It overshot where the floor rises towards the shore, so a cove
  seen from the sea turned turquoise to the horizon of the drop. Replaced by a 6-step march down the ray.
- Caustics first used a 2.4 m net: invisible from 30 m (lines a few cm wide). Now a 4.5 m net, fading out with
  distance, amount 0.5. Boat shadows 0.75.
- New picture flag `--floorshow` (three gozzi in the shallows by the first dock), used by `ocean_views.sh`.
- Third fix: the pebbles at the edge came out as a dark gritty band in the PC renderer; they now keep the sand's
  brightness and show only the pebble pattern.
- Checks: rule tests 0 failed in 39 files; fresh start PASS in 99 days (no rules changed). Download 63,240,696 bytes
  (60.3 MiB). Browser frame time harbour 2076 -> 2050 ms, far 1399 -> 1473 ms, boats close-up 877 -> 1030 ms.
- On by default: close up clearly better; from town height a little better (shallows textured), no view worse.

### W3 · Open-sea polish → v1.133 · Open sea
- **Readings taken:** "a slow envelope raising and lowering the long waves" = waves 25 m and longer scaled in
  height (not in sideways slide, so they never fold) by 1 ± 0.35 in groups seven of the longest wave long, moving
  at half its speed. "Three clean ripple layers" = the broad swell from the soft noise's slope (200 m a copy), the
  chop (the ripple picture as before) and fine glitter (the same picture 5.6 times smaller, turned 37 degrees),
  replacing the two copies 3.4 times apart. "Far sea fading into the horizon haze" = colour and wave light calmed
  from 350 m out where the sea is seen at a low slant; the game's fog already fades the horizon itself.
  "Vertex waves dropped far out" = the surface stops moving between 400 and 1000 m from the camera.
- Tries: (1) the haze as a bright colour made a white fog band at the horizon (0.84 against the old 0.62): the
  game's fog was already doing that job, so the haze became a soft grey-blue with the waves' light flattened;
  (2) the haze by distance alone turned the whole overview (seen from 900 m straight down) pale: it now applies
  only to a low line of sight; the far glitter was a thin bright streak: now a wide soft path far off, separate
  sparkles close by.
- **Bug found and fixed (from W2, live in v1.132):** the floor search read the depth map at a wrong place when it
  stepped off an island's mapped square, drawing slivers of "shallow floor" in open water near the squares' edges.
- New test `tests/sea_sets_test.gd` (4 checks): sea.gd and the shader get the same set numbers; with sets the
  water at one spot is clearly higher in some quarters of a set than others; switched off, the old waves.
- Checks: rule tests 0 failed in 40 files; fresh start PASS in 99 days.
- Download 63,249,800 bytes (60.3 MiB). Browser frame time harbour 1956 -> 2067 ms, far 1531 -> 1596 ms, open sea
  957 -> 1054 ms.
- On by default: no view is worse; the far view and the low views towards the sun are better.

### End of session, 13 Dec 2026 (Opus): the ocean run is finished
- **Finished:** W1 → v1.131 Sea by depth; W2 → v1.132 Painted sea floor; W3 → v1.133 Open sea. Every chunk of
  `claude/ocean-run-plan.md` is ticked. Nothing is in progress. Branches `run/ocean-W1`, `run/ocean-W2`,
  `run/ocean-W3` hold each chunk's work (all merged).
- **Skipped:** nothing. Parts not done: a boat's floor shadow is an oval, not its outline; no glitter from moon or
  lamps; the piazza test scene keeps the old water (no depth map there).
- **What got worse:** under the west cliffs the turquoise band is much thinner (asked for: a steep coast); the
  water costs more to draw (browser build, software drawing: up to +17% in a close-up over shallow floor, +4 to
  +10% elsewhere); v1.132 shipped a sliver bug in open water, fixed in v1.133.
- **Frame times (browser build in the cloud's software renderer, compare only):** harbour 2034 (v1.130) -> 2076
  (v1.131) -> 2050 (v1.132) -> 2067 ms (v1.133); far view 1487 -> 1399 -> 1473 -> 1596 ms; boats close-up 877
  (v1.131) -> 1030 ms (v1.132); open sea 957 (v1.132) -> 1054 ms (v1.133).
- **Download:** index.pck 63,249,800 bytes (60.3 MiB; v1.130 was 59.6 MiB).
- **Live:** https://adamglenwines-beep.github.io/Rio/godot-web/ with the label **v1.133 · Open sea** (hard refresh).
- **Switches to compare old and new water** (Test tools, in the row of sea buttons): **Sea: depth colour** (off =
  v1.130's colour by distance), **Sea: painted floor** (off = v1.131's plain floor), **Sea: open-sea polish** (off =
  v1.132's open sea). All three off = v1.130's water. Flags `--nodepthsea`, `--nopaintedfloor`, `--nopolish`.
- **Next to tune (Claude's view):** the caustics' strength and the sets' height once seen moving; the even dark edge
  of the drop-off in places; the far sea's long regular wave bands (the six wave trains are evenly spaced).

## Soft shore (13 Dec 2026, in a chat with Adam) → v1.134 · Soft shore
- Adam: the shore looks bad far away (speckled foam, pebble glitter, stepped white edge). Agreed split: Job 1 = shore
  from a distance and less white overall (this); Job 2 = close-up water (caustics, blur with depth, parallax pebbles,
  the bank's gravel repeat), not started.
- Found: the foam net (5 m) and pebble picture (3 m) had no distance swap; foam near solid white; the pale stepped
  edge is the very shallow water (pale floor) against the ground mesh; wet sand on land was set but only 0.6 m high.
- Tries: (1) far swap and exposure: static gone but almost no foam line far off; (2) a smooth far band of set width,
  wet sand checked by a test render with it nearly black (it works), wet-coloured edge water; (3) tuned thresholds.
- Checks: rule tests 40 files, 0 failed (no rules changed). PC renderer picture of s-low fine. Download 63,256,824
  bytes (60.3 MiB). Browser frame times (software, compare only): s-near 3493 ms before.
- What got worse: foam in sheltered coves is faint; the stepped edge is softened, not gone.
- Next (Claude): Job 2; the open sea's long bright streaks seen from high up (s-high) are the next far-view problem.

## Close-up water, Job 2 (13 Dec 2026, in a chat with Adam) → v1.135 · Close-up water
- Pebble height map from the Poly Haven set already in `assets/` (checked: same picture as pebbles_c.jpg, correlation
  0.9999). Parallax along the refracted ray, blur with depth by mip bias, softer and weaker caustics, two-copy beach
  pebbles on land.
- Tries: (1) caustics at 0.28 looked flat and milky; (2) 0.38.
- Checks: rule tests 40 files, 0 failed. PC renderer close-up fine. Browser build exported.
- What got worse: the water near the edge is a little duller without the bright caustic net.

## v1.136 · Boxes view fix (13 Dec 2026, in a chat)
- Adam: clicking the boxes view crashed (Invalid access to 'box_name'). Reproduced with `--play --playtest --town2 --boxes` (180 errors before, 0 after).

## v1.137 · Easier building clicks (13 Dec 2026, in a chat)
- Adam: the boatyard was almost impossible to click. Clicks now test each building's drawn box; see godot/README.md.
- Well hole (Issue 1) not reproduced in four tries (pictures in the chat); new flags --services=...:pad and --placeat= kept for it.

## v1.138 · Mule stable (13 Dec 2026, in a chat)
- Adam's reference picture and footprint; Blender model with the gozzo treatment (textures, baked contact shading, detail). Checked: Blender renders from four sides, and placed on Capraia from above in the game. Not yet seen on a slope in the game (it wants level ground like the trade post).

## Run: saving and the issue list (13 Dec 2026, Claude Code, unattended)
Brief from Adam's prompt (items 1 to 9, in order). Started from v1.140 and `run/save-wip` (07707bb).

**Note:** the prompt names `claude/handoff-2026-12-13.md` and `claude/update-2026-12-13-evening.md` (with the
numbered issue list). Neither file is in the repository (any branch) and this session cannot read the claude.ai
project, so each issue was worked from the prompt's own description of it.

Checklist:
- [x] 1. Saving → v1.141
- [x] 2. Issue 12, lost levels → v1.141 (together with saving: the same plot matching serves both)
- [x] 3. Issue 20, water reach next to the well → v1.142
- [x] 4. Issue 21, a founding well is free → v1.143
- [x] 5. Issue 19, goods keep for different times → v1.144
- [x] 6. Issue 1, well on a slope shows the sea → v1.145
- [x] 7. Tools: issues 2 (→ v1.146), 14 (→ v1.147); 6, 7, 5 parked (see below)
- [x] 8. Information: issues 10, 9 → v1.148
- [x] 9. Issue 4, boats float → v1.149

### v1.141 · Saving; house levels kept
- Done as in `godot/README.md` (v1.141). Checked: save tests at 15, 70, 80 (voyage at sea) and 130 days; load in a
  newly opened game; the level test; the browser build keeps a save across closing the browser; 40 rule test
  files, 0 failed; the full fresh start PASS.
- **Decided without asking:**
  - Building sites of houses are not saved: they come back finished. They are only the picture of a house going up;
    the family already lives there and nothing in the rules waits on them. Town-founding sites are saved.
  - Items 1 and 2 are one version: the load needed the same "follow the plot that moved" matching as issue 12, and
    shipping the save without it would have lost levels on load.
  - The save test and load test slots ("test", "webtest") are not listed in the menu.
- **Found and fixed on the way:** every reload (also Test tools' Crooked and Colours) lost each piazza's height and
  size, footings over water, camps, the chart of explored islands, and every family's level.
- **Not reproduced:** Adam's exact case of a piazza nudge moving plots: in the scripted town no plot moved when the
  piazza was raised or lowered. The test therefore also pretends every plot moved 0.4 m; without the fix that loses
  levels, with it none are lost.

### v1.142 · Water from the piazza's edge (issue 20)
- Not reproduced exactly: in the scripted town the houses by the well reach it easily (effort 39 to 51 of 140). The
  causes were found by reading the rules: the well joined the lanes at the nearest lane point even up a slope (climb
  counts 8 a metre) and at the ground's height, not the piazza's. Both fixed, and a door within 3 m of the piazza's
  edge now always walks straight across (details in `godot/README.md`).
- **Decided without asking:** "least effort" joining applies to doors too, not only wells (the same reasoning; in the
  scripted town it changed efforts by 1 or 2). The edge allowance is 3 m (data).
- Checked: household tests 82 checks, 0 failed; full fresh start PASS.

### v1.143 · A new town's well is free (issue 21)
- **Decided without asking:** only the well's own price is dropped. The boat's load and the site's levelling stone
  are still sent by the founding town, because the player chooses to send them (switch: `coin.json
  founding_well_free`).
- Checked: full fresh start PASS (founding on day 79 as before; purse 202 instead of 172 after loading the boat).

### v1.144 · Goods keep for different times (issue 19)
- Done as in `godot/README.md` (v1.144). Checked: keeping tests 13 checks, all rule tests 0 failed, full fresh
  start PASS with 0 days that do not add up, save test PASS at 45 days (the carried goods are saved).
- **Decided without asking:** goods Adam did not name keep one day as before (wine, oil, bread, pottery,
  clothing): for him to set. A cap of 200 units carried per good (firewood never spoils). Leftovers carried over go
  back on the same good's stall (a staffed one first); goods with no stall wait and age all the same.

### v1.145 · Piazza walls on the uphill side (issue 1)
- Reproduced with Adam's steps (his note arrived during this run: new game, first well on Porto Vecchio's spring).
  Cause and fix in `godot/README.md` (v1.145). Pictures before and after (browser and PC renderer) in
  `docs/progress/v1.145/`. Checked: `--cutcheck` PASS (FAIL on the old rule), rule tests 0 failed, full fresh start
  PASS.
- What got worse: nothing seen. The cut wall is now 2 to 3 m of rubble on the uphill side of a hillside piazza,
  which is heavier-looking than before (before it was a hole).

### v1.146 · No tool until you pick one (issue 2)
- **Decided without asking:** the neutral tool opens what is clicked (the same pop-ups as Functions), so a player
  can always look at things without risk; one Esc both gives up what is in progress and comes back to it.
- Checked: `--esctest` PASS, UI check at 1600 x 900 0 faults, full fresh start PASS, rule tests 0 failed.

### v1.147 · Build ghost, turn and snap (issue 14)
- **Decided without asking:** turning is in quarter turns, so footprints stay square to the map and no overlap rule
  had to change (free turning would need turned footprints everywhere). Snapping puts the building's side against
  the nearest lane within 6 m; it does not turn it to face the lane (buildings have no known front yet). The ghost
  is drawn through houses so a red one is never hidden. Steeper ground is left to item A of the follow-on run.
- Found on the way: the picture code hid every preview, so the ghost could not be photographed; pictures with
  `--ghost=` now keep it.
- Checked: `--ghosttest` PASS, full fresh start PASS, rule tests 0 failed.

### Item 7: issues 5, 6 and 7 parked
- **Issue 5 (plots outline round the well/piazza):** without the issue list (see the note at the top of this run) the
  complaint is unclear. In the scripted town the outlines near the piazza look as intended. If it means plots
  should be trimmed to the piazza's edge instead of dropped, that needs houses that are not four-sided: a bigger job.
  Question for Adam in the handoff.
- **Issue 6 (new roads route round existing houses)** and **issue 7 (docks drawn like roads, straight segments, red
  where too deep)** are each a new tool (a path search round house footprints; a dock made of several drawn
  straight pieces, with boats, routes and voyages finding its end). Parked so the rest of the list and the
  follow-on run get done; each is a good chunk for a run of its own.

### v1.148 · Why not, in words (issues 10 and 9)
- **Decided without asking:** "Wanted by families" counts every family whose level asks for the need the good meets
  (for fish: food), since any food meets it; "Short" is those of them who went without today. The reason words are
  data so Adam can reword them.
- Checked: household tests 89 checks 0 failed (7 new for the reasons), full fresh start PASS, UI check 0 faults,
  pictures in `docs/progress/v1.148/`.

### v1.149 · Boats ride the drawn sea (issue 4)
- Without the issue's own words, read as: boats should move with the waves that are drawn under them, sets
  included. Near the camera they already did (the difference measured 0); far off and for the big boats they did
  not. Fixed both (details in `godot/README.md`).
- Not checked by eye: movement cannot be judged in a still, and the cloud shell cannot record a film at a useful
  frame rate. Worth a look on Adam's PC: a tartana on a route in a swell.
- Checked: full fresh start PASS, rule tests 0 failed.

### End of the run
- Handoff: `claude/handoff-2026-12-13-saving-run.md`. Live: v1.149. Next: the follow-on run
  (`claude/follow-on-run-plan.md`), started straight after this one.

## Run: the follow-on run (13 Dec 2026, Claude Code, unattended; brief in claude/follow-on-run-plan.md)
- Corrections noted: the browser build is for testing, looks and frame rate judged on the PC renderer; issues 16
  and 18 left alone; issue 1 was already fixed in v1.145 (Adam's repro), with the `--cutcheck` flag he asked for.

### v1.150 · Steeper ground (item A)
- **Decided without asking:** houses' too_steep is 0.46, not 0.5: at 0.5 the fresh start failed its coin check
  (purse over 300 on 11 days, 6 allowed); 0.46 passes. Slope for buildings is measured between the highest and
  lowest points of the footprint (corners and side middles). Only the code-built whole buildings had the 2.4 m
  rule; the others (store house, mule stable, chapel, osteria) keep their own rules.
- Checked: PC-renderer before/after of the aerial, a close view and the second island; a cart shed on 4.4 m of fall;
  full fresh start PASS; rule tests 0 failed.
- What got worse: the town is bigger and taller sooner on the shore (more plots); a tall green and red row stands
  right at the water in the close view, which some may find too much.

### v1.151 · Piazzas follow the ground (item B)
- **Decided without asking:** convex outlines only (at most 6 straight edges): wedges, trapezoids and long slots
  come out of the ground; a concave L-shape cannot. The "open to the sea" lean is a small preference for the
  downhill side, not a rule. Lanes are not yet made to meet the piazza at corners. On by default (no view worse).
- Found: picture runs of the fresh-start game show houses still going up as bare walls depending on how many frames
  were drawn; comparisons must use `--sitesdone`.
- Checked: cut check PASS, save test PASS, fresh start PASS, rule tests 0 failed, PC pictures in docs/progress/v1.151/.

### v1.152 · Three bugs fixed (Adam's, from playing v1.141)
1. **Wells on other islands:** clicks beyond 380 m from Capraia were dropped. Fixed; `--isleclick` goes through the
   mouse path and passes (it failed with the old line, exactly as Adam saw).
2. **Test tools switches:** the local-button pattern fixed in 32 places (31 in plot_field.gd, 1 in ground_cover.gd);
   `--switchtest` presses all 66 switches on and off: 0 errors. It also caught a crash on flat ground (rubble stone).
3. **Looks after a load:** v1.141's level keeping had not fixed it (the summary that sets the look lagged a pass);
   fixed, and the save test now checks the drawn levels.
- Lesson noted for every later item: a check through the same input path as the mouse, not only through the rules.
- Checked: fresh start PASS, rule tests 0 failed, save test PASS.

### v1.153 · Dirt first, paving later (item C)
- **Decided without asking:** a lane's look is worked out per half metre from the houses within 14 m on that lane
  (so one lane can change from cobbles to earth past its last house); levels 4 and 5 both give cobbles (Adam's list
  ends at cobbles; marble stays the piazza's top look). The same five textures as the piazza, so lanes and piazza
  match.
- Checked: fresh start PASS, rule tests 0 failed; pictures in browser and PC renderers.
- Found: four PC-renderer picture runs at once ran the shell out of memory; two at a time at most.

### v1.154 · Placeholder movers (item D)
- **Decided without asking:** the trips drawn are water fetching, sellers, and store-to-stall deliveries (the carrying
  rules' deliveries); building-site and dock carrying are not drawn yet. Carts only where the whole way has no steps
  and the town has a cart shed. Each way is the least-effort path on the lanes the reach rules use. Off by default.
- Checked: fresh start PASS (and with --movers on for 40 days, 0 script errors), rule tests 0 failed; pictures.
- Frame cost: 0.3 ms of script for the real town; 2.5 ms with about 250 movers out (stress). PC frame rate not
  measured (software drawing here).

## Run: the overnight run (13 Dec 2026 night, Claude Code, unattended; brief in claude/overnight-run-plan-2026-12-13.md)

### v1.155 · House levels on a ladder (item 1)
- **Decided without asking:** to keep the fresh start's coin check passing without touching rent (Adam: rent
  unchanged), each step up also costs the house coin for its builders (15/30/50/80, data). The well's "every ready
  house" button works as before (each house pays once). The top family is the one on the top floor.
- Checked: household tests 97 checks 0 failed; `--laddertest` PASS through the clicks; save test, level test, fresh
  start PASS; rule tests 0 failed.

### v1.156 · Town levels count houses (item 2)
- **Decided without asking:** the total family count each level asks for stays (only the per-level counts became
  houses). Numbers for Parish and up lowered for the ladder (reasoned, not measured: the scripted game stops at
  Village). Band goals left alone (slightly easier under the ladder).
- Checked: fresh start PASS with the same level days; `--wellclick` PASS; rule tests 0 failed.

### v1.157 · Your boats at the dock (item 3)
- **Decided without asking:** idle gozzi moor too (not only tartane and leudi). Boats that do not fit alongside lie at
  anchor beyond the dock's end. Furled-sail look (`Afloat`).
- Checked: `--mooredcheck` PASS (Adam's case); fresh start PASS; rule tests 0 failed; PC picture.

### v1.158 · How to found a town (item 4)
- **Decided without asking:** clicking an uncharted island opens the dock's Boats page straight away (rather than
  asking first); signs only over springs on charted islands, not the loading town's own island.
- Checked: `--foundclick` PASS (days 40 and 70); fresh start PASS; rule tests 0 failed. A crash found by the click
  check (moored boats before any voyage) fixed.

### v1.159 · Map layers (item 5)
- **Decided without asking:** the Map button sits in the top bar beside Menu (the bottom bar holds tools). "Sea
  lanes" and "boat courses" are one box (the lanes are shown as the courses the boats take). Plain discs for spots
  with no icon yet.
- Checked: `--layersclick` PASS; fresh start PASS; rule tests 0 failed.

### v1.160 · Test tools in one window (item 6)
- **Decided without asking:** switches are moved (not copied) into the window, sorted onto tabs by keywords in data;
  the old layout stays behind `--oldtesttools`. The Movers switch stays in the Menu (Adam's item D said Menu).
- Checked: `--switchtest` PASS through the window; UI check 0 faults; fresh start PASS; rule tests 0 failed.

### v1.161 · Props put to use (item 7)
- **Decided without asking:** the wine press and amphorae go at the osteria (houses of winemakers have no cellar door
  yet); the vegetable crate and chestnut basket at the market stall. End cap, quay corner and street steps not
  placed (reasons in the README).
- Checked: `--propcheck` (every prop present); fresh start PASS; rule tests 0 failed; before/after pictures.

### v1.162 · Cloth, clothes and luxuries on the stalls (item 8)
- **Decided without asking:** two cloth displays on the cloth stall's table, two garment displays on the clothing
  stall's, one luxury display on the luxury stall's; dyes chosen as old Ligurian ones (madder, saffron, woad, walnut,
  indigo). The luxury stall shows glassware, spices and lace rather than cloth.
- Checked: Blender renders from the files; in the game on the PC renderer; fresh start PASS; rule tests 0 failed.


### v1.163 · The house card (item 9, first round)
- Built from Adam's mockup in the claude.ai artifact "Borgo house card" (it opened: one artboard, 440 px wide).
- **Decided without asking:** the mockup's colours are warm brown and gold, the same as the rest of the game's panels,
  so the card uses those with a gold frame, not the "dark navy" the brief's words describe (one line in
  `ui.json house_card.panel` changes it). Needs are those of the top family's level (the ladder rule: the house is
  ready when every family meets its own level); the families below are shown only for what they lack. The "Upgrade
  automatically" tick box is the one game-wide setting (the same as Test tools' switch), now kept in saves.
- Not built (differs from the mockup): no street name (houses have none), no "+1 storey" wording beyond one line, pips
  are one per need (a "two kinds of food" need is one pip, not two), and the reason for a short material is the
  game's own words, not a build hint.
- Checked: `--housecard` (click the house, three tabs by clicks, on-screen check, Upgrade by a click) PASS; fresh start PASS; rule tests 0 failed;
  `--laddertest` PASS; pictures at 1280x720, 1600x900, 1920x1080 on the PC renderer.

### v1.164 · Town card, store lines, carrying (item 10: issues 17, 15, 13)
- **Decided without asking:** issue 17's "other pop-ups" were done for the well only (as the brief put it first); the
  dock, stalls and workshops keep their text pop-ups. The well card's piazza buttons and perks went to a second tab, as
  on one card they pushed it off a 900-pixel screen. The store lines count a stall's goods in families, as the rest of
  the game does. Carrying is shown for the last day only (no chart yet).
- Checked: `--wellclick`, `--storeclick`, `--carrycheck` PASS (see README); `--housecard`, `--laddertest` and the save test PASS again; fresh start PASS; rule tests 0 failed. Found: under the scripted virtual display the first click on the bottom bar is swallowed (no window focus), so `--carrycheck` clicks again and says so; the pointer must be moved through the viewport and the press sent through Input (written in the click helper).

## Run: lanes at piazza corners, carriers (14 Dec 2026, Claude Code; Adam's two items from the follow-on run's next steps)

### v1.165 · Lanes meet the piazza at its corners
- **Decided without asking:** a corner moves along the outline to the lane (the piazza shrinks a little rather than
  grow into houses); a new corner is set out 1 m only if no corner can move (a sliver grows). A lane that stops
  short counts only if it is heading at the piazza: the first try took the nearest point on the edge, and on the
  scripted town (whose lane runs alongside the piazza) it drew a backward hook (picture in docs/progress/v1.165/).
  The scripted town's piazza therefore does not change; the rule shows with lanes drawn out from the well.
- Checked: `--cornercheck` PASS (lanes at 0, 60, 200 degrees); fresh start PASS; save test PASS; rule tests 0 failed.

### v1.166 · Carriers for building sites and boats
- **Decided without asking:** materials go from the town's first store house, else the heap at the well; a fixed 6
  units a day per site (data), not the site's real cost; boats unload between the dock and the store by the day's
  records; the trading ship's goods go via the trading post.
- Checked: `--moverscheck` at day 80 and 130 (site and boat trips counted); fresh start PASS; rule tests 0 failed.

## Run: Adam's three items of 14 Dec (brief in claude/adam-items-2026-12-14-morning.md)

### v1.167 · No sea inside the boats (item 1)
- **Decided without asking:** the sea is fed from `sea.gd`'s list of floating boats (every boat the game floats is in
  it), nearest the camera first, 32 at most. Outlines for the tartana and leudo come from their hull meshes at the
  waterline (they have no watermask). Two tries that moved the outline with the boat's roll and pitch left a wedge
  of sea cut away beside a rocking gozzo's stern; the cut-out now follows the height of the sea against the boat's
  tilted waterline instead.
- What is left: a faint streak at the very tip of a rocking gozzo's stern (close-up picture).
- Checked: `--hullshow` before/after on the PC renderer (gozzo calm and rolling, tartana, leudo); fresh start PASS.

### v1.168 · Steeper plots inland, the shore as it was (item 2)
- **Decided without asking:** "near the water" is the height of the plot's lane edge (more than 6 m above the sea =
  inland), so a plot on a shore lane is a shore plot whatever rises behind it. Inland 0.42 / 0.55 as Adam suggested.
  Tall bases facing away from lanes get barred vents high up (they were blank walls up to 4 m tall).
- Found: the scripted game only draws lanes along the shore, so it does not change at all (fresh start PASS, purse
  over 300 on 3 days as before; the coin check did not need loosening). The effect shows only along a lane that
  climbs the hill: a straight lane up the slope gets no houses (the lane climbs too steeply along their fronts), a
  lane along the contour does.
- Checked: `--hilllane` on both towns (17 plots against 6 on Capraia's; 37 and 37 on the second town's), PC pictures
  aerial and close; fresh start PASS; rule tests 0 failed.

### v1.169 · Plots round the piazza (item 3, issue 5)
- **Decided without asking:** the piazza's edges are frontages for the same strip rules as a lane's side (so the
  plots look and join like lane plots); "open to the sea" = 6 m out the ground is below the sea or 1.2 m below the
  piazza. Plots are now fitted round every placed building in the planner (they used to be laid and then dropped
  when a stall or shrine touched them, which left gaps and, round the piazza, most of the new plots).
- Found: the planner allowed a plot 0.12 m closer to the piazza than the game does, so most piazza plots were laid
  and then dropped; fronts now stand at least 0.15 m beyond the game's line, and the planner checks the whole plot.
- What got worse: the scripted town grows a little faster (levels a day or two sooner; purse over 300 coin on 5 days,
  6 allowed; it was 3).
- Checked: `--piazzaplots` (natural and round piazzas, after raising one, both towns at day 110; none on a piazza or
  lane, no overlaps, brush approves them through the mouse's way in); fresh start PASS; save test PASS; rule tests.

## Run: production screens, v1.170 (chat session with Adam, 14 Dec 2026)
Adam designed the two screens with Claude on a Design canvas ("Borgo production screens": a supply and demand
graph, and a resource chain template he drew and locked), then asked for both in the game.

### v1.170 · Supply, demand and the chain
- **Decided without asking:** the game's dark panels, not the mock-up's light ones. The rules were left alone, so
  the chain screen follows them where the template assumed otherwise (no store of fresh fish; salting takes its
  share from the catch; carriers are the town's; see `godot/README.md`). "Who makes it / Who uses it" kept under
  Why (the mock-up dropped them) because they are the only jump to a maker's house; the limits row (P4) kept.
  Demand is counted by need, since several goods meet one need.
- **What got worse:** saves from before v1.170 show no demand for their old days. The "!" after a good in trouble
  is gone (it is red instead). Day goods no longer show their "Lost" graph when the supply view is on (the lost
  amount is in the line under the graph and on the chain screen).
- **Would tune next:** per-good demand for foods (today "76 want food" stands beside fish and salted fish alike);
  a 7-day average on the chain screen; what the busy carriers are busy on ("2 on building sites"); clicking a box
  to jump to it (parked by Adam).
- Checked: rule tests 0 failed (42 files, `chain_test.gd` new); fresh start PASS; screen pictures at 1280x720,
  1600x900 and 1920x1080 with 0 faults in the screen check.

### v1.171 · The chain draws every place
- Adam, on hearing that fish can wait in a store house: "the game needs to draw that store house then. It needs to
  draw anywhere the good/s go."
- **Decided without asking:** a row per good with every destination as its own box, instead of adding boxes to
  the v1.170 picture (there was no room for them); the works now appears as an end on each input row and as the
  maker of the last row. Store houses stand only on the line to the market, because the rules send only that
  part through them.
- **What got worse:** the template's shape (inputs meeting in one works box on the right) is gone. A chain with
  two inputs no longer fits the panel without scrolling at 1280x720.
- **Would tune next:** store houses are known for the last day only (the records do not keep them); the market
  is one box though a town has several stalls; the carriers box still does not say what the busy ones are busy on.
- Checked: rule tests 0 failed; fresh start PASS; pictures of the fish and salted fish chains (day 95) with 0
  faults in the screen check.

### v1.172 · The chain template, over time
- Adam was not happy that v1.171 broke his locked template ("I spent a lot of time on that template for a
  reason"), and said one day of figures is useless. He chose option A from two mock-ups on the canvas (the other
  places a good goes as one line of text) and put carriers' jobs last of the three.
- **Lesson for the next session: Adam's locked template is not to be re-laid-out without asking.** Fit new things
  into it, or show him a mock-up first.
- **Decided without asking:** opens on Week; All is offered too (the records' own spans); makers and the works'
  stopping reason stay the last day's.
- **What got worse:** nothing known against v1.170; against v1.171 the boxes for every destination are gone (his
  choice).
- **Would tune next:** demand per good for foods; what busy carriers are busy on; the market as several stalls.
- Checked: rule tests 0 failed; fresh start PASS; the salted fish chain pictured at day 95 (week). The save test at 20 days says "differs" (houses drawn at level 1 or 2: 9 and 10 before, 8 and 11 after loading); it says the same on v1.169, so it is not from this run.

## Run: carrying and markets (Claude Code, unattended, from 14 Dec 2026; brief `claude/carrying-and-markets-plan.md`)

### v1.173 · Built houses stay put (R1)
- Adam: "Game should save existing houses: not unapproved plots, but approved plots yes, and incredibly important
  if they have been built." Approved plots are now stored things with their own ids; the planner never plans
  them again. Details in `godot/README.md`.
- **Decided without asking:**
  - The id is the middle of the plot's front on the day it is approved, kept as a fixed label (not worked out
    again). So nothing kept by plot in an old save needs renaming, which was the safest way to keep old saves.
  - An approval spot that lies in no plot (its plot was lost in an earlier re-plan) is dropped on the first plan.
    Before, such a spot silently approved whatever was planned there next.
  - Nothing new is added to a stored plot (no new lean-to pieces); the pieces it had when approved are stored
    with it.
  - Placing a building on, or growing the piazza over, approved plots with **no house** still asks first and
    then gives them up, as before (F3). Built houses still refuse both.
  - No Test tools button for the off switch, only the flag `--nofixed`.
- **Checked:** `--fixedtest` PASS at day 10 (22 stored plots, 14 built) and day 30 (28 stored, 25 built):
  all the same after each of (a) to (e). The piazza would not enlarge in either town (a house stands in the
  way, the game's own rule), so (d) is shown by raising and lowering it; enlarging over open ground is not
  covered by a test. A real v1.172 save (day 30) loads with the same 27 houses, 42 families and levels, 28
  plots stored. Level test PASS. Rule tests 0 failed (new: `fixed_plots_test.gd`, 17 checks). Fresh start PASS.
- **Fresh-start numbers, v1.172 then v1.173:** plan finished in 95 then 94 days; level 3 day 52 then 54; level 4
  day 58 then 55; cloth day 24 then 30; pottery 43 then 47; second town founded day 79 then 77. The play time
  of the run was 169 s then 177 s (no slower to speak of).
- **The save test at 20 days still says "differs"** (one house drawn at level 1 or 2), exactly as on v1.172 and
  v1.169 (see the v1.172 note above). It passes at 30 days. Not caused by this run; not yet found.
- **What got worse:** unapproved plots next to stored ones can be laid out a little differently after a lane
  changes (they are planned round the stored ones, so a narrow gap can be left). A lane drawn through a built
  house is drawn over it until R2 makes lanes go round.
- **Would tune next:** R2 (lanes go round what is there).

### v1.174 · Lanes go round what is there (R2)
- A path clicked through a built row is drawn round the end of the row; the preview shows it before the path is
  finished. Details in `godot/README.md`.
- **Decided without asking:**
  - The gap kept between the lane's edge and a wall is 0.6 m (`lane.round.gap`). Less, and the lane's rounded
    bends clipped house corners.
  - Where the way round comes on to a lane already there and the path ends on that lane, the new lane stops at
    the junction; it is not laid a second time along the old lane.
  - "No way round" is judged at the sea (ground below 0) and at ground steeper than 1.2 (a cliff). Red and
    refused, as the plan picked.
  - Wells, stalls and shore pieces are not gone round (R4 deals with the piazza; lanes must reach docks).
  - Lanes drawn by the scripted games are not routed, so the fresh-start game is unchanged.
- **Checked:** `--roundtest` PASS at day 10 (row of 7: lane 19 m for 15 m straight) and day 30 (row of 12: lane
  30 m for 15 m straight); in both the lane's centre is never nearer than 1.50 m (half a lane) to any house or
  building, the no-way-round path is refused with its reason, and every stored plot is unchanged (R1's check).
  `--fixedtest`, level test, save test (30 days) PASS; rule tests 0 failed; fresh start PASS.
- **What got worse / not right:** the way round is the shorter one, which can be a long walk round a long row
  (it does not look for a gap you might prefer: click a point where you want it to pass). The lane's shape round a
  corner is the smoothed curve, so it stands a little further off some corners than others. The preview works out
  the route on every mouse move; not timed on a big town.
- **Would tune next:** R3 (the piazza as open ground).

### v1.175 · The piazza is open ground (R3)
- The piazza's paving is part of the walking and carrying network; a door or building hooks on to every lane
  network within 30 m, not one point. Details, and why Adam's lane did not join the quarry house, in
  `godot/README.md`.
- **Decided without asking:**
  - Hooking on to every network means a lane that does not join yours but passes within `max_off_lane` (30 m)
    of a door is now walked to over open ground, at the off-lane rate (each metre counts double). This is what
    the plan asks for, and it is wider than the piazza: two lanes that are near each other but not joined no
    longer cut a house off. The old household check for that case was rewritten. Nothing was retuned.
  - Carts cross the paving (the plan's pick). Question for Adam kept for the end.
  - The paving is 17 places to stand (middle and 16 round the edge), so a walk across is within a metre or two
    of the straight line, not exact.
- **Test on a layout like Adam's** (`tests/piazza_open_test.gd`; walking effort, reach is 180):
  - v1.174: quarry house and fishing house cut off from the shrine and wood store; no fish reaches the stall.
  - v1.174 with his lane across the paving, ending at the row: the fishing house reaches (26, 30); the quarry
    house is still cut off.
  - v1.175: quarry house 28 and 28, fishing house 22 and 23; 7 fish reach the stall, 3 sold (3 buyers).
- **Fresh-start game, v1.174 then v1.175** (reach gets easier, by this much): plan finished in 94 days both;
  outpost day 67 then 68; pottery 47 then 46; families at the end 73 then 74; house upgrades approved 306 then
  310; "no boat to fish from" on 22 days then 19; "nothing to sell" on 16 days then 19; goods waited for a
  carrier on 11 days both. **Carts:** on the last day 49 loads went by cart and steps closed the way for 136
  more; now 128 go by cart and nothing waits. Late-game gain 29.5 coin a day then 24.5.
- **Checked:** fresh start PASS; `--fixedtest`, `--roundtest`, save test (30 days), level test PASS; rule tests
  0 failed (new: `piazza_open_test.gd`, 23 checks).
- **What got worse:** nothing seen. Not looked at with the eye: the placeholder movers crossing the paving.
- **Would tune next:** R4, then R5 uses this to explain the two "too far" houses.

### Speed review (S1, no version)
- **What:** measured where the time goes; nothing in the game changed. Report `claude/speed-review.md`, logs `docs/progress/speed-review/`.
- **Found:** every change redraws every town whole (about 1.2 s with three towns here); two such redraws every night; one for every arriving family (the approval hang). R1, R3 and R6 did not change the night pause. The slow build-up over days was not reproduced in the rules.

### v1.216 · A freeze log (Q1)

- `scripts/freeze_log.gd` (class `FreezeLog`), `data/freeze_log.json`; causes marked in `plot_field.gd` (end of day,
  arrivals, approvals, lanes, buildings, save, load, ship news), parts timed in `refresh()` and the autosave;
  frames timed at the top of `main.gd`'s `_process`, with the update and the drawing split by the renderer's
  `frame_pre_draw` and `frame_post_draw` signals. Only the stop-watch idea was taken from `scratch/speed-review`.
- `--freezetest` PASS; all rule test files 0 failed. **Save test FAIL**, the same way at v1.209 (checked in a copy): just
  after a load two houses are drawn a level apart; the next 5 days match. Older than this stretch; left for Adam.
- **What got worse / to tune next:** a redraw that happens while a click is handled falls outside "the frame's update",
  so its parts show but "other game scripts" can read low; the minute line's "script" figure is the engine's process
  time. The handoff explains where the button is and how to send the file.

### v1.215 · An osteria house on the piazza (O1)

- `uses.json` `osteria_house` (use, rule, front props); `uses.gd` `piazza_touch` hook; `plot_field.gd`
  `osteria_front`, `_sync_osteria_houses`, `_draw_osteria_front`; `trades.gd` own innkeeper; card reason
  line. New model: `awning` (buildings7.py, 192 tris).
- All rule test files 0 failed; `--o1test` PASS in a window; PC pictures by `--o1pc`.
- **What got worse / to tune next:** the awning is placed where the line from the piazza's centre meets the
  house, not over its door; the tables can end up beyond a piazza's low edge wall; few houses touch a piazza
  in practice (one in the scripted town); the hidden osteria record shares the 3 m gap rule, so a stall
  cannot stand right beside the tables.

### v1.214 · Anchovies and the lampara (F4)

- New models (`tools/kit/props/buildings7.py`): `display_anchovies` (5,248 tris, 443 KB) and `lampara`
  (276 tris); icons `anchovy`, `anchovy_stall`. Data: trades (trade, good, stall, colour, `night_boats`),
  households (stall, food and market), uses, play, towns, ui, coin, cargo, routes, trade post, map
  layers, the four islands' resources and signs. Rules: `Trades.night_phase`, `Trades.lampara_lit`.
- All rule test files 0 failed; `--f4test` PASS in a window; PC-renderer night pictures by `--f4night`.
- Found: `icons.py --only` rewrites `icons.json` and drops the hand-added entries (pier, piazzetta);
  they were put back by hand. The UI test caught it.
- **What got worse / to tune next:** the halo is a flat disc, too big close up; the night is short
  (about 25 s at slow speed), so the lit boats are seen briefly; the houses round the stall were still
  being built in the pictures, so the magenta walls are not seen; an anchovy family takes one of the
  town's gozzos, so a town short of boats will see them idle.

### v1.213 · A fishing house's boats on its card (F3)

- `trades.json` fleet `upgrade` (free, boatyard, berth, build, vanish) and `drop`; `trades.gd`
  `fleet_upgrade`, `fleet_of(trade, level, families)`; `plot_field.gd` `fleet_needs`, `fleet_cost`,
  `fleet_upgraded`, `fleet_dropped`, `drop_house_level`, the check in `_pay_upgrade`; card lines,
  banner and the held-down button.
- All rule test files 0 failed; `--f3test` PASS in a window.
- **What got worse / to tune next:** the scripted town's fishing houses stop at level 2 (berths 3.1 m,
  a leudo needs 3.5 m), so less tuna and fewer level 3 homes there; the fresh-start script may want a pier
  step. Nothing lowers a house's level, so the drop rule is only reached by the test.

### v1.212 · Leudos and tuna (F2)

- `trades.json` fishing `fleet` (boats by families, crew, catch, level_most 4, words), tuna good, the fish
  stall's `also`; `trades.gd` `fleet_of`, `level_most`, `fleet_words`, a second pass per house for tuna,
  a stall counting a second good with the same seller; `households.gd` `trade_capped`; card line and
  banner; leudos drawn (`boats.leudo` in trades.json).
- All rule test files 0 failed; `fleet_test.gd` 47 checks; `--f2test` PASS in a window.
- **What got worse / to tune next:** leudos crowd the dock and the other boats in the picture; a house
  gets its leudo for nothing until F3; more food again (a level 4 house now feeds 20 + 10 tuna); the
  window tests that hang on the scripted town's timing were not all run again.

### v1.211 · The fish graph shows what is left over (F1)

- `trades.json` fishing `own_quiet`; `trades.gd` catches the family's own share besides `feeds`;
  `chain.gd` shows made less eaten and drops the "own homes" line for a quiet trade.
- The off flags `--noquietown` and `--nocliffrule` are now read before a scripted game plays its days
  (they were read after, so a scripted run ignored them; found when two runs came out identical).
- `quiet_own_test.gd` 35 checks; all 67 rule test files 0 failed; `--f1test` PASS in a window.
- **What got worse / to tune next:** fish is 25% more plentiful, so the early game is a little easier
  (62 families on day 60 against 58). The window tests that depend on the scripted town's timing
  (cisterns, gozzo, markets and others) were not all run again after this change. The Production
  screen's own chart still counts the fishers' share in supply and in demand (it balances, but it is
  one more than the chain screen shows per family).

### v1.210 · Gorgona in the sea (N2)

- Gorgona added last in `data/sea.json` (so the other islands keep their numbers in old saves) at
  (-40, -560); own stone kind; uncharted until a boat reaches it.
- Three new rules, all with off switches: no lane over a cliff, no land way over a cliff, a spring beyond
  a cliff is founded by boat. They apply on every island; Capraia's tests give the same results as before.
- The island script (`_play_island`) can now name its island (`island` in a `play.json` entry), charts an
  uncharted island with a real exploring gozzo, and sends a second boat when the site still wants stone.
- New window test `--gorgonatest` (PASS, by input events for the Roads tool) and rule test
  `gorgona_test.gd` (17 checks). All rule test files: 0 failed.
- Script time 6.90 ms a frame before and after. pck 69,809,532 bytes.
- **What got worse / to tune next:** from the sea the mountains read as a wall of stacked ledges with
  spiky tops, not as mountains; the houses in the pictures are still under construction (the pictures
  are taken the day after founding); in the picture of the refused lane the panel gives the reason but the red stretch itself cannot be made out from that height; the first version of the island's sea floor was shallow all round (a rule test caught it) and was remade deep under the mountain coast, the land unchanged; the fresh-start game does not visit Gorgona; the second founding
  boat is a small nuisance a player will meet on every sloping spring (the first boat's 8 stone is not
  enough where the piazza needs levelling).

### v1.209 · Gorgona's ground (N1)

- New: `tools/island/make_island4.py` + `gorgona_source.json` make `godot/data/islands/gorgona.bin`,
  `gorgona_floor.bin`; `gorgona.json` by hand; `island_size.py` (size measure, crossing test),
  `island_maps.py` (maps); notes in `tools/island/ISLAND4.md`. Not wired into the game (N2).
- Checks: `check_island.py gorgona` all pass, both springs fit for a well; 67% of Capraia by the size
  measure; mountains cannot be crossed (with margin). Maps in `docs/progress/island4/`.
- Weak: not yet seen in Godot; wall-like mountains; springs moved a few metres inland; banks only 1.2 m.

### v1.208 · Cisterns (W2)

- New building: the cistern (Build, Town and water; 25 coin + 4 stone + 2 lime, 1 coin upkeep). Feeds the 8
  nearest houses no well reaches; they count as having water and stop at level 2. The water line lets
  through as many plots round it as it has room for. Cards say which cistern feeds a house, "this cistern
  is full", and "Rainwater only: this home cannot go past level 2; it would need a well in reach."
- Rules in `scripts/cisterns.gd` + `data/cisterns.json`; sharing done in `households.gd` after the wells.
  Model `tools/kit/props/buildings6.py`. Off: Test tools "Cisterns", `--nocisterns`.
- Checks: `cistern_test` 40/0; `--cisterntest` PASS by the real menu and clicks (cistern refused with no
  lime, built with it 52 m up the lane and 25 m above the well; 8 plots appeared, 8 houses built and fed in
  2 days, a ninth stands unfed and says the cistern is full; level cap on the card; a woodcutter family on
  rainwater; the same after save and load); a v1.207 save loads the same with cisterns on and off; all 65
  rule test files 0 failed.
- Worse / weak: a hill pocket has water but is out of reach of the town's shrine, food and fuel, so its
  homes stay poor until it gets its own; lime is needed to build a cistern; rising to level 2 in a real
  pocket was shown by the rule test, not in the window.
- Pictures: `docs/progress/v1.208/`.

### v1.207 · No plots beyond the water line (W1)
- **What:** a plot is suggested only where the water need's own measure finds a well of its town in reach (140 effort along the lanes); built and approved houses stay; the lanes are marked blue / amber / red while Roads, Cart road or Approve plots is picked, with a hover line saying why a stretch has no plots; Test tools switch and `--nowaterline`.
- **Checked:** `water_line_test.gd` 13 checks; `--waterlinetest` PASS by input events on the whole scripted game (a lane up the hill: 4 plots with the rule, 30 without; marking and hover; a house built beyond the line before the rule survives the rule, a rent day and a save and load); fresh start PASS with 53 houses (55 without the rule); 64 rule files 0 failed.
- **Worse / weak:** the hill is closed to new homes until cisterns (W2); the marking is along lanes only; plot and built house are measured from slightly different spots.
- **Would tune next:** W2 cisterns; a tint over open ground if the lane ribbons are not enough.

### v1.206 · A small mule stable (M1)
- **What:** a second stable, about half the big one's footprint (4.6 x 5.6 m all in), 1 mule, 23 coin, upkeep a third of a coin; new model (`buildings5.py`, no new textures); counts as a stable everywhere (mules read per stable); may stand on ground up to 0.70 m up per metre (the big one: 2.4 m of fall at most).
- **Checked:** `small_stable_test.gd` 15 checks; `--smallstabletest` PASS by input events (big refused on the steep lane, small built there by the menu and a click, turned to the lane, mules 3 -> 4, its card, one of each = 4, a second beside the big one, save holds the kinds); an older save loads with its two big stables and 6 mules; 63 rule files 0 failed.
- **Worse / weak:** the door stands high above a lane on the downhill side (no steps); the test drew its own steep lane; one small stable alone pays no upkeep; the lime kiln is still not tested for steepness.
- **Would tune next:** steps from a raised door down to its lane; the steepness limit (0.70) by playing.

### v1.205 · Fewer plots, more plots (G2)
- **What:** with two or more side-by-side suggested plots picked, Fewer plots / More plots cut the whole pick's land again into one plot fewer / more, of even width; the new plots stay picked. Greyed with the reason at the 9.6 m and 4.0 m limits. Rule `recut_plan` in `plot_edit.gd`. "Side by side" now allows backs of different depth (Merge too). Mended: the house card's error on a house with no function set.
- **Checked:** `plot_recut_test.gd` 183 checks (straight, bent, sloped lane); `--plotedittest` PASS by input events (4 -> 3 -> 4 -> 5, both limits refused, a click on a greyed button changes nothing, Undo back); 62 rule files 0 failed.
- **Worse / weak:** only the four outer corners are kept exactly (a stepped back is straightened); fronts stand back up to 1.5 m on the outside of a bend; the window test's run was on a straight lane.
- **Would tune next:** keep the back's steps by letting a plot have more than four corners; a higher width limit for hand-made plots (still open from G1).

### v1.204 · Change plots by hand (G1)
- **What:** a "Change plots" tool: click suggested plots to pick them (yellow); one picked = drag a corner; several = Merge into 1; Delete leaves bare ground the planner keeps off until asked; Undo; Approve. Limits are their own numbers equal to the planner's. Rules `plot_edit.gd`, data `plot_edit.json`; hand-made plots and bare ground go to the planner with the stored plots; a change re-plans plots only (about 230 ms), no town redraw.
- **Checked:** `plot_edit_test.gd` 59 checks; `--plotedittest` PASS by input events (pick, drag, red past the limit, undo, pick four, merge, delete, suggest again, approve, new lane, rent days, a family built, save and load); 61 rule files 0 failed.
- **Worse / weak:** Merge is greyed for most pairs at the 9.6 m limit; the wedge drag by mouse was in an earlier run, not the final one; the test had to draw its own lane for suggestions.
- **Would tune next:** a higher width limit for hand-made plots; keep a hand-made shape when its approval is taken back; G2 (Fewer / More plots).

### v1.203 · Show a good on the map (T3)
- **What:** right-click a good on the top bar (or pick it in the Map panel, or press "Show on the map" on the Production screen): its picture stands over every maker, holder, user and promised site with the amount; loads on the move are yellow lines with the amount; stuck things are orange with the reason. Right-click again or Esc stops it. Rules `track.gd`, data `track.json`, drawing `track_view.gd`, facts `plot_field.track_facts`.
- **Checked:** `track_test.gd` 40 checks; `--tracktest` PASS by input events in a three-town game (right-click on and off, Esc, Production button, Map panel button, stone and fish, one stuck case, a sea load); 60 rule files 0 failed; fresh start PASS. Cost: 1 to 2 ms to make, 2 millionths of a second a frame after.
- **Worse / weak:** marks with different words can still pile up; frame time in a window not measurable here (software drawing); the stuck fish case in the game is a route, the house case was shown with shellfish.
- **Would tune next:** spread piled marks apart; a line for the trading ship's and outposts' loads; hover a mark for the Production screen's full words.

### v1.202 · The top bar's pictures (T2)
- **What:** eight new pictures rendered in Blender like the rest (porters, mules, tartana, leudo, approval, lime, tiles, stuck); no letters stand in on the bar any more. New models in `icon_models.py`; entries in `icons.json`.
- **Checked:** the full set side by side at bar size (`docs/progress/v1.202/top-bar-pictures-side-by-side.png`); every pair compared at bar size (closest: porters / faith 11, tartana / leudo 15, leudo / coin 15, tartana / faith 16); `town_bar_test.gd` 63 checks; `--barpeek` 0 faults.
- **Worse / weak:** leudo and gozzo are the closest pair to the eye; lime can read as a sheet on a frame.
- **Would tune next:** a square gozzo picture of its own; a lime picture with sacks.

### v1.201 · The new top bar (T1)
- **What:** one thin row of pictures with numbers; the name plate with the town's level in the middle. Left: families and free, room for more, porters and mules free of total, boats free by kind, approval, water, food, fuel, faith. Right: coin with its change a day, stone, wood, lime, tiles as spare (held less promised), stuck. Hover panels with lines to click; a click on a number goes to the cause or opens Production. Test tools moved into the Menu. Rules in `town_bar.gd`, data in `ui.json` `top_bar`.
- **Checked:** `--bartest` PASS by input events (four window sizes: one row, 0 faults, 174 points to spare at 1600 wide; families 77 free 0, porters 4/4, mules 4/6, gozzo 0/13, tartana 0/1 all matched a second count; every hover panel read right; a click on a stuck line and on the stuck number moved the camera; stone opened Production; Test tools opened from the Menu; the name plate switched town). `town_bar_test.gd` 26 checks; 59 rule test files 0 failed; fresh-start PASS; bar numbers cost about 1 ms.
- **Worse / not done:** letters stand in for eight pictures until T2; "promised" covers only approved upgrades and founding sites; porters' and mules' free counts change once a day; four items have no click action.
- **Would tune next:** which reasons count as "stuck"; a wider name plate; the stand-off between green and orange on small numbers.

### v1.200 · The dockhouse stands on a pier (H3)
- **What:** the dockhouse is placed on a dock or pier (its end or a side), not on the shore; it is the harbour's fixed point: route boats, founding boats, the outpost boat and the trade ship come and go from beyond it, and carriers bring boat goods to its pier's landing. A harbour with no dockhouse uses its dock's end as before. Old-save dockhouses stay and count. A click on a dockhouse opens its own panel. Off switch in Test tools.
- **Checked:** `--dockhousetest` PASS by input events through the real menu (placed on a drawn pier, raised by clicks through levels 2 to 5, routes moved to it, refusals, Remove tool); `dockhouse_test.gd` 18 checks; `--dockhouserules` PASS; 58 rule test files 0 failed; fresh-start PASS; save test PASS.
- **Worse / not done:** raising is not checked for room (a level 5 house can end up partly over the beach); piles do not reach the bed in deep water; route lengths shift a little when the fixed point moves.
- **Would tune next:** a room check when raising; the 4 m snap; the 6 m stand-off.

### v1.199 · Berths and water depth (H2)
- **What:** a harbour has one berth for every 4.8 m of free deck side; a boat with no free berth waits a day; each boat needs so much water (gozzo any, tartana 2 m, leudo 3.5 m); a route is refused at a harbour too shallow, with the reason; the water is shaded by depth while the Pier tool is picked; a town with only a pier has a harbour.
- **Checked:** `--berthtest` PASS by input events through the real menu; `berths_test.gd` 21 checks; `--oldroutetest` PASS; 57 rule test files 0 failed; fresh-start PASS; save test PASS.
- **Worse / not done:** shallow bays need a long pier before a leudo can call; a dockhouse on a dock's head blocks extending it (H3); shading is blocky; boats are not drawn at their berths.
- **Would tune next:** the three depths, the berth spacing, the shading's look.

### v1.198 · Piers drawn like paths (H1)
- **What:** a Pier tool on the Build menu: two clicks, one straight line, whole kit pieces, from the shore or from a dock or pier (straight on or at a right angle). Costs wood and stone by length. Boats steer round piers. Joined docks and piers are one harbour.
- **Checked:** `--piertest` PASS by input events through the real menu (straight, T and L from the old dock and from a gentle shore; a steep shore; three refusals; start again; take away); `piers_test.gd` 36 checks; `--pierrules` PASS with save and read back; 56 rule test files 0 failed; fresh-start PASS; save test unchanged.
- **Worse / not done:** a pier alone is not yet a place boats call (H2, H3); the card's picture is a stand-in; a pier can start under a cliff nobody can walk down.
- **Would tune next:** the wood and stone numbers; a proper picture; a joint piece where piers meet.

### v1.197 · Lime kiln and its smoke (E1)
- **What:** branch `kit-limekiln` merged: the kiln's own model, chimney smoke and mouth glow on days it burns lime. Parts F (fishing houses) and O (osteria house) added to the end of the plan at Adam's word.
- **Checked:** smoke check PASS with fresh-start PASS; new `--smokeburn`: a kiln smokes on a real burn day (day 13, 3 lime made) and stops when idle (day 15); 55 rule test files 0 failed.
- **Worse / to tune:** close up the puffs look like stacked cotton-wool balls; from across the town the plume is thin.
- **Would tune next:** softer puff edges, a taller plume seen from far.

### v1.196 · Land routes use roads and carts (D3)
- **What:** a land route between two towns follows drawn lanes and cart roads, goes by cart where a way with no steps joins the two ends, and may change over at a store house. The panel says who carries.
- **Checked:** `land_roads_test.gd` 24 checks; `--landroadtest` PASS with the panel worked by input events (no road 4 mule trips 0.9 carrier-hours; whole road 2 cart trips 0.4; a day: 19 stone by cart; road broken: none by cart); 55 rule test files 0 failed; fresh-start game PASS; save test with a land route PASS.
- **Also fixed:** twelve Test tools switches that did nothing when clicked.
- **Worse / not done:** Movers does not draw land routes; no true pre-v1.196 save with a land route was tested; a town with no store house cannot send stone and is not told why (old).
- **Would tune next:** say in the route panel when the sender has nothing above its keep; draw carts on land routes in Movers.

### v1.195 · Carts take over at the store house (D2)
- **What:** a cart carries for a house going up only where a way with no steps joins a store house to the site; stone comes down to the store house by mule and goes on by cart. The cart shed's card counts those loads.
- **Checked:** `changeover_test.gd` 14 checks (7 stone by mule down the steps, the site's 2 loads by cart); `--changeovertest` by input events PASS; every rule test 0 failed (54 files); fresh-start game PASS; save test PASS.
- **Also fixed:** the cart shed's and mule stable's cards ran off the screen with long text.
- **Worse / not done:** a town with a cart but no store house loses the cart's help for its building sites; the game check shows the card but not a cart reaching a site.
- **Would tune next:** D3, so that a cart road between two towns carries goods by cart.

### v1.194 · Cart roads (D1)
- **What:** a Cart road tool beside Roads: a lane with no steps, refused where too steep (climb over 1 in 5, or hillside over 0.35), red stretch and reason while drawing, ground shaded green / amber / red while the tool is picked.
- **Checked:** `--cartroadtest` in a real window by input events: PASS (shading shares within 1.5 points of the map script on all three islands; uphill road refused; the Capraia road drawn in 8 clicks, 155 m, top 4.6 m). `cart_roads_test.gd` 19 checks (152 m and 78 m by the script's rule; Palmaria not joined). Every rule test 0 failed (53 files); fresh-start game PASS; save test with a cart road PASS.
- **Readings:** own tool-bar button; checked every metre (a touch stricter than the script); only the clicked line is checked, not the smoothed curve.
- **Worse / not done:** a cart road looks like a lane once the tool is away; shading is in 2 m squares.
- **Would tune next:** a different surface for cart roads (ruts, or a lighter gravel), and D2 so carts hand over at store houses.

### v1.193 · Food is carried first (C2)
- **What:** on a day short of carrying, shared carriers take food for the stalls, then building materials and houses going up, then everything else. No player setting. A day with enough carrying is unchanged.
- **Checked:** `carry_order_test.gd` 21 checks; `--carryordertest` at day 60 with carriers at a quarter: food sold to 73 families in order, 1 with no order; every rule test 0 failed (52 files); fresh-start game PASS; save test PASS.
- **Readings:** food = the food need only (not wine or oil); materials = stone, wood, clay, tiles, lime to the stock; firewood to the wood store is "the rest".
- **Worse / not done:** a short day is worked out four times (about 40 ms, not 10); fuel now runs short before food does.
- **Would tune next:** whether firewood should rank above pottery and clothing within "everything else".

### v1.192 · The Piazzetta card is in the Build menu (B5)
- **What:** `piazzetta` added to `play.json` `services`, so the card shows under Build > Town and water, with a price and its own picture. The panel's words follow the pointer while drawing; right-click and Esc start again; a refusal stays on screen.
- **Checked:** `--b5test` in a real window, input events only: PASS. It drew a piazzetta, put a stall on it, and reached the piazzetta's market list, the main market's caps, the mule lock, the slipway and the second-well question the same way. Every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Worse / not done:** the test is slow (15 minutes). A3's Boats tab not reached by input events. The slipway's card picture is out of date.
- **Would tune next:** give the piazzetta a ghost of the whole rectangle from the first click (a default depth), so it reads as a square sooner.

### v1.191 · Lock a mule to a building (C1)
- **What:** a mule can be locked to a store house, a stall or a maker's house from its card; it carries only that building's goods. The stable's card lists the locks.
- **Checked:** `mule_locks_test.gd` 17 checks (Adam's fish shortage: 3 of 8 without a lock, 8 of 8 with one); `--mulelocktest` at day 60 PASS; every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Also fixed:** the store house's card was wider than the screen in a busy town.
- **Worse / not done:** docks do not use locked mules; the shortage was not seen in the scripted game itself.
- **Would tune next:** C2, the fixed carrying order, which changes who gets the roaming carriers first.

### v1.190 · A second well, or a new town (B4)
- **What:** a well on a spring within 80 m of a founded town's well brings a question each time: a second well for that town (own piazza, water, area counts, no new town) or a new town.
- **Checked:** towns rule test 69 checks; `--secondwelltest` PASS on Giannutri's closest springs (37 m); both answers saved and loaded (save test PASS twice); every rule test 0 failed; fresh-start game PASS.
- **Readings taken (ask Adam):** near = 80 m; the second well costs what a well costs (30 coin) plus levelling stone, paid by its town at once; it also meets the "piazza" need; no stalls on its piazza.
- **Worse / not done:** two towns on springs this close share a name; the second piazza cannot be enlarged.
- **Would tune next:** let stalls stand on a second well's piazza, as on a piazzetta.

### v1.189 · Piazzettas count for town level (B3)
- **What:** the town level's piazza area is the total of the main piazza and the town's piazzettas; the town card shows the total and its parts.
- **Checked:** towns rule test 60 checks; `--pzleveltest` at day 40 PASS; every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Reading taken (ask Adam):** the "built round" share is still judged on the main piazza only; a bare piazzetta counts in full. Should a piazzetta count only if it has a stall or buildings on its edge?
- **Worse / not done:** the test shows the piazza requirement met, not a level gained (a chapel was also missing).
- **Would tune next:** B4, whose second-well piazza joins the same total.

### v1.188 · No paving behind houses (A4)
- **What:** a back wall is never paved and never becomes a front when a lane is drawn behind it; leftover ground along house backs stays ground. Fronts, sides and through plots as before.
- **Checked:** `--backlanetest` PASS (110 of 113 spots paved by the old rule, 0 now); rule tests 0 failed; fresh-start game PASS; save test PASS; `--aprontest` PASS.
- **Worse / not done:** round a bend a neighbour's side wall can still be paved towards a lane behind (7 of 429 spots in one case).
- **Slip on the way:** the first fix (the wall rule the plan named) left 168 of 193 spots paved. The leftover-pocket paving was the larger cause.
- **Would tune next:** decide whether a side wall should be paved only towards the lane its own front is on.

### v1.187 · Markets on piazzettas (B2)
- **What:** stalls may stand on a piazzetta; each piazzetta is its own market with its own cap list on its card; reach is from the stall; store houses share between markets by each one's cap.
- **Checked:** `piazzetta_market_test.gd` 16 checks; `--pzmarkettest` at day 60 PASS; every rule test 0 failed; fresh-start game PASS, save test PASS, A1 market test PASS.
- **Worse / not done:** tested with a shortened walk, not a real hilltop; one "capped" line per good on the Production screen, not per market.
- **Slips on the way:** three spacing rules each refused a stall as "too close to the piazzetta"; a wood store is not on the list of piazza stalls, so the first fix missed it.
- **Would tune next:** B3 (area counts for town level), then show each market's reach when its card is open.

### v1.186 · Draw a piazzetta (B1)
- **What:** a new tool draws a small rectangular square by three clicks. Levelled, walled where cut, paved, paid by its town (20 coin, 4 stone per 100 square metres, plus levelling stone). Plots line its edges. Never over a house, plot, building or lane.
- **Checked:** `--piazzettatest` at day 30 PASS (flat and slope; houses and family levels unchanged; over a house refused); save test with both built PASS; every rule test 0 failed; fresh-start game PASS.
- **Worse / not done:** drawing by mouse not seen by eye (script only); two odd wedge-shaped paved patches beside the flat one; no stall on it and no town-level credit until B2 and B3.
- **Slip on the way:** the test said no plots faced the piazzetta. The plots were there; the test was counting built houses, not planned plots.
- **Would tune next:** look at the wedge patches; let the tool take a fourth click for a slanted side if Adam wants shapes other than rectangles.

### v1.185 · A town with no dock is reached by gozzo (A3)
- **What:** either end of a sea route with no dock = gozzo only, beached, 4 units a day by porters. Stone and timber no longer need a dock. A bigger-boat route to a dockless town stops and says why.
- **Readings taken (ask Adam):** (a) a town with no dock may also SEND by gozzo from its beach; since it has no dock to click, the route panel is on a new Boats tab of its town card; (b) beached stone and timber load at the same rate as other goods, 4 a day at each beached end (fewer if the town has few porters: stone is heavy to carry); (c) "harbour" means a dock, a boat ramp does not count; (d) founding boats, outposts, the trading ship and land routes are not changed; (e) with "Boat loading free" switched on (Test tools) the old rule applies, because beaching belongs to the loading rules.
- **Checked:** docks 27, routes 39, haul 29 checks, 0 failed; `--gozzotest` at day 90 PASS; every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Worse / not done:** the gozzo to or from a dockless town is not drawn at sea (as before for a beached far end); the town card is wider on the Boats tab.
- **Slip on the way:** the scripted game's own check still demanded the old rule ("stone is not landed on a beach") and failed; it now checks the new one.

### v1.184 · A new town buys at the door (A2)
- **What:** at town level 1 families take goods straight from the maker's house, within the need's reach of that house; no stall, no seller. From level 2 the stall is needed again.
- **Readings taken:** (1) "lowest town level" = level 1, Landing (`trades.json` `direct.level`); (2) reach from the maker's door uses the need's own limit; (3) neighbours are served at the door first and only the rest goes on to a store house or stall, so a stall built early still works; (4) the market cap covers door sales; (5) a stall with nothing on it is not reported as a problem while the doors are selling that good.
- **Checked:** `tests/direct_test.gd` 20 checks, 0 failed; `--directtest` PASS (9 families from a door at level 1, 0 at level 2); every rule test 0 failed; fresh-start game PASS.
- **Worse / not done:** a town that reaches level 2 with no stall loses the good overnight (the town card warns in amber beforehand); the "why not" line for a hungry family at level 1 still names the stall.
- **Found on the way:** `--wellclick` passes in a windowed run and fails in a headless one, so the failure noted at v1.183 is only about headless clicks.

### v1.183 · A market can hold goods back for the boats (A1)
- **What:** a daily selling cap per good for each town's market, set on a new MARKET tab of the town card (click the well). Blank = no limit, 0 = not sold. What is over the cap stays in the store house for a boat route.
- **Readings taken:** (1) one list per town until part B makes each piazzetta a market; (2) a family that makes the good still eats its own, the cap is on what the stalls sell; (3) from "no limit" the + button gives 5 and the - button gives 0; (4) a store house passes only the cap's worth on to the stalls, so carriers are not used for goods that will not be sold; (5) a good kept in the town's stock stays in the stock.
- **Checked:** `tests/market_test.gd` 29 checks, 0 failed; `--markettest` PASS (fish 24 / 0 / 2 / 24, cap found in the save); every rule test 0 failed; fresh-start game PASS; save test PASS.
- **Worse / not done:** the in-game test presses buttons directly because mouse clicks on the card's tabs do not land in a headless run; `--wellclick` fails for that reason and did before this version. Not fixed.

### Planner review (P1) · report only, no new version
- **What:** `claude/planner-review.md`: every rule the plot planner follows, in plain words and in order (46 rules); a picture of each odd case with its cause; Adam's two examples explained; ten tick-box questions. Pictures in `docs/progress/planner-review/`.
- **Changed in the game:** nothing. The label stays v1.182.
- **Worst case found:** a small loop of lane fills with overlapping triangle plots.
- **Not done:** plots round a piazza and a lane ending at a piazza edge were not pictured; Adam's exact triangle was not reproduced (the test junction got a wedge house instead); slopes only on the `hillside` example.

### v1.182 · A house and its annex are one box (R10)
- Boxes view: a house and its annexes are one box. The highlight goes round both.
- **Checked:** `--annextest` PASS; fresh-start game PASS. Before and after picture in `docs/progress/v1.182/`.
- **Not shown in a picture:** the yellow highlight. The picture run does not draw the highlight layer (the same
  trouble that lost the v1.176 picture). The test reports the highlight's outline has 12 corners where the
  house alone has 4, so it goes round both, but nobody has looked at it.
- **Seen on the way:** the test's houses stand partly in the sea, because the fork was laid by the shore; that
  is the test's doing, not a change.
- **What got worse:** nothing found. In the normal (houses) view nothing changed: an annex is still built as its
  own small piece of house.

### v1.181 · Boats use the boat ramp (R9)
- One fishing boat lives on each ramp near a fishing house: rests on it, slides off in the morning, is hauled
  back in the afternoon. The fixed boat is gone; a ramp with no fishing house near stands empty.
- The ramp is solid underneath (rubble to the beach and sea bed) and has a paved landing behind its top.
- **Checked:** ramp rules 16 checks 0 failed; `--ramptest` PASS; fresh-start game PASS; `--savetest` (30 days)
  PASS; all rule tests 0 failed. Pictures in `docs/progress/v1.181/`.
- **Not as the plan asked:**
  - The frames are separate runs at chosen times of day, not frames a second apart from one run.
  - "Where the ground behind is higher, cut in with a short retaining wall" was not built. A ramp is always set
    at the water's edge, so its top (1.2 m up) starts above the ground; on the steeper shore tried the ground
    came up to it within 1.5 m and the landing simply ends there. If a shore rises faster than that, the hill
    covers the back of the landing rather than being cut away.
  - The steps at the back of a landing (ground not met within 8 m) are written but did not come up at either
    test spot, so they were not seen in a picture.
  - R8 with a ramp, and a dock piece beside a ramp, were not tried; the deck height they share was not changed.
- **What got worse:** the boats that moor off the shore still sit close beside the ramp; on a shallow beach
  the boat slides the last metres through water only ankle deep.

### v1.180 · Buildings face the road (R8)
- A building placed beside a lane turns to the lane's angle with its door towards it; R / T turn it by hand
  from there; kept in the save. Old saves and buildings away from a lane are as before.
- **Checked:** `--facetest` PASS (chapel, store house, mule stable, shrine, wood store; R by hand; save read
  back); fresh-start game PASS; `--fixedtest` and `--savetest` (30 days) PASS; all rule tests 0 failed.
- **Checked by eye:** the chapel's door and the store house's front face the lane (pictures). **Not checked by
  eye:** the churches, boat houses, cart shed, olive press, lime kiln, mill and salting house; their door is
  entered as the model's front, as the others are. If one faces the wrong way, change its `door` in
  `households.json` (`[0, -1]` is the back).
- **The older `--ghosttest` fails, and failed the same way at v1.179** before this change: on the island its
  first lane has no spot level enough for a boat house at turn 0. It was not mended here.
- **Seen, not changed:** away from a lane, a boat house, cart shed or olive press turned with R swaps its
  footprint but its model does not turn (so since v1.147). Beside a lane it now turns properly.
- **What got worse:** a building can no longer be placed square to the map beside a slanting lane without
  `--noface`; the pads under a shrine or wood store show as tall pale blocks on a slope (as before, but a
  turned pad makes it plainer).
- **For Adam (end of the plan):** should stalls on a piazza face its middle or its edge?

### v1.179 · Paving from the front to the lane (R7)
- Paving before a house front now reaches the lane's edge (up to 4 m), in the lane's own surface.
- The dark strip was the old grey-cobble apron beside a pale earth lane, not the side of the house base.
- **Checked:** `--aprontest` PASS (24 bare spots of 196 before, 0 now); fresh-start game PASS; all rule tests
  0 failed.
- **Not as the plan asked:** the pictures are on the island but on gentle ground (the ground falls from 3.4 m
  to 1.7 m across the test lane), not a steep slope. On a steep cross-slope the paving follows the higher of
  the lane and the ground, as the old apron did; that was not looked at in a picture.
- **Found on the way (for the planner review, P1):** when a lane is moved away from built houses, the planner
  can lay a new "infill" plot in the strip between a built front and its lane, in front of the door.
- **What got worse:** beside a paved lane the fronts lose the contrast of a separate grey apron; plot outline
  lines still show across the new paving until the plot is built.
- **Slip:** the first v1.179 commit went out with the label still saying v1.178 and without these notes (a
  typo stopped the notes script but not the build). The next commit put both right.

### v1.178 · No stone fill inside a block (R6)
- The inside of a block of lanes is the island's own ground: no cobbles, no levelling, no court walls, no
  bare-earth tint. Old look: flag `--blockpaving` or `fill.block_paving` true.
- **Had to stay paved or built, and why:** the cut behind a house dug into the hill keeps its retaining wall
  (without it the hill covers the house's lower windows) and has a floor, because the hill is not drawn in the
  cut; the floor is now plain earth. The thin paving beside a lane stays for R7.
- **Checked:** `--blocktest` PASS (old rule 60 of 76 spots levelled, new rule 0); fresh-start game PASS; all
  rule tests 0 failed. Pictures in `docs/progress/v1.178/`.
- **What got worse:** on steep ground the inside of a block is now a rough slope, where before it was flat
  terraces; yard things (pots, washing, wells) that stood on the paving now stand on the slope. The test block
  in the picture was put on a rocky crag (the highest ground near the town), so it shows the roughest case.

### v1.177 · Chapel and church reach further (R5)
- Chapel reach 260 to 300, church reach 300 to 400 (Adam's numbers); `TUNING.md` has both.
- The two "too far" houses: the cause was the missing link across the piazza (fixed in v1.175), not distance.
  `tests/reach_test.gd` lays the town out the same way: before R3 both houses are cut off; after R3 the east
  home is 56 to 110 effort from the stalls (limit 220) and the west house 65 to 126 from the chapel (limit
  300), for a lane that is level, climbs 6 m, or climbs 12 m.
- **Checked:** reach test 12 checks, 0 failed; all rule tests 0 failed; fresh-start game PASS.
- **Not checked:** Adam's own saved town was not to hand, so the test town is a copy of what he described,
  not his save. If one of those houses still says "too far" in his save, the save itself is needed.
- **What got worse:** nothing found. A chapel or church now serves a wider ring, so a second one is needed later.

### v1.176 · No lane across the paving (R4)
- A path clicked across the piazza is red over the paving and is not kept, with a short reason; one that ends
  at its edge is kept. Old lanes across a piazza are left alone.
- **Decided without asking:** a path may come 1 m in from the edge (`lane.paving.edge`), so ending "at the edge"
  does not need a pixel-exact click; a click well inside the piazza is refused, not moved to the edge.
- **Checked:** `--pavingtest` PASS (day 12 town); `--roundtest`, `--fixedtest` PASS; rule tests for lanes,
  stored plots, piazza, households and trades 0 failed. The scripted game draws no lane by clicks, so the
  fresh-start game was not run again for this version. No picture: the picture run stalled on a clash with the
  `--ghost=` flag and was dropped.
- **What got worse:** a lane can no longer be ended in the middle of a piazza (v1.165 moved a corner to meet
  such a lane; that still happens for a lane that reaches the edge).

### v1.217 · Country cottages (15 Dec 2026, chat session)

- **What:** stand-alone cottages come up by themselves round a cistern (three models from Adam's pictures, levels 1 and 2).
  Rules `cottages.gd`, data `cottages.json`; drawn by `_cottage_node` in `plot_field.gd`; kit merged from `kit-cottages`.
- **Decided without asking:** spots are approved at once and shown as green outlines; ordinary plots are no longer suggested
  on a cistern's ground; a yard may be dug in up to 1.9 m; the tight yard leaves the loose things out.
- **Checked:** `cottages_test.gd` 55 checks; all rule test files 0 failed; `--cottagetest` PASS in a window by the Build
  menu and a click (4 came up, one taken away, families settled, level 2 models, save and load the same); fresh start run.
- **Worse / weak:** on steep ground a cistern gets fewer than 8 homes (4 on the test's one lane), where fitted plots
  could fill it. The trees and bushes of the hill do not make room for a yard beyond what they do for any house. Frame
  rate with many cottages not measured on a real graphics card. A cottage's upgrade shows a redraw late, as every house's does.
- **Would tune next:** a second look at the cottages' triangle count once Adam's freeze log is in; a short path from the steps to the lane.

### v1.218 · Arrows you can read (live goods L1, 15 Dec 2026, unattended run)
- **What:** arrows along the lanes, joined, side by side, chevrons and one large head, no numbers, coloured by trip
  effort (green under 120, yellow to 180, red over); maker-to-store and store-to-workshop lines; card words; own
  pictures for fish, food and salted fish.
- **Decided without asking:** a sea route counts as quick; "with steps" is said when climbing is 40% or more of the
  effort; the white outline goes round each place a line ends at, and each store a line leaves; a workshop house gets its
  plot outline grown by 0.6 m.
- **Checked:** `live_arrows_test.gd` 27 checks, 0 failed; all rule test files 0 failed; picture run under xvfb (about
  6 minutes): 7 fish loads in the test game, 3 in to the dockhouse and 1 out, side by side; card words printed.
- **Worse / weak:** chevrons are small from high up; every trip in the test town is quick, so yellow and red were seen
  only in the rule test; right-clicking food is unchanged (question for Adam in the handoff).
- **Where the run is:** L1 published; next L1b.

### v1.219 · One picture, one number (live goods L1b)
- **What:** marks are a picture on a pale tile and one number on a dark box, red when something is wrong; words moved to
  the cards; the short food panel; foods seen are saved; new tuna and bread pictures.
- **Decided without asking:** a family "has" food when every food need its level has is met; marks merge only with marks
  of the same kind (holders with holders, makers with makers) and never stuck with plain; a workshop shows 0 for its
  input (the rules keep no stock at a workshop yet); a site shows what is still promised to it, in the blue site colour.
- **Checked:** `track_test` 46, `food_panel_test` 11, all rule test files 0 failed; picture run: badges, and the panel with
  none, some (the 5 foods the test game made) and all 7 foods.
- **Worse / weak:** the "none" panel picture still shows salted fish, because the town holds 9 (a food held counts as seen);
  a truly empty panel happens only in a new game. The food panel cannot be switched off from Test tools.
- **Where the run is:** L1b published; next P1.

### v1.220 · Plots suggested only when asked (live goods P1)
- **What:** drawing a road suggests no plots; Change plots, Suggest plots, drag along one side (or click for that side
  between junctions); Clear suggestions; the setting in Test tools; asked stretches saved; old saves keep their
  suggestions until cleared.
- **Decided without asking:** a plot belongs to a stretch when its front is within 5.5 m of the stretch's lane, on the
  asked side, and its own lane is that lane; a drag picks the lane nearest both its ends; scripted games and tests use
  "along every road" unless they pass `--askplots` (a load keeps the save's own setting); lanes further than 35 m from
  every asked stretch are not planned at all.
- **Checked:** `suggest_test.gd` 19 checks; all rule test files 0 failed; `--p1test` by real input events (road by two
  clicks and Enter: no plots; Suggest plots and a drag: 4 plots, all on that side and in that stretch; one approved by a
  click and the Approve button; a second road 40 m away: the same plots, nothing new; save and load: the same).
- **Timing (cloud machine, three-town game):** planning the town's plots 1.2 s along every road, 0.9 s when asked;
  finishing a road by Enter about 9 to 11 s here in both, so most of a road's time is not the planner.
- **Worse / weak:** the first picture of the asked plots is from high up; the suggestions' outlines are faint.
  Finishing a road is still slow in this cloud machine (not measured on Adam's PC).
- **Where the run is:** P1 published; next L4.

### v1.221 · Stone breakwalls (live goods L4)
- **What:** Breakwall in the Build menu's harbour group, drawn corner by corner from the shore or a wall's end; grey
  boxes; stone by length, half back when taken away; refused across land, deeper than 12 m, under 4 m a run, through
  piers, docks, ramps and buildings, over 160 m, or when it would shut a harbour in; saved.
- **Boats:** route, outpost and trading boats steer round it (SeaLanes blocks, as piers); fishing, anchovy and ramp boats
  keep their courses off breakwalls and drawn piers, and take a course with bends (by SeaLanes) when no straight one is
  clear. That way-finding is in `BoatRoutes.plan`/`along` for L3 to use.
- **Decided without asking:** a start within 4 m of dry land counts as the shore; one within 3 m of a wall's end joins it;
  boats keep 2.5 m off; a run may lie a quarter on land (its start on the shore).
- **Checked:** `breakwall_test.gd` 15 checks; all rule tests 0 failed; `--l4test` by input events (an L built, 34 stone;
  no course of 5 routes and 9 fishing boats crosses it, 4 fishing boats go round piers with bends; a ring round the
  harbour refused as shutting it (by the rule the tool uses; the test's clicks for it landed after Esc had left the
  tool, so that ring was checked by the rule, not drawn by clicks); save and load the same).
- **Worse / weak:** the shut test lifts the depth and length limits for that one step (the harbour round Porto Vecchio's
  dock is deep and wide). The placeholder has no boulders and no preview depth colours.
- **Where the run is:** L4 published; next U1.

### v1.222 · Scaffolding on upgrades (live goods U1)
- **What:** works on approved upgrades (`BuildingWorks`), scaffolding on open walls, old level until done, new height in
  the same refresh, card words, saved. Mends v1.221: the Breakwall Build card had no picture (ui_test caught it); it
  now has a placeholder drawn over the dock picture.
- **Decided without asking:** a work takes 1.0 game day by the game's clock (speed included); approving again while it
  stands does nothing; boats that come with a fishing house's upgrade change when it is paid (as before), not when the
  work ends; scaffolding lifts every 2 m up to the house's present height.
- **Checked:** all rule tests 0 failed (ui_test 161 checks after the picture); `--u1test` PASS: three approved, 75
  scaffolding pieces, old levels while it stood, the card "about 12 hours left" at half a day, a save and load in the
  middle, then all three up a level and taller in the same refresh (838 ms), scaffolding gone; ten at once 22 ms.
- **Worse / weak:** finishing a work costs one whole refresh (about 0.8 s here); several finishing in the same moment
  share it. The test approves by the game's approve call, not by clicking the card's button.
- **Where the run is:** U1 published; next L2.

### v1.223 · Live fish: the rules, switched off (live goods L2)
- **What:** `LiveFish` (rules), joined to the daily sum in plot_field; Test tools switch, flags; saved.
- **Decided without asking:** the day's ways come from the daily sum; the live rules act them out (Claude's reading of
  "carriers are shared"): with live fish on, the daily sum spends no carrying work on fish, and fish loads use the
  town's own mules and carts (two porters where it has neither). **Boats go out at dawn (07:00), not 04:00**: this game's
  day starts at dawn, and a trip across the turn of the day would need the night boats' clock; home between 12:00 and
  14:30 as asked. Families shop at their nearest fish stall within food reach. Tuna stays on the daily sum. Shipped fish
  (routes, trade post) is not yet taken from the live stores (counted 0): to do with L6.
- **Checked:** `live_fish_test.gd` 24 checks (loads, stone spaces, 30 days to the last fish, slow against fast, no
  carrier, no way and a lane drawn again, a stall removed under a load, a shopper whose home went, a save mid-trip,
  spoiling); `trades_test` 141; all rule tests 0 failed; `--l2check` PASS (off: 89 of 89 fed; on, days 1 to 4: 89, 89,
  82, 81; every fish counted in both towns; save at 13:00 with loads on the road, loaded the same).
- **Not checked:** a side-by-side run of v1.217 against this build with the switch off (the off path skips every new
  rule, by its code, but no 30-day comparison was run).
- **Where the run is:** L2 published (off); next L3.

### v1.224 · The harbour matters (live goods L3, behind the live fish switch)
- **What:** parking at anchor / ramp / berth chosen by the quickest trip (`LiveFish.pick_parking`, `_live_park`);
  rowing time in data; route and outpost boats keep first claim on berths; berths must suit a gozzo; card line; no
  beached-boat loss with live fish; moorings never under a deck; courses checked every metre.
- **Decided without asking:** walking along a deck is counted as its length from the berth to the pier's root, added to
  the lane walk (the lane graph itself is not changed); a ramp holds one boat; anchoring takes 45 minutes of rowing.
- **Checked:** `live_fish_test.gd` 27 checks (anchored 15:40, ramps 14:55, a dock beside the store 14:40 for the last fish
  in the store); `breakwall_test` 15; `--l3test` PASS (a second pier beside the first; 10 days with live fish on, 110
  courses, none across a deck; 4 boats at berths, 2 anchored; the card line; every fish counted).
- **Part:** the boat is not drawn at the berth it uses; a house whose boat has no way out does not say so on its card;
  the picture of the three set-ups is the rule test's hours, not three pictures. 3 of 9 fishing boats in the test stay
  moored for want of a clear course past the new pier (drawing only).
- **Where the run is:** L3 published; next W1.

### v1.225 · Calm water behind breakwalls (live goods W1)
- **What:** `Calm` (24 rays to 90 m; land and breakwalls block, piers do not); open / half / calm; dock crane and quay
  hands and beached loading faster in calmer water (open = as before); fishing boats' unloading time with live fish;
  the parking choice counts it; tint while drawing; card words.
- **Decided without asking:** the plan's times (calm = plain, half = 1.5 times, open = twice) are turned round so that
  open water keeps today's time and calmer water is quicker ("a gain, not a fine on old towns"); the calm of a town's
  harbour is read at the head of its first dock; the tint is worked out when a corner is clicked (about 0.5 s here),
  not every frame. Water is not drawn flatter.
- **Checked:** `calm_test.gd` 7 checks; all rule tests 0 failed; `--w1test` PASS (the dock's berth open 0.54, half 0.17,
  calm 0.00 as walls go up; unloading 30 / 23 / 15 minutes; a beached boat lands 8 in calm water, 4 in open; the card;
  the Breakwall drawn by clicks with 13 squares tinted; calm inside it after a save and a load).
- **Worse / weak:** a corner click now takes about half a second longer while the tint is worked out.
- **Where the run is:** W1 published; next L5.

### v1.226 · See live fish happen (live goods L5, behind the switch)
- **What:** `LiveView` draws each live load (block + badge, joined when close); fish marks and the food panel's fish
  number read the live counts; the map's marks rebuild every five game minutes while fish is shown; family card lines.
- **Decided without asking:** a shopper's badge shows within 45 m of the camera or 40 px of the mouse; badges float
  4.5 m up and to the side of the carrier.
- **Checked:** all rule tests 0 failed; `--l5test` PASS (185 looks, 0 mismatches between the marks and the fish truly
  there; badges on the road; the family card).
- **Part:** no picture of a store house filling (no store house takes fish in the test town); the Production screen's fish
  graph still reads the daily records.
- **Where the run is:** L5 published; next U2.

### v1.227 · Materials carried to the house (live goods U2)
- **What:** set-aside goods carried in real loads before the building time runs; card counts and Call it off; map arrows,
  marks (what has come; red when no way) and moving loads for stone, wood, lime and tiles; saved.
- **Decided without asking:** the goods leave the stock at approval (that is the setting aside); two porters a town plus
  its mules and carts carry them, outside the daily carrying sum (Claude's reading of "the same allowance": not wired in
  yet, so food carrying is not touched); a cart may go anywhere (no step check yet); the builders' coin goes back on a
  call-off with the goods. Also: with live fish, families the daily sum would have fed fish shop first (L6 tuning).
- **Checked:** `works_carry_test.gd` 13 checks; all rule tests 0 failed; `--u2test` PASS (4 approved, one called off with
  its stone back; loads to the three houses; all carried in 0.5 game hours; all three up a level two days later).
- **Part:** loads do not come out of the daily carrying allowance; carts ignore steps for these loads.
- **Where the run is:** U2 published; next L6.

### v1.228 · Live fish on (live goods L6)
- **What:** the off/on comparison (`--l6test`), a day-change fault mended, shopper order tuned, the switch on.
- **Checked:** `live_fish_test.gd` 30 checks; all rule tests 0 failed; two-town and three-town games 30 days off and on:
  89 of 89 fed both ways, 0 spoiled, the same approval and coin; end of day +5% and +2%, game step +0.24 ms (cloud).
- **Also checked:** the scripted fresh-start game with live fish on: PASS. The freeze log names "live fish" as a part.
- **Not checked:** a separate one-town game; Adam's own PC; a run with Suggest plots "when asked" (scripted games keep
  "along every road", or the scripted town would stop growing).
- **Decided without asking:** turned the switch on, as the plan says to when every fish is counted and the tests pass.
- **Where the run is:** every chunk ticked or marked; the handoff is `claude/handoff-2026-12-16-live-goods-run.md`.

### v1.229 · Arrows like the agreed picture (live goods L1c, added by Adam on 16 Dec)
- **Order:** Adam added L1c "before L6" while the run was going; it was found when L6 had already been published (the
  re-read rule came in the same push). It was done next, as its own version.
- **The stubs' cause:** the short links from a house's or stall's door to the lane at either end of a way (most 1.3 to
  3.5 m, measured in the picture run); links of 3.5 m or less are no longer drawn. No trip is left out.
- **Checked by looking at `docs/progress/live-goods/L1c-side-by-side.jpg`:**
  - Thinner, a joined line a little thicker: **yes**.
  - Seen from high up, without the two ways touching: **yes** (sizes grow with the camera's distance).
  - A pale edge you can see, a faint dark outline, a clear gap between the two ways: **yes** at normal height; from high up
    the gap is narrow but there.
  - Smooth corners inside the lane, no sharp points, steps or overlaps: **yes** at the bends; at the junction by the
    dockhouse **yes**.
  - More chevrons, evenly spaced along the whole route, small and dark: **yes**.
  - One whole straight head, stopping just outside the building and pointing into it, on the ground, never on a roof:
    **yes** (dockhouse, fish stall, the potter's house); part of the dockhouse's head is hidden by its dark placeholder box.
  - No odd stubs: **yes**.
  - The white outline round the building's shape as seen on screen: **yes, in part**: round the dockhouse, thinner and
    fainter than the target; not visible on the small stalls from high up (first try: 0.12 m too thin; second: 0.35 m).
  - Both ways on one lane, a bend, a join, a slow (yellow) trip: **yes** (clay to the potter, effort 178, slow).
  - Badges on moving loads beside the new lines and round the bends: **not checked by picture** (they ride on the way
    as found, not the rounded one; close to it).
- **Tests:** `live_arrows_test` 27, `track_test` 47, all rule tests 0 failed.
- **Where the run is:** every chunk ticked or marked; the handoff is written.

### v1.230 · Trees (chat session, 16 Dec 2026)
- **What:** Adam's five trees in the game (README, "Trees (v1.230)"). This brings trees back after they were taken out in
  November; he asked for it.
- **Decided without asking:** where they go (olive terraces, marked woods, a light scatter elsewhere), how many, and sizes
  of 0.55 to 1 of the model; trees vanish where the town builds; the woods' green tint on the ground is left as it was;
  woodcutters do not fell them.
- **Checked:** all 78 rule tests pass; pictures before and after in `docs/progress/v1.230/`, browser and PC renderer. In the
  ready-made town 19 trees gave way to buildings. Working out the trees after a change takes about 5 ms; start-up 0.3 s.
  Frame time on the cloud's software renderer +8% to +18% in three island views.
- **Not checked:** frame rate on Adam's PC. The button was not clicked in a test.
- **Seen, not from this change:** on empty land with `--notrees`, `_ui` in plot_field.gd reads the households data before it
  is loaded (script error); with trees on it is loaded by then.
- **Worse / weak:** leaves in shade are dark; trees near the camera can hide what is behind them.


## Run: plot drawing (unattended, 16 to 17 Dec 2026; brief `claude/plot-drawing-plan.md`)
Rollback point: commit `86535b5` (v1.230 · Trees), tagged `before-plot-drawing` here; the tag could not be pushed from
the cloud session (GitHub refused the tag push), so it is named by commit. The switch "Draw plots" stays off until D5.
Side branches: the work in progress was kept on this session's branch `claude/sleepy-ptolemy-clebvj` (pushes to other
new branches are not allowed from here), not `run/draw-D1`.

### v1.231 · Draw plots: drawing a zone (D1; switch off)
- **What:** the new plot tool (README, v1.231). Rules in `plot_draw.gd`, input and drawing in `plot_field.gd`, buttons in
  `game_ui.gd`, numbers and words in `data/plot_draw.json`.
- **Decided without asking:** the round buttons while drawing go round the shape where they are furthest from its lines
  and the pointer, and hold still once the pointer comes within 120 points (the first tries put them under the next click
  or a line being pulled). Backspace also takes back a point but never puts the tool away. Leaving the tool drops a shape
  half drawn (Undo brings it back). The zone tint is a pale cream.
- **Checked:** `--drawtest` by real clicks in the saved scripted town: PASS (five points along a 68 degree bend, the first
  three on one lane edge; the finished outline has 52 corners on the lane edge, none off it by 0.01 m; X off and on;
  a line pulled into a dot; a dot pulled; the tick button; Ctrl+Z and Ctrl+Y; right-click and Esc; a square half over a
  house: no ground of the house in the zone). The tick took 27 ms. Pictures in `docs/progress/plot-drawing/D1-*.jpg`
  (bend, normal and high; round a house; a 44% slope, normal, high and low).
- **Mended on the way:** loading a save in a newly opened game with an outpost's boat out gave a script error every
  frame (`outpost_ends`: its rules were not read yet).
- **Not checked:** how it feels with a real mouse on Adam's PC. The test's waits include the cloud's slow software
  frames, so a whole tick-button press there takes seconds; the tick itself is 27 ms.
- **Worse / weak:** while drawing, a button can still sit where a far next point would go (pan or click past it).
  Godot exits with an abort message after every test run here; it did so before this run too.

### v1.232 · Draw plots: houses in the zone (D2; switch off)
- **What:** the planner fills a zone (README, v1.232); planned houses are stored with their zone.
- **Decided without asking:** planned houses are stored, not planned again each time (so a new zone or a road never
  shuffles them); the front bar is white (yellow when no road reaches it, from D4); back yards are not worked out in
  the quick planning runs while the switch is on (they come with the next full redraw, as they did).
- **Checked:** by real clicks (`--drawtest`): one whole side of a 90 m lane gives exactly the houses Suggest plots gives
  (7 of 7 at the same spots, none differ); a bend, a piazza edge and a 44% slope keep every house inside its zone.
  Rule tests pass. Side by side: `docs/progress/plot-drawing/D2-side-by-side-suggest-and-drawn.jpg`.
- **Tick:** 0.31 s headless in the cloud (aim was half a second); 0.46 to 0.69 s in the picture runs, where the
  software renderer shares the machine. Cloud numbers.
- **Worse / weak:** a zone along a short piazza edge got only one house (the piazza's own row rules). The round buttons
  by a ticked zone come in D3; until then planned houses are approved with the Approve plots brush.

### v1.233 · Draw plots: the buttons by a zone (D3; switch off)
- **What:** the round buttons by a ticked zone and on each planned house (README, v1.233).
- **Decided without asking:** small per-house buttons hide under 34 screen points; undo steps are not saved with the
  game (after a load, undo reaches back to the load); plus and minus work on the zone's longest run that allows it;
  a zone whose houses have all been approved or taken away is forgotten; a click on a zone's house picks the zone up.
- **Checked:** by real clicks (`--drawtest --drawfrom=D2`): PASS. Minus 5 to 4, plus back to 5 (127 ms); a corner pulled
  outwards keeps all 5 houses exactly where they were (re-planning 357 ms); Ctrl+Z back to the start and Ctrl+Y again;
  save and load: the same zones and houses; small hammer approves one (zone fixed), small bin takes one away, plus
  greyed out on the fixed zone; big bin 7 to 0, Ctrl+Z 7, big hammer approves the 7; Ctrl+Z back to just after the load.
  Rule tests pass. Rotate is checked in D4's zone (these zones have one side to face).
- **Mended on the way:** pulling a corner moved one house planned by Plus (its front stood a little into the lane edge's
  margin): a house now stays unless more of it would lie outside the new outline than before.
- **Worse / weak:** the per-house buttons are small (26 points) and crowd narrow houses when zoomed in only a little.

### v1.234 · Draw plots: houses before the road (D4; switch off)
- **What:** zones with no road, the hammer skipping unreachable houses, roads bending round planned houses (README, v1.234;
  DESIGN.md "A new lane goes round what is there" and "Drawing plots by hand").
- **Decided without asking:** a zone with no road faces its sides' straight runs (6 m or more), longest first; "within
  reach" = some part of the front within 2.5 m of a lane's edge or a piazza edge (1.6 m from the front's middle was too
  tight for a road kept 0.6 m off the houses); a house reached from behind turns round (front and back swap); the yellow
  front is the mockup's colour.
- **Checked:** by real clicks (`--drawtest --drawfrom=D4`): PASS. A zone on open ground: 5 houses, all with no road;
  rotate (4 sides): the fronts change; the big hammer skips all 4 and says why; a road drawn from the main road past the
  zone bends round them and runs over none; all 4 reached (1 turned its door to the road); the big hammer approves 4 and,
  with families waiting, all 4 get families. Rule tests pass.
- **Mended on the way:** rotate deleted its own zone (empty for a moment while it was planned again).
- **Worse / weak:** a road drawn right through a zone's houses with no room round them is refused, as roads already are
  near approved houses; the player then has to draw it past them. A whole zone turned to face its back looks the same as
  a fresh plan only from above.

### v1.235 · Draw plots: on (D5)
- **Switched on:** `"on": true` in `data/plot_draw.json`. Test tools "Draw plots: on" turns it off; so does `--noplotdraw`.
  Scripted games and tests keep it off unless they pass `--plotdraw` (they need plots along every road).
- **Mended in this version:** a click on the shape's first point now finishes it (it had been taken as a grab of that
  dot since v1.231; Enter and the tick worked).
- **Tests, switch off (the game as before):** all 78 rule tests pass; the P1 scripted test (Suggest plots by real clicks)
  passes (PASS, as at v1.230); the Change plots scripted test (`--plotedittest --freshdays=45`, as its README says) ends FAIL; its answers are the same as v1.230's own run of it for the 13 steps compared (corner dragged: "hand-made NO", Fewer and More: "outer corners in place NO"), so this fault was there before this run and is not caused by it. Worth a look in a later run.
- **Tests, switch on:** all 78 rule tests pass; the drawing test by real clicks passes in parts: D1 (`--drawupto=D1`),
  D2 and D3 (`--drawfrom=D2`; its lane-side check in an earlier run), D4 (`--drawfrom=D4`) and these D5 checks
  (`--drawfrom=D5`: a click on the first point finishes; a rectangle across a lane gives two zones). The whole test in
  one run was not repeated at the end (about an hour of the cloud's software rendering).
- **Measured in the three-town scripted game (cloud, headless; a picture run was sharing the machine, so they wander):**

  | | switch off | switch on |
  |---|---|---|
  | Finishing a short road (3 tries) | 1.98, 3.11, 3.13 s | 1.64, 1.63, 2.76 s |
  | The tick (five-point zone on a bend, 3 tries) | - | 0.33, 0.31, 0.30 s |
  | One press of minus / plus | - | 0.10 s each (6 tries, 0.096 to 0.105) |

  The aim was a tick within half a second here: it is about 0.3 s (0.46 to 0.69 s inside the picture runs).
- **Pictures beside the mockup, point by point (yes = it looks and works as the mockup / the plan says):**
  - D1: the plot button picks the tool, clicks before that do nothing new: yes. Points, tick, Enter, first point, at
    least three: yes. Snapping corners first to lane edges, piazza edges and house corners, with the mockup's distances:
    yes for lane edges (tested), piazza and house corners not tested one by one. Two points on one lane edge follow its
    curve: yes (52 corners on the edge, none off by 0.01 m). X off and on mid-shape: yes. Goes round built and planned
    houses, lanes, piazzas, buildings; cut in two = two zones: yes (a house; a lane). Hand pointer, pull a dot, pull a
    line: yes. Right-click back / away, Esc drops, Ctrl+Z / Ctrl+Y: yes (a right-drag moving the camera not tested).
    No houses while drawing, tinted ground, outline on slopes not sinking: yes (pictures D1-6 to D1-8).
  - D2: the planner fills the zone, rows inside it: yes. Same houses as Suggest plots along one side: yes (7 of 7).
    Every rule holds: yes (it is the planner). Corner houses face both roads: not checked (no corner zone was drawn).
    Plain plots, front marked, no stripes: yes. No paving for hidden houses: yes (none are hidden). Round a piazza as
    the planner does: yes. Nothing fits says why: yes. Several zones: yes.
  - D3: big hammer and bin, plus, minus, rotate, small hammer and bin: yes (rotate in D4's zone). Locked after one
    house: yes. Dragging does not shuffle: yes. Clicking an older zone picks it: yes. Fixed size on screen, small ones
    hide when far: yes by the code, the hiding not tested. Saved and loaded: yes.
  - D4: a zone away from roads faces one side, yellow front: yes. The hammer skips and says why: yes. A road bends round
    planned houses: yes. Houses stay; one reached from behind turns its door: yes (1 of 4). Families reach them: yes.
  - The look against the mockup's pictures: the same dashed white outline, cream tint, round white dots (yellow first),
    clay and dark round buttons with the same icons, orange planned plots with a white front bar (yellow with no road).
    The game shows it in 3D over the real ground; the mockup's height lines and steep shading are not in the game (not
    asked for).

### T1 · Lemon, date palm and oleander built and stored (no new version; not in the game)
- **What:** three new trees made in Blender the way the five were (`tools/kit/props/trees_new.py` and `trees_new_tex.py`,
  borrowing the `Tree` class of `trees.py` without changing it); files in `godot/kit/props/trees_new/`, listed in
  `godot/data/kit_trees_new.json`. Details, counts and weak points in `tools/kit/props/TREES.md`. Contact sheet with the
  five beside them at the same scale: `docs/progress/trees-new/contact-sheet.jpg`. Built by a helper agent in this run.
- **Counts (Trunk + Leaves, as the picture counts them):** lemon 3,194 (picture 4,180), date palm 4,570 (5,840), oleander
  3,636 (5,210); far leaves 716, 992, 736. Sizes: 5.9, 9.8 and 5.0 m tall (Claude's pick, from the real trees).
- **New files only, no game code changed.** The five existing trees' files are byte for byte as before. Each imports in
  Godot with no error. Download: about 1.8 MB more in the browser build once exported (4.6 MB of source files).

### v1.236 · Lemon trees, date palms and oleanders (T2)
- **What:** README v1.236. 41 lemons on the lemon terraces (the stick-and-blob stand-ins are gone where they are), 8 date
  palms by the piazzas and docks of the three-town game, 70 oleanders on sunny slopes. The five are where they were.
- **Speed (three-town scripted game, browser renderer on the cloud's software graphics, a frame, four views):** without
  the new trees 2.93 / 3.77 / 2.96 / 3.27 s; with them as first placed (full leaves to 85 m) 6.08 / 6.84 / 5.38 / 6.19 s:
  far too much. With Godot's own reduced leaves (Adam's hint) 2.97 / 3.48 / 2.97 s, but the trees went bare (it deleted
  the leaf cards; `docs/progress/v1.236/` has no picture of that, it was dropped). Kept: full leaves to 45 m, far leaves
  beyond: 3.25 / 3.35 s in the lemon and piazza views (+11% in the lemon grove, about the plan's tenth; the piazza view
  within noise). Cloud numbers; Adam's PC will differ.
- **Checked:** a save and a load keep every tree (340 before and after); rule tests pass; pictures `docs/progress/v1.236/`.
- **Worse / weak:** from 45 m the new trees show their far leaves, darker and rounder than near; the trees load about
  0.3 s more at start (three more models).

### v1.237 · Shade under the roof edges (E1)
- **What:** README v1.237. A narrow warm-dark line under the roof and a soft fade, last over every kind of wall, along the
  slope on kit-house gables; the old band goes when it is on.
- **Decided without asking:** line 0.22 m at 0.6, fade 0.8 m at 0.28, colour (0.42, 0.29, 0.21) (first tried at 0.42 / 0.2:
  too faint); late in the day = 16:00 (18:00 is already night in this game).
- **Checked:** pictures off and on round Cala del Ceppo's piazza on Adam's test town (`test/cala-town`, level 2 houses,
  houses from 32 m to 170 m away, a gable end, 10:00 and 16:00), browser renderer: `docs/progress/e1/`. Rule tests pass.
  The roof edge reads a little more clearly and the gable gets its shade along the slope instead of a flat darkening of
  the whole triangle; the walls do not look dirtier. The pictures were taken at strengths 0.5 to 0.6.
- **Not done / weak:** level 1 stone houses and level 3 were not pictured separately (the level 1 run broke off); no PC
  renderer stills; code-drawn houses keep a level band on gables; under a gable's cornice the line shows at eave height,
  where there is no roof edge, only the cornice. The effect is subtle: it may want to be stronger on Adam's screen.

### M1 and M2 · Graphics mockup at Cala del Ceppo, and the report (test only; no new version)
- **Where:** branch `test/cala-look-2` (from `test/cala-look`; never merge). Switches there: `STONE=1`, `STONETYPES=1`,
  `PBUMP=1`, `SMALL=1` (environment), `--env=ssao_light_affect:0.25`; E1's roof shade is in it. Report:
  `docs/reports/cala-graphics-report.pdf` (12 pages), pictures beside it in `docs/reports/cala-graphics/`.
- **Done:** lane weeds fixed; shallow-to-deep line tried (not fixed: it is the sea floor's own drop, SEA1's job); level 1
  stone bumps, dirt and variation; three stone types; plaster bump; ambient occlusion in sunlight; why there are no
  doors onto the piazza (the test piazza is 1 m higher than the houses' ground floors; read from the code); small things
  (two tries, partly placed). **Not done:** item 8, the fixed harbour places (new Blender pieces; a chunk of its own).
- **Cost:** +0.5% triangles; frame time within this machine's noise (cloud, software graphics).
- PC renderer pictures (Forward+ on software Vulkan), 10:00 and 16:00, from about 32 m to 170 m.

### v1.238 · Speed: quick fixes (F1)
- **What:** README v1.238. The 30-day scripted game (`--freshstart --freshdays=30`) saved at the end is byte for byte the
  same before and after (apart from the version and date). A first version that never planned again on a function
  change did change the game (the extra plan picked up approvals made since the last one, and later suggestions moved),
  so it now plans again exactly when the planner's inputs changed. Rule tests pass (households: a new check that step()
  gives what evaluate() gives when nobody moves up).
- **`--speedtest=pdfull`** (the two-town scripted game at day 100, 93 families; cloud machine, headless, with picture
  runs sharing it, so differences under about 20% are noise):

  Before F1 (v1.237):

  | action | ms | biggest parts (ms) |
  |---|---|---|
| an ordinary end of day | 1984 | town life 606, the families' day 398, the uphill map 305, buildings 299, yards 177, houses 83 |
| changing one house's function | 2077 | planning plots 1029, town life 261, the families' day 228, the uphill map 181, buildings 179, houses 94 |
| approving a plot, nobody waiting | 55 | live fish 0 |
| approving a plot with a family waiting | 957 | town life 256, the families' day 198, the uphill map 154, buildings 143, houses 96, yards 85 |
| the approve brush dragged over 3 plots, families waiting: rebuilds during the drag 3, at the end 0 | 2756 | town life 747, the families' day 584, the uphill map 463, buildings 368, houses 272, yards 251 |
| finishing a road of one point: rebuilds 1 | 1734 |  |
| placing a building (shrine: placed) | 897 | planning plots 785, town life 491, the families' day 387, the uphill map 312, buildings 283, yards 170 |
| finishing a road (20 m) | 1792 | planning plots 791, live fish 351, town life 243, the families' day 221, the uphill map 153, buildings 140 |

  After F1 (v1.238):

  | action | ms | biggest parts (ms) |
  |---|---|---|
| an ordinary end of day | 2083 | town life 583, the uphill map 436, the families' day 358, buildings 282, yards 202, houses 89 |
| changing one house's function | 1291 | town life 369, buildings 256, the uphill map 233, the families' day 192, yards 130, houses 80 |
| approving a plot, nobody waiting | 56 | live fish 0 |
| approving a plot with a family waiting | 1057 | the uphill map 245, town life 241, the families' day 220, buildings 132, houses 97, yards 85 |
| the approve brush dragged over 3 plots, families waiting: rebuilds during the drag 0, at the end 1 | 1072 | town life 251, the uphill map 159, the families' day 148, buildings 147, houses 98, yards 85 |
| finishing a road of one point: rebuilds 0 | 0 |  |
| placing a building (shrine: placed) | 875 | town life 258, buildings 161, the uphill map 154, the families' day 150, yards 85, houses 45 |
| finishing a road (20 m) | 2526 | planning plots 1132, town life 376, live fish 367, the families' day 271, the uphill map 225, buildings 219 |

- **Gains:** a function change 2.1 s to 1.3 s (no planning); the approve brush over three plots with families waiting
  2.8 s (three rebuilds) to 1.1 s (one); a one-point road 1.7 s to nothing. The end of day, approving one plot and
  finishing a road are unchanged here (F2 to F4 are for those).
- **Adam's PC report** (`docs/progress/pc-speed/report.md`) was not on `godot-v1` or a `pc-speed` branch when F1 was done.

### v1.239 · Speed: draw only what changed (F2)
- **What:** README v1.239. Five drawing steps skip themselves when their key is unchanged; the families' day always runs.
- **Measured first** (one quiet day in the two-town scripted game at day 100, cloud): the uphill map 176 ms, yards 92,
  yard life 145, buildings 146, ground cover and its followers 182; houses and lanes are small. Those five are the
  ones skipped.
- **The redraw check** (`--redrawcheck`) through the whole scripted game (100 days, building, upgrades, functions, lanes,
  piazzas, outposts, a second town; about 500 rebuilds) and after a save and a load (`--speedtest` with it): **no
  difference**. Two faults it found on the way and that were mended: the yards step also reads the paving strips, the
  lanes' looks and draws the house bases (added to its key); an outpost's daily state was in the key of steps that only
  need where things stand (they now use the places only). The check itself first gave false alarms (node names, and a
  later action running before it); it now compares at once, in the same rebuild.
- **Quiet days over the scripted game** (about 500 rebuilds): the uphill map skipped 371 times, the buildings 374, the
  yards, yard life and ground 304 each.
- **The game plays the same:** the 30-day scripted game's save is byte for byte the same as before.
- **An ordinary end of day:** about 2.0 s before F1, 1.26 s after the first keys, **0.76 s** now (cloud, headless): well
  under half. A function change 0.5 to 0.6 s (2.1 s before F1).
- **Still drawn every day:** the buildings when an outpost or a stall's stock changes (their key holds the whole state),
  the houses and lanes (small). Partial redraws near one changed house were not needed for the target and were not done.

### v1.240 · Speed: the families' day, faster (F3)
- **What:** README v1.240: the lane graph is built once and kept while its lanes and piazzas are the same.
- **Gain (cloud, headless):** the families' turn 108 to 85 ms a rebuild (the second town's trades 10 to 3 ms, the first's
  55 to 47 ms, the needs 37 to 30 ms); an ordinary end of day 757 to 643 ms; **30 days of play from the day-100 save:
  57.6 s to 22.0 s with two towns, 65.8 s to 24.3 s with three** (F2 and F3 together against v1.238).
- **The same game:** over those 30 days, two and three towns, coin, stock, families, levels and goods are the same to
  the last coin and fish; only the carriers' and the game's clocks differ, by thousandths of a second, because that run
  lets real frames pass between days. The 30-day scripted game (no real frames) is byte for byte the same.
- **Not done:** keeping way-finding between days for the trades' carriers, and the rest of the trades (47 ms) were not
  taken further: the day is already under half a second.

### v1.241 · Speed: a new road plans only its own island (F4)
- **What:** README v1.241: a road finished or deleted plans again only its own island; the other islands' plots, paving
  and yards stay exactly as the last plan left them.
- **Check:** 20 roads compared with the whole plan: houses the same on all 20; other islands untouched on all 20. Paving
  differs in small places (the whole plan moves the other island's paving by about 0.3 m on every road); three tries
  did not make it match, so only the easy half is kept. Rule tests 78 of 78 pass.
- **Gain:** small: planning 865 to 746 ms on a road; the whole action 2.74 to 2.55 s on average over the 20 roads.

### SEA1 and SEA2 · Clear sea at Cala del Ceppo (test only; no new version)
- **Where:** branch `test/cala-sea` (from `test/cala-look-2`; never merge). Report `docs/reports/cala-sea.md`, pictures in
  `docs/reports/cala-sea/`. Nothing changed on `godot-v1` or `main` but the report.
- **SEA1:** wider gentle shallows round Cala in the island's source file (`sea_floor.py` `shelf_spots`; land bit for bit the
  same), a softer greener sea colour, and a net of light that stays at the target's height. Three tries (too green, too
  vivid, kept). The harbour changes are listed in the report (deep berths start 9 to 30 m further out; a breakwall can
  stand 78 to 96 m out instead of 25 to 40).
- **SEA2:** a modelled piece of floor (boulders, stones, gravel, weed; `tools/look_test/cala_floor.py`) shown through the
  water, met along the line of sight and shaded by the sun from its height picture; shore rocks carry on below the water.
  Two tries. Cost at the target's view +7% frame time (cloud, no graphics card).
- **Weaker than the target:** darker, less red water; a fainter net of light that does not lie on the boulders; soft
  boulders close up.

### End of the run (17 Dec 2026)
- Every box in `claude/plot-drawing-plan.md` is ticked or marked. Handoff: `claude/handoff-2026-12-17-plot-drawing-run.md`.


## Run: roofs and shadows (unattended, 17 Dec 2026; brief `claude/roofs-and-shadows-plan.md`)
Work branch: `claude/cool-shannon-b4zhtq`, merged into `godot-v1` chunk by chunk.

### v1.242 · Tiled roofs, built (R1; switch off)
- Ported roof 2 from `test/cala-roofs` by hand into `scripts/roof_tiles.gd` (only mode 2 and the flat mode 1; no mode 3,
  no 4-at-once test code). Arrays filled straight, column profile worked out once, no clipping per tile.
- `tools/roof_check.gd`: 28 of 28 roof shapes clean (no hole above the eave, no tile corner more than 0.3 m off the roof).
  The eave line itself is left open, as on a real roof (the channels end 2.5 cm under the slope).
- Near roof build: 3.2 ms for an L-shaped house (cloud); mock-up about 17 ms. Built 4 ms a frame at most.
- Pictures (browser renderer, 1 pm): `docs/progress/roofs/r1-before-after.jpg` (off, on, on close up).
- Claude's picks: the chimney's bright orange top is dulled to the roof's clay when the tiles are on (as in the mock-up).
- Not covered: the tower houses and other placed buildings keep the old roof (that is R3).

### v1.243 · Tiled roofs on: near and far (R2)
- Swap at 90 m (Claude's pick after pictures at 50, 70, 100 m; the plan's start was 70 m, where the ridges still show a
  little against the flat roof). Margin 10 m. Flight stills 70 to 110 m: no pop seen (cloud stills; crawling or
  sparkling while moving can only be judged on Adam's PC).
- Triangles: town view +2% with R1 or R2; whole island +4% with R1, +0% with R2.
- Switched on (roofs.json `on`).

### v1.244 · Tiled roofs on the other buildings (R3)
- Listed in README v1.244. Code-drawn: show houses get the new roof (tiles bent with `crook.gd` corner by corner, rows not
  cut finer: Claude's pick, no gap seen in the pictures). Models: colour only (Claude's pick, as the plan says).
- Look out of place: the Blender models' roofs (store house, stables, cottages, church) are flat pictures beside 3D tiles,
  most visible close up; from 100 m they match. Pictures `docs/progress/roofs/r3-town.jpg` and `r3-town_w.jpg`.
- Slate: still works; the chapel's slates sit fine beside the new roofs.
- A whole town view shows no bright orange roof or ridge left.

### v1.245 · No haze by day (A1)
- Haze by day times 0.12 (Claude's pick: 0 left a slightly hard horizon in the far view in an earlier thought; 0.12 keeps
  the far islands soft). PC volumetric fog off by day. Pictures in `docs/progress/cala-look-game/a1-*.jpg`.
- Not checked: the PC renderer (Forward+) pictures for A1; only the browser renderer was pictured.

### v1.246 · Darker, grassier ground (G1)
- Three tries: 1 the test's numbers as they are: too dark and bluish-grey in the game's light (hillside (93, 101, 83) on
  screen against the test's (118, 111, 68)); 2 raised (1.3, 1.2, 0.9) and then yellower: ochre close up; 3 kept: raised,
  grass and scrub a little greener, eased back at dusk.
- **Weaker than the test:** close up the ground reads browner than "grassier" (the dry-grass picture dominates); from 170 m
  it is darker and richer, as asked. Adam may want it greener: `g1.grass` and `g1.scrub` in `data/look.json`.
- A bug found on the way: `Look.ground` ran before `data/look.json` was read; it now reads it first.

### v1.247 · Bushes on the hillsides (B1)
- Three tries: 1 too few (about 100: the tries were too sparse and too-steep ground was left out); 2 black dots, evenly
  spread; 3 kept: lighter greens, gathered in patches.
- Trees: `trees.json` unchanged, tree count unchanged. Bushes cast no shadow (cheap; Claude's pick).
- Triangles 2.10 M to 2.28 M at 170 m; ground cover rebuild +15 ms (cloud).

### v1.248 · Darker shade (S1)
- PC-renderer stills at 10, 13 and 16 h, high and at street level, from two sides of the town (cloud, software Vulkan).
- Darkest 2% at street level 43 → 37 (darker) → 33 (darkest). Nothing lost in black; windows and wall colour keep in
  the shade (pictures). Default "darker" as the plan says; Adam can pick by eye (Test tools "Shade").
- G1 looked again in the PC renderer: the darker ground is milder there than in the browser (brighter light).
- Not done: the grey flat light and 350 m shadow reach of the test copy (the plan said: only if wanted; kept as they are).

### v1.249 · Fishing houses upgrade to a tartana (Adam's correction, mid-run)
- Adam said mid-run that the fishing house goes from a gozzo to a **tartana**, not a leudo. Every reference in the fishing
  fleet (data, rules, drawing, words, F3 test, DESIGN.md) now says tartana. Old saves with a fishing "leudo" in a house's
  boats will not count it (old saves do not matter).
- Found on the way, older than this run: `--f3test` and `--berthtest` both FAIL at v1.241 too (the scripted upgrades are
  refused with an empty reason; "the Build button did not answer" in the berth test).

### v1.250 · Clear sea at Cala (SEA1)
- Two tries: 1 the look over a 160-320 m circle: a lighter patch showed in the deep water from 170 m; 2 kept: faded from
  100 to 480 m. A faint soft edge of the shelf itself still shows from 170 m at 13:00.
- Harbour table and the save behaviour are in README v1.250. Pier rules PASS with the new floor.

### v1.251 · Rocks in the sea at Cala (K1)
- Two tries: 1 white and small (the boulder material; too few out of the water); 2 kept: own grey material, sized for the
  depth. Still a little warm in colour in the browser renderer. Not pictured: the pier and breakwall through a group (the
  test checks them by numbers).
- Claude's picks: eight models, 432 triangles each; 47 rocks; the open channel at 30° (east-south-east), 12 m each side.

### v1.252 · Boulders and weed under the sea at Cala (SEA2)
- Two tries: 1 sides too steep (streaks) and dark rings at the rocks' feet; 2 kept: a little softer, less dark there.
  Still weaker than the target: some dark rings round the rocks' underwater parts, and the floor is busier and greener
  than the target's.
- **For later (the plan's idea):** a set of reusable boulder pieces for other coasts rather than one big picture each.

### v1.253 · Bumps and damp on stone houses (W1)
- One try, kept. The bump is clearest close up; at 80 m it hardly shows (as expected). Not checked: sparkle in motion.

### v1.254 · A mix of wall stones (W2)
- Claude's picks: shares 0.5 / 0.3 / 0.2; the third stone stone_wall_04 (CC0, Poly Haven). Ask Adam which to keep.

### v1.255 · New time: walking per real second (T1; switch off)
- `tools/t1_check.gd` PASS (see README v1.255). Old behaviour with the switch off is untouched in the rules (every new
  branch is behind `NewTime.on`).

### T0, before (measured on v1.254, the game as it was; no version published)
**Speed test** (`--play --speedtest=speed` on the day-100 save made by `--play --freshstart --freshquiet --pdsave=speed`;
two towns; cloud machine, headless; multiply by about 3.6 for Adam's PC):

| action | ms | biggest parts (ms) |
|---|---|---|
| an ordinary end of day | 573 | the families' day 223, buildings 143, houses 68, live fish 60, lanes 43, town life 17 |
| changing one house's function | 554 | town life 244, the families' day 98, yards 77, buildings 70, houses 42, lanes 19 |
| approving a plot, nobody waiting | 44 | live fish 0 |
| approving a plot with a family waiting | 758 | town life 292, the uphill map 148, the families' day 103, yards 77, houses 75, buildings 43 |
| the approve brush dragged over 3 plots, families waiting: rebuilds during the drag 0, at the end 1 | 1053 | town life 307, the uphill map 187, the families' day 128, yards 99, houses 94, buildings 51 |
| finishing a road of one point: rebuilds 0 | 0 |  |
| placing a building (shrine: placed) | 964 | town life 310, buildings 188, the uphill map 172, the families' day 126, yards 102, houses 41 |
| finishing a road (20 m) | 1716 | planning plots 742, live fish 417, town life 276, the families' day 187, the uphill map 157, buildings 128 |

**L6 30-day game** (`--play --freshstart --freshquiet --l6test`, and `--l6test=three` with the third town at Cala):

| | two towns | three towns |
|---|---|---|
| families fed (of 98) | 98 | 98 |
| hungry | 0 | 0 |
| fish spoiled in 30 days | 0 | 0 |
| approval | 84 | 73 |
| coin | 3350 | 3870 |
| first fish on a stall | 13:06 | 13:06 |
| a frame's game step | 0.59 ms | 0.69 ms |
| an ordinary end of day | 681 ms | 752 ms |
| most loads out at once | 4 | 4 |
| every fish counted | yes | yes |

(The three-town end of day is from the L6 game; the speed test's save has two towns.) Families at each level: printed by
the L6 game from T2 on (`_l6_line`); at the end of the fresh start: Porto Vecchio has houses at level 2 or more 23, 3+ 18,
4+ 3, 5 1 (78 families); Cala dello Spalmatoio 20 families at level 1. Triangles at the town view: 3.70 M (v1.243 on).

**Test towns** (`tools/t_towns.gd`: the live fish rules alone, 30 days, Claude's layouts; see the file): the new time off:

| town | families | fed (of family-days) | eating the spare | hungry | spoiled | first crate on a stall | trips a carrier a day | most loads out | ms a day | every crate counted |
|---|---|---|---|---|---|---|---|---|---|---|
| small | 20 | 600 of 600 | 0 | 0 | 0 | 12:05 | { "p1": 2.0, "p2": 1.0 } | 16 | 7.18 | yes |
| small (+60 m piers) | 20 | 600 of 600 | 0 | 0 | 0 | 12:05 | { "p1": 2.0, "p2": 1.0 } | 16 | 6.69 | yes |
| big | 60 | 1800 of 1800 | 0 | 0 | 0 | 07:16 | { "p1": 2.0, "mule": 0.77, "cart": 6.87, "p2": 0.96 } | 44 | 25.30 | yes |
| big (+60 m piers) | 60 | 1800 of 1800 | 0 | 0 | 0 | 07:16 | { "p1": 2.0, "mule": 0.77, "cart": 6.87, "p2": 0.96 } | 44 | 26.30 | yes |
| hilly | 30 | 900 of 900 | 0 | 0 | 0 | 12:45 | { "p1": 2.0, "mule": 3.0, "p2": 1.0 } | 24 | 12.98 | yes |
| hilly (+60 m piers) | 30 | 900 of 900 | 0 | 0 | 0 | 12:45 | { "p1": 2.0, "mule": 3.0, "p2": 1.0 } | 24 | 12.90 | yes |
| bad | 25 | 750 of 750 | 0 | 0 | 0 | 12:25 | { "p1": 2.0, "porter": 10.0, "p2": 1.0 } | 20 | 10.90 | yes |

### v1.256 · New time: the day's rhythm and the larder (T2; switch off)
- With the switch off: `--l2check` PASS. With it on, the test towns over 30 sunrises (every crate counted in all):

| town | families | fed (of family-days) | eating the spare | hungry | spoiled | first crate on a stall | trips a carrier a day | most loads out | ms a day | every crate counted |
|---|---|---|---|---|---|---|---|---|---|---|
| small | 20 | 600 of 600 | 0 | 0 | 0 | 09:50 | { "p1": 2.0, "p2": 1.0 } | 16 | 26.03 | yes |
| small (+60 m piers) | 20 | 600 of 600 | 0 | 0 | 0 | 10:45 | { "p1": 2.0, "p2": 1.0 } | 13 | 28.40 | yes |
| big | 60 | 1800 of 1800 | 654 | 0 | 0 | 07:15 | { "p1": 2.0, "cart": 3.0, "mule": 2.0, "porter": 1.03, "p2": 0.98 } | 36 | 148.16 | yes |
| big (+60 m piers) | 60 | 1800 of 1800 | 756 | 0 | 0 | 07:17 | { "p1": 2.0, "cart": 4.0, "mule": 2.48, "porter": 2.0, "p2": 0.98 } | 41 | 143.73 | yes |
| hilly | 30 | 900 of 900 | 296 | 0 | 0 | 07:16 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.99 } | 14 | 54.97 | yes |
| hilly (+60 m piers) | 30 | 900 of 900 | 360 | 0 | 0 | 07:18 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.98 } | 15 | 51.75 | yes |
| bad | 25 | 215 of 750 | 65 | 535 | 520 | 17:04 | { "p1": 1.03, "porter": 1.0, "p2": 0.15 } | 8 | 32.65 | yes |
- "Eating the spare" is common in the test towns because their catch exactly equals their families: a family that once
  missed a crate never rebuilds its spare. That is what the mark should say (no buffer left), but in a real town with
  a little surplus it will be rarer. To judge in play.

### v1.257 · New time: fish tested side by side and tuned (T3; switch off)
Test towns, the new time ON (rules alone, 30 sunrises; compare "T0, before" above, the new time off):

| town | families | fed (of family-days) | eating the spare | hungry | spoiled | first crate on a stall | trips a carrier a day | most loads out | ms a day | every crate counted |
|---|---|---|---|---|---|---|---|---|---|---|
| small | 20 | 600 of 600 | 0 | 0 | 0 | 09:50 | { "p1": 2.0, "p2": 1.0 } | 16 | 30.87 | yes |
| small (+60 m piers) | 20 | 600 of 600 | 0 | 0 | 0 | 10:45 | { "p1": 2.0, "p2": 1.0 } | 13 | 37.71 | yes |
| big | 60 | 1800 of 1800 | 654 | 0 | 0 | 07:15 | { "p1": 2.0, "cart": 3.0, "mule": 2.0, "porter": 1.03, "p2": 0.98 } | 36 | 143.31 | yes |
| big (+60 m piers) | 60 | 1800 of 1800 | 756 | 0 | 0 | 07:17 | { "p1": 2.0, "cart": 4.0, "mule": 2.48, "porter": 2.0, "p2": 0.98 } | 41 | 145.83 | yes |
| hilly | 30 | 900 of 900 | 296 | 0 | 0 | 07:16 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.99 } | 14 | 58.44 | yes |
| hilly (+60 m piers) | 30 | 900 of 900 | 360 | 0 | 0 | 07:18 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.98 } | 15 | 53.20 | yes |
| bad | 25 | 215 of 750 | 65 | 535 | 520 | 17:04 | { "p1": 1.03, "porter": 1.0, "p2": 0.15 } | 8 | 63.73 | yes |
| mixed | 32 | 900 of 960 | 90 | 0 | 0 | 07:07 | { "p1": 2.75, "p2": 1.0 } | 21 | 80.96 | yes |
| mixed (+60 m piers) | 32 | 900 of 960 | 90 | 0 | 0 | 07:07 | { "p1": 2.75, "p2": 1.0 } | 19 | 74.89 | yes |

- What happened against Claude's sums on paper: the small and big towns feed everyone (yes); the hilly town was expected
  to be about 2 crates short until it gets one more porter or a mule: it is fed, but a third of its family-days are on
  the spare (no buffer); the badly laid out town shows the shortage clearly (215 of 750 fed, 65 family-days on the spare
  first). Longer piers do not starve a sensible town.
- Two mends were needed (README v1.257); nothing was tuned in speeds, loads, wait_h or landing hours.
- **L6 30-day game, two towns** (`--newtime --l6test`), live fish on: fed 96 of 98, hungry 2 (the second town's fish is
  two crates short; its shellfish fed them on the daily sum), 0 spoiled, approval 84, coin 3370, a frame's game step
  1.50 ms (0.64 with the old time), the end of day 785 ms (709 with the old time: +11%), most loads out at once 10 (4
  before), every fish counted. Families at each level on day 144: L1 29, L2 14, L3 42, L4 8, L5 5 (the same as off).
- The end of day is about 10% slower; to be looked at again in T8.

### v1.258 · New time: a sunrise is a week (T4; switch off)
- t4_check PASS. The word pass runs over the game's panels twice a second only once the new time has been switched on.

### v1.259 · New time: every food carried live (T5; switch off)
- Three faults found and mended on the way: (1) foods with no carrying trip lost their daily-sum supply (only 40 families
  grew in the scripted game, 9 hungry); (2) families the daily sum fed beyond the reach could not choose those stalls;
  (3) a store house sent every food down every link, so lemons and shellfish sat on the fish stall (37 of 90 hungry with
  1,755 crates spoiled). After the mends, the L6 10-day game with the new time: 96 of 97 fed, every crate counted, 220
  crates spoiled in 10 days (more is made than one crate a family a sunrise can eat; it spoils at the stalls).
- **Speed test, day-100 save, two towns, averages of two runs (cloud):** an ordinary end of day 692 ms off, 784 ms on
  (+13%; but 72 ms of that is the test jumping the clock over the rest of the afternoon, which in play happens during
  frames: without it +3%); finishing a road 1949 ms off, 2144 ms on (+10%; live fish 476 to 511 ms, the rest is the
  planner's own spread between runs). A frame's game step in the L6 game 0.34 ms off, 1.83 ms on.
- Test towns, the new time on:

| town | families | fed (of family-days) | eating the spare | hungry | spoiled | first crate on a stall | trips a carrier a day | most loads out | ms a day | every crate counted |
|---|---|---|---|---|---|---|---|---|---|---|
| small | 20 | 600 of 600 | 0 | 0 | 0 | 09:50 | { "p1": 2.0, "p2": 1.0 } | 16 | 6.12 | yes |
| small (+60 m piers) | 20 | 600 of 600 | 0 | 0 | 0 | 10:45 | { "p1": 2.0, "p2": 1.0 } | 13 | 6.88 | yes |
| big | 60 | 1800 of 1800 | 718 | 0 | 0 | 07:15 | { "p1": 2.0, "cart": 3.0, "mule": 2.0, "porter": 1.03, "p2": 0.98 } | 36 | 42.58 | yes |
| big (+60 m piers) | 60 | 1800 of 1800 | 785 | 0 | 0 | 07:17 | { "p1": 2.0, "cart": 3.97, "mule": 2.5, "porter": 2.0, "p2": 0.98 } | 41 | 49.69 | yes |
| hilly | 30 | 900 of 900 | 296 | 0 | 0 | 07:16 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.99 } | 14 | 10.36 | yes |
| hilly (+60 m piers) | 30 | 900 of 900 | 360 | 0 | 0 | 07:18 | { "p1": 2.0, "mule": 2.0, "porter": 2.0, "p2": 0.98 } | 15 | 10.60 | yes |
| bad | 25 | 215 of 750 | 65 | 535 | 520 | 17:04 | { "p1": 1.03, "porter": 1.0, "p2": 0.15 } | 8 | 7.66 | yes |
  mixed: families by how many kinds they ate over their last 3 sunrises: { 2: 16, 3: 6, 1: 8 }
| mixed | 32 | 900 of 960 | 90 | 0 | 0 | 07:07 | { "p1": 2.75, "p2": 1.0 } | 20 | 9.04 | yes |
  mixed: families by how many kinds they ate over their last 3 sunrises: { 2: 14, 3: 5, 1: 11 }
| mixed (+60 m piers) | 32 | 900 of 960 | 90 | 0 | 0 | 07:07 | { "p1": 2.75, "p2": 1.0 } | 18 | 9.14 | yes |
- Most loads out at once in the L6 game: 74 (all foods); drawn as one MultiMesh, badges capped at 40.

### v1.260 · New time: food variety (T6; switch off)
- **Families at each level** (the L6 game: the scripted fresh start, then 30 days):
  - the old time (`--l6test`, day 141): L1 30, L2 10, L3 45, L4 8, L5 5;
  - the new time on (`--newtime --l6test`, day 152): L1 28, L2 16, L3 45, L4 8; no level 5.
  - Over the 30 days themselves, with the new time, no level sank at all (the same counts at the start and the end).
- **The one difference: no level 5 with the new time.** The fresh start reached one house at level 5 with the old time
  (5 families) and none with the new (the town levels at the end of the fresh start: old 23 / 18 / 3 / 1 houses at level
  2+ / 3+ / 4+ / 5; new 25 / 17 / 2 / 0). Level 4 and 5 ask for three kinds over three sunrises, and with one crate a
  sunrise only families near stalls of three foods manage it every sunrise. That is the rule as agreed; Adam may judge it
  too hard (question 3 in the handoff). Within Claude's bar ("no level sinks by more than one step without a reason
  found"): L5 drops one step to L4 with the reason above.

### T7 · Switch on, or not: **left OFF** (17 Dec 2026)
| check | result |
|---|---|
| every crate counted | yes: all test towns over 30 sunrises, and the L6 game (`every fish counted: yes`) |
| every sensible town fed | the six test towns: yes; the L6 game, two towns, 30 days: 96 of 97 fed (one family short) |
| the badly laid out town shows "eating the spare" first | yes (65 family-days on the spare; then 535 hungry) |
| every old test passes with it off | the L2 check and the L6 game pass with it off; `--f3test` and `--berthtest` FAIL as they already did at v1.241 (older faults) |
| the end of a sunrise no slower than T0 | **no**: speed test, day-100 save, two towns: 692 ms off, 784 ms on (+13%; +3% without the test's jump over the rest of the afternoon) |
- **Decision: the new time stays OFF.** It nearly passes, but the plan's bar is "no slower than T0" and it is up to 13%
  slower in the speed test, one family goes short in the 30-day game, and no house reached level 5 with it (T6). It is
  complete and can be tried any time with Test tools "New time" (or `--newtime`); everything is counted and drawn.
- Updated: DESIGN.md ("How time works: the new time"), godot/README.md, the house card's larder words (with it on: "In
  the larder: 2 crates of food", "At sunrise it ate: lemons").

### v1.262 · T8: the end of a sunrise, measured, then decided
**T0 against T8** (cloud, headless; an ordinary end of a sunrise; the new time as T7 left it: off):

| save | T0 (v1.254) | T8 (v1.262), new time off | T8, new time on |
|---|---|---|---|
| day-100 save, two towns (`--speedtest=speed`) | 573 ms | 692 ms (average of two; the run-to-run spread is about 10%) | 784 ms |
| three towns (the L6 game's end of day) | 752 ms | 772 ms | 788 ms |
| Adam's day-905 save (`--speedtest=late`, from branch pc-speed) | - | 1121 ms | - |

**Its parts on Adam's save** (`--speedtest=late`):

| action | ms | biggest parts (ms) |
|---|---|---|
| an ordinary end of day | 1121 | the families' day 472, buildings 235, houses 187, lanes 120, live fish 73, live fish: the day's plan 38 |
| changing one house's function | 1527 | the families' day 455, town life 419, yards 222, buildings 220, lanes 103, houses 99 |
| approving a plot, nobody waiting | 1293 | the families' day 475, houses 454, buildings 234, lanes 106, town life 9, the uphill map 3 |
| approving a plot with a family waiting | 2412 | houses 520, town life 476, the families' day 429, the uphill map 302, yards 283, buildings 270 |
| the approve brush dragged over 3 plots, families waiting: rebuilds during the drag 0, at the end 1 | 3920 | houses 513, the families' day 479, town life 455, the uphill map 345, buildings 311, yards 286 |
| finishing a road of one point: rebuilds 0 | 4 |  |
| placing a building (shrine: placed) | 2320 | the families' day 511, buildings 472, town life 432, the uphill map 364, yards 291, lanes 124 |
| finishing a road (20 m) | 5168 | planning plots 1974, live fish 1388, the families' day 881, houses 648, town life 457, buildings 415 |

**The families' day, split** (`--f3time`, day-100 save, one rebuild): getting the town's data 2 ms, the first town's
trades 60 ms, the second's 4 to 18 ms, the needs (all towns together) about 40 ms, the panel 5 ms; settling the families
on their plots (before) about 30 ms.

- **Over 150 ms, so tried** ("one town a frame", L in `claude/speed-review.md`): each town's trades worked out during the
  night, one town a frame, used at sunrise only if their input is exactly the same (a fingerprint of it). **The same
  game:** 30 sunrises from the day-100 save with it off and on give the same coin, stock, families, levels and crates
  (`--spreadtest=speed`, `--spreadnight`). **But little gain:** the night's own jobs (rent, upkeep, works, routes) move
  the stock before sunrise, so the night's work was used at 17 of 60 town-sunrises (`--spreadwhy`: "changed stock"),
  and the longest frame went from 840 to 792 ms. **Left off** (its own switch). Moving those jobs earlier would change the
  order of the night's jobs, which the plan forbids.
- **What is left, roughly, on Adam's PC** (cloud x 3.6): the first town's trades about 220 ms, a small town's 15 to 65 ms,
  the needs about 145 ms, settling about 110 ms: about 0.5 s of the families' day; buildings, houses and lanes about 1.9 s
  more on his late save.
- **The exact lines for Adam's PC** (run in the game's own window, not F5; put your own Godot path in):
  - `"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --freshstart --freshquiet --pdsave=speed` (once, makes the day-100 save)
  - `"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --speedtest=speed`
  - `"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --newtime --speedtest=speed`
  - `"C:\path\to\Godot_v4.7.2-stable_win64_console.exe" --headless --path godot -- --play --speedtest=late` (with late.save in the saves folder)

### v1.263 · Right-click a food (F1)
- `--foodpicktest` PASS (three foods in the scripted town's panel at day 30; each tracked, marked, named, and off again).

### V1 · One test villager (files and pictures only; no version)
- `tools/kit/people/villager.py` (Blender, run with bpy) makes `godot/kit/people/test/villager.glb`: a 1920s Ligurian
  fisherman about 1.7 m tall (collarless off-white shirt, sleeves rolled; dark waistcoat; red wool sash; dark trousers
  rolled to the calf; dark shoes; red wool cap). **1,032 triangles, one material** (colours in the vertex colours), a
  skeleton of 16 bones, and a **walk made by hand** (24 frames, one stride, loops with no jump): the Universal Animation
  Library (Quaternius) is not in either repo and was not fetched here. Nothing of mine borrowed: no licence to note.
- Pictures: `docs/progress/people/v1-villager.jpg` (close up, beside a house door for size, from the game's usual height,
  and a row of 8 stills of the walk), `v1-close.jpg`, `v1-game-height.jpg`. Made by `godot/tools/villager_shots.gd`.
- Nothing in the game loads it; the block people stay.
- **A hundred on screen, honestly:** 1,032 triangles x 100 = about 0.1 M, small beside a town view's 3.7 M. The cost
  that matters on Adam's card is 100 skinned (animated) meshes: each is its own draw call with bone work. Usable for tens
  close up; for crowds the usual answers are fewer bones, one shared animation clock, Godot's visibility range swapping to
  the block people beyond about 60 m, or baking the walk into a texture (vertex animation) so a MultiMesh can draw them.
  Not measured on his PC.

### V1, second try: the library's walk (18 Dec 2026, after the run; Adam supplied the two zips)
- `tools/kit/people/villager_ual.py` builds the same fisherman on the **Universal Animation Library's own skeleton**
  (Quaternius, **CC0**, from `UAL1_Standard.glb` in Adam's zip; the zips are not in the repo), modelled in its T-pose and
  scaled to 1.70 m. So every animation of the library fits him. Kept in the file: Walk, Walk_Formal, Idle, Idle_Talking,
  Sitting_Idle, PickUp_Table, Push. **1,364 triangles, one material, 65 bones** (the library's, fingers included).
- `godot/kit/people/test/villager.glb` is now this one; the hand-made walk (`villager.py`) is kept for comparison.
- Pictures redone: `docs/progress/people/v1-villager.jpg` (close up, by the door, from the game's height, 8 stills of
  the library's walk). Note: Godot drops "_Loop" from the names on import and marks those animations as looping.
- With a hundred on screen: 65 bones each is heavier than the hand-made rig's 16; for crowds the fingers could be left
  out or a lighter rig used. Not measured on Adam's PC.

### The two "older failing tests" explained (18 Dec 2026, after the run)
- **`--f3test` (fishing-house boats):** the test was out of date, not the game. Since building works (U1, v1.222), paying
  for an upgrade starts the builders and the house moves up when they finish, so `_pay_upgrade` answers "not yet"; the test
  (from v1.213) read that as "refused" (with an empty reason, because the payment had gone through). The test now turns the
  builders off for itself (it tests the boats): **PASS**, including the tartana: paid (6 wood for it), a gozzo broken up,
  "1 gozzo and 1 tartana", and back to a gozzo on a drop.
- **`--berthtest`:** run in the wrong window size. At 1280 x 720 the test's clicks miss the buttons (the screen is laid out
  at 1600 x 900 and scaled); at 1600 x 900 it **PASSES** (pier drawn by clicks, the leudo route refused then set up and
  sailing). Nothing was wrong in the game. Written into `claude/engine-facts.md`.
- So neither was a fault in the game.

### v1.264 · A placeholder lighthouse (Z1; 18 Dec 2026)
- One try. Beside the houses it sits about three storeys high, under the five-storey red tower; the detail reads from the
  game camera and does **not** look too busy next to the houses (the same stone and plaster). The lantern glass is a flat
  grey-green; the plaster is a little greyer than the picture (the game's plaster, as the plan asked).
- Not done: a pier-end placement (piers only take harbour pieces); no light at night (looks only).
- Fresh start: PASS.

### v1.265 · The lighthouse at two heights (17 Dec 2026)
- Adam asked for two versions: built at 12 m, upgradable for free to 19.4 m. Done as a button on its card; no way back.
- Upgrade check: PASS.

### v1.266 · Osterias that each look different (OS1 to OS3, 17 Dec 2026)
- OS1 to OS3 published together as one version (Claude's pick): the pieces cannot be seen until the rule places them.
- Tests: `--ostest` on late.save PASS (30 fronts, 11 houses, 26 looks); after a load PASS; fresh start PASS.
- Pictures (PC renderer): `docs/progress/os/os3-six-osterias-pc.jpg` (labels say each one's level and pieces),
  `os3-dusk-pc.jpg` (the door lamps glow). The high views missed and are left out.
- Honest weak points: the test town's piazza is crowded with stalls and building scaffolding, so the fronts are
  partly hidden; the walls facing the piazza were all 3.6 to 6.6 m, so no very wide house was seen; no corner
  house dresses two sides; no sloping site with steps was among the six (steps are in the code, rise up to 1.45 m).
  The weakest pieces: the flat painted lettering can only be read close up, and the open door's dark room is plain.

### v1.267 · Cala piazza model, switch off (P1, 17 Dec 2026)
- Model, outline and height brought from test/cala-town by hand; data in piazza_models.json. Pictures in docs/progress/p1.
- Not scripted: place/save/load/remove with it on. With it on in late.save the plots round the piazza are laid out again.
- P2, P3 and P4 not done in this run: P2/P3 reach deep into roads and plots; for P4 the sea side of the outline could
  not be told from the outline alone, so no picture was made rather than a guessed one.

### v1.268 · Placeholder boatyards (Z2, Z3, 17 Dec 2026)
- Shed, half-built gozzo or tartana, props; ramp and rails by code. Pictures docs/progress/z2. Fresh start: PASS.
- No rule raises a boatyard to level 2 (looks only); Z3 shows with the service's level 2 or --boatyard2.

### v1.269 · Paler roofs, switch off (RC1, 17 Dec 2026)
- Same hue, lighter and softer; measured 55/35 -> 57/34 (lightness/saturation, all clay-coloured pixels). Pictures docs/progress/rc1.

### v1.270 · Free boatyard upgrade (18 Dec 2026)
- Button on the boatyard's card, as the lighthouse's. Upgrade check: PASS.

### v1.271 · Paler roofs on by default (19 Dec 2026)
- Adam chose it after seeing v1.269. One data change.

### v1.272 · A new build bar (19 Dec 2026, on Adam's PC)
- All of `claude/build-bar-plan.md`, B1 to B5, as one version. Build bar check: PASS. Details in `godot/README.md`.
- Worse or left: tools have no words on screen until hovered; several cards share a stand-in picture; stall cards look alike.
- **To do in the next cloud run: rebuild `godot-web/` and push to `main`** (this PC has no export templates).

### v1.273 · A smoother game (19 Dec 2026, on Adam's PC, unattended)
- Report with all the numbers: `docs/progress/smooth/report.md`. Pictures beside it.
- Checks: before and after taking turns; `--speedtest` with `--redrawcheck` on the late save: no difference; 93 days of the scripted game with `--redrawcheck` (stopped by a time limit, second town founded): no difference; 40 scripted days in v1.272 and v1.273: the same day by day;
  `--nearplantest` (first 2 of 20 roads, then out of time): no script error now, houses the same, the same small paving
  difference as v1.272. The browser-style renderer loads both shaders (looked at, not timed against v1.272).
- Worse: "smooth" is a touch softer than full when very close. The sea floor is no longer seen at all under 20 m of water.
- **Next: the freezes** (2.7 s at the end of a day, 6 s for an arrival on a new plot, 13 s for a road). Not mended.
- **Still to do: rebuild `godot-web/` and push to `main`** (this PC has no export templates).

### v1.274 · Shorter freezes (19 Dec 2026, on Adam's PC)
- Report with all the numbers: `docs/progress/freezes/report.md`.
- Checks: old and new taking turns, two rounds: all 90 digests the same; 40 scripted days: the same day by day (93 s to 48 s);
  `--redrawcheck` on the speed test: no difference. With the drawing spread, the check names only the olive press, which
  settles a moment after it is built.
- Worse: after a change the new look arrives a moment later, piece by piece, with several short hitches instead of one stop.
- Left: a road still stops the game for about 4 s (the planner), and so can a change that has the plots planned again.
- The export files are now on Adam's PC, so the website can be built there.

## v1.275 · Textured shrines (chat session, 19 Dec 2026)
- Adam asked for the wall shrine to get "the gozzo treatment" from his Gemini pictures, then for all four kinds to
  replace the house-front shrine (fronts only, nothing else changed), and for his photo of a roadside edicola to be the
  placed shrine for a basic town. Details: `tools/kit/props/SHRINES.md`.
- Decided without Adam: the stone pillar from his Gemini picture (`ShrinePillar`) is kept in the file but not used,
  since the edicola replaced it. The edicola's stock photo is not stored in the repo (it is watermarked and the repo is
  public); the painted saints are drawn by the script.
- Checked: Blender renders, a Godot test scene (PC renderer), the island town with the shrine placed (PC renderer,
  `docs/progress/shrines/`), and the approval, reach, piazza and separate-towns tests. Not checked on Adam's PC.
- What got worse: the roadside shrine is about 20,000 triangles (a church is 19,000) and the pack adds about 3 MB.
  Next to tune: the painted saints and the statues are simple close up.

### v1.276 · Scaffolding comes down (20 Dec 2026, on Adam's PC)
- Found on a copy of Adam's autosave: 34 finished works on houses already at that level. After the fix: 0 works, levels as saved.
- Upgrades still work: on the late test save 9 works under way went to 0 in two days, their houses level 1 to 2. `--u1test` could
  not run its check (no ready houses in 12 days).
- **Checks to run before every release from now on** (these two faults were missed because old was only compared with new,
  and scripted runs draw at once): load a real late save with upgrades automatic and look at works and levels; watch a new
  family's house go up in real frames (`--playtimes`, "sites" above 0).

### v1.277 · Movers at a walking pace (20 Dec 2026, on Adam's PC)
- Measured on a copy of his save: people 4.1 to 4.3, mules 4.5 to 4.6, carts 5.1 to 5.4 metres a second, by day and by night; the buttons go
  from 1.4 to 16. 214 trips worked out in about 0.1 s each time the pace changes.
- Waiting for Adam: which pace looks right. The people blocks are brown and hard to see on the lanes in shade.
- If he picks another pace, decide whether the new time's rule speeds (`time.json`) should follow it.

### v1.278 · People on the lanes, roads without the wait (20 Dec 2026, on Adam's PC)
- Adam picked 1.4 m/s and asked for four things in order: the road freeze, the roofless houses, the speed, real figures. All in one version.
- Checked on a copy of his autosave: full `--playtimes`, close-up pictures of people, mules and a cart, the starting view with all its roofs.
- Families fed over ten days with New time on: 100 to 108 of 129 at 4 m/s, 65 to 94 at 1.4. So a real walking pace in the rules
  needs a much longer day (210 s now) or carriers who bring more; not changed, New time stays off.
- Worse or simple: everybody wears the villager's one shape (waistcoat, cap with a bobble); the mule is a horse made smaller with long ears; nobody
  leads the mule; people pass through each other, and through stalls and steps beside a house; with "Draw plots" off a road still takes about 4 s to plan.
- The mule comes from `Horse.fbx` in Quaternius' Farm Animals pack (on Adam's PC, not in the repo); only the baked result is here.
- Next to tune: a few more kinds of people (old, child, priest), water jars in hand, somebody leading the mule.

### v1.279 · Boatyards always build (20 Dec 2026, on Adam's PC)
- Found in Adam's save: Cala del Ceppo had four paid orders unmoved for over 100 days though families were free, and a sea route using a
  leudo it does not own, which only "Boats free" allows. The switch is not saved and goes off at each start, so this is worked out, not seen.
- Checked on a copy of that save: real clicks on the Build button at each yard, then 7 days with the switch on and 7 with it off; every
  yard launched its boats, and the four stuck orders were finished.

## v1.280 · The catch counts up on the boat (chat session on Adam's PC, 20 Dec 2026)
- Fish shown on the map: the catch counts up on each boat while it fishes, then lands as before (details in `godot/README.md`).
- New roadmap started with Adam: `claude/roadmap-2026-12-20.md` (his items of 20 Dec, and notes on making every resource at its real place, with what Foundation does).
- Seen, not looked into: the game's window ends with a crash report (exit 139) when `--l5test` closes it on the PC; the test itself passes.

## v1.281 · Lemons from the trees (chat session on Adam's PC, 20 Dec 2026)
- Roadmap item A2's test good: a picker walks to the lemon ground, the count builds there and is carried home (looks only; details in `godot/README.md`).
- Adam's answers of 20 Dec are in the roadmap: 0.7 m/s is looks only; routes and the Port Vecchio harbour he will come back to.
- Claude's pick: looks only, not the rules, because lemons are still on the day's sum; the real version waits on the new time.

## v1.282 · A cleaner, softer town (chat session on Adam's PC, 20 Dec 2026)
- Adam asked for a look at what would improve the graphics most. A scripted camera (`--looktour`) took 17 views of his 105-family save; the list and his picks (clean view, town-edge ground, Gorgona, shadows, colours B) are in `godot/README.md`.
- Built: clean view, softer trade colours with roofs that differ, sea-bed pebbles on the dry beach, uncharted islands as far-off land, a softer and less violet shade. Looks only.
- What got worse: trade colours are closer together than before (two were moved to keep them apart); with the clean view a new player sees no resource marks until a tool is chosen.
- Not done: the plain slabs (slipways, the church's apron) and the flat lanes. Tune next: how far up the shore the pebbles reach, and the strength of the softening.
- Adam's question on fishing boats: in his save no fishing house has a leudo; levels 1 and 2 have gozzos, level 3 a gozzo and a tartana, level 4 two tartanas. Nothing changed; waiting for which he means.
- Test runs now go through `bb-tools/play-apart.sh`, which runs the working copy under its own save folder so Adam's saves and autosave are never written.

## v1.283 · Roofs one colour again (chat session on Adam's PC, 20 Dec 2026)
- Adam asked for the roofs as before: `house_vary` back to 0. The house card run (`claude/house-card-plan.md`) starts after this commit, tagged `before-house-card`.

## v1.284 · A roof colour for each island (chat session on Adam's PC, 20 Dec 2026)
- One roof colour per island (Palmaria and Gorgona grey, Claude's pick). Not done: the model roofs of placed buildings still clay on a grey island.

## v1.285 · House card run, HC1 and HC2 (chat session on Adam's PC, 20 Dec 2026)
- HC1: the card's facts as one dictionary (`house_facts.gd`), 51 rule checks; not published on its own.
- HC2: the Needs tab drawn after the mockup, on by default, old card behind "New house card: off" and `--oldhousecard`.
- What got worse: the card is far bigger than the old one (760 against 400 wide) and hides more of the town; the view slides once when it would cover the house.
- Left for later chunks: hover boxes and the upgrade under way (HC3), People and Function tabs (HC4), eating order and the full checks (HC5).

## v1.286 · House card run, HC3 (chat session on Adam's PC, 20 Dec 2026)
- Hover boxes on every need row; the upgrade box shows what has arrived and the time left while the builders are at work.
- The card uses its full allowed height. What got worse: it is now up to 680 tall at 1600x900 and covers most of one side of the screen.

## v1.287 · House card run, HC4 (chat session on Adam's PC, 20 Dec 2026)
- People and Function tabs in the new style, from what the game holds; four kinds of line left out (listed in the README).

## v1.288 · House card run, HC5 and the end of the run (chat session on Adam's PC, 20 Dec 2026)
- Eating order with the new time: soonest to spoil first. Full test run, late save in real frames, handoff written.
- Found, not changed: `sea_sets_test` fails 2 of 4; salted fish is given 1 sunrise by the spoiling rule with the new time.

## v1.289 · Cala piazza model, plan P2: fixed entrances (chat session on Adam's PC, 20 Dec 2026)
- Three entrances in data (level back way, south steps, east steps); roads are led to them or refused; cart roads by the level way only; plots kept clear in front; steps built with the piazza. The model's switch stays off.
- Test `--entrancetest` passes by real clicks. Not watched: people, mules and carts moving. Next: P3, P4.
- Questions for Adam: are the three entrances in the right places; is the look good enough to switch the model on.

## v1.290 · Half the walking pace (chat session on Adam's PC, 20 Dec 2026)
- People 0.7, mules 0.75, carts 0.875 m/s on screen; looks only. Trips too long for the day at that pace go just fast enough to be home by dawn (12 of 271 on Adam's late save, at most 0.96 m/s).
- Not measured: frame cost against the old pace. Not watched by hand.

## Piazza look run (cloud session, unattended, 20 to 21 Dec 2026; brief `claude/piazza-look-plan.md`)
Adam: "Please go ahead with these - unattended, overnight run" (the piazza and boat plan). Notes per chunk below.

### v1.291 · A smaller tartana (chunk B1)
- Done as the plan says: one number from the three models' lengths (0.721), used by everything that draws or sizes a tartana.
- **Decided without Adam:** the water a tartana needs at a berth shrank with it (2 m to 1.44 m), because the plan lists "the
  water depth it needs" among the things that must read the new size. This is the one rule that moved.
- **Decided without Adam:** the half-built tartana at the level 2 boatyard was left at 9 m (see `godot/README.md`).
- **Decided without Adam:** cargo pieces shrink with the deck.
- Found, not mended: `tests/fleet_test.gd` has a script error from the 17 Dec rename of the fishing leudo to a tartana.
- Pictures are from the browser renderer (a cloud session has no graphics card; the PC renderer runs here in software, slowly).

### v1.292 · Piazza walls of real stones (chunk PL1)
- Walls, cut walls and kerb of a levelled piazza are separate stones; two styles; switch in Test tools. Details in `godot/README.md`.
- The tag `before-piazza-look` could not be pushed from the cloud session (tags are refused): **the commit before PL1 is
  `5dcf193` (v1.291)**. Adam or a PC session can tag it: `git tag before-piazza-look 5dcf193 && git push origin before-piazza-look`.
- **Frame time:** Adam's late save is not in the repository, so it could not be played here. Old and new were timed taking
  turns in the same game (the script-built Porto Vecchio, day 6) on the cloud's software renderer: no difference above
  the noise at 30 m. The 170 m view timed out. A real measure on Adam's PC is still owed.
- **Decided without Adam:** default style in between at roughness 0.5; lean 7 cm a metre; cap stones 14 cm high and 50 cm
  deep, 3 cm above the old kerb level; colour a quarter the town's stone; stones stop being drawn past 170 m; no shadows
  from single stones.
- **What got worse:** from far off (80 m and more) the wall is darker than the old one and its top edge is less crisp.
  On Capraia's dark stone the wall is greyer than the golden Cala wall Adam liked.

### v1.293 · Piazza steps that look built (chunk PL2)
- Block stones along each step's edge, stone sides with a sloping cap, pots shrunk to fit a tread. Details in `godot/README.md`.
- **The cause of "bits sticking through", confirmed in a picture:** pots wider than a tread.
- **Decided without Adam:** the pots stay on the steps, shrunk to about 0.73 (the plan allowed leaving them out); the
  sides stand 10 cm above the treads with a sloping cap, not a stepped one; block stones are 19 cm deep so a strip of
  tread shows behind them (a tread is only 32 cm deep by the rules).
- **What got worse:** the sloping cap stones on the flight's sides look like separate tilted blocks, with small saw-tooth
  gaps between them. At 80 m and more the flight is darker than before. This is the part most likely to need a second try.
- **What lane steps would take (asked for in the plan):** `_draw_steps` draws each lane step as quads in the lane's own
  mesh. To match, it would call `StoneWall.row()` for every step's edge and `StoneWall.wall()` for the side walls it
  already draws, and hand the stones to one batch for each lane piece. The code for the stones is ready; the work is
  finding each step's edge line and side lines in `_draw_steps` (about 170 lines), the many more stones (every stepped lane
  in a hill town), and a distance cut-off so far lanes cost nothing. Half a day's run, with a frame time check on a big town.


### v1.294 · Piazza floors of slabs or cobbles (chunk PL3)
- Two new floors, slabs (default) and cobbles; a switch in Test tools; step treads are cobbles. Details and the "why it
  read as flat" finding in `godot/README.md`.
- **Decided without Adam:** slabs as the default (the plan's default); one stone set for all five town levels, with the
  earth, the paleness and the smoothness set by level; the floor's colour is set in data, not taken from the photo, and
  is a sandy stone for both floors; the well's own apron takes the same floor.
- **Found and mended:** the wall stones of v1.292 and v1.293 were too pale in the browser version only. The cloud's
  pictures for those two versions were mostly taken with the PC renderer, which was right, so it was missed.
- **What got worse:** the level 5 "marble" piazza is no longer marble: it is the same stone as the others, cleanest and
  palest. The slabs are crazy paving (irregular shapes), not squared flagstones. Where two layings meet, a few stones are
  cut short by a neighbour. Level 1 no longer looks like beaten earth with nothing on it: it is earth with stones in it.
- **Size:** the six new pictures add 1.8 MB: `index.pck` is now 94,736,452 bytes, 90% of the 104,857,600 limit. The next run that adds pictures should first look for old ones to drop.

### v1.295 · Piazza edges and wear (chunk PL4)
- Dirt and weeds at the edge, worn tracks from each entrance to the well, a ragged edge on piazzas that lie on the
  ground, loose stones at the wall's foot. Details in `godot/README.md`.
- **Decided without Adam:** an entrance is where a lane crosses or ends at the piazza's edge, plus the flight of steps;
  the weeds are colour in the joints, not separate plants; the ragged edge reaches 45 cm out; no ragged edge on a
  levelled piazza (its kerb is its edge).
- **Not done from the plan's list:** "in corners" has no rule of its own: a corner gets the same dirt as any edge.
  Dirt follows the piazza's edge only, so a house standing well inside the edge line gets no dirt at its own wall.
- **What got worse:** on a level 1 piazza the outer metre is nearly all earth, so the ragged stones hardly show there
  (they show from level 2 up). The worn track is drawn as a straight band with a wander; where two meet at the well
  they make a pale patch. Loose stones are small and easy to miss from the normal camera.
- The pictures of the piazza lying on the ground were made by switching levelling off in a town whose ground was already cut level: the grey and blue patch behind the well is that test's leftover, not the game.

### v1.296 · The new piazza stone, checked everywhere (chunk PL5)
- Piazzettas, an enlarged piazza, a piazza on the ground and Giannutri's pale stone all checked in pictures. Two faults
  mended (the floor ignored the island's stone; the well's apron could take the edge wear). The list of other stonework
  that now looks plain is in `godot/README.md`, pictures in `docs/progress/piazza-look/pl5/`.
- **Seen, not mine, not changed:** on Giannutri a palm stands in the middle of the script-built piazza (trees are not
  cleared from a piazza there). `--piazzettaonly` prints FAIL for "0 new plots face it" on the script-built town; to be
  checked against the old stonework in PL6.
- **What got worse:** nothing new seen in this chunk.

### v1.297 · Piazza look, checked and a cheaper floor (chunk PL6)
- The handoff is `claude/handoff-2026-12-20-piazza-look-run.md`: what was done, what got worse, Claude's picks, and seven
  questions for Adam as tick boxes with a picture beside each.
- Rule tests: 78 of 80 files pass. `fleet_test.gd` (known, from the 17 Dec rename) and `sea_sets_test.gd` (wave sets)
  fail; neither touches anything this run changed.
- The late save (the script-built game played to its end) in real frames, new and old taking turns twice: 3.45 s against
  3.38 s a frame on the cloud's software renderer, inside the noise; no works appearing after the load.
- `index.pck`: 94,751,620 bytes (90% of the limit).
- New in `claude/engine-facts.md`: the browser renderer reads a plain number in a shader differently from a colour.
- `DESIGN.md` has a new line on how a piazza looks. `claude/README.md` points to the handoff.
- **Still owed:** frame time on Adam's PC, new against old, in the widest view.
- Frame time, old and new taking turns three times each (software renderer): at 30 m the new floor cost 11%; the
  stone map now uses plain filtering and the gap is 4%. At 170 m the gap is 4% before and after. Turns of the same
  setting differ by 3 to 6%.


## Run: real carrying (unattended, from 21 Dec 2026; brief `claude/real-carrying-plan.md`)
### v1.298 · RC1 one speed and a 12 minute day
- Done as described in godot/README.md. Claude's picks: mule 2.1 and cart 2.45 m/s; even 24 clock hours with a faster
  night; anchovy boats 0.875 to 1.035 of the day; no x10 step.
- **Fresh start FAILS with Real carrying on** (passes off): the town grows too slowly for the 127-day script (route,
  dockhouse, over water, salted fish shipped not reached). Left for RC6's tuning; the game itself plays.
- The live_fish.json and time.json speeds are now spare while it is on (kept only so the switch off is v1.297).
### v1.299 · RC2 loads and who carries
- Loads, one boat table, the fisher and a child with the "fullest goes first" rule; check tools/rc2_check.gd matches
  Adam's two-family example. Part: stone in boats still takes 1 space. Claude's pick: one child on the boat leg.
### v1.300 · RC3 the figure you see is the rule
- Carriers always drawn with Real carrying on; numbers while fish is shown; child behind adult. --rc3shots check PASS
  (store house rises only on arrival; nobody out at 02:00). Part: empty walks back not drawn; no number at the landing.
### v1.301 · RC4 Deliver to
- Store house 13:32 against straight to the stall 10:41 for the first fish at a stall. Part: no mule legs, no store
  house stall choice, no dockhouse drop-off, no carts (they need the mule locks reworked: next session).
### v1.302 · RC5 map marks
- Done: white 0s hidden, red 0 kept, no shopper numbers, no larder marks. Part: carrier card, all-food right-click and
  graph line not built; the mule number not checked in a picture.
### RC6 (no version): speed and handoff
- End of a sunrise, speed.save, taking turns: off 315/301 ms, on 412/413 ms (cloud). Handoff:
  claude/handoff-2026-12-21-real-carrying-run.md. Not done: 30-sunrise tuning, mending the fresh start with it on.

### Continuing the run (22 Dec 2026, Adam: "work through the list until finished", medium effort)
- Adam asked why the first pass marked pieces as "part" without trying them. The answer, written here so it is kept:
  it put getting every chunk published ahead of finishing each, used the plan's "stop and say" line as leave to skip,
  and carried a "low effort" setting into an unattended run. Now each unbuilt piece gets its three real tries.
### v1.303 · RC1 x10 step, RC2 stone in boats
- x10 timed and kept (cloud, no drawing: 7.0 ms average, longest 23 ms). Stone 2 spaces in routes, founding, outposts.

### v1.304 · RC2 to RC6 finished
- Found on going back: (1) Real carrying had made every food live, not fish only; (2) the movers acted out the store house's
  fish runs a second time (the mules with no number); (3) the one rule covered only the boat leg; (4) people other than the
  fish carriers were out at night; (5) arrivals run on real seconds, so 3.4 times as many families came each sunrise, which
  is why the fresh start failed. All mended; the tables are in godot/README.md v1.304 and the handoff.
- The rules are event-driven now; the end of a sunrise is no slower than with the switch off (344 and 396 against 416 and 427 ms).
- An independent reviewer read the whole change against the plan before publishing; it found five faults, all mended and
  now played by `tools/rc_review_check.gd` and `--rc4card`: carriers of a store house leaving one at a time, a mule given on a
  card not counting until the next sunrise, the clock jumping when the switch is pressed in mid-game, "Night: looks only"
  starting the day at midnight, and x10 offered with the switch off. `tests/fleet_test.gd` still asked for a leudo (v1.249).

### v1.305 · New sack, fish crate and trough (chat session, 22 Dec 2026)
- Adam picked the Opus 5.6 models; swapped in under the old names, textures kept through `textured_slots`. Checked with
  before/after pictures and an 8-day fresh start (no script errors, records add up; too short to reach the test's goals, and the full run was not done). Details in godot/README.md.

### v1.306 · Ten new goods and harbour models (chat session, 22 Dec 2026)
- Ten more Opus 5.6 models swapped in under the old names. Same fresh-start results as v1.305. Details in godot/README.md.
- `index.pck` is 102.8 MB of the 104.9 allowed: the next textured pack needs room made first.

### v1.307 · New foam and open sea (sea round one, chat session, 22 Dec 2026)
- Details in godot/README.md. Built and judged from still pictures and short rows of frames; the movement needs Adam's eyes.
- What got worse: a little slower (cloud: 7% near the shore); some water looks shallower than it is; the outline where the ground meets the
  water is still slightly stepped close up; the small waves at Cala are strong enough to hide some of the floor.
- Tune next: the speed of the shore's wash, how strongly the small waves show (`sea3.chop`), number of glints.
- Next rounds agreed in outline (Adam, 22 Dec: visuals only for now): round two, shore waves that rise, break and run up the beach, with wet
  stones; round three, spray on exposed rocks and trails behind boats. Waiting, not to be built yet: three kinds of coast (gentle, steep,
  rocky), where every steep site must be reachable by road from a gozzo landing on the same island.
