# l-doors: KA6 (big doors) and KA7 (no wall through doors)
- counts: n.sh late|adam|st|stp TAG (headless); pictures: pic.sh TAG gl|pc adam|late|"--street=N --piazza --trades" HOUR VIEWS; sheet.py lays them on one sheet. Script: godot/tests/qa/big_doors.gd
- before (v1.450): *-old.log, pictures b0 (GL: rubble is black there, that is the renderer). after KA6: *-ka6.log, c0
- Adam's town: photo 16 = houses at 54.9,-69.1 (blue) and 59.3,-63.2 (green); photo 17 = 71.3,-59.2 (red) with its yellow neighbour; photo 18 not found yet
- KA6 built: facade.gd _to_the_ground, field_drawing.gd no_wide_door/door_ground, sign in _draw_dressing, low step in door_steps_view.gd
- KA7 plan: pad fronts (where houses stand behind the rim): no wall there, paving up to the fronts, hill cut 0.6 behind them, a short closing wall at the house's corner
