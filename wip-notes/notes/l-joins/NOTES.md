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
## Piece 4 with section 4 (27 Dec, helper on wt-l-dirt in /home/user/wt/foot, started from 747bf773)
- New: scripts/steps_bank.gd (preload const PlotField.StepsBank, one per field: f.banks), data/steps_bank.json, tests/qa/steps_bank.gd (own check: run it after every change to floors, flights or the cut:
  --qa=res://tests/qa/steps_bank.gd --qasave=late, headless, 1 min; "Bank: PASS"). Changed: field_drawing.gd (_cut_lanes' end, new _cut_out(), end of _uphill, _ground_drawn), plot_field.gd on_new_ground, lane_stone.gd (kind 3 lays
  nothing), stone_wall.gd step(ragged), ground_cover.gd _paint_wear (map has a second channel now: RG8), terraces.gd town_stop, main.gd (one line), field.gdshader (seam, on_bank, gravel), joins_count.gd, new_game.gd KEPT.
- The dirt's way ("paint") is in data/steps_bank.json dirt.way, NOT in meets.json as the plan says: two helpers were writing at once.
- MERGING with pieces 2 and 3: joins_count.gd was changed on both sides: keep both (mine: _ground, _cut_here, the bank line in _sides, the words of "no side"; his: PierRow, threshold, _drawn_twice). NOTE count.sh copies the
  tool from wt/boats into any other checkout: use p4/count.sh (without that line) until merged. lane_stone.gd: in his _lanes_of/side walls kind 3 must stay empty (no foot.along). New walls beside a flight, corner blocks and
  paved scraps must be told to StepsBank._solid (then the bank keeps off); a lane whose flight is taken away or shortened by piece 3 needs nothing: banks read lane_ys, plots.lines and meets().flights_of().
- _cut_out() runs at the END of _uphill, when the lanes' floors are known (piece 1's cut ran earlier).
- The hill under the cliffs' rock: DrawnGround gives z > 0 while a town is being loaded; _h() puts it back, else the bank stopped halfway up the steps of photo 20.
- What is left in his town: 2 places "dirt over" (half a metre at the foot of two piazza flights, 68.4,62.1 and 72.6,-46.0: the hill rises through the last step; cutting there leaves a hole at the foot) and 0.7 m "no side"
  (lane 2's steps at 77.2,-49.8: no room for a bank between house and steps). Piece 3 moves flights there: count again after the merge.
- p4/: go.sh (headless, adam|late|jfresh), pic.sh (his town, PC renderer), views.txt, count.sh, far/part_time.gd (what the piece costs), shots/p4h = his picture with the final code. (The copy of 747bf773 used for timing is gone again.)
- Costs (old and new in turns): late save, GitHub, 5 turns: one lane changed 26.7 -> 41.4 ms (+14.5; 20 allowed), nothing changed +7 ms in the cut's own part and nothing in the whole redraw (112 / 112 ms). His town, here, 4 turns: 28.9 -> 58.6 (+29; 65 allowed).
- Seen, not mended: a blue sliver of a hand's width beside the wall top at the head of the steps at 72,-58 in the late save (yard/shots/p4late4/l2.jpg, near 590,85). It is there in p1b too, so it came with piece 1; piece 2 opens that place anyway: look again.
- Frames (GitHub, software renderer, late save, 4 turns): close by the steps 679 old / 674 ms new, the whole piazza 964 / 942 ms: no difference above the noise. Not measured on a GTX 1050 Ti.

## Pieces 2 and 3 (openings, one wall for each drop, one flight in each place): done in wt/boats, branch wt-l-join1 (27 Dec, not pushed)
- What draws what: meets.gd (openings, edge codes, blocks, bends, tails, slivers), meet_stone.gd (blocks, a pier's landing, seam = a floor that runs out on to the one beside it, _lip), quay_stone.gd (`over`: slivers between two quays), quay_tool._one_place (one flight per place), lane_heights._side_lane (`slid`: a short lane between a lane and a quay is a slope, no steps; its floor is drawn over the quay's).
- Meets.edges keeps its results from one record to the next (PlotField.edge_memo, by content). Afresh 131 ms, kept 12 ms, the same for all 41 surfaces of his town (p2/memo.gd). Whoever makes edges depend on something new must put it into Meets._content or _beside.
- Tools in p2/: gl.sh (quick pictures), go.sh / gq.sh (a script in a saved town), dbg.gd (--spots=x,z,far;...), ls.py (faulty places of a count), ramp.gd, far/redraw_time.gd (turns.sh RT). GitHub may only have the ones in far/.
- joins_undo.gd: late 12 checks, 0 failed. His town 16 checks, 7 failed, two causes, both rules from before KA3: (1) the test's road runs right through the ramp he made at 76.8,-70.3, so the ramp is dropped and steps come back (v1.457 does the same, p2/hold2.gd);
  every later check carries that. (2) KA4: a quay built where a road already ends keeps clear of the road (122 m2), built first it fills the gap (132 m2).
- redraw_check on his town: 8 faults "buildings DIFFERS", the same 8 in v1.457 (p2/redraw-his-old.log). Late: 0.
- MERGE with piece 4: photo 19 close by shows a blue slit left of the flight (lane 3's own steps, about 70.4,-42.1): the hill is cut there and nothing closes the cut's face. That is what the bank does: look again after merging, and run p1/holes.gd.
- The count over-counts at slanted corners (its lines cross the edge stones beside the opening) and counts the wanted slopes and floors laid over one another as "overlap": judge by the pictures as well.
- Not done: the other way round for photo 19 (cut the hill and bend the lane).
