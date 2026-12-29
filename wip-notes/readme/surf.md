The softest shadow edges now ask less of the graphics card, and look the same.

- At High ("Shadow edges: Softest") each dot now looks at the shadows 16 times instead of 32. The edge is drawn just as wide as before.
- Reason: on Adam's card Godot 4.8 needs 4 to 6 ms a picture more than Godot 4.7.2 for the old 32 looks. With fewer looks both Godots were equally quick.
- Measured on his PC in the made town `late` (tests 041 and 042): at the usual height the card needs 37 ms instead of 44, close by 36 instead of 40, from high up 43 instead of 51. Godot 4.7.2 needed 38.5, 37.4 and 44.6 with the old looks, so 4.8 is no longer the slower one.
- Compared before and after, by day, late in the afternoon, at dusk and at night: on average a dot differs by less than 0.1 of 255, by 23 at the most. Pictures: `docs/progress/adam-feedback-2026-12-29/edges-usual.jpg` and `edges-close.jpg` (the first two of each).
- To go back: in `godot/data/quality.json`, "soft", "very": filter 5, wider 1.0.
