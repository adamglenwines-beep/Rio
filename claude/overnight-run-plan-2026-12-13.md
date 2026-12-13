# Overnight run brief (Adam, 13 Dec 2026, night): starts after the follow-on run and its bug chunk

Unattended; take the most reasonable reading and note it in PROGRESS.md. Each finished item its own published
version; fresh start passes after every item; numbers in data; rules apart from drawing. Saved games from v1.141
on must still load (convert where the format changes; say how). Judge looks and frame rate on the PC renderer
(Forward+); keep the browser build working. **Test through the clicks:** for every item that adds or changes
something the player clicks, a scripted check through the same input path the mouse uses.

## The run, in order
- [ ] 1. House levels, the "ladder" rule (core change, first). A house has one level = its top family's level,
  level + 1 storeys. Families form a ladder: a level N house holds families at N, N-1 ... 1. Each family judged at
  its own level; ready = every family has its own level's needs met. Upgrade (player approves): the house pays the
  next level's cost once; every family moves up one; the house gains a storey; a new family moves into the new floor
  at level 1. Level 5 keeps 5,4,3,2,1. A family that leaves is replaced by a newcomer at the leaver's level. Demand
  falls (accepted); production "wanted" lines follow the ladder. Rent unchanged. Old saves: house level = highest
  family's level; rebuild the ladder below it. Tests: 1-family house to 3 -> 3,2,1 and one payment per step; leaving
  refills at its level; ready only when every rung met; pop-up shows one level and one Upgrade.
- [ ] 2. Town levels count houses, not families (towns.json town_levels: houses at level 2/3/4/5, as Manor Lords
  burgage plots). Retune so the fresh start reaches each town level about when it did; check band goals still make
  sense; town pop-up shows houses.
- [ ] 3. Boats you own are visible: idle owned tartana/leudo moored at their town's dock (alongside, spaced,
  bobbing), or at the boatyard if no dock; a loaded founding boat waits at the dock with cargo on deck.
- [ ] 4. Founding a town easy to find: clicking an owned boat at the dock opens the dock pop-up on that boat's page;
  with a boat loaded for founding, Spring labels on charted islands get a "found a town here" hint and the well
  tool's ghost shows the cost; clicking an uncharted island says "Not charted: send a boat from a dock (Boats page)"
  and offers to open the dock; a "How to found a town" line on the dock's New town page.
- [ ] 5. Map layers button (bottom bar or top right): tick boxes for resource spots, springs, reach rings, boat
  courses, sea lanes (Manor Lords' Overlay). Resources by zoom: zoomed out, round map icons with hover labels (kind,
  amount, a crown for a rich spot e.g. Portoro); zoomed in they fade. Use data/icons.json. Pictures zoomed out and in.
- [ ] 6. Tidy Test tools: one window, closed by default, tabs (Look, Sea, Rules, Time, Debug), a filter box,
  nothing spread over the game view; game tools only on the bottom bar. Every switch and flag keeps working; click
  every switch once in a scripted check.
- [ ] 7. Place unused props: wine press and amphorae (winemaker's cellar door or osteria), oil jar (oil stall),
  olive mill (olive press), lime bin (lime kiln), salt tub (salting house), vegetable crate, chestnut basket, bread
  board where they fit; charcoal heap kept for later. Bread stall: focaccia display on its table
  (`display_focaccia` / `display_focaccia_tex`). Street steps, dock end cap, quay corner if there is a natural
  place, else note why. Before/after pictures.
- [ ] 8. New fabric bolts and a luxury display (Blender, gozzo treatment): dyed/undyed cloth rolls with weave and a
  folded end; folded garments for clothing; luxury stall something not cloth (glassware, lace on a board, a spice
  chest). Start from `linen_bolts_tex` (v1.46). Contact sheets and close-ups.
- [ ] 9. House card first round (issue 8), Adam's target (artifact VcfhSs5XpKZWmdFkLMZvZo, may not open): dark navy
  panel, ornate gold frame, portrait with a level badge, amber banner, tabs, needs as icons with coloured reason
  lines, gold diamond pips, green/red cost tiles, L1-L5 ladder with padlocks, auto-upgrade tick box, locked Upgrade
  until ready. With the ladder rule: one badge, families as rungs (needs met/missing + reasons), next cost once, one
  Upgrade. Plainer first round fine; say what differs. Screenshots 1280x720, 1600x900, 1920x1080, nothing off screen.
- [ ] 10. If time: issue 17 (other pop-ups less text, well card first; coin tooltip's "poor families pay 0 rent"
  up front), issue 15 (store house stall lines: what arrived and why not), issue 13 (carrying per good, production).

Do NOT build: deeper production chains; the production flow view; wells along streams; real people/animal models;
a low-coin warning; ocean round 2; stepped looks per floor.

End: handoff in claude/ (versions, what got worse, an honest read of each item from pictures, that play feel and
frame rate on Adam's PC cannot be judged here, next steps, tick-box questions). Keep REVIEW.md in its format.
