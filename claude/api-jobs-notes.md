# Notes of the jobs on branch `claude/api-jobs`

Jobs from `claude/plots-checks-and-cliffs-plan.md`, done one at a time without Adam. **All nine are out as v1.601 (31 Dec 2026)**, ticked in the plan.
Where a job below says "not published" or "the plan not ticked", that was so when it was written. The whole check of the nine together: `claude/handoff-2026-12-30-to-the-new-chat.md`.

**For the next job on this PC**
- Godot is in `C:\Adam\Games\Godot` (use the `..._console.exe` of 4.8). `godot/.godot` is filled now, so nothing has to be imported first.
- Set `APPDATA` to a folder of your own before every run, so that Adam's saves are never touched. `BorgoApiRuns\temp\goal2\g.sh` does
  that, and its folder has the save `goal2`: a scripted town of 53 families (`--qasave=goal2`). `BorgoApiRuns\temp\heathen1` has two more, of whole
  scripted games: `heathen` (94 families, no shrine or church) and `faith` (128 families, as Adam's games).
- The whole scripted game takes 7 to 13 minutes here, in a window of its own; two at once work.
- Running Godot here rewrites about 900 `.import` files (line endings, and a few settings of pictures). Do not commit them; put them back
  with `git checkout -- ':(glob)godot/**/*.import'`.

## TERR1 · terraces and stairs, done, 31 Dec 2026 (branch `claude/terraces1`, built on v1.601, `cbb5511b`; **out as v1.602, 31 Dec 2026**)

**What it does**
1. **Joins at stairs.** The wall's top stones stop where his stairs stand, and close again when the stairs go. A road or path that ends within 2.5 m of the foot or head of stairs is led to their first step, with its
   paving right up to it ("Joins the stairs."). One that only passes stays as drawn.
2. **LEVELS 1, 2, 4.** At a terrace wall a house takes its floor from its own side, not from a road below; its paving stops before the wall; a road goes round the end of the wall or is refused with the reason.
3. **Wall height 4.8 m**, the fourth, with its own button picture; stairs of up to 27 steps; flats up to 21 m deep.
4. **Stairs along the wall.** At a terrace, where the straight ones have no room, a click offers green stairs that run along the wall, left or right, with their price; the next click on them builds them. They look for room up to
   3.5 m to each side and have up to 34 steps. Neither side: it stays red and says why for each side.
5. **LEVELS 3 and sunk houses.** A filled gap on a terrace lies level with its flat. A house that sank into a terrace in an older version is lifted once.

**Why the left and right stairs did not come where it stays red:** a step could stand at most 3.2 m over the hill, measured at its outer edge, where the hill falls away. That was too little from a wall of 2.4 m on. And where the
wall bends towards the steps the game said "too deep"; now it says that the wall bends.

**Where:** `scripts/stair_joins.gd` (new), `stairs_tool.gd` (`_turned`, `sizes`), `stair_plan.gd` (`_other`, `_no_way`), `terrace_walls.gd` (`heads_of`), `terraces.gd` (`wall_between`), `plot_field.gd` (`_route_walls`),
`gap_ground.gd` (`_on_flat`), `house_floor.gd` (`sunk`). Numbers: `stairs.json` "join", "along_wall"; `terraces.json` "levels", heights, `most_deep`; `cliff_look.json` "under_stairs".

**Checked** (no window was opened on this PC; pictures and most of the scripted game ran on the GitHub machines)
- The 44 rule tests that this can reach: all pass, on the last commit. The other rule tests were not run: they are for the whole check tonight. The 14 plot stories: all pass.
- `tests/qa/terraces1.gd` (new), scripted game: joins with eight shapes at four spots, paths to the foot and head of every shape, the houses and roads of the LEVELS fault, real clicks on red and on green along a wall of 4.8 m,
  both sides taken, courts and a sunk house: 0 wrong. Along the walls of all four heights a click finds a place at every spot looked at (every 3 m).
- `stairs_terrace.gd` (every shape while the terrace is made higher or lower, saved and loaded), `terrace_height.gd`: 0 wrong. `own_stairs.gd` on the scripted town `goal2`: 0 wrong.
- `gaps.gd` on `goal2`: 2 wrong (no gap for lemons or vegetables in that town), and exactly the same 2 with the old code.
- Two checks were loosened: a path may end 15 cm further beside the middle of a step than first asked (20 cm at a post stair), and at a post stair turned by 19 degrees, because the wall beside the steps takes the room.
- Time on this PC: another height in the plan 30 ms (41 at most), the second click 81 ms, a click that looks for stairs along the wall 24 ms at most, a move of the mouse over an edge 2 to 4 ms.
- Pictures: `docs/progress/terr1-2026-12-31/` (cut off at the bottom: the way back from those machines is narrow).

**Not looked at:** his own saves; a flat of the full 21 m (the test hill gave 10 to 15 m) and its look; the frame rate on his graphics card.

**Published as v1.602 (31 Dec 2026)**
- The whole check of the joined copy: `claude/handoff-2026-12-30-to-the-new-chat.md`. **Failed at first and mended in the join:** the clean new game (TERR1 kept two lists of the old town's walls, which a later new town could have taken for its own; a new game forgets them now), and `fertility_test` (flats may be 21 m deep now, so gentle ground counts as terrace ground: at Giannutri's third spring 37 m where there was none, good for olives and not for vines; no spring lost vine ground, and the test measures with the old 14 m). After that the whole check ran again from the start.
- `godot/ui/terrace/top.svg.import` is in the repo now, like those of the other four wall buttons.
- TERR1 is **not ticked in the plan yet**: Adam asked to leave the plan and the next run sheet as they are, because another session was about to split the plan.

**Claude's picks, easy to change**
- Where stairs along the wall fit at the very spot, they mostly show green under the pointer already, without a click on red first. The look under the moving pointer is short, so it can still be red there; the click then finds them.
- A click takes the nearest spot with room, so the stairs may stand up to 3.5 m beside the pointer. Where neither plain side fits it may offer the kind that goes along the wall, turns and comes back.

**What got a little worse, or is not covered**
- Along a wall that bends, often only one side has room.
- Old paths in a town that is there already join the stairs only when they are drawn anew or stairs are built or changed beside them.
- The wall's top stones make room, and roads join, only when the stairs are finished (a minute), not while they are being built.
- Paving stops at terrace walls, not at natural drops.

**What Adam should try** (about 10 minutes)
1. Build a terrace with the fourth, highest button (4.8 m). Look at the wall and the wide flat.
2. Logistics, Stairs: point at its edge. Where it is red, click: green stairs along the wall, with a price. Click them.
3. Put stairs left and right of a spot, then click between them: it stays red and says why.
4. Draw a path that ends near the foot of the stairs, and one near their head.
5. Draw a road straight at the wall: it goes round the end or is refused.
6. Load Save 1 (Porto Vecchio): the sunk house should stand on the terrace. Fill a gap on that terrace.

## GOAL2 · done, 31 Dec 2026 (built on v1.600, `2e002771`)

**What it does**
- After the last goal the box at the top left says "Next level: Village" (two towns: "Porto Vecchio, next: Village"). Under it: diamonds
  for how high the town stands, then a picture with have / need for each thing still missing: families, houses at level 2+, 3+, 4+ or 5,
  the piazza's size, how much of its edge has houses, Portoro (a dark stone), and the building it asks for.
- A click on it opens the town's own panel. Pointing at it gives the panel's own lines. What holds the families up (GOAL1) stays under it.
- At Città it says "Città: the highest level" on the day the town gets there. From the next day: only what holds the families up; when
  nothing does, there is no box.

**Where:** `Towns.level_wants` is now the one source; the panel's red lines (`level_missing`) are its words. `GoalBox.level`,
`GoalRows._level`, `Towns.note_top`. Words, pictures and sizes: `godot/data/goal_box.json`, "level".

**Checked in Godot 4.8 on this PC**
- 21 rule tests that this change can reach: all pass (`goal_box_test` has new checks for every level). The other rule tests were not run
  to the end: 16 more had passed when the full run was stopped, because it takes about half an hour here and this is a small change.
- `tests/qa/goal_next.gd`, new, in a real window with real clicks (PC renderer, 1600 x 900), on a scripted town of 53 families: 0 wrong.
  Box and panel want the same, at four levels. The highest level is still right after saving and loading.
- Working out the next level takes about 0.04 ms.
- Picture: `docs/progress/goal2-2026-12-31/before-and-after.png`. The first two are the town as it was; for the other four its level was
  set by hand.

**Claude's picks, easy to change**
- "Says so once" = on that one day, until the next one begins.
- Only what is still missing is shown, not what is there already.
- "Every home is taken: draw more plots" comes back after the last goal while the next level asks for more families. GOAL1 had it silent
  then; without it the box would ask for families and not say how to get them.

**What got a little worse:** the box is one or two lines taller than the old "every goal reached". A missing chapel can show twice:
in the pictures, and below as "No chapel yet", where a click takes it in hand.

**What I would tune next:** a click on one picture (chapel, dock) could take that building in hand, not only open the panel.

**Left:** nothing of GOAL2 itself. Not looked at: his window of 1920 x 1061, and a real game played all the way to Città.

## HEATHEN1 · done, 31 Dec 2026 (built on GOAL2 above; `godot-v1` had nothing newer)

**What it does**
- New game, "Change": a new row, **Faith** or **HEATHENS!** (the shrine struck out). Faith unless chosen. As with the other rows, a changed one makes the game "My own". It is saved with the game and shown in the Menu.
- With HEATHENS! no family at any level asks for a shrine, chapel or church. The town levels Hamlet, Village and Parish do without them and ask for all the rest. Approval no longer counts them, neither for nor against.
- Faith is gone from the top bar, the cards of the houses and the town, the goal box and the hints. The four buildings can still be built, at the same price; their card says "As decoration".

**Where:** `GameStart.heathens`; `Households.asks` (the needs of a level in this game), `drops`, `for_looks`, `serves`; `Towns.level_wants`; `approval_facts`. Data: `game_start.json` row `faith`, `households.json` `heathens`,
`towns.json` landmarks marked `faith`. To start such a game by a flag: `--begin=faith:none`.

**Checked in Godot 4.8 on this PC**
- **With Faith nothing changed:** the whole scripted game, old code against new, gives the same 513 lines, down to every day's coin, goods and families, and passes.
- **HEATHENS!, the whole scripted game without shrine or church:** all 102 steps done, every mark reached, 94 families, houses up to level 4. **It still ends with FAIL, on one line:** for 6 days camp stone came in while the town held more than
  its limit of 60. See "Found on the way".
- **Borgo:** that town becomes a Borgo by the game's own count; with Faith put back the same town stays at the first level. **It had help:** the piazza's size was not counted and 3 pieces of Portoro were given to it, because the scripted
  game gets neither (the game with Faith does not reach Borgo either). A real game played all the way to Borgo was not done.
- `tests/qa/heathens.gd`, new, in a real window: top bar with its hovers, goal box, the town's panel and the cards of all 31 houses never say Faith, shrine, chapel or church; with Faith back the same search finds them. 0 wrong.
- `tests/qa/start_screen.gd` by real clicks, with the new row, saving and loading: passes. `tests/heathens_test.gd`, new: 34 checks.
- 73 rule tests that this can reach: 72 pass. `small_stable_test` fails ("it is in the Build menu's list"), and fails the same way without this job.
- Picture: `docs/progress/heathen1-2026-12-31/with-and-without.jpg`.

**Claude's picks, easy to change**
- A click on Calm, Normal or Hard after HEATHENS! puts Faith back, as it does with the other rows: choose the card first.
- In the Build menu the group is then called "Shrines and churches". The town level keeps its name "Parish".
- Bells and the summer feast still come with a chapel or church, if he builds one.

**What got a little worse:** the settings screen is one row taller under "Change" (it fits 1600 x 900). HEATHENS! is easier: 35 to 200 coin less to spend early on.

**What I would tune next:** another name for "Parish" among heathens.

**Found on the way, not touched**
- `small_stable_test` has been failing since before this job.
- In that one game Porto Vecchio's stone went from 56 to 107 on the day the limit of 60 was set, and camp stone was still added over the limit for 6 days. This job changes nothing there, but why it happens was not looked into.

**Left:** nothing of HEATHEN1 itself. Not looked at: his window of 1920 x 1061. Not timed; it only leaves things out.

## WINTER1 · done, 31 Dec 2026 (built on HEATHEN1 above; `godot-v1` had nothing newer than v1.600)

**What it does**
- The sun sets at **16:30 all winter** and at **19:30 all summer**. In spring and autumn it glides between the two, 36 minutes a week: 17:06, 17:42, 18:18, 18:54, and back. It was 18:00 all year.
- Only the light goes by it. Door lamps, windows, stars, gulls, crickets and cicadas follow it. Working hours, walking, spoiling and every other number stay with the clock.
- **Boats that wait for daylight (LH1)** wait from the real dusk on: earlier in winter, later in summer.
- **Test tools, Look: the button "Dusk"**: by season (it names today's sunset), as in winter, as in summer, always the same (as before). It works at once and is not kept for the next start. Start word: `--daylight=winter`.

**The two things the plan said to look at first**
- **Light sliders, F2 and the touches of the hour** (LIGHT1, LIGHT3): they go by the sun, not by the clock. The morning, noon and late light come when the sun stands where Adam set them. No number of his has changed. Two hints lost their clock time.
- **LIGHT2's map of light:** it reads the same hour of the light.

**Where:** `godot/scripts/day_length.gd` (`light`, `clock`, `window`, `dark_from`), numbers `godot/data/day_length.json`. `main.gd` has `light_h` beside `time_h`: the hour whose light there is. `LieOff.dark`, `TownWindow.hour_on`.

**Checked in Godot 4.8 on this PC**
- New rule test `day_length_test`: 89 checks. 46 more rule tests pass too: those chosen as most likely to be reached by this. One line of `town_window_test` was changed: a window chosen in the evening is now due when the light is the same. The other rule tests were not run.
- `tests/qa/day_length.gd`, new, in the town of 128 families (save `faith`):
  - by real clicks in a real window: the button's four states, with the game paused; nothing of the town changes;
  - a winter's and a summer's evening played: the lamps come on at 16:18 and 19:11, the windows one by one after them, the light never jumps, and people still carry after five;
  - 11 boats on routes: 9 wait in winter, 7 with the old dusk, 5 in summer, and it is always exactly those that would be home after dark. In the morning all are in;
  - the evening of lights on the water, in summer's third week: the lanterns are lit at sunset, the lights on the water still come in full dark.
- `tests/qa/light_sliders.gd`, with real mouse and keys: 156 checks, 0 wrong (its hours are now those of the light). `tests/qa/test_tools.gd --only=Dusk`: passes.
- `tests/qa/light_house.gd` in winter: two nights pass, one of them saved and loaded while the boats lie there (no jump, no two boats in each other, nobody in before first light). Its last two nights, with a lighthouse built, were cut off by the time limit of ten minutes.
- Picture: `docs/progress/winter1-2026-12-31/winter-before-summer.jpg`, the same view at four hours.

**Claude's picks, easy to change**
- **Mornings stay at 6:00 all year.** The plan speaks of getting dark, and the working day begins at 6:00: a dark winter morning would have them begin at night.
- Spring and autumn glide week by week. A new game begins in spring, so in its first week the sun sets at 17:06.
- People go to bed at the usual hour, so in summer the windows are lit for a shorter time.
- **The town's window** (one picture a season) is taken in the light it was chosen in, not at the same minute of the clock. Otherwise a view chosen late in a summer's day would be night in winter. `claude/one-window.md` is changed to say so.
- The town book's drawings are never made in the dark.

**What got a little worse:** in winter people work for an hour and a half in the dark, from 16:30 to 18:00. That is what "working hours stay" means, but one sees less of them. More boats wait outside in winter towns without a lighthouse.

**What I would tune next:** lanterns in the hands of those who carry after dark in winter.

**For the next job on this PC:** `pictures_test` fails while the `.import` files are as Godot rewrote them here; put them back first (above), then it passes. `save_safe_test` needs 3 minutes.

**Left:** nothing of WINTER1 itself. Not looked at: his window of 1920 x 1061. The cost was not timed: it is a few sums a picture, no new light and nothing new drawn. `docs/code-index.md` was not made anew (no Python here).

## FIT1 · done, 31 Dec 2026 (built on WINTER1 above; `godot-v1` had nothing newer than v1.600)

**What it does**
- **The wheel over an open panel stays with that panel.** It scrolls what is longer than its room and never zooms the world. Over the open world it zooms as before.
- **Nothing runs off the screen or lies under the tool bar.** The Menu is shorter (its buttons stand two or three to a row). The list "Cannot go on", the production list, a building's card and the Market page scroll when they are too long, and their buttons at the foot stay in sight. A long warning breaks into lines, and stands beside an open card, not on it.
- **The tool bar's buttons stay where they are** when a line of help comes: the help now grows upward.
- **The town's name in the top bar opens the town's own panel.** A second click closes it. The next town is the small arrow beside it; Tab stays.
- **The boats' numbers open the dock window.** More docks than one: the dock nearest to the view. No dock yet: as before.

**Where:** `godot/scripts/fit_scroll.gd` (new: a box that scrolls only when it must), `game_ui.gd` (`_fit_panels`, `foot`, `covered`, `takes_wheel`, `town_door`, `dock_door`), `orbit_camera.gd` (`over_panel`, asked before it zooms), `field_cards.gd` and `field_screens.gd` (the pop-up card). Number: `toast_width` in `godot/data/ui.json`. `DESIGN.md` ("The top bar") and `docs/guide/README.md` say it too.

**Checked in Godot 4.8 on this PC**
- New script `godot/tests/qa/panels.gd`, in the town of 128 families (save `faith`). It opens every panel, looks for words and buttons outside the window, cut off, or under another panel, and turns the wheel over each.
  - Before, at 1600 x 900: 210 looks, 264 kinds of faults.
  - Now, at 1600 x 900: 211 looks, 0 faults.
  - Now, at 1920 x 1061: 211 looks, 0 faults. (The 44 looks at the Menu and screens, at both sizes, were just before the last change, to the arrow beside the name.)
- The same script clicks the two doors: name, second click, arrow, and the numbers of both kinds of boat. All right.
- The old bar test (`_bar_test`) on the same save: the bar fits at four window sizes, and name, second click and arrow are right. It still ends with FAIL, for two reasons older than FIT1:
  - it compares the carriers of the whole day with the bar, which now shows who carries at this moment;
  - a real fault, see "Found on the way".
- The whole scripted game (114 days) in a window plays through with the new panels. Its verdict is FAIL because camp stone went over its limit of 60 on 2 days, which HEATHEN1 above had found too. The bar test at its end was cut off there: the graphics driver had no memory left. That is why it was run on the save.
- `tests/qa/new_game.gd`, the whole length: a new game after a full town leaves nothing behind (0 left over).
- Twelve rule tests that have to do with panels, the bar and the market pass. The other rule tests were not run.
- Cost: 0.01 to 0.02 thousandths of a second a picture.
- Picture: `docs/progress/fit1-2026-12-31/before-and-now.jpg`.

**Claude's picks, easy to change**
- The view stays where it is when the town's name or a boat's number is clicked.
- The town's own panel, opened from the top bar, stands at the left. With it open, the arrow shows the next town's panel.
- The dock window opens on its page Boats.
- While the Menu or the Graphics page is open, the line of help over the tool bar is gone, for room.
- The goal card and the sea map step aside when an open panel would lie on them.
- Warnings are at most 760 wide.

**What got a little worse:** the volume sliders no longer move with the wheel (it scrolls instead). The lower edge of the sign "Paused" touches the Menu. On the Market page 8 to 9 goods are in sight at 1600 x 900, and one scrolls for the rest.

**What I would tune next:** the sign "Paused" a little higher or away while the Menu is open.

**For the next job on this PC**
- `panels.gd` takes `--part=menus,cards,tools,doors`, `--only=<name>` and `--pics=all`. Two halves side by side take a few minutes; never more than two games at once here (2 GB each).
- A new `class_name` must be read in once: `godot --headless --path godot --import`. That rewrites the `.import` files; put them back before a commit.

**Found on the way, not touched (it was so in v1.600 too, by its code)**
- **A click on a line of "Cannot go on" can end far from the house it means.** The camera jumps to the house and its card opens at once. The card then pushes the view aside, but by where the camera stood before the jump. With the view far away before the click, the house ends off the screen (seen). From near by it should be a small error (not looked at). To mend: `_place_popup` in `game_ui.gd` should wait one picture after `WhyGo._jump` before it measures. This deserves a small job.

**Left:** nothing of FIT1 itself. `docs/code-index.md` was not made anew (no Python here).

## SAIL1 · done, 31 Dec 2026 (built on FIT1 above; `godot-v1` had nothing newer than v1.600)

**What it does**
- **A boat creeps until its sail is up.** Pushed off or under oars it makes about a quarter of its speed. As the sail opens it gathers way.
- **Before its harbour the sail comes in and the boat slows**, then creeps to its place.
- **Every trip leaves, arrives and lasts as before.** No route, hour, load or price changes. The time lost at the ends is made up under sail, so there a boat is somewhat faster than it was.
- Every kind with a sail does it: route boats, outpost boats, fishing tartane, voyages, the boat that explores, and the trading ship. The rowed fishing gozzi have no sail and are not touched.
- The sailing gozzo sets and rolls its sail too now. Before, it had full sail even in its berth.

**Where:** `godot/scripts/sail_pace.gd` (new: how far along its way a boat is, and when its sail opens and comes in, from one plan, so the two go together). Numbers: `godot/data/sea_speeds.json`, block `"sail"`. Used by `sailing.gd`, `sailing_boat.gd`, `outposts.gd`, `voyages.gd`, `chart.gd`, `lie_off.gd`, `sea_traffic.gd`, `field/field_boats.gd` and `field/field_routes.gd`. `DESIGN.md` and `docs/guide/README.md` say it too. `--oldsailpace` starts the game without SAIL1, to compare.

**Checked in Godot 4.8 on this PC**
- New script `godot/tests/qa/sail_pace.gd`: every leg of every boat through a whole day, in the town of 128 families (save `faith`). 0 faults. Legs in the morning half were compared with the old way: same hours, same length.

  | Boat, metres a second | Before the sail opens | At the most, now | At the most, before |
  |---|---|---|---|
  | Route gozzo | 0.8 | 3.0 | 2.7 |
  | Outpost tartana | 1.1 | 4.1 | not noted; it made 3.4 before its sail opened |
  | Fishing tartana | about 1.0 | 3.1 | 1.55 all the way |
  | Trading ship, leaving | 0.45 | 1.7 | 2.2 |

- New rule test `godot/tests/sail_pace_test.gd`, and 17 others that have to do with boats, pass. The other rule tests were not run.
- **Three older tests were changed**, because what they expected is no longer so: `sailing_test` (the sailing gozzo now sets its sail), `voyages_test` and `outposts_test` (at half time a boat is now "about half way", with a wider range).
- Sails and crews through a whole day at normal speed (`tests/qa/hoist.gd`): 0 faults.
- Saved while a tartana was setting its sail, then loaded: it went on from there.
- At 10 times speed, a whole day (`tests/qa/sailing.gd --qaspeed=fast`): 86 faults at 8 boats, all of one kind, see "Found on the way". The old way has 162 at 13 boats.
- Cost: moving every boat takes 3.35 thousandths of a second a picture against 3.30, less than the difference from run to run. Measured without a window, not on the graphics card; nothing new is drawn.
- Looked at in a real window: gozzo and tartana leaving, gozzo arriving, trading ship leaving. Picture: `docs/progress/sail1-2026-12-31/before-and-now.jpg`.

**Claude's picks, easy to change**
- A quarter of its speed before the sail opens (`slow`), and 0.42 once it is in (`in`), so that it does not crawl home.
- Under sail at most 1.38 times as fast as before on the same way, or the kind's own full speed if that is more (`faster`). That is why the fishing tartana can go twice as fast as before.
- On a short way a boat creeps less slowly, or not at all if there is no time for it.
- The trading ship comes into the picture at full speed with its sail up. The exploring boat goes round the island with its sail up.
- The sailing gozzo's yard stays up in the berth; only the sail is rolled up.

**What got a little worse**
- **In a crowded harbour some boats overlap for longer.** Moments when two boats go through each other (`tests/qa/meetings.gd`), old against now:
  - town with extra boats: 15 a day, now 10; but 68 seconds together in two days, now 87. The longest was 5.5 seconds, now 13.2 (a creeping outpost tartana and a gozzo).
  - with exploring and a new town as well: 11 a day, now 8.5; 284 seconds, now 299.
  - the town as it is: 3 a day now, the longest 4.6 seconds. The old way was not run there.
- At 10 times speed sail and speed do not go together exactly.

**What I would tune next:** creeping boats giving way to each other in the harbour. And a man at the oars in the sailing gozzo: it has nobody aboard, and that shows more now that it creeps.

**Found on the way, not touched (the old way has it too)**
- At 10 times speed some boats sail for a while with nobody aboard. The cause was not looked for.
- When the plan of a route changes while its boat is at sea, the boat can lie up to 14 m beside its new way, or jump some 9 m.

**For the next job on this PC:** `sail_pace.gd --follow=<boat>` takes pictures from beside one boat. Do not call a flag `--film`: the game has its own, and ends.

**Left:** nothing of SAIL1 itself. Not looked at: his window of 1920 x 1061. `docs/code-index.md` was not made anew (no Python here). Not published, `VERSION` not changed.

## IDLE1 · done, 31 Dec 2026 (built on SAIL1 above; `godot-v1` had nothing newer than v1.600)

**What it does**
- **Logistics (J) has a list of everybody who carries**: porters, mules, carts, boats. Each row: his picture, his load, from where to where; or why he stands still. Those who stand come first. Pointing at a row says more, a click goes there. The four pictures at the top show one kind only.
- **In the town a small picture stands over each one who stands**, only while the list is open. Never words, and nothing outside Logistics.
- **Under the list, eight bars:** crates left waiting at dusk, one bar a week.
- **"Carriers busy" is only said when all of them are out.** Else the game says why the free ones do not take it: kept for a building (the dockhouse too), steps in a cart's way, only mules may go there, or the building has mules of its own.
- **Dock window:** under each route its trips and crates of the last four weeks. "New route" has the number that lies here on every good, and a row "Short of" with what the other town lacks; a click on one of those takes it.
- **"Supplied by" and "Deliver to":** the pictures on the map stand still while the view does, and the rows on the card keep their places while one chooses. What was taken away stays in its place, faint, with a +.
- Who carries what has not changed.

**Where:** new `godot/scripts/carriers_now.gd` (who, and why), `cards/carrier_list.gd`, `cards/carrier_signs.gd`, `godot/data/logistics.json` (words, pictures, sizes). Changed: `carry_now.gd` (the reasons), `routes.gd` (`brought`, `lately`), `cards/dock_facts.gd`, `cards/dock_routes.gd`, `cards/store_card.gd`, `deliver_view.gd`, `real_carry.json`, `routes.json`, `cards.json`, `who_look.json`. `DESIGN.md` and the guide say it too.

**Checked in Godot 4.8 on this PC**
- **Who carries what is the same:** one day played by the old and the new version, in two towns' saves (128 and 94 families): all 682 and 462 loads the same, by the same carrier, at the same time; the stock at the end too.
- `godot/tests/qa/logistics.gd`, new. `DAY`: a whole day looked at every half hour, two saves, and one with 3 mules kept for the dockhouse: list and top bar have the same numbers, "busy" is never said with somebody free, looking changes nothing. `VIEW`, `DOCK`, `PICK`: real window, real clicks, all pass. `VIEW` at 1920 x 1061 too.
- Three days played: a stone route of 12 crates a day shows 3 trips and 36 crates.
- New rule test `carriers_now_test`, and 31 others that have to do with carrying, stores, routes, screens and saving, pass. The other rule tests were not run.
- `panels.gd` at 1600 x 900: menus, cards and tools, 0 faults. Logistics at 1920 x 1061 too.
- Older window tests: `store_card.gd` `MAP` and `dock_card.gd` `BEACH`, `STATES` pass. **Two fail, and fail the same way in the version before IDLE1:** `store_card.gd` `CARD` stops halfway in these saves ("CrewMore" is not there), and `dock_card.gd` `ROUTES` says "with none free + is grey". The rest of `CARD` was therefore not checked.
- Cost: a look at the list takes 5 ms, twice a second, only while it is open. (It was 26 at first; rows are now kept as long as they say the same.)
- Picture: `docs/progress/idle1-2026-12-31/before-and-now.jpg`. The two Logistics pictures are of two different saves. The trips and crates in the last one were set by hand.

**Claude's picks, easy to change**
- Those who stand for the same reason share a row (x3). For two crates only one porter "waits for a full load"; the others have "nothing to fetch".
- Porters who stand are shown at the homes of families without a trade, mules at their stable, carts at their shed. The dockhouse's own men have no row.
- An empty boat counts as a trip.
- "Too few carriers" and "Cannot go on" now count only what nobody came for. What waits for a full load, its own family or the morning is no longer in them. So these warnings come less often.
- The bars count all that was left at dusk, those waiting for a full load too.
- The ramp tool is still in hand at once when Logistics opens, as before.

**What got a little worse**
- The list covers the goal box and the left part of the town while Logistics is open. Its button hides it.
- In a big town the list is long (35 to 42 rows with 128 families) and has to be scrolled.
- The rows of the routes have a third line, so they are fuller.

**What I would tune next:** the many "Coming back" rows could share one. And "Short of" could say how much a route would have to bring.

**Found on the way, not touched**
- `gulls.gd` line 253 can stop with a script error when a flock's home has gone (`flocks[b.home]`, seen once: save `sailmid`, played fast without a window). Gulls are not part of IDLE1; the line is from v1.577.

**For the next job on this PC**
- `python` works here now. `tools/run/code_index.py` counts Windows line ends too, so every size in `docs/code-index.md` changes; it was not committed.
- A box that opens on pointing (`CardKit.hover`) is stretched when its card is itself a container. Give the card's `hover_host` a plain sheet instead, as `carrier_list.gd` does. A test that only asks whether the box is there does not see it.

**Left:** nothing of IDLE1 itself. Not published, `VERSION` not changed, the plan not ticked.

## PLOT1 · done, 31 Dec 2026 (built on IDLE1 above; the newest `godot-v1`, notes only since v1.600, is merged in)

**What it does**
- **The Plots tool has two small pictures, left of Undo: several houses (as before), or one house.**
- **One house: four clicks.** From the second corner on, the house that will be built stands there and follows the pointer: first the outline, a moment later a plain shape, and the real house as soon as the pointer rests. Its size is beside the pointer.
- **Red when no house fits, with a few words:** too small, too narrow, not deep enough, front too short, corner too sharp, its sides cross, something in the way, too steep, the lane climbs too much, too close to the sea, a planted terrace, too far from water.
- **Pulling a corner of a finished plot shows the same.** Let go where no house fits, and the plot goes back to what it was.
- **R and T** turn it to another front, **Enter** takes the house as it is shown. Hammer, bin, undo and saving are those of every drawn plot.
- What is shown and what is built come from the same search.

**Where:** new `godot/scripts/single_plot.gd` (which house fits), `single_plot_tool.gd` (clicks, what is seen), `godot/data/single_plot.json` (sizes, words, colours). Changed: `plot_draw.gd`, `field_plots.gd`, `field_drawing.gd`, `field_screens.gd`, `field_harbour.gd`, `plot_field.gd`, `game_ui.gd`, `new_game.gd`, `goal_box.gd` and `goal_box.json` ("Click the last corner"). For speed: `plots.gd`, `play.gd`. `DESIGN.md` and the guide say it too.

**Checked in Godot 4.8 on this PC**
- `godot/tests/qa/one_plot.gd`, new, with real clicks and keys. `FIT` draws fifteen odd shapes. **On the island's slopes 10 got a house, on the flat test ground (`--hill`) 14.** Every one was planned exactly as shown. The others found no free place in the test town.
- **Built and lived in:** 7 and 11 of them stand as they were shown: walls, height, roof, doors, windows, colours. The other 6 had no lane, so the hammer skips them. One difference is let through and printed: windows or doors at the foot of a wall, when another plot was drawn beside it later.
- `SAVE`: saved, loaded, picked up, pulled, undone; a shape of several houses beside it; a new game. All pass.
- **Late town (`faith`, 128 families), real window, one plot:** a picture takes 38 ms at rest and half of them under 48 while pulling, the longest 88. Letting go takes one picture of 114 ms. Without a window: letting go took 194 ms at first, now 110. Only one free place was found in that town, so this is one plot.
- **Planning all plots anew: 60 to 76 ms before, 34 to 41 now.** This helps every change to plots. The plan is the same to the last number in two towns' saves, also with a lane taken away.
- All 14 plot stories (`stories.gd`) pass. Rule tests: a new `single_plot_test` (1,000 odd outlines) and seven others on plots, floors and goals pass. `panels.gd` for the tools: 0 faults.
- **Not run:** `save_safe_test` was stopped after two minutes without a result (saving was not touched), the other rule tests, `fresh_start`, and the window of 1920 x 1061.
- Picture: `docs/progress/plot1-2026-12-31/one-plot.jpg`.

**Claude's picks, easy to change**
- The largest house is 9.6 m wide and 12 m deep. In a larger plot it stands at the first corner clicked, and the rest stays free.
- No tick button: the fourth click or Enter plans it.
- The house is shown as on its first day: two storeys, bare stone, as well off as the nearest house of level 1. It changes later with its family, as every house does.
- A new game and a loaded one begin with "several houses".
- With only one house planned, the small hammer and bin on the house are not shown; the large ones do the same.

**What got a little worse**
- The row over the tool bar is a little wider.
- R also tilts the camera, as it does for a placed building.
- The very first house shown after starting the game takes 60 to 130 ms.

**What I would tune next:** letting go of a corner, by planning only the plots round it instead of all. And R without the camera.

**Found on the way**
- Mended: with ten shapes planned, their outlines took some 70 ms at every move of the pointer (worked out from one shape at 7 ms). They are remembered now, for shapes of several houses too.
- A planned house that touches the free strip round a well or building is taken off the plan without a word (`_keep_clear`). The new tool keeps out of that strip. Whether a shape of several houses can still lose one that way was not looked at.

**For the next job on this PC**
- The island has no flat ground. For a test on flat ground start with `--hill`.
- A second row over the tool bar covers the round buttons beside a shape: put new buttons in the row that is there.

**Left:** nothing of PLOT1 itself. Not published, `VERSION` not changed, the plan not ticked.

## NUM1 · done, 31 Dec 2026 (built on PLOT1 above; `godot-v1` had nothing newer than notes)

**What it does**
- **"Wanted" is the same number in the Production list, the chain and the top bar.** It is what was taken in the week (families, workshops, building, sent away) and what those who went without would have taken. In one test town the chain said 28 clothing where the list said 42; both say 42 now. Point at the bars and it says who wanted it.
- **Red means families go without.** Three signs in the list: a red triangle (too little is made), a red crate (enough is there, but it does not reach them: "Does not reach 15 families", and never "Add 2 potter families"), an amber triangle (nobody goes without, but makers stand idle or none is left).
- **A day that is not over is not "nothing made".** What lies in store is looked up again every hour. Before the first sunrise the list says "The first day is not over yet".
- **"There are enough makers" is gone.** Instead it says what holds it up: new makers have begun, they stand idle and why, they had rested, less was made than could be, too little came in. "Nobody makes it here" no longer stands there while makers are idle, or over flour from the mill.
- **"Change work":** in the corner of each picture how many work at it, and in gold how many more the town could use. Pointing at it: "One family: 10 pottery and 2 tiles a week, from 1 clay. Here: 3. The town could use 1 more." A grey one says why it is grey, and the rest too.
- **After a change a small clock says when it shows:** "3 new families: shows at the next sunrise", on the Production screen, in the chain and on the house's own card. Measured: who gathers, digs or fishes shows at the next sunrise; who works a material up (pots, clothing, furniture) one later.
- **A crop on the wrong ground:** the terrace's card, the house's reason and the goal box say that it does not grow there, and which crop would. Never "make the wall longer". The card counts free ground on all of the flat, so one lane no longer "stands on most of it".

**Where:** new `godot/scripts/cards/prod_work.gd` (who has begun, who is idle, what a family makes, how many more). `ProdFacts.want` is the one source of "Wanted". Changed: `prod_facts.gd`, `fix_facts.gd`, `production_ui.gd`, `prod_chart.gd`, `card_kit.gd`, `home_card.gd`, `chain.gd`, `chain_ui.gd`, `game_ui.gd`, `field_cards.gd`, `field_screens.gd`, `terraces.gd`, `terrace_tool.gd`, `trades.gd` (words only). Words: `cards.json`, `ui.json`, `terraces.json`, `trades.json`, `records.json`. `DESIGN.md` says it too; the guide names none of it.

**Checked in Godot 4.8 on this PC**
- **Nothing made, eaten or carried changes:** the old and the new version played three weeks of the same town (`goal2`, 53 families). Every number of the records, the stock, the coin and the families is the same.
- New `godot/tests/qa/one_wanted.gd`. `TABLE`: list, chain and top bar agree for every good in three towns (53, 94 and 128 families). `MARKS`: the three signs and the first day, with made-up weeks. `WORK`: "Change work" with a real pointer on every trade, then a change and its small clock. `WHEN`: eight trades changed, four in the morning and four in the afternoon, played on for three weeks: the clock is right for each and goes when it should. All pass.
- `terrace_crops_test` has a new check: 25 walls on wrong ground.
- 38 rule tests on production, the chain, the top bar, food, stock, trades, terraces, goals and boats pass. Four of them were brought up to date with the new numbers and words, or got new checks.
- `production_card.gd`: on the save `faith` two parts fail (`STATES`, `SAVE`), with the same words before this job. It was written for a save `late` that is not on this PC.
- `house_card.gd` (OPEN, TALL, NEEDS, WORK, STATES): one check fails ("the town's timber is low"), the same before this job; the rest passes.
- `why_small.gd` stops with an error, the same before this job.
- `panels.gd`: 211 looks, 0 faults.
- The goal box's new line about wrong ground was not looked at in the game, only its rule was tested.
- Looked at in a real window, 1600 x 900 and 1920 x 1061. Picture: `docs/progress/num1-2026-12-31/before-after.jpg`.
- **Speed (128 families):** "Change work" opens in 47 ms without a window; the box without its new numbers takes about 15. The chain takes 5 ms.
- **Not run:** the other rule tests, `fresh_start`, the plot stories and `redraw_check` (no plots, houses or lanes were touched). The baker's clock was not measured: neither town had flour to spare. It follows the potter's rule.

**Claude's picks, easy to change**
- The chain opens on the last week alone (it was the average of seven), so that it says the same as the list. Its buttons say 1, 7 and 30 weeks (it said "Week", "Week", "Month"), and its numbers "/ week".
- "All food" leaves out fish that is salted: counted twice, it jumped between 125 and 181 from week to week.
- "Could use N more" goes by the last week, less those who have just begun. For food any food counts.
- The chain still leaves the fishers' own meals out of "made" (an older decision), so it shows less fish made than the list. "Wanted" has them in both.

**What got a little worse**
- The box "Change work" is taller, for up to five lines of words, and opens some 30 ms later.
- "Wanted" can be larger than the number of families in need: families buy a good they do not need yet, and workshops take some.

**What I would tune next:** the chain screen still has its old look beside the new Production screen. And "The town could use 14 more" woodcutters is honest, but the better advice is woods nearer by: one family there warms only four.

**Found on the way**
- The house card's own reasons (`first_cause.gd`) were left as they are: they count only families that need a good, which is right for one house.
- `docs/code-index.md` was not made again, as in the jobs above.

**Left:** nothing of NUM1 itself. Not published, `VERSION` not changed, the plan not ticked.

## GOAT1 · done, 31 Dec 2026 (built on NUM1 above, with `claude/parked-goat1` merged in; `godot-v1` had nothing newer)

**What it does**
- **A goat pen is the fourth building on four corners.** The hill stays as it is: a pen may lie where the chapel, the store house and the cottage say "Too steep". A dry-stone wall follows the slope. Inside: a gate, a low shed on a small level floor, a trough, hay, rocks.
- **One goat for about every 40 m², 3 to 12.** They graze, walk, climb a rock or put only their front feet on it, lie down at noon and spend the night in the shed. In a pause they stand still.
- **A house within 70 m can be a cheesemaker's.** One family to a pen, a crate each sunrise for every four goats. Cheese is sold at the bread stall, never spoils, does as the delicacy of level 4, and the trading ship pays 1 coin.
- **The look, nearer to Adam's sheet:** four coats mixed in every herd (brown with dark legs and back, grey, cream, brown with white patches); a shed of rough honey stone with a slate roof; a gate of upright slats; a trough of one worn stone; one plain heap of hay; a crate of six pale round cheeses. No kids.
- **The gate swings open** when the cheesemaker walks through, and shuts again.
- **No bush or tree in a pen,** only short grass.
- **A click anywhere in a pen opens its card:** how many goats, who works it, how much cheese a week.
- When every pen near has its family, the reason says "The cheesemaker has no free goat pen near".

**Where:** rules `godot/scripts/goats.gd`, `goat_herd.gd`, `own_plot.gd` (`_pen`); drawing `goats_view.gd`, `shaders/goat.gdshader`; card `field/field_cards.gd` (`goat_lines`), the click `plot_field.gd`; plants `ground_cover.gd`, `island_trees.gd`, `gap_plants.gd`. Numbers `data/goats.json`, `own_plots.json` (`goat_pen`), `trades.json` (`cheesemaker`). Models `tools/kit/props/buildings11.py`. `DESIGN.md` says it too. The guide names none of it.

**Checked in Godot 4.8 on this PC**
- *A pen on ground the other three refuse:* yes, 3 of 200 steep places looked at were too steep for the others, and a pen was built there.
- *A family makes cheese and the town eats it:* yes, in `faith` (128 families) 7 goats gave 2 crates a day for the stall, eaten 6 times in 3 days by 6 families.
- *No goat leaves the pen or stands in a wall:* none in 224 plans over an afternoon and evening, nor in the built pens over 18 hours. The first try had faults here; see "Mended" below.
- *All is there after loading:* yes, three pens with walls, gates, goats, cards and the cheesemaker.
- *The fresh start passes:* yes (117 days). It builds no pen itself.
- All 14 plot stories pass. `redraw_check` on a town with three pens: 36 changes, 0 faults.
- 57 rule tests pass. Three were brought up to date: nine foods, the map's cheese icon, and the cheesemaker as a "quiet" maker beside the fisher. `pictures_test` passes once the `.import` files are put back (see the top).
- **Twelve goats on this PC (GTX 1050 Ti, 1600 x 900):** 0.4 ms a picture more on the graphics card from near (16.5 to 16.9), 0.2 from 60 m, and 0.5 ms of movement.
- Picture: `docs/progress/goat1-2026-12-31/pen.jpg`. There is none of the parked version to compare with.

**Mended on the way (faults of the parked version)**
- On a plot whose edge has a short jog the gate could stand sideways, with its inside outside the pen. Now such a place is passed over, or the tool says "No room for a gate."
- A gate could stand at a drop of more than a metre.
- A pen cut in two by a bank or rock could leave goats on the wrong side at night. They now live on the side that leads to the shed. In 4 of 224 plans the hill is cut up so much that some goats (11 of 1,495) were still outside at ten in the evening.
- Setting up a herd could take 313 ms at once, a visible stop. It takes 10 to 65 now.

**Claude's picks, easy to change**
- Shares of the coats: 45, 20, 15 and 20 of a hundred (`goats.json`, `look.often`).
- The gate opens at 1.9 m, for walkers only.

**What got a little worse**
- Setting up a herd still takes up to 65 ms, once for each pen after loading or building.
- Some plots that were taken before are refused for want of a place for the gate.

**What I would tune next**
- A small pen feeds little more than its own family. If cheese should matter sooner, give a crate for every three goats (`goats_a_crate`).
- The cheesemaker's icon still shows the older tray, not the new crate.

**Found on the way**
- `own_plots.gd --tries=150 --lanes=2`: one chapel plot has a step of 0.53 m on the way in from its gate. The chapel's plan was not touched by this job.
- Pesto (a part of VEG1) waited for GOAT1. It can be built now; it was not asked for here.

**For the next job on this PC:** `BorgoApiRuns\temp\goat1` has `g.sh`, `t.sh` (rule tests, some at a time) and saves: `goatfaith` (128 families, three pens, cheesemakers) and `pens` (empty country, three steep pens). Adam's sheet is in the private repo only; do not copy it here. `claude/parked-2026-12-30/readme-goat1.md` can serve for the README, but it still says six coats and a tiled roof.

**Left:** nothing of GOAT1 itself. Not published, `VERSION` not changed, the plan not ticked.
