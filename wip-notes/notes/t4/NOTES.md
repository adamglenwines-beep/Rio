# T4, the sailing gozzo on the new gozzo's hull (notes for whoever goes on)
Worktree /home/user/wt/boats (branch wt-boats, never pushed), `export XDG_DATA_HOME=$S/xdg-boats`, S=/tmp/claude-0/s/327723596098/scratchpad.
**Built and committed:** scripts/sail_gozzo.gd (three parts: Hull = the rowing gozzo's mesh without net, crate and fish; Fittings = mast, rudder, tiller, cleats, oars; Rig = BigRig), data/sail_gozzo.json (numbers),
kit/props/gozzo/sail_gozzo.res + sail_c/_n/_m.webp, hooks in prop_kit.gd, cargo.gd (load on the floor), field_harbour.gd (colours by owner: _sail_colours, _moored_colours), main.gd _stone_switched, stone_run.json "sail_gozzo"
(button "New sailing gozzo", --oldsailgozzo), big_rig.gd now allows a boat with no bowsprit, jib, side ropes or reefs (tartana and leudo meshes the same by hash: $S/t4/hash.gd).
**Tools:** tools/kit/props/gozzo_new/sail.py (geometry, writes the "rig" block) -> sail_bake.py (Blender) -> sail_pack.py [--mesh] -> godot -s res://tools/bake_sail_gozzo.gd -- --from=$S/t4/bake. A corner moved only: sail_pack.py --mesh is enough.
**Look:** $S/t4/sc.sh NAME --shot=name,x,y,z,yaw,pitch,dist (small scene, 30 s here; its sea is a plain plate: no hole for the hull). Whole game: $S/t4/pics.sh NAME --both --only=sea,berth (GitHub, about 12 minutes).
**Tests:** tests/sail_gozzo_test.gd (new), gozzo, big_boats, sailing, cargo, mooring.
**Decided:** nobody aboard, no movement of the sail (T2's sail can come: Fittings turns rudder and tiller by `moves.x`, Rig has `sail`/`trim`); no reef points; the yard stays up at a berth, as before.
**26 Dec, state:** all built, three looks at it, all 115 rule tests good (one failed for firewood 1 cm in the forward bulkhead, mended after). What is left is the routine in CHECKS.md.
**Mended on the way:** rudder follows the post to its top and its straps reach the pins; yard's wood like the mast's; the rolled-up sail fuller (0.115); picture run gives its extra boats to float_boat, else the sea shows inside them.
**Routine after try 1 done (helper on Sonnet):** checks farfull t4t1 (all good but the clean start: 4 left over = SailGozzo cfg/_hull/_fittings/_rig not in the allow list of tests/qa/new_game.gd; not mended), timing tm, pictures f1 f2 f3, hulls2 (no hole), sheets committed, readme.md. The "low" view on the beach is blocked by the rowing gozzo (not used).

## Judge 1 (25 Dec 17:05 UTC), looked at a550cd52: not passed yet, two short mends
1. Rolled-up sail: pale canvas in view is 39% of the old one's (8 directions, judge1/r.jpg; from ahead and above the yard hides it: judge1/c1.jpg row 3). data/sail_gozzo.json sail.roll. Judge's measure: judge1/roll.gd + the count in the log.
2. tests/qa/new_game.gd: the four names sail_gozzo cfg/_hull/_fittings/_rig into KEPT, run the clean start again.
Small: firewood aboard looks like a handful (0.54 of the size); "leans on two rollers" is not so in the game (moored boats use "Afloat").
All else good. Own pictures: judge1/a, b, c (look.gd, go.sh), scene close-ups judge1/s.

## Try 2 (25 Dec 17:05 to 17:40 UTC), commit 81b21955: both mends of judge 1 done
- **Rolled-up sail:** new number `sail.roll_shape` in data/sail_gozzo.json (uniform roll_shape in shaders/big_rig.gdshader; what it is without that number is the old formula, tartana and leudo rolled up are the same picture dot for dot: w2/bignew against w2/bigold). roll [0.195, 0.17, 0.2]: as thick as the old one (its mesh measured: radius 0.07 at the ends, 0.19 in the middle: w2/old.gd). Pale cloth in view, rig alone, 8 directions at 32 degrees: 85% of the old one (was 39 by the judge's count); each: ahead 111, 94, 76, 61, astern 44, 76, 91, 106%. Measure: `bash $S/t4/w2/go.sh NAME` (roll.gd + count2.py, 1 minute here), close-ups `GD=$S/t4/w2/near.gd bash $S/t4/w2/go.sh n1`.
  Then paler (second commit): `sail.roll_pale` [0.55, 0.48, 1.07] (uniform roll_pale): in the game's shade the roll had looked brown with near-black creases. Now 96% in all; each direction 113, 101, 91, 83, astern 76, 91, 99, 109%.
  Thrown away: roll_pale [0.7, 0.55, 1.12]: whiter than the set sail, too clean.
  Thrown away: middle further under the yard (0.62, 0.68, 0.74): the yard came through the cloth in small dark slits below the mast.
- **Clean start:** four names in KEPT of tests/qa/new_game.gd.
- **Firewood:** load_turn may give a number for each place; stacks 1.0 to 1.1 m wide in the three middle places (were 0.7). Tests sail_gozzo 517/0, cargo 85/0, gozzo, big_boats good.
- Pictures of the last state: g4 (berth), g5 (beach), g6 (colours); g2b, g3b are the darker roll in between. Sheets: `python3 $S/t4/sheets.py` (reads f1 for the sea, g4, g5, g6). All tests on GitHub 115 of 115 (t4b before roll_pale, t4c after), clean start 0 left over: PASS ($S/logs/t4new.log).

## Routine after try 2 done (helper on Sonnet, 25 Dec 18:15 UTC)
farfull t4t2 all good (115/115, stories 12/12, fresh start same words as v1.403, redraw PASS, clean start 0, playtimes 0 errors); timing tm3; pictures h1 h2 h3; sheets via sheets2.py committed; readme.md unchanged. Nothing left of the routine.

## Judge, round 2 (25 Dec 18:35 UTC)
Own pictures in t4/judge2 (r.jpg roll, s1-s3.jpg close, a1/a2.jpg sea, c1/c2.jpg 8:00 berths). Rolled canvas in view 93% of the old, lowest direction 78%. Pass; small things left: set sail looks planky from the lee, crates small, boats on the beach hover (older than T4).
