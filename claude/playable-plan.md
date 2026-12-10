# Borgo: first playable (agreed with Adam, evening of 10 Dec 2026)

This is the brief for the "first playable": the smallest version that feels like a game.
Adam planned it in a chat on 10 Dec 2026; every choice below is his unless marked "Claude's
pick". A session reads this, does the next unticked chunk, ticks it off, publishes, carries on.
Working rules are those of `claude/run-plan.md` ("How a session works", "Rules for the whole
run", "Setup", "Checking", "Publishing", "REVIEW.md"), with these changes:
- Trade colours are no longer parked: see "Colours" below.
- Coin is now in. Goods other than fish, production chains beyond fish, and trade are still out.

## What Adam wants
"Really keen to get this to a playable test. To feel like a game, even if it's v0.2 of
functionality." v1.54 has houses that grow, services to place and wealth that responds, but
everything is free, unlimited and instant, so there are no decisions.

## The loop
1. Draw a path; plots appear beside it (the game already works these out and outlines them).
2. **Paint the plots you approve** with a brush over the outlined plots beside lanes. Houses
   spawn only on approved plots, as families arrive **over time**.
3. Click a house to give it a **function**, or leave it a plain home. One choice per house
   covers both the family's trade and the ground floor. First playable: **fishing only**.
4. Place fountain, shrine, market stall, wood store. Each **costs coin**.
5. **Rent** comes in by wealth band (richer pays more). A short **goal ladder** to aim at,
   e.g. 5 families housed; 12 with water and faith; 20 with half prosperous (Claude's pick).

## Rules agreed
- **Zoning model:** approve plots, then pick a function per house (Manor Lords with a
  Foundation-style brush). Not R/C/I zones. Some houses stay plain homes on purpose.
- **Level 1 house:** 2 storeys. Ground floor = the function's store (boat, nets), first floor =
  home. This changes the framework, which allowed a ground-floor use only from Level 2.
- **Family:** 4 people, two adults and two children (Claude's pick). In a fishing family one
  adult fishes, the other carries the catch to the piazza. Children are not counted workers.
- **Fishing house:** only on plots near the shore. **Feeds 5 families**, itself included.
  **One boat per fishing family**, shown at the shore. Each extra family floor in a fishing
  house is another fisher and another boat. A producing house uses its own supply and does
  not need the market for that good.
- **Selling:** goods are sold at the **market in the piazza**, never house to house. The
  piazza is the heart of the town. One stall per good (Claude's pick). A stall is **staffed by
  a family from a house with no function**; clicking that house shows "Job: Market seller".
  No staff, no sales.
- **Reach is strict.** A need is met only by a supplier within climbing effort along lanes
  (as v1.53). Nobody walks across the map. Trips are calculated, not acted out; walkers may
  come later as decoration. Adam's reason: in Foundation villagers crossed the whole town to
  another market and wasted their day. He wants villages to be separate places he links on
  purpose.
- **Fuel** stays as v1.54: the wood store supplies it without limit.
- **Shop:** kept for later goods. Level 1 needs no goods.

## Colours (trade colours, un-parked 10 Dec)
- The trade sets the house colour, strongly: every house of a trade is a shade of that
  trade's colour, each a little different. Neighbours differ in shade.
- **Fishing = red.** Plain homes = pale lime or cream, with a small share in soft colour.
- Earlier test and findings: `scratch/trade-colours` branch (not for merging) and the project
  note `claude/pigments-and-colour.md`.

## Views and fixes
- **2D boxes view:** a button that shows every building as a flat colour-coded box (by
  function). It replaces "see-through buildings under the cursor", which Adam found the most
  annoying thing in v1.54 (now off by default, v1.55). Painting and choosing are done here.
- Houses must not overlap a placed service (a house bisected a fountain in v1.54).
- "Set a use" (v1.33) gives no feedback; the function picker must show what was chosen.

## Later, agreed in principle (do not build yet)
- Woodcutter: a house function, only near the woods; supplies 10 families, fewer with
  distance; its own colour (green suggested).
- Magazzino (store house): producers deliver to it, stalls draw from it; later the player
  chooses which market(s) a store supplies. This is how separate villages get different diets.
- Shops and Level 2 goods. A brush to bulk-assign functions.
- Every building in the piazza scene ("Back to the town") as a placeable building: Adam
  thinks they all look great.
- Door-to-door selling: maybe, leaning no.

## The checklist
- [x] v1.56 **M1 · Rolling sea in.** Merge `godot-v1` into `waves` as `claude/waves-branch-2026-12-10.md`
  in the project describes (expect clashes in `main.gd` only), retake the water views in both
  renderers, add the review entry the waves chat left out, publish. Check frame time with the
  sea on and off in the browser build; if it is more than 1.5 times slower, make flat the
  browser default and say so.
- [x] v1.57 **V1 · Boxes view and clearances.** The 2D boxes view; houses keep clear of placed
  services; the function picker shows its choice.
- [x] v1.58 **Z1 · Approve plots; arrivals over time.** Brush over outlined plots; houses spawn only
  on approved plots; families arrive on a clock scaled by how well needs are met.
- [x] v1.59 **F1 · Fishing and the fish stall.** Rules first (data + script tests), then drawing:
  shore-only, red, boats, feeds 5, own supply, stall staffed from a plain home, strict reach.
- [x] v1.60 **C1 · Coin and goals.** Costs for placed services, rent by band, a starting purse, the
  goal ladder, a small panel. Every number in data.

All numbers are guesses to be tuned by Adam playing. Claude cannot judge how it feels.
