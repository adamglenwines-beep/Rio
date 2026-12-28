## v1.5xx · Easier placing of buildings (PL1)
- **Choose the level while you place.** Dockhouse (5 levels), store house, boatyard and lighthouse (2 each). Click a number over the tool bar or press 1 to 5. Beside the building you see its level and the whole price; a thin frame shows how big it will be. The price is that of level 1 and all the steps together, as before.
- A number you cannot pay for is grey, and what is missing is red. Where the big one has no room, the frame is red and the bar says why.
- The game remembers the level for the next one of that kind, until you load a game or start a new one.
- **Right-click a button in the Build menu:** the camera goes to those buildings of this town, one after another. The button says "2 of 5" and the building glows for a moment. None: the button shakes and says 0.
- **Thin green arrows** run from the building in your hand to the nearest five of the same kind in the town. If one is out of view, its arrow stops at the edge and says how far it is. They fade while you move the mouse fast.
- While a building with levels is in your hand, the keys 1 to 5 choose the level; otherwise they are the camera's views, as before.
- Numbers: `godot/data/place_help.json`. Tests: `tests/place_rules_test.gd`, `tests/qa/place_help.gd` (real clicks).
