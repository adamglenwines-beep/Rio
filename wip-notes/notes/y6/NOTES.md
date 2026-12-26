# Y6 boat ramp and bollards: notes (see also CHECKS.md)
- New: scripts/boat_ramp.gd (class BoatRamp: ramp, bollard, winch meshes), shaders/boat_ramp.gdshader, data/boat_ramp.json; switch StoneRun "boat_ramp", start word --oldramp.
- Hooks: field_harbour.gd _harbour_piece/_lay_ramp, prop_kit.gd add (bollard_stone), ramp_winch.gd _ready, ramp_wash.gd _mat (clearer water), rope_toss.gd loop(), toss.json new_stone, beach_haul_show.gd _goes (step_up), stone_wall.gd weed, main.gd _stone_switched.
- Look here in 30 s: y6/b.sh NAME --shore=deep [--bare=1] --shots=17 --view=his,stones,low,winch,crank (haul_bench.gd). Whole game on GitHub: y6/g.sh NAME [--oldramp] --view=... (tests/qa/boat_ramp.gd, its head explains).
- Rule test tests/boat_ramp_test.gd.
- Finished in one version, commit bddad997. Film made: y6/y6-ramp.mp4 (2.3 MB) from y6/r1. Final pictures y6/g5 (new), y6/g5_old. time2.log stopped because turn2.sh was silent for 300 s (it now prints "waiting").
- A ramp's stones take about 55 ms to lay here, once per ramp (kept in BoatRamp._laid).
- A quay's own way to the lane goes through _lay_ramp too, with direction ZERO: no boat ramp there (mended).
- Routine after try 1 done by the helper (26 Dec): checks y6/t1.out and y6/days.log, timing y6/time3.log + time4.log, sheets committed ce4c2e76, readme y6/readme.md, sheet script y6/sheets.py.
