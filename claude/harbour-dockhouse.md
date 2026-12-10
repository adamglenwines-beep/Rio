# Harbour landing tiers and the dockhouse (Adam, 10 Dec 2026, work in progress)

Copy of the project doc `claude/harbour-dockhouse-2026-12-10.md`.

## The idea (Adam)
- **No dock:** boats pull up on the shore, people jump out and carry only what a person can
  realistically carry: one crate of fish or lemons at a time.
- **Docks / pier:** faster unloading.
- **Dockhouse:** a warehouse at the end of a dock or pier, **in addition to** the town warehouse.
  Cranes (how many depends on its level) load and unload a pallet at a time, and handle heavy goods
  (large stone, tree trunks, building materials).

## Decided so far (Adam)
- Each market is a town centre, so each market is a "town" with its own level; one island can hold several.
- The dockhouse is **not gated by town level** (a new outpost island can build one).
- Chicken-and-egg answer is **both**: a ramp / slipway with a hand winch as a middle step (medium goods,
  one at a time), and a **level 1 dockhouse built from hand-carried materials only**; cranes and heavy
  goods come with later levels.

## Suggestions, not decided
- Gate by cost, site (deep water, shelter), crane crews, maybe a one-time empire-wide crane unlock.
- Dockhouse as a buffer, porters carry on to the warehouse.
- Heavy goods inland: hoists / mule paths, or heavy industry stays near the water.
- Beaching impossible in a swell; the pier still works. Exports (wine, oil barrels) use it too.

## Open
- Numbers per level (cranes, pallet size, weight limit, speed); store vs buffer; heavy goods inland.

## Asset
- `godot/kit/props/dockhouse/dockhouse.glb`, levels 1 to 4 as child nodes. Script
  `tools/kit/props/dockhouse.py`, notes `tools/kit/props/DOCKHOUSE.md`. Branch `kit-dockhouse`.
