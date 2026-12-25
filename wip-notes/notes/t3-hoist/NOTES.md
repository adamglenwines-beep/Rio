# LATEST: his clothes, moments.py guide and the bake are DONE: godot/kit/props/bigboats/hoist_man.res (3.2 MB) is in the checkout and committed. Kept moments: a closed hand is at most 0.8 cm off (pull), a standing foot 0.7.
# NEXT: a small player for him (scripts/hoist_man.gd: as kit/props/bigboats/crew_play.gd, own static data and material from hoist_man.res; CrewPlay.moment(clip, at) gives rows and weights and can be used as it is;
#   head: get_meta("crew").boats.hand = {clips, ring, low, step, line}); then the plan below from point 4 on. Not yet seen dressed in Godot: look at that first, on a bench.
# T3-hoist: notes for whoever goes on (first helper, 26 Dec; stopped at 220,000 tokens, nothing visible in the game yet)
Read these notes, the plan's T3 and "How to go about it"; you need NOT read the big files again: what matters is written here.

## Done
- tools/kit/props/big_boats/crew/hoist.py: class Guide = the man who guides the load, one long take (rest, pull = hand line hand over hand, take, steer, off, leave, step). Looked at bare in
  rows (out/a.jpg): good. Hands never more than 0.4 cm short, right leg 0.8 cm at most at the end of the step. See its first lines for what each clip is.
  Quick look: cd tools/kit/props/big_boats/crew; $S/boats/run.sh quick.py guide leudo 5.6 19 l,f 3 t3h_a 10  -> $S/boats/out/crew_t3h_a.jpg/.mp4
- his clothes: `$S/boats/run.sh dress.py guide leudo` (5 to 15 min; log out/dress.log) -> $S/boats/out/crew_guide_leudo.npz. Done.
- moments.py has a mode `guide` (done): `$S/boats/run.sh moments.py guide` -> $S/boats/out/crew_hoist.bin with head.boats.hand = {clips, guide, ring, low, step, line}. `run` of the clips: pull = metres
  of line drawn in; steer = metres the ring has come down (0 to HI-LO = .46); so play steer by the height of the load, not by the clock.
- bake_big_crew.gd takes --to=hoist_man: `godot --headless --path godot -s res://tools/bake_big_crew.gd -- --from=$S/boats/out/crew_hoist.bin --to=hoist_man` -> kit/props/bigboats/hoist_man.res
  (done). A file of its own on purpose: the other half (tartana's net) changes crew.res on its own branch, in the same workshop folder; do not write crew.bin or crew.res.

## Facts (checked)
- The leudo (data/big_boats.json leudo.rig): bow +z, port +x, not scaled, beam 5.3, deck 1.184, hatch cover's top 1.584 at z 1.5..4.4, x -1.1..1.1; rail 1.09 amidships (0.54 over the deck); mast foot z .7, head
  (0, 9.6, 2.63), leaning forward right over the hatch. At a berth the yard hangs 2 m lower (`sail.drop`), over the middle line: at z 2.8 about y 7.3, with the rolled sail (radius .2 to .42) round it. So a rope
  from the mast's head straight down the middle goes THROUGH the yard: hang the block at the pier side, about (+-0.5, 9.0, 2.6), and lift from x = +-0.6 or more (rope is then .55 from the middle at y 7.3); look at it in a picture.
  Shrouds go from the head to the rail at z .15 to -1.25: clear of a load that swings out at z 2.2 to 3.8.
- Berth (mooring.gd spot: at, yaw, how "deck"/"beach"/"buoy", foot, tie, id.host "quay..."): the deck's edge is 1.3 m from the hull (mooring.json big.off), so the edge lies 3.95 m from the boat's middle line, the load
  comes down 4.6 m out. Every deck, pier, quay is 1.2 m above the water (harbour.json deck_above_water): same as the leudo's deck. Which side: (inv * foot).x as in Mooring.tie. Only how == "deck" gets the hoist.
- A day is 210 s at normal speed, phase 0 = 7:00, .88 = 18:12, after that night (short). ROUTES (field_harbour.gd _sail_route_boats; Trades.cfg.boats.sail): loaded from phase 0 on, sails at .10 (21 s: 2 lifts),
  at the other end from .32 to .62 (63 s: 4 lifts), there the rules call it empty at once (rload {}); home at .84. Later boats have `phase` shifted (late). TRADING SHIP (trade_post.json ship; always a leudo): in at .40, out at .60
  (42 s): it comes with the imports, leaves with the exports, and shows the exports at once when docked: 1 to 2 lifts off, then 1 to 2 on. OUTPOSTS: home at .92, loaded until phase 1, gone at 0 (17 s, dusk: one lift, or none).
  FOUNDING boat loading at home: _draw_moored, key "load:<town>", boat_load.cargo; the whole MooredBoats node is made anew when the load changes; under way: _sail_voyages. Outposts start with a tartana. Fast speeds: 5x, 10x.
- _show_cargo(boat, model, cargo) / Cargo.pieces(model, cargo) -> [{good, prop, variant, scale, at, yaw, colours}], up to 14 on a leudo (rig.load).
- Sizes: barrel .6 x .9 high; sack .82 x .48 x .25 (x1.2); crate .6 x .4 x .4 (x1.6); stone 1.13 x .72 x .58 (x.8); firewood .53 x 1.82 x 1.2 (x.7); fish crate .6 x .4 (x1.6); basket .44; tiles .47 x 1.08 x .4; pots 1.25 x .91 (x.9).
- Men aboard now: SailingBoat (sailing_boat.gd _crew/_board: helmsman, hand = rope man) only while under way (rule.aboard); _clothes(who). So a sailing leudo needs one man more (CrewPlay "hatch": sits facing aft, exists), a tartana
  has its two. At a berth nobody is aboard: that is to be added (day only). FISHING tartane go through the same class (key fish...): leave them to the other half: only keys route:, ship:, outpost:, voyage:.
- The rope man's haul / lower clips exist (crew_play.gd, goal "haul"/"lower", pulled() = metres, about 0.6 m/s, 2.0 s a round) and his rope is drawn by the rig (`pulled` instance uniform): use the halyard as the hoist's rope, 1:1.

## The plan (picks)
1. **What you see is what is lifted.** The load is NOT made to appear from a dark hold while pieces vanish from the deck aft: the leudo's places (rig.load) are laid anew in groups of up to 4 (a group = one lift, its pieces standing
   close, within 1.0 to 1.1 m square, on a thin board with four rope legs to a ring 1.1 m above it): two groups on the hatch's cover, z about 2.2 and 3.7, x towards the pier side when tied, others beside... NOTE only a place under the mast's head
   (z 1.6 to 4.2) can be lifted; if 14 pieces do not fit there, let a second layer or fewer, bigger groups do it, or open the hatch (hull `moves.y` = 1 shows a dark hold) and take the last lifts out of it. The plan's words are
   "out of the hatch", so a try with the hatch open and the first lifts from its cover is best if it can be done without a jump. A pick to be named either way.
2. **One lift, unloading, about 14 to 16 s** (one time line; loading = the same backwards): 0 to 1.5 the mate, standing on the hatch cover beside the group on the side away from the pier (same clips as the pier's man: ring 1.12 above his
   feet), hooks on ("off" backwards), "steer" backwards as it rises .46; the rope man hauls (0.6 m/s) until the board is .5 m over the rail (about y 1.7); from then the man on the pier draws it across by the hand line (pull, .7 m/s, 3.9 m) while the rope man
   holds, then lowers; "take" when the ring is .6 m from him at 1.58 above the paving, "steer" by its height down to 1.12, "off", "leave"; the empty hook goes back over in 3 s, and he does "step" 1.25 m along so that the next group stands beside the last.
   The load moves in a gentle arc and swings a little (a pendulum about 6 m long: 4.9 s, a few degrees, dying away; none once hands are on it), turns a few degrees; worked out from time alone (seeded), so pause and load go on without a jump.
   He pulls because a load cannot be pushed 4 m out by hand; the line runs from his real hands (CrewPlay.hands()) to the ring; the hoist's rope is a straight line from block to ring.
   He stands in the station's frame of hoist.py: his station .56 m behind the load's middle, facing the boat.
3. Landed groups stand on the pier where they came down (row of up to 4, 1.25 m apart), and go when nobody looks (out of the picture) or in the night; for loading they stand there at dawn. Seeded clothes (GozzoNew.clothes), poses.
4. Rules in scripts/hoist.gd (no drawing: lifts(seconds, pieces) -> groups and times; at(t) -> what each man does, where the ring is, what is aboard and ashore) + tests/hoist_test.gd (last lift over before the hour; the pieces add up; rope tight; board
   clear of rail, pier and hatch; nobody within reach of the load while it flies; faster speeds: fewer lifts or none, never quicker); drawing in scripts/hoist_show.gd; numbers in data/hoist.json (about lines); switch "hoist" in data/stone_run.json (on, off "--nohoist",
   button "The leudo's hoist and crews"); crew at rest (berth): sits on the hatch, stands at the rope, on the pier; none by night unless it sails.
   Static vars: names into KEPT in tests/qa/new_game.gd.
5. A bench without the town first (tests/qa/sailing_bench.gd, net_bench.gd, $S/t2/sb.sh are the patterns; change checkout to wt/plants, save folder xdg-plants), then films in the small town (tests/qa/big_boats.gd _harbour(), berth "qa:leudo"), then the late save.
## Left: the player, the rules, the drawing, the crews, all pictures; 1 film of how it is now (nothing moves at a berth today; the load vanishes the moment the boat arrives); CHECKS.md for the routine helper; the README of the crew folder needs a line on hoist.py.
