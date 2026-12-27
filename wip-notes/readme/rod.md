## vX · A fishing family without a boat fishes from the shore
A fishing family without a boat no longer sits idle: somebody of the family fishes from the shore with a rod (plan, N1). Picture: `docs/progress/adam-feedback-2026-12-28/n1-rod.jpg`.
- **What it brings:** 2 fish a day, 1 for the family and 1 for the town, carried to the stall or store house its fish goes to. With a boat it rows again: 5 for the town. The number is in `data/trades.json` (`fishing.rod.feeds`).
- **His day:** he leaves home after dawn, walks to a spot at the water near his house, casts, waits, and lands a fish. He carries the town's fish himself, comes back and fishes on until about four. While he is away his rod lies on a forked stick.
- **Where he stands** (`angling.gd`, `data/rod.json`): within 90 m of his house, with a dry way there and open, deep enough water before him; not among moored boats, and not beside another man with a rod. He keeps his place from day to day while it is good.
- **Every fish is counted once,** also when a boat comes or goes in the middle of the day: who had fished that morning does not fish twice (`tests/rod_test.gd`).
- **The man** is the fisherman of the boats, with movements worked out for the rod (`rod_pose.gd`, `angler_man.gd`). Those far from view are not worked out each frame.
- **The house card** says "Rods: 1, from the shore" beside what was landed today.
- **The scripted game** is the same as before up to day 49 (it has a boat for every fishing family until then). After that it goes a slightly different way: at the end 101 families in the main town in both, needs met 79% (was 78%), purse 55 coin (was 126), and the second town founded a day earlier. When the only spare boat is lent to explorers for a morning, its family now lands 2 fish that day where it used to land 6 at once when the boat came back.
- **Not in it:** families that fish for anchovies still need a boat. The salting works take no fish caught with a rod.
- **Off:** `--norod`. A whole day of a saved town with its boats taken away: `tests/qa/rod.gd`.
