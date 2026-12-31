# Finished jobs: Sea, shore and harbour

Taken word for word out of `claude/plots-checks-and-cliffs-plan.md` on 30 December 2026 (ARCH1; Adam: "YES! move finished jobs to archive"). Nothing here is to be built. The list of all of them: `README.md` in this folder.

## From: Part K: Adam's answers to v1.441 (added 26 Dec, after the run had ended)

- [x] v1.450 **K4 · A quay built stone by stone** ("Please do your best version of 3 and then move ahead with it").

- [x] v1.447 **K5 · The boat ramp's top lip softer**, less straight, where it joins nothing.

- [x] v1.454 **KA4 · go · Small gaps beside quays are filled.** "Quay should take the "rule" as a soft rule and allow higher building elevation if it would fill in small gaps like this". The paving stops where the ground stands more than `rise_stop` (0.45 m)
  over the deck (`quay.json`). A small pocket shut in between the quay and a lane, piazza or steps is paved all the same; a real bank or a large open piece of ground stays as it is. After K4, before KA3.

- [x] v1.455 **KA5 · go · The boat ramp further out.** "Boat ramp has gone too far over road and into ground area"; "Where blue line is at the moment should pretty much be down here. So the boat ramp extends out into water more". The landing runs back up to
  `landing_max` (8 m) until it meets the ground (`harbour.json` slipway). Its inland edge belongs about where the water's edge is now, and the ramp reaches further into the water; the road behind it stays whole. Work out afresh where the boat
  rests, floats free and is hauled, and where the winch stands. After K5, before KA3.

- [x] v1.449 **KA10 · go · The sunlight lace on the sea floor moves** (Adam, 26 Dec, 10:51 pm: "our sunlight lace doesn't move, it's static, but in real life it does have movement to it"; 10:58 pm: "yes, please add that sunlight lace improvement to
  codes run somewhere"). Small: numbers of the sea floor only, so it can go in between two jobs, before KA9.
  - **His clip:** `docs/reference/cala-light-lace-moving-2026-12-26.mp4`, 4.4 s, an AI film made from the game's own beach. "It's not perfect, but at least it shows you the sunlight lace". Take only how the lace moves; not its colours, foam or waves.
  - **Why it looks still:** it does change, but one round of its 16 pictures takes 36 s (`net_seconds` in `data/sea_beds.json`), and the second, larger net 1.7 times that. Measured on `sea_net.png`: after 1 s it is still 96% alike, half different only
    after about 4 s. In his clip the lines are half different after 0.5 to 1 s.
  - **Try first:** a round of 5 to 8 s. The lines part and meet. **And the whole lace travels** (put right 11:05 pm, after 48 stills from the middle of his clip; the first note said to leave `net_drift` slow, which was wrong): it goes slantwise
    towards the beach, about one mesh a second, roughly 0.7 m/s by the length of the gozzo (`net_drift` is 0.036 m/s now), while the stones under it stay where they are. Slower over the stones in the shallows, about 0.3 m/s. So let it travel the way the
    waves go, the two nets at slightly different speeds. A line can mostly be followed for about a second while it bends, joins and fades; the lace as a whole stays equally bright, it does not flash. It is an AI film: trust the way it moves more than
    the exact numbers. If the lines pulse as one picture melts into the next, make more moments (`nets.steps`, then
    `tools/sea/caustics.py`). It still stands still in a pause (Y7). All islands. Show him a short clip beside his, from his usual height and from close by. One version, then his feedback.

- [x] v1.491 **KA9 · go, the very last of all · Any placeable building can stand on a quay** (Adam, 26 Dec, 10:52 pm: "add something else to the codes run at the very end. The ability to put any placeable buildings on a key. So I can't place houses, but I
  could place any of the placeable buildings."; "key" is taken as **quay**: he dictates). As the code reads at v1.441, only the dockhouse is placed on one. Houses stay off quays. The building stands flat on the deck, wholly on it, its door towards the paving;
  people and carriers reach it; berths, ways, steps, ramps and piers stay free, and the ghost says why when it does not fit. A quay with a building on it cannot be taken away. A building that needs its own ground (a well on its spring, a mine)
  keeps that rule: list those for him. After KA3 and KA4. One version, then his feedback.

## From: Part N: Adam's feedback on v1.455 (added 27 Dec 2026, during the run)

- [x] v1.460 **N33 · Tab goes only to islands that are charted** (`Chart.known`); Shift+Tab too.

- [x] v1.461 **N13 · The winch stands in the middle of the boat ramp's top** (`13`, the orange cross), its rope straight down to the bow. The boat stops short of it, and people and carriers pass on either side.

- [x] v1.468 **N11 · The boat ramp is built stone by stone**, as the quay is (K4). It takes one game day from the moment its goods are there.

- [x] v1.467 **N2 · The foam at the beach and the rocks, like Adam's pictures** (Adam, 27 Dec, 11 pm: "a marked improvement on ours"; go given with the pictures). Looks only: no boat, depth, wave height or rule changes. One version, then his feedback.
  - **His pictures:** `docs/reference/beach-foam-2026-12-27/`. Look at `00-all-twelve-in-order.jpg` first (the movement), then `00-close-front-holes-collars-web.jpg` (the foam from close by). `01` to `12` are the same stills at full size: open one only when you need it.
  - **What to take from them, the most important first**
    1. **One long front** (stills 4 to 7). The wave comes in as a smooth hump with a dark edge before it and hardly any white. It turns white first at the big boulders, then the white runs sideways until it is nearly one line along the beach. Ours breaks in short patches with gaps.
    2. **A front with thickness** (7 to 10): lumpy, solid white, with a scalloped edge towards the land and a little shade on it. It slows to about a third of its speed as it nears the beach. The white behind it grows from narrow to about three times as wide in a second and a half.
    3. **Holes that open and stretch** (10 to 12). Behind the front the white tears into holes that are longer in the direction the wave runs, not round.
    4. **A collar round each boulder** as the wave passes (7 to 12), wider on the side the wave comes from, and then **a web of thin threads that stays on the water** behind it while the front goes on. The web hardly moves.
    5. **The old wash line** (1 to 6): thin and white on the pebbles, slides back a little, breaks into threads that point down the beach, fades before the next wave is there.
  - **What not to take:** the film's greener water, its pebbles and its boulders. Keep our sea's colours, the floor and the lace of sunlight (KA10). **Not in this job:** water pouring over the boulders, splashes and spray. The film ends before the new wave is at its highest, so keep V14's own times for the sheet on the sand (`live.land.run`).
  - **Read in the code at v1.464, nothing was run. Claude's recommendations; take another way if it does the same:**
    - V14 already has the hard part: waves that turn to the beach, their arrival time everywhere, the sheet on the sand, wet sand. Build on `live_foam()` (`shore_sea.gdshaderinc`), `shore_on_sand()` (`shore_waves.gdshaderinc`) and the wash round rocks in `water.gdshader`. No new wave system.
    - Long front: `live.part` (0.42, 0.53) makes the gaps. Let the white start where the pattern is high and widen along the crest as the water gets shallower, so that the gaps close on the way in. Start beside boulders: the distance to rocks is in `wash_tex` already.
    - Holes: the foam picture is laid flat on the map and does not know the wave's direction. `gt`, worked out just above for `runs`, points along it. Turning the picture by it at every dot may tear or swim where the shore bends: try a few reads smeared along `gt`, or a second foam picture with long holes, laid in a few fixed directions and blended.
    - Thickness: from the same foam value, a small tilt for the light and a slightly darker, bluer rear edge. No real geometry.
    - Collar and web: both can come from `wash_tex` and the time since the crest passed. The collar opens outwards and thins; the web fades slowly in place, so nothing needs to remember the last picture.
    - The sea and the sand draw the front with two different pieces of code. Give both the same foam, so that no seam shows where the wave leaves the water.
  - **Where:** full strength on open beaches only. In coves, harbours and behind breakwalls the calm of V14 stays, and boats at berths and landing beaches must not lie in surf all day. Judge at Cala del Ceppo and on one open beach of another island.
  - **How far it can get** (Claude, told to him): about 70 to 80% of this look from his usual height, about half from close up. Do not spend tries on the last part of the close view.
  - **Speed:** the old rule holds, not over about 5% of a frame. The sea is one of the dearest things on his PC. Work the foam out only near land, and use the plainer foam from far off. One Test tools switch, "Sea: long foam fronts", so that he can time old and new himself (Claude's pick). Cloud times are not his.
  - **Show him:** a short clip of two whole waves (about 14 s, 1x) from his usual height and one from close up, old beside new, and a row of stills in the order of his sheet. Movement cannot be judged from one still.
  - **When:** after batch 5 and N35, or beside them if nothing else in hand changes the sea's shaders. Never at the same time as K6.

## From: Part W: from the next run sheet, what is clear enough to build (Adam, 28 Dec 2026, 10:54 pm)

- [x] v1.526, v1.529 **BW1 · go · Better breakwalls (BREAK).** Curved or straight, drawn as the quay is; a calm bay behind them, with one answer for the rule and the looks; **piers from anywhere on the wall: inside, outside and the end** (his answer of 10:08 pm). The waves keep coming from one side. May go out in two versions if that is safer: curves and piers, then the calm water.

## From: Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

- [x] v1.542 **SEA5 · added by the run, part of HI1 · The sea for less, with the same picture.** Measured on his card (SURF1, 29 Dec): of 44 to 45 ms at High the sea takes about 4 at the usual height, 10 to 13 from high up and 31 to 35 zoomed right out. So far off most of its fine work cannot be seen. Only what leaves the picture the same goes out by itself; anything that shows is his choice, with pictures.

- [x] v1.540 **CHART1 · go · Zoomed far out, the picture becomes an old sea chart, round one** (Adam, 29 Dec, in the run's chat: "once we're zoomed out all the way, or almost all the way, potentially changing to a old C charting map style view, this might add a nice design element but also solve the problem of the C from high up." Then: "Happy for you to build round one of that and test it."; C = sea).
  - **The look:** an old Italian sea chart. Cream paper, inked coasts, hills in fine pen lines, a few ink waves, a compass rose and thin direction lines. His towns are small ink drawings that grow with the number of houses, their names in an old hand. His boats sail as small ink ships on dotted routes, where they really are. Islands not explored yet stay blank or show a faint coast with "unknown land".
  - **The change:** a short fade, about half a second, only when a house is no more than a dot. No flicker at the border: it goes back a little lower than it came.
  - **Use:** a click on a town flies there; a click on a boat tells its load and route.
  - **Speed:** under the chart the town and the sea are not drawn at all. Timed on his PC: zoomed right out the sea alone took 31 of 54 ms.
  - A switch in the settings, on at first. One version, then he judges.

- [x] v1.543 **CHART2 · added by the run · No pause when the sea chart first appears.** His PC: about 0.2 s the first time (test 043).

- [x] v1.587 **LH1 · go · The lighthouse does something.** "Lighthouse: if don't have Lighthouse, ship can't dock at night and must wait for daytime. Staffed by plain house people". Today it is for looks only.
  - **Without a lit lighthouse** a ship that would tie up after dark lies off the harbour, its lamp lit, until first light. **With one** it comes in at any hour. This holds for boats on routes, explorers coming home, boats that found a town, and the trading ship. Not for fishing boats: they know their own harbour (pick).
  - **It is lit when somebody keeps it:** one grown-up from a house without a trade. Is nobody free, it stays dark and a small sign over it says so.
  - Picks: one is enough for a town's whole harbour; 60 coin and 8 stone to build, 1 coin each rent day; the second height stays free and for looks.
  - **At night it shines:** a warm lamp and one slow, faint beam. One real light at most; leave the beam out if it costs his card anything to speak of.
  - The dock card shows with a picture that a boat waits for daylight.
  - **A town without one must not be harmed:** the load is ashore in the morning, nothing is lost and no trip is dropped.
  - Rough seas are not part of it. But build the waiting so that a second reason can be added later: "Stackable penalty then if no lighthouse and no breakwall - ie would need to wait until both smooth seas AND daylight".

- [x] v1.575 **AHOY1 · go · "Land ahoy!"** "If land sighted, get land ahoy or similar alert (like whiskerwood red flag alert, but maybe a green flag alert or telescope icon alert or ship sail)". Today one line of text says that an island is charted, and is soon gone.
  - When an exploring boat comes within sight of its island, a little before it is there: a ship's bell, the two words, and a round green button with a telescope at the edge of the screen. It stays until it is clicked, or for two sunrises. A click takes the camera there. (Picks.)
  - Make the button so that other good news can use it later.

- [x] v1.569 **CHART3 · go · The old sea chart, round two: monsters and pictures.** "Be informed and inspired by old sea charting maps, with illustrations and sea monsters. Inspired". Round one (CHART1) has coasts, a rose, towns and ships, but no monsters.
  - Our own drawings, in the same pen (`tools/seachart`): a serpent in coils, a whale with two spouts, a fish with tusks, a head that blows the wind, one great ship.
  - **The monsters keep to waters nobody has been to:** one lies beside each island that is not charted yet and is gone once it is (pick). The rest stand in empty corners. Nothing under a name, a coast, a route or a ship.

- [x] v1.577 **GULL1 · go · Gulls behind the fishing boats.** "Sea gulls following fishing ship". Only the gulls of V8; its chimney smoke stays parked.
  - Three to seven wheel behind a boat with fish aboard until the fish is ashore; now and then one drops to the water. A few sit on piers, breakwalls and the roofs by the fish stall. None at night. Where SOUND1 lets them cry, there are gulls to see.
  - Light: one drawing for all of them, the wings moved on the card; only the nearest three boats have them. No stop, and not to be felt on his PC.

- [x] v1.579 **FOG1 · go · Unknown islands lie in fog.** Adam, 30 Dec: "on the map, when the islands haven't yet been discovered, they're not yet drawn on the map. The non-map view of the world, so the usual world view, is covered in fog, so if that area hasn't yet been explored ... it's not known where the islands are. ... Please go ahead and build that now." Read as: the usual view hides an uncharted island in a bank of fog, which lifts when a boat gets there; neither view gives its place or its shape away before that. **Changed by him the same morning:** "the fog should be light on graphics card agree, but I was thinking of the standard fog of war type that gives unexplored game regions, rather than a realistic nature". So: the fog of war of strategy games, a calm cover over every region nobody has been to; what has been seen stays uncovered.

## From: From the next run sheet, moved over (Adam, 30 Dec 2026, about 11:20 am)

- [x] v1.586 **HARB1 · go · Harbour works take long.** "I want it to take a long time to build the harbour and breakwall etc"; "temporary placed building which is just roped pegs".
  - Masons lay a fixed amount a sunrise. Aim (picks): a short pier 1 sunrise, a quay of 40 m 4, a breakwall of 100 m about 16. A breakwall takes three times today's stone.
  - A finished stretch works at once: the calm water grows with the wall.
  - **The roped yard** appears by itself beside the work, boats and carts unload there, the masons fetch from it, and it goes when all is done.
  - **The first landing stays quick,** or a new town cannot be reached: boat ramp and first dock as today.
  - *Done when* the three times are right, a half-built work goes on after loading, and the fresh start passes.
