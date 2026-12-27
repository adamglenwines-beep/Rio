# KA3, notes for the next helper (add, do not overwrite)
## Pieces 0 and 1 (27 Dec, second helper; the first was cut off on 26 Dec 17:40)
- Branch wt-l-join1 in /home/user/wt/boats. wt-l-doors-pub (v1.455, KA6/KA7 final) merged: in all five asking files the doors side was taken whole (our side held only the older KA7 there); no function stands twice.
- Piece 1 = scripts/meets.gd (record), scripts/lane_heights.gd (heights), data/meets.json, tests/meets_test.gd.
- p1/facts.gd + go.sh + cmp.py: what must stay (floors, ramps, walks), old against new. go.sh adam|late|jfresh facts.gd NAME; cmp.py OLD NEW x.
- Short lanes (under 8 points) now join too (lane 8 of his town, photo 13): meets.gd lane_under, lane_heights.gd _side_lane.
- TAKEN FROM PIECE 4, needed already here: field_drawing.gd _cut_lanes() cuts the hill away over lanes (data meets.json cut_in). Without it a lane that now lies lower disappeared under earth
  (late save, 72,-58). STILL TO DO in piece 4: the bank, the cut under the bank, the outer 0.3 m, on_new_ground (a terrace beside a lane does not make the cut map again), WallFoot.
  Holes to know: a lane's floor frays at its edge (the ground is seen there: hence cut_in), and is not drawn at all where a piazza's floor lies (_pad_floor): never cut there.
- "Before" = /home/user/wt/haul at v1.457 (same code as wt-l-doors-pub); counts *-base, p1/k-*-old.json. p1/count_old.sh reads it without writing there.
- At 72,-58 (late save and scripted game) piazza rim stones and a cap wall now stand across the head of the lane's steps: the lane used to lie 1 m over the rim, now it comes down to it. Piece 2 must open the rim there (HEAD).
- Scripted game: ends another way since the lanes changed (walks a little different: day 56, 1 coin of rent). It says FAIL: salted_fish and salted_fish_shipped not reached in 109 days: the script orders one
  gozzo less around day 62, 20 families stay short of fish, none is left for salting. Nothing in the rules for fish or salt changed; houses stand the same. Look again after pieces 2 to 6: it must PASS before publishing.
- Times (GitHub, late, 6 turns each): lanes' heights 2.4 -> 6.8 ms, lanes drawn 25 -> 25 ms, buildings 92 -> 95 ms. His town here: 17 -> 30 ms. Cutting: about 10 ms for each lane that changed.
- p1/holes.gd: is a floor drawn over every square of ground cut away over a lane? (0 bare squares in all three towns). Run it again after changing floors or the cut. joins_count.gd reads the hill's height, not the cut map: "dirt over"
  and "no side" stay high until piece 4 teaches it (cut map, bank).
- Pictures: yard/shots/p1b (final code), sheet yard/p1b.jpg, close: yard/p1b-zoom.jpg. All checks: p1/full3.out.
- Left as it is in photo 13: bare earth and loose cap stones between lane 8, lane 5 and the quay at 57,-101: openings (piece 2).
