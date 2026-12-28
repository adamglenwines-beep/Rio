### A quicker picture that looks the same (FPS1, HI1)

- With the soft dark in corners on, the game worked out the sea, the ground, the walls and the rock twice for every picture. Now it does so once. You should see no difference.
- Nearer than 30 metres from the eye it is still done twice, because there the shade between paving stones would have changed a little.
- The sea now only looks at boats that are in the picture.
- How much quicker this is on your PC is not known yet. The test waiting for your PC tells us.
- New, but switched off: what stands behind a house or a hill is not drawn at all. It helps most when you look from low down. It waits for the same test.
- To put the new savings off for comparing: `first_pass`, `boats` and `hidden` in `godot/data/less_painting.json` (true or false). The start word `--allpainting` puts them all off, together with the older ones.
- What else would make High quicker, with pictures to choose from: `docs/reports/late-town-frames.md`.
