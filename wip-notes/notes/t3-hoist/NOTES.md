# ROUTINE HELPER 3 (26 Dec, after try 3, 52b5aff6): running farfull (t3.out), timing out/r_tim5.log, old scripted game out/fresh_old3.log, films films3.sh -> out/n_* (out/films3.out). Then sheet+clip (mk2.py, clip2.py), readme.md, commit.

# T3-hoist, TRY 3 (sixth helper, 26 Dec, after the judge's round 2): READ THIS FIRST
Mended: everything of the hoist is drawn AFTER the sea has lifted and tipped the boats. field_harbour._berthed only notes what is asked; HoistShow.Late (a node, process_priority 2) does it; MoversView has priority 3 (it draws the walkers).
- The hook hangs plumb under the block; the load leans with the deck while it stands there or the mate has hold of it, then hangs level (_lift: lean); the mate's hands follow it on the leaning deck.
- The plank slides out along the line on which it lies in the end (_lay_plank), so no jump on a tipped boat.
- No room for the plank: first fewer loads, then no hoist there (_look_round, _plank_fits). The helm man is made where he is needed (_helm). Bench: --short=-0.9.
- What was put down on a pier stays while one looks (hoist.json "left" is now metres outside the picture); a new load on the same spot takes its place.
- Numbers out of the code: hoist.json walk.before, walk.fore, plank.aft, up.stand, mouth.seen, slack, ring_seen, left.
- tests/qa/hoist.gd --count: the eye stays beside --near=route:1 and Probe (process_priority 60) looks at every place on the leaning boat in every frame; bench: --tip=9.
Counted (late save, a day and the next morning): out/e1.log (10 fps), e2.log (30 fps), e3.log (eye at ship:1), e4.log (5x): block, walkers, plank 0.00 m from their places while the boat leans up to 12.7 degrees at the berth and 17 at sea; a load never under the hatch; 0 kinds of fault.
Seen and good: out/s_p1.jpg, out/s_p2.jpg (whole game), out/s_j1.jpg, s_j2.jpg (bench, 9 degrees). Left: the routine in CHECKS.md (scripted game, timing in turns, sheet and clip anew).

# JUDGE, round 2 (25 Dec 23:55 UTC): NOT PASSED. Read first
Morning is mended (seen in the late save, the game's own boat). One big fault: everything of the hoist that is placed in the world (block, hook, ropes, hanging load, plank's inner end, walkers on deck) is worked out
from the boat LYING FLAT: move_boat() sets it flat, _berthed() reads boat.global_transform, and only then the sea (process_priority 1) lifts and tips it. Block 0.9 m from its place in the middle, 2.3 m at worst; a load sinks
through the closed hatch; men walk up to 1.2 m over the deck. Proof: judge2/proof.jpg; count: judge2/off.sh (off.gd, log off.log). It needs the camera near the boat: out of the picture the sea does not tip it, so tests/qa/hoist.gd --count cannot see it.
Small: a pier place without room for the plank gives a script error every frame in the morning (judge2/bench_short.gd, short.log).

# ROUTINE HELPER 2 DONE (25 Dec 23:30 UTC): timing out/r_tim4.log (old men 0, new men 6; all differences under 3%). Handed in.
# T3-hoist, ROUTINE HELPER 2 (25 Dec 22:30 UTC): READ FIRST
Done on 2759461e: farfull all pass (out/t2.out), scripted game old = new (out/fresh_old2.log c7ca3a93, houses 74c248fb), sheet and clip anew (mk2.py, clip2.py) committed 9bdbc5a2, readme.md.
Running: timing tim2.sh on GitHub (out/r_tim3.log when back, ~40 min from 22:22). r_tim2 was cancelled (tim2.gd was not sent).
Seen: in m1 frames 015-019 the red-capped man looks to walk in the air above the far rail.
# T3-hoist, TRY 2 (fifth helper, 25 Dec, 22:00 UTC): READ THIS PART FIRST
The judge's faults of try 1 are mended. What is new:
- **Up from below deck, and down again.** At 6:00 the men come up one after another: on the leudo out of the little cabin before the tiller (slide pushed forward, two doors open), on the tartana out of the after part of the hatch; each walks to his post
  (the third over the deck and the plank to the pier; the man at the tiller sits down). At 18:24, or 2.5 s after tying up in the dark, the same backwards. Rules: Hoist.up_way, numbers hoist.json "up", "mouth"; drawing HoistShow._who_goes, _up_and_down, _open, _mouth.
- **The work begins at 6:12:36** (day[0] = 6.21), 9.45 s into the berth: Hoist.plan(stay, off, on, opens). 4 lifts still fit into the 72 s of the first boat. So every load hangs on the hoist before it is aboard.
- _berthed (field_harbour.gd) gives "opens", "up", "down" in seconds of the game's day; came = also true for the evening berths. "tied_since": a boat that was seen coming in keeps its own beginning when E3 gives its leg another hour in the middle (the man on the plank jumped).
- The hoist stays rigged: block and empty hook hang under the mast's head at sea and at a berth (nearer than 110 m), and are brought over to the side of the next pier in 2.5 s; after the last lift everybody stays where he is, coil too.
  The hand line comes down to the man and goes up again when he lets it go. The plank is pushed out and drawn in (0.9 s).
- Who sits and who stands is settled only while nobody looks (_settle).
- tests/qa/hoist.gd --count reports every man who comes or goes out of nothing (within 1.45 m of nobody, and not at the way below deck) and every load that changes side without having hung. --turned: route 1 the other way round, so that it is loaded at a pier in the morning.
  Films: --when=morning, --when=evening, view "up". Bench: the same words, --boat=tartana, views "up", "mouth", "walk" (white capsules stand for the town's walkers there).
- Colours, seat and coil are in hoist.json. The two qa scripts have their .uid.
Seen: out/s_m1.jpg (morning by day), s_m2.jpg (the same at 6:06), s_m3.jpg (home at night), s_m4.jpg (the end, he goes aboard, plank in), s_u1.jpg, s_u2.jpg, s_u3.jpg (bench).
Left as they are, to be said to Adam: the hatch does not open (a pick); no hoist for the trading ship where a dockhouse stands (there is no deck in front of it); at 10x the men still come and go in one frame; tomorrow's loads stand on the pier from one frame to the next at 3:51, in the dark.

--------------------------------------------------------------------------------
# T3-hoist, ROUTINE HELPER (25 Dec 20:10 UTC): READ THIS FIRST
Done: farfull (t1.out, all passed), day in numbers and save mid-lift (out/r_nums.log), scripted game old = new (out/fresh_old.log), films (out/v_*), sheet+clip committed c5c1d6e3, readme.md.
Timing done (out/r_tim.log): within noise. Handed in.

# T3-hoist, NOTES OF THE FOURTH HELPER (25 Dec, 19:35 UTC): READ THIS PART FIRST; the older parts are for looking things up
**Building is done; what is left is the routine of CHECKS.md, and Adam's first look.** Old way: --nohoist.
## New
- Tiles and pots: data/cargo.json names no variant for them, so ONE pot and ONE tile were drawn (the old way and the tartana still do that: a stray fault, tell the lead; one word "variant": "Fill2" there would mend it, look at the sizes).
  hoist.json goods have a "variant" of their own now, and "over" for lemons, linen, pots, tiles. Every load on one picture: hb.sh NAME side 1 0 0 --loads (out/l1.jpg): the ropes lie on all of them.
- The man at the tiller turns round and sits down, or gets up (HoistShow._at_tiller; hoist.json walk.sits 2.2 s, turns): the tartana man's own sit_down movement, brought to this seat, and blended into the steering pose.
- Films (tests/qa/hoist.gd): --way=on (loading in the morning), --place=dock|quay, view helm (rides with the boat), --cost (what one boat costs). SEEN and good: loading at the pier (out/n2.jpg), the trading ship's place at the dock's end, a quay (out/n3.jpg), getting up (out/n1.jpg).
- Men and lifts from 6.3 to 18.4 h (it was 5.9 to 19.8): at 18.9 it is black night, so nobody should be at work.
- A pier may be 5.5 m from the boat's middle line (was 5.2: the small town's pier is 5.1).
- tests/qa/new_game.gd: "0 left over: PASS". tests/hoist_test.gd: 7393 checks, 0 failed.
- A whole day at normal speed counted again after all this (out/c7.log): 0 kinds of fault. A fault mended: taking a boat away while its plank lay out gave a script error (_hook_in).
- One leudo in the picture (software renderer, against NO load and NO men at all, so old against new is less): close +15%, 40 m +7%, 150 m nothing; processor 0.15 ms during the lifts, 0.015 at rest, 0.004 out of the picture (out/cost.log).
## Left
See CHECKS.md. Things to know: the pier's rail rope is not unhooked for the hand line (it passes over it); a route's evening arrival after dark: they go below after 6 s.

--------------------------------------------------------------------------------
# T3-hoist, NOTES OF THE THIRD HELPER (25 Dec, 19:20 UTC): READ THIS PART FIRST; the rest is for looking things up
**It runs in the whole game** (small town films out/g1.jpg, out/g2.jpg; late save counted for a day at 1x and 5x: always 3 men on a leudo and the trading ship, 2 on a tartana, nobody at a berth by night, nobody appears out of nothing).
## New since the part below
- The man from the tiller WALKS: over the deck, over a plank (gangway, drawn by HoistShow._plank) to his place on the pier, and back before the boat goes. Rules Hoist.wanted / walks / deck_way / along; numbers hoist.json "walk";
  drawn by the town's own walkers (HoistShow.crews, read and emptied by movers_view.gd each frame). In the first and last seconds of a leg he is on deck (HoistShow._over_deck; field_harbour.gd _sea_leg gives the seconds).
- The rope of the pier's rail is unhooked where the plank crosses it (HoistShow._open_rope; group "dock_rail").
- THE REAL DAY IS 720 s, NOT 210 (real_carry.gd sets it): morning 72 s = 4 lifts on, far berth 216 s = 4 off and then rest, trading ship 144 s. "day" in hoist.json is now in HOURS (5.9 to 19.8).
- 5x game: a berth's show runs on the game's seconds divided by the speed (_pace), so lifts are as slow as in life, only fewer (2 at the far pier). 10x: none, a load is simply over. A change of speed in the middle: no more lifts at that berth, loads go over when they would.
- Boards there was no time for (5x) stay aboard until nobody looks (stays, _all_right()): WRITTEN LAST, parse check only plus one headless day.
- Trading ship: with the hoist it lies at the end of the dock (3.95 m, plot_field.gd trade_ship_way) if there is no dockhouse there and the water is 1.9 m deep; else 9 m off as before, no hoist. Not seen in a picture yet.
- Save in the middle of a lift and load: the same lift, the same loads, the same places (--saveat, --at).
- tests/hoist_test.gd: 7393 checks, 0 failed. tests/qa/hoist.gd: --count, --saveat/--at, films (see its first lines). hoist_bench.gd still works for close looks at one leudo.
- Leudi only tie up at piers in 3.5 m of water: the late save has none, so --count --more lengthens the piers (--joints=14); without --nodockhouse the trading ship stays 9 m off.
## Left, in this order
1. Slings that stand up like a square frame round goods narrower than their "box" (tiles, pots: out/g2.jpg walk-002; perhaps lemons, linen): give them "over" in hoist.json as the sacks have (shoulder height, half width, half depth at the top). Sacks: mended, look once (hb.sh ... --goods=salt:40).
2. Pictures never taken: loading at the home pier in the whole game (stow "on"; films only do "off"; bench is good, out/b2.jpg), trading ship at the dock's end, a quay, dusk/dawn (loads on the pier in the dark), his standing up from the tiller (sits -> stands in one frame), the third man sitting at sea.
3. tests/qa/new_game.gd: names added to KEPT, run not finished (it needs more than 4 minutes: L=900, in the background).
4. A route's evening arrival is after dark (22:20): they go below after 6 s.
5. The scripted game (must give the same words), tests at once, timing old/new, CHECKS.md's list, README of tools/kit/props/big_boats/crew (a line on hoist.py), README text for the version, film T3-leudo-hoist.mp4 and t3-leudo-hoist.jpg.
6. The pier man's hand line crosses the rail's rope while he pulls; loads clear the rail's posts (about 1 m high) narrowly: look close once.

--------------------------------------------------------------------------------
# T3-hoist, NOTES OF THE SECOND HELPER (25 Dec evening): READ THIS PART ONLY; the older part below is for looking things up
**The hoist works on a bench** (one leudo, a pier, no town): out/a_sheet.jpg = one lift from two sides. It is wired into the game too, but NEVER YET RUN there. The new files are short: read them, not the big ones.
## What there is (branch wt-plants)
- godot/data/hoist.json: every number, with about lines. godot/scripts/hoist.gd = rules of the show (class Hoist; all from the time alone): groups(cargo) (a load = up to 4 boards on the hatch, one kind each, each = one lift),
  fits(stay), plan(stay, off, on), at(plan, t) (which lift, how far; loading = unloading backwards), ring(u, ...) (rope from block to ring always straight; its length = the rope man's hauling, the way across = the pier man's line),
  marks, swing, tracks mate/guide/hand, mate_place/mate_walks, row/fit (where the row of loads fits on the pier). godot/tests/hoist_test.gd: 4741 checks, 0 failed (add -- --say for clearances).
- godot/scripts/hoist_man.gd (plays the men by the show's clock), godot/scripts/hoist_show.gd (class HoistShow, one per boat, meta "hoist": stow(which, cargo), berth(...) tied up, sea(...) under way with the leudo's third man,
  tidy() = what was left on piers goes when nobody looks), godot/shaders/hoist_rope.gdshader (ropes, slings; ring rises by instance uniform).
- Glue in scripts/field/field_harbour.gd (search T3-hoist): _show_cargo (a leudo's load goes to HoistShow.stow), _berthed(node, key, t, since, stay, pier) called for voyages, routes, trading ship, outposts, the founding boat while it is
  loaded (_draw_moored); tidy in _show_catch. Switch "hoist" in data/stone_run.json (button "Leudo's hoist, crews", old way --nohoist); main.gd _stone_switched redraws the boats.
- Bench: godot/tests/qa/hoist_bench.gd; $S/t3-hoist/hb.sh NAME views fps from to [--goods=wine:20,salt:20 --way=off|on --side=port|starboard --stay=63 --key=x], views side,close,deck,pier,low,40m,150m; 11 pictures of 2 views took under a minute here (HERE=1).
## One lift (14.2 s; 4 lifts + 2.6 + 2.4 s = 61.8 of the 63 s at the far berth; 21 s in the morning = 1 lift, the other boards already stand aboard)
mate hooks on 0 to 2; rope man hauls 2 to 4 (1.72 m); pier man draws it across 3.2 to 8.9 while it is lowered 4.7 to 10.6; he takes it (last 1.0 m), steers it down, unhooks, steps back, one step to his left; empty hook home 11.6 to 14.
Mate goes round to the after boards after lift 2. Fast game (over 1.5x), beyond 300 m or by night: no lift is shown, a board simply changes place when its lift would end; a lift is only taken up at the beginning of a movement.
## What I saw on the sheet: good and natural already; sacks and barrels read well, sling and rope right, nobody hit. NOT looked at yet, or doubtful:
1. Close pictures of: hands on ring/rope, sling ropes over the load (corners through barrels?), hand line and its coil (thin; is it seen?), block and strop beside the rolled sail (does the fall go through the yard when the load is aboard?), the mate's
   half circle, loading (--way=on), starboard, all goods (stone, wood, tiles, pottery, clothing, fish, lemons, coin; scales in data), mate standing among 4 boards at sea, the sitting third man against the after boards.
2. **People who pop:** when the boat ties up the helmsman vanishes from the tiller and the man on the pier appears in the same moment (10 m off); the block and rope appear at once when the show begins; the same at leaving. Ideas: let him walk (P1's crew
   stepping out, scripts/foot_ways.gd step_out + the town's walkers), or change over only when out of the picture and otherwise after the sail is down.
   While SailingBoat.rule.aboard is still true at a berth (sail coming down) both sets of men could be drawn for a moment: check in _berthed (perhaps start `since` after it).
3. In the game: (a) does it run at all: small town first (tests/qa/big_boats.gd _harbour() has a berth "qa:leudo"), then the late save by --qasave=late; does that save have leudo routes and a trade post? else set one up in the qa script; (b) the pier's rope rails: does the board clear
   them (it is 0.75 m and more over the deck until it is 0.66 m in)?; (c) quays: FootWays._on_deck knows them, but on a quay with a slope or another height place.y is fixed at 1.2 (harbour.json); (d) walkers on a 2.4 m pier pass right by; (e) trading ship: its
   distance from the dock's end is trade_post.json ship.sail.lie_off: if the edge is not 2.9 to 5.2 m from its middle line there is no hoist (HoistShow._look_round) and both loads would... check _stand: import boards then stay aboard and export boards stay hidden.
   (f) the loads that wait at dawn use tomorrow's r.waiting, which may change at 7:00; (g) unloading at a buoy or beach: old way, empty at once.
4. Founding boat: crew only; its load appears as the player clicks it (no hoist). Outposts: crew only (they load in the dark).
5. tests/qa/new_game.gd KEPT list: add "hoist cfg", "HoistMan: data", "HoistMan: stuff", "HoistShow: _files", "_held", "_parts" in the way its neighbours are named (run it and copy the names it prints).
6. A rule test/QA count over a whole day of the late save: tartana 2, leudo 3, ship 3 under sail and by day at a berth, 0 by night at a berth (HoistShow.men() + SailingBoat.men()); check that sea() + SailingBoat give exactly 3, berth() exactly 3 / 2.
7. The scripted game must give the same words as before (tools/run/fresh_start.sh), saving mid-lift and loading must show the same picture, pause must stand still.
8. Timing old/new in turns; CHECKS.md for the routine helper; line on hoist.py in tools/kit/props/big_boats/crew/README.md; films T3-leudo-hoist.mp4, t3-leudo-hoist.jpg; README text.
## Order I would go: hb.sh close looks and mend (one round), then the small town with a film, then the pops (2), then counts, then CHECKS.md.
## Size: read this part, hoist.json, hoist_show.gd from "tied up" on; that is enough (I came to 270,000 tokens because reading the old code took 130,000).

--------------------------------------------------------------------------------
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
