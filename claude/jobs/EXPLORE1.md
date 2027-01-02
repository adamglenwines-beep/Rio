# EXPLORE1: Explore by ship himself, up to 4 rounds

One job from the old list, word for word. **State (3 Jan 2027): done in three rounds.** v1.631 what she sees, v1.632 steering, v1.633 the small finds. Not played by Adam yet; the fourth round is free for what he says then.

## As it was built, with the picks (his to change)

- A boat sees about 120 m, nothing behind higher ground. An island is charted at nine tenths of its coast; then all of it opens. (`unknown_sea.json`: `sea` and `fades`, `charted`)
- The easy way stays: the boat sails round that island until it is charted, then home. About a day and a half longer than before. (`round`)
- Steering: dock, Boats, **Steer her**, or a click on a boat that is out exploring. A click puts a point, with Shift or without: usual view, small map, old sea chart. Backspace or a right-click takes one back, Enter or the button sends her.
- It costs 6 coin, as exploring does. After the last point she waits 30 s, off land that was in her way 90 s, then sails home by herself; new points at any time. (`helm.json`: `wait`, `wait_land`)
- His line and its hours never tell of hidden land.
- Eight finds: wreck 12 wood, chest 40 coin, casks 25 coin, timber 15 wood; cave, jars, shrine and whale bring nothing. Found within 70 m; the boat brings the gift home. (`finds.json`)
- Islands charted in an old save stay open.

State on the day of the split: waits. Needs first: LH1 (out), SAIL1 (out), **SHIP1**.

## The job

<!-- old list 483-489 -->
- [ ] **EXPLORE1 · go, FOG1 is out; after LH1, SAIL1 and SHIP1 (the same boats) · Explore by ship himself, up to 4 rounds.** "Explore islands by moving ship yourself only see small part of island (and blocked by high mountains) until whole mountain has been circumnavigated". "Shift click to set up waypoints, clicking on mini map too".
  - **The way:** pick a boat (dock card, Boats, or click her) and Shift-click points on the water: in the usual view, on the small map or on the old sea chart. A thin dashed line shows them, Backspace takes the last one back, Enter or a button sends her. After the last point she sails home by herself (pick). Today's "send her to the north-east" stays as the easy way.
  - Points may lie under the cover, and nothing about them gives the land away. Is there land in the way, she stops off it: "Land ahoy!" (AHOY1).
  - **What she sees:** FOG1 opens a whole island as soon as a boat is there. New: it opens only as far as one sees from the boat (pick: about 120 m, never behind higher ground). The far side stays covered until she has been round. On the chart the coast is inked in as she passes.
  - What is open can be used at once: a spring he has seen he can settle. An island counts as charted when nine tenths of its coast is seen (pick).
  - **Eight to ten small finds** along the coasts and at sea, each once: a wreck with some crates, a chest of coin, a whale, a sea cave. A picture in the town's book and at most a small gift; no new rules (picks). Round 2 or later.
  - *Done when* a boat sent round an unknown island by clicks uncovers it piece by piece, nothing shows before, the easy way still works, and it is not felt on his PC.
<!-- end -->

## What stands above it in the old list (a copy; it may speak of other jobs too)

Adam's other eight ideas from his notes (30 Dec 2026, about 1 pm): all a go

<!-- copy 445-445 -->
To "Shall I put all eight ideas on the running Code list now?" he answered on a card in the project chat: **"All eight, and nothing waits"**. The thinking behind each is in `claude/next-run-sheet.md` (IDEAS 4, 5, 7, 8, 9, 10, 11, 13). Where the two differ, this list counts. One version each, then he judges. "Pick" = Claude's choice, his to change: put each one in the handover.
<!-- end -->

## What the old list says about it elsewhere (a copy)

<!-- copy 609-609 -->
- **His other eight ideas (Adam, 30 Dec, about 1 pm: "All eight, and nothing waits"):** after the seven of 11:20 am and before every looks job that has not started (pick). "Nothing waits" means: do not wait for his verdict on YARD1. What one needs from another stays: **ROUGH1** after LH1; **HARD1** after ROUGH1 and START1; **VEG1, GOAT1 and SHAPE1** as soon as YARD1 is out; **EXPLORE1** after LH1, SAIL1 and SHIP1; **STATUE1** after DECO1's round 2 and MASON1; **GLASS1** after SHIP1. Of those that can start, in this order: ROUGH1, HARD1, VEG1, GOAT1, EXPLORE1, STATUE1, SHAPE1, GLASS1. Beside others wherever the rule "Do not leave a job waiting" allows it. If the usage runs out, the last ones fall away; put nothing half done on `godot-v1`.
<!-- end -->
