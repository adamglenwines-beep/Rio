Plain faults that were met while testing.

- **Scaffolding after a load.** A house that is being made bigger stood in scaffolding two floors high after a load, even when the house had four floors. It stayed so until something else was built. Now the scaffolding is as high as the house at once.
- **Test tools, "New stonework".** Pressing it could give a script error in a town without drawn plots, and part of the piazza was then not drawn. Mended.
- **Test tools and the light sliders.** The open panel of the light sliders lay over the button "Dusk". Now the panel steps aside while the Test tools are open, and is back when they close. Where the screen has room for both, both stay.
- **Production screen, "Plant a terrace nearby".** The game was right: in the saved town of the checks the olive grower really has no olive terrace. The check was wrong, and is mended.
- **Black strips under houses** in two test pictures: they are not in the game as you play it. Only the simple renderer that the cloud uses for quick pictures draws them. Nothing was changed.
- New checks: `tests/stone_switch_test.gd` (the stonework switch) and `tests/qa/works_load.gd` (scaffolding after a load).
- Picture: `docs/progress/adam-feedback-2026-12-30/faults4-scaffolding.jpg`.
- **Scaffolding round a cottage.** A low cottage that was being made bigger had scaffolding four floors high, far over its roof. Now it ends just above the eaves.
- Its height comes from the cottage's own storeys (`storey_m` in `data/cottages.json`). Picture: `docs/progress/adam-feedback-2026-12-30/faults4-cottage.jpg`.
