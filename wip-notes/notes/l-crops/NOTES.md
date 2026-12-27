# K7 step 3, part 1 (crops): notes for the next helper (part 2: the bare map)
Branch wt-l-crops in /home/user/wt/light, on top of 81432829. Part 1 is in commits of its own; nothing of part 2 is begun.

## How it works
- `Terraces` (scripts/terraces.gd): `crop_of(kind)`, `is_crop`, `grounds(kind)` = the map's own fields (Island.resources) + the player's planted terraces;
  `workable(w)` (planted, built 1.0, flat >= crops.least_area 40 m2), `fields(w)` one circle per 10 m of wall with `spots` for pickers, `rows(w)` the trees.
  `root` (saved) = where the rows are counted from, so trees stay when a wall is made longer. A joined wall keeps its crop; if bare, the chosen one.
- Everything that asks "where do lemons / vines / olives grow" goes through `Terraces.grounds()`: near_dists (field_harbour), gatherers (field_daily),
  work_place (field_screens). For part 2 it is enough that Island.resources leaves out the three kinds: tests do just that
  (`_none_of_its_own` in tests/qa/terrace_crops.gd; first lines of `_growers` in tests/terrace_crops_test.gd).
- `h["near"]` is measured on refresh only. `TerraceTool._changed()` measures it again for all houses when a wall or crop changes, and refreshes the town
  only if a grower's distance changed.
- Trades: `planted(trade)`, `no_ground(trade, near)`, words `none` / `far` / `idle` in data/trades.json. A grower without ground keeps his trade and
  stands idle, reason `no_terrace`.
- Trees: `IslandTrees.planted()`, `_own` / `_own_batches`, with the map's own models. Vines: terrace_walls.gd `_plants`.
- Walking: `FootWays.round_terraces(way)` leads a way round a wall's face. Called in `track_way`; pickers in Movers use it too (`gt.way`).
  Shoppers and carriers in Movers.day go by the lanes and are not led round.
- IslandTrees: a new tree gets its far/near margin some frames after it is first drawn, else Godot shows neither picture (bare olive trees at 85 m).

## For part 2
- Island terraces' own walls, their crops, and the resource rings/names on the map all still stand. The player's planted terraces have NO ring or name yet.
- terraces.json `crops.kinds.*.tip`, trades.json `none` words and the food help already speak as if the map had none.
- Check the scripted game (its words expect growers near the map's fields), new-game goals, and the osteria / olive press words.
- The olive press place words and `lemon_grower` places in tests that rely on the map's fields will need a drawn terrace.

## Tools here (l-crops/)
- h.sh NAME growers = the proof town, no window, 30 s. `town` and `look` only work with p.sh NAME town|look (PC renderer on GitHub; 5 min).
  For finished houses in pictures: p.sh NAME town --nostages --sitesdone.
- t.sh NAME CROP X,Z = times of drawing walls, no window.
- Tests: tests/terrace_crops_test.gd (36 checks), story 13.

## Open
- One row of trees where the flat is narrow (under about 6 m); the olives are small for that reason (0.5 to 0.66 of the map's).
- The way round a wall may still step over its low end (half a metre).
- Not timed on a real graphics card.

## Checks (26 Dec, commit 19595a8f; b79d13f4 adds one line on the card, checked with house_facts, ui and `growers`)
farfull: rule tests 149 of 149, stories 13 of 13, picture check 0 faults, scripted game PASS with the same words as the published terraces version
(8dff56b8 / e433788d), clean start PASS, playtimes no script errors. Sheet: docs/progress/adam-answers-2026-12-26/k7-crops.jpg (raw frames deleted).
godot/tests/qa/terrace_tool.gd.uid is untracked and was so before me.
