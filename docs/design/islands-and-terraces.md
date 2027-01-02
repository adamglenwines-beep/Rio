# Several islands in one sea, the island, and terraces built by the player

A part of `DESIGN.md`, moved here word for word on 3 January 2027 (ARCH2). When a decision here changes, change it here in the same commit. The core and the list of parts: `DESIGN.md`.

## One sea, several islands (built as Godot v1.89 to v1.90, 12 Dec 2026)
- The sea holds **three islands**: Capraia (home), Giannutri (low crescent: fish, shellfish, vines, lemons) and
  Palmaria (small and steep: stone, wood; its shape is a stand-in). Where each sits is in `godot/data/sea.json`.
- Each island is its own fixed ground file; a town belongs to the island its well stands on. Villages stay
  separate: nothing moves between islands except by boats the player sends.
- An island the camera is away from is drawn as one coarse piece made by the game from the same ground file.
- **A town on another island is founded by boat** (v1.91): the player loads a boat at a dock with stone, coin,
  food and settler families, and builds the new well on a spring; the load founds the town when it lands.
  **By a fleet (UI6, 28 Dec 2026):** first the spring is chosen in the world, then what to take, then any mix of boats that carries
  it; they are loaded at the quay, leave one after another, sail as a group and stay with the new town. Too few boats: order the
  missing ones, free a busy one, or send what fits now and the rest later. Until a boat casts off it can be called off.
- **Every new town begins with a small store: 8 stone and 12 wood** (START1, 30 Dec 2026). The first town simply has it. A later town gets it from the old
  one, with the well's stone, the same way and at the same pace, by lane or by boat: founding takes 16 stone, 12 wood and 50 coin in all (more stone
  on a slope), and the store lies in the new town's own stock on its first day. Nothing comes out of nowhere; a site given up gives back all that was
  brought. With its six free homes the store pays for six more, so twelve homes can stand before a woodcutter is needed. After that wood matters as before.
  The trading ship never buys this store. Numbers: `store` and `wood_per_day` in `godot/data/towns.json`.
- **A new game begins with a screen of choices** (START1, 30 Dec 2026, Adam: "Game settings at start, similar to how manor lords does it"). The land, then one of three
  cards: Calm, Normal, Hard; one click and Start. Under "Change" stand rows of small picture buttons; changing one makes it "My own". A row stands there only when
  what it changes is in the game. Today: the first town's store (little 4 stone and 6 wood, normal, double; Hard, Normal and Calm differ only by it; a later town's store is always
  the same) and wells (on springs only, or anywhere: his wish of 27 Nov). **Wells anywhere:** a well also stands on other ground that is dry, falls no more than 6 m across
  its piazza, lies 30 m from another well and is free; near a free spring it still goes to the spring. All else about a town stays as it is, the question "a second well or a
  new town?" too. The choice belongs to one game: saved with it, shown in the Menu, never carried over. Numbers: `godot/data/game_start.json`.
- **HEATHENS!: a game without Faith** (HEATHEN1, 31 Dec 2026, Adam: "Add option to game HEATHENS! It removes the need for Faith"). A row under "Change" of that screen, off unless chosen. With it on, no
  family at any level asks for a shrine, a chapel or a church; the town levels Hamlet, Village and Parish do without their landmark and ask for all the rest; approval neither rises nor falls by it; and Faith is gone
  from the top bar, cards, goals and hints. All four buildings can still be built, for looks, at the same price. Nothing takes Faith's place (Paganism is only an idea of his). `GameStart.heathens`, `Households.asks`.
- **Boat routes** (v1.92): at a dock the player sets a boat, one good or coin, and a receiving town; it sails
  each day with the sending town's unsold surplus. **Trade post** (v1.93): a building by a dock; a ship from beyond
  the islands calls every second day, buys chosen surplus and sells ordered imports. Numbers in `routes.json`,
  `trade_post.json`.
- **Bigger ships for bigger towns (SHIP1, v1.609).** A gozzo calls at any town, a tartana from 12 families, a leudo from 40, each where a berth is deep enough. Each brings more kinds of goods than the last; all buy whatever the town sells. Numbers: `ships` in `godot/data/trade_post.json`.
- **What a town cannot make yet, it can buy (TRADE1, 29 Dec 2026).** The trading ship also sells lemons, wine, oil, pottery, clothing and
  furniture, at about three times what it pays for them, in whole coin: it helps a town through, and making it yourself pays. Nothing is bought
  by itself. A good is sold or asked for, never both. The ship brings what was asked for less what still lies unsold in the town; once
  the town has makers of its own, only what they fall short by, so bought goods never take their work. From the quay they go to the store house and from there to the stalls,
  as the town's own do; while the ship brings a good, only the families that ask for it buy it.
- **Outposts** (v1.94): a work camp at a stone or wood resource on another island, with no town; a boat
  ferries families with no job out each morning and brings the produce home each evening (`outposts.json`).
- **Far out the picture is an old sea chart** (CHART1, Adam's idea, 28 Dec 2026). When a house is no more than a dot (about 850 m), the picture
  fades in half a second into a hand-drawn chart: cream paper, inked coasts and hills, a compass rose. It is a map to use, not a picture:
  each town is a small drawing that grows with its houses, each ship is where the boat really is, "Terra incognita" stands
  loosely over water nobody has seen, and no island is drawn there (FOG1). A click on a town flies there, a click on a boat tells its load and its way. It never comes while something
  needs the ground (a tool in hand, a layer on the map). Under it the 3D picture is not drawn at all. Menu, Graphics switches it off.
  Numbers: `sea_chart.json`; the islands' drawings are made from the ground files by `tools/seachart/draw_chart.py`: run it when a coast changes.
- **Good news waits for a click** (AHOY1, Adam, 30 Dec 2026: "land ahoy or similar alert"). When an exploring boat sights its island: a ship's bell and a round green
  button with a telescope at the edge of the screen, until it is clicked or for two sunrises. A click goes there. Other good news may use the same button; warnings do not.
- **Monsters on the sea chart** (CHART3, Adam: "be informed and inspired by old sea charting maps, with illustrations and sea monsters"). Four
  sea monsters lie on water nobody has seen, not beside the islands (FOG1), and each goes when its water is known. Two dolphins, a siren and two heads that blow the winds are
  always there. Few and well placed; nothing lies under a name, a coast, a course or a ship. A game always has the same ones.
- **The unknown sea lies under a cover** (FOG1, Adam, 30 Dec 2026: "the standard fog of war type that gives unexplored game regions, rather than a
  realistic nature for fog"). A plain, calm grey-blue sheet with a soft edge lies over all water nobody has seen; the islands under it are not drawn. The
  home island and the water round it are open. Every boat of the player's opens what it sees on its way, and what was seen once stays
  open (saved with the town); a trading ship opens nothing. **An island opens bit by bit** (EXPLORE1, Adam: "only see small part of island (and blocked by high mountains) until
  whole mountain has been circumnavigated"): a boat sees about 120 m, and nothing behind higher ground. What is open can be used at once. With nine tenths of its coast seen an
  island is charted, and all of it is open. **Nothing may tell where an unknown
  island lies**: not the chart, the small map, a sign, a sound or a list; until then it is called by its side of the sea ("the north-east").
  A boat that is sent sails round the island until it is charted, then home. Or he steers her himself with points on the water ("Explore islands by moving ship yourself"): in the usual
  view, on the small map or on the old sea chart. His line never tells of hidden land: she stops off it herself. **Eight small finds** lie along the far coasts and at
  sea, elsewhere in each game, each found once by a boat that passes: a wreck, a chest, a cave, jars, a shrine, a whale, casks, timber. A small gift at most, a line and a drawing in
  the town's book, no new rule (`finds.json`). Numbers: `unknown_sea.json`; switch in Test tools, "Cover over the unknown sea".

## The island (agreed 11 Dec 2026, built as Godot v1.65)
The plan and its rules are in `claude/island-run-plan.md`.
- **The game's map is an island**, not the test valley. Island 1 is **Capraia** (Tuscan Archipelago), from
  Adam's map, north up, at about 1/21 scale: roughly 210 m east to west by 375 m north to south. The valley
  stays under Test tools as a ground to test on.
- **Islands are pre-made**, as in Anno: the ground is a fixed file (`godot/data/islands/capraia.bin`), made
  once by `tools/island/make_island.py` from an outline and a description, and never worked out again in the
  game. Islands 2 and 3 will be made the same way from Adam's maps.
- **Shape:** a ridge down the middle, nearer the west. The west coast is high, rocky and wild; nothing is
  built there. The east side slopes down to coves. Heights are exaggerated on purpose (ridge about 70 m).
- **Town A** is at the port cove (Porto Vecchio) on the east coast and runs along the coast from it.
  **Town 2's site** is Cala del Ceppo, about 140 m south. Villages stay separate: strict reach, no shared
  markets.
- **Springs** are fixed spots (on Capraia one at each town site; its two inland springs were removed on 14 Dec 2026 as too high to use). A well can only go on a spring.
- **Resources are places on the map**, as in Manor Lords: stone (rock knolls on the east side of the ridge),
  woods (a tinted area on the inland slopes; trees are parked), fishing grounds off the east coves (the data
  leaves room for kinds of catch); vines, lemons and olives only on terraces the player builds. Each has a sign, except what can
  be seen without one. Places and sizes are in `godot/data/islands/capraia.json`.
- **Three more home grounds: Vernazza, Manarola and Riomaggiore** (30 Dec 2026, Adam: "Copy cinque terre town topography"). The real lie of the land of the town, in Capraia's
  place; the other three islands stay round it. It is chosen on the screen a new game begins with; a new game otherwise stays Capraia. Vernazza and Manarola have their real size,
  Riomaggiore is shrunk to 70% each way. The back is made up. `tools/island/VERNAZZA.md`.
- **On those three the ground itself is the limit** (Adam, 30 Dec): small towns, where the player chooses his buildings with care. The shores differ on purpose: many boats can be drawn up
  at Vernazza, two or three at Manarola, one or two at Riomaggiore. Flat ground is not widened to be kind.

## Terraces built by the player (K7, 26 Dec 2026)
Adam: "Draw one wall at a time. The walls are all standard height, so it will level out uphill from the wall to that standard height and make things above it just
flat. It could be for vines, lemons, olives. The player could potentially even use it for houses, because really they'll decide where they put the terraces."
- **One rule for the ground.** The bare hill never changes. The town keeps a list of walls; the ground is the hill with those walls, worked out afresh each time. A wall
  runs along a height line of the bare hill, as a rule at a whole number of normal wall heights (2.4 m), and everything uphill of it that is less than its own height above its foot is filled
  up level. Nothing is dug away. So walls stack like stairs in whatever order they are built, and a wall pulled down leaves the hill exactly as it was.
- **The tool** (Terraces, key I): height lines show on the hill, one for each height a wall can stand at, cream where a wall can be begun (by the very rule a click is asked by, with room for the shortest wall) and red where not. Two clicks: where it begins
  and where it ends, and then its height. Between them it is shown as it will be, with its length, how deep the flat is, what it costs, what it is deep enough for, and what it stops at. It never moves anything that stands.
  A wall that ends beside another on the same line becomes one with it. Ctrl+Z takes the last one back; a click on a wall opens its card, with Pull down (half the stone back).
- **Its height is his to choose** (TH1, 29 Dec 2026, Adam: "draw the length and then click on a couple of different height options to see what they would look like, and then when you're happy, click to
  build"): 1.6, 2.4 (the normal one), 3.2 or 4.8 m (TERR1, 31 Dec 2026), a value of each wall; a flat is up to 21 m deep, stairs have up to 27 steps. The second click makes the wall a plan: it stays on the hill with its own stones and its flat while he turns the view, with small round buttons
  over it (its cross, the four heights, the hammer of the plots) and its price and flat ground in numbers. Nothing is built or paid before the hammer. A height that does not fit is grey and says why. The button
  Height makes a terrace that stands a plan again: it stays and is worked until the masons are through, who take the old stones away and lay the new ones in one go. Higher costs only the stone more; lower gives
  half the stone of the part that goes. Trees that still have ground stay where they are; how many would go is said before he builds. Not with anything built on it. The height lines stay 2.4 m apart; a wall may
  also stand right where the flat of one below it ends.
- **Ends:** where a wall ends, its flat runs out into the hill softly over 4 m, behind a bend too: never a step or a pit. It keeps 3 m and more from lanes, houses and quays, so that its end boulder stands whole.
- **Cost:** 1 stone for 4 m of a wall of the normal height, more or less with its height, no coin. Built at once; with too little stone it is refused.
- **Houses, lanes and buildings** may be put on the flat ground as anywhere; while one stands there, the wall under it stays.
- **What grows there** is chosen before drawing or on the wall's card: bare, vines, lemons or olives; planting is free. A lemon grower, winemaker or olive grower lives of any
  planted terrace of 40 m2 or more within 70 m; when it is cleared or pulled down the family keeps its trade and stands idle, and its card says why.
- **What he plants takes years** (GROW1, 30 Dec 2026; a year is 16 sunrises): lemons bear after one year, olives after two, vines after one year a third, after two two thirds, after three all. It counts from the
  sunrise on which the wall's last stone is laid. The plants are drawn small and grow in steps; the card of the terrace, and of the house that lives of it, show a bar with the years, the fruit at the end of each and a sun
  with the sunrises still to go. Until then its family carries for the town like one without a trade, and what is missing can be bought from the trading ship; no screen promises a harvest that is years away.
  The age goes with the ground: a wall made longer has old trees on its old piece and new ones on its new; another height keeps them; another crop, or pulled down and laid again, begins from nothing (put back
  before the next sunrise, or with Ctrl+Z, the old trees are there again). All terraces of a save from before are full grown. Numbers: `godot/data/terraces.json`, `crops.grow` and `bears` of each crop.
- **The map starts bare** (Adam: "the map would start empty without any terraces, and you as the player would need to build them"): on every island the terraces cut by the map
  makers are gone, with their vines, lemon groves and olive groves. Woods, single wild trees, bushes and rock stay. Those three trades exist only through terraces he builds; the goal
  card and a refused grower say so. The valley test ground keeps its old terraces. One switch: `godot/data/ground.json` `start_terraces`.
- **What grows where** (O13, 28 Dec 2026, Adam: "pretty much same as Manor Lords"): each island has its own ground, the same in every game. Green gives a full harvest, yellow half, red cannot be planted.
  Capraia: lemons and vines in some areas, no olives. Gorgona: vines everywhere, some olives. Palmaria: lemons everywhere, some olives, salt. Giannutri: olives everywhere, some vines, salt.
  So the first town has no oil of its own: it comes by boat (homes of level 4 and 5 ask for it). It shows as a wash over the land while a crop is in the terrace tool, and as a layer of its own (the button Fertility there).
  The ground never tires. Rules in `godot/scripts/fertility.gd`, drawing in `fertility_view.gd`, numbers in `godot/data/fertility.json`, the islands' maps under "fertile" in `godot/data/islands/`.
- **Salt pans** (O14, 28 Dec 2026, Adam: "just place a salt pan area, and the game chooses how to fill it in that space"): behind the terrace button. One click by the sea, on Palmaria or Giannutri, where O13's
  salt ground is; the game finds about 600 m2 of low stepped pools along the shore (450 at least; at least two pools wide everywhere; 2 m from lowest to highest at most), round rocks and all that stands. More
  beside them go on in the same lines, with a path between. The ground is not changed: the pools stand on it. Two salt worker families work one: 10 salt a day each in summer, 5 in spring and autumn, none in
  winter; the pools show the season (water, then white salt). The salt is a stored good like any maker's. Imported salt costs 3 coin (it was 1), salted fish sells for 2 (it was 1), salt of his own for 1.
  Rules in `godot/scripts/salt_pans.gd`, the pointer in `salt_tool.gd`, drawing in `salt_look.gd`, numbers in `godot/data/salt_pans.json`.
- **Not yet:** building by hand while stone is carried, stairs.
- **Built stone by stone, and begun before the stone is there** (27 Dec 2026, Adam: "as quays are"): a wall is marked out with stakes and a rope and goes up from the end it was begun
  at, the ground filling up behind it. With too little stone the town gives what it can spare and carries the rest there day by day, within the same daily load as quays, piers and
  breakwalls, the first begun first. Until the last stone lies nothing is planted there, nobody works there, and no lane, plot or building may be planned on its ground. A longer piece is
  built beside the old wall and becomes one with it when it is finished. Cart roads read the ground as it is shown, so a terrace opens a slope that was too steep.
- Rules in `godot/scripts/terraces.gd`, the tool in `terrace_tool.gd`, drawing in `terrace_view.gd`, every number and word in `godot/data/terraces.json`.
