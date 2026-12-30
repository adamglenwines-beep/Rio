Painted walls are no longer flat: you see the strokes of the lime brush, laid criss-cross, and the sun catches them.

- **Every house has its own hand.** Which way the strokes slant, how broad the brush was and how deep it went come from the house itself and never change. Worn walls are rougher, rich ones finer.
- **Where the lime lies thick it is a little lighter,** and the wall under it is not quite even.
- **Also on** side walls, chimneys, the chapel, the churches, the small stable, the lighthouses, the boatyard and the dockhouse. **Not on** bare stone, brick, window frames, corner stones or where the plaster has fallen off.
- **The colours are the same, and no wall got darker or lighter** on the whole.
- **Best seen close by.** From your usual height only a trace is left, and further off it is gone: a dot of the screen is then wider than a stroke. While the camera moves the strokes stay on their wall, and they fade out softly as you draw back (`brush1-moving.jpg`).
- **Compare it yourself:** Menu, Test tools, the tab Look, **Brush marks: on / off**. How deep: `strength` in `godot/data/brush.json`.
- **Light on your card:** the strokes are baked into one small picture that is looked at twice (the trial looked 16 times). To pay for it, painted walls near the camera are now worked out once in a picture instead of twice, and the brick under the plaster is only looked at where it shows. What it costs on your PC is measured with the next tests.
- It comes from a study of what makes a picture look real: people took a brushed surface for a photograph 77% of the time, a smooth one 27% (`docs/research/README.md`).
- For checks: the start word `--nobrush` begins without the marks. New: `tests/brush_test.gd` and `tests/qa/brush.gd` (the pictures, old beside new).

Pictures: `docs/progress/adam-feedback-2026-12-30/brush1-*.jpg`.
