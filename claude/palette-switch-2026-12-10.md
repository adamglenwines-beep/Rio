# Borgo: colour palettes and the live switch (10 Dec 2026)

**Status:** live as v1.37 · Colour palettes (`main` and `godot-v1` at `bf61328`). Adam has not chosen a palette; Sheila is the default "for now".

## What led here
- Adam wanted to review the town palette. He chose Sheila Alessandrini's stylised Cinque Terre scene (Rio-reference `style-target-v3/`) as the anchor. The Luca frame was skipped because it is not filed in the repo.
- Measured from her frames against a v1.35 screenshot (approximate, hand-sampled):
  - Already matching: ground shadow colour (blue-violet), the wall families.
  - Gaps, biggest first: sky (hers strong blue, ours near-colourless haze), lit ground (hers cooler and darker), shutters (hers deeper green), the blue house (ours greyer and paler), roofs (hers darker than sunlit walls, two tones), sunlit yellow walls (ours more orange), sea (hers bluer; a taste call).
- Six mockups were rendered for Adam to compare. He could not pick one, and asked for Sheila to go in with a switch to the others.
- Trade colours (see `claude/pigments-and-colour.md`) are parked. Adam: the colours are not locked in, for example a fishing house could be cream; come back to it later.

## What was built
- `godot/data/palettes.json`: seven palettes. Each may set house walls (with weights), a rare accent wall colour, shutters, trim, roof tile colours, paving, sea, sky and haze.
  1. **Sheila** (default): mostly coral, red and rose, some ochre and peach, a rare blue house
  2. **Sheila, a few pale houses**: the same with about one house in six cream or white. Added after another chat advised keeping some neutral buildings; Claude agreed
  3. **Sheila, softer**: less saturated
  4. **Sheila with pale houses**: about a third cream and white
  5. **Historic earths**: the limewash colours from `claude/pigments-and-colour.md`
  6. **Bolder**: strong reds, golden yellow, a proper blue
  7. **Before (v1.36)**: puts everything back
- `godot/scripts/palette.gd` picks colours. The layout rules still give neighbours different colour slots; the palette is spread over those slots by weight.
- Panel button **Colours: …** on the paths test steps through them while the game runs. Houses rebuild in place; the plan is kept.
- `--palette=id` starts in a palette; `--colours=N` with `--shots` presses the button N times first.

## Checked
- Cloud workspace, browser renderer, valley town. Stepping through the palettes and back gives the same picture as starting fresh. Stepping to "Before" gives the same picture as starting in it. Only the moving water differs.
- With `kit-plants` and `kit-textured` merged as well, the game runs and the picture is unchanged.

## Limits
- Paths test only. The piazza scene keeps its hand-set colours.
- Not seen on the PC renderer.
- The sky barely shows in the valley views, so the sky change mostly reads as less haze.
- Decided without asking: blue is a rare accent (about 1 house in 20), not a weighted wall colour; daytime sunset skies are mostly overridden by the palette's sky.

## Open
- Which palette, or which blend, becomes the game's own.
- Palettes on the piazza scene.
- Neighbour rules from colour theory beyond weights and the rare accent.
