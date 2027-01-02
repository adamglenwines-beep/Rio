# How goods are really carried

A part of `DESIGN.md`, moved here word for word on 3 January 2027 (ARCH2). When a decision here changes, change it here in the same commit. The core and the list of parts: `DESIGN.md`.

## Real carrying (Adam 21 Dec 2026; built v1.298 to v1.304, on by default)
One switch for the run (Test tools "Real carrying", `--norealcarry`; numbers in `data/real_carry.json`). It is not a second
set of rules: it puts its numbers into the clock, the new time (which it switches on), live fish and the drawn people, so
what is seen and what is counted are the same thing. Off = the old short day, and nobody carries (goods are simply there).
- **One walking speed:** 1.4 metres a real second at x1, day and night, adults and children alike; mules 2.1, carts 2.45.
- **A 12 minute day:** 9 minutes of daylight (06:00 to 18:00), 3 of night. Families arrive as often for each sunrise as before
  (the wait grew with the day), the first four at the old quick pace.
- **Speeds: pause, 1x, 5x, 10x** (U1, 25 Dec 2026; they were x1, x4, x10): four buttons on a small plate beside the clock, under the right end of the
  top bar; the space bar stops the game and sets it going again. The rules go in equal steps of half a game second at every speed
  (`scripts/game_clock.gd`), so the same number of days gives the same town, whatever the speed. A computer that cannot keep up lets the clock go
  slower; nothing is skipped.
- **A sunrise is a week; four are a month, and a month is a season** (the top bar names it).
- **Dark earlier in winter, later in summer (WINTER1, 31 Dec 2026).** The sun sets at 16:30 all winter and at 19:30 all summer; in spring and autumn it glides from one to the other, 36 minutes a week. Mornings stay. Only the
  light goes by it (lamps, windows, gulls and insects with it) and LH1's boats, which wait from the real dusk on. Working hours, spoiling and every other number stay with the clock, or winter would punish twice.
  Rules `scripts/day_length.gd`, numbers `data/day_length.json`.
- **Night is real but short:** no new trip after dusk, a trip under way finishes, everyone else is home by about 20:00.
  "Night: looks only" lets work go on. Anchovy boats leave halfway through the night. Fish spoils at 22:00 the day after landing.
- **Light at night (v1.383):** the lamp beside a house door lights the wall and the paving round it from dusk to dawn, and the lime kiln's fire does the same. Lit windows only glow. The rock of every
  island goes dark with the rest.
- **Loads:** child 1, adult 3, mule 12, cart 36; gozzo 24, tartana 72, leudo 144 on every kind of trip. Stone takes 2 spaces.
- **Who carries:** the fisher and a child, or the mule given to the fishing house; from the store house its own mules, else the
  town's porters, else a cart where there are no steps. Never a mule from a stall to a home. *The free carrier who would leave
  fullest goes first; one leaves part full only when nothing more is coming.* (`LiveFish._who`: nothing in it is about fish.)
- **The player chooses** where each maker of a food delivers (store house, dockhouse, a stall that sells it), which stalls a store house
  supplies, and which leg a mule works (by locking it to that house).
- **All food is carried live (K3, 26 Dec 2026; fish alone before):** fish, tuna, anchovies, shellfish, lemons, bread and salted
  fish go a crate at a time, by people, mules and carts you can see. The makers' families keep their own share (one that asks for 2 or 3 kinds of food keeps it only when it needs that kind or has nothing at home, and fetches other foods on the other days: `own_food.gd`, FOOD1), a boat's catch
  starts at the boat, and food that a route brought from another town is carried up from the quay by the town's porters. A
  family is fed if it ate from its larder, or bought at a maker's own door in the smallest towns.
- **Every good is carried live (O11, 28 Dec 2026).** Wood, stone, wine, pottery, building materials, boat loads and land routes go crate by crate too.
  The day's sum (`trades.gd`) is a plan only: who works, how much is made, what is sold and at what price. It moves nothing. What a card, an arrow,
  the graph or the top bar says about goods is asked of the live count (`carry_now.gd`), never worked out a second time. "Waiting" always comes with
  how many crates and why; it turns red only when a carrier is missing for good or for three hours.
  **Always the shortest suitable trip:** the store house is chosen by the real way there, and a stall nearer than the store house gets what it needs first. Nobody walks through a house where
  there is a way round it. What has come to a building site lies there to be seen until it is built in. When the last stall or store house of a kind is pulled down, its food, firewood and clothing go to
  another store house or the dockhouse; only what fits nowhere is lost, and a message says so.
- **Furniture (O16, 28 Dec 2026).** Families from level 3 up want one piece every 4 sunrises. Without it they neither fall a level nor go hungry: they pay
  1 coin less rent and do not move up until they have one. A furniture maker's family makes 3 pieces a sunrise at home from 2 timber each; nothing stands outside
  its house, and families fetch their piece at its door. First the food; who has found none by 15:00 goes all the same. The makers stop when 20 pieces lie in
  the town (LIM1, Adam): the same "Stop at" as other goods have, set to 20 at first, his to change or take off. Timber is kept from them only by his own
  "Keep back".
- **"Deliver to" is on the card of every house that makes a food.** The next load goes to the new place; a load already on its
  way finishes its trip. If the place is pulled down, loads on the way turn to the nearest other one and the choice falls away.
  A stall is never full (a market's daily limit stops loads to it); a store house can be (next point).
- **A store house has room for only so much (SH1, 28 Dec 2026, Adam).** 100 spaces at level 1, 200 at level 2, shared by all goods; stone takes 2. The
  dockhouse, a store too, has 100, 150, 200 and 300 by its level. What is above that is never thrown away; such a store (from an older game) takes a good
  only when its maker has no room left, up to the first number of its range.
  Each good has a range: below the first number it is fetched, up to the second, and then nobody sets out for it until there is less than the first again.
  The first 3 crates of every good that the works use, or that no stall sells, always find room: timber never keeps the baker's flour out.
  The usual ranges need no care: together they leave room for every good, and what the player keeps back of a good (Production screen) comes on top. A good
  can be forbidden; what is there stays until it is used. *Who fills a store waits for a full load*, unless the store has none of it, the food would spoil that
  night, or the maker has no room left. Goods no store takes go straight to the stalls that sell them, also to stalls nobody keeps. "Supplied by" and "Deliver to" are the same table as
  the houses' "Deliver to" (`choices.gd`), and several places can be picked; none picked = the nearest that can. Porters, mules and carts can be given to one
  store: then they work only for it. Level 2 costs 8 stone, 8 timber and 40 coin. Rules `store_rules.gd`, numbers `data/store_house.json`; the card (UI4)
  `store_facts.gd`, `cards/store_card.gd`, and in the town `cards/store_arcs.gd`. Not now (Adam): a button to empty a store, emptying it before Delete.
- **Why a carrier stands still (IDLE1, 31 Dec 2026, Adam: "in logistics view", never as text over the town).** Logistics lists every porter, mule, cart and boat of the town: his load, from where to where; or the reason he stands: waits
  for a full load, kept for one building, nothing to fetch, no way there, night, no room and so on. Those who stand come first. While the list is open a small picture stands over each of them in the town, never words; with Logistics closed there
  is nothing. Under the list: crates left waiting at dusk, the last eight weeks. **"Carriers busy" is said only when every one of them is out**; else the game says why the free ones do not take it. "Too few carriers" and "Cannot go on" count only
  what nobody came for, not what waits for a full load. All of it only reads; who carries what is decided by `who_carries.gd` alone. Rules `carriers_now.gd`, words and sizes `data/logistics.json`.
  In the dock window each route shows its trips and crates of the last four weeks (`routes.json` `log_days`), and "New route" shows how much of each good lies here and what the other town is short of.
  Where the player chooses among pictures ("Supplied by", "Deliver to") they keep their places until he is done.
- **A boat can be sent once (DEMO-TRADE2, 3 Jan 2027).** A trip sent once sails at the next dawn with its load, comes home, and is gone; it does not count as one of the town's routes. With no boat of that kind free, the boat of one of the town's regular routes goes (a paused route's boat first), and that route waits at home, costing nothing, until the trip is over. Never by land. Rules: `routes.gd` (`once`, `lent`, `done_once`); the end of the trip: `field_routes.gd` `routes_day`.
- **The lighthouse (LH1, 30 Dec 2026).** Without a lit lighthouse, boats that would tie up after dark wait off the harbour until first light (dusk is the season's: WINTER1). A free grown-up keeps the light, at night only.
- **Placing a building (PL1, 28 Dec 2026, Adam).** A building with levels (dockhouse, store house, boatyard, lighthouse) is placed at the level the player picks: the
  whole price of all the steps, the room of that level, and any rule a level ever gets counts here too (`place_rules.gd`). A right-click in the Build menu looks at
  the town's buildings of that kind, one after another. While one is in hand, thin green arrows go to the nearest five others of its kind in that town (`place_help.gd`).
- **"Deliver to" is chosen on the map (O12, Dec 2026).** The button on the card takes most of the map's colour away. Only
  the places this good can go keep theirs, each with its picture and a green, yellow or red mark for the length of the
  trip (the arrows' own marks and limits, `Track.pace_of`). A place that cannot be chosen is faint and says why in two words. One
  click chooses; "Nearest" on the house itself is the default. Afterwards only that house's arrow shows, until Esc.
  A store house chosen takes all the house brings; a stall chosen counts only for what it sells (a woodcutter's timber still goes to
  the nearest store house).
- **Who carries is set on the arrow (O12).** With a good's arrows shown, each way has a pill with a porter, a mule and a cart:
  click = prefer (star), forbid (red line), normal; right click = normal; Control = every way of that good in the town. The
  last who can go cannot be forbidden: the pill shakes. A cart where there are steps is grey with a stair. From afar only
  the pills he has changed show, and the way under the mouse. Rules in `choices.gd` (what is decided), `carry_choices.gd`
  (what the map asks); drawing and mouse in `deliver_view.gd`, `who_pills.gd`; numbers and words in `data/who_look.json`.
- **A choice of the player is always stronger than the town's own.** The town takes the shortest real way; a closed or
  forbidden way is never used, and what waits because of it says "you forbade it".
- **On the map:** each carrier is a walking figure with the number it holds while its good is shown; click it for its card.
  What it carries is seen (E2): in both arms, on the shoulder, or hanging from the hand, as a cart's load lies in the cart. Empty
  hands mean that the rules give it nothing to carry. Only the arms move for it: the people themselves stay as they are.
  No white 0; a red 0 means something is wrong. Tracking stops at the point of sale. The food picture shows every food at once.
