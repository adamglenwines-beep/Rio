# Borgo: Godot test scene (V1)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

A small, flat, hand-laid Ligurian scene to judge the look in a real engine before moving the
game: a round piazza with a fountain, one lane, and six houses. No generator, terrain, sea,
trees or gameplay. Built with Godot 4.8 (since v1.533; v1.532 and older: Godot 4.7.2).

**The notes of older versions (up to v1.559) are in `docs/version-notes/`, with an index in its `README.md`.** Below: how to see and check the game, and the versions from v1.560 on.

## See it
- **Browser:** https://adamglenwines-beep.github.io/Rio/godot-web/ (uses Godot's simpler
  "Compatibility" renderer, so it is flatter than the PC version).
- **On a PC (the view that counts):** download Godot 4.8 (free, no install) from
  https://godotengine.org/download, choose Import, pick `godot/project.godot`, then press F5.
  This uses the full Forward+ renderer. Since v1.6 the PC version has its own lighting set-up:
  real bounced light (SDFGI), contact shading (SSAO + SSIL), reflections on the water (SSR) and
  ACES tonemapping. The "Lighting: new / old" button switches between it and the original.
  The browser build cannot run these effects and keeps the original lighting.
- Drag to look around, right-drag or WASD to move, wheel to zoom, keys or buttons 1–6 for views.

## How it is made
- Everything is built in code when the scene starts. `scripts/main.gd` lists the six houses
  (size, floors, colour, which bays have doors, shops and balconies) and places the props.
- `scripts/house.gd` builds a house: walls with real recessed openings, stone surrounds, louvred
  shutters, balconies on corbels, plinth, string course, quoins, cornice, tiled hip roof.
- `scripts/props.gd`: pots, fountain, benches, lanterns, washing lines, awning, bougainvillea.
- `shaders/plaster.gdshader`: one limewash tint per house with tone varying inside each wall
  (mottling, faded patches, damp at the foot, brick showing where plaster has gone).
- `shaders/roof.gdshader`: stylised terracotta barrel tiles.
- Textures are from the CC0 library in `assets/textures` (ambientCG / Poly Haven), resized.

## Checking the look from the command line
`godot --path godot -- --shots=/some/folder` saves one PNG per preset view and quits.
`godot --headless --path godot --export-release Web` rebuilds `godot-web/`.

## Seeing Forward+ in the cloud workspace (no graphics card)
Install the software Vulkan driver (`apt-get install mesa-vulkan-drivers`), then:
`VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 -- --shots=/tmp/shots --views=piazza,overview`
It is slow (about a minute per view). `--views=` limits which preset views are saved and
`--basic` forces the original lighting. `screenshots/forward-plus/` holds before/after pairs.

## v1.560 · The game says why, where you look
When something is wrong, the game now says the real cause in one short line, where you look. One click goes to what mends it.

- **The card of a house.** Under a need that is not met stands its cause: "Nobody brings in food yet", "No wood store yet", "No shrine yet". Click the line:
  - the missing building is in your hand, or
  - the camera goes to the place, or
  - a free home opens with the missing work marked.
- **A sign over the free plots.** When the next home cannot be built, a small sign stands there: "No new homes", with a picture of stone or wood and "0/1". You see it without pointing at anything. Click it: a free home opens with the missing work marked. Once somebody makes the goods, the sign turns calm: "Next home 0/1".
  - The number of free places at the top turns orange, and the list "Cannot go on" says it in the same moment. Before, only the approval's box said so, and the list came a day later.
- **When food, firewood, water or shrine suddenly falls,** the game says why, once: "Food 67% to 0%. The first fish is on its way."
- **"Approve more plots with the brush"** is gone from the approval's box. It now says "every approved plot has its house", with a button for the Plots tool.
- **The list tells of now.** It was yesterday's list. It said there was no wood store when one had just been built.
- **"14 firewood in town: enough" was not true.** The wood lay at the woodcutter's door, and nobody could buy it. Now it says "14 firewood lie here: no wood store yet", with a button.
- **Food that is bought but not eaten yet.** The card says so: "Bought: eaten at sunrise". The box beside it no longer says that they ate fish and also got nothing.
- **Families who came today.** They have no food until the next sunrise. The card now says "Moved in today: eats tomorrow". Before, one box said "No food stall to shop at" and the Production screen asked for another fisher family, while fish lay on the stall.
- **"14 houses are ready to upgrade."** It now says what is missing: "9 houses could move up, but lime is missing." It says so once, not again for every house. The dark Upgrade bar shows a small picture of each missing thing.
- **The boxes under the numbers at the top** say for how many families, and why. Lines with an arrow can be clicked.
- **The Production screen** shows what is in store now, the same as the bar at the top. "The stock falls" now speaks of the same week as the numbers beside it.
- **After paying for a bigger house** the game says "Paid. The goods are on their way to the house." The card says the same. Before, one said the builders had started and the other that it waited for goods.
- When the game is not sure of the cause, it says nothing.
- No rule, price or number has changed.

## v1.561 · Lights on the water
**The evening of lights on the water** (Claude's own idea)

Once a year, in high summer, a town with a church or a chapel sets small lights on the water.

- **When.** On one evening in the third week of summer. That is every 16th day of playing: week 7, 23, 39 and so on.
- **What happens.** In the morning paper lanterns are hung on lines along the houses at the harbour. They are lit one by one before the evening bell. After the bell people come down by their own lanes, some with a child, some with a lantern. They stand on the beach, at the stairs and on the quay.
- When the first light is on the water, the bell rings once more. The lights drift out and burn down. Boats that lie in the bay have a lantern too.
- Around midnight people go home. In the morning nothing is left.
- **The game does not announce it.** There is no message and no reward. The town's book writes one line the first time. After that it writes one again only after three years.
- **No rule, price or number has changed.** Only people who are at home that evening come. Whoever still works goes on working. The fishing boats go out at midnight as always.
- At 5x and 10x it goes by faster. The bell rings only at normal speed, as always.
- The town needs at least 4 families, and people need room to stand by the water.
- **To see it tonight in your own town:** Menu, Test tools, tab Look, "Lights on the water: this evening". Click it before the evening bell at 18:24, then wait for the evening at normal speed. After the bell it counts from the next evening. If your town has no church or chapel, too few families or no room by the water, the button says so. Click again to switch it off. The town's book does not write about these evenings.

## v1.562 · Scaffolding fits its house
Plain faults that were met while testing.

- **Scaffolding after a load.** A house that is being made bigger stood in scaffolding two floors high after a load, even when the house had four floors. It stayed so until something else was built. Now the scaffolding is as high as the house at once.
- **Test tools, "New stonework".** Pressing it could give a script error in a town without drawn plots, and part of the piazza was then not drawn. Mended.
- **Test tools and the light sliders.** The open panel of the light sliders lay over the button "Dusk". Now the panel steps aside while the Test tools are open, and is back when they close. Where the screen has room for both, both stay.
- **Production screen, "Plant a terrace nearby".** The game was right: in the saved town of the checks the olive grower really has no olive terrace. The check was wrong, and is mended.
- **Black strips under houses** in two test pictures: they are not in the game as you play it. Only the simple renderer that the cloud uses for quick pictures draws them. Nothing was changed.
- New checks: `tests/stone_switch_test.gd` (the stonework switch) and `tests/qa/works_load.gd` (scaffolding after a load).
- Picture: `docs/progress/adam-feedback-2026-12-30/faults4-scaffolding.jpg`.
- **Scaffolding round a cottage.** A low cottage that was being made bigger had scaffolding four floors high, far over its roof. Now it ends just above the eaves.
- Its height comes from the cottage's own storeys (`storey_m` in `data/cottages.json`). Picture: `docs/progress/adam-feedback-2026-12-30/faults4-cottage.jpg`.

## v1.563 · The town's book draws, and a town has a window
Two things in the town's book, both Claude's own ideas: it draws and can be printed, and a town can have a window.

**The book as a real book (BOOK3)**

- The town's book has drawings now, in ink. The well on the first day, the first house, the first boat, the first pier, piazza, terrace wall and stairs, each church or chapel, a new town, and the town at 25, 50, 100 families and on.
- Every year ends with a drawing of the whole town, always from the same place, so you can leaf through and watch it grow.
- At most four drawings a year, and the one at the year's end. The last place is kept for something rare. Hunger, a family that left, a house taken down and a quiet season are never drawn.
- You notice nothing of it: no sound, no message, no flash. It is drawn in daylight; what happened late in the day is drawn the next morning. If nothing can be seen well from any side, there is no drawing.
- In the open book there is a new button, "A copy to print". It writes the whole book as a PDF for small pages (A5), with its drawings, in the game's own folder "books". The book then says where it lies, and a click on that opens the folder. An older copy is never written over.
- The first page has the town's name and its first and last year. Each year begins on a new page. While the town lives, the last page says "The book goes on."
- A town you started before this version gets drawings from now on. What happened earlier stays without one.
- The drawings lie in small files beside your saved games. If one is missing or broken there is just no drawing, and nothing else happens.
- No number in the game has changed, and the words of the book are the same.
- Numbers to turn: `data/town_book.json`, "drawing" (what is drawn, how many a year, from where) and "printed" (the page, the letters, the words).
- Known: a town on an island far from where you look can be drawn without its terrace walls.

**One window, all the years (WINDOW1)**

- A town can have a window now. Open the town's book: at the top left of its page is a small window with shutters. Click it, move the map until you like what you see in the frame, and click "This is my window".
- From then on the game takes that same picture once every season, at the same hour of the day. No buttons, signs or outlines are in it.
- Later the small window opens the pictures. Leaf with the arrows, the arrow keys or the wheel. The frame stands still and the next picture comes softly over the last, so you see only what has changed. Below it stand the season and the year, nothing else.
- "Another window" chooses a new view. A new row begins, and the old one is kept.
- Nothing is announced: no sound, no message. The town starts with a picture on the day you choose the view. Earlier years have none.
- Each picture is taken in ten strips, one in each picture of the game, so that you should not feel it. If the hour is missed, it is taken on a later day of the same season.
- The pictures are plain .jpg files in the folder "windows" beside your saved games, about 0.3 MB each: about 25 MB for twenty years of one town. If one is lost there is an empty sheet in its place, and nothing else happens.
- No rule and no number of the game has changed.
- Numbers to turn: `data/town_window.json` (size of the picture, strips, how softly one follows the other, the words).
- Picture of the drawings: `docs/progress/adam-feedback-2026-12-29/book3-drawings.jpg`; six years in one window: `docs/progress/adam-feedback-2026-12-30/window-row.jpg`.

## v1.564 · More tools and cards without a stop
- **More tools and cards without a stop.** The Pier tool, the house boxes, the production screen, the cards of the town, the dock, the trade post and the store house, the New town page and saving no longer make the picture stand still.
- **Pier.** How deep the water is round the town is worked out beside the game before the tool is taken.
- **Boxes.** The houses wait unseen while the boxes are shown, so they are back at once. Before, all of them were built again.
- **Saving** is written down beside the game. "Saved" appears when it has really been written. A save that is broken off halfway never takes the place of a good one: it is written under another name first.
- Leaving for a new game or another save waits until the save is written, and stays in the town if it could not be written.
- **Production screen**: the list is there at once, the side of the chosen good one picture later. **House card**: the photo of the house comes two pictures after the card.
- **Picking places for a store on the map**: the map turns grey when the shapes of all places are ready, a few pictures after the click.
- What is shown in the end is the same as before (14 pictures of cards, boxes, town and pier compared with v1.550: only the version number and what moves by itself differ).
- Still longer than wished: the boxes, when the snap setting of the zone tool was changed just before. The plots are then planned again in one go.
- Checks: tests/save_safe_test.gd ends the game by force in the middle of saving; tests/qa/boxes_same.gd and tests/qa/depth_same.gd compare what is drawn.
- **On Adam's PC** (his timing test, late town, High): the Pier tool 1.0 s before, 0.08 s now; picking a place for a store 0.48 and 0.08; boxes 0.22 and 0.05; saving 0.22 and 0.05. Of 56 things tried, 21 stopped the picture for more than 0.1 s, now 1.

## v1.565 · The far island's walls in the book
- A drawing in the town's book of a town on another island shows its terrace walls too, wherever you are when it is made. Before, they were missing while you were far away.
- The drawing now borrows the way of the town's window (WINDOW1): the far island is shown whole for one picture, on a layer that your own view does not see. Both use the same few lines, and never at the same moment.
- Not timed on a real graphics card yet. The estimate for a GTX 1050 Ti is 8 to 15 thousandths of a second, once for each drawing.
- Checks: tests/book_drawings_test.gd, tests/town_window_test.gd, tests/town_book_test.gd; tests/qa/book_drawings.gd in a real town (45 checks).

## v1.566 · Loading a big town: up to speed sooner
- After you load a big town the game should run at its usual speed at once. Until now it could be slow for more than a minute, with the clock standing still. The likely cause was found: the game threw away all the ways of the people that were saved with the town, because Git on Windows changes the line ends of our files. It now looks only at the words in a file. **Put right on 30 Dec, after two more tests on your PC:** a town saved there keeps all its ways, but it did so before this version too: its clock stands for about 1 second after a load, with v1.550 and with this one. The ways are lost, and looked for again, when a town is loaded for the first time after a new version, or comes from another computer. That is the case this version makes quicker.
- After a new version the ways do have to be found again, once. That takes about half as long now.
- After a load the people are back on the lanes sooner.
- Fewer small stutters in big towns. The top bar, the list of who is on the road and the drawing after a change in town now do their work in small parts, spread over several pictures.
- Nothing looks different and every number of the game is the same.
- **On Adam's PC** (271 families, High, 1x, against v1.550): in the first 20 seconds after loading 62 and 60 ms a picture, in the next 25 seconds 61 and **48**, after that 47 and 47: there his graphics card sets the pace. The late town is the same as before. A town saved on his own PC gains nothing more: it was quick already.

## v1.567 · The light by day, two rounds further
- **The light by day, two rounds further.** Your target picture is still the aim, and the first new light (v1.559) is the start.
- **No rose in the shade any more.** After the violet was gone, shade still leaned to plum. Now it is a plain warm brown-grey, all day, on plaster, stone and grass.
- **The sea has its blue back in the morning.** Its own colours are set apart from the rest of the picture now, so the town can be softer without the sea turning grey.
- **A town in the hill's shade early in the day is lighter:** about halfway back to how light it was before v1.559, and colours are a little stronger again.
- **From about 14:00 to 16:30 the shade is lighter.** At 15:00 the hill already covers whole towns while the light was still set for noon. That was too dark; it now glides over.
- **Late afternoon:** the shade a little lighter once more, colours a little stronger; sunny walls as before.
- **Noon** keeps its brightness. From half past five in the evening to about half past six in the morning nothing changes.
- **Both older lights are one click away:** Test tools, Look: "Light: before 30 December" and "Light: v1.559". F2 or moving a slider brings today's light back.
- **If you had kept slider numbers of your own, the game has forgotten them once more**, because they were set on top of the light before.
- It costs the graphics card nothing: only numbers changed.

## v1.568 · A new land: the real Vernazza
- **You can begin a game on the real ground of Vernazza**, one of the five towns of the Cinque Terre. **Menu, "New game: Vernazza".** The game closes and opens again by itself, then you stand there. "New game: Capraia" brings you back.
- **Nothing you had has changed.** A new game still starts on Capraia, and all four islands are as they were, to the last number.
- **It is the real place, at its real size:** the harbour behind its hook of rock, the castle's rock (34 metres high), the flat ground behind the harbour, the valley where the main street runs, and the steep slopes on both sides.
- **Why Vernazza and not Riomaggiore:** of the three towns I measured it is the only one with a real harbour and flat ground right behind it, so boats, a piazza and the first houses have room.
- **What is made up:** the back. The real mountain goes on up to 800 metres; here it drops into the sea over a wall of rock, and a low ridge closes the valley. So it is an island. The two rocks out in the bay are left out.
- **It lies where Capraia lies**, with Giannutri, Palmaria and Gorgona around it as always. There is room for about a third more families than on Capraia.
- **It can really be played.** A town was played there from the first well: 52 families after 46 days, a trading ship in the harbour, a boat out to Palmaria.
- **I chose** the three springs, the woods, the quarries, the clay, the fishing grounds and where vines and lemons grow.
- **Each saved town knows its land.** Load a Capraia town while you are on Vernazza and the game opens again on Capraia, and the other way round.
- The heights come from the Region of Liguria's own height map (free to use, also in a game that is sold; the Region is named in the credits).
- **A little heavier to draw than Capraia**, because there is twice as much land: about 10% from the usual height, 20% when all of it is in view. Capraia itself costs what it did.
- Pictures: `docs/progress/adam-feedback-2026-12-30/vernazza-1-real-and-game.jpg` and `vernazza-2-town.jpg`.

## v1.569 · Sea monsters on the old chart
- **Sea monsters on the old sea chart.** Beside each island that nobody has been to yet lies a monster. Chart the island and its monster fades away.
- There are six, drawn as on the charts of about 1540 to 1600: a sea serpent, a whale with two spouts, a sea horse, a great octopus, a giant lobster and a sea hog.
- Two pictures are always there, also when everything is charted: a pair of dolphins and a crowned siren with two tails. In two corners a head blows the wind.
- Same pen, ink and paper as before, with a thin wash of colour. All of it is drawn as lines by the chart's own tool, nothing is copied.
- Which monsters you have, where they lie and which way they look belongs to your game: they stay the same and are kept in the save. Another game has others.
- Nothing lies under a name, a coast, a route or a ship. When a boat sails over a monster, it dives and comes up again behind it. A new route over its place sends it to another one.
- They stand towards you when you turn the chart, as the towns do.
- To change them: `data/sea_chart.json`, part `beasts` (size, how near to the island, how strong the ink). The drawings: `tools/seachart/beasts.py`. After a change to an island's coast run `tools/seachart/draw_chart.py`: it also works out anew where the sea is free.

## v1.570 · Decorations
- The Build menu has a new tab, Decorations, with a picture for each piece: bunting, pale bunting, a string of lights, two lamp posts, two wall lamps, a lemon and a bay in a pot, and eight kinds of tree.
- They are free, stand at once and change no number in the game. The piece stays in the hand for the next one. R turns it, or changes the colours of bunting and pots. Ctrl+Z takes it back; the bin at the end of the row (or the Delete tool) takes one away.
- Bunting and lights are hung with two clicks: on a wall, on a lamp post, or on open ground, where a wooden post comes by itself. They hang in a curve, and higher by themselves where they would touch heads or carts.
- Wall lamps look for a piece of plain wall near the pointer, clear of doors, windows and shutters. Pieces on the ground follow the slope and cannot stand on a lane, before a door, on steps, or where people, mules and carts walk today. Nothing goes into the sea.
- When a house or a wall goes or is made bigger, or a lane is drawn, the pieces there move to the nearest place that fits, or go with it.
- At dusk they light with the town's other lamps: glowing glass and bulbs and a soft pool on the ground. Only the ten lamps nearest to you are real lights.
- Saved with the town; a new game starts without them.
- Numbers and words: `godot/data/decorations.json`. Rules: `scripts/decor.gd`, the tool: `scripts/decor_tool.gd`, drawing: `scripts/decor_view.gd`, the row in the menu: `scripts/decor_bar.gd`.
- Two asset sheets for Gemini, with the text to paste, in `docs/mockups/decorations/`. They are laid by `tools/run/decor_sheets.py` from pictures of `tests/qa/decor_sheet.gd`.
- Checks: `tests/decor_test.gd` (rules), `tests/qa/decor.gd` (in a real town), pictures: `tests/qa/decor_shots.gd`.

## v1.571 · Buy from the ship what the town cannot make
**What a town cannot make yet, it can buy (TRADE1).**
- The trading ship now also sells lemons (2 coin), wine (3), pottery (4), oil (5), clothing (5) and furniture (9): about three times what it pays you for them. It helps a town through until its own vines bear; making it yourself pays.
- You choose at the trading post what the ship brings. Nothing is bought by itself.
- The trading post has a new card in pictures and numbers: when the ship calls, how full its hold will be, what that costs of the purse, and a line for each good: how much lies here, the button that sells it, and - and + to ask for it.
- A good is either sold or asked for, never both. Buying always costs more than selling brings, so no coin can be made by sending goods round in a circle.
- The ship brings no more than is missing: what still lies unsold in the town is left out, and once you have makers of your own it brings only what they fall short by. So the buying fades by itself and never takes their work.
- What is bought is carried like everything else: from the quay to a store house and from there to the stall. A stall nearer than the store gets what it needs first, and when no store has room it goes straight to the stall. Furniture is fetched by the families at the store house or, when there is none in their reach, at the quay.
- While the ship brings a good, only the families that ask for it buy it. (Before, families who had not asked for wine drank two crates of every three.)
- You can now ask for up to 40 of a good (30 before). The hold is 40 for all goods together and the ship calls every second day, so for 29 families that want wine it is enough every other day. A large town cannot live on the ship.
- Clay, lime and flour had a price already but could not be asked for; now they can.
- When a family goes without: "The ship brings too little wine", or "Buy wine from the ship" where nobody could make it; a click opens the trading post. The graph says it comes from the trading ship.
- Checks: `tests/trade_test.gd`; the late town without winemakers on the ship's wine alone, saved with crates under way: `tests/qa/trade_buy.gd`; the card with real clicks: `tests/qa/trade_card.gd`.

## v1.572 · The evening of lights: people who bend, turn and sit
**The evening of lights on the water: the people live, and the lights drift like lights** (Claude's own idea, second go)

- **Whoever sets a light goes to the water and bends down for it.** In a family with a child it is the child who does it.
- **They look about.** Each follows a light with their head. Now and then two who stand beside each other turn to each other. A child may point at its light.
- **Nobody stands like the next one.** Some hold their hands together. A few sit: on the beach with their arms round their knees, or on the quay with their legs over the edge. At most nine in a town.
- **The lights gather and part** in a light breeze, another one each year. They go round boats, and none drifts on to the land.
- **Some burn out early, and one burns longest,** alone on the dark water until just before dawn.
- It is still the same quiet evening: no message, no reward, and no rule, price or number has changed.
- **To see it tonight:** Menu, Test tools, tab Look, "Lights on the water: this evening", clicked before the evening bell at 18:24.
- On that evening the game works 0.6 to 0.7 thousandths of a second more for each picture (measured on a test machine, not on your graphics card). On other days nothing.
- Not yet good: whoever is still at work can walk through the people who stand there, and in the dark ends of a harbour people are hardly seen.

## v1.573 · The goal box leads the way
The box under the goal now says the next step in one short line with a picture. Click the line and the tool is in your hand, or the work is marked.

- **The first steps, one at a time:** a well, a road, plots, the tick, the red hammer. Before, the box told a newcomer to use the brush, and nobody was told about the Plots tool.
- **Afterwards: what the town lacks now,** at most two lines: "No fish stall yet", "No woodcutter family yet", "Every home is taken: draw more plots". The answer comes from the same place as the line on a house's card. The box speaks of a terrace on the hill only when nothing basic is missing.
- **The price of homes.** While you draw or approve plots, a row in the box shows how many homes are free and what the others take, as pictures: stone 0/1, wood 0/2. The same stands over the big red hammer. After approving, the game says "4 houses approved. 1 must wait for stone and wood."
- **Plots that no road reaches.** The hammer passes over them. The box now says so and hands you the road tool: "No road reaches these plots: draw one".
- **Wood.** A new town starts without wood and stone. Its first 6 homes are free, and one of them must stand near woods (80 m), or nobody can cut wood. The box now warns while there is still a free home left: "No home near the woods: nobody can cut wood".
- **If all six stand too far away,** the town is not lost, but the way out is slow: save rent for a second well near other woods (8 stone and 50 coin, about 14 days). The box says so. No price, stock or rule was changed.
- **The food number in the first days.** "~67%" with the wave means: a part of it is only promised, from the first catch. Fish that lies in a larder now counts in the number. So it no longer falls to 0% when the town grows on its first day. The approval and all rules count as before.
- **The brush for approving** now says when there is nothing to approve yet.
- New checks: `tests/goal_box_test.gd` (the prices), `tests/qa/goal_box.gd` (plays a new game with real clicks and does only what the box says), `tests/qa/no_wood.gd` (a town far from the woods), `tests/qa/first_food.gd` (the food number, hour by hour), `tests/qa/goal_time.gd` (how long the looking takes). Words and numbers: `data/goal_box.json`.

## v1.574 · Where the wells reach, and where a cistern goes
- **Cottages stop at level 2, for good** (COT2, Adam: "Cottages stop at level 2 yes"). Before, that held only while their water came from a cistern: a cottage that a later well reached went on to levels 3 and 4, the town paid, and nothing was seen, because the model has two levels. Now the house's card says "A country cottage goes no higher than level 2", it is never marked ready, and builders already at work on a third level are called off and paid back.
- **New cottages keep out of every well's reach with their front door**, not only with their middle. At the edge of the reach a cottage could count as a house by the well.
- **With the plots in hand (drawn or approved) the ground no well reaches is grey, with thin lines through it.** It is the plots' own rule, the walk along the lanes, asked of the ground every 4 metres. The legend says how far the walk to the well is from where the pointer rests ("Walk to the well: 37 of 140"). The coloured edges along the lanes are now only for the Roads tool, so there is one language at a time.
- **With a cistern in hand:** green with a full disc = homes can come up round it; yellow with a half disc = its homes would be too far from the market. No colour = a well reaches it, no home has room there, or something is in the way. These are the colours and discs of the fertility view.
- **"Too far from the market" is a warning, not a ban.** No rule ever stopped such a cistern. Its homes would stand further than a family walks to the food stalls (220 by the lanes, `households.json` needs.food.reach). The words beside the building in hand say so too, also when a well reaches the spot, no lane is near, or no home has room.
- A small legend at the left shows each look with its words.
- It is worked out in small pieces, only while one of these tools is in hand, and kept until a lane, a well, a stall or a house changes. Aimed at 5 thousandths of a second a picture; a few single pieces take 8 to 25 (GitHub's machine, no graphics card) when the tool is first taken: `late` half a second in all over 36 pictures, `town270` nearly a second over 73. Not timed on Adam's PC.
- Numbers and words: `data/water_line.json` "ground"; `data/cisterns.json` "worth_...". Code: `scripts/well_ground.gd` (sums), `scripts/well_ground_view.gd` and `shaders/field.gdshader` (drawing).
- Checks: `tests/cistern_test.gd`, `tests/cottages_test.gd`; `tests/qa/well_ground.gd` in a real town (the ground against the rules, spot by spot).

## v1.575 · Land ahoy!
**Land ahoy! (AHOY1)** When one of your exploring boats comes near its island, you are told, and the news waits for you.

- **When:** when the boat has 90 metres of its own course left, about three quarters of a minute before it is there at 1x. On a very short way not before it has 60 % of it behind it.
- **What:** two strokes of a ship's bell, and at the right edge of the screen a round green button with a telescope. The words "Land ahoy!" and the name of the island stand beside it for nine seconds; later they come back while the mouse is on it.
- **A click takes the camera there,** out of the old sea chart too, if that is showing. The button stays until it is clicked, or until the second sunrise. Once the boat is there, it says "Giannutri, charted".
- **The line of text of before is gone** when the button has told you: nothing is said twice.
- The button keeps clear of every box, sign and card. If one is in the way it moves down, or to the left edge; under a very big card (the dock's, Production) it waits until that is closed.
- The bell obeys the slider and the switch "Sound of the place" in the Menu, and rings at every speed. Two islands in the same moment: two buttons, one bell.
- It is saved with the town: a loaded game shows its button again, without the bell. A new game has none.
- **The bell** is a real recording, given to everybody by its maker (CC0): craigsmith, "S29-12 Ship's time bells", freesound.org.
- Numbers: `godot/data/news.json`. More good news can use the same button: a kind in that file, a white picture in `godot/ui/news/`, and one line where it happens: `News.tell("land", key, where, "second line")` (see `scripts/news.gd`).
- No price, hour, stock or rule changes.

## v1.576 · No long stop after a load
After a load the picture stood still about four seconds into play: two seconds on Adam's PC, nearly all of it the boats' courses for the whole day. In a big town ten shorter stops followed, from the carriers.

- **The boats.** Nothing is worked out in one go any more. In the first picture every boat takes the course it had when the town was saved. If the save has none, boats that share a course start side by side. The real courses follow a little in each picture, and no boat jumps: one that is at sea keeps to its course until it is home.
- **Why it took so long.** The courses were worked out twice: once at the load, and once more as soon as the plan of the day was there (10 to 20 seconds later). The first time was thrown away. It is left out now.
- **The carriers.** One long way round the terraces of a big town took up to a quarter of a second in one picture. Such a way is now looked for over several pictures. Until it is found, the carrier goes on along his old way, or comes into the picture a moment later. The same holds after a new lane or building.
- Nothing counted changes: no catch, load, price or trip.
- New checks: `tests/qa/after_load.gd` (the first minute after a load, picture by picture: no picture may do the boats' or the carriers' work in one go, and no boat may jump) and four in `tests/sea_traffic_test.gd` (one way at most in a picture, and the same answer as in one go).

- **On Adam's PC (test 080, late town, High, 1x):** the longest stop after the load fell from 2.47 to 0.48 seconds; the boats' share of it from 2.0 to 0.04. After the first minute neither version stood still for over 140 ms in seven minutes; the usual picture was 40.1 ms before and 41.0 after, one run each.

## v1.577 · Gulls behind the boats
- **Gulls follow the fishing boats.** Three to seven fly behind a boat that has fish aboard, more the fuller it is. They come one after the other, go with it to the quay, and when the fish is ashore they break off one by one and fly out over the sea.
- They fly as gulls do: long glides and a few beats, leaning into the turn. Now and then one hangs in the wind beside the mast, and now and then one drops to the water and is up again.
- Only the three boats nearest to what you look at have them. A boat that comes home with nothing has none. A man who lands fish on the beach has two.
- **A few sit about the harbour:** on the rail posts of docks and piers, on the outer edge of breakwalls, and on two or three ridges near the fish stall. They look round, take a turn in the air now and then, and fly up when somebody comes too close or a boat passes. If their house is changed, they are up and look for another place.
- None at night: the first are there soon after six in the morning, the last leave around six in the evening.
- They fly round sails, masts, houses and hills. In a pause they stand still with the water.
- **One old fault went with it:** gulls cried when bread, lemons or wine came ashore too. Now they cry only for fish, so where you hear them over a landing, there are gulls to see.
- All gulls are one drawing and their wings are moved on the graphics card. From high above there are none and nothing is worked out.
- Numbers: `data/gulls.json` (how many, how large, how fast, where they sit; "on": false takes them all away). `--nogulls` starts the game without them.
- Checks: `tests/gulls_test.gd`; in a saved town `tests/qa/gulls.gd` with `--check`, `--cost` or `--gullpics=<folder>`; the bird alone `tests/qa/gulls_bench.gd`.

## v1.578 · The map of light, to try
- **A map of light, to try: Test tools, Look, "Map of light".** It is off when the game opens; the light you know stays as it was.
- With it on, shade knows where it is. For every metre round the town the game works out how much sky can be seen from there, and how much sunlight comes back from the ground and the walls.
- Look for it in a lane at noon: the shaded wall across from a sunlit one gets warm light from it. Lanes the sun does not reach are a little darker than before, open shade a little lighter.
- The grey seams round windows, corner stones and arches are gone, because the "dark corners" are not drawn meanwhile. The price: close by, there is less shade under a balcony or a cornice.
- It comes with a slow fade, after a short wait. When something is built, only the part round it is worked out again; when the sun has moved, the sunlight part.
- By day only: evening, night, lamps and the sea are as before.
- It should be faster at High too, but that is still to be timed on your PC.
- It is not kept: the next time the game opens it is off again.
- For us: `scripts/shade_map.gd`, numbers in `data/shade_map.json`, rules in `tests/shade_map_test.gd`; `tests/qa/shade_map.gd` takes the pictures, `shade_map_ways.gd` goes through building, another town, a load and a new game, `shade_map_time.gd` measures.

## v1.579 · Unknown sea lies under a cover
**The unknown sea is covered (FOG1).** You no longer see where the islands are before a boat of yours has been there.

- **In the world:** a plain, calm grey-blue cover with a soft edge lies over all the sea nobody has seen, as in other strategy games. The islands under it are not drawn at all, so nothing pokes out, from any height. Your island and about 110 metres of water round it are open. At night the cover is dark like the rest.
- **Your boats open it.** Every boat of yours (exploring, on a route, fishing, founding) clears about 50 to 100 metres round it, so an exploring boat draws a track into the cover. When it gets there, the island and its waters open from the boat outward in about a quarter of a minute. What was seen once stays open and is saved with the town. The trading ship opens nothing: it comes out of the cover and goes back into it.
- **When every island is known** the whole cover goes, and it costs nothing more.
- **Nothing tells where they lie.** The old sea chart shows bare paper there, with "Terra incognita" written loosely and four sea monsters anywhere in the unknown (no longer beside the islands). The dock's map has the same cover. Until a boat arrives an island is called by its side of the sea: "the north-east". What grows there and when the boat will arrive are not told either; when it is home again is.
- **The small map** has no buttons for unknown islands, the number keys do not fly there, no surf is heard, and no sign stands there.
- A click on the cover says how to explore it. Prices, hours and what boats can do have not changed.
- **Switch:** Test tools, Look, "Cover over the unknown sea". Off = as in v1.567. Numbers: `godot/data/unknown_sea.json`.
- A town saved before this keeps its islands open, with a way to each.

## v1.580 · Chapel, store house and cottage on a plot of four corners
**Three placed buildings can lie on a plot of their own (YARD1, built in the project chat).** Adam: "id like a version of some placed buildings to test doing in 4 corner plot version".

- **How:** Build, then the chapel, the store house or the cistern. Two pictures stand over the bar: the building only, as always, or on a plot of four corners. Four clicks draw the plot; before the fourth you see the building, the walls, the steps, all that gets in, the size and the whole price.
- **The bigger the plot, the more gets in.** Chapel: a paved forecourt, benches, cypresses, urns, lemon trees. Store house: a wide gate, crates, barrels, logs, stacks. Cottage with its own cistern: rows of vegetables with basil next to the house, lemon, fig and olive trees.
- **The cottage** only goes where no well reaches; its cistern is for that home alone, and it stops at level 2.
- **On a slope** the plot is cut into terraces with steps between them. Very steep ground is refused, and it says so.
- A plot costs a little coin and stone for each square metre; half comes back when it is deleted, all of it with Ctrl+Z.
- **Mended:** a store house taken away while goods were on their way to it stopped the picture of the carriers.
- Numbers: `data/own_plots.json`. Notes: `claude/yard1-notes.md`.

## v1.581 · The game tells how smooth it runs
The game now writes down how smooth it runs. A published study found that the usual picture says little about that, and the slowest 5% of the pictures nearly all.

- **The counter** in Menu, Graphics shows both: `24 a second · slowest 5%: 18`. The second number is the one you feel. It is good when it is at least four fifths of the first.
- **The freeze log** (`freeze_logs` in the game's folder) writes down every stop from a tenth of a second on; it was a quarter. A stop that comes a few seconds after its cause now says what happened last ("0.3 s after: a building placed").
- Every minute it writes the usual picture, the slowest 5% and the number of stops. When another town is loaded, a new game begins or the game closes, a line `SUM` follows for each speed, and one that says what the stops were made of. So every evening of play becomes a measurement.
- What was "the rest" is now two things: work that had waited for the next picture (people looking for their ways, for one), and what is left.
- Loading is told apart, and pictures with another window in front are not counted. The counting costs two or three thousandths of a millisecond a picture (cloud).
- A fixed round of five and a half minutes for Adam's PC, always the same: `docs/reports/smooth.md` says what is in it.
- Nothing in the game itself changes. The stops are mended in the next step, longest first.
- New check: `tests/smooth_test.gd`.

## v1.582 · A new town begins with a small store
Every new town begins with a small store: 8 stone and 12 wood. You see it in the top bar on the first day.

- **The first town simply has it.** The well costs what it did, and the first six homes are still free. The store pays for six more homes, so twelve can stand before you need a woodcutter.
- **A later town gets it from the old town,** together with the well's stone, by lane or by boat. Founding now takes 16 stone, 12 wood and 50 coin in all, and more stone where the ground slopes. By lane it takes at least four days (before: two), because the carriers bring 4 stone and 4 wood a day.
- **By boat you usually need one gozzo more,** or one tartana. The page "New town" at the dock shows wood as a row of its own.
- **If the old town has no wood, the site waits and says so:** "The new town's site waits: Porto Vecchio has no wood." The trading ship sells wood.
- **Nothing is lost.** Take the site away and all that was brought comes back. Before, 15 coin came back on top, out of nowhere; that is mended.
- **The trading ship never buys the first store:** it always leaves 8 stone and 12 wood in a town (before: 6 and 6).
- **How much easier it gets,** in a test town near the woods: twelve families on day 5 instead of day 8. On Vernazza: 20 families on day 8 instead of 12.
- **Wood still matters.** If no home is near the woods, the town now stops at twelve families instead of six. The box under the goal warns until then, and says how many more homes the wood pays for.
- Your numbers: `store` and `wood_per_day` in `data/towns.json`.
- For checks: the game's flag `--nostore` begins without the store, as before. New: `tests/qa/start_store.gd` (the start, day by day) and `tests/qa/start_shots.gd` (the pictures).

## v1.583 · The decorations as on your sheet: lamps, bunting, lights, pots
- The ten decorations that are not trees are made anew after the sheet Adam had refined. What stands in a town stays where it is: names, sizes, places and hanging points are the same.
- Lamps: cast-iron posts with a stepped foot, a fluted lower part and collars; scroll work on the arms; lanterns with a curved roof, a finial and small feet. Their glass is pale amber by day and shows the bulb and the bars behind it. It burns only from dusk.
- The plain wall lamp has a riveted plate, a strut and a ring. (The houses' own wall lamps are the old ones still.)
- Bunting: woven cloth with a hem and a sewn sleeve round the line, a tassel at each tip, and a cord tied at both ends. The pale one has a scalloped edge.
- String of lights: dark sockets and thin glass bulbs with a wire inside.
- Lemon and bay: a thicker pot rim with lime stains, larger leaves, a softly bent stem, more lemons. The same two pots stand in yards and gaps, so they change there too.
- Wooden post: grain along the post, iron pins, wire round its head.
- Each lamp is one surface now (three before). From about 17 metres Godot takes a simpler copy, from about 45 metres a simpler one still (`kit/props/decor/decor_import.gd` says from where).
- Putting one more piece no longer stops the game. The search for a free spot asks the cheap questions first and looks at the heights last; lines, pools of light and shines are drawn anew only near the new piece; and the models are fetched when the tool is opened.
- At night the ten real lights reach 7 metres instead of 8: hardly to be seen, and less for the graphics card to do.
- Models: `tools/kit/props/decor.py` (the pots: `tools/kit/props/plants.py`), shaders `decor_iron`, `decor_flag`, `decor_glass`, `decor_bulb`, `decor_rope`, colours in `data/decorations.json`. No new textures.
- Checks: `tests/qa/decor_click.gd` (what a click costs), `tests/qa/decor_parts.gd` (what each part costs at night).

## v1.584 · A lighter roadside shrine, and two more to choose from
**The roadside shrine is lighter, and there are two more to choose from (SHR1, built in the project chat).** Adam: "The first version of the 3 shrines are all approved and okay to be put into the ground".

- **With a shrine in hand** three small pictures stand over the bar and beside the pointer: the stone one, the plastered one and the one with a gate. Click one, or press 1, 2 or 3. All cost the same as before.
- **Shrines that stand already** become the lighter stone one: 1,066 triangles where there were 20,584, and one piece to draw in place of 18.
- **Under each** lies a small footing of rubble; the white slab is gone.
- Which one it is, is saved with the town (`look`). The three are made by `tools/kit/props/shrines_placed.py`; more in `tools/kit/props/SHRINES.md`.

## v1.585 · The tuna come past in spring
- **The tuna run.** Off Liguria nearly all tuna come between April and June. So in spring weeks 2, 3 and 4 and in the first week of summer a tartana now brings 7, 10, 10 and 7 tuna a day. In every other week it brings 5, as before.
- It is a gift: no week brings less than it did. A town without a tartana plays exactly as before, and nothing else about the seasons has changed.
- **What you see:** a small tuna beside the season in the top bar in those weeks (the mouse on it says how many), more tuna aboard the tartanas and on the stall, a line in Production, and once a year a line in the town's book.
- **To make the most of it:** a salting house with salt in it before spring. Without salt most of what is too much spoils. One salting house takes 20 fish a day.
- To look at it without waiting for spring: Menu, Test tools, "Tuna run: in spring". One press: every week. The next: off.
- For us: numbers in `data/trades.json` (`fleet.run`), rules in `scripts/tuna_run.gd` and `tests/tuna_run_test.gd`. `tests/qa/tuna_year.gd` counts a year with it and one without (`--notunarun`), `tests/qa/tuna_shots.gd` takes the pictures.
- When they come is from a published count at the net of Camogli (`docs/research/README.md`, 4). How many a tartana brings is picked.
- A better fed town also gets richer. With 10, 15, 15 and 10 a day coin lay about in the scripted game for 36 days, where 12 are allowed; so the run was made smaller. Together with the new start (8 stone, 12 wood) it is 3 days now. With the tuna switched off it is the same game as before, to the last coin.
- The boat upgrade of a fishing house says what a tartana brings today, so in those weeks it says more than 5.
- A salting house that has salted its 20 fish says it was full, and no longer "no salt".

## v1.586 · Harbour works take long
**Harbour works take long.** A quay, a pier and a breakwall no longer stand the moment they are paid for.

- **The masons lay a fixed length a sunrise.** A short pier takes 1 sunrise, a quay of 40 m takes 4, a breakwall of 100 m takes 16. The tools say so while you draw ("4 sunrises of work"), and a work's card says how many are left.
- **A breakwall takes three times the stone:** 6 for every 2.4 m, it was 2.
- **They work by daylight, stone by stone, from the land outward.** Without stone they wait, and the card says so.
- **A finished stretch works at once:** the calm water grows with the wall. Boats tie up at a quay or pier when all of it is done.
- **The roped yard:** pegs and a rope on open ground beside the work. It appears by itself. Carriers and carts bring the stone and wood there, a boat that lands some close by puts it straight in, and the masons fetch it from there. It goes when the work is done.
- **Boats keep off the whole wall from the first day,** so none is caught by it half way.
- **Taken away half built:** half of what was laid comes back, and all of what was not laid yet.
- **The boat ramp and the dock are as quick as before,** so a new town can still be reached.
- Numbers: `data/harbour_site.json` (`masons`: metres a sunrise; `yard`: its sizes), `data/breakwall.json` (`stone_per`). `"on": false` in `masons` gives the old way back.
- Check: `tests/qa/harbour_works.gd` builds all three, saves and loads half way, and takes one away.
- Picture: `docs/progress/adam-feedback-2026-12-28/harb1-harbour-works.jpg`.
- The scripted game builds its pier on day 65 a little later now, because the masons need their time; where its houses stand is the same.

## v1.587 · The lighthouse brings boats in at night
- **The lighthouse does something.** Without a lit lighthouse a boat that would tie up after dark lies off the harbour, its lamp lit, until first light. With one it comes in at any hour.
- It holds for boats on routes, boats that found a town and boats home from exploring. The trading ship always comes by day, so it never has to wait. Fishing boats and the boats of outposts know their own harbour and come in as before.
- **Somebody keeps the light:** one grown-up of a house without a trade, at night only, so nobody is taken from other work. When that family gets a trade, another free one takes over. With nobody free the light is out, and a small sign over the tower says so. Its card names the family.
- One lighthouse is enough for a whole town. It costs 60 coin and 8 stone, and 1 coin each rent day. The second height is still free and for looks.
- At night the lantern is warm, with one slow, faint beam. A waiting boat has a lamp at its stern.
- On the dock card a boat that waits has a small moon at its picture: "Waits for daylight".
- Nothing is lost by waiting: every trip still sails, and the boat ties up a little after first light. Where it lies is part of the day's plan for all boats: clear of rocks, of the other boats' ways and of one another.
- To change it: `data/lie_off.json` (`on`, where they lie), `data/lighthouse.json` (light, beam, words), `data/coin.json` (price). For the code: a second reason to wait, such as rough water, is one more small function in `scripts/lie_off.gd`: a boat then waits until both are over.

## v1.588 · The evening of lights: people go round each other
**The evening of lights on the water: people go round each other** (Claude's own idea, third and fourth go)

- **Whoever is still at work goes round the people by the water,** and mules and carts do too. They begin to step aside a few metres before, never through a wall, off a quay or into the water. Their way, their hours and what they carry stay exactly as they were: only the figure steps aside.
- **The people of the evening find their places like people do.** Who comes first stands so that the others can still get past, and they keep off the lanes where there is room. Families no longer walk inside one another on the way down and home.
- **Counted through the whole evening** in two towns: walking through somebody who stands there happened 169 and 236 times before, now 5 and 11 times, nearly always only a brush.
- **Whoever is passed closely turns the head.**
- **Sitting down is softer:** the back stays up, and one hand goes to the ground first.
- **In the dark ends** those who have a lantern or small lights before them are a very little warmer in the face. Nothing else gets brighter.
- Mended: where a harbour ends in a wall, some went down through the wall to set their light.
- Still no message, no reward, and no rule, price or number has changed.
- **To see it tonight:** Menu, Test tools, tab Look, "Lights on the water: this evening", clicked before the evening bell at 18:24.
- Not yet good: in narrow lanes two can still brush each other, and in some harbours a few people fewer find a place (184 instead of 195 in the big test save).

## v1.589 · Trees that take years
What you plant on a terrace now has to grow. A year is 16 sunrises.

- **Lemons** bear after 1 year, **olives** after 2. **Vines** give nothing in their first year, a third in the second, two thirds in the third and all after that (about 3, 5 and 8 wine a day from one family).
- The plants start small and grow in steps. A vine's stake stands at its full height from the first day.
- Click the terrace, or the house that lives of it: a green bar fills up year by year, with the fruit at the end of each, and beside the little sun stands how many sunrises are still to go.
- Until then the family carries for the town, like one without a trade. The lines about what is missing say "First harvest in 9 sunrises" and offer to buy it from the trading ship.
- The age belongs to the ground. A wall made longer: the old piece bears on, the new one has to grow. Another height keeps the trees. Another crop starts from nothing, unless you put the old one back before the next sunrise. Pulled down and laid again starts from nothing; Ctrl+Z brings the old trees back.
- Terraces in older saves are full grown.
- Numbers: `godot/data/terraces.json`, under `crops`: `bears` of each crop has one number for each year (0 = nothing, 1 = all). Rules: `scripts/terraces.gd`; the bar: `scripts/growth_bar.gd`; check: `tests/grow_test.gd`.

## v1.590 · A camera button (F3)
**One click or F3, and only the town is left** (PHOTO1, from the six players; made in Claude Duet, joined here)

- **The small camera beside the date, or F3:** every panel, badge, ring, line and the word "Paused" go. The game stands still.
- **A slider for the light:** it moves the sun and nothing else; no time goes by. The view is turned, moved and zoomed as always.
- **Save picture, or Enter:** one large picture, 3840 dots wide, in a folder of its own (`photos`, beside `books`). The folder button opens it. No picture is ever written over or cleared away.
- **The book button** puts the last picture in the book of the nearest town, under this week. It takes no line's room and is left out of the printed copy.
- **Esc, or F3 again:** everything is back as it was: the hour, the speed, the camera, the open card, the lane half drawn.
- The strip fades three seconds after the mouse last moved. It does not open over a question or a fault report.
- Mended beside it: after loading a saved town, the plan of the boats' ways could break off with a script error when a boat came in from its night place (since v1.587).
- To change it: `data/photo.json` (`key`, `wide`, `rest_s`, `on`).
- **Not timed on Adam's PC.** Saving draws the town once at four times the usual size. If that stops the game too long: `wide` to 2880.

## v1.591 · Up to the sea: store houses and Fill a gap
Adam, 30 Dec 2026: "remove restriction of having storehouse too close to the sea, or fill in too close to the sea. shouldn't be able to go into water though."

- **Store house:** it may stand right by the water: its lowest corner 0.3 m above the sea is enough (0.8 before). The one with a working yard keeps 0.6 m from the water (2.5 before).
- **It no longer goes into the water:** building it out over the sea on a stone footing is switched off (`data/water_build.json`, `kinds`). The osteria and the trade post still can.
- **Fill a gap, by the sea:** ground beside the water is a gap of its own now, up to about a metre from the water, and takes only what suits a shore: **net yard** (a gozzo on land, nets, pots, oars), **benches by the sea**, **a bench by the sea** and the fishing gear. All made of things the game had already.
- Inland gaps end where they did, so no garden comes down to the beach.
- To change it: `data/gaps.json`, `water` (how near) and `sea` (where the shore begins); `where` in each filling.
- The paving round a placed building still keeps 6 m from the water, so a store house on the beach stands on bare ground.
- The scripted game alone may still build its store house over the water, so that this way of building stays tried out.

## v1.592 · What is coming, beside the clock
**Something to look forward to** (COMING1, made in Claude Duet, joined here; Adam, 30 Dec 2026: "Build it")

- Small pictures beside the clock: the trading ship, the tuna, a feast, an exploring boat on its way home. The nearest comes first, four at the most.
- A gold frame means today, a moon this evening. A click goes there.
- It only reads the rules and saves nothing. The tuna show only in a town with a tartana that fishes.
- To change it: `data/coming.json` (`on` switches it off). Rules `scripts/coming.gd`, drawing `scripts/coming_row.gd`.
- Left out for now, at Adam's word: the half-built breakwall.

## v1.593 · Rings only when they are wanted
**A cleaner map** (RINGS1, made in Claude Duet, joined here; Adam: "Fish never needs to display")

- **Fish is never marked**, near or far. Anchovies show only with Functions, or as a round icon from far off.
- Clay, stone, woods, springs and the rest show their rings only while a tool needs them, or a line of the goal box speaks of them. With a function's brush in hand only the spot of that work shows.
- Build asks the rules: a building that needs a spring shows the springs.
- The round icons from far off are as before, without the fish. Map layers still switches them.
- No rule changed. To change it: `data/map_layers.json`, `marked`: `never`, `tools`, `goals`.

## v1.594 · A neighbour town across the water
**What your town can become** (NEIGH1, the look; made in Claude Duet, joined here)

- A small town of tall houses on its own rock off Porto Vecchio, about 100 m across the water. A new game on Capraia opens with it in sight, and the unknown sea is open round it from the first day.
- **On by default** (Adam, 30 Dec 2026: "neighbour comes switched on by default, can switch off if wanted"). **To switch it off: Menu, Graphics, Neighbour town, Off.** It goes at once, the foam round its rock too, and the choice is remembered.
- It is a picture of a town: nobody lives there, nothing of it is saved, no trade yet. Boats steer round its rock, also while it is switched off.
- Lamps and windows are lit at night, and its moored boats ride the waves.
- **Not timed on Adam's PC.** From close by it draws 6 to 12 times as many triangles as the same view without it. If it is slow: switch it off, or make it lighter in `data/neighbour.json`, `draw`.
- Start words: `--noneighbour`, `--neighbour`. Making the town again: `tools/neighbour/`, `tests/qa/neighbour_make.gd`.

## v1.595 · The harbour mirrors houses, boats and lights
**Low over calm water the town lies on it** (MIRROR1)

- Calm water near land mirrors houses, boats, piers and the hill behind them when the camera looks low over it. After dark lit windows, lamps and the feast's lights lie on the water as long broken streaks.
- It mirrors as much as calm water really does: about 4% from 38 degrees above, 14% from 20, 40% from 8. The blue of the sky gives way there, so the water shows its own colour more.
- From the usual height nothing of it is worked out: it fades out between 25 and 36 degrees of tilt and is then left out of the whole picture.
- How: the sea itself is as it was, but for one line that marks where water is seen (a stencil mark). A thin second sheet in squares of 64 metres lies over the water near land. For each spot it follows the look on after the water, 14 steps through the picture that is already painted, and lays what it finds over the sea. Nothing is painted twice.
- What is outside the picture or hidden cannot be mirrored: the mirror fades towards the picture's border and at the end of a row of houses. Behind a boat it takes what lies just beside it.
- What stands under the cover over the unknown sea is not mirrored.
- Only within about 110 metres of land and 380 metres of the eye; on open, rough water a little more than half of it.
- New row "Mirror on the water" in Menu, Graphics: on in Medium, High and As now, off in Low. For comparing from the start: `--graphics=mirror:off`.
- Numbers: `data/sea_mirror.json`. Files: `scripts/sea_mirror.gd`, `shaders/sea_mirror.gdshader`; called from `main_land.gd` (`_mirror_begin`).
- Not in it: the soft glow round lamps, smoke and other see-through things, the big swell. The town's window and the pictures in the book are painted without it.
- Checks: rule test `tests/sea_mirror_test.gd`; pictures `tests/qa/mirror.gd` (with `tests/qa/sea_bench.tscn --views=` in small, without the game).
- Time on Adam's PC (GTX 1050 Ti, High, town `late`), measured with 20 steps: nothing from the usual height, 2.3 to 3.0 ms low over the harbour (about 1.0 of it is Godot copying the picture). The aim was 2. After that two savings: 14 steps, and no work where under 1.2% would be mirrored. **Not timed since, and not timed together with the neighbour town.**
- Still to do, its second round: the calmer the water, the clearer the mirror (Adam, 30 Dec 2026).

## v1.596 · Fewer stops after a building and after a load
(SMOOTH1)

Two of the stops that the new round found on Adam's PC are mended. Nothing looks or works differently.

- **After you set down a building** the game no longer stands still to work out anew who can walk where. It now does so a few questions at a time, with a picture in between. In the cloud the longest picture after a building went from 250 to 411 ms down to 57 to 96 in a town of 271 families, and from 76 to 104 down to 37 to 70 in the smaller one. After one of the six buildings a longer one is left (about 150 and 105 ms): the neighbours' yards, which are other work. At 10x in the large town it helps only about half the time: when a carrier asks for a way before the new map is ready, the old stop of about a quarter of a second is still there.
- **In the first seconds after a load** the people of the streets, the carriers and the day's plan now share one allowance in each picture; each had its own. The long pictures there are 5 to 20 ms shorter (cloud), and in the large town the carriers are out after 7.0 s instead of 8.5. The one long stop right after the load is still there.
- The walking map that comes out is the same as before, checked in both towns.
- Not timed on Adam's PC yet. The list of what is left, longest first: `docs/reports/smooth.md`.
- New: `tests/qa/place_stop.gd` (six buildings, one after another, and how long the pictures take after each).

## v1.597 · The map of light stops the game less
(LIGHT2)

- **"Map of light" should stop the game far less when you switch it on.** The first time on your PC it stood still again and again, up to three seconds at a time. The game needs a second version of about 75 of its shaders (small programs for the graphics card), and it waited for each one.
- Now they are made ahead, one after another, while the light you know stays in the picture. The button counts along: "getting ready (31 / 76)".
- **The price: the first time after an update it takes about three minutes before the new light fades in.** Go on playing meanwhile. After that your PC keeps them, and it should take well under a minute.
- Loading a town takes no longer than before.
- The short stop just before the new light came, up to three tenths of a second every time, should be gone too.
- All this is still to be timed on your PC.
- A new kind of thing that comes later in the game keeps its old light until its own version is ready.
- For us: numbers in `data/shade_map.json` under "ahead"; `tests/qa/shade_map_first.gd` measures.

## v1.598 · Riomaggiore and Manarola
(CT2)

- **Two more real towns to begin a game on: Manarola and Riomaggiore**, cut out where you circled them. In the **Menu** there is now one row, **New game on: Capraia, Vernazza, Manarola, Riomaggiore**. The one with a frame is where you are now. A new game still starts on Capraia.
- **Manarola has its real size.** The cove, the headland beside it, the street that climbs from the cove round the foot of the hill (12 to 40 metres up), and the hill of the vineyards above it. Only the last 15 metres of the headland are cut off.
- **Riomaggiore is shrunk to 70%**, in height too, so its slopes are as steep as the real ones. Both valleys, the ridge between them and the rocky shore are in.
- **The ground is the limit.** No flat ground was added. In a test game Manarola's street held 29 houses with 55 families; Riomaggiore's first valley was full at 15 houses with 27 families. Its second valley has a spring too, for a second town.
- **The shores differ:** Vernazza has room for many gozzi on the beach, Manarola for 3, Riomaggiore for 2. A dock in the same cove covers about one of those places. In all three a dock can be built and the trading ship gets in.
- **What is made up:** the back. The hills keep their tops and then drop into the sea over steep rock with ledges, up to about 125 metres high at Manarola. So no slope you circled is cut in half.
- **I chose** the springs, woods, quarries, clay, fishing grounds, and where vines and lemons grow.
- **The trade post no longer stands on a bare grey slab.** On sloping ground its stone foot lay askew under it. Now it is turned with the building, of rough stone, and paved. This holds on every land.
- Capraia, Vernazza and the three other islands are as they were, to the last number.
- Pictures: `docs/progress/adam-feedback-2026-12-30/manarola-1-real-and-game.jpg`, `manarola-2-town.jpg`, `riomaggiore-1-real-and-game.jpg`, `riomaggiore-2-town.jpg`, `lands-menu.jpg`, `lands-fog.jpg`.
- **The unknown sea lies under its cover on these lands too:** your land and the water round it are open, the other islands are hidden until a boat gets there.
- **The small sign "No new homes" no longer takes your clicks** while you mark out plots.

## v1.599 · A screen for a new game
(START1)

A new game now begins with a screen of its own, mostly pictures.

- **It is there when you open the game,** and Menu, "New game" opens it too. Click a land, click Calm, Normal or Hard, then Start. Esc or the cross goes back, and nothing has changed.
- **Four lands:** Capraia, Vernazza, Manarola and Riomaggiore, each with its picture from the air. They were buttons in the Menu; now the Menu has one button.
- **Calm, Normal and Hard** differ by one thing for now: the stone and wood in the first town's store. Calm 16 and 24, Normal 8 and 12, Hard 4 and 6. Normal is exactly the new game you had. More will follow as it comes into the game; no card promises anything that is not there.
- **"Change" shows small pictures:** the store, and where a well can stand. Change one and the game is "My own".
- **Wells anywhere** (your wish of 27 November): the well also stands off the blue rings, on dry ground that is not too steep, 30 m from another well. Near a free ring it still goes to the ring. By boat too: on "Pick a spring" click any good ground.
- **If there is a town to lose,** Start asks first, as before: save it, go on without, or cancel.
- **The Menu shows what this game was begun with.** It is saved with the game. The next new game starts on Normal again.
- **"Saved games"** on the opening screen leads to the Menu with your slots.
- The game's clock stands still under the screen.
- Your numbers: `data/game_start.json`. For checks: `--begin=calm` (or `normal`, `hard`, `supplies:double,wells:any`) begins a scripted game that way; `--startscreen` shows the screen in a scripted run. New: `tests/game_start_test.gd`, `tests/qa/start_screen.gd` (real clicks), `tests/qa/wells_anywhere.gd`, `tests/qa/start_cards.gd` with `tools/start/pictures.py` (the pictures).
- **The scripted game's rule about coin lying about too long counts for Normal only** (Adam, 30 Dec 2026): the limit was made for it. On Calm and Hard the days are still counted and said (`pile_cards` in `data/fresh_start.json`).
- Two harmless errors in the log, when a load puts the old screen away, are gone.

## v1.629 · The harbour's code in two files

ARCH2. Nothing in the game changes: code was only moved. Breakwalls and boat ramps went out of `scripts/field/field_harbour.gd` (115 KB, now 59) into `scripts/field/field_shore.gd` (56). The list of all the field's files: top of `field_base.gd`.

## v1.628 · The screen's code in four files

ARCH2, Adam: "Go ahead if safe". Nothing in the game changes: code was only moved. `scripts/game_ui.gd` (131 KB) is now four files, each built on the one before: `scripts/ui/ui_base.gd` (what they share: pictures, colours, styles), `ui_bar.gd` (the top bar), `ui_menu.gd` (the Menu, map layers, Test tools window) and `game_ui.gd` (65 KB: goal box, tool bar, messages, pop-up). From outside there is still only `GameUI`. Proof that no line was lost: `tools/run/split_check.py`.

## v1.627 · Steps slow everybody down

DEMO-EFFORT3, Adam: "climbing is slower than going down. Going down costs nothing extra." Water carriers, stall sellers and pickers now take the carriers' own time up a hill (`data/households.json` effort: 8 for each metre up, 0 down), each way its own, and keep the normal pace on the level and going down (`movers.gd` `climbs`, `_fit`, `along`; `walker.gd`; `movers_view.gd`). Shoppers: the cap at the need's reach is out of the timing and only chooses the stall (`field_live.gd` `eff_walk`, `_home_eff`); who shops on the quay or fetches furniture has an own time for the way home (`boats_live.gd`, `furniture.gd`, `walk_legs`). Lemon growers leave earlier for the climb; from very high up the lemons are ready later, 15:00 at the latest (`data/gather.json` `climb`). One hillside on Manarola, 12.4 m of steps: carrier, shopper and water carrier 98 s up and 28 s down (the water carrier took 28 s both ways). Nobody is sped up to fit the day, before or after, in four towns. What is in reach of a house is not changed. New: `tests/climb_test.gd`, `tests/qa/effort3_measure.gd`, `tests/qa/effort3_reach.gd` (a report for Adam, in the job file). Not seen on screen.

## v1.626 · Growers pick at the vines and olives, with a stand-in movement

DEMO-TERRPICK (claude/demo-terr3 6965f77): winemakers now pick at the vines and olive growers at the olives (lemon growers already did); both still go home first, so no goods are added or lost. Within 30 m of the camera a picker is drawn as villager.glb playing PickUp_Table back and forth, at most 24 at once (`data/gather.json` "picking"; most = 0 switches it off). A stand-in: Quaternius's free UAL2 clips could not be downloaded (its free file is on itch.io, still refused here). Movements for Adam to film are listed in the job file: picking from a tree, reaching up, picking grapes from a low vine, gathering olives from nets. `movers_view.gd`, `island_trees.gd`, `field/field_harbour.gd`, `why_go.gd`, `data/gather.json`. Checks: gather (26, 8 new), terrace_work, hand_loads, walker, olive_press, trades; qa terrace_pick.gd saw a picker reaching. Pictures: `docs/progress/demo-terrpick/`.

## v1.625 · More terraces, flat fields with no wall, a little less from each crop

DEMO-TERR3 (claude/demo-terr3 d170f3a). **Flat fields:** with a crop chosen in the Terraces tool (I), one click on ground that rises less than 0.18 m a metre sows a field of up to 7 m radius, no wall; it needs 40 m², then works like a planted terrace, and Delete takes it away. **Looser walls:** on the edge of the rock (rock_from 60 to 128, rock_clear 1 to 0), shortest wall 6 to 4 m, sharpest bend 60 to 75 degrees, 2 m from a spring (was 3). **Less from each crop:** lemon and olive growers feed 5 (was 6), winemakers 7 (was 8), 3 at 70 m (was 4): about 15 to 20% less. Manarola's bare land before and after: can be terraced 27.8% to 39.0%; terraced or flat field 27.8% to 40.7%; lemon ground 3,701 to 5,702 m²; vine ground 5,878 to 7,000 m². A 20 m wall keeps about 81 m² behind it. Cliff rock (50,531 m²) is still the main limit. `terraces.gd`, `terrace_tool.gd`, `terrace_view.gd`, `plot_field.gd`, `data/terraces.json`, `data/trades.json`. Checks: flat_fields_test (28, new), terraces, fertility, terrace_crops, grow, trades, why_go, terrace_work, terrace_height, terrace_ground, first_cause; four old checks changed to the new limits (reasons in the job file). A v1.620 save loaded.

## v1.624 · Store houses in four sizes: yards for goods that can stand outside

DEMO-STORE (claude/demo-store 9ebd1ab): Adam's four sizes. **Small and Medium:** a new Store yard (Build, Work and stores), always four corners, no building, a stone stack and a log pile; its space follows its area (0.3 a m², 6 to 100; Small up to 25). **Normal:** the store house placed alone, unchanged. **Large:** the store house on a plot of four corners: the building keeps its space for any good, the yard adds 0.3 a m² over 60 m², at most 100, for outside goods only. Outside goods, by Adam's rule ("only ... goods that could realistically be stored outside"): stone, wood, tiles, clay, fuel, pottery; all 25 goods with a reason each are in the job file. On the card a good that needs a roof is grey with a crossed-out store house, "Needs a roof"; Deliver to greys out a yard for it. A town whose only stores are yards keeps its lime on the loose heap. Yard price: 20 coin + 0.06 a m², upkeep 1, 2 porters. `scripts/store_rules.gd`, `field/field_live.gd`, `stock_live.gd`, `boats_live.gd`, `trades.gd`, `salting.gd`, `carry_choices.gd`, `first_cause.gd`, `store_facts.gd`, `cards/store_card.gd`, `own_plot_tool.gd`; data store_house, trades, households, coin, own_plots, play, ui, icons, cards, suits, who_look. Checks: store_yard_test (74, new) and 19 others.

## v1.623 · Send a boat once, as well as every day

DEMO-TRADE2 (claude/demo-trade2 7664e86): on the dock card's Routes page a picked route has an arrow button beside Pause that opens "Send once" with that route's load; New route has a Trip line with a loop (regular) or an arrow (once). A trip sent once sails at the next dawn, lands its load, comes home, and ends the following dawn through the usual end_route. With no boat of that kind free, a regular route's boat goes: that route shows "Boat sent once", stays home at no cost and sails again after. Ship speeds unchanged (DEMO-TRADE is after the demo). `routes.gd`, `field/field_routes.gd`, `field/field_boats.gd`, `cards/dock_routes.gd`, `cards/dock_facts.gd`, `cards/card_kit.gd`, `data/cards.json`. Checks: one_trip_test (17, new), boats_live (12953, with a save at sea), routes, first_cause, lie_off, works_live; qa dock_card ONCE with real clicks, save and load mid-trip.

## v1.622 · A vegetable plot feeds its nearest houses a little

DEMO-VEG (claude/demo-veg 51dcf5c): a vegetable plot that somebody tends counts as one kind of food, vegetables, for the families of its nearest houses, like Manor Lords' backyard coops. Only for the "two kinds" and "three kinds of food" needs, never level 1's plain "food"; it counts once, and only for a family that ate something. One plot a house, nearest first; an untended plot helps nobody. Numbers in `data/gardens.json` "help": reach 25 m from the plot's middle, a metre of climb counts as 3 m; one house for every 40 m² of plot, 1 to 3 houses (VEG1's harvest stops growing at 120 m²). House card: the food circle the plot fills shows vegetables with a small picture; the plot's card shows a house and "2/3". `scripts/gardens.gd`, `field/field_daily.gd`, `field/field_cards.gd`, `first_cause.gd`, `cards/home_facts.gd`, `cards/home_card.gd`. Checks: gardens_test (31, 15 new), first_cause, house_facts, households, why_go, one_day, food_panel, upgrades.

## v1.621 · Nine new pieces of Italian music, three of them long

DEMO-MUSIC2 (claude/demo-music2 6bd84ae): nine pieces from archive.org, each with its licence file (CC BY-SA, CC BY or public domain), 50 MB. The game now has 19 pieces, 76.6 minutes. Three long ones: Corelli's Concerto grosso in G minor (10.2 min, its two tracks joined), Tartini's Sonata in G minor (8.9), Vivaldi's Motet Larghetto (7.5). Added with `tools/sound/add_music.py`; `data/music.json` reordered so no two of a kind follow each other; `data/credits.json` one credit each. Wikimedia Commons refused the cloud with "too many requests" all session; Musopen is still refused. Checks: music_test (214). Nothing heard: the cloud has no sound.

## v1.600 · Vegetable gardens feed people
(VEG1)

**Vegetable gardens feed people.** Adam: "Oh where did we get up to with vege plots and herb gardens. Basil surely is an essential ingredient". Until now every vegetable was for the looks only.

- **One more kind of food: vegetables.** Every vegetable plot of "Fill a gap" counts, those that stand already too, and the garden of the cottage with its own cistern.
- **Who tends it:** the cottage's family; a filled gap is tended by the nearest home (at most 60 m away), beside its own work, one garden to a home. With nobody near there is no harvest, and the card says so.
- **How much:** a crate each sunrise for every 60 m2, two at most, half of that in winter. A smaller garden gives a crate every second or third sunrise.
- **The family eats first, the rest is sold at the lemon stall.** It is carried there like every food. With no stall or store house in reach the family picks only what it eats.
- **Click a garden** (or its cottage's cistern): its crates, who tends it, where the rest goes. The house that tends it says so too. The Production screen, the food list and the town's book count vegetables like any other food.
- **Fishing stays the backbone.** With every gap filled in two large test towns, vegetables were 4 to 7% of the food eaten, and a few more families had a second kind of food.
- In the scripted town of this version it was 10%, and 32% in its small second town, where fewer families went hungry (98% had food, 75% without gardens).
- Pesto waits for the goats (GOAT1): it needs their cheese.
- Numbers: `data/gardens.json` (`on: false` = for the looks only, as before).
- The pot of basil in the icon is terracotta, no longer grey.
- What a town with gardens will do the next day is worked out during the night, as for every other town.

## v1.601 · Goats and cheese, single plots, winter evenings
(GOAL2, HEATHEN1, WINTER1, FIT1, SAIL1, IDLE1, PLOT1, NUM1, GOAT1)

Nine jobs in one version. What each does in full, what was checked, and what got a little worse: `claude/api-jobs-notes.md`.

- **Goats and cheese (GOAT1).** The goat pen is the fourth building on four corners. It may lie on hills too steep for the other three. One goat for about every 40 m2, 3 to 12. A house within 70 m can be a cheesemaker's: a crate each sunrise for every four goats, sold at the bread stall. A click in the pen opens its card. Numbers: `data/goats.json`.
- **One single plot (PLOT1).** The Plots tool has two small pictures, left of Undo: several houses, or one house. Four clicks; from the second corner on the house that will be built stands there. Red, with a few words, when none fits. Pulling a corner of a finished plot shows the same. Sizes: `data/single_plot.json`.
- **Dark earlier in winter, later in summer (WINTER1).** The sun sets at 16:30 in winter and 19:30 in summer. Only the light: working hours and every other number stay with the clock. Test tools, Look, "Dusk". Numbers: `data/day_length.json`.
- **Slow until the sail is up (SAIL1).** A boat creeps until its sail is open, and slows before its harbour. Every trip takes as long as before. Numbers: `data/sea_speeds.json`, "sail".
- **The next town level (GOAL2).** After the last goal the box at the top left shows what the next level still needs, in pictures.
- **HEATHENS! (HEATHEN1).** New game, "Change", Faith: a game in which nobody asks for a shrine, chapel or church. For scripts: `--begin=faith:none`.
- **Panels fit and scroll (FIT1).** The wheel over a panel stays with it, and nothing runs off the screen. The town's name in the top bar opens the town's panel, the boats' numbers open the dock window.
- **Why a carrier stands still (IDLE1).** Logistics (J) lists everybody who carries, with the load or the reason. The dock window shows what each route brought in four weeks.
- **Production says one thing (NUM1).** "Wanted" is the same number in the list, the chain and the top bar. Red means that families go without. "Change work" shows how many work at each thing and how many more the town could use.
- **Mended in the join:** cheese is stowed on a board of its own shape when a hoist lifts it (it was stowed like a plain crate); the cheesemaker's walls are a pale straw yellow (the grey brown was too near the oil press's mauve); the test of the map's marks knows the goat pens; a new game forgets the ground heights kept for drawn outlines (PLOT1: on another land they could have been the old land's) and the legs of the old town's boats (SAIL1).

## v1.602 · Terraces and stairs that fit together
(TERR1, with the faults LEVELS 1 to 4)

In full, with what was checked and what got a little worse: `claude/api-jobs-notes.md`, TERR1.

- **Stairs and walls join.** The top stones of a terrace wall stop where stairs stand, and close again when the stairs go. A road or path that ends within 2.5 m of the foot or head of stairs is led to their first step, with its paving. One that only passes stays as drawn.
- **A fourth wall height, 4.8 m,** with its own button. Stairs have up to 27 steps, flats are up to 21 m deep.
- **Stairs along the wall.** Where straight stairs have no room at a terrace, a click offers green stairs that run along the wall, left or right, with their price; the next click builds them. With no room on either side it stays red and says why.
- **Houses and roads at a terrace wall.** A house takes its floor from the ground on its own side of the wall, and its paving stops before the wall. A road goes round the end of the wall, or is refused with the reason.
- **Level ground.** A filled gap on a terrace lies level with its flat. A house that sank into a terrace in an older version is lifted once.
- Numbers: `data/stairs.json` ("join", "along_wall"), `data/terraces.json` ("levels", heights, `most_deep`), `data/cliff_look.json` ("under_stairs").
- **Mended in the join:** a new game forgets the old town's terrace walls (`Terraces.reset`, `NewGame.strip`); the crops test measures the room at each spring on flats of up to 14 m, as before.

## v1.603 · A new town no longer closes the game
(Two faults Adam met on 30 and 31 December 2026)

- **Plots right after the first piazza closed the game.** The ground that shows how far the wells reach is worked out on all processors at once. In a town where nobody had asked for a walk yet, each of them made the list of the lanes' points for itself, all in the same place, and spoiled the game's memory. That list is made once now, before any of them starts (`Households._side_by_side`), whoever asks. The answers are the same as before.
- **With F5, choosing Manarola (or Vernazza, Riomaggiore, or a save on another land) closed the game and nothing came back.** Godot's own window stops a game the moment it no longer talks to it, before Godot would open the new one. Started with F5, the game now opens the new one itself, as its last act (`Lands.go`, `Lands.gone`). A save still being written is finished first. Started in any other way, nothing has changed.
- **After F5, the new land's game runs by itself:** the Stop button in Godot no longer reaches it. Close it by its own window or Menu.
- Tests: `side_by_side_test` (new), `lands_test` (starts the game as F5 does and lets it go to Manarola); both fail on v1.602. In the game: `tests/qa/first_plots.gd`.
- **Not settled:** Adam also saw the game close shortly after Roads. The Roads tool alone never did that here, neither in v1.602 nor now.

## v1.604 · Brush marks on painted walls
(BRUSH1, version 1)

**This version may make the game slower on Adam's PC.** In test 092 (30 Dec) the marks themselves cost 0.1 to 0.7 ms a picture, but the version that held them was 0.7 to 2.4 ms slower than v1.581 even with the marks off. Adam was using the PC at the time, so it is not proved, and the cause was not found. He wanted to see it all the same (31 Dec). **To switch the marks off:** Menu, Test tools, the tab Look, "Brush marks: on"; or for good `"on": false` in `data/brush.json`. If it stays slower with them off, take the whole version back: it is one merge.

Painted walls are no longer flat: you see the strokes of the lime brush, laid criss-cross, and the sun catches them.

- **Every house has its own hand.** Which way the strokes slant, how broad the brush was and how deep it went come from the house itself and never change. Worn walls are rougher, rich ones finer.
- **Where the lime lies thick it is a little lighter,** and the wall under it is not quite even.
- **Also on** side walls, chimneys, the chapel, the churches, the small stable, the lighthouses, the boatyard and the dockhouse. **Not on** bare stone, brick, window frames, corner stones or where the plaster has fallen off.
- **The colours are the same, and no wall got darker or lighter** on the whole.
- **Best seen close by.** From the usual height only a trace is left, and further off it is gone. The strokes stay on their wall while the camera moves, and fade out softly as it draws back.
- How deep: `strength` in `data/brush.json`. The start word `--nobrush` begins without the marks.
- **Compared with the picture Adam liked,** ours is smoother, with broader and longer strokes; his are shorter, finer and grainier. That is for a second round, when he asks for it.
- For checks: `tests/brush_marks_test.gd`, `tests/qa/brush.gd` (pictures, old beside new), `tests/qa/brush_switch.gd` (on from the start, and the button works, seen on the picture).
- **Mended in the join:** the branch's rule test had the name of an older one and had written over it (`tests/brush_test.gd`, the function brush, A4). Both are there now.

Pictures: `docs/progress/adam-feedback-2026-12-30/brush1-*.jpg`, and in this version `docs/progress/brush1-2026-12-31/`.

## v1.605 · Ten new decorations, and one shadow for a boat
(DECO1's second round, and SHADOW1)

**Ten new things under Build, Decorations.** They are free, and no rule of the game reads them. The menu has two rows now, because one row had grown too long.

- **A line of washing** is put up as bunting is: click one end, then the other. Sheets, shirts and towels hang on it, in whites, creams and faded blues, and move a little in the wind. Over a way it hangs half a metre higher than bunting.
- **Two benches,** one of wood and one of stone. Near a wall they turn their backs to it.
- **Oars that lean against a wall.** They only go where there is a wall, clear of doors and windows.
- **Harbour things:** a lobster pot, a coil of rope, a heap of nets, a barrel and an empty crate.
- **Geraniums in a pot.**
- The list and all numbers: `data/decorations.json`.

**A boat has one shadow, not two.** In clear shallow water it lies on the sea floor, where the sun's bent rays put it. In deep water it is a soft dark cloud beside the hull. A boat in the shade of a hill has none.

- Numbers: `data/water.json`, `floor`: `boat_one` (0 = as before), `boat_face`, `boat_cloud`. The start word `--twoshadows` shows it as before.
- Only hills are asked, not houses: a boat in a house's shade keeps its shadow on the floor.
- Tests: `decor_test`, `boat_shade_test`. Pictures: `tests/qa/boat_shadow.gd`; before and after: `docs/progress/shadow1/before-after.jpg`. More: `claude/shadow1-joining.md`.

**Not timed on Adam's PC,** neither the shadows nor the decorations, and not tried on Windows.

## v1.606 · Rough seas, hints in a new game, a small rain, four-click plots, brush marks in Graphics
(ROUGH1, HELP1, RAIN1)

**Rough seas.** One day in autumn, one in winter and one in every second spring the sea is rough, never in the first eight days. Where the water is not calm, boats wait, and nobody fishes. Behind a good breakwall the harbour works on. Nothing is lost.

- From noon the day before, a red flag flies at every dock, pier head and boat ramp, and a small one beside the season.
- The waves are 1.9 times as high, with more white caps.
- The screen for a new game has a row for it: Never rough, or Ships wait. Calm has none. To see one at once: Test tools, "Rough sea tomorrow".
- Numbers: `data/rough_sea.json`, and `data/water.json`, `rough`. More: `claude/rough1-joining.md`. Pictures: `tests/qa/rough_look.gd`.

**Hints in a new game.** When you do not get on in a new game, a small note with an arrow now shows where the next thing is: at a button, at a house or on the ground. The goal box says what comes next, the note says where.

- **Only when needed.** A note comes when nothing has got on for 4 to 12 seconds, depending on the note; a click that does nothing counts for 3. Do it quickly by yourself and you never see it. One at a time, each only once. It goes when you do the thing, or when you click it.
- **Twelve notes:** the well, the road, the plots, tick and red hammer, a family's work, the stall (step by step through the drawer), where there is room for more homes, a family that could bring what the town lacks, something too far to walk, steps that stop a cart, a house that may grow, and "Rest the mouse on things".
- **They never stop the game or move the camera,** and they keep clear of buttons and other text.
- **On in a new game, off in every town saved before.** **Menu**, **Hints** switches them; **Show them all again** starts them anew. Off stays off in later new games too.
- **What they bring:** a little for an impatient player (half a minute to a minute in the first four minutes), nothing for the one who rarely plays: the goal box already leads that player well. Four short plays, all by the Claude that built the hints, so this proves little: `docs/reports/newcomer.md`.
- Words, order and times: `data/hints.json`. Rules: `scripts/hints.gd`. Drawing: `scripts/cards/hint_view.gd`. New checks: `tests/hints_test.gd` and `tests/qa/hints.gd` (plays a new game and does only what the notes show; `--qasave=<slot>`: a town saved before has none).

**A small rain, off at first.** Menu, Graphics, "Rain". Then there are some hours of rain now and then, mostly in autumn and winter. For the looks only. Test tools, "Rain now", shows it at once. Numbers: `data/rain.json`. Not in it: wet stone, sound.

**Four clicks make a plot shape.** The fourth click finishes it. Shift held goes on, for bends. Three corners: the tick or Enter. Undo straight after the fourth click gives the three corners back.

**Brush marks on or off in Menu, Graphics.** On at first. The game remembers the choice. The button in Test tools and the start word `--nobrush` are the same switch. The ready-made levels leave brush marks and rain as they are; "Back to as now" sets both back.

**Not timed on Adam's PC,** and not tried on Windows.

## v1.607 · An old painting while the game opens, wet roofs, and two small mends
(LOAD1's loading screen, RAIN1's second part)

**An old painting while the game opens and while a saved town is loaded.** One of five, each time another one, with the painter's name below. It fades once the town stands. When the New game screen comes, the painting stays behind it. A scripted game never shows it.

- Pictures: `pictures/loading/` (where they come from: `CREDITS.md` there). Words, times and places: `data/loading.json`. Rules: `scripts/loading_screen.gd`. Test: `tests/loading_screen_test.gd`.

**Wet roofs.** In the rain, roofs, paving and stone walls go darker, and plaster a little. They dry slowly afterwards. Numbers: `data/rain.json`. Rain is still off at first: Menu, Graphics, "Rain"; or Test tools, "Rain now". Not in it: a sound.

**R turns what is in hand,** a building, a house plot or a decoration, and leaves the camera alone then. With nothing in hand it tilts the camera as before. Test: `tests/r_key_test.gd`.

**Gulls** whose boat has gone while they were on their way fly off.

**To read:** the manual, `docs/manual/README.md`, and `docs/COME-BACK.md` for coming back after a break.

**Not timed on Adam's PC,** and not tried on Windows.

## v1.620 · House card facts, loading tips, song names, shore gulls

Four jobs of session 2, built by helpers side by side and joined here.
- **DEMO-INFO** (claude/demo-info): the house card shows without hovering: chips on the picture (people, tax, the walk to work by pace), under each need
  where it comes from and how far ("Well · 40 m"), under the Upgrade bar what is short as have/need. `scripts/cards/home_card.gd`, `data/cards.json` "facts".
- **DEMO-LOAD1** (claude/demo-loadgulls): 25 short tips on the loading screen, one at a time on a dark band, never the same twice in a row, the next after 6 s.
  `scripts/loading_screen.gd`, `data/loading.json` "tips".
- **DEMO-MUSIC1** (claude/demo-music): the piece's name and composer fade in at the bottom left with Skip and Remove; a list in the Menu beside the music switch
  where pieces are played, taken out and put back (kept in `user://sound.json` "removed"). `scripts/music_screen.gd`, `scripts/music.gd`, `data/music.json`.
- **DEMO-SOUNDS1** (claude/demo-loadgulls): gulls call now and then over the nearest shore by day, with no boat landing, softer far off; none at night, in a pause,
  at 5x or 10x. The three gull sounds there were. `scripts/place_sound.gd`, `scripts/place_player.gd`, `data/place_sound.json` "shore_gulls".
DEMO-MUSIC2 (more music) is not in it: the cloud cannot download from the free music archives. Checks: ui_test, music_test, place_sound_test,
loading_screen_test, gulls_test, house_facts_test, one_day_test, town_book_test, gaps_test, decor_test, cart_roads_test. Nothing heard: the cloud has no sound.

## v1.619 · Grey buttons until the first water supply

DEMO-TOOM1. Until a well or a cistern stands, only Roads (with Cart road), Plots, Approve plots, Change plots, Build (its tabs Town and water, Work and
stores, Harbour) and Terraces are bright. The rest are greyed out, cannot be picked by click or key, and on hovering say "Build a water supply first
(either a Well or Cistern from the Build menu)". The lists, the words and the grey: `data/ui.json` "water_first"; code: `game_ui.gd` (`water_ready`,
`locked`, `grey`). Checks: ui_test, gaps_test, decor_test, cart_roads_test; the fresh-start game's first 12 days. Not seen on Adam's PC.

## v1.618 · The build icons in your order

DEMO-ICONS1. The bottom row is, left to right: Roads, Approve plots, Change plots, Functions, Boxes, Build, Terraces, Logistics, Production
(Adam's ICONS1 picture). Cart road is a button in the Roads row (key K as before); Fill a gap is a tab in the Build row, after Decorations (key U as
before). The order is `data/ui.json` "tools"; a tool with `in` has no button on the bar. Code: `game_ui.gd` (`_gaps_tab`, `inner_shown`).
Checks: ui_test, gaps_test, decor_test, cart_roads_test, carts_test. Not seen on Adam's PC.

## v1.617 · A Light tab in Menu, Graphics

DEMO-LIGHT2. Menu, Graphics has two tabs: **Settings** (as before) and **Light**. The Light tab holds the light sliders that were in Test tools, Look
(the three hours, the ten sliders, Old/new, Keep this); their numbers in `data/light.json` are untouched. Two new rows on it: **Colours**
(Filmic, as before, or ACES) and **Far haze from the sky** (Off, as before, or On: fog aerial perspective 0.5). Both start as the game was and
are kept for next time (`user://light_look.json`). Words and the number: `data/light_tab.json`; code: `light_look.gd`, `graphics_page.gd`,
`light_sliders.gd`. The switches left in Test tools, Look are listed in `claude/jobs/DEMO-LIGHT2.md` for Adam to pick which move. Check:
`tests/qa/light_tab.gd` (PC renderer, real clicks). Not seen on Adam's PC.

## v1.616 · Going downhill costs nothing

DEMO-EFFORT2, Adam's answer to 1a's question: "Going downhill costs nothing [...] It would be realistic for someone to go up steps slower than going
down." (Built by a helper on claude/demo-effort2, 9341c42.) In the rules a metre down adds no effort (`data/households.json` effort.down = 0; a metre
up still costs 8), and the way back has its own time: the way out walked backwards (`field_live.gd` back_effort, way_back; `live_fish.gd`,
`rounds.gd`, `live_day.gd`, `angling.gd`). Walkers climb steps slowly and come down at their level pace. EFFORT1.save: the fish family of zone:12:1
takes 128.2 s up to stall 2 as before, and now 42.5 s back down in place of 128.2 s (1.40 m/s all the way). Carriers and shoppers are free sooner;
cards that show a trip's effort show less for a way down. Not changed (a question for Adam): reach of needs still counts every metre up or down.
Checks in `walker_test.gd`, `rounds_test.gd`; all 253 rule tests on the helper's branch. Not seen on screen.

## v1.615 · R is the camera again; Shift + wheel turns a building to any angle

DEMO-ROTATE (built by a helper on claude/demo-rotate, aed4a60). R always tilts the camera, whatever is in hand (this takes back v1.607's
R key). **Shift + mouse wheel** turns what is in hand: a building 15 degrees a notch, to any angle (`data/play.json` place.turn_step_deg); stairs,
a one-house plot's front, a four-corner plot and decorations in their old steps. While something turns, the wheel does not zoom. The angle past
whole quarters goes in the building's "face" angle, which already drives its footprint, door, terrace, paving before the door, walking outline
and model. Shift + click for more plot corners was already so. Checks: `tests/r_key_test.gd`, `tests/qa/free_turn.gd` (EFFORT1.save: four
buildings at 30 degrees, beside a lane and in the open). Not tried with a real mouse wheel on Adam's PC.

## v1.614 · 1x after a pause, a Delete button for terraces, green doors

Session 1b of the demo run, four small jobs together.
- **DEMO-TIME1:** the pause button and the Space bar always set the game going again at 1x, whatever speed it had before
  (`field_screens.gd` `pause_or_go`). Clicking 5x or 10x while paused still starts at that speed. Check: `tests/time_after_pause_test.gd`.
- **DEMO-TERR2:** the Terraces tool has its own **Delete** button (the bin). Then a click on a terrace wall deletes it; half its cost comes back.
  It was only under Roads, "Delete a path". Words in `data/terraces.json` (say.delete); check: `tests/qa/terrace_height.gd --do=delete`.
- **DEMO-ENTRY:** the door side of a planned house, and of a building being placed, is a green bar in place of a white one
  (`data/plot_draw.json` colours.front). Yellow still means no lane reaches it yet.
- **DEMO-TEST1:** the sea floor at Cala is always on; its two buttons are gone from Test tools ("Sea floor at Cala" and
  "Sea floor at Cala: dark beds"). Their flags `--nosea2` and `--oldfloor` still turn them off for a test.

Not seen on screen or on Adam's PC.

## v1.613 · The fish numbers add up

DEMO-NUMBERS1. In a small town (EFFORT1.save) fishers sell at their own door. Five faults there: families who had their fish at a door also
queued at the stall and took its crates, so the two the day's sum sent to the stall went hungry every day (while the records said all were fed);
a fisher whose door took all its spare fish had no trip, so its own family's meal never landed; "who made" left out the families' own share
(10 against the day's 12); house cards said food came from "a woodcutter's door" or "the wood store" (firewood counted as food); the map hid what
was left unsold at a door. Now all ten families are fed every day, "who made" says 12, the door mark reads "3 sold at the door, 2 left there".
Rules: `trades.gd`, `field_live.gd`; words: `data/track.json`; checks in `quiet_own_test.gd`. The day's sum itself was right and is unchanged.

## v1.612 · Lemons go straight from the terrace

DEMO-LOGI. Picked lemons went to the grower's house first: the picker walked home with them, and the family carried the crates from the house to
the stall or store house (their crates were even laid at the house before the picking was done). Now the crates lie at the terrace when the
picking is done, and the family carries them from there to the stall or store. The picker's day is timed so that the picking ends at that hour,
and he does not walk home with them. The line on the map runs from the terrace to where the lemons go; the card says "From: the lemon terraces".
Switch: `data/gather.json` `straight`, lemons only. Rules: `gather.gd`, `field_live.gd`, `movers.gd`. Checks in `gather_test.gd`.
Not changed: cheese and salt (questions for Adam); wine and oil are made at the maker's house, so they have no stop at home.

## v1.611 · Carriers walk the level at a normal pace

DEMO-EFFORT1. A trip's time comes from the effort of its whole way (metres, plus 8 for each metre up or down), and the carrier was drawn at one
even pace all along it. So a family carrying fish from the beach up 15 m of steps to its stall (EFFORT1.save: 59 m in 128 s) crossed the level
piazza at 0.46 m/s while others went by at 1.40. Now he walks the level at the rules' pace (1.40) and spends the climb's time on the way up
(`live_view.gd` `paced`). He arrives at the same moment as before, so no rule and no number changed. A way with no climb, and a trip quicker than
its metres (shoppers), go at an even pace as before. Checks in `walker_test.gd`. Not changed: the rules still count a metre down as much as a metre
up, so on a way that only goes down (the same family walking back) the time of those metres is spent on the steps down. That is a question for Adam.

## v1.610 · The fishermen throw their nets again

DEMO-FISH. Nobody was seen throwing a net in a town of drawn plots. The cause: a boat's number in its house was read from its name, and a drawn house is
called "zone:12:1", so boat 0 of that house was taken for boat 12. Every boat came home 9 seconds early for each of those (`gozzo.json` trip.apart), had
13 to 22 seconds at its fishing place, and a throw takes about 35. Now the last part of the name is read (`fishing_day.gd` `_nth`); a test in
`fish_trips_test.gd`. In EFFORT1.save: 0 throws on a day before, 3 now, and the fish lands as its boat comes home (it was 108 s after). In a new town
(the scripted game, 8 days): 3 throws. At the faster speeds a boat's time at its place is too short for a throw, as before (its rule: he never throws faster).

## v1.609 · Bigger ships for bigger towns

SHIP1. The town's size decides which trading ship calls, and so what it can buy: a gozzo at every town (grain, flour, salt, stone, wood);
from 12 families a tartana (also clay, lime, fibre, wine, oil, lemons, pottery); from 40 families a leudo (also furniture, clothing, luxuries).
The bigger two also need a berth deep enough (`routes.json` depth). The bigger ship stays until the town has fewer than three quarters
of the families. On the trading post's card, what no ship brings yet is grey, with the ship that would and the families it wants.
Selling is as before, and every ship holds 40. Which ship is looked at once a day. Numbers: `data/trade_post.json` `ships`; rules: `trade_post.gd`
(`ship_for`, `brings`), `field_routes.gd` `size_ship`. Picks: 12 and 40 families, flour with the gozzo, the same hold for all.

## v1.608 · Flat cobbles, stairs along a wall seen while pointing, young goats, a shorter tool bar
(FLAT1, STAIRSHOW1, GOATS1, STONELIM1)

**Flat cobbles,** the last picture in Fill a gap: one level floor with nothing on it, for his own decorations. It takes ground that falls up to 4.5 m. His own stairs may come down onto it; they cannot start from its edge yet. Numbers: `data/gaps.json`. Checks: `tests/gaps_test.gd`, `tests/qa/flat_cobbles.gd`.

**Stairs along a terrace's wall** show in green while he only points, where straight ones have no room; one click builds them. R and T turn them. Numbers: `data/stairs.json`, `along_wall`. Check: `tests/qa/terraces1.gd`.

**Young goats:** one or two in a pen, beside a grown one, only for the look. Numbers: `data/goats.json`, `young`.

**Approve plots is out of the tool bar** while Draw plots is on: the red hammer in the plots' card does it. The key O still takes the brush, for old plots without a drawn shape. Check: `tests/qa/approve_icon.gd`.

**The stone limit is no fault:** stone cut before the limit still comes in from the quay. Only a test was added.

**Not timed on Adam's PC,** and not tried on Windows.
