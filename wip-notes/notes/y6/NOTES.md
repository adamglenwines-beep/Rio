# Y6 boat ramp and bollards: notes (see also CHECKS.md)
- New: scripts/boat_ramp.gd (class BoatRamp: ramp, bollard, winch meshes), shaders/boat_ramp.gdshader, data/boat_ramp.json; switch StoneRun "boat_ramp", start word --oldramp.
- Hooks: field_harbour.gd _harbour_piece/_lay_ramp, prop_kit.gd add (bollard_stone), ramp_winch.gd _ready, ramp_wash.gd _mat (clearer water), rope_toss.gd loop(), toss.json new_stone, beach_haul_show.gd _goes (step_up), stone_wall.gd weed, main.gd _stone_switched.
- Look here in 30 s: y6/b.sh NAME --shore=deep [--bare=1] --shots=17 --view=his,stones,low,winch,crank (haul_bench.gd). Whole game on GitHub: y6/g.sh NAME [--oldramp] --view=... (tests/qa/boat_ramp.gd, its head explains).
- Rule test tests/boat_ramp_test.gd.
