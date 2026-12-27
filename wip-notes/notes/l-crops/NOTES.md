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
- Not timed on a real graphics card.

## Checks (26 Dec, commit 19595a8f; b79d13f4 adds one line on the card, checked with house_facts, ui and `growers`)
farfull: rule tests 149 of 149, stories 13 of 13, picture check 0 faults, scripted game PASS with the same words as the published terraces version
(8dff56b8 / e433788d), clean start PASS, playtimes no script errors. Sheet: docs/progress/adam-answers-2026-12-26/k7-crops.jpg (raw frames deleted).
godot/tests/qa/terrace_tool.gd.uid is untracked and was so before me.

## The judge's three faults, mended (27 Dec, branch wt-l-crops-pub in /home/user/wt/sea; part 2 on wt/light still has the old code: merge this in)
1. **Pickers up the walls.** `FootWays.round_terraces` has a search of its own now, `_round_walls` (not `over_ground`): squares of 1 m, the box holds every wall in the way from end to end, houses and
   buildings are walked round inland too. `rise_of(a, b)` = the most a stretch rises in a metre beside the lanes (9 = on a wall's leaning face; without that they went up it slantwise). Over 0.8 m costs a lot, over 1.3 m is
   never done. Numbers: foot_ways.json `terraces`. A way takes 0.13 s at most here and is kept until something in its way changes (`_led`). In the late save (walls of 46 and 30 m): 163 ways, none over 0.85 m
   in a metre (before: 83 over 1.8 m). The ways are long: 47 and 85 m where it is 16 and 26 m straight.
2. **Built over.** `Terraces.measure(w, stop)` notes what the town took (`w.gone` squares, `w.over` by what, `gone` on each tree); `TerraceTool.measure()` asks it for all planted walls at every `_rest_ground` and in
   `_changed`, only where something near a wall has changed (0.3 ms when nothing has, 4 ms a wall otherwise). `workable` = free ground >= 40 m2 and at least 2 trees standing (all, where it never had 2). Ground within 1 m of a
   house or lane counts as taken; a plot only approved takes nothing. IslandTrees hides what the rules gave up, so no tree without its rule or the other way round. The card: "A lane and houses stand on most of it: 52 m2 are still free."
   A terrace on which enough is left feeds a full family as before (no less for less ground: that would be fertility).
3. **Empty short terraces.** `Terraces.rows`: walls under 12 m have their trees evenly round their middle, none left out; any wall with fewer than one tree (two from 8 m on) gets them where there is most room (`_tree`). None of 2500
   walls of 6 to 20 m on the four islands stays empty. A short wall made longer goes on from its first tree (`stand`).
Tests: `_short`, `_over`, `_ways` in tests/terrace_crops_test.gd (20 s); a lane over the lemons at the end of `growers`. Measuring scripts and picture runs: l-crops/m (h.sh ways late ways --qasave=late; h.sh short short short; h.sh play play play; q.sh).

All checks once more on this (k7csea/full.out): 151 rule tests, 13 stories, picture check 0 faults, clean start, playtimes, scripted game PASS with the same words as before (8dff56b8 / e433788d). Sheet k7-crops.jpg taken anew (l-crops/m/sheet.py; raw frames deleted).

# PART 2, the bare map (step 4): notes
## How it works
- data/ground.json `start_terraces.on` false: Island._bake_natural gives back the hill as it was and "terraced nowhere"; Island._load leaves out vines, lemons, olives. Put it on true for the old islands (how the before pictures are made).
- Icons of planted terraces on the map: main.gd terrace_icons(). Goal card: field_screens how_to_play (words next_wall, next_grower in terraces.json). Too long a wall for a town without a store house: words short_heap.
- Scripted game: step "terrace" (fresh_start.gd _terrace; clicks: fresh_plots.gd wall()). Three of them before the lemon, wine and olive growers; the church got its own spot (77, -10), see below.
## Found and mended by the second helper (27 Dec)
- Town of 73 to 77 families instead of 104 at the end: NOT the terraces and not the bare hill as such. The script looks for the church's ground nearest to (62, -46); on the bare hill it found it much nearer, so the
  street to the church was half as long and 8 houses had no place. The church is now asked for at its old spot.
- Picture check "they are pulled down": the check looked in the middle of a wall's coming down. The town is drawn again at once, the wall's own ground, plants and trees follow some pictures later. The check now lets them finish (field_drawing _f2_check).
- Clean start: names of things read with the first wall are in the list KEPT; IslandTrees.shown counts the island's own trees only.
## New late save
l-crops/xdg: $S/xdg-lbare/.../late.save = the scripted game with --pdsave=bare. farbare.sh = farfull.sh with that save.
## Checks (27 Dec, "lc6", all on commit "church stands at the end of its old street again"): all passed
152 rule tests, 13 stories, picture check 3658 houses 0 faults, clean start 0 left over, playtimes no works, bare_map.gd words 0 not right.
Scripted game PASS. New words: 81d8568313e354d6d945e9afcc87233a / houses faaefb466f51ac30c33c571bb1ee48fd (before: 8dff56b8... / e433788d...).
Town's course old / new: 12 families day 8 / 8; town level 2 day 10 / 10; 20 families day 15 / 22; 30 day 23 / 29; level 3 day 53 / 55; 70 day 67 / 69; 100 day 78 / 78; day 100: 104 / 103.
Stone: 2 on day 2, 4 on day 4, 6 (all the heap holds) from day 6. Smallest useful lemon wall is about 4 stone. The script waits till day 12 because the lime kiln comes first in its plan.
## Open
- Thin dark level streaks across hills and rock in the upper part of near pictures (PC renderer on the processor): in the old map's pictures too, same place. Looks like the seam between two rings of the sun's shadow (sun_reach.gd). Not looked into.
- Cliffs were shaped round the old terraces; not baked again (step 6 of the design).
- A late save in the PC renderer does not close by itself on GitHub's machines (pictures are all there; g.sh stops it after 300 s); other helpers' runs did the same.
## The judge's two faults, mended (27 Dec, third helper)
1. Too small a terrace: `Terraces.lack(w)` = "small" / "built" / "no_tree" / ""; `Terraces.lacks(spot)` the nearest such wall per crop, put into a house's `near` as `lacks` (near_dists). `Trades.lack / lack_words` (words: trades.json `lack`)
   serve the refusal, the idle family's reason, and the house card's walk row (ui.json `lack_ground`). A house too far from it hears "the nearest lemon trees are N m away". Goal card: terraces.json `next_lack`, only when no planted wall is workable.
2. Built over: came with the crops' own mending (wt-l-crops-pub2, 818e0aa0), merged in. Judge's case again: 0 of 7 trees, 9 m2 free, lemons 0 a day, the family idle, no picker, refusal, goal card and card agree.
Checks for both: tests/bare_map_test.gd `_small`, tests/qa/bare_map.gd --do=words (small wall; built over). Replays: l-crops/fix/h.sh sm play2 small, ov play over.
Branch now holds v1.457.
3. Found by the clean start: FootWays.forget() did not clear `_led` (ways round the old town's walls). Mended; part 1 alone needs it too.
Checks (27 Dec): lc9 on the merge with v1.457 (all passed but the clean start), lc10 after the mending: clean start 0 left over, 154 of 154 rule tests. bare_map.gd words 0 not right.
Words now 77c1643443eb123edc480f6fe6ede962 / houses faaefb46... (as before): from day 76 one family more reaches the osteria and there is 1 coin more; from the mended crops, not looked into further.
