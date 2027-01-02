# Borgo: Godot test scene (V1)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

A small, flat, hand-laid Ligurian scene to judge the look in a real engine before moving the
game: a round piazza with a fountain, one lane, and six houses. No generator, terrain, sea,
trees or gameplay. Built with Godot 4.8 (since v1.533; v1.532 and older: Godot 4.7.2).

**The notes of older versions (up to v1.609) are in `docs/version-notes/`, with an index in its `README.md`.** Below: how to see and check the game, and the versions from v1.610 on.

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

## v1.633 · Small finds

EXPLORE1, round 3: eight small finds along the coasts and at sea, each once. `scripts/finds.gd` (where they are, who found which), `scripts/finds_view.gd` (how they look), `data/finds.json`.
- **On the coasts of the other islands:** an old wreck (12 wood), a sea chest (40 coin), a sea cave, old jars, a sailors' shrine. **At sea:** a whale that comes up to breathe, casks adrift (25 coin), timber adrift (15 wood).
- **Each new game has them elsewhere.** A boat that is out exploring, sent or steered, finds one when it passes within 70 m. A round button says "A find!", and a click on it goes there. None is there before the water round it has been seen.
- **The boat brings the gift home;** it is the town's when she is in. What she took aboard is gone from the sea five sunrises later. The rest stays, and a click on it says what it is.
- **The town's book** tells of each one, with a drawing of it where there is room for one that year.
- An old save has all eight still to find.

Made only of what the game has already, and a few plain shapes for the chest and the whale: nothing was downloaded. Tests: `tests/finds_test.gd` (775, on all four lands: every game has a place for each), `tests/qa/explore_ship.gd`, parts "finds" and "found" (a boat finds the casks, brings 25 coin home, the book tells of it, "keep" and "resume": a saved boat under way goes on, "drawn": the book drew the casks with the PC's renderer on the processor). Not seen on Adam's PC.

## v1.632 · He steers her himself

EXPLORE1, round 2, Adam: "Explore islands by moving ship yourself", "Shift click to set up waypoints, clicking on mini map too". `scripts/helm.gd`, `data/helm.json`; the trip: `field_routes.gd` (`sail_out`, `sail_on`, `sail_home`).
- **Take a boat in hand:** dock, Boats, a free boat, **Steer her**. Or click one that is out exploring, in the usual view or on the old sea chart.
- **Points on the water:** a click puts one, with Shift or without, in the usual view, on the small map or on the old sea chart. A thin dashed line shows them. Backspace or a right-click takes the last one back; Enter or **Send her** sends her; Esc gives it up. A bar says when she is home again and what it costs (6 coin, as before).
- **Nothing tells of hidden land.** The line goes round land he knows and straight through what nobody has seen, and the hours go by that line. Is there land in her way, she stops 30 m off it: "Land ahoy!", and she waits there for new points.
- **New points at any time**, also while she sails: she swings onto the new course from where she is. After the last point she lies there a little, then sails home by herself. **Home now** sends her home at once.
- The small map shows a little more water on every side, and the boats that are out exploring as dots.

Tests: `tests/lookout_test.gd` (59) and `tests/qa/explore_ship.gd`, part "steered": round each of the three islands with real clicks; she stopped off the land, went on round it, never jumped and never sailed over land. Not seen on Adam's PC.

## v1.631 · An island opens bit by bit

EXPLORE1, round 1, Adam: "Explore islands by moving ship yourself only see small part of island (and blocked by high mountains) until whole mountain has been circumnavigated". This round: what is seen. Steering her himself is the next.
- **A boat sees about 120 m, and nothing behind higher ground** (`scripts/lookout.gd`; numbers `data/unknown_sea.json`, "sight"). So an island she passes shows its near side only; the rest stays under the cover. That goes for every boat of his at sea.
- **An island is charted when nine tenths of its coast has been seen.** Then all of it opens, and its name is told. Until then it is "the east".
- **What is open can be used at once:** a spring on the seen side can be settled, and its signs show. The old sea chart inks the coast in as she passes.
- **The easy way is still there, and takes longer:** a boat sent to "the north-east" sails round that island until it is charted, and turns for home from there. About a day and a half more than before.
- Islands that are charted in an old save stay wholly open, and a boat already on its way there charts its island when it arrives, as before. A place marked for a new town no longer charts an island by itself; the town does when its people are there.

Rules for the trip: `scripts/chart.gd` ("back", "secs_back", "round"), `field_routes.gd` (`explore_way`, `turn_home`, `_look_out`). Tests: `tests/lookout_test.gd` (52, on all four lands) and `tests/qa/explore_ship.gd` (the real game: a boat sent to each of the three islands by the real clock: it opened in 40 steps and more, the boat never jumped, it came home to its own place). One look takes about 3 ms in the cloud, one every few seconds for each boat. Not seen on Adam's PC.

## v1.630 · The four hints that never came up

HELP1, version 2, Adam: "Missing hints: Approve". Why each of the four never showed in a played new game, and what was mended (`scripts/hints.gd`, `scripts/cards/hint_view.gd`, `data/hints.json`):
- **Steps that stop a cart: a fault.** The ends of a way were looked for in the plan's list of heaps and quays, where no stall, store house or landing ever stands, so nothing was ever found. They are asked of the field now, and the way is looked along metre by metre, over stairs of his own too.
- **Too far to walk: the moment was not reached, and it pointed badly.** It showed only the first such house, often outside the picture. Now any of them that is in the picture. Where it is the climb and not the distance it says "Too steep a walk", as the goal box does.
- **A house that may grow: the moment was not reached** (the first lime comes after ten families), **and it pointed badly** in the same way.
- **A family that could bring what is missing: the moment was not reached** (a Normal start has wood for about ten homes), **and one case was missed:** with no family free it said nothing; now it shows one whose work can be changed.

The words still hold after the rules for climbing, vegetable plots, store yards and terraces. Tests: `tests/hints_later_test.gd` (14, on a made-up town), and `tests/qa/hints_later.gd`: two saved towns are brought to each moment, and the hint comes, points at the right house or steps, and goes, with real clicks. The first hints once more in a new game: `tests/qa/hints.gd`, 8 families, 0 wrong. Not seen on Adam's PC.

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

