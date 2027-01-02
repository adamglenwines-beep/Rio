# BREAKDEPTH1: See where a breakwall can go

Adam's wish, 31 Dec 2026. Waits for his go. Needs first: nothing.

- [ ] **While a breakwall is in hand, the water is shaded by its depth**, as the Pier tool does, so that he can see where a breakwall can go.
  - **Where:** `godot/scripts/depth_shade.gd` (the shading) and `godot/scripts/field/field_shore.gd` (the Breakwall tool; the Pier tool and its shading are in `field_harbour.gd` beside it). Use the same shading, with the breakwall's own depth limits, not the pier's.
  - It comes with the tool and goes with it (Esc, another tool, built).
  - *Done when* the shaded water and the breakwall's own yes or no agree at every spot tried, and picking the tool causes no hitch.
