# Build bar plan: learn from Manor Lords' bottom bar (Adam, 19 Dec 2026)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

Adam asked to look at how Manor Lords lays out its bottom-of-screen icons and apply the layout to Borgo.
Learn from the layout only; draw our own pictures in our own style. Reference pictures are on Adam's PC only
(`docs/progress/ml-build-bar/*.jpg`, not committed: another game's screens do not go in a public repo).

## What Manor Lords does (seen in v0.8.117)
1. **Main bar, bottom centre:** 6 square buttons, picture only, no words (Roads, Construction, Military, Map, Help, Settings),
   about 44 px, each in a carved frame; the chosen one is lit. Hovering shows a small tooltip with the name and the key: "Construction (C)".
2. **Group row** right above it, joined to it: a slim, dark strip of small picture-only group tabs, plus one tick box at the
   right end ("Snap to Roads"). The tool's options live in this row.
3. **Cards** above the group row, only for the open group: tall portrait cards (about 3:4), a drawn picture filling the card,
   and the inputs or what it makes as small round badges along the bottom edge. Small gaps (with a tiny diamond) split the
   group into sets. No name or price on the card; those are in the hover panel.
4. While a tool is in use (Roads), the group row is replaced by a row of mouse/key hints: "[mouse] Place road point  [mouse] Cancel ...".

## Where Borgo is now (v1.271, `scripts/game_ui.gd` `_tool_bar`, strip code near line 895)
- Main bar: 9 text buttons, 128 × 40 (`data/ui.json` `tools`); only "Boxes view (B)" has a key.
- Group row: text buttons (`build_groups`); cards above it already open only for the chosen group (F3). Same structure as Manor Lords.
- Cards: landscape 256 × 192 pictures drawn 104 wide, with name and price as text under the picture.
- Road drawing: the strip shows "Finish path (Enter)", "Undo point (Backspace)" etc. as buttons.

**Status: B1 to B5 built as v1.272 (19 Dec 2026). Left: own pictures for buildings that share one.
What differs from this plan is in `godot/README.md`, v1.272.**

## Chunks (in order; each its own version)
- **B1 · Keys and tooltips.** Give each main-bar tool a key (suggest R roads, C build, P plots, F functions, keep B, G production)
  and show it in the hover as "Build (C)". Keys only where nothing else uses them. *Done when* every tool opens by its key and the hover names it.
- **B2 · Square picture buttons.** Render one picture per tool with `tools/kit/props/icons.py` (from our own models: a lane piece for Roads,
  a mason's hammer or scaffold for Build, a plot outline, a house for Functions, a box for Boxes, a chart for Production), add them to
  `data/icons.json` under a new `tools` set, and make the main bar square (about 48 × 48) picture-only buttons with a lit frame for the
  chosen one. `icons.on=false` / `--noicons` must still give the text bar back. *Done when* a screenshot shows the bar and the text-bar switch still works.
- **B3 · Joined group row.** Put the group row right on top of the main bar as one piece (no gap), slimmer, with picture-only group tabs
  (use a card picture of the group's first thing) and the tool's options (snap, undo) at its right end.
- **B4 · Portrait cards.** Cards about 96 × 128: the picture fills the top, the price as a coin badge and the main input as a small badge
  along the bottom; name, price and what it serves move to the hover panel. Split a group into sets with a small gap where it has more than 5 cards.
- **B5 · Hints row while drawing.** While drawing a road, show "Enter Finish · Backspace Undo point · Right-click Cancel" as quiet text
  hints in the group row instead of big buttons (keep Delete as a button).

Before/after screenshots for each chunk in `docs/progress/build-bar/` (our own game only). Report what got worse.
