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
- Your numbers: `data/game_start.json`. For checks: `--begin=calm` (or `normal`, `hard`, `supplies:double,wells:anywhere`) begins a scripted game that way; `--startscreen` shows the screen in a scripted run. New: `tests/game_start_test.gd`, `tests/qa/start_screen.gd` (real clicks), `tests/qa/wells_anywhere.gd`, `tests/qa/start_cards.gd` with `tools/start/pictures.py` (the pictures).
