# The old switches: what each one brings back, and which can go

Chunk F4 of `claude/plots-checks-and-cliffs-plan.md`, 23 December 2026. Read from the game at v1.346.
**Brought up to date on 25 December 2026.** On 24 December you said yes to groups A to K. **They are gone**, one group in one version: K in v1.373, J in v1.374, I in v1.380, E in v1.384, B in v1.385, D in v1.386, G in v1.387, C in v1.388, F in v1.389, A in v1.390, H in v1.391.
Everything looks and plays as it did; only the old ways, their buttons, start flags, data lines and help texts went. L to Q and "Should stay" are as they were.
**On 26 December you ticked L and Q as well.** Both have gone. M, N, O and P are as they were: you did not tick them.

## In short

When something in the game changed, the old way often stayed behind a switch, so that you could compare. There were 224 of these switches on 23 December. **127 of them could go and went by 25 December; 11 more (L and Q) went on 26 December.** 45 are in doubt and 41 should stay.

**What it came to.** 5,083 lines went and 1,475 came in; most of the new ones are old lines moved one step to the left, now that nothing asks which way is on. "Pots by rule" (H) had gone before, in v1.355. Your yes to group C also answered three older questions: the piazza's new shape, lanes that meet a piazza at its corners, and no lanes over cliffs all stay for good.

On 15 December you said: "We have a lot of toggles now. I think a lot of them can be removed." The list for you to tick from that day (in the handoff of 15 December) has no ticks in it yet. **This page takes its place**, so you can leave that one. Where the two differ, point 10 of "What I decided" says why.

| | Switches | Lines of code that would go |
|---|---|---|
| **Can go**: groups A to J | 108 | about 2,500 |
| **Do nothing any more**: group K | 19 | about 40 |
| **Gone on 26 December**: group L | 5 | 590 went, 51 came in |
| **Gone on 26 December**: group Q | 6 | 4,576 went, 819 came in |
| **In doubt**: groups M to P, one question for each group | 45 | about 700 if all of them go |
| **Should stay** | 41 | none |
| **All** | **224** | |

**What is left to answer:** groups M to P, further down. Write the letters that may go. Each group can go without the others. Nothing is lost for good: the old ways stay in the history of the project, and a session can bring one back.

**Speed: the same.** Timed on 25 December on one quiet machine without a graphics card, v1.372 (before the first group) and v1.391 (after the last) in turns, six times each, your late town: a redraw of the whole
town took 384 ms before and 387 ms after, a frame without drawing 6.8 ms both times. (Six other chunks went out in between, D4 to D8, G7, U2 and U3 among them, so the two numbers hold them too.) Those are not your PC's times.

**What you gained:** less code to search through, and fewer places where an old way breaks a new one. The Test tools panel is shorter: 46 of the 124 switches it had are gone.

| Group | What it is | Switches | Lines | What you could no longer compare |
|---|---|---|---|---|
| **A** (gone in v1.390) | People, poorest houses and mooring: decided on 23 December | 7 | about 420 | The town's people, mules and carts, its poorest houses and its moored boats as they were before the last run. |
| **B** (gone in v1.385) | Paving and stalls | 7 | about 380 | Paving and stalls as they were between v1.88 and v1.188. |
| **C** (gone in v1.388) | Lanes, piazzas and where houses go | 18 | about 80 | Where plots and lanes went before each change. Today's rules stay as they are. |
| **D** (gone in v1.386) | Boats and harbour | 10 | about 130 | The harbour as it was before v1.181, and the second ship at its first size. |
| **E** (gone in v1.384) | Cards, top bar and panels | 4 | about 720 | The old house card, the old top bar and the build bar with words. Nothing in the town changes. |
| **F** (gone in v1.389) | Houses, yards, roofs and piazza stone | 19 | about 330 | Houses, yards, roofs and piazza walls as they were before each change. |
| **G** (gone in v1.387) | The sea's first looks | 9 | about 220 | The sea of v1.38 to v1.135. |
| **H** (gone in v1.391) | Ground, hills and plants | 16 | about 160 | The land as it was before each change. |
| **I** (gone in v1.380) | Light and shade | 4 | about 50 | The day's light with the old haze, the old shade and no soft dark edges. |
| **J** (gone in v1.374) | Old rules that only a line in a data file can bring back | 14 | about 20 | Nothing you can reach in the game. Someone who edits the data files could no longer switch these off. |
| **K** (gone in v1.373) | Start flags that do nothing any more | 19 | about 40 | Nothing |

## What stayed of the groups that went, and why

The switches are gone, but these pieces of the old ways are still in the code, because something still needs them:

| What | Why it stayed |
|---|---|
| `Households.graph_keep` (K) | A check compares the kept walking map with a fresh one through it. Nothing in the game sets it. |
| `Plots.enclosed_at` (B) | The moorings and the houses still ask what a ring of lanes encloses. |
| The round piazza (C) | A spot where no other shape fits still gets one. |
| `haul.json`: `cliff_grade` (C) | The mule tracks to work places still use it. |
| The paler ground colours (H) | Today's ground still eases towards them at dusk. |
| "Softer (v1.282)" under Test tools, "Shade" (I) | The way back you asked for with chunk D8. |
| `dressing.json`: `clay.on` (F) | It is a fact about the clay, not an old way. |
| The older way boats lie, the dockhouse at the shore, the even terraces and the simpler sea colours (A, D, H, G) | The valley has no harbour master and no map of the sea's depth. |
| Two harbour houses, the olive press and the wall paint they wear (Q) | They stood in the first test town, and the game places them too (`EXTRA` in `main.gd`, named in `households.json`). |
| `polish_on` and `soft_on` in the sea's shader (Q) | Always 1 now. `sea_sets_test` compares with 0. |
| The place of every window in the wall pieces' models (L) | `tools/kit/make_kit.py` writes it. Nothing reads it any more. Taking it out means baking every wall piece again, for nothing you could see. |
| Painted roofs (F) | Houses far away still wear them. |

**How it was checked.** After each group: all rule tests; the scripted game with the same coin, goods, families and levels to the last number; the picture check on the late save, the same after each of its 25 changes; everything drawn, by day, from afar and by night; every button left in Test tools pressed; and a search for the names that went.

## How to read the lists

- A switch can be a **button** in Test tools, a **start flag** (a word such as `--oldbar`, which a script adds when it starts the game) or a **line in a data file**. Many have two or three of these. I count each switch once.
- **Since** is the version that brought the new way. The switch brings back what was there before it.
- **Still used by** names what would have to change with it. A name such as `ramp_test` is a rule test in `godot/tests`. A **check** is a test inside the game with a start flag of its own. A name that ends in `.sh` or `.gd` is a small program that takes pictures or runs a check for Claude. A **handoff** is one of the notes to you in `claude/`.
- Some rule tests also switch a thing on when they start. I name only the tests that switch it off, or that look at the switch itself. Older handoffs and plans may name a start flag too. Nothing has to change there.
- **Lines** are the lines that only the old way uses, plus the switch itself. They are counted with a script and rounded. Lines in rule tests are not counted.
- The letters A to Q here are my groups, not the letters of the plan. Where I mean the plan, I write "chunk D2 of the plan".
- Most of what is here comes from reading the code. What was tried in the game is under "How this list was made".

## Gone since 24 December

The tables say what each switch brought back, for whoever looks for it in the history of the project.

### A · People, poorest houses and mooring: decided on 23 December · gone in v1.390

**Remove. 7 switches, about 420 lines (300 of them are the tool that made the first figures).** You kept the new people, the honey stone on the poorest houses and the new mooring. The mules and carts were made with you the same day.

You could no longer compare: the town's people, mules and carts, its poorest houses and its moored boats as they were before the last run.

**First:** If you want to try your frame rate with the old ways first, do that before you say yes to this group.

| The old way | Where | Since | Still used by | Why it can go |
|---|---|---|---|---|
| **Plain blocks for people.** People, mules and carts are plain blocks. | `--moverblocks` | v1.278 | Nothing. | The blocks were a stand-in. |
| **Old mule and cart.** The angular mule and cart from v1.278. | `--oldmule` | v1.337, v1.338 | Nothing. | You settled on the new ones. |
| **Old man and woman.** The plain man and woman from v1.278 (and the old mule and cart with them). | `--oldpeople` | v1.335 | Handoff of 23 Dec names it; one test picture in `main.gd` still shows an old figure. | You kept the new ones. |
| **Old Level 1 houses.** The poorest houses with the stone picture of v1.321. | button "Level 1 stone houses", `--oldlevel1`, `stone_run.json`: `switches.level1.on` | v1.322 | Handoff of 23 Dec names it. | You kept the honey stone. |
| **Bare stone without bumps.** Bare stone walls look flat. | button "Stone walls: bumps", `--nostonebumps`, `look.json`: `w1.on` | v1.253 | Nothing. | The button does nothing now: the new Level 1 houses took over these walls. |
| **One stone for all bare houses.** Every bare stone house is built of the same stone. | button "Stone walls: mix", `--nostonemix`, `look.json`: `w2.on` | v1.254 | Nothing. | The button does nothing now, for the same reason. |
| **Old mooring.** Each kind of boat has its own rule for where it lies, so two boats can lie in one place. | button "New mooring", `--oldmooring`, `stone_run.json`: `switches.mooring.on` | v1.327 | Handoff of 23 Dec names it. | You kept the new. Only the switch goes: the valley test ground still uses the old drawing. |

### B · Paving and stalls · gone in v1.385

**Remove. 7 switches, about 380 lines (70 of them are checks that only test the old way or compare with it).** Old rules for the paving in front of and behind houses, and for market stalls on a slope. Each was a fault or a stand-in that was put right.

You could no longer compare: paving and stalls as they were between v1.88 and v1.188.

| The old way | Where | Since | Still used by | Why it can go |
|---|---|---|---|---|
| **Short paving.** Paving stops 1.4 m in front of a house, even where the lane bends away. Bare ground shows between. | `--shortapron` | v1.179 | The game's own check `--aprontest` compares old and new. | A fault put right. |
| **Paving behind houses.** A lane drawn behind a house paves the ground at its back wall. | button "No paving behind houses", `--backpaving` | v1.188 | The check `--backlanetest` compares old and new. | You asked for the new rule. |
| **Paved ground inside a ring of lanes.** All ground inside a ring of lanes is cobbled. On a slope it is cut into level steps with walls. | `--blockpaving`, `plots.json`: `fill.block_paving` | v1.178 | The check `--blocktest` compares old and new. | You asked for plain ground there. Part of the old work is still done at every plan and thrown away. |
| **Two boxes for one house.** In the boxes view, a house and the piece added to it are two boxes, and only one lights up. | `--splitannex` | v1.182 | Nothing. | You asked for one box. |
| **All lanes cobbled.** Every lane is cobbled from the start. Now a lane starts as earth and is paved as its houses rise. | button "Lanes", `--plainlanes`, `play.json`: `lane_surface.on` | v1.153 | Nothing. | The new way has been on for ten days. |
| **Stalls that do not reach the ground.** On a sloping piazza a stall stands at the height under its middle, so some legs hang and some sink in. | button "Stall legs reach the ground", `--nostalllegs`, `households.json`: `services.stall_legs.on` | v1.99 | Nothing. | A fault put right. |
| **Stone block under each stall.** A block of stone under every market stall. | `households.json`: `services.stall_pads` | v1.88 | Nothing. | A stand-in from before. |

### C · Lanes, piazzas and where houses go · gone in v1.388

**Remove. 18 switches, about 80 lines.** Old rules that let lanes cross piazzas, houses stand on buildings, and plots move. Nearly all are faults that were put right.

You could no longer compare: where plots and lanes went before each change. Today's rules stay as they are.

**First:** Three older questions to you have no answer in the project's notes. A yes to this group answers them: the new shape of the piazza (13 December), lanes that meet the piazza at its corners (14 December), and no lanes over cliffs (15 December). My pick is the new way for all three.

| The old way | Where | Since | Still used by | Why it can go |
|---|---|---|---|---|
| **Lane across a piazza.** A lane may be drawn straight over a piazza. | `--pavinglanes`, `plots.json`: `lane.paving.on` | v1.176 | The check `--pavingtest` tries the old way once. | You said a lane there is not needed. |
| **Lane through a house.** A lane runs straight through houses and buildings, not round them. | `--noround`, `plots.json`: `lane.round.on` | v1.174 | Nothing. | A fault put right. |
| **Approved plots move.** Approved plots are planned again with the rest, so they may move or change shape. | `--nofixed` | v1.173 | `fixed_plots_test` turns it off once. | Against your rule: an approved or built house never moves. |
| **Houses on top of buildings.** A house may be planned where a placed building stands, and a building may be placed so that it overlaps a house. | `--overlap` | v1.57 | Nothing. | A fault put right. |
| **Building square to the map.** A building you place does not turn its door to the lane. | `--noface`, `play.json`: `place.face` | v1.180 | The checks `--facetest` and `--ghosttest` turn it off for a moment. | A fault put right. |
| **Building not drawn to the lane.** A building you place stays where the mouse is, even close to a lane. | `play.json`: `place.snap` | v1.147 | Nothing. | The new way has been on for ten days. |
| **Piazza is not open ground.** People cannot cross a piazza from one lane to another, only walk to its well. | `--nopiazzaopen`, `households.json`: `effort.piazza_open` | v1.175 | `piazza_open_test` and `reach_test` compare old and new; one line of `households_test` names it. | A fault put right. |
| **One way out of each door.** A door joins a lane at one point only, so some walks are far too long. | `--onehook` | v1.175 | The same two tests. | A fault put right. |
| **Hill plots by the shore's rule.** Fewer plots uphill: steep ground is judged by the stricter rule for the shore. | `--noinland` | v1.168 | Nothing. | You asked for the new rule. |
| **Lanes meet a piazza mid-side.** A lane runs into the middle of a piazza's side, not to a corner. | `--nomeet`, `towns.json`: `natural_piazza.meet_lanes` | v1.165 | Handoff of 14 Dec asks if you want to keep the new way. | On 20 Dec you said the piazza works well. |
| **Round piazzas.** Every piazza is a perfect circle. | button "Piazza shape", `--roundpiazza`, `towns.json`: `natural_piazza.on` | v1.151 | Handoff of 13 Dec asks if you want to keep the new shape; handoff of 14 Dec names it. | On 20 Dec you said the piazza works well. The round shape stays in the code for spots where no other fits. |
| **No houses round a piazza.** No plots face a piazza. | `--nopiazzaplots`, `plots.json`: `piazza_front.on` | v1.169 | Nothing. | You asked for the new way. |
| **Gaps beside stalls.** A plot that touches a stall or shrine is dropped, which leaves a gap. | `plots.json`: `piazza_front.fit_round_buildings` | v1.169 | Nothing. | A fault put right. |
| **Gaps between houses.** Odd corners and gaps between houses stay empty. | button "Gap filling", `--nofill` | v1.20 | Nothing. | Two weeks old, and Part B of the plan builds on the new way. |
| **Slopes ignored.** The same plots on a steep slope as on flat ground. | button "Steepness rules", `--noslope` | v1.27 | Nothing. | Two weeks old. |
| **Old rule for buildings on a slope.** A building is refused on ground where it can now stand on a stone base. | `households.json`: `services.slope_rule.on` | v1.150 | The check `--slopetest` compares old and new. | A fault put right. |
| **Piazza lies on the slope.** A piazza follows the slope, with no platform, wall or steps. | button "Piazza levelling", `levelling.json`: `on` | v1.120 | `levelling_test` turns it off once; one test picture (`--piazzaflat`) uses it. | Replaced long ago. |
| **Lanes over cliffs.** A lane may run over a cliff. | `--nocliffrule`, `plots.json`: `lane.cliff.on` | v1.210 | Handoff of 15 Dec asks if you want to keep the rule for good. `gorgona_test` turns the rule off by its own number, not by this switch. | A fault put right. |

### D · Boats and harbour · gone in v1.386

**Remove. 10 switches, about 130 lines (70 of them are checks that only test the old way or compare with it).** Old boat ramps, the old boatyard, boats that sail over land. One of these switches does nothing at all, and one matters only for saves from before v1.199.

You could no longer compare: the harbour as it was before v1.181, and the second ship at its first size.

| The old way | Where | Since | Still used by | Why it can go |
|---|---|---|---|---|
| **Ramps for show.** A boat that never moves lies on every ramp. No fishing boat uses it, and there is no stone under it. | `--noramps`, `harbour.json`: `slipway.boat`, `slipway.ramp_boats`, `slipway.solid`, `slipway.landing` | v1.181 | `ramp_test` checks that the data line stays on the new way. | A stand-in from before. |
| **Dockhouse on the shore.** The dockhouse is placed at the shore, not on a pier. | button "Dockhouse on a pier", `--olddockhouse`, `harbour.json`: `dockhouse.on_pier` | v1.200 | Half of the check `--dockhouserules` (the other half tests today's rules and must stay); `dockhouse_test` looks at the line. | Replaced, and old saves do not matter. |
| **Boatyard as a box.** The boatyard is a plain dark box with a ramp. | `--boatyardbox` | v1.268 | Handoff of 17 Dec names it. | A stand-in from before. |
| **Fishing boats never sail.** Fishing boats stay in the harbour all day. | `--nosail`, `trades.json`: `boats.sail.on` | v1.74 | Nothing. | Replaced long ago. |
| **Boats sail over land.** Boats go in a straight line, over islands too. | button "Boats steer round land", `--nosealanes`, `sea_lanes.json`: `on` | v1.96 | `sea_lanes_test` turns it off once. | A fault put right. |
| **Boats sail through piers.** Boats take no notice of piers. | `harbour.json`: `pier.steer` | v1.198 | Nothing. | A fault put right. |
| **Big second ship.** The tartana is nearly as big as the leudo. | `--oldtartana` | v1.291 | Handoff of 20 Dec names it. | You asked for the smaller one. |
| **Empty decks.** Founding, route and outpost boats and the trading ship show no cargo. | button "Cargo on deck", `cargo.json`: `on` | v1.98 | `cargo_test` turns it off once. | Replaced long ago. Looks only. |
| **Old routes need no deep water.** A boat route from a save made before v1.199 may use a harbour that is too shallow. | `routes.json`: `berths.old_routes_free` | v1.199 | One check in `berths_test`; the check `--oldroutetest` is about old saves only. | Old saves do not matter. |
| **Breakwall on/off.** Nothing. The line is never read. | `breakwall.json`: `on` | v1.221 | Nothing. | A dead line. |

### E · Cards, top bar and panels · gone in v1.384

**Remove. 4 switches, about 720 lines (80 of them are checks that only test the old way or compare with it).** The house card, the top bar and the build bar as they were before you approved the new ones.

You could no longer compare: the old house card, the old top bar and the build bar with words. Nothing in the town changes.

| The old way | Where | Since | Still used by | Why it can go |
|---|---|---|---|---|
| **Old house card.** The house card of v1.282. | button "New house card", `--oldhousecard`, `ui.json`: `house_card.new_card` | v1.285 | Half of the check `--housecard`; handoff of 20 Dec names it. | You approved the new card on 20 Dec. |
| **Old top bar.** The top bar with words and the version name, before the row of pictures. | `--oldbar`, `ui.json`: `top_bar.on` | v1.201 | `town_bar_test` checks that the new bar is on. | Replaced nine days ago. |
| **Words, not pictures.** The build bar and top bar with words on every button. | `--noicons`, `ui.json`: `icons.on` | v1.67, v1.272 | Nothing. An old plan (`build-bar-plan.md`) asks that the words keep working. | Nobody plays with it, and every new button has to be made twice. |
| **Test switches all over the screen.** The test switches spread over the screen, not in one panel. | `--oldtesttools` | v1.160 | Nothing. | Replaced ten days ago. |

### F · Houses, yards, roofs and piazza stone · gone in v1.389

**Remove. 19 switches, about 330 lines.** Earlier looks of walls, roofs, bases, yards, piazza stone, building sites and the osteria. Many were replaced because you asked.

You could no longer compare: houses, yards, roofs and piazza walls as they were before each change.

**First:** The handoff of 17 December asks for your frame rate with the roof tiles on and off, and the same for the osteria fronts. My pick is that you can skip that. Your PC was timed two days later with both on: one picture took 59 thousandths of a second, and all the houses and other buildings together took about 5 of those.

| The old way | Where | Since | Still used by | Why it can go |
|---|---|---|---|---|
| **Every house a plain home.** Every house is a plain home. The work you chose is ignored, and no house shows an awning or a sign. | button "Uses", `--nouses` | v1.29 | Nothing. | Two weeks old, and the town has no trades with it. |
| **Bare yards.** No pots, washing lines, woodpiles or benches in the yards. | button "Yard things", `--nolife` | v1.32 | Nothing. | Two weeks old. |
| **Hillside stone drawn by the program.** Plain shapes under a house on a slope, in place of modelled stones, cellar doors and steps. No door on an upper floor where a lane passes at that height. | button "Hillside stone", `--drawnbases`, `plots.json`: `hill.upper_door.on` | v1.42, v1.43 | Nothing. | Replaced long ago. |
| **First plaster.** Plain plaster, without faded patches and rain streaks. | button "Walls", `--plainwalls` | v1.16 | Nothing. | Two weeks old. The old plaster is still worked out on every wall, then painted over. |
| **Stone that does not show.** A building looks the same whatever stone it was built of, and no roof is slate. The poorest houses get plaster, not bare stone. | button "Local materials", `stone.json`: `looks.on` | v1.109 | `origins_test` turns it off once. | Replaced long ago. Looks only. You kept the honey stone on the poorest houses, and this switch takes it away. |
| **Rich and poor look the same.** Every house is drawn as if its families were of middle means. | button "Wealth shown on houses", `households.json`: `shows.wealth_on` | v1.112 | One line of `households_test` checks that the switch is there. | Replaced long ago. Looks only. |
| **Kiln without smoke.** No smoke or glow at the lime kiln. | button "Kiln smoke", `--nosmoke`, `smoke.json`: `on` | v1.197 | Nothing. | A small look that nobody turns off. |
| **Weak shade under roofs.** A weak dark band under the roof edge. | button "Roof edge shade", `--noroofshade`, `kit.json`: `rules.roof_shade.on` | v1.237 | Handoff of 17 Dec names it. | The new shade is part of the look you approved. |
| **Flat roofs.** Painted roofs near the camera too, without round tiles. (The line `swap` does the opposite: round tiles on far-off houses too.) | button "Tiled roofs", `--notiledroofs`, `roofs.json`: `on`, `swap` | v1.243 | Handoff of 17 Dec asks for your frame rate with and without. | Replaced. The tiles cost little (see "First"). The painted roof stays for far-off houses. |
| **Redder roofs.** The stronger red of the first tiled roofs. | button "Roof colour", `--nopaleroofs`, `roofs.json`: `pale.on` | v1.271 | Nothing. | You asked for the paler roofs. |
| **One roof colour for all islands.** The same orange roofs on every island. | `--oneroof`, `roofs.json`: `by_island.on` | v1.284 | Nothing. | You asked for a colour for each island. |
| **Strong trade colours.** House colours for each trade at full strength. | `--strongcolours`, `trades.json`: `colours.soften.on` | v1.282 | Nothing. | You asked for softer ones. |
| **No trade colour on bare houses.** A bare stone house does not show its trade on its shutters. | `trades.json`: `colours.bare_shutters` | v1.123 | Nothing. | Replaced long ago. |
| **No trade colours at all.** House colours come from the town's palette and say nothing about the trade. | button "Trade colours", `--notradecolours` | v1.59 | One line of the picture check `house_colours.gd` sets it on. | Replaced long ago. |
| **First osteria.** The osteria with one awning and metal tables. | button "Osteria fronts", `--noshopfronts`, `shop_fronts.json`: `on` | v1.266 | Handoff of 17 Dec asks for your frame rate with and without. | You asked for the new fronts. |
| **House sites made of boxes.** A house being built is a set of plain boxes and poles. | `play.json`: `building.kit` | v1.79 | Nothing. | A stand-in from before. The boxes are still made each time and thrown away. |
| **Town sites made of boxes.** A new town's building site is a set of plain boxes. | `towns.json`: `founding.kit` | v1.79 | Nothing. | A stand-in from before. |
| **Old piazza walls.** A flat stone picture on a piazza's walls, the old floor and a cream kerb. Lanes, garden walls, breakwalls and boat ramps go back to the old stone too. | button "Piazza stonework", `--oldpiazza`, `piazza_look.json`: `on` | v1.292 | The check `--piazzatime` compares old and new; handoff of 20 Dec names it. | The plan you approved said that the new stone stays on. The old stone on lanes, breakwalls and ramps stays behind "New stonework" (see "Should stay"). |
| **Piazza floor without wear.** A piazza floor with no worn paths and no weeds. | `--nopiazzawear`, `piazza_look.json`: `wear.on` | v1.295 | Handoff of 20 Dec names it. | Part of the same look. |

### G · The sea's first looks · gone in v1.387

**Remove. 9 switches, about 220 lines.** Nine steps from the flat blue sheet to the sea of v1.306. The newest sea step (v1.307) is not here: see "Should stay".

You could no longer compare: the sea of v1.38 to v1.135.

| The old way | Where | Since | Still used by | Why it can go |
|---|---|---|---|---|
| **First shore.** A flat sheet with a ruled edge: no foam line, shallows or damp sand. | button "Shore", `--oldshore`, `water.json`: `on` | v1.39 | Nothing. | Replaced long ago. |
| **No waves.** A still shore and a flat sea. | button "Waves", `--nowaves`, `water.json`: `waves.on` | v1.40 | Nothing. | Replaced long ago. |
| **Flat sea.** The surface does not rise and fall, and boats do not ride it. | button "Sea: rolling / flat", `--flatsea`, `water.json`: `rolling.on` | v1.56 | Nothing. | Replaced long ago. |
| **Colour by distance.** The sea's colour comes from the distance to land, not from the depth. | button "Sea: depth colour", `--nodepthsea`, `water.json`: `depth.on` | v1.131 | Nothing. | Replaced. Its code stays: the first test town uses it. |
| **Plain sea floor.** Flat colours on the sea floor. | button "Sea: painted floor", `--nopaintedfloor`, `water.json`: `floor.on` | v1.132 | Nothing. | Replaced. |
| **Plain open sea.** No sets of higher waves, no glitter and no haze far out. | button "Sea: open-sea polish", `--nopolish`, `water.json`: `rolling.polish.on` | v1.133 | `sea_sets_test` compares old and new. | Replaced. |
| **Hard shore.** More and whiter foam, with a bright stepped edge from far off. | button "Sea: soft shore", `--nosoftshore`, `water.json`: `soft.on` | v1.134 | Nothing. | Replaced. |
| **Flat pebbles close up.** Pebbles under water have no depth when you look close. | button "Sea: close-up water", `--noclosewater`, `water.json`: `close.on` | v1.135 | Nothing. | Replaced. |
| **Sea inside boats.** Sea water shows inside the hulls. | `--nohulls`, `water.json`: `rolling.hulls.on` | v1.167 | Nothing. | A fault put right. |

### H · Ground, hills and plants · gone in v1.391

**Remove. 16 switches, about 160 lines.** Painted ground and rock, ruled terraces, stand-in trees, bare far islands.

You could no longer compare: the land as it was before each change.

**First:** Chunk D2 of the plan works on the terrace walls. Take this group out after that.

| The old way | Where | Since | Still used by | Why it can go |
|---|---|---|---|---|
| **Painted ground.** Flat painted ground, without grass, soil and plants. | `--plainground` | v1.36 | Nothing. | Two weeks old. |
| **No worn ground.** No trodden earth beside lanes and at doors. | `--nowear` | v1.36 | Nothing. | Two weeks old. |
| **Paler ground.** The paler ground from before 17 December. | button "Ground: darker", `--oldground`, `look.json`: `g1.on` | v1.246 | Nothing. | You said yes to the darker one. The old colours stay in the data: the ground eases back to them at dusk. |
| **Painted rock.** Rock, pebbles and boulders without a stone picture, and terrace walls in their first stone. | button "Rock", `--paintedrock`, `ground.json`: `rock.on` | v1.47 | Nothing. | Replaced long ago. |
| **No pebbles on the dry beach.** The dry beach is plain sand. | `--nobeachpebbles`, `ground.json`: `rock.beach.on` | v1.282 | Nothing. | You asked for the pebbles. |
| **Far ridges.** Nothing now. Higher hills behind the valley test ground were tried and are off. | `--noridges`, `ground.json`: `far_ridges.on` | v1.50 | Nothing. | A try that was dropped. |
| **Flat terrace walls.** Terrace walls as flat faces, not separate stones. | button "Terrace walls", `--flatterraces`, `ground.json`: `terrace_walls.on` | v1.48 | Nothing. | Replaced long ago. The flat faces stay for far-off walls. |
| **Ruled terraces.** Terraces in even, straight lines. | button "Natural terraces", `--ruledterraces`, `ground.json`: `terraces_natural.on` | v1.122 | Nothing. | Replaced long ago. |
| **Bare other islands.** Giannutri, Palmaria and Gorgona without rocks, stones and built terrace walls. | button "Other islands dressed", `--bareislands`, `sea.json`: `islands.1.decoration`, `islands.2.decoration`, `islands.3.decoration` | v1.125 | Nothing. | Replaced long ago. |
| **Sticks for trees.** No real trees: sticks with green blobs for olives and lemons. | `--notrees`, `trees.json`: `on` | v1.230 | Nothing. | A stand-in from before. |
| **Without the three new trees.** No lemon trees, date palms or oleanders. | `--nonewtrees`, `trees.json`: `new_on` | v1.236 | Handoff of 17 Dec (plot drawing) names it. | The new trees are in, and you approved the lemon tree. |
| **Nobody picks lemons.** Nobody walks to the lemon trees. The lemons just appear at the grower's house. | `--nogather`, `gather.json`: `on` | v1.281 | Nothing. | You asked for the new way. Looks only. |
| **Hide the stick lemon trees.** Nothing now. It hid the sticks that real trees have replaced. | `--nolemontrees`, `islands/capraia.json`: `placeholder_lemon_trees.on`, `islands/giannutri.json`: `placeholder_lemon_trees.on` | v1.81 | Nothing. | Does nothing. |
| **Old chart islands.** An unexplored island in the brown colours of an old chart. | `--oldchart`, `chart.json`: `look.far_land.on` | v1.282 | Nothing. | You asked for plain far land. |
| **No signs on the island.** No signs at stone, wood, springs and other resources. | `--nomarks`, `islands/capraia.json`: `marks.on`, `islands/giannutri.json`: `marks.on`, `islands/gorgona.json`: `marks.on`, `islands/palmaria.json`: `marks.on` | v1.65 | Nothing. | The Map layers panel does this now. |
| ~~**Pots by rule.**~~ **Gone in v1.355** (chunk G2 of the plan): there are no pots on piazzas any more. | was button "Pots by rule"; `dressing.json`: `clay.on` is left | v1.124 | `dressing_test`. | Done. The colour of pots at houses stays. |

### I · Light and shade · gone in v1.380

**Remove. 4 switches, about 50 lines.** Four steps of the light by day. You said yes to the new ones on 16, 17 and 20 December.

You could no longer compare: the day's light with the old haze, the old shade and no soft dark edges.

| The old way | Where | Since | Still used by | Why it can go |
|---|---|---|---|---|
| **Old haze.** Haze over the island all day. | button "Haze", `--haze`, `look.json`: `a1.on` | v1.245 | Handoff of 17 Dec names it. | You said yes to the thin haze. |
| **No colour grade.** Shadows not cooled, light parts not warmed. | button "Grade", `--nograde` | v1.9 | Nothing. | On since the first days. |
| **No soft dark edges.** No soft shade in corners and under eaves in the sun. | button "Soft dark edges", `--noedges`, `look.json`: `s1.edges.on` | v1.248 | Handoff of 17 Dec asks for your frame rate with and without. | You ticked it. The button saves hardly any speed (about 3% in the cloud), as the shade is worked out either way. "Smoothest" under Picture in the menu leaves it out. |
| **Other steps of shade.** Three other steps: as before, darker and darkest. | button "Shade", `--shade=` | v1.248, v1.282 | Handoff of 17 Dec names it. | You chose "softer" on 20 Dec, and it is the one in use. |

### J · Old rules that only a line in a data file can bring back · gone in v1.374

**Remove. 14 switches, about 20 lines.** These have no button and no start flag, so nobody can press them in the game. Each switches one rule or feature off.

You could no longer compare: nothing you can reach in the game. Someone who edits the data files could no longer switch these off.

| The old way | Where | Since | Still used by | Why it can go |
|---|---|---|---|---|
| **Food lasts one day.** All food and firewood left over at the end of the day is lost. | `trades.json`: `keeping.on` | v1.144 | `keeping_test` turns it off once. | You set the new numbers. |
| **Families come by the old clock.** About three times as many families arrive for each sunrise. | `real_carry.json`: `arrivals.by_day` | v1.304 | Nothing. | The new way belongs to Real carrying. |
| **No calm water.** A breakwall does not make the water behind it calm. | `calm.json`: `on` | v1.225 | Nothing. | A feature of the game now. |
| **No outposts.** No work camps on other islands. | `outposts.json`: `on` | v1.94 | Nothing. | A feature of the game now. |
| **No trade post.** The trade post does nothing. | `trade_post.json`: `on` | v1.93 | Nothing. | A feature of the game now. |
| **Builders start at once.** The materials are not carried to the house first. | `building_works.json`: `carried` | v1.227 | Nothing. | You asked for the carrying. |
| **Families never leave.** No family leaves an unhappy town. | `approval.json`: `leaving` | v1.85 | Nothing. | A feature of the game now. |
| **A new town's well costs coin.** The first town pays for the well of the second. | `coin.json`: `founding_well_free` | v1.143 | Nothing. | A fault put right. |
| **Homes cost nothing.** A new home takes no stone or wood. | `play.json`: `home_cost.on` | v1.86 | Nothing. | A feature of the game now. |
| **Families counted only on arrival.** A town is worked out again only when a family arrives or something is placed, not every day. | `play.json`: `day_turn` | v1.95 | Nothing. | A fault put right. |
| **House height by the first plan.** A house gains a storey a level from the height it was planned with, so two houses of one level can differ. | `play.json`: `levels_show.level_is_storeys` | v1.119 | Nothing. | Replaced. |
| **Each family its own level.** Each family in a house moves up alone and pays alone. | `households.json`: `ladder.on` | v1.155 | `households_test` turns it off once. | Replaced by your ladder rule. |
| **No town levels.** Towns have no levels. | `towns.json`: `town_levels.on` | v1.87 | Nothing. | A feature of the game now. |
| **Town levels count families.** A town level counts families, not houses. | `towns.json`: `town_levels.count_houses` | v1.156 | Nothing. | Replaced by your rule. |

### K · Start flags that do nothing any more · gone in v1.373

**Remove. 19 start flags, about 40 lines.** Each asks for something that is already on. They were useful while the new thing was still off. No rule test and no script uses them, and you lose nothing. Some help texts in the data still name them; those words go too.

`--paintedwalls`, `--nohaze`, `--newground`, `--bushes`, `--edges`, `--stonebumps`, `--stonemix`, `--tiledroofs`, `--paleroofs`, `--softcolours`, `--realcarry`, `--gather`, `--livefish`, `--cleanview`, `--sea1`, `--sea2`, `--searocks`, `--depthsea`, `--basic`.

### L · Looks you turned down on 10 December · gone on 26 December

**5 switches; 590 lines went and 51 came in.** These are not old ways but new work that is switched off. They were left in, in case you wanted another look.

**What the game wears is what it wore:** the first kind of light, Filmic, the sea as it is, plain plaster, houses that stay solid. The numbers of the light are written once now, in `_apply_lighting` (`main.gd`).

| Switch | Where | What it does | Since | Still used by |
|---|---|---|---|---|
| Lighting: new | button "Lighting", `--fulllight` | A second kind of light, with light bounced off walls. | v1.6 | Nothing. |
| Tone | button "Tone", `--tone=` | Two other ways to turn light into colour. Yours is Filmic. | v1.9 | Nothing. |
| PC water | button "PC water", `--nopcwater` | Clearer water that only shows with Lighting: new. | v1.41 | Nothing. |
| Stains: fitted | button "Stains", `--stains`, `--nostains` | Stains on walls that follow the windows: streaks under sills, rust under balconies. | v1.51 | Nothing. |
| See-through buildings | button "See-through buildings", `--fade`, `--nofade` | A building in front of what you look at turns into a faint ghost. | v1.21 | `qa.gd` has two lines for it. |

### Q · The first test field · gone on 26 December

**6 switches; 4,576 lines went and 819 came in** (most of the new ones are old lines moved to the left). What the game was before the first playable version of 10 December: a small ready-made town, and a field where every plot is built at once.

**Every start is the game now**, whatever words are added: on the island, or with `--valley` in the valley, which stays as the test ground (so do "Ground", `--hill` and the ready-made layouts in Test tools). `--plots`, `--colours=` for the first town, `--straight`, `--crooked=`, `--grow=` and `--householdson` are gone.

**What went with it:** five scripts only it used (`crook.gd`, `church.gd`, `breakwater.gd`, `filler.gd`, `pier.gd`), the automatic choice of shops and workshops, the small sheltered harbour's own numbers for the sea, 13 pictures of plaster, wood and roof tiles (2.3 MB), and `fixed_views.sh`, which nothing used. `island_views.sh` takes its pictures in the game now, with the town the scripted game builds.

| Switch | Where | What it does | Since | Still used by |
|---|---|---|---|---|
| First test town | button "< Back to the town" | The ready-made town of the first days. | v1.0 | `fixed_views.sh` takes pictures of it. |
| Crooked | button "Crooked", `--straight`, `--crooked=` | Bends the walls of houses. It only reaches the first test town, so on the island it does nothing. | v1.11 | Nothing. |
| Game rules | button "Game rules" | Every plot is built at once, and nobody has to approve it. | v1.58 | `island_views.sh` starts without the rules. |
| Growth | button "Growth", `--grow=` | With the game rules off: families arrive one at a time, or all at once. | v1.34 | Nothing. |
| Households | button "Households", `--householdson` | With the game rules off: houses do not show how their families fare. | v1.54 | Nothing. |
| Fountains anywhere | button "Fountains", `households.json`: `springs.anywhere` | A well can be placed away from a spring. | v1.53 | Check `--placetest`. |

## In doubt

### M · Rules for trade, carrying and boats

**22 switches, about 110 lines.** Each switches off one feature of the game. They helped to test each feature alone. If a town runs short of something, they also help to find which rule causes it.

- **My suggestion:** remove later, after the looks.
- **Question:** Do you ever switch a rule off while you play? If not, all of these can go, together with the test that tries each one switched off.

| Switch | Where | What the old way is | Since | Still used by |
|---|---|---|---|---|
| Selling from the door | button "Selling from the door", `--nodoors`, `trades.json`: `direct.on` | In a small town, families need a stall for every good. | v1.184 | `direct_test`. |
| Market selling caps | button "Market selling caps", `--nocaps`, `market.json`: `on` | A stall sells all it has. The Market tab is hidden. | v1.183 | `market_test`, `piazzetta_market_test`. |
| Cart changeover at store houses | button "Cart changeover at store houses", `--nochangeover`, `carrying.json`: `changeover.on` | Carts help every building site, also where they cannot get to because of steps. | v1.195 | `changeover_test`. |
| Mule locks | button "Mule locks", `--nomulelocks`, `carrying.json`: `locks` | A mule locked to one building roams again. | v1.191 | `mule_locks_test`. |
| Cart road tool | button "Cart road tool", `--nocartroads`, `cart_roads.json`: `on` | No tool for cart roads. | v1.194 | Nothing. |
| Land routes use roads and carts | button "Land routes use roads and carts", `--nolandroads`, `haul.json`: `roads.on` | Routes by land go over open ground, by mule and porter only. | v1.196 | `land_roads_test`. |
| Dockless towns by gozzo only | button "Dockless towns by gozzo only", `--anybeach`, `routes.json`: `beach.on` | Any boat may land on a beach. The town that sends needs a dock. | v1.185 | `docks_test`. |
| Berths and water depth | button "Berths and water depth", `--noberths`, `routes.json`: `berths.on` | Any number of boats at any dock, however shallow. | v1.199 | Check `--f3test`. |
| Pier tool | button "Pier tool", `--nopiers`, `harbour.json`: `pier.on` | No tool for piers. | v1.198 | Nothing. |
| Anchovy boats at night | `--nonightboats`, `trades.json`: `trades.anchovy.night` | Anchovy boats go out by day, without a lamp. | v1.214 | Nothing. |
| Carrying free | button "Carrying free", `carrying.json`: `on` | Goods on land are never short of carriers. | v1.105 | Nothing switches it off. Six rule tests switch it on when they start. |
| Boats free | button "Boats free", `boatyard.json`: `on` | Boats cost nothing and are never short. | v1.116 | `boatyard_test`. |
| Building over water | button "Building over water", `water_build.json`: `on` | A store house or osteria needs dry ground. | v1.129 | `water_build_test`. |
| Boat routes | button "Boat routes", `routes.json`: `on` | No boat route sails. | v1.92 | Nothing. |
| Routes from store houses | button "Routes from store houses", `routes.json`: `store_routes` | Every route runs from the quay to the stalls, as often as its boat can. | v1.97 | `routes_test`. |
| Portoro for the fountain and church | button "Portoro for the fountain and church", `stone.json`: `luxury.on` | Neither asks for Portoro. | v1.127 | `origins_test`, `town_levels_test`. |
| Stone origins | button "Stone origins", `stone.json`: `on` | All stone is plain stone. | v1.108 | `origins_test`. |
| Lime | button "Lime", `lime.json`: `on` | No home needs lime, and every house has plaster. | v1.111 | `lime_test`, `cistern_test`, check `--smokecheck`. |
| Mills and works | button "Mills and works", `works.json`: `on` | Mills stand idle. | v1.114 | `works_test`. |
| Olive press needed | button "Olive press needed", `trades.json`: `press_on` | Olive growers make oil without a press. | v1.115 | `trades_test`. |
| Production limits and reserves | button "Production limits and reserves", `limits.json`: `on` | The limits and reserves you set count for nothing. | v1.104 | `limits_test`. |
| Production records | button "Production records", `records.json`: `on` | Nothing is written down, and the Production screen stays empty. | v1.101 | `records_test`, `production_test`. |

### N · Rules for houses and towns

**13 switches, about 60 lines.** The same kind of switch as group M, for houses and towns.

- **My suggestion:** remove later, together with group M.
- **Question:** The same question as for group M.

| Switch | Where | What the old way is | Since | Still used by |
|---|---|---|---|---|
| Water line | button "Water line", `--nowaterline`, `water_line.json`: `on` | Plots are suggested where no well can be reached. | v1.207 | `water_line_test`, checks `--waterlinetest` and `--cisterntest`. |
| Cisterns | button "Cisterns", `--nocisterns`, `cisterns.json`: `on` | A cistern gives no water to anybody. | v1.208 | `cistern_test`. |
| Cottages round cisterns | button "Cottages round cisterns", `--nocottages`, `cottages.json`: `on` | Plots are suggested along the lane round a cistern, not single cottages. | v1.217 | Check `--cisterntest`. |
| Towns | `--notowns`, `towns.json`: `on` | No towns: wells and houses belong together without a purse, a stock or a name. | v1.68 | `towns_test`. |
| Piazzettas | button "Piazzettas", `--nopiazzettas`, `towns.json`: `piazzetta.on` | No tool for piazzettas. | v1.186 | Nothing. |
| Markets on piazzettas | button "Markets on piazzettas", `--nopzstalls`, `towns.json`: `piazzetta.stalls` | Stalls stand on the main piazza only. | v1.187 | Nothing. |
| Piazzettas count for town level | button "Piazzettas count for town level", `--mainpiazzaonly`, `towns.json`: `piazza.total` | Only the main piazza counts. | v1.189 | `towns_test`, check `--pzleveltest`. |
| Second wells | button "Second wells", `--nosecondwells`, `towns.json`: `second_well.on` | A second well always founds a new town. | v1.190 | `towns_test`, check `--secondwelltest`. |
| Follow a good on the map | `--notrack`, `track.json`: `on` | No "Show on map". | v1.203 | `track_test`. |
| Change plots | `--noplotedit`, `plot_edit.json`: `on` | No tool to change plots. | v1.204 | `plot_edit_test`. |
| Houses go up in stages | `--nostages`, `play.json`: `building.on` | A new house stands finished at once. | v1.74 | A note in `house_colours.gd` uses it for a picture. |
| House levels 4 and 5 | button "House levels 4 and 5" | Level 3 is the top. | v1.119 | Nothing. |
| Needs after Manor Lords | button "Needs after Manor Lords" | What houses asked for before v1.118: no cloth and no roof tiles. | v1.118 | `households_test`. |

### O · Tries that are switched off today

**5 switches, about 440 lines.** New work that is in the game but off. None of it is an old way.

- **My suggestion:** see each line.
- **Question:** Do you still want them?

| Switch | Where | What it does | Since | Still used by | My suggestion |
|---|---|---|---|---|---|
| Cala piazza model | button "Cala piazza model", `--piazzamodel`, `--nopiazzamodel`, `piazza_models.json`: `on` | The piazza at Cala del Ceppo as a fixed 3D model with three ways in. | v1.267, v1.289 | Handoff of 20 Dec asks you: dropped or kept? | Yours to say. You asked for work on it on 20 Dec, and it has been off since. |
| Entrances of that model | `--noentrances`, `piazza_models.json`: `models.0.entrances_on` | The ways in of the model. Off with it. | v1.289 | Nothing. | Goes with the model. |
| Night work spread out | `--spreadnight`, `--nospreadnight`, `time.json`: `spread_night.on` | Works out each town's day during the night, one town a frame. | v1.262 | Nothing. | Remove. It was tried, measured and left off. |
| Night: looks only | button "Night: looks only", `--nightlooks`, `real_carry.json`: `night_looks_only.on` | Work goes on round the clock, and only the light changes. | v1.298 | Handoff of 21 Dec tells you about it; `rc_review_check.gd`. | Keep until you have tried it. |
| New time | button "New time", `--newtime`, `--nonewtime`, `time.json`: `on` | A half state. Real carrying switches New time on by itself, so this button and `--nonewtime` only undo a part of it. | v1.255 | `live_fish_test`, `t_towns.gd`, `t1_check.gd`, `t4_check.gd`. | Remove the button. The rules must stay as long as Real carrying can be switched off. |

### P · Help for a slow computer

**5 switches, about 40 lines.** Off gives a plainer picture. Each hides something that costs time to draw, but some of them cost little. On 19 December one picture took your PC 59 thousandths of a second. The trees took less than 1 of those, and so did the ground plants with the bushes. The hills have had more plants since then.

- **My suggestion:** keep until your PC has been timed again.
- **Question:** Do you want the Picture setting in the menu to switch these, so that the buttons can go?

| Switch | Where | What it does | Since | Still used by |
|---|---|---|---|---|
| Trees | button "Trees" | No trees. | v1.230 | Nothing. |
| Ground plants | button "Ground plants", `--noplants`, `ground.json`: `plants.on` | No grass, flowers and low plants near the camera. | v1.36 | Nothing. |
| Plants | button "Plants", `--noplants`, `plants.json`: `on` | No flower boxes and pots at the houses. (`--noplants` takes the ground plants away too.) | v1.45 | Nothing. |
| Hill bushes | button "Hill bushes", `--nobushes`, `look.json`: `b1.on` | No bushes on the hills. You said yes to them on 17 Dec. | v1.247 | Handoff of 17 Dec names it. |
| Parallax | button "Parallax", `--parallax=` | Paving stones drawn flat, not raised. | v1.7 | Nothing. |

## Should stay

**41 switches**, as counted at v1.346. The run of 23 December has added more. They stay until you have judged what they switch:

| Switch | Where | What the old way is | Since |
|---|---|---|---|
| Tidier rows | button "Tidier rows", `--oldrows`, `plots.json`: `rows`, with a line for each step | How houses fitted together up to v1.346. | v1.347 |
| New gozzo | button "New gozzo", `--oldgozzo`, `stone_run.json`: `switches.gozzo.on` | The old boat, with nobody in it. | v1.354, on since v1.368 |
| The scripted game's old way | `--freshold`, for Claude's checks only | It approves plots with the brush and does not draw them. | v1.354 |
| Boats keep clear of each other | `--oldways`, `sea_traffic.json`: `on` | Boats sail through each other. | v1.362 |
| The rock of v1.339 | `--blockcliffs` | The cliffs before chunk D1. The files for it are 5.9 MB. | v1.366 |
| Shade | button "Shade" | The softer, bluer shade of v1.282. | v1.377 |
| Door lamps that light | `--nodoorlights`, `door_lamps.json`: `on` | Lamps that only glow. | v1.383 |

Later chunks of the run add their own; `godot/README.md` names each with its version.

### From the last runs: not judged yet, or needed for the frame-rate try

The newest handoff asks you to switch some of these off one by one if the game runs slowly.

| Switch | Where | What the old way is | Since | Why it stays |
|---|---|---|---|---|
| Sea: small waves | button "Sea: small waves", `--oldweave`, `stone_run.json`: `switches.weave.on` | The larger, more even waves of v1.313. | v1.314 | Handoff of 23 Dec names it. |
| New stonework | button "New stonework", `--oldstone`, `stone_run.json`: `switches.stone.on` | The old stone on walls, lanes, stairs, breakwalls and ramps, and the wide boat ramp. | v1.316 to v1.319 | Handoff of 23 Dec names it. |
| Open ground walking | button "Open ground walking", `--oldwalk`, `stone_run.json`: `switches.walk.on` | People cross a piazza by its middle, not by the shortest way. | v1.320 | Handoff of 23 Dec names it. |
| New hillside and plaster | button "New hillside and plaster", `--oldhill`, `stone_run.json`: `switches.hill.on` | The hills and plaster of v1.324. | v1.325, v1.326 | Handoff of 23 Dec names it. |
| Quay | button "Quay", `--noquay`, `stone_run.json`: `switches.quay.on`, `quay.json`: `on` | No Quay tool. | v1.328 | Chunk G6 of the plan works on the quay. |
| New cliffs and terraces | button "New cliffs and terraces", `--oldcliffs`, `stone_run.json`: `switches.cliffs.on` | The cliffs and terrace walls of v1.332. | v1.333, v1.334 | Chunks D1 and D2 of the plan work on both. |
| Waves on boat ramps | `--norampwash`, `harbour.json`: `slipway.wash.on` | No foam runs up a ramp. | v1.331 | Part of the last run, not judged yet. |
| Loads you can see in carts | `cart_loads.json`: `on` | Carts and mules drive without a load to see. | v1.339 | Chunk E2 of the plan builds on it. |
| Sea: new foam and open sea | button "Sea: new foam and open sea", `--nosea3`, `water.json`: `sea3.on` | The sea of v1.306. | v1.307 | You have not judged it yet. |
| Clear sea at Cala | button "Clear sea at Cala", `--nosea1`, `water.json`: `sea1.on` | The same sea at Cala del Ceppo as elsewhere. | v1.250 | Handoff of 17 Dec asks for your frame rate. |
| Sea floor at Cala | button "Sea floor at Cala", `--nosea2`, `water.json`: `sea2.on` | No boulders and weed on the sea floor there. | v1.252 | The same. |
| Sea rocks | button "Sea rocks", `--nosearocks`, `sea_rocks.json`: `on` | No rocks standing in the sea. | v1.251 | The same. |
| Vines | button "Vines", `--novines`, `ground.json`: `vines.on` | No vines on the terraces. | v1.49 | You said: do not touch the vines. |
| Cliff rocks | button "Cliff rocks", `--nocrags`, `ground.json`: `crags.on` | No rocks on the cliffs. | v1.50 | Chunk D1 of the plan works on the cliffs. |

### Needed by a check

A test of the game's rules, or a check inside the game, uses these to set up its case. The test would have to be rewritten first.

| Switch | Where | What the old way is | Since | Why it stays |
|---|---|---|---|---|
| Piazza size counts | button "Piazza size counts", `towns.json`: `piazza.counts` | A town level does not ask for a large piazza. | v1.121 | `town_levels_test` runs its older checks with it off. |
| Fishing families feed themselves first | `--noquietown`, `trades.json`: `trades.fishing.own_quiet` | The family's own meal comes out of the fish for the stall. | v1.211 | `quiet_own_test` and six other tests. |
| Fishing fleet | `--nofleet`, `trades.json`: `trades.fishing.fleet.on` | One gozzo for each fishing family, no tuna. | v1.212 | `boatyard_test`, `fleet_test`. |
| Carrying order (food first) | button "Carrying order", `--nocarryorder`, `carrying.json`: `order.on` | First come, first carried. | v1.193 | `mule_locks_test`, `land_roads_test`, `carry_order_test`. |
| Boat loading free | button "Boat loading free", `haul.json`: `on` | Boats load and land all they hold at once. | v1.107 | `berths_test`, `haul_test`, `origins_test`, `routes_test`. |
| Docks matter | button "Docks matter", `haul.json`: `dockhouse.on` | A dockhouse is for looks only. | v1.126 | `haul_test`, `docks_test`. |
| One island | `--oneisland`, `sea.json`: `on` | The home island alone in the sea. | v1.89 | `islands_test`. |
| Sea chart | button "Sea chart", `--nochart`, `--chart`, `chart.json`: `on` | Every island is known from the start. | v1.128 | The scripted game, `chart_test`, two checks. |
| Live fish | button "Live fish", `--nolivefish`, `live_fish.json`: `on` | Fish is counted once a day, not carried in real loads. | v1.223 | Checks `--l2check` and `--l6test`. |
| Upgrades automatic | button "Upgrades automatic", `--byhand`, `upgrades.json`: `automatic` | Houses move up by themselves, without your click. | v1.113 | The scripted game plays with it; `upgrades_test`. |
| Building works | `building_works.json`: `on` | A house is bigger the moment you approve it. | v1.222 | Check `--f3test`, so that the builders take no time. |
| Founding a town | `towns.json`: `founding.on` | A new town stands at once, with nothing to carry there. | v1.75 | Checks `--b5test` and `--secondwelltest`. |

### You asked for it, or you use it

| Switch | Where | What the old way is | Since | Why it stays |
|---|---|---|---|---|
| Draw plots | button "Draw plots", `--plotdraw`, `--noplotdraw`, `plot_draw.json`: `on` | The game suggests all plots. | v1.231 | You play with it; `stories.sh`, `redraw_check.sh`; chunk C1 of the plan keeps the old way behind it. |
| Suggest plots only when asked | button "Suggest plots", `--askplots`, `suggest.json`: `start` | Every new road brings suggested plots. | v1.220 | The same. |
| Real carrying | button "Real carrying", `--norealcarry`, `real_carry.json`: `on` | The town of v1.297: short days, and goods that appear. | v1.298 | You asked for it. Off is the old game. `t_towns.gd`, `rc2_check.gd` and `rc_review_check.gd` use it. |

### Needed for speed work

These change how the work is done, not what you see.

| Switch | Where | What the old way is | Since | Why it stays |
|---|---|---|---|---|
| Draw only what changed | button "Draw only what changed", `--noredrawskip`, `play.json`: `redraw_skip.on` | Everything is drawn again after each change. | v1.239 | `redraw_check.sh` watches this part. |
| Plan near the change only | `--noplannear`, `play.json`: `plan_near.on` | The whole town is planned again after each change. | v1.241 | Check `--nearplantest` compares old and new. |
| Drawing spread over frames | `play.json`: `spread.on` | A change is drawn in one go, with a longer pause. | v1.274 | The scripted game runs with it off. |
| Freeze log | button "Freeze log", `--nofreezelog`, `freeze_log.json`: `on` | No list of long pauses is written. | v1.216 | Helps to find pauses on your computer. |

### Real settings, not old ways

| Setting | Where | What it is |
|---|---|---|
| People and carts | `--nomovers`, `movers.json`: `on` | A tick in the menu. |
| Clean view | `--nocleanview`, `map_layers.json`: `clean.on` | A tick in the Map layers menu. |
| Autosave | `play.json`: `autosave` | A setting. |
| Island buttons on the small map | `sea.json`: `jump.map_on` | A setting. |
| Sun follows the game clock | button "Sun follows the game clock", `--fixedsun`, `--sunclock`, `coin.json`: `day.sun_follows` | A tick. |
| Piazza floor, Piazza wall, Colours | button "Piazza floor", button "Piazza wall", button "Colours", `--floor=`, `--wallstyle=`, `--palette=`, `piazza_look.json`: `wall.style` | A choice between looks. |
| Named seas | `--sea=`, `water.json`: `rolling.preset` | A choice between four seas: calm, middle, lively and mixed (the one in use). "Middle" is the sea from before v1.307. |
| Test grounds | button "Ground", `--valley`, `--hill`, `--island` | The valley, the test hill and flat ground. |

## How this list was made

- A script searched the game's code for every start flag, the data files for every on/off line, and the Test tools panel for every button. I then read what each of them does.
- The search found **490 start flags, 443 on/off lines and 171 buttons**. Of these, 180 flags, 176 lines and 124 buttons belong to the 224 switches above. The other 310 flags, 267 lines and 47 buttons are left out as "not old switches": tests, pictures, views, tools, amounts, and lines that state a fact (such as "this workshop needs a spring").
- At the end a script held this page against the search, and the buttons against the panel of the running game. No switch that you can reach was missing. Three more exist only inside the code, and nothing sets them, so they are not in the numbers: `Households.graph_keep` and `Households.ahead` (old ways to work out the walks; they can go with group K) and `LIGHTING_NEW_BY_DEFAULT` in `main.gd` (it went with "Lighting: new" in group L).
- A second session then searched again by itself and held this page against that. It looked at every place where the game, its scripts and its tests use a switch from groups A to K. It tried two old ways in the game ("Old piazza walls" and "Stone that does not show"), and the first three faults under "Small faults found on the way". It also took four switches out of a copy: three rule tests then failed, and this page now names them (`town_bar_test`, `households_test`, `sea_sets_test`).

**Where I am not sure**

- The real number of lines will differ a little from my count, because the old and the new way often share a line.
- "Old chart islands" (H) also has an old half in the drawing of the chart (`chart.gdshader`). I could not count that half, so it is not in the number.
- Some numbers in the data files give an older way back when you set them to 0. I count them as settings, not as switches, so they are not in the list.
- I did not measure speed.

## What I decided (Claude's picks)

1. One thing that can be switched is one switch, however many buttons, flags and data lines it has.
2. What you chose on 23 December (people, poorest houses, mooring) can go, although the newest handoff still names some of it for the frame-rate try.
3. A rule that you can switch off with a button or a flag (groups M and N) is in doubt, because you may be using it. A rule that only a data file can switch off (group J) can go, because nobody can press it.
4. The looks you turned down on 10 December (group L) are in doubt. They are new work that was never used, not old ways.
5. Trees, ground plants, plants, bushes and parallax (group P) stay until your PC has been timed again.
6. A switch stays when a test is built on it. It can go when only a small part of a test uses it: that part then goes too.
7. "Pots by rule" went with chunk G2 of the plan (v1.355). The rest of group H goes after chunk D2.
8. The switches of the last runs stay for now, and so do the two new ones of this plan.
9. The best time to take switches out is after this run, when chunks F2 and F3 of the plan have moved the code. One group is one version, so that each can be rolled back.
10. The list of 15 December called 32 switches safe to remove. Of those, 14 can go. 15 are in doubt: they are rules of the game (groups M and N), you may be using them, and tests use most of them. 3 should stay, as tests are built on them (Docks matter, Carrying order, Piazza size counts). "Wealth shown on houses" was on the side to keep for testing. It can go: the look stays, and only one line of a test names the switch.
11. The questions of 17 December about your frame rate do not hold up groups F and I. The reasons are in those groups.
12. The questions of 13, 14 and 15 December about piazzas and cliffs do not hold up group C. A yes to that group answers them.

## Small faults found on the way

This page only lists them. The five buttons and the help text of "Live fish" were mended in v1.353; the rest is as it was.

| What | How I know |
|---|---|
| In a game that has just started, five buttons in Test tools say "off" while the thing is on: Real carrying, New time, Tiled roofs, Clear sea at Cala, Sea floor at Cala. One press then switches the thing off, and the button still says "off". After you load a save they are right. **Mended in v1.353.** | Tried in the game |
| "Cliff rocks" pressed twice brings the old rocks back on top of the new cliffs, until the cliffs are drawn again. | Tried in the game |
| "New time" switches off a part of Real carrying and leaves the rest on. | Tried in the game |
| "Stone walls: bumps" and "Stone walls: mix" do nothing while "Level 1 stone houses" is on. "Crooked" does nothing on the island (it is gone). | Read in the code |
| The help text of "Live fish" says that off is the game's rule. It is on. **Mended in v1.353.** | Read in the code |
| The help text of "Piazza stonework" speaks only of a piazza's walls and kerb. The switch also reaches the piazza's floor, lanes, garden walls, breakwalls and boat ramps. | Lanes and garden walls tried in the game, the rest read in the code |
| Work for nothing at every start: the first figures for people are loaded (1.2 MB) and never shown, and the old cliff rocks are placed and hidden. | Read in the code |
| Work for nothing while you play: strips of paving inside a ring of lanes are worked out at every plan and not drawn. A box version of each building site is made and thrown away. The first plaster is worked out on every wall and painted over. | Read in the code |

Groups A, B and F take away most of the work for nothing.

## For the session that takes the next ones out

- Line numbers are left out on purpose: chunks F2 and F3 of the plan move them. Look for the names.
- For each switch, look in: the button (`main.gd`, `plot_field.gd`, `ground_cover.gd`, `island_trees.gd`, `stone_run.gd`), the start flag, the data line and its "about" text, `ui.json` (`test_groups`), `TUNING.md`, and the tests in the table.
- Keep the new way's numbers in the data. Only the on/off line and the old way's own numbers go.
- What changes with each group:

| Group | Tests and other things to change |
|---|---|
| A (gone) | `kit/people/walkers.res` and `godot/tools/bake_walkers.gd` go. One test picture in `main.gd` loads the old figures: give it the new ones. The valley test ground still uses the old mooring's drawing. |
| B | Checks `--aprontest`, `--backlanetest` and `--blocktest`: keep the half that tests the new way. |
| C | `fixed_plots_test`, `piazza_open_test`, `reach_test`, `levelling_test`, `households_test`; checks `--pavingtest`, `--facetest`, `--ghosttest`, `--slopetest`; the test picture `--piazzaflat`. |
| D | `ramp_test`, `dockhouse_test`, `sea_lanes_test`, `cargo_test`, `berths_test`. The check `--oldroutetest` goes. In `--dockhouserules` only the part about a dockhouse from an old save goes. Keep the rest, which tests today's rules: no dockhouse on the shore, boats use the dock's end when there is no dockhouse, raising one, taking one away, and carriers go to the pier it stands on. No rule test covers that last one. |
| E | `town_bar_test`. Check `--housecard`: the half about the old card goes. |
| F | `origins_test`, `households_test`, check `--piazzatime`, picture check `house_colours.gd`, and the name `trades soft_on` in the list of `tests/qa/new_game.gd`. |
| G | `sea_sets_test`: two of its four checks compare with the old sea. The name `Sea: _n_polish` in the list of `tests/qa/new_game.gd`. |
| H | `dressing_test`. |
| I | None. |
| J | `keeping_test`, `households_test`. |
| L (gone) | `sea_mend_test` (the line about far blur), `sea_repairs.gd`, `qa.gd`, `harbour_sites.gd` and four benches: only lines that set a switch. New: `switches_gone_test`. |
| Q (gone) | `households_test`, `towns_test`, `coin_tuning_test`, `sea_pause_test`, `hand_loads_test`, checks `--placetest` and `--switchtest`, `test_tools.gd`. |
| K | The message of the check `--k1test`, and the "about" texts that name the flags. |

## The new switches of this run (added at its end)

Every new look of this run has one button in Test tools, so that you can compare and time it. All are on. When you are happy with a look, its old way can go: write its name.

| Button in Test tools | Start word for the old way | Since |
|---|---|---|
| Net throwing | `--nonet` | v1.406 |
| Tartana's net | `--notarnet` | v1.415 |
| Pull the boats up | `--nohaul` | v1.420 |
| Stairs with a rail | `--oldstairs` | v1.396 |
| Low step at doors | `--oldlowstep` | v1.397 |
| New big boats | `--oldbigboats` | v1.399 |
| New sailing gozzo | `--oldsailgozzo` | v1.407 |
| Real hill plants | `--oldplants` | v1.402 |
| Clearer goods arrows | `--oldarrows` | v1.401 |
| Leudo's hoist, crews | `--nohoist` | v1.419 |
| Wakes | `--nowakes` | v1.403 |
| Windows at night: rooms inside | `--oldwindows` | v1.409 |
| Sun shadows follow the zoom | `--oldshadows` | v1.410 |
| Sea: repairs | `--oldsea` | v1.413 |
| Soft foot at plastered houses | `--oldfoot` | v1.417 |
| Sea floor at Cala: dark beds | `--oldfloor` | v1.418 |
| Sea: calmer waves, lace foam | `--oldwaves` | v1.422 |
| Sea: floors of all islands | `--oldisles` | v1.423 |
| Cloud shadows | `--noclouds` | v1.424 |
| Rope tossed to the bollard | `--notoss` | v1.425 |
| Sea: waves run up the shore | `--oldshore` | v1.427 |
| Sea: wind on the open water | `--oldopen` | v1.428 |
| Sea: a floor with depth | `--flatfloor` | v1.430 |
| (none) the town drawn whole at every change, as before | `--wholetown` | v1.400 |
| (none) the painting order of before | `--allpainting` | v1.411 |
