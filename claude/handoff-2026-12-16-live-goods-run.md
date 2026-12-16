# Handoff: the live goods run (16 Dec 2026, unattended)

Adam: please copy this file to the project. The brief was `claude/live-goods-plan.md`; every chunk in it is now ticked
or marked. Live game: https://adamglenwines-beep.github.io/Rio/godot-web/ (a hard refresh may be needed).

## What was done, version by version
| Version | Chunk | In one line |
|---|---|---|
| v1.218 | L1 | Arrows along the lanes, joined like streams, the two ways side by side, chevrons and one big head, green / yellow / red by how quick the trip is; own pictures for fish, food and salted fish |
| v1.219 | L1b | Each mark is one picture and one number (red = something is wrong); words on the cards; the short food panel |
| v1.220 | P1 | Drawing a road suggests no plots: Change plots, Suggest plots, drag along one side |
| v1.221 | L4 | Stone breakwalls (grey boxes), drawn corner by corner; boats go round them |
| v1.222 | U1 | Scaffolding while an upgrade is built, about a day; the new height shows at once |
| v1.223 | L2 | Live fish rules, behind a switch (off) |
| v1.224 | L3 | With live fish: boats park at anchor, on a ramp or at a berth, the quickest to the drop-off |
| v1.225 | W1 | Calm water behind breakwalls: boats load and unload faster |
| v1.226 | L5 | With live fish: loads move along the lanes with their badge; marks count what is there now |
| v1.227 | U2 | An upgrade's materials are carried to the house before the builders start |
| v1.228 | L6 | Live fish tested side by side, tuned, switched on |
| v1.229 | L1c | The arrows redrawn to match the agreed picture (added by you during the run; done after L6) |

Every version has a section in `godot/README.md`, notes in `PROGRESS.md` and an entry with a picture in `REVIEW.md`.

## Live fish: off against on (L6)
Each run: the same scripted game (the fresh start, built to about day 80), then 30 days by the game's own clock,
with a few upgrades approved in both (their goods carried, as U2). Cloud machine, so the times are only for
comparing the two runs; Adam's PC will differ. The freeze log names the live fish part "live fish" (it is part of the
game step).

| | Two towns, off | Two towns, on | Three towns, off | Three towns, on |
|---|---|---|---|---|
| Families with food (of 89) | 89 | 89 | 89 | 89 |
| Hungry families | 0 | 0 | 0 | 0 |
| Fish spoiled in 30 days | - | 0 | - | 0 |
| Approval | 86 | 86 | 74 | 74 |
| Coin, all towns | 3568 | 3581 | 4088 | 4101 |
| First fish on a stall | (one daily sum) | 13:06 on average | (one daily sum) | 13:06 on average |
| A game step (frame's script) | 0.05 ms | 0.27 ms | 0.06 ms | 0.30 ms |
| End of the day | 1669 ms | 1757 ms (+5%) | 1845 ms | 1875 ms (+2%) |
| Most loads out at once | - | 4 | - | 4 |
| Every fish counted | - | yes | - | yes |

- **Stress (the rules alone):** 40 boats and 250 families, up to 250 loads and shoppers out at once: 0.29 ms a 5-minute
  step; a game hour is about 9 real seconds at normal speed, so well under 1 ms a frame.
- **A badly laid out town** (a far store house, no mules, one porter; rule test): 125 fish eaten in 10 days against 130,
  and 47 spoiled against 38; the stuck and slow trips show as red and yellow arrows, and stuck fish as a red number.
- **The one-town game was not run separately** (the two towns' first town is the same game); the three-town game adds a
  third town that has no fish yet.
- **What tuning it took:** (1) a fault: carriers and loads kept their times across the turn of the day, so a carrier out
  late stayed "busy" all the next day and fish piled up where the boats landed (64 of 73 spoiled fish); mended. (2)
  Families the daily sum would give fish shop first; others only from 18:00 (data: others_from_h).
- **The switch is ON from v1.228** (every fish is counted, every test passes, and the sensible towns do as well as before).
  Test tools, "Live fish: on", switches it back off; so does `"on": false` in `data/live_fish.json`.

## What got worse
- **Live fish is on now:** the end of the day is 2 to 5% longer and each game step about a quarter of a millisecond
  longer (cloud numbers). Fish first reaches a stall at about 13:00, so a family whose larder is empty eats fish only
  that evening.
- **Boats:** since L3 a fishing boat with no clear course past a new pier stays moored in the picture (3 of 9 in the
  test); its catch still counts.
- **Drawing a breakwall:** each corner click takes about half a second longer here while the calm water is worked out.
- **Finishing a house's upgrade** costs one whole redraw (about 0.8 s in the cloud machine).
- **Finishing a road** still takes about 9 to 11 s in the cloud machine; most of that is not the plot planner.
- The marks show 0 at most places at the end of a day with live fish off: fish is sold out by then (as asked:
  "Goods still on the old daily sum show what was left").

## Not done, or only in part
- L1c: the white outline is round the building's own shape but thinner and fainter than in your picture, and hard to
  see on small stalls from high up. Side by side: `docs/progress/live-goods/L1c-side-by-side.jpg`.
- L3: the boat is still drawn at its old mooring, not at the berth it uses; no "no way out" line on the card.
- L5: the Production screen's fish graph still shows the daily sum.
- U2: material loads use the town's carts, mules and two porters but do not yet come out of the daily carrying
  allowance; carts are not kept off steps for them.
- L2: boats go out at dawn (07:00), not at 04:00: this game's day starts at dawn. Fish taken by boat routes and the
  trade post is not yet taken from the live stores. Tuna stays on the daily sum.
- Not in this run, as you asked: **stone looks** (`docs/progress/live-goods/stone-*.jpg`). Please talk them over when
  you are ready.

## Questions for you (tick one)
0. **The arrows (L1c):** are they now what was agreed?  [ ] yes  [ ] closer, but: ____
   ![arrows](../docs/progress/live-goods/L1c-side-by-side.jpg)
1. **Is live fish fun, and does it feel fair?** (Test tools, "Live fish: off" to turn it on; right-click fish to watch it.)
   [ ] yes, keep it on  [ ] yes, but tune it first  [ ] not yet
   ![loads](../docs/progress/live-goods/L5-1-a-load-leaves-the-boat.png)
2. **Is one day in the larder right?**  [ ] yes  [ ] two days  [ ] none
3. **Do mules and carts wait too long, or still leave too empty?** (They wait up to an hour for a fuller load.)
   [ ] about right  [ ] too long  [ ] too empty
4. **Breakwalls:** are the size (4 m wide, 1.5 m up), the cost (2 stone for every 2.4 m) and the way of drawing right?
   Does calm water make them worth building?  [ ] yes  [ ] change: ____
   ![breakwall](../docs/progress/live-goods/L4-breakwall.png) ![tint](../docs/progress/live-goods/W1-tint.png)
5. **Plots when asked:** does dragging along a road feel right, and can the old way go?
   [ ] yes, remove the old way  [ ] keep both  [ ] go back
   ![asked](../docs/progress/live-goods/P1-asked-one-side.png)
6. **Upgrades:** is a day of building about right, should the family stay in the house, and should new houses wait for
   their materials in the same way?  [ ] day right  [ ] family stays  [ ] new houses wait too
   ![upgrade](../docs/progress/live-goods/U1-before-during-after.png) ![materials](../docs/progress/live-goods/U2-materials-arriving.png)
7. **Does the harbour matter enough, and should you choose where each boat parks?**  [ ] enough  [ ] more  [ ] let me choose
8. **Do the walks home work:** is it clear who is shopping, and do far houses suffer too much or not enough?
   [ ] clear  [ ] far houses suffer too much  [ ] not enough
9. **What should right-clicking food do:** show fish as now, open a short list of foods, or nothing?
   [ ] fish as now  [ ] a short list  [ ] nothing
10. **Which goods next:** [ ] the other foods  [ ] workshops  [ ] stone and building materials  [ ] boats
11. **Roughly how many chunks the rest would take:** the other foods about 2 (they reuse the fish rules: a good's loads,
    stalls and larders are written for any good); workshops 2; stone and building materials 2 to 3 (U2 is a start);
    boats as live carriers 3.

## Claude's picks to confirm (tick the ones to change)
- [ ] A maker's own arrow keeps its own colour; a joined stretch takes the weighted average.
- [ ] Red replaces orange as the trouble colour in the map view, stuck loads too.
- [ ] A family "has food" when it gets every kind its level asks for.
- [ ] A plain click with Suggest plots takes that whole side between the two nearest junctions.
- [ ] "Clear suggestions" removes every unapproved suggestion of the town.
- [ ] The family stays in a house being made bigger, at its old level.
- [ ] Building time about one game day.
- [ ] Fish in a larder is fine until the family's next meal.
- [ ] Tuna stays on the daily sum (it was easier than moving it with fish).
- [ ] Trading and outpost boats keep first claim on berths; fishing boats take what is left.
- [ ] With live fish a beached boat loses no catch; the longer carry is the cost.
- [ ] Calm water: from the boat's spot, how much open sea it can see within 90 m; open water keeps today's time and calm
      water is twice as fast (the plan's times turned round so that no present town loses).
- [ ] A shopper's badge shows only close up or under the mouse.
- [ ] New houses keep their present way (no carried materials yet).
- [ ] Families the daily sum would give fish shop first; others from 18:00 (L6 tuning).
