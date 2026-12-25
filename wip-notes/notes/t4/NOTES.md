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
