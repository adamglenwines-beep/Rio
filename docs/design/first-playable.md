# How the town works and the rules added since: the first playable

A part of `DESIGN.md`, moved here word for word on 3 January 2027 (ARCH2). When a decision here changes, change it here in the same commit. The core and the list of parts: `DESIGN.md`.

## The first playable (built 10 Dec 2026, Godot v1.56 to v1.60)
The rules the game is played by today. Every number is a first guess, kept in `godot/data/`
(`play.json`, `trades.json`, `coin.json`, `households.json`) for Adam to tune.
- **You start with an empty valley by the sea and 100 coin.**
- **Lanes are drawn by hand** and are free. Plots appear beside them as outlines.
- **You approve plots with a brush.** Families build only on approved plots.
- **An approved plot is fixed (v1.173, 14 Dec 2026).** Once approved, a plot is stored with the game: its
  outline, the way it faces, its town and its own id. Lanes added, deleted or moved, a piazza raised or
  enlarged, or a building placed nearby never move, reshape, turn or empty it. Only unapproved plots are
  planned again. Deleting the lane a built house faces leaves the house standing.
- **How a piazza looks (v1.292 to v1.296, piazza look plan).** A levelled piazza's retaining walls, kerb and steps
  are built of separate stones laid in rough rows, each its own size, tilt and colour, a quarter the island's own
  stone. The floor is slabs (or cobbles), every stone a little different from the next, with more earth between the
  stones at town level 1 and clean joints at level 5. The floor is darker and weedy at its edges, worn pale from each
  entrance to the well, and frays into the ground where the piazza lies on a slope unlevelled. All of it is drawing:
  the piazza's rules (outline, height, entrances, reach) do not read any of it. Numbers in `data/piazza_look.json`.
- **What stands on a piazza goes up and down with it (v1.356).** The well, the market stalls and a shrine on it stand on the piazza's level, whatever it is raised or
  lowered to, and stay reachable (`data/levelling.json` `stands_within`).
- **People walk on the steps that are drawn (v1.358).** `PlotField.walk_y` gives the height to stand at for every kind of ground: paving, a piazza's flights, a lane's treads,
  a quay and its steps, a boat ramp. The flights' shape comes from one list (`pad_stairs`) that both the drawing and the walking read.
- **No pot plants on a piazza (v1.355, Adam: clutter).** None on its paving, its steps or round its well. Pots stand at house
  walls, on sills and balconies, and at shop fronts.
- **A piazza is open ground (v1.175).** People and carriers walk straight across it; lanes at its edge, doors
  on its edge and everything standing on it are joined across the paving. It is not a lane: no plots come
  from it. A door or building joins every separate lane within reach, not one point. No lane may be drawn
  across the paving (v1.176); a path may start or end at its edge.
- The ground inside a block of lanes is left as the island's own ground: no paving, no levelling (v1.178).
- **Paving runs from a house's front and sides, never its back (v1.188).** A lane drawn behind a house later does
  not turn its back into a front and paves nothing there; the ground behind a house stays the island's ground.
  Only a plot planned to run through from lane to lane has a front on both.
- **A tool counts only when the player can reach it (v1.192).** Every placeable thing must be named in
  `play.json` `services` to appear in the Build menu. A chunk that adds a player tool is tested by sending
  mouse and key events through the real menu (`--b5test` is the pattern), never only by calling its function.
- **Land routes use roads and carts (v1.196).** A route by land between two towns follows the drawn lanes and
  cart roads; open ground counts as rough going. Where a way with no steps joins the two ends the load goes by
  cart, and it may change carrier at a store house on the way. The sea stays the better choice for anything
  long or over rough ground.
- **The store house is the changeover (v1.195).** Goods may come to a store house by mule or porter and go on
  from it by cart, wherever a way with no steps joins the two. Since O11 each crate really lies there in between.
- **Cart roads (v1.194).** A second road tool draws a cart road: a lane that never gets steps. It may climb
  1 m in 5 m at most and may not sit on a hillside steeper than 0.35; no ledges are cut. The ground is shaded
  green / amber / red while the tool is picked. Numbers in `data/cart_roads.json`; method from
  `tools/island/cart_road_map.py`.
- **What grows on the hills (X3, 25 Dec 2026, Adam's approved mock-up).** Low plants of the Ligurian coast instead of spiky clumps: mastic, myrtle, rock rose, rosemary, spurge, broom, everlasting,
  thyme, straw tufts, now and then an agave. Few and in groups, with bare slope between; never on lanes, houses, plots, cliffs or boulders. They cast shadows and, for now, stand still. Numbers: `data/hill_plants.json`.
- **Showing a good on the map (X4, v1.401).** A trip's line starts where the goods really start (fish: at the boat's landing
  place) and stops at the door of where they go. Trips that share a lane are one line, two directions side by side; the line
  lies on the ground and shows faintly through roofs; a white line goes round a building in use; numbers never cover each
  other. The colour says how hard the carry is: green easy, yellow long, red hard. Drawing only; numbers `data/track.json`.
- **Who carries first (v1.193; live since O11).** When there are too few carriers they take food first, then building
  materials, then everything else; the player cannot change it. A family's own hands and locked mules are outside the order.
- **Mixed loads (O6, Dec 2026).** One trip may serve several places: 4 fish for one stall, 4 lemons for the next, 4 salted
  fish for a third. The place in most need leads; then each stop gets what it lacks, then what still fits. At most 3 stops,
  in the order that makes the round shortest, and a stop joins only if it costs at most a third of a trip of its own (people:
  next to nothing). The other way too: a town's mule empties several makers' doors or boats on its way to a store house.
  A cart shows up to three of its goods lying in it; a mule's packs look alike whatever is in them.
- **Mules: a pool, plus locks (v1.191).** Mules roam to any job by default. The player can lock a mule to one
  building (a store house, a stall, a maker's house), as Manor Lords does with oxen: it then carries only that
  building's goods, in or out, even when idle.
- **A second spring near a town (v1.190).** A town is defined by its water source. A well placed on a spring near
  a town (80 m, same island) is the player's choice each time: a second well for that town, with its own
  piazza and water but no new purse, name or book, or a new town. Its piazza counts in the town's total.
- **Town level counts all the town's piazza space (v1.189).** The piazza area a town level asks for is the total of
  the main piazza and the piazzettas, not the largest one. The "built round" test stays on the main piazza.
- **A piazzetta is a market of its own (v1.187).** Stalls placed on it by hand serve the houses in reach of them,
  and the piazzetta has its own list of how much of each good it may sell in a day, separate from the main
  piazza's. This is how houses far from the main piazza are fed.
- **Piazzettas (v1.186).** A small square drawn by hand as a rectangle anywhere in a town: levelled, walled where
  the ground is cut, paved, paid for in coin and stone by its town, and lined by plots like the main piazza. It
  goes beside houses, never over them: no house is moved, cut or lowered a level by one.
- **Piers are drawn like paths (v1.198).** A pier is drawn in one straight line with two clicks, from the shore or
  from a dock or pier already there (straight on or at a right angle: L and T shapes). Its length snaps to whole
  kit pieces. It costs wood and stone by its length and part comes back when it is taken away. Docks and piers
  joined to each other are one harbour of their town. Boats steer round piers. The old fixed dock stays as a
  quick option and can be extended. Quays are left for a later town level.
- **Berths and water depth (v1.199).** A longer pier holds more boats: a harbour has one berth for each stretch
  of free deck side. A boat with no free berth waits a day and is not lost. Bigger boats need deeper water at
  their berth (gozzo any water, tartana 2 m, leudo 3.5 m), so a harbour in a shallow bay must build its pier
  further out before a big boat can call. While the Pier tool is picked the water is shaded by depth. A pier
  built out from the shore is a town's harbour when it has no fixed dock. Routes from an old save are never
  stopped by depth.
- **The dockhouse stands on a pier (v1.200).** It is placed on a dock or pier, at its end or against a side,
  never on the shore. It is the harbour's fixed point: when a town has one, its boats (routes, founding,
  outpost, the trade ship) come and go from beyond it, and carriers bring their goods to its pier's landing.
  A harbour with no dockhouse uses the far end of its first dock or pier, so a young town is not stuck. A
  dockhouse from an old save stays where it is and counts. Quays are left for a later town level.
- **Changing plots by hand (v1.204).** The planner suggests; the player may change a suggestion before
  approving it. Pick first, then choose: click suggested plots to pick them, drag a corner of a single one,
  merge several neighbours into one, delete (the ground stays bare until plots are asked for there again),
  undo, approve. Only plots with no house and no approval can be picked; approved plots stay fixed for good.
  Hand-made plots keep the planner's own limits (their own numbers in data, so they can be raised later)
  and may not cross a lane, a piazza, a building or another plot. Drawing a plot from nothing, changing an
  approved plot and curved edges are left out on purpose.
- **Drawing keeps to its share of a picture (V3, v1.400).** A change draws again only the island it stands on, and long work goes on over several pictures (`scripts/pace.gd`, `town_marks.gd`;
  `data/play.json` "spread"). Whatever a drawing depends on must be in its key, or it stays old. No rule waits for a drawing. `--wholetown` draws all anew each time, for comparing.
- **Nothing is painted that cannot be seen (V2, 26 Dec 2026).** The soft dark in corners fades out from 150 m and is no longer worked out from about 200 m; the sky's light on the town is made anew once a second while no sky shows. The game tells Godot the edge smoothing it really uses, so drawing programs are ready before they are needed. Numbers in `godot/data/less_painting.json`; `--allpainting` is the old way.
- **The freeze log (v1.216).** A measuring tool, not a rule: the PC build writes a line for every slow frame and one
  a minute to a file in the user folder (Test tools opens it). `data/freeze_log.json`.
- **The osteria house (v1.215).** A house that touches a piazza or piazzetta can be an osteria: it pours
  wine like the osteria building, its own family keeping the inn, with tables, an awning and pot plants
  on the paving in front.
- **The olive press is a house (O2, 28 Dec 2026; Adam: "actually just make it a new house type for now").** No building of its own:
  its button stays among the placed buildings and starts choosing a house (40 coin, half back). One press house serves three grower
  families and its own family works it. A board, a stone mill, a screw press, jars and mats show it from the lane, clear of doors
  and lane. Numbers: `godot/data/press_yard.json`.
- **Roof colour (v1.271).** Clay roofs are a little paler and softer than the first tiled roofs (same hue).
- **Shop fronts (v1.266, plan OS).** Each osteria looks a little different. The game chooses its front from the
  house's wall that faces the paving, the space in front and the house's level, with a little chance: always an
  arched tavern door (with stone steps up if the floor is above the paving) and a sign; then, as they fit, an
  awning, the long signboard, a hanging grape sign, lamps, wooden tables with benches, barrel tables, barrels,
  wine jars and pots. Rough at level 1, smart at level 5. The choice comes from the house's place, so it stays
  the same until the house moves up a level; a town's osterias avoid each other's signs, awning colours and
  main furniture. The rule is general (data/shop_fronts.json), for other shops later.
- **Anchovies and night fishing (v1.214).** Anchovy grounds lie off the coves; an anchovy family on a
  shore plot near one fishes at night from a gozzo with a lampara and brings its catch, a food of its
  own, to the anchovy stall at dawn.
- **A gozzo is rowed (H1, 24 Dec 2026).** A man rows it out and home with a child aboard, in time with the boat's own speed; while it
  fishes he rests on his oars. At its place it lies empty, the oars laid inside. Each house's crew has clothes and a pace of its own.
- **He throws the net (H2, 26 Dec 2026; Adam: "try 5 is a pass").** At the fishing place the man lays in his oars, stands, throws a round net and hauls it in hand over hand; the crate fills with each throw; neighbours never throw together.
  Drawing only, and only at the normal speed (a throw takes about 35 seconds). A boat does not leave with its net in the water. Rules `godot/scripts/net_throw.gd`, numbers `godot/data/net.json`.
- **A better berth saves time (Y2, 26 Dec 2026).** Adam: "that gives incentive to build. Fish doesn't unload until boat berthed". A fishing boat's catch is ashore only when it has berthed: at once at a pier or dock, after 9.5 seconds at a quay, 16 on a boat ramp, 20 on a beach, steep or gentle. It is a rule of the town, at every speed. Measured: an established town gets the same fish all the same; only a small young one feels it. Numbers: `data/berthing.json`.
- **Boats lie quiet at a berth (Y1, 26 Dec 2026; Adam approved it the same day).** Adam: "what jumped out was how much the boat was rocking". A boat that is tied up takes part in three quarters of the water's rise and fall, and leans only a little and slowly; at sea it rides the waves as before. Numbers: `data/water.json` bob.berth.
- **A rope tossed on to a bollard (T5, 26 Dec 2026).** A fishing gozzo with its berth at a quay and a bollard in reach glides in, its man takes the coil from the foredeck, tosses the loop over the stone, pulls in hand over hand and makes fast; that rope is the mooring rope. Home at the same second as before; only at the normal speed.
- **The bigger boats toss their rope too (26 Dec 2026).** When a tartana or a leudo comes alongside a quay with a bollard within reach of her bow, one of her own crew does the same movement from her deck, and that rope stays her bow rope while she lies there. He fades out at his post and in at the bow, and back the same way. No bollard in reach, a pier, a buoy or a fast game: she is tied up as before.
- **From the boat on to the quay (Y8, 26 Dec 2026).** At a quay or pier the crew fades away in the boat and fades in on the stone with the fish in hand, half a second, inside the berthing time. At a beach or a ramp they step out in plain sight. `data/berthing.json` fade.
- **Boat ramps and bollards after Adam's pictures (Y6, 26 Dec 2026; first version).** Single worn stones between rows of big blocks, two timbers, a weedy wet foot, iron rings, a trestle winch; one kind of stone bollard with a waist everywhere. In the island's own warm stone. Looks only. `data/boat_ramp.json`.
- **In a pause the sea stands still (Y7, 26 Dec 2026).** Everything about the water goes by one clock, `Sea.now()`, never by the shader's own time. **The inside of a boat is dry (Y11):** the sea and the foam are told how each hull really lies, on waves, ramp or beach.
- **The tartana works a net from two poles (T3, 26 Dec 2026).** At its fishing place it lies side-on to the wind; two men put a net out between two poles, haul it in, and heave a bag of fish over the rail; the fish run out on the deck and into the crates. Two families are aboard and the same people carry the catch ashore. Drawing and people only: the day's catch, hours and coin are unchanged. It is a thing to come close for: from the usual height only the boat lying still is seen. `scripts/tar_net.gd`, `data/tar_net.json`.
- **The leudo unloads with its own mast (T3, v1.419).** A rope from the leaning mast lifts one board of goods at a time between the closed hatch and the pier; one man hauls, one hooks on, one stands ashore with a line and crosses on a plank. The trading ship does the same at the dock's end. At night nobody is on deck. Looks only: hours, loads and coin are unchanged. `godot/scripts/hoist.gd`, `godot/data/hoist.json`.
- **They pull the gozzo up (P2, v1.420).** A gozzo that lives on a beach runs up bow first; man and child climb out, he pulls at the bow, the child pushes, and it moves only while they heave. On a boat ramp he winds it up with a hand winch, without stopping, in one even pull (Y13, v1.440). In the morning they push it down. `godot/scripts/beach_haul.gd`, `godot/data/beach_haul.json`.
- **The sailing gozzo is the rowing gozzo with a mast (T4, 26 Dec 2026).** One hull for both (`kit/props/gozzo/`); colours by owner and number from the fishing boats' list, the same with the sail up, rolled up and tied up. Measures and look in `godot/data/sail_gozzo.json`.
- **A fishing house's boats are its upgrade (v1.213).** Level 2 needs a free gozzo; levels 3 and 4 need a
  boatyard and a berth deep enough for a tartana (2 m), which the boatyard builds as part of the cost; the old
  gozzo is broken up. A drop turns a tartana back into a gozzo. (Adam, 17 Dec 2026: the fishing house's
  bigger boat is a **tartana**, not a leudo; the leudo stays the big trading boat on routes.)
- **Tartanas and tuna (v1.212; tartana since v1.249).** A fishing house reaches level 4 at most. Its boats follow its families:
  1 gozzo, 2 gozzos, 1 gozzo and 1 tartana, 2 tartanas. A tartana catches 10 fish and 5 tuna; tuna is its own
  food, sold at the fish stall. `fleet` in `data/trades.json`.
- **The tuna run (30 Dec 2026, TUNA1).** In spring weeks 2, 3 and 4 and in the first week of summer a tartana brings 7, 10, 10 and
  7 tuna a day, because off Liguria nearly all tuna come from April to June (a published count at the net of Camogli:
  `docs/research/README.md`, 4). It is a gift, never a loss: in every other week it is 5 as before, and nothing else depends on the
  season because of it. A small tuna stands beside the season in the top bar, and the town's book tells it once a year.
  `fleet.run` in `data/trades.json`, rules in `scripts/tuna_run.gd`.
  First built as 10, 15, 15 and 10: in the scripted game coin then lay about for 36 days (12 allowed), so it was made smaller.
- **Fishing families feed themselves quietly (v1.211).** A gozzo's catch of 5 is what is left over for
  the stall; the family's own meal is caught and eaten besides and is not shown. The chain screen shows,
  for every good, what is left over after the makers' own use (its market box counts them in since NUM1, as the Production list does). `own_quiet` in `data/trades.json`.
- **Cliffs cannot be crossed by land (v1.210).** No lane can be drawn over ground steeper than 1.2 m up
  per metre, no land route or carrier's way crosses it, and a spring with no land way from the founding
  town is founded by boat, like one across the sea. So Gorgona's two plains are two towns that trade by
  boat only. Numbers and words in `data/plots.json` (`lane.cliff`) and `data/haul.json` (`cliff_grade`).
- **Gorgona, the fourth island (ground made in v1.209; in the game since v1.210, at (-40, -560), 561 m
  north-west of Capraia's middle).** From Adam's sketch: mountains
  nobody can cross (since Y10, 26 Dec 2026, half as high as at first: tops up to 46 m, a wall of rock along both plains), a small plain and a big plain with one spring each, joined only by
  sea, level 1 resources only, and room for about two thirds of what Capraia holds. `tools/island/ISLAND4.md`.
- **Cisterns (v1.208).** A cistern is a rainwater tank: it needs no spring, costs coin, stone and lime, and
  feeds the 8 nearest houses (by walking effort, within a well's reach) that no well reaches. Those houses
  have water but stop at level 2: a hill pocket of woodcutters or quarrymen can live on rainwater, but a
  home that is to rise further needs a well. The water line opens round a cistern for as many plots as it
  can still feed. Numbers in `data/cisterns.json` and `data/coin.json`; rules in `scripts/cisterns.gd`.
  Not yet: cisterns running dry, seasons.
- **Country cottages (v1.217).** Adam, 15 Dec: round a cistern stand country cottages, not plots fitted to the lane. They
  are fixed models that come up by themselves as families arrive, up to what the cistern feeds, and stop at level 2,
  also when a well reaches them later (Adam, 30 Dec); new ones come up only where no well reaches. With plots in hand the ground
  no well reaches is grey with lines; with a cistern in hand green = homes can come, yellow = too far from the market. A
  cottage is otherwise a house like any other. Numbers in `data/cottages.json`; rules in `scripts/cottages.gd`.
- **A placed building on a plot of four corners (YARD1, Adam, 30 Dec 2026; three to try).** "Exactly like Manor Lords, with
  size affecting what gets into the plot (no 2nd house though, just decorations)." For the chapel, the store house and a country
  cottage with a cistern of its own there are two ways to build: the building only, as before, or four clicks round a piece of
  ground. The building does and costs the same; the ground round it is levelled in terraces with steps, walled, and furnished: a
  churchyard with cypresses, a working yard, a kitchen garden with basil in the row nearest the house and fruit trees above it.
  A larger plot gets more, and costs a little coin and stone for each square metre. **For looks only:** no second house, no
  goods and no bonus from it. The cottage stands only where no well reaches, and its cistern is for that home alone. Numbers in
  `data/own_plots.json`; rules in `scripts/own_plot.gd`; the tool in `scripts/own_plot_tool.gd`. The other placed buildings
  follow, or not, once Adam has tried these three. (Since DEMO-STORE the store house on a plot is the exception: its yard holds goods.)
- **Stores in four sizes (DEMO-STORE, Adam, 2 Jan 2027).** Small and Medium = a **store yard**: four corners, no building, its
  space from its area (Small up to 25, Medium up to 100). Normal = the store house placed alone, as before. Large = the store house
  on a plot: its building for any good, and its yard adds outside space. Outside, Adam's rule: "it should only hold materials or
  goods that could realistically be stored outside (eg not Cheese or fish, but stone and wood ok)": stone, timber, tiles, clay,
  firewood and pottery. Everything else needs a roof; a yard refuses it, and its card shows a little store house crossed out.
  Numbers in `data/store_house.json` (outside, yard); rules in `scripts/store_rules.gd`. Random sheds and piles in a yard: version 2.
- **Goats and cheese (GOAT1, Adam, 30 Dec 2026: "CHEESE!!!").** The fourth building on four corners is a goat pen, and it has no other form. Its ground is **not**
  levelled: it may lie where the other three find it too steep (about a metre up for a metre along). A dry-stone wall follows the hill, with a gate of slats that opens for whoever goes through; a low shed stands on a small
  level floor with a trough and hay, and there are rocks to climb on. One goat for about every 40 m2, three to twelve: they graze, walk, climb, lie down at noon and spend the
  night in the shed. A house within 70 m can be a **cheesemaker's**: one family to a pen, a crate each sunrise for every four goats, its own meal out of that. **Cheese** is one
  more kind of food, sold at the bread stall; it never spoils, does as the delicacy of level 4, and the trading ship pays 1 coin for it. Numbers in `data/goats.json` and
  `data/own_plots.json` (`goat_pen`); rules in `scripts/goats.gd`, `own_plot.gd` (`_pen`) and `goat_herd.gd`; drawing in `goats_view.gd`.
  The look is Adam's sheet of 31 Dec 2026: four coats mixed in every herd (brown with dark legs and back, grey, cream, brown with white patches), a shed of rough honey stone with a
  slate roof, a trough of one worn stone block, one plain heap of hay, pale round cheeses. Goats leave no bush and no tree in their pen, only short grass. No kids yet. The pen's
  card says how many goats, whose they are and how much cheese.
  A gate needs free ground behind it and never stands on a short jog of the plot's edge ("No room for a gate."); where a pen is cut in two by rock or a bank, the goats keep to the part that leads to the shed.
- **The water line (v1.207).** Houses need water in reach, so the planner suggests plots only where a well
  or second well of the town is within the water need's reach along the lanes. Lanes may run further; they
  get no plots there. Built and approved houses are never removed. The lanes show the line while a road
  is picked, the ground itself while plots are drawn or approved. Cisterns (W2) are how homes come back to the hill.
- **Two mule stables (v1.206).** The big stable (3 mules, 70 coin, wants nearly level ground) and a small one
  for steep ground (1 mule, a third of the price and upkeep, about half the footprint, ground up to 0.70 m up
  per metre). A town's mules are the sum over its stables; each kind's number is data.
- **Calm water: one answer for the boats and for the eye (BW1, 28 Dec 2026; v1.225 looked for open sea in every direction instead).** How much of the swell gets to a spot
  is one number: the waves always come from the same side, coves, headlands and the lee of an island keep some out, and a breakwall across the waves, or a quay's
  face (also the finished stretch of one still being built), keeps nearly all of it out behind it, a little less towards its ends. Below 0.3 the water is calm: no foam, no breaking waves, and boats unload twice as fast; below
  0.6 it is half sheltered, a third faster. A wall along the waves shelters nothing. The water coloured while a wall is drawn, the cards and the sea's picture all use this
  number. `data/calm.json`, `scripts/calm.gd`.
- **The harbour matters (v1.224, with live fish).** A fishing boat parks at anchor (the catch is rowed ashore), on a
  ramp, or at a berth, whichever gets its catch to the drop-off quickest; a dock with a store house beside it is best.
  Trading and outpost boats keep first claim on berths. No boat sails through a dock or pier.
- **Live fish (v1.223, switched off until tested).** Fish is in one place at a time: landed where the boat parks,
  on a load (a person 3, a mule 8, a cart 20), in a store house, on a stall or in a family's larder (one meal). Person 1
  of a fishing house carries the catch to the drop-off; person 2 of every other family walks fish home from the stall.
  Mules and carts wait for full loads. Fish spoils at the end of the day after it is landed. How it joins the daily sum:
  the daily sum still chooses the ways (store, stall, which stalls a store serves) and still feeds the other foods;
  with live fish on, a family has fish only if it ate fish from its larder at the last meal, and the daily sum spends
  no carrying work on fish (the loads do the carrying).
- **Houses are built bigger (v1.222).** An approved upgrade is paid at once, then takes about a game day: scaffolding
  stands round the house, the family lives on at its old level, and the new level and height show when the work ends.
  (From U2 the work waits until its materials have been carried there.)
- **Materials carried (v1.227).** An approved upgrade's goods are set aside and carried to the house in real loads
  (a person 3, a mule 8, a cart 20; stone takes 2 places) by the town's carts, mules and porters; the building time
  starts when everything has come. It can be called off, and everything goes back.
- **Open ground (v1.320).** A piazza is one piece of open ground: people, mules and carts cross it in any direction by the
  shortest clear way round wells, stalls, buildings and houses. They get on and off it where a lane meets it level, or by its
  steps; nobody walks through a wall. Quays and ramp landings will use the same rules. What a trip counts is what is walked.
  Nothing may be built where it would shut in a door, the well, a stall or a lane.
  A lane that runs beside the paving, no more than 1 m higher or lower, always has its own step on to it (v1.336), so
  drawing another lane never makes a walk longer.
- **A breakwall has two faces (v1.319).** Piled boulders on the sea side and round the end, an upright stone wall on the
  harbour side, flat paving on top. The game finds the harbour side itself: the calmer water, or the side of the quay it starts from.
- **Steps into ramps (Logistics, R1).** A click with the tool "Steps into a ramp" makes a public flight of steps a ramp that carts can take, and a second click gives the very
  same steps back; no cost. On a quay it runs straight out where there is room, else it turns along the back wall behind a level landing: 1 in 5, or as long as fits and never steeper
  than 1 in 4, with 1.2 m of paving left beside it, bollards counted as in the way (none is ever moved; gear in the way is laid elsewhere). Where the quay lies askew to the piazza or lane the ramp comes from, its paving is carried on over the wedge of bare ground between them. A stepped lane keeps its line and slope and may become one where it is nowhere steeper than 1 in 4. Where there is no room the game
  says why. When a ramp no longer fits, its steps come back and the game says so. Rule `godot/scripts/ramps.gd`, numbers and words `godot/data/ramps.json`.
  **R2 (26 Dec 2026):** a piazza's flight may also come down on open ground, a slope or a lane: straight on, along the piazza's wall, or at a slant to the lane at its foot. The foot lies on the ground as it slopes. People use
  it at once, carts as soon as a lane or a quay reaches its foot (the game says which). It follows the piazza when that is raised or lowered, and goes with it.
- **A breakwall's land end comes down to the ground** (v1.364) in a slope a cart can take (0.13 to 0.185), to the lane, piazza or quay within 12 m or else to the open ground, so that people, mules and carts can go
  out on it. It may start from a quay. Where no slope fits it may still be built, and the game says that nobody can go out on it. `data/breakwall.json` "land".
- **A quay, pier or breakwall can be begun before all its stone and wood are in** (W1, Adam, 24 Dec 2026: "just like Manor Lords does castles"). Only materials may be short; the coin is paid at once.
  Houses, their upgrades and what the player lets the town keep come first; the rest is carried there by the town's carriers, up to 20 of each material a day for all its sites together, the first begun
  first. It goes up from its land end, inside stakes and a rope; nothing else may be laid over it and boats keep off all of it from the first day. Taking it away gives half of what was laid back, and all of what
  was not laid yet. With enough in store too it takes the masons their time (HARB1, under Harbour). A house whose upgrade could not be paid keeps its stone and wood in the store until it can, unless it lacks lime, tiles or coin as
  well; one the player clicked then moves up by itself. `harbour_site.gd`, `data/harbour_site.json`.
- **Stone breakwalls (v1.221).** The player draws a breakwall in the sea from the shore, corner by corner (until v1.319 a placeholder
  of grey boxes for now). It costs stone by its length. Every boat sails round it; a wall that would shut a harbour in is
  refused. Calm water behind it is to make it worth its stone (W1).
- **Drawing plots by hand (v1.231 to v1.234, plot drawing plan; behind the switch "Draw plots").** As in Manor Lords,
  with as many points as the player likes. The plot tool draws a zone: points snap to lane edges, piazza edges and
  house corners (15 screen points, 1.1 to 3 m), two points on one lane edge follow its curve, X switches snapping off.
  The tick cuts the zone to the free ground for good. The game's own planner then fills it: a zone is a limit the
  planner works inside, so every planner rule holds and a zone along a whole side of a lane gets the houses Suggest
  plots gives there. Planned houses are stored with their zone and never shuffled: pulling a zone's corner only changes
  a house that no longer fits. Hammer = approve (families then build as before), bin = the ground is free again;
  plus, minus and rotate per zone; one house approved or binned on its own fixes the rest of its zone. A zone with no
  road faces one of its own sides; the hammer skips a house no lane or piazza edge reaches (any part of its front within
  2.5 m), so nobody is ever given a house they cannot walk to; when a road comes, a house whose back faces it turns its
  door to it. With the switch on, Suggest plots is hidden and no plots appear by themselves; off, the game is as v1.230.
  Built and approved houses stay either way; zones not yet approved are dropped when it is switched off.
  **One plot, one house (PLOT1, Adam, 31 Dec 2026):** the Plots tool has a second way beside this one: "ability to draw single plot. This would calculate the house that would fit the area as player
  draws or resizes". Four clicks; from the second corner on the house that will be built stands there and follows the pointer, also when a corner of the plot is pulled later. Red with a few words when none
  fits. What is shown and what is built come from the same search. A house is at most 9.6 m wide and 12 m deep; the rest of a larger plot stays free ground. R and T turn it to another front.
  Rules `single_plot.gd`, tool `single_plot_tool.gd`, numbers `data/single_plot.json`.
  **Since the review of 23 Dec 2026 (v1.340 to v1.348):** Undo never takes a home with a family in it; it takes back the rest and says so. A point catches a lane from
  2.5 m at any zoom, and a shape where no house fits stays until the player bins it (both: Claude's picks, Adam has not answered). What is half drawn (a lane, a plot, a
  quay, a breakwall) goes away when another tool is picked.
- **One walking map (v1.353).** Everything that asks how people walk uses the same remembered map, made in one place from all the facts (lanes, piazzas and their levels, buildings,
  quays, boat ramps), with one list of what makes it out of date. A new kind of thing that people can or cannot walk over adds itself there.
- **On foot from the boat (P1).** Piers and docks are part of the walking map: along the planks, over branches and bends, round a dockhouse, and from the foot over the beach to the nearest
  lane, piazza or quay. A crew steps out beside its own boat and gets back in there: on the deck, the quay, the ramp or the beach it lies at; from a buoy it comes ashore on the
  beach near it. Nobody goes through water deeper than 0.4 m, over a deck's side or through a dockhouse, on any trip: they go round. The way that takes a wet one's place goes
  through no house or building, and gives a cart no way it had not before. From a building that stands in the water they wade only to the dry spot beside it. Where there is no dry way at all
  the trip goes on as it was, and is written down. Breakwalls and boatyards never hold a boat. Rules `godot/scripts/foot_ways.gd`, numbers `godot/data/foot_ways.json`.
- **New game clears by one list (v1.342).** `new_game.gd` holds everything a new game must clear; a new feature adds itself there.
- **What stands on a piazza goes up and down with it (v1.356):** the well, a shrine, stalls. A piazza can be lowered to 1.3 m over the sea. No pot plants on piazzas (v1.355).
- **Plots only when asked (v1.220).** Drawing a road suggests no plots. The player asks for them: Suggest plots, then
  drag along one side of a lane or a piazza's edge (or click for the whole side between two junctions). Only that
  stretch is planned, by every rule the planner has; approved, built and hand-changed plots are never touched. The
  asked stretches are saved with the town. A setting gives the old way (plots along every road).
- **Fewer plots, more plots (v1.205).** With a run of side-by-side suggested plots picked, the player can
  have the same land cut again into one plot fewer or one more, of even width, as often as the width limits
  allow (4.0 to 9.6 m). The four outer corners of the run stay; walls are square to the front like the
  planner's own. Not Merge, which always ends with one plot.
- **Show a good on the map (v1.203).** After Foundation's resource tracker. Right-click a good on the top
  bar, pick it in the Map panel or press "Show on the map" on the Production screen: the good's picture
  stands over every place that makes it, holds it, uses it or is promised it, with the amount in words;
  loads on the move are lines along the way they go with the amount; anything stuck is orange with the
  Production screen's reason. One good at a time; right-click again or Esc stops it. It reads only what
  the day's rules already worked out and is made again only when the good, the day or the town changes.
- **Arrows you can read (v1.218).** The lines for a shown good follow the lanes and paving really used. Lines along
  the same stretch the same way join into one, a little thicker, like streams into a river; opposite ways sit side by
  side, each to the left of its own way, inside the 3 m lane. No number is on an arrow: amounts belong to the goods.
  A thin bright line with a pale edge and a dark outline, chevrons along it and one large head at its end. Colour says
  how quick the trip is, on the way walked, one way, metres plus climb: green under 120, yellow 120 to 180, red over
  180; a joined stretch takes the average of its trips weighted by what each carries. The places in use get a white
  outline, and a card says each trip in words.
- **Moving arrows that tell the truth (K3, 26 Dec 2026).** The small arrows glide gently along each line, the way the goods go.
  A way with goods on it at this moment is in full colour and glides; one where goods go today or tomorrow, but nothing is on
  it just now, is pale and hardly moves. They come to rest in a pause, as the sea and the people do. The lines of the foods are
  drawn from the carriers' own rules, played a day ahead (`LiveFish.flows`), never from a second reckoning: change "Deliver to"
  and the arrow points to the new place at once, while the old one stays until the last load on it has arrived. No way there:
  no arrow, but a red mark at the place where the goods are stuck.
- **One picture, one number (v1.219).** A shown good's mark is its picture and one number, how many are there now,
  as Foundation does it. A red number means something is wrong, a plain 0 is normal; red is the trouble colour. Words go
  on the building's card. The food panel says how many families have food (every kind their level asks for) and need it,
  then each food's picture and number; a food appears once any town has made it or brought it in, and stays.
- **The top bar (v1.201).** One thin row of pictures with numbers, after Manor Lords: no words, no headings.
  The town's name and level on a plate in the middle. Left of it people and needs: families with the free
  ones in green, room for more, porters and mules free of total, boats free by kind, approval, and water,
  food, fuel, faith as percentages. Right of it coin with its change a day, the building materials as what
  is spare (held less promised), a count of things that are stuck (hidden at zero), the clock, Menu and Map.
  Green = free; orange = short or missing. Each item has a short hover panel whose lines can be clicked to go
  to the cause. Test tools is in the Menu.
  Two of them are doors (FIT1, 31 Dec 2026): the town's name opens the town's own panel, a boat's number opens the dock window at the nearest dock. The small arrow beside the name goes to the next town.
- **Panels keep out of each other's way (FIT1, 31 Dec 2026).** No panel runs off the screen or lies under the tool bar; what is longer scrolls. The wheel over a panel is the panel's and never zooms the
  world. Help stands above the buttons, so that no button moves when a line of it comes. `tests/qa/panels.gd` opens every panel and checks this: run it after any change to a panel.
- **The coin explains itself (Y12, 26 Dec 2026).** Pointing at the coin shows what came in and what went out that day, line by line, town by town. What towns earn is unchanged.
- **A town with no dock is reached by gozzo only (v1.185).** Where either end of a boat route has no dock the boat
  must be a gozzo, run up the beach and loaded by porters a few units a day. A tartana or a leudo needs a dock at
  both ends. Stone and timber no longer need a dock (this drops the earlier rule that heavy goods need a quay at
  both ends), so a town can never be stuck with no stone and no way to bring any. A town with no dock can send by
  gozzo too, from its town card.
- **A town at the lowest level buys at the door (v1.184).** At town level 1 families take a good straight from the
  house that makes it, within reach of that house; no stall is needed. From level 2 on, goods are sold at market
  only. (This reverses the earlier rule that nothing is sold house to house, for the lowest level only.)
- **A market has a daily selling cap per good (v1.183).** Each town's market has a list of whole numbers: the most
  it may sell of each good in a day. No number = no limit; zero = not sold there. What is not sold stays in the
  store house so a boat route can take it to a town that is short. Set on the town card's Market tab. Today a
  market is a town's piazza and its stalls; later each piazzetta has its own list.
- **A boat ramp joins what is behind it (v1.321).** Within about 4 m of its landing, a piazza's wall or a lane's edge is
  joined by a cobbled way with stone sides and steps; people walk over it. Further off it stands on its own.
- **A boat ramp holds one fishing boat (v1.181).** It rests on the ramp, slides off in the morning and is hauled
  back in the afternoon. The ramp is solid stone with a paved landing behind it.
- **A placed building faces the road (v1.180).** Beside a lane it stands against it, at the lane's angle, door
  towards it. Wells, harbour pieces, the osteria, the trade post, stalls and outpost camps keep their own rules.
- **A new lane goes round what is there (v1.174).** Drawn through an approved or built plot or a placed
  building, it wraps round it, hugging its outline; the preview shows the real line. Where there is no room
  to go round, that stretch is red and the path is not kept. **Since 16 Dec 2026 (Adam, plot drawing D4) a new
  road also bends round planned houses** (the houses of drawn zones, not yet approved), with the switch Draw plots on.
- **Families arrive one at a time**, on a clock. The first few come regardless; after that the
  pace follows how well the families already there have their needs met. A family stays in
  the house it settled in.
- **Needs are met by reach along the lanes**: water (fountain, only on a spring), faith
  (shrine; not in a game begun as HEATHENS!), fuel (wood store), food.
- **Fishing is the first trade.** A house close to the sea can be made a fishing family: it is
  painted red and has a boat. Its catch feeds five families: itself, and the rest through a
  fish stall, which needs a seller from a plain home in reach and feeds only families in
  reach of it.
- **Placed things cost coin; families pay rent** on rent day, more the better off they are.
- **A short ladder of goals** gives something to aim at and pays a reward. Under the goal stands what to do next (GOAL1, 30 Dec 2026): the first steps one at a time, then what the town
  lacks now, taken from the finder of the first cause and nowhere else; the hill comes only when nothing basic is missing.
  After the last goal the box names the town's next level and shows in pictures what it still wants, from the numbers of the town's own panel; a click opens that panel. At the highest level it says so for one day,
  and from then on only what holds the families up (GOAL2, 31 Dec 2026).
- **Small hints show where** (HELP1, 30 Dec 2026): the box says what comes next, a hint beside the button, the house or the ground shows where. Twelve at most, one at a time, each once, by need and not by the clock:
  only when nothing has got on for some seconds, or a click did nothing. On in a new game, off in a town saved before; the Menu switches them. All of it in `godot/data/hints.json`. A hint about one of several houses shows one that is in the picture, and gives the same reason as the goal box (v1.630).
- **A boxes view** shows every building as a flat coloured box by function, for planning.
- Agreed for later, not built: woodcutter, store house, shops, a bulk brush, door-to-door selling.
