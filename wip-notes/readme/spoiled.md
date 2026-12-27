**What spoiled is on the production graph (O5)**
- The graph of every food has yellow-green bars: what spoiled each night. Under it stands "Spoiled last night: 9 fish", and how many in all over the time shown. "All food" adds every food up. It works for each town, the island and all towns.
- It said 0 before, because the records took the day from a sum made ahead of time, in which nearly everything was sold. Now they take what really happened to each crate: made, eaten at home, bought, salted, sent away, spoiled, or still there. For each food and each day this adds up to the last crate (`tests/spoiled_test.gd`; `tests/qa/spoiled.gd` plays a saved town on and checks it).
- So the blue line (supply) is true too: it can be lower than before, because it counts only what families really fetched.
- The first night after loading an older save, only what spoiled is new; from the next day on every number is.
- Salted fish is counted from the town's stock, as before. "All food" stood in the list twice; now once.
- On the resource chain, food that spoils while no family went short no longer turns the way to the market red.
- No rule and no number of the game changed: the scripted game has the same coin, goods, families, levels and houses, day by day.
- Picture: `docs/progress/adam-feedback-2026-12-28/o5-spoiled-old-new.jpg` (old left, new right; the boats catch five times as much here, for the picture only).
