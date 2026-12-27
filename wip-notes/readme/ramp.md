## v1.NNN · The boat ramp is built stone by stone
A boat ramp goes up stone by stone, as a quay does, and takes one game day from the moment it is paid for (plan, N11; Adam, 27 December 2026): `docs/progress/adam-feedback-2026-12-28/ramp-works.jpg`.
- **What you see:** stakes with a rope mark the place, a heap of stone lies on the shore, and over it stands how far it is ("slipway 45%"). First the side walls go out from the shore with earth and rubble between them, then the stones
  of the slope from its foot upwards, row by row, the big stones along its sides, the two timbers and their iron, the paving and steps behind it, and last the bollards, the rope and the winch (`ramp_laying.gd`).
- **It is the finished ramp from the start:** the stones that are laid are the very ones that stay, so nothing jumps when the last one lies.
- **Until it is finished** no boat lives on it, its winch is not there, nobody walks on it and nothing can be built over it. A click shows how far it is and gives it up for half its coin. When it is finished the game says so and the nearest fishing boat moves in.
- **The masons rest at night.** Begun at noon, it is finished at noon the next day.
- **The price is the same:** 40 coin, no stone, so there are no goods to wait for. Length of the work and the order: `data/boat_ramp.json` "build" (`days` 0 = it stands at once, as before).
- **Checked by** `tests/boat_ramp_test.gd` and `tests/qa/ramp_works.gd --check` (in a running town, with a save and a load half way).
