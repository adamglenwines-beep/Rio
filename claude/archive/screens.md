# Finished jobs: Screens, cards, books and sound

Taken word for word out of `claude/plots-checks-and-cliffs-plan.md` on 30 December 2026 (ARCH1; Adam: "YES! move finished jobs to archive"). Nothing here is to be built. The list of all of them: `README.md` in this folder.

## From: Part N: Adam's feedback on v1.455 (added 27 Dec 2026, during the run)

- [x] v1.460 **N6 · Upgrades.** (a) A house that is ready shows its trade's picture beside the mark. (b) On the card, above "Upgrade every house when ready", a second box: "Upgrade every Lvl X house when ready", X = the level of the house that is open. (c) The marks are hidden unless a switch in the Menu shows them or
  a Shift key is held; **Shift and a left click on a ready house upgrades it at once.** Shift with Tab, and Shift with the approve brush, stay as they are.

- [x] v1.460 **N28 · Ten save slots**, and the autosave.

- [x] v1.460 **N32 · "Delete", and a warning before loading.** Every "Take it away" and "take away" in the game becomes "Delete" (he pressed it thinking that the boat would sail, and lost his pier). A pier, quay, breakwall, store house, church or well asks once first. Loading a save, and New game, ask: save first, go on without
  saving, or cancel.

- [x] v1.465 **N12 · Music: three recordings to begin with**, no more. In the Menu a volume and an off switch. One piece, then some minutes of quiet, then the next; soft beginnings and ends; silent in a pause. The file beside its licence in `godot/music/`; composer, players, licence and link in `CREDITS.md` and in the game's own credits.
  1. **Paganini (from Genoa), Sonata Op. 3 No. 6, Andante**, violin and guitar, 2:27. Yiyang Shi and Yuan Cao. Creative Commons Attribution 3.0. File 123663 on https://imslp.org/wiki/6_Sonatas%2C_Op.3_(Paganini%2C_Niccol%C3%B2)
  2. **Braga, "Angel's Serenade"**, mandolin with orchestra, 2:40, a record of 1905 with its crackle. Valentine Abt. Public Domain Mark. https://commons.wikimedia.org/wiki/File:Valentine_Abt_-_AngelsSerenade1905.ogg
  3. **Vivaldi, "Winter", Largo**, 2:12. John Harrison with the Wichita State University Chamber Players. Creative Commons Attribution-ShareAlike 3.0: name them, and leave the recording as it is, under the same licence. Track 11 of https://archive.org/details/The_Four_Seasons_Vivaldi-10361
  If a page says something else about its licence than is written here, leave that piece out and tell him. He has not heard them yet: each must be easy to take out.

## From: Part O: Adam's feedback on v1.464 (added 28 Dec 2026, 1:20 am)

- [x] v1.474 **O5 · go · The production graph shows what is thrown out at the end of the day** (Adam, 28 Dec, 1:50 am: "the fish production graph also really needs to show how much fish is thrown out at the end of the day").
  - **It shows 0 now, and that is wrong.** Read in `slot-8-day-122.save`: in Porto Vecchio `live_fish` counts 1,783 crates of food spoiled out of about 7,400 (fish, anchovies, lemons and the rest together; 1,740 of them on stalls), while the records of days 101 to 122 say `lost` 0 for fish, anchovies and lemons, and put everything not eaten at home under "bought". `records.gd` takes the day from the daily sum (`work.goods`), not from what the live foods really did.
  - So: for each food carried live, made, eaten, sold, salted, sent away and **spoiled** come from the live count, for each good and each day. The live count has no spoiled for each food yet (`T.count.spoiled`, `spoiled_at` by place): give it one. Made = eaten + sold + salted + sent + spoiled + what is still there, to the last crate, with a test.
  - On the graph: thrown out in a colour of its own, in the main picture and not only in the small "Lost" one, and in words under it: **"Spoiled last night: 9 fish"** (his word, 1:54 am: "spoiled", not "thrown out"; so everywhere on this screen). The same for every food that spoils. The records are for each town, so both towns too.
  - Rules and numbers of the game do not change. One version, then his feedback.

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

## From: Part R: new cards, approved from mock-ups (Adam, 28 Dec 2026, 10:23 am)

- [x] v1.497 **UI1 · go · The dock card, Routes page.** As `dock-routes.png`: free and owned boats along the top, one row a route, the map with the routes on the right, and the picked route's controls under the map. It replaces today's rows of buttons on that page; everything they can do
  must still be possible (which store it loads from and lands in, by land, no-dock towns, new town sites). The Boats and New town pages are drawn and approved since 28 Dec, 3:44 pm: **UI5 and UI6 below**.

- [x] v1.497 **UI2 · go · The production screen.** As `production.png`: made against wanted in two bars for each good, a warning where it runs short, and on the right the picked good's line over time, how much is short and what would mend it. "To fix it" names only a cause the game really knows; with none known, leave the box out.

- [x] v1.508 **UI3 · go · The house card** (Adam, 28 Dec, 2:59 pm: approved). As `house-ready.png` and `house-not-ready.png` (page sources `house*.dc.html`). It replaces today's house card; everything that card can do must still be possible. The empty box under the title is a picture of the house itself; the town behind is not drawn.
  - Top to bottom: the kind of house and the town; "Level 2" under it; the picture, with the level as diamonds and the work picker at its right; the families, each with what it is doing; Market needs and Town needs as round pictures (whole gold ring = met, dashed red = not met, amber with 0 = met but none left at home); the "Upgrade to Level 3" bar; and under it "New needs at level 3".
  - The bar is **green when it can be upgraded**, dark when it cannot. Pointing at it opens the box beside the card: a green tick or red cross, the picture, and two columns, **Need** and **Have** (his layout; "5/4" confused him). Under a line, what is gained, in gold: families, and what the house makes more of a day. **The numbers in the pictures are examples (the +5 fish too): show the game's real ones, and leave a line out where nothing is gained.**
  - Pointing at a need opens the same box with where it comes from and how far it is, and an arc to that place in the town.
  - New: each family has a surname that it keeps (Ligurian ones, from a list in data), and its line says only what the game really knows it is doing.

- [x] v1.510 **UI4 · go · The store house card** (approved with UI3). As `store-house.png` and `store-house-warnings.png`. The space bar on the picture; goods as pictures with the amount and a small bar (green = the range, the mark = what is there; red number = below the low one; red circle = not allowed); allow all / none; Supplied by and Deliver to as round pictures with a +; porters, mules and carts with a lock; the upgrade bar as on the house card.
  - A good's box: the range with two handles, "Fetch below" and "Fill to" with - and +, and "Never store it here". Its arcs in the town: blue comes in, gold goes out, red = no way there.
  - After + he clicks the building in the town. Every place that can be picked lights up.
  - **A small tag over the store** while its card is open (Adam, 28 Dec, 3:12 pm; seen in Whiskerwood): the picture of each good that is wanted or coming, with two numbers, **"Requested 25"** and **"On the way 4"**. Requested = what is still wanted up to the high number and that nobody is bringing yet; On the way = what is being carried here now. Use his words, not "Inbound". A good with neither is not shown.
  - **The "!" at the top right** shows only when something is wrong; its box names the place or the good and the reason in two or three words ("Osteria: No way there", "Bread: No supplier", "Full").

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

## From: Part S: from the talk on Foundation and Manor Lords (Adam, 28 Dec 2026, 10:39 am: "Love all your other points! Approved")

- [x] v1.501 **TB1 · go · "Needed per day" in the top bar** (Adam, 28 Dec, 3:12 pm; seen in Whiskerwood). Pointing at food opens a small box: each kind of food as a picture with how much the town has, and under them **"Needed per day: 120"**. The same for every other good that families use up (firewood, wine, clothing and so on). In red when less than a day's worth is there. Take the number that the production screen calls wanted: one source, so that the two never disagree. Building goods show only what is there. Small; beside another job, any time after O11.

- [x] v1.489 **TR1 · go · Right-click a good in the top bar** to switch its tracking on or off (small; the tracking itself is there already). Beside another job, any time.

## From: Part T: graphics settings, and better plants and objects (Adam, 28 Dec 2026, about 5 pm)

- [x] v1.494 **GS1 · go · Graphics settings in the Menu.** Beside the others at once: it touches the menu, the settings of the picture and little else. Claude's picks, list them in the handover:
  1. **Menu, "Graphics".** Ready-made levels (Low, Medium, High, and "As now", which is how the game looks today) and below them the single things: smoothness of edges, shadows (size, softness), size the picture is drawn at, effects of the picture (one by one, only those the game has), sea, how far off trees, plants, small things and people are drawn, most pictures a second, wait for the screen. Each works at once, with the picture in view, and says in a word what it costs ("heavy", "light").
  2. **"As now" stays the setting he starts with:** nothing he sees changes until he picks something. A level is advised for his card only after his PC has been measured (O15), and he decides.
  3. **A small counter** of pictures a second that he can switch on, so that he can see what a setting brings.
  4. Kept for the computer, not in the saved game. A bad setting can never lock him out: "Back to as now" is always there.
  5. What looks wrong or saves nothing is left out. Pictures of each level beside each other, from his usual height, for him to judge.
  - **Done when:** each setting really changes what the graphics card has to do (counted here; timed on his PC), works with real clicks, and is there again after a restart.

## From: Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

- [x] v1.546 **BOOK1 · The town's book: a small book that writes itself, always true.** Adam, 29 Dec, after Claude named it as one of three things it would like to work on: "If you want to, please build the third into the game. Again, only if you want." The first family to arrive, a hungry week, the day a church stood finished: taken from what really happened in this game, saved with it, nothing invented, nothing to manage. Version 1, then he looks.

- [x] v1.547 **BOOK2 · The town's book, what Claude would change in it.** Adam, 29 Dec: "If YOU want to make changes to it, please go ahead." Two things: the middle years read like a list ("The first wine of our own ..."), and the first family should be a thread through the book. Words: `BOOK2` in the readme of its version.

- [x] v1.551 **DAY1 · One person's day: follow somebody.** Adam, 29 Dec: "I love this idea ... Please go ahead and build it ... Please, once again, decide any inclusions that you want to do. This is a passion project of yours." What Claude wants it to be is in `claude/one-persons-day.md`.

- [x] v1.554 **CRED1 · go · The credits page: Claude's line and Adam's.** Adam, 30 Dec, 12:12 am, in the project chat: "Yes to credits wording". Use the two lines exactly as they were worded in the run's chat of 29 December ("Waiting for you", 3, in the handover). Change nothing else on the page, and take the point off "Waiting for you" when it is out.

- [x] (no version: `docs/reports/newcomer.md`) **NEW1 · go (NEWCOMER) · Agents play as a first-time player, to find where a new player gets stuck.** Adam, 30 Dec, 12:16 am, in the project chat: "Move NEWCOMER to approved list". The brief is the part NEWCOMER in `claude/next-run-sheet.md`; that part is a go, the rest of that sheet is not.
  - **First check that an agent can play the real game by clicking in the cloud,** with only the screen, the mouse and the keyboard. If it cannot after three tries, stop, write down why, and tick the box as "cannot be done here".
  - **Then the trial:** one agent, the newest version, a new game, the first 15 minutes of play, one loose goal. It must be a fresh helper who gets no code, plans, notes or hints. Count its usage.
  - **Only if the trial found something useful:** the three players of the brief, one after another or side by side as the machine bears.
  - **It is a report, not a mend:** `docs/reports/newcomer.md`, at most one page and mostly pictures: where they got stuck, worst first, how many of them hit it, and which finds may be the agent's own clumsiness. Put the link in the handover. Change nothing in the game because of it until Adam has said so.
  - Beside the other jobs; it touches no game files. It does not wait for WHY to show on the screen.

- [x] v1.563, v1.565 **BOOK3 · go · The town's book as a real book (Claude's passion project).** The game takes a picture by itself when something worth writing down happens, drawn like ink, and the whole book can be saved as a PDF to print. Claude decides what goes in.

- [x] v1.563 **WINDOW1 · go · One window, all the years (Claude's passion project).** The player chooses a view; the game quietly takes the same picture every season, to leaf through later.

- [x] v1.549 **SOUND1 · The sound of the place.** Adam, 29 Dec: "please work on the sound of the place. I'd love to see what you come up with." Claude's own project; what it wants to be is in `claude/sound-of-the-place.md`.

- [x] v1.548 **MUS2 · More music by Italian composers.** Adam, 29 Dec: "add more music into the game. Before we selected some pieces from Italian composers. I think that's a great avenue and would like more of those, please." About eight to ten more, quiet and mostly slow, free to use also in a game that is sold; each easy to take out. Music only: it does not touch SOUND1.

## From: From the six players (Adam, 30 Dec 2026, 3:17 pm): all a go, for the NEW chat, not for the one that is finishing up

- [x] v1.593 **RINGS1 · go, small · Fish is never marked, the rest only when it is wanted.** "remove fish and anchovy rings. Fish never needs to display, as they can always be collected from the ocean. The fishing spot might remain for mechanics, but it never needs to show. Maybe anchovies and shellfish etc only display when zoomed out to icon level, OR clicking on function icon button".
  - **Made in Claude Duet, joined on 30 Dec 2026.** Its files come to be joined later.
  - **Fish:** no ring, tint, sign or round icon, at any distance, with any tool. The spots stay in the rules.
  - **Anchovies, shellfish and the other resources:** the round icons far off as today (`map_layers.json` `icons_from`); close by, rings and signs only while Functions is chosen.
  - A tool that needs one resource still shows that one (pick): the well its springs, the quarry its stone, an outpost what it can gather, terraces their colours on the ground. Roads, plots, decorations and "Fill a gap" show none. What the goal box or a hint points at is still shown.
  - *Done when* there is one picture for each tool, and each shows only what that tool needs.

- [x] v1.590 **PHOTO1 · go, small · A camera button.** The player who came for beauty tried nine keys and the Menu; there is none.
  - Made in Claude Duet, joined on 30 Dec 2026.
  - One click or key: all panels, badges, rings and the "Paused" banner go. A slider for the hour changes the light only: no time passes. One click saves the picture, large, into a folder he can open from there, and, if he wants, into the town's book (BOOK3's and WINDOW1's way of keeping pictures).
  - Esc brings everything back as it was, the hour too.

- [x] v1.592 **COMING1 · go for a mock-up, not yet for the game · "What is coming".** The one idea meant to bring all six back the next day: something is unfinished when one stops.
  - **Made in Claude Duet, joined on 30 Dec 2026.** The mock-up only.
  - A small row of pictures by the clock, each with the sunrises still to go: the ship, the half-built breakwall, rough seas tomorrow, the first vines, the feast, the tuna, a boat home from exploring. The nearest first, four at the most (pick). A click goes there.
  - Only what is really in the game. No rewards for coming back, no badges, no streaks: in a study in our notes side goals that do not serve the main goal drove many players away.
  - **The mock-up is drawn with him in the project chat. Build nothing before he has said yes to a picture.** Two or three rounds.
