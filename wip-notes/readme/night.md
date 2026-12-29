Nobody built anything new for this version. The new things of the last day (v1.505 to v1.532) were tried together, in a town that is played: about 2,500 acts in a chance order (building, deleting, stairs, piers, roads, trades, speeds, saving and loading in the middle, buttons and keys), in three towns: `late`, the town of day 270 and a new game. After every act the books were checked: no crate was lost or doubled, no load was on its way to nowhere.

Four faults lay between the new things. All four are mended:

- **A breakwall could be drawn through a boat ramp that was still being laid.** Now it is refused, as it is with a ramp that stands.
- **After a road was deleted, people and carts on other roads could stand up to 4 m too high or too low** until the town had caught up, and in a big town that takes some seconds.
- **"Map" at the top right was cut off** in a big town, when the bar at the top was full. The pictures now move closer together, and if that is not enough the plate with the town's name gets shorter.
- **"Enough is made" stood beside "Made 20, wanted 35".** Now it says "There are enough makers": it only takes them some days.

Measured again, v1.504 beside this one, on the same machine. In the town of day 270 a click that builds stopped the game for up to 2.1 s. Now it is 0.1 s for a shrine or a store house, 0.2 to 0.4 s for a road, and 0.6 s for deleting a store house or building a boatyard. In `late` it was up to 0.25 s and is 0.1 s, with a road 0.2 s as before. At 10x the game's clock still waits for the town after building, as it did before: in the town of day 270 often more than ten seconds. After a road in `late` it waits a little longer than in v1.504.

New check: `tests/qa/between.gd`, with one part for each fault that was mended.
