# Resources, industry and the harbour

A part of `DESIGN.md`, moved here word for word on 3 January 2027 (ARCH2). When a decision here changes, change it here in the same commit. The core and the list of parts: `DESIGN.md`.

## Resources and industry

- **Stone** comes from a quarry. It's needed for the harbour, terraces and stone bases.
  It's easy to move downhill and hard to move uphill. **Quarrying can cut ledges that
  become buildable land.**
- **Timber** is used for boats and buildings. Forests regrow slowly.
- **Industries:**
  - fishing;
  - vineyards on steep, sunny slopes;
  - olives;
  - orchards (lemons, figs).
- **Processing:** wine cellar, olive press, fish salting.
- **Flow:** produce on the hills → process in town → trade at the harbour.

### Harbour
- **Quay** (v1.328, stone and quay run Q1; approved by Adam 22 Dec 2026). A stone quay is drawn along the water, clicking each corner. The player draws the sea edge; the game paves
  the ground between that edge and the nearest lane, piazza, building or rising ground, at most 12 m back. Its deck is flat and stands at the height docks, piers and ramps share, so
  they can start from it. It costs stone and coin by its area; half comes back when it is taken away. Any town may build one. Cliffs, deep water and places with only water behind are
  refused in words. It never covers a house, an approved plot, a ramp or a pier. Rules `godot/scripts/quay.gd`, numbers `godot/data/quay.json`.
  (v1.329) People cross it in any direction, like a piazza, and it joins the lanes, piazzas, piers and ramps it touches, with steps where heights differ. A lane within 7 m gets a short
  stone way. Bollards and heaps of gear stand on it and are walked round.
  (v1.330) Boats tie up at its sea edge by the harbour master's rules: gozzi nose in, tartane and leudi alongside, each only where it floats. A quay counts as a town's harbour when it has
  no dock or pier, and a dockhouse may stand against it, out over the water, as against a pier.
  (v1.357) Each stretch of the edge is drawn straight or curved, by two buttons or the key V. A curve runs smoothly through the clicks; a bend of 60°
  or more stays a corner. What lies between the edge and the land is filled with stone and paved. Boats, piers, ramps, dockhouses,
  foam and price follow the drawn line. Gozzi lie square to it everywhere; a big boat needs a stretch that is nearly straight.
  (v1.379, Adam 24 Dec 2026: "loosen restrictions around where a quay can be drawn") The edge may stand up to 16 m out from the land, in water up to 8 m deep, and on ground up to 1.65 m
  over the sea. A click further up or further out counts as the nearest place that will do. Where the edge stands on dry land it gets a low wall and no boats tie up there.
  (KA4, 26 Dec 2026) Small scraps of ground left between a quay and the street, piazza, stairs or house beside it are paved with it, also at quays that already stand, at no cost. A bank and
  any open piece of ground of more than about 16 m² stay as they are (`quay.json` gaps). The steps and ramps
  that stand on the quay keep their place and way when that happens.
- **Breakwater** (v1.363 to v1.365): its rocks close all the way round the outer end. The land end comes down in a slope (0.13 to 0.185, so that a cart can take it) to the lane, the ground or
  the quay it starts from; people, mules and carts can go along it. Where no slope fits it may still be built, and the game says that nobody can go out on it.
- **Harbour works take long** (HARB1, Adam, 30 Dec 2026: "I want it to take a long time to build the harbour and breakwall etc"). Masons lay a fixed length a sunrise: a pier 16.8 m, a quay 10 m, a
  breakwall 6.25 m, so a short pier takes 1 sunrise, a quay of 40 m 4 and a breakwall of 100 m 16. A breakwall takes three times the stone it took (6 for every 2.4 m). They work by daylight, stone by stone
  from the land end; without stone they wait. Each work has its own masons (there is no such trade yet: MASON1). A finished stretch of a breakwall or a quay calms the water at once; boats tie up at a quay
  or pier, and people walk on it, when it is finished. A **roped yard** of pegs and rope ("temporary placed building which is just roped pegs") appears by itself on open ground beside the work: carriers and carts
  bring the stone and wood there, a boat that lands some within 90 m puts it straight in, the masons fetch from it, and it goes when the work is done. The boat ramp and the dock stay as quick as before,
  or a new town could not be reached. Numbers `godot/data/harbour_site.json` (masons, yard), order of the stones `quay_build.json` (a, wall), rules `harbour_site.gd`, `works_yard.gd`, `wall_laying.gd`.
- **Boats keep out of each other's way** (v1.362): each keeps 4 m or more to the right of its course, and leaves a little later or is home a little sooner if that keeps it clear of another.
  What they catch and carry does not change. The water where the trading ship lies is always left free. Numbers `godot/data/sea_traffic.json`.
- **The gozzo is rowed by a man with a child in the stern** (v1.368, approved by Adam 24 Dec 2026). Each boat has its own hours and is home at the very second its fish lands. Whoever is at sea
  is not ashore as well. It is the standard for all boats: hull, wood and paint must bear looking at close up.
- **The tartana and the leudo (T1, 25 Dec 2026; hulls, paint and deck gear approved by Adam from their pictures: keep them).** Built like the gozzo, real planks and worn paint. Tartana: blue with
  pale trim, one tan lateen sail, a jib on a bowsprit, nets and poles on deck. Leudo: pale with green trim, red inside, a mast that leans forward, one pale sail, a bare deck that shows only the
  goods really aboard. At a berth the yard is down and the sail rolled on it; hauled out, a boat leans with the beach on rollers and props. Numbers and colours: `data/big_boats.json`.
- **They sail (T2, 25 Dec 2026).** One wind for the whole game (`data/wind.json`), blowing the way the big waves run; everything that is to move in the wind asks `scripts/wind.gd`. Tied up = sail rolled up and nobody
  aboard, always. Under way the sail lies on the side away from the wind, the boat leans a few degrees, one man steers and one works the rope; a turn through the wind lets the sail hang slack and fill on the other side; a short wake
  of foam follows. Drawing only: courses, hours, loads and prices never ask the sail.
- **Slow until the sail is up (SAIL1, 31 Dec 2026).** Adam: "ships are slow until sail unfurled". Pushed off or under oars a boat makes about a quarter of its speed; as the sail opens it gathers way; before its harbour the sail
  comes in and it creeps to its place. Every kind with a sail, the sailing gozzo (whose sail now goes up and down too) and the trading ship as well. A trip takes as long as before, so the boat is a little faster under sail; on a very
  short way it creeps less slowly. Numbers: `godot/data/sea_speeds.json` "sail"; rules: `scripts/sail_pace.gd`.
- **Where lanes, piazzas, quays and steps meet** (KA3, 27 Dec 2026, being built). One record (`scripts/meets.gd`) knows every such place, so both sides see the same opening. A lane comes level by itself to a piazza, quay or
  lane it joins, up to 0.6 m; more than that is one flight of steps before the edge. A lane whose side only brushes past a piazza keeps its own height. **A house keeps the floor it was given when its plot was approved**, whatever the
  lane before it does later. Where two of them meet at one height nothing stands between them, no stones, no wall, and narrow slivers are paved over; a few fingers of difference is a flat slope. At a drop
  there is one wall, and it ends in a block at each corner of an opening. Down to a quay there is one flight of steps in one place, whatever touches the quay there (along a long edge another one after 12 m); a ramp the player made stays.
- **Earth beside steps and lanes** (KA3, 27 Dec 2026, Adam's photo: "make dirt softer and slightly more natural"). Where the hill stands over the edge of steps or of a lane, it is not drawn over the paving any more: it is
- **The seam between two floors** (KA3, 27 Dec 2026). Where a piazza is open to a lane or a quay at its own height, its slabs run out among the other's cobbles over 1.25 m, ever fewer, so that no line shows where one floor ends (`meets.json`, `seam_wide`, `seam_from`).
- **The road tool catches on edges** (KA3, `scripts/road_tool.gd`). A road that is drawn towards a piazza or a quay ends at its edge: anywhere up to 2.5 m before it, or inside it. The preview lies as the road will lie, with the opening, the two corner blocks and the steps, and says "Joins the quay, level." or "Joins the quay, 4 steps down." No road goes across a quay or through the sea.
- **Yard walls stop at paving; narrow gaps by the sea are paved too** (Adam, 27 Dec 2026, N8 and N29). A house's back yard wall ends where a piazza, a quay or a lane begins. A gap beside a quay that is narrower than 1.2 m is paved even when its end is open to the sea; a wall closes that end.
  cut away there and a small bank of its own earth, 0.65 to 1.7 m wide, runs from the ends of the steps up to it, with gravel in the seam, a few loose stones and dry tufts. The ends of the steps are a little uneven. Narrower or none
  where a house, yard, wall or paving is near. It never lies on a tread, nothing grows on it, and a terrace wall cannot be built on it. Looks only (`scripts/steps_bank.gd`, `data/steps_bank.json`).
- **Bare ground between houses is filled by the player** (N14, N15, Adam, 28 Dec 2026): a small pocket with pots and a bench, fishing gear or a lemon tree; a larger gap with a cobbled court, a lemon garden or a
  vegetable plot. By the sea the shore is a gap of its own, up to about 1 m from the water and never in it, with seaside fillings only: a net yard, benches, fishing gear (Adam, 30 Dec; before that nothing within 6 m). Only for the looks, except the vegetable plots (next point). What stands round the gap decides what is offered first and which pieces are used. The game makes the level floors, low walls and steps.
- **Vegetable gardens feed people** (VEG1, 30 Dec 2026): every vegetable plot in a gap and the garden of the cottage with its cistern. The cottage's family tends its own; a plot in a gap is tended by the nearest home,
  beside its own trade, one garden to a home; with nobody near there is no harvest. A crate a sunrise for every 60 m², two at most, half in winter. The family eats first, the rest is sold at the lemon stall.
  Fish stays the backbone: with every gap filled vegetables were 4 to 7% of the food eaten (measured in two large towns); they should never be more than about a third. Numbers: `gardens.json`.
- **A vegetable plot helps the houses nearest to it** (DEMO-VEG, 3 Jan 2027, Adam: "Veg plots remove the need for 1 food from nearby houses (limited by plot size)", "not too generous just a little boost like manor lords chicken coops"): a tended plot counts as one kind of food (vegetables) for the families of the nearest houses within about 25 m, one house for every 40 m² of plot, one to three, one plot to a house. It helps the needs two and three kinds of food only: every family still has to eat, and to find its other kinds at the stalls. Numbers: `gardens.json` help.
- **A placed building stands halfway up its slope** (N26, Adam, 27 Dec 2026: "Yes, add it"): its floor is halfway between the lowest and the highest ground under it, the hill behind is cut away and held by a low
  stone wall, and in front it stands on a walled stone terrace with steps or a level way in. Churches, the kiln, trade post and outpost keep their own ways. Ground he has planted is never paved over.
- **A boat ramp stands out over the water** (KA5, Adam, 26 Dec 2026: it had "gone too far over road and into ground area"). Its flat part, with the winch, ends about at the water's edge and its slope begins 2.5 to 5 m
  further out; a road behind it is met, never covered. On a quay it starts at the quay's edge. Older ramps move out once when a town is loaded, their boat with them (`harbour.json` slipway.out).
- **Ramps are washed by the sea** (v1.331): each wave runs up a boat ramp and drains back on the sea's own clock, leaving wet stone that dries. Looks only.
- **Farm terraces are pale dry-stone walls holding level soil** (v1.333; bolder since v1.367, chunk D2). Adam, 26 Dec: he likes the new walls but wants them a little weaker and blended into the landscape a little more. So: single stones in level rows,
  half as light again as the soil and leaning to its colour, a heavy top row only a little paler than the face, big stones along the foot, soft shade on the ground beside them, earth and grass creeping over top and foot in
  places, less contrast from afar, and a boulder or two where a wall ends. Single vines on stakes in broken rows.
  Looks only; which ground is terraced has not changed.
- **Bare rock is cracked grey stone with ledges** (v1.334): a drawn skin over the steep ground, made beforehand. The height map and all rules read the same land as before, and the rock sinks away where people build or tread.
  (v1.366, approved by Adam on 24 Dec 2026) **The cliffs are one solid mass, not a heap of boulders**: big slabs that lean, parted by long slanted cracks that run side by side over a whole cliff; broad smooth
  faces beside rougher ones; warm grey with streaks that run down it; bushes in the cracks and over the top edge; broken rock only at the foot. Where rock ends it goes over into grass, soil and stones.
  Looks only, on all four islands; `tools/cliffs/` makes them.
- **The poorest houses on Capraia are bare honey stone** (v1.322 to v1.324): close-laid stones with filled joints, big corner stones, and a foot, chimney and roof edge that get better
  with wealth. Other islands keep their own stone colour. Looks only.
  (v1.378) The same honey stone stands under houses of every level and makes their outside stairs, on every island.
- **Outside stairs in a mix** (X1, v1.396, the look Adam picked): about half of a town's outside stairs are worn slabs on a solid stone side with an aged iron rail, the rest plain. A door more than 1.7 m up always has a rail, one under 80 cm never.
  They keep clear of the lane's middle, other doors and windows; an upper door is made only where its stairs have room. **A low step** (X2, v1.397) is one to three rows of worn honey stone that face the lane and go round both ends. `data/door_steps.json`.
- **Painted houses sit in the ground** (V10, v1.417): a low uneven stain of damp on the wall, brown soil and a little grass along the seam, earth and gravel in the yards; nothing on a quay. `data/soft_foot.json`.
- **The houses' foot, second part (Y3, 26 Dec 2026; Adam agreed with the direction, his look at v1.433 in the game is still to come).** Adam, with a target picture: no drawn line where wall and ground meet; an uneven stain of damp, small weeds, sand between the outer stones. The damp is a hand high at most places and
  knee-high at some. Where paving ends at open ground, the trodden ground itself lies in the joints, then over the low stones. Lanes with edging stones keep them; piazzas, quays and steps stay clean. `scripts/sand_edge.gd`, `data/soft_foot.json`.
- **The hill is dry grass, spiky shrubs and half-buried stones** (v1.325), thick near the camera and painted further off. **Plaster is weathered** (v1.326), most on the poor houses.
- **Painted walls show the brush** (BRUSH1, 30 Dec 2026; a priority of Adam's: he called the trial "absolutely amazingly incredible"). Strokes of a broad lime brush laid criss-cross, and a wall that is not quite even; a little lighter where the lime
  lies thick. Every house has its own hand from its seed: which way, how broad, how deep, how the two ways are shared out; deeper on worn walls, finer on rich ones. On side walls, chimneys, chapel, churches, stable, lighthouses, boatyard and dockhouse
  too; not on stone, brick, frames or corner stones. Colours and the wall's light on the whole stay as they were. One baked picture, looked at twice; gone where a dot of the screen covers 6 cm. `scripts/brush.gd`, `data/brush.json`; Test tools "Brush marks".
- **The people are Adam's man and woman** (v1.335): one model each, dyed in six colours of cloth. Children are the same figures, smaller. Beyond 20 m a light copy is drawn.

Built in **stages**, each unlocking bigger boats:
1. beach;
2. slipway;
3. breakwater;
4. quay.

- **The open sea has wind on it (Y5, 26 Dec 2026).** Adam: "it still looks a bit like a soft cloth". Out at sea the wind lies on the water in large patches that drift with it: small sharp waves, white caps in groups, short streaks of sun; calmer, darker water between them. The big waves keep their height and way, so boats ride as before. Numbers `data/water.json` open.
  **The camera never goes under the water:** it stays 1.6 m above the highest crest that can come by.
**The sea at the shore (V14, 26 Dec 2026; Adam approved it the same day):** the swell comes in as single waves, one every 6.8 seconds: a small sea, not surf. They turn to face the beach, break in some stretches and not in
others, run up the sand and draw back. Coves, the lee of a headland and the water behind a breakwall or quay you build are calmer (how calm is also the rule for unloading: "Calm water" below). When a wave comes is looks only: berths, depths and where you can build do not read it.
**The foam (N2, 28 Dec 2026, after Adam's twelve stills in `docs/reference/beach-foam-2026-12-27/`):** on open beaches a wave turns white first beside the rocks, then along its whole length: one thick, lumpy front that slows down near
the beach, tears into long holes behind it and leaves a thin line on the sand; each rock in its way gets a collar of foam, and a web of threads that stays on the water. Coves and harbours keep the calm above. Numbers: `godot/data/water.json` fronts.
Every boat that moves leaves the same kind of wake, a small one behind the small boats.

**Where boats lie (v1.327):** one harbour master gives every boat of a town its place, and both the rules and the drawing ask it.
Gozzi go bow in, side by side; tartane and leudi alongside in deeper water. When a pier is full: another dock, pier or quay in reach,
then an empty beach, then neat rows of buoys in calm water. Cargo boats are never drawn up on a beach. Boats keep their place until
something is built or removed. Numbers: `godot/data/mooring.json`.

### Out of scope

- Erosion and landslide mechanics.
