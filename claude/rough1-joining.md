# ROUGH1, rough seas and what a breakwall is for: note for joining (31 Dec 2026)

Branch `claude/rough1`, from `godot-v1` at 9202ffb7. All four parts are in, one commit each. No version number, nothing published, the plan left alone.

## What works
- **Which days.** One rough sunrise in autumn, one in winter, one in every second spring, none in summer, none in the first eight. They follow from a number of the game's own that is saved with it, so loading changes nothing. Never two running.
- **Who waits.** On a rough day no boat comes in, goes out or unloads where the water is not calm (the Calm water rule there already was). Calm at both ends: all as usual. This goes for routes, trips, founding boats, camps' boats and the trading ship. Fishing boats, shellfish gatherers and anglers stay home everywhere.
- **Nothing is lost.** Boat, load and trip wait. The wait is a second reason beside the lighthouse's: both must be over.
- **Seen coming.** From noon the day before, a red flag at every dock, pier head and boat ramp, and a small one beside the season in the top bar. The dock's card says why a boat waits. No message.
- **Settings.** A row in the new game screen: Never rough, or Ships wait. Calm: never. Normal and Hard: ships wait.
- **Test tools:** "Rough sea tomorrow".
- **The look.** The waves get up in the night before, are 1.9 times as high on the day with more white caps, and go down in the first hours after. Behind a wall or deep in a cove the water stays as calm as every day. Same shader, other numbers.

Numbers to change: `godot/data/rough_sea.json` (days, hour of the flags, flag, words) and `godot/data/water.json`, block `rough` (height, sharpness, white caps).

## Files
- New: `data/rough_sea.json`, `scripts/rough_sea.gd` (the rules), `scripts/red_flags.gd`, `shaders/red_flag.gdshader`, `tests/rough_sea_test.gd`.
- Rules: `lie_off.gd` (+ `data/lie_off.json`), `voyages.gd`, `chart.gd`, `boat_ways.gd`, `boats_live.gd`, `routes.gd`, `fishing_day.gd`, `field/field_daily.gd`, `field/field_live.gd`, `field/field_routes.gd`, `new_game.gd`, `save_game.gd`, `town_book_facts.gd`, `data/records.json`.
- Flags and words: `plot_field.gd`, `game_ui.gd`, `cards/card_kit.gd`, `cards/dock_facts.gd`, `data/cards.json`, `field/field_screens.gd`, `coming.gd`.
- Settings and button: `data/game_start.json`, `game_start.gd`, `start_screen.gd`, `main.gd`, `tests/game_start_test.gd`, `tests/qa/start_screen.gd`.
- Look: `sea.gd`, `sea_mirror.gd`, `shore_waves.gd`, `data/water.json`, `main.gd`.
- Two new classes (`RoughSea`, `RedFlags`): the first start after joining needs an import.

## Left out
- Spray and new sounds, as ordered. The third choice of the row belongs to HARD1.

## Checked (all without a window)
- The new rule test: a town with a breakwall works on, one without waits and has lost nothing a day later, the two waits stack, ten families eat every day. All pass.
- The tests each part can reach, about 40 files: boats, routes, trips, camps, fishing, save and load, settings, cards, and the sea and shore tests. All pass, but for one line of `shore_waves_test` ("N2: off, only its own word"). It fails on this PC only because `water.gdshader` has Windows line endings here; with plain ones it passes. Not from ROUGH1.
- Whole games played by script: 119 days with the rules and the flags in, and 30 days with everything in (at least one autumn and one winter rough day). No script errors.

## The fresh start says FAIL, and not because of this
`fresh_start.sh --old` (the way without a window), 119 days, run before the settings row and the look were in: all 102 steps done, nobody stuck, but FAIL at the end: the stone limit of the first town was passed on 3 days (81 to 83). The same game with the rough days taken out also says FAIL for the same reason (days 81 and 82, 114 days). So it is not from ROUGH1. Probably stone that already lay on the quay when the script set the limit; not looked into. It needs a look before the release. The scripted game now always uses the same rough days, so runs can be compared.

## Not checked
- **Nothing was seen on a screen**: the waves, the white caps, the flags and their cloth, the picture in the new row. The shaders were not compiled by a graphics card.
- Speed on Adam's PC. While the sea gets up or goes down the waves are worked out anew about 50 times in all; on other days nothing is added but the flags' look twice a second.
- The fresh start with real clicks, `redraw_check.sh`, a real late save, `tests/qa/start_screen.gd` (it needs a window; its expected answer was changed for the new row), and the whole check.

## Good to know
- Boats fishing for anchovies at night go by the morning they come home on: they stay in the night before a rough day and sail in the evening of it.
- A founding boat already on its last stretch in when "Rough sea tomorrow" is pressed is not planned anew.
- Goods waiting on a quay can still spoil by the ordinary rule.
- The town's sum for the day ahead still counts the usual fish on a rough day; what is really caught is none.
- Out in the open the highest crests can now reach above a dock's deck (1.2 m). They are lower near land, but look at a long pier.

## To try in the game
1. Test tools, "Rough sea tomorrow", in a town with a dock and no breakwall. At noon: red flags at the dock and in the top bar.
2. Let the next day come: high waves, white caps, no fishing, boats lie waiting and the dock's card says why. The day after they sail, with everything still on board.
3. The same in a town with a breakwall round its dock: boats keep working and the water behind the wall is calm.
4. New game, Change: the row Never rough or Ships wait; pick Calm and see it change.
