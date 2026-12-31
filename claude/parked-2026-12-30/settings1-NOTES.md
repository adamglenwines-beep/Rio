# START1 (game settings) notes
Plan: rules scripts/game_start.gd + data/game_start.json (presets calm/normal/hard; rows supplies times 0.5/1/2 of towns.json store, first town only; wells springs/anywhere; `next` taken by NewGame.forget, else Normal). Screen scripts/start_screen.gd (CardKit look): lands row (4, always visible), three cards, Change = rows in two columns (room for FAIR1), Start. Menu: one "New game" button opens it + the choice of this game shown. Opens by itself when a player opens the game (args only --play/--land). Land change goes by flag --begin= through Lands.start_words. Wells anywhere: Households.place_check.
DONE (all committed): rules, screen, Menu line, tests/game_start_test.gd, tests/qa/start_screen.gd (clicks, PASS here with win.sh), lands_menu.gd (PASS), wells_anywhere.gd, guide + DESIGN.
LEFT: pictures ui/start/card_{calm,normal,hard}.jpg + land_{4 lands}.jpg (tests/qa/start_cards.gd; runs cards1, cards2 on GitHub -> p1, p2); merge wt-twotowns when lead says; readme/settings1.md; sheet in docs/progress/adam-feedback-2026-12-28; whole check (farbare, tag settings1) + fresh start --begin=calm / --begin=hard.
fresh starts --begin=calm (90 days) and --begin=hard (96 days): 100 of 100 steps, all REACHED, records add up, but end "FAIL (coin piles up)": purse over 300 coin on 13 / 38 days (12 allowed; Normal 7). Hard waits for wood and a boatyard days 55-82, so coin lies. The yardstick is tuned for Normal and known to be chaotic (fresh_start.json about_off N26: 0 to 42 days). NOT changed: say so in the final message.

30 Dec, after the pause: pictures taken and cut (ui/start), godot-v1 (v1.583, STORE1 and DECO2) and wt-twotowns (705d19ea) merged; one "New game" button kept, their row of land buttons dropped; tests/qa/fog_lands.gd and lands_menu.gd go through the new screen.

## How FAIR1 and ROUGH1 add their rows
1. data/game_start.json, `rows`: one more {"key", "tip", "choices": [{"key", "name", ...numbers}]}. The first card's worth of it goes in all three cards' `set` (calm, normal, hard): every card must name every row, tests/game_start_test.gd says so if not.
2. scripts/start_screen.gd, `mark_of`: a small picture for each choice (one `match` arm). Without one the row has its name only. Rows whose picture is not numbers show the choice's `name` too.
3. The rules read `GameStart.choice("<key>")` (the whole choice with its numbers) or `GameStart.now.<key>` (its key). Read it when it is needed, never keep a copy: a new game and a load change `now`.
4. Nothing else: "My own", the Menu's line, saving, loading, a save without the row (it gets Normal's), the flag `--begin=<key>:<choice>` and the new land after a restart come by themselves.
5. Normal's choice must be today's game to the letter: check with the scripted game (`tools/run/fresh_start.sh`), its two words must stay the same.
6. Room: two columns, about five rows (checked by eye for two). A row that only makes sense after another choice needs a condition in `make()` (it is built anew at each click).
7. ROUGH1: a row for the sea goes in only when rough seas are in the game; no card may promise ships that sink.
