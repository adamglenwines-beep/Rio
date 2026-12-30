After a load the picture stood still about four seconds into play: two seconds on Adam's PC, nearly all of it the boats' courses for the whole day. In a big town ten shorter stops followed, from the carriers.

- **The boats.** Nothing is worked out in one go any more. In the first picture every boat takes the course it had when the town was saved. If the save has none, boats that share a course start side by side. The real courses follow a little in each picture, and no boat jumps: one that is at sea keeps to its course until it is home.
- **Why it took so long.** The courses were worked out twice: once at the load, and once more as soon as the plan of the day was there (10 to 20 seconds later). The first time was thrown away. It is left out now.
- **The carriers.** One long way round the terraces of a big town took up to a quarter of a second in one picture. Such a way is now looked for over several pictures. Until it is found, the carrier goes on along his old way, or comes into the picture a moment later. The same holds after a new lane or building.
- Nothing counted changes: no catch, load, price or trip.
- New checks: `tests/qa/after_load.gd` (the first minute after a load, picture by picture: no picture may do the boats' or the carriers' work in one go, and no boat may jump) and four in `tests/sea_traffic_test.gd` (one way at most in a picture, and the same answer as in one go).

- **On Adam's PC (test 080, late town, High, 1x):** the longest stop after the load fell from 2.47 to 0.48 seconds; the boats' share of it from 2.0 to 0.04. After the first minute neither version stood still for over 140 ms in seven minutes; the usual picture was 40.1 ms before and 41.0 after, one run each.
