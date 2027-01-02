# DEMO-TRADE2

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** Built on branch `claude/demo-trade2`, not yet published (3 Jan 2027)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** Later, order -
- **Version run:** not yet (built on v1.620)

## Adam's words (Details)

Can send boats as one off rather than regular

## What Claude found / how to do it

Goes with TRADE.

## Adam's word for the build (3 Jan 2027)

He said yes to building it now, on its own, for the trips the game has today. DEMO-TRADE (slower ships to other islands) is not part of it: ship speeds are unchanged.

## What was built

- **Where:** the dock window, Routes page (`scripts/cards/dock_routes.gd`). Two ways in:
  1. Pick a route by boat; beside Pause and Delete there is a new square with a single arrow ("Send once" on hover). It opens the box with that route's town, good and boat, set to once.
  2. **New route**: a new "Trip" line with two squares: a loop (again and again, as before) and a single arrow (once). With once, the box is called "Send once", has no "Sails every" line, and its green button says "Send once".
- **In the list:** every boat route now has a small loop before "Every day"; a trip sent once has the arrow and "Once"; a route whose boat is away on it has the arrow and "Boat sent once". Under the chart a trip sent once shows the arrow, its boat and "Once" (no more boats, no how often).
- **The rule (`scripts/routes.gd`):** a trip sent once is a route with `once`. It sails at the next dawn (even a leudo, whose routes sail every 2 days at most), takes its load the same way a route does (from the quay, the store or the stock; crates carried live where the town carries live), and never sails again (`went`). At the next dawn after it sailed, once its load is ashore (`done_once`), `field_routes.gd` `routes_day` ends it with the usual `end_route` (anything still aboard goes back, the boat sails home from where it is).
- **No boat free:** the boat of one of the town's regular routes of that kind goes: the route the player started from, else a paused route (its boat lies idle), else the first. That route gets `lent` = the trip's id: it counts as paused (stays home, nobody brings it a load, costs nothing), is not drawn and not counted as a boat in use (the trip holds that boat). When the trip ends, or is deleted, `lent` goes and the route sails again from the next dawn. The box says which route's boat goes ("From its route" and the town).
- **Words and marks:** `data/cards.json` (once, lent, send_once, regular, once_tip, regular_tip, make.go_once, make.trip, make.borrow); two drawn marks `loop` and `once` in `card_kit.gd`. No new numbers, so nothing in data needed an "about" line.

## Claude's picks (questions for Adam below)

1. A trip sent once does not count toward the 4 routes a town may send, and it may carry the same load to the same town as a route that is already there. Reason: it is gone after a day or two; an extra load should not need a route slot.
2. It sails at the first dawn, not after the boat's usual days. Reason: "send once" reads as "send now".
3. It costs the same coin a day as a route with that boat while it exists (about two days). The route whose boat it borrowed costs nothing meanwhile, so the town never pays twice for one boat.
4. Only boats, never by land: Adam's words are about boats.
5. Ending it at the next dawn (not the moment it ties up at home). Reason: the game plans routes once a day; ending at dawn keeps every crate in the same counting as today's routes.

## Questions for Adam

1. Should a trip sent once take up one of the town's 4 route places while it is out? (Now: no.)
2. Should it wait for a load (for example sail only when there is at least half a hold on the quay), or go with whatever lies there at its hour, as now? (Now: it goes with what is there, even nothing.)
3. When no boat is free, is it right that the boat of one of the town's routes goes, and that route waits? Or would you rather Send once be grey until a boat is free?

## What was checked, and how

- New rule test `godot/tests/one_trip_test.gd` (17 checks, all pass): a leudo of stone sent once sails at the first dawn with a full hold, goes once only in 7 days, the stone adds up (here + there = 50); it is not one of the town's routes; the same load as a route can be sent once; a route's boat lent: the route waits, costs nothing, one boat paid once; a save with the load at sea loads and finishes; the route sails again the dawn after; a trip deleted early gives the boat back.
- `godot/tests/boats_live_test.gd` new part `_sent_once` (crates carried live): the route's tartana sent once with stone, a save while it is at sea, every crate still somewhere (all 100), the route has its boat back the next dawn and its load comes too. 12953 checks, 0 failed.
- `routes_test` (44), `first_cause_test` (87), `lie_off_test` (1324), `works_live_test` (88): all pass.
- Real clicks, in a virtual screen (`tests/qa/dock_card.gd`, new part ONCE; it builds a dock and founds a second town if the game has none): the route's Send once button, the box set to once with the route's load and no How often, "From its route" shown with every gozzo busy, Send once makes one trip, the rows say "Once" and "Boat sent once", it sails, the game is saved with 12 stone at sea and loaded again, two days later the trip is gone and the route has its boat back. Passed, with every gozzo busy and (an earlier run) with one free. Pictures looked at: the box and the rows.

## Not proved

- Not seen on Adam's PC or with the PC renderer; the pictures were from the cloud's simple renderer.
- No save really made by v1.620 was loaded: the old save on the cloud computer was overwritten by the first check run (the game saves itself). Routes from older saves have none of the new keys, and every new key is read with a default, so they load as before.
- A boat that lies off the harbour overnight (no lit lighthouse) when its trip ends: the trip is ended at dawn and the boat sails home from where it lies (the usual `end_route`); its route may go again while that boat is still coming in. Not watched.
- The chart draws the trip's line over its route's line (same way); not changed.

## To test next week

1. Open the game (F5), click your dock, go to **Routes**. Each boat route now has a small loop before "Every day".
2. Click a route, then the **arrow square** beside Pause (bottom right). A box called **Send once** opens with that route's town and good. Press the green **Send once**.
3. The list now has a row with an arrow and **Once**. If no boat of that kind was free, your route's row says **Boat sent once**.
4. Play a day (press **5x** if you like). The next morning the boat sails, lands its load, and comes home. The morning after, the **Once** row is gone and your route says **Every day** again.
5. In **New route**, try the two squares beside **Trip**: the loop makes a normal route, the arrow sends once. With the arrow the **Sails** line goes away.
6. Save (Menu, Save) while the boat is out, load that save, and check the trip still finishes and the goods arrive.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 3 Jan 2027: built on branch `claude/demo-trade2` (helper of session 2b), not yet published.
