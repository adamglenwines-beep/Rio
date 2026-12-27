**O11, steps 1 and 2 of 9** (every good carried live; the plan is `claude/o11-plan.md`). Nothing in the game's rules changes: the scripted game and 60 made-up towns give exactly the same days as before.

- **The live carriers cost a third of what they did.** The rules now look only where something has changed since the last moment (`live_day.gd`). On the test town, in the cloud: one day 226 ms before, 70 ms now; the longest single moment 7.0 ms before, 3.5 ms now. A picture with 53 carriers under way: 10 ms before, 2.4 ms now. Not yet timed on Adam's PC.
- **One place decides who goes:** `who_carries.gd`. O12 (he decides who delivers where) will hang his choices there.
- **One door to the town's stock:** `stock_place.gd`. Every change of a stock goes through it, and a test fails on any that does not.
- **Mended:** since v1.478 whoever carried fish to a salting house was not drawn. They are seen now.
- Carriers well outside the picture are moved on every 8th picture only (`off_every` in `data/live_view.json`).

![The cost of a live day, before and now](../docs/progress/adam-feedback-2026-12-28/o11-1-faster-live-day.jpg)
