# TRY 3 (25 Dec 20:22 UTC), READ THIS FIRST: built and committed, NOT YET LOOKED AT beside his picture. The parts below are older
The judge's list for try 3 (lanes in sun, left plaster, grass, stones like gems, 6 % redraw, yard pebbles, sheet with a 17:30 column) is in the brief. What was done:
1. **The foot knows where the sun falls** (shaders/soft_foot.gdshader): no longer unshaded. EMISSION = the darkening in the shade (m), light() takes m - m_sun off where the sun comes through (ATTENUATION of the directional light at LIGHT_VERTEX = the
   place itself). Checked in the lab (lab.sh NAME, 20 s, on this machine): works, negative DIFFUSE_LIGHT is fine. Remember that these numbers are linear: 0.5 looks only 25 % darker.
   data/soft_foot.json shade.sunny = [wall, ground, strip over the paving stones, its width m, darkest]: 1.2, 2.6, 0.5, 0.16, 0.24. Raise ground (or lower "darkest") if 'stone foot, sun' in lane2 is under 30 %, his 45.
2. On the wall in the lowest 9 to 17 cm close by, in the shade, the stain gives its colour only (only_colour): the left plaster should now be about the game's own 50 %. The ground there still adds joint soil; if the sum stays over 55, lower near[3] (0.5).
3. Joints: soil darker and browner (ground.joint), reaches further out. Noise along the wall smoother (it made upright stripes).
4. Grass in lanes: blades only, thinner, 2 to 4 together, over half near an end of a wall (plants.ends), light 1.9 -> 1.35, less yellow.
5. Loose stones: one level top with one normal, low sides, smaller, 80 % gather at free corners, up to 1.1 m from them; yards: in the inner corners and within 0.35 m of the walls; pebbles in the yard's picture share 0.2 in the middle.
   In a2 (first set of numbers) they looked like thin LEAVES: high is now 0.22 to 0.40 (was 0.14 to 0.26); not seen yet. Also too few at the corner: look at slope2, count about 25 like his.
6. Cheaper: _earth_foot takes the spots _part has just found (part.spots) and asks nothing anew; strip cut every 1.05 m at painted houses (Foot.cut). Look at slope views whether the strip breaks where the ground is rounded; if so cut = 0.6.
   pr1 (clocks, GitHub): whole redraw 527 -> 558 with the clocks in it (5.9 %); feet alone 12.9 -> 47.1. Still about 5 to 8 ms too much. Ideas not done yet, best first:
   a) weeds 3.1 ms: every plant calls spot(p) (now 2 to 4 a clump): ask once for a clump, or take the height from S by lerp as the stones do; find the nearest S by going along us, not by scanning all;
   b) stones 5.8 ms: fewer tries (chips.per_m earth 4.5 -> 3.4, yard 7 -> 5.5) and throw the dice before the heavy lines;
   c) look round 2.8, wall data (p1 prep) 2.7 (_wall is worked out twice a house: hand it on to _earth_foot), spots 5.9, ground heights 4.3.
   Tools: bash prof.sh NAME (puts clocks in, sends to GitHub, 2 min, puts the files back), then python3 profs.py NAME.log. The commit's old/new turns: CHECKS.md point 4 (ab9).
Runs under way at 20:22, sent before the last change of the stones' height (all else as committed but for point 6):
   b1 = lane2, slope2, yard2 at 11.5 (log b1.out, folder b1); b2 = lb, ld, la, se (the judge's other views, by opc.sh). a1 and a2 have the FIRST numbers (sun far too weak): do not judge by them.
**b2 has been looked at (20:32):** the shader is right in the real game: in se (slope, sun) the soil is clearly darker at the wall and fades softly; in ld a soft shade under the step in the sun; in la the wall's foot in shade is still dark (look at it beside
   judge2/j2/la old); no grass glows in the lanes any more. Still off: the loose stones there are only about 6 and thin as leaves (the new height is not in b2); one yellow tuft on the slope (bottom left of se: "grass" on earth, plants.dry / light.earth 1.3: make paler);
   lb and ld are walls mostly of doors: little can show there. **b1 (lane2, the one that counts) had not come back: if b1/ is missing, start it again:** ./pc.sh c1 --how=new --hours=11.5 --samples=4 --only=lane2,slope2,yard2
Next: joins.sh b1 ; beside.sh OUT b1 11.5 lane2 yard2 slope2 ; tune ; then a last set: lane2, yard2, slope2, back40 at 11.5 AND 17.5, night 20.5 (does the moon make the join too dark? light() counts any directional light brighter than 0.1 to 0.8),
   town100 (no line), a frame by --frames (the foot now asks for the sun's shadow: a little dearer; check under 5 %); soft_foot_test; the sheet with a third column at 17.5; CHECKS.md: its commands still hold, add the 17.5 column.

# FOR THE THIRD HELPER (25 Dec 17:05 UTC): the building is done. ONE LOOK IS LEFT
v10/y1 (slope2 and slope at 11.5, commit 2ccbc910) was still running on GitHub: https://github.com/adamglenwines-beep/rio/actions , log y1.out. If it is lost: $D/pc.sh y1 --how=new --hours=11.5 --samples=4 --only=slope2,slope
Look: the loose stones must be thin flat slabs lying in the ground, not little boxes with a black front (in x1 they still were a bit boxy). Too many sunk = raise "* 0.1, at.y" in soft_foot.gd (chips) a little; too thick = data chips.high.
If they still look like boxes from below: lighten their sides in _stone_shape (0.9 and 0.75), or make their edge slope more (0.70, 0.84 -> 0.55, 0.75).
Night (y2, 20.5) was looked at: fine, yards do not glow, doorways clean. Everything else was looked at and is good. Then hand in ready, and the routine helper does CHECKS.md.

# V10, TRY 2, state on 25 Dec 16:25 UTC (second helper). READ THIS PART FIRST; the parts below are older
Looked at and tuned in five rounds beside Adam's picture, always at 4 samples (then the game's own soft dark in corners shows, as on his card). His card has that dark ALWAYS: in the lane it alone makes the join 53 % darker (his picture: 49 %).
So close by the foot now adds almost no shade on the wall (shade.near in data/soft_foot.json: 8 % on the wall, 50 % on the ground), and from 40 m on 2.3 times the shade, as the game's own dark cannot be seen there.
If Look has contact_shade off (quality.gd), the foot makes the whole shade itself (SoftFoot.corners). Yards: shaders/yard_earth.gdshader lifts the sky's light (yard.lift), because the corner dark made one brown hole of a yard.
QA: soft_foot.gd now really draws the yards again for --how=old/new (before, "old" showed the new yard floor: so v10/o4/yard2 is NOT old).
Rounds: n2 -> r1/r2 (r1, r2 also have the OLD way at 4 samples) -> s1/s3 (day), s2 (17.5, old and new) -> u1/u2 -> x1 (last). Sheets: beside.sh OUT DIR 11.5 (his | ours), joins by join.py.
Last commit's changes over u1: loose stones lie on the slope of the ground, thinner, gather round free corners, lie beside the wall and no longer inside it.
A white glowing ball in "front" and "piazza40" at 4 samples: one broken dot (not a number) on a wall high above the ground, nowhere near the foot. w1 = the same two views the OLD way: is it there as well? Then it is not V10's.
w1 says: YES, in piazza40 the old way has the same white ball, so it is not V10's (told to the lead).
Running at 16:41: y1 (slope2, slope: the last change, flatter stones, commit 2ccbc910) and y2 (night 20.5, old and new). x1 was looked at: good.
Left: night 20.5 not seen in try 2; low view and 150 m seen in s3 and fine; quay seen (q1) and clean. Then the routine (CHECKS.md).

## Third helper, 25 Dec 17:10 UTC
- Night (y2, 20.5, old and new) looked at: good, no glow, no line.
- Beside his picture (x1) three things were still off, mended after 2ccbc910: small dark pits in the yard's shade (the dark ring round pebbles too small to be drawn), the lane's stain a smooth fall instead of ragged patches, and more dark than
  needed right at the join (stain and soil are now up to 45 % less in the last 14 cm, close by only). Loose stones in yards bigger, more blades of grass in lanes.
- Time: laying the feet: earth strip of the bare houses 22 ms (there before V10 as well), loose stones 20, putting meshes up 13, looking at spots 9. Walls with only paving before them are no longer looked at for loose stones, fewer tries a metre.
- STATE at 18:35 UTC: finished, looked at beside his picture (v4 = lane2, lane, yard2, slope2, slope; v3 = front, town100, low; v2 = 17.5): good. Next: the routine (CHECKS.md). v5 (side, lane40, back40, last commit) may still come back.
- Time, old commit against new in turns (ab5, ab6, ab7): +6.6 %, +6.4 %, +6.1 % for a whole-town redraw from nothing. After ab7 the thin strip of earth at painted houses is looked at half as often (about 4 ms of 75 less): not timed yet
  (ab8 got no machine on GitHub). turns.sh needs QUIET=900 in front of far.sh, else it is stopped as silent.
- If it must be cheaper still: clocks by prof_in.py (puts them in; git checkout both files afterwards): earth strip 20, spots 9, loose stones 8, ground heights 6. step 1.3 in soft_foot.json saves only about 2.5 ms and was not kept.

# V10, TRY 2 (26 Dec): toward Adam's target picture. READ THIS FIRST (the first try's notes are below)
Plan's chunk V10 + his picture /home/user/Rio/docs/mockups/house-foot/1-left-now-right-target-MAIN.jpg. His rows = our views lane2, yard2, slope2, back40, hour 11.5.

## Where it stands
All of it is BUILT and committed (54e12076, 6c00ff13), rule test 231 checks 0 failed, but **NOT YET SEEN IN A PICTURE**. So the next step is: look, lay beside his, measure, tune.
Two runs started at 15:27 UTC: /tmp/claude-0/s/327723596098/scratchpad/v10/o4 (old way, 4 samples: lane2 yard2 slope2 back40 town100) and /tmp/claude-0/s/327723596098/scratchpad/v10/n2 (new way, also yard and side). Look at /tmp/claude-0/s/327723596098/scratchpad/v10/o4.out, /tmp/claude-0/s/327723596098/scratchpad/v10/n2.out. (The very first ones were stopped by g.sh: with 4 samples the first
picture takes over 5 minutes without a word; pc.sh now says QUIET=1500. An older run n1 may still come back or fail for that reason: ignore it.)

## What was built in try 2
- shaders/soft_foot.gdshader (new): three soft things multiplied together: a shade in the corner (quadratic, gone within shade.reach 0.30 m, uneven along the wall), a low green-brown stain on the wall, soil on the ground; on a lane's
  paving only in the joints (it reads the lanes' own paving picture, laid twice as in paving.gdshader). All together never below shade.least 0.34 of the light (= about 40 % darker in the picture). From 35 to 110 m it fades to 0.6 of it.
- Yards: shaders/yard_earth.gdshader + textures/paving/yard_earth_c.jpg + yard_stones.png, made by tools/paving/make_yard.py (own sums, no photo); SoftFoot.yard_floor / yard_material; field_drawing.gd _draw_backyards and _draw_yards
  (the switch "softfoot" is in the yards' key). Only the material "yard_earth" of the yards' mesh is changed; a building site that uses the same name keeps the flat one.
- Small things in soft_foot.gd: "chip" flat loose stones on earth and in yards (MultiMesh, 32 m squares), "grass" blades and "leafy" weeds, own shapes. Pale tufts singly or in twos and a thinner strip of dirt on open earth: LaneStone.Foot
  has `light` and `per_m` for that (bare houses: unchanged).
- Nothing on quays: spot() gives "" there, on_quay(), quays are in _squares() and in the feet's sig. The late save has no quay: `--quay=95.6,-9,100,11 --only=quay` puts one behind the houses at 93.3,3.1 (checked headless: nothing laid; NOT seen
  in a picture yet).
- Everything is in data/soft_foot.json with an about line: shade, wall, ground, yard, chips, plants.

## Measuring (the same way on his picture and on ours): python3 /tmp/claude-0/s/327723596098/scratchpad/v10/join.py NAME=WITH,WITHOUT,VIEW ...
target/VIEW-left.png and -right.png are his eight pictures (cut.py). Darkest right at the join, his: lane left plaster 49 % (21 to 69 along it), past the door 48, stone foot in sun 45; yard house wall 13 (-4 to 37), far wall 5; slope base 19,
back corner 33; seafront 18, 14, 26. First try: 65, 59, 52; 29, 4; 36, 46; 19, 15, 28. (The lead's own measure of his picture: 25 to 45 %.) His fades: lane 30 % at 10 dots = 8 cm, 15 to 21 % at 15 dots, gone at 30 to 40 dots = 25 to 30 cm.
WITHOUT for ours = old at the game's 2 samples (final/VIEW-11.5-old.jpg: the cloud shows no corner shade with it, and neither does his left half). So new at 4 samples against that = all the dark in his own game.
And o4 against final/...-old.jpg = what the game's corner shade alone does. If the sum is over 45 %, raise shade.least and lower shade.much.
Commands: cd /tmp/claude-0/s/327723596098/scratchpad/v10; python3 join.py "his=target/lane2-right.png,target/lane2-left.png,lane2" "new=n2/lane2-11.5-new.jpg,final/lane2-11.5-old.jpg,lane2" "corner=o4/lane2-11.5-old.jpg,final/lane2-11.5-old.jpg,lane2"
Yard's ground, mean colour in the sun (540,300,120x120 of 960x540): his 217,181,131, spread 14; the old flat one 204,176,128. In the shade (700,150,60x40): his 85,71,62, spread 4; old 74,66,64. Tune yard.colour / punch / share to that.

## Look for, with a hard eye
Sizes: loose stones in his row 3 are 8 to 20 cm long, flat, pale, 12 or so at the corner, 2 to 3 a metre; his yard has pebbles of 2 to 6 cm; one or two weeds in corners, dark green, narrow leaves; a few blades of grass in the lane.
No leafy pale stars any more. Joints browner beside the wall, stones as they were. The seafront: hardly more than a soft shade. Seams: rims of the yard's floor, corners, the change from strip to open ground; whether loose stones float or sink on rounded
ground beyond the strip's width (their height goes on in a straight line there). Yards also from 40 and 100 m (does the pebble picture shimmer or repeat every 2.4 m?).

## Time (headless, late save, old way against new way in one run): redraw from nothing 762.8 -> 787.8 ms (+3.3 %); feet from nothing 20 -> 70 ms; one house changed 12.8 -> 7.7; one lane 13.1 -> 6.6. A frame: not measured for try 2.

## Left to do
1 look and tune (above) by day, evening 17.5, night 20.5; 2 quay picture; 3 his height 100 and 150 m, low; 4 CHECKS.md is still that of the first try with the lines at its top for try 2; README-section.md too must be rewritten (yards, loose stones, joints);
5 the button's name is still "Soft foot at plastered houses"; its tip in data/stone_run.json should name the yards.

---- first try ----
# V10 notes (soft foot of painted houses)
- Code: godot/scripts/soft_foot.gd, shaders/soft_foot.gdshader, data/soft_foot.json; field_drawing.gd _draw_house_feet / _earth_foot; switch "softfoot" (data/stone_run.json), --oldfoot = old way.
- QA: tests/qa/soft_foot.gd (--info, --time, --out= --how=old,new --hours= --only= --paint). Wrappers here: hl.sh LOG args (headless), pc.sh NAME args (PC renderer on GitHub, 7 min), pictures land in v10/NAME.
- Looked first: most painted houses stand on a stone foot (plinth or base), plaster meets the ground only at poor and rich houses.
- Headless times 1st try: whole feet from nothing old 17 ms new 95 ms (whole redraw 725 -> 800): too dear, make _part cheaper. One house changed: 14 -> 4 ms.
- Faults found in pictures and mended: cut edges at corners with a step in the ground; strips not reaching round a leaning base; a tinted pane hanging in a gate (dirt was only worked out every 0.8 m: now also at both edges of each opening); soil under rounded ground (a middle row of points); dirt floating off a sloping corner; a cut end where a neighbour turns away.
- Cost: old commit against new, GitHub, six turns each: from nothing 668.7 -> 693.9 ms (+3.8%). Was +6 to 7% before: nearest_sample (plots.gd) fetches a lane's points once (67 -> 39 ms for 5967 spots, same answers); LaneStone.Foot.along asks each height once and builds its mesh at once (same picture, same hash).
- marks.gd on light.gd ends with rc 134 (abort on closing) before V10 too (tried twice each); on the whole game it says 69 differences in services_node before V10 too.

## Routine helper (Sonnet), 25 Dec 19:10 UTC
Done: farfull v10t2 (logs/v10t2-*; rule tests 110/111: pictures_test fails on textures/paving/yard_stones.png compress/high_quality; clean start new_game.gd FAIL: soft_foot statics and Field: soft_foot left over), ab8 (+6.2%),
time.log, marks11 (2010/0), pictures fin1-4 + quay, sheets committed, readme.md. Running: fr2b (frame timing). Nothing in code changed.
fr2b done: lane 1431->1451, low 2510->2535, town100 2104->2100 ms. Routine finished; commit a83774bb. Open: the two failed checks and redraw +6.2% (for the lead).
