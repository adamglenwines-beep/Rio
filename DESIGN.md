# Borgo — design document

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

The shared vision for the game. Every working session starts by reading this file.
When a decision here changes, update this file in the same commit.
The details stand in parts in `docs/design/` (listed under "The parts").

---

## The parts

This page is the core: read it whole. Then read only the part that your job touches, in `docs/design/`:

- `docs/design/looks.md`: how it looks: landscape, town, facades, light, sea and sky, graphics. Holds: Landscape; The look of the town; Facades; Light; Sea and sky; Graphics.
- `docs/design/resources-and-harbour.md`: resources, industry and the harbour. Holds: Resources and industry.
- `docs/design/first-playable.md`: how the town works and the rules added since: the first playable. Holds: The first playable.
- `docs/design/real-carrying.md`: how goods are really carried. Holds: Real carrying.
- `docs/design/islands-and-terraces.md`: several islands in one sea, the island, and terraces built by the player. Holds: One sea, several islands; The island; Terraces built by the player.
- `docs/design/kit-and-plots.md`: the building kit, the work order, and paths and plots. Holds: Building kit; Work order; Paths and plots.
- `docs/design/book-and-why.md`: The town's book and window, one person's day, and saying why. Holds: The town's book; The town's window; One person's day; Saying why.

Each of their headings also stands below, with the place it went to, so an older note that names a section of `DESIGN.md` still leads there.

## Concept

A **cozy 3D city builder** inspired by the Cinque Terre, and Riomaggiore in particular.

- **Terrain:** steep, irregular coastal ground: ravines, cliffs and a small harbour cove.
  You adapt to the hill; you don't flatten it.
- **No roads.** Only pedestrian lanes and stairs. Connectivity is measured in walking
  effort (distance plus climbing), not tiles.
- **Full 3D** with a freely rotatable camera.
- **Platform: PC first** — a desktop browser with mouse and keyboard. Phones and tablets
  are a later port: touch input keeps working but isn't being designed or optimised for
  now. Input handling stays separate from game logic so that port stays easy.
- **The sea and the harbour** are the town's lifeline.

### Era

**Vague on purpose: about 1860 to 1960** (Adam, 28 Dec 2026: "wibbly wobbly purposefully vague 1860 to 1960 ish"; before: medieval to the 1960s).
Nothing in the game pins down a year. Nothing later. No cars, no motor roads, no modern tech.
Whether the game progresses through eras within that span is **still undecided**.

### Control model (leaning)

A **Manor Lords-style hybrid**:
- **Homes grow on their own** along lanes, in zoned areas, driven by access and demand.
- **Work buildings and terraces are placed deliberately** by the player.
- The player lays lanes and stairs, paints zones, and places production.
- **To be tested** by adding one placeable building: a **quarry**.

## Town form

- **Lanes come first.** Buildings line them with **flush facades that follow the lane**
  and fill blocks **edge to edge**, so each lane reads as a continuous corridor between
  walls.
- **Blocks and lots (v0.14, `src/blocks.js`, `data/blocks.json`).** A *block* is zoned land
  enclosed by lanes, the shore, the piazza and unbuildable ground. Each block's lane edges are
  cut into narrow *lots*: fronts exactly on the lane, sides square to it, as deep as the middle
  of the block (or the band's maximum). Corner lots snap to the crossing lane; the ends of a
  row and the backs of lots meet their neighbours exactly; leftover corners become wedge lots
  or *gap lots* fronting the nearest lane. Houses are then built lot by lot, near the harbour
  first, fronts before interiors. Neighbours share **party walls** with no gap and no openings.
- **Density by land value**, from walking effort to the harbour (bands in `data/blocks.json`):
  *harbour* blocks ≥ 85% built over, *town* ≥ 70%, *edge* about 40% (open land for orti).
  Narrow tower-house lots by the harbour (3–4.6 m), wider ones up the hill.
- **Every house is reached from a lane**: its front is on a lane, or (a *rear* house in a deep
  block) through an arched passage in the house in front of it.
- **No ordinary house may overlap a path.**
- **Archways and covered passages** over lanes are welcome (the v0.13 growth made them; the
  v0.14 block plan doesn't yet).
- Footprints are irregular (trapezoids, wedges) to fit bends and forks. The irregularity
  is hidden at the backs of buildings and in the middle of blocks.
- **Main lanes win:** a corner building fronts the busier lane. Sharp forks get pointed
  (flatiron) buildings.
- **Steep land is buildable; slope shapes what grows.** Flat ground suits piazzas and
  shops, moderate slopes suit tall narrow houses, steep slopes suit small houses and
  terraces, and cliffs hold nothing.
- The town gets **denser and taller toward the harbour**, measured in walking effort.
- **Leftover spaces are never bare.** They're filled automatically, based on their size,
  slope and position, with:
  - vegetable gardens (orti), lemon and fig trees;
  - patios with pergolas;
  - little piazzette with benches, fountains or shrines;
  - dry-stone walls and steps;
  - rocks with agave and prickly pear;
  - sheds, cisterns, washing lines and bougainvillea.

## Landscape (v0.9)

In `docs/design/looks.md`.

## The look of the town (v0.10)

In `docs/design/looks.md`.

## Facades (v0.13)

In `docs/design/looks.md`.

## Light (v0.12)

In `docs/design/looks.md`.

## Sea and sky (v0.11)

In `docs/design/looks.md`.

## Resources and industry

In `docs/design/resources-and-harbour.md`.

## Playability over realism

**Rule: realistic from the postcard view, simplified wherever you play.**

**Simplify:**
- Wider lanes (about 1.5–2× real width), compressed distances, fewer and slightly
  chunkier buildings than reality, and smoothed small terrain bumps.
- Exaggerated windows and shutters, and slightly more saturated colours, so the town reads
  well at a distance.
- Paths in a lighter stone so the network always reads clearly.
- **Buildings fade or cut away when they block lanes or the cursor.** This is the most
  important simplification. Archways show their lane from above.
- Toggle overlays: slope, walking effort, sun exposure.
- Compressed time: fast construction, short seasons, harvests as events.
- Abstracted carrying: a few porters and mules for flavour; goods flow along paths.
- Simple production chains: one step per building.
- A few figures represent many people.
- A friendly mix of history is fine if it looks and feels right.
- A calm, stylised sea and good weather by default; storms only as occasional flavour.

**Keep realistic:** town shape (lanes first, packed facades, terraces, stone bases),
the colour palette, and the vegetation.

## Graphics

In `docs/design/looks.md`.

## The first playable (built 10 Dec 2026, Godot v1.56 to v1.60)

In `docs/design/first-playable.md`.

## Real carrying (Adam 21 Dec 2026; built v1.298 to v1.304, on by default)

In `docs/design/real-carrying.md`.

## The town's book (BOOK1, 29 Dec 2026)

In `docs/design/book-and-why.md`.

## The town's window (WINDOW1, 30 Dec 2026)

In `docs/design/book-and-why.md`.

## One person's day (DAY1, 29 Dec 2026)

In `docs/design/book-and-why.md`.

## Saying why (WHY2, 30 Dec 2026)

In `docs/design/book-and-why.md`.

## Finding a way (Adam, 28 Dec 2026: "This is a rule for all pathfinding")
- **The shape of stairs is the player's** (ST2, 28 Dec 2026): straight, left, right, with a landing and a turn, or along the wall and back; narrow, normal, grand; open sides, a low wall, an iron rail. Mostly for looks. A click lays a green plan, the hammer builds it. A shape changes the price only by its steps and its width. `data/stairs.json` "shape". **Along the wall** (TERR1, 31 Dec 2026): at a terrace, where the straight ones have no room, a click offers stairs that run along the wall, to the left or the right, at the nearest spot with room (up to 3.5 m along the edge); they have up to 34 steps and reach the foot of a 4.8 m wall. Where neither side has room it stays red and says why for each side. `data/stairs.json` "along_wall".
- **Everybody always takes the shortest suitable trip.** Stairs, ramps, roads and lanes get no bonus of their own: people take stairs only if that gives them a shorter trip.
- "Shortest" is by the effort the game counts: length and climb. "Suitable": carts do not go over steps. Mules climb them, since v1.358 (corrected 28 Dec: this line first said mules do not).

## How time works: the new time (agreed with Adam 17 Dec 2026; built as Godot v1.255 to v1.260, switched off)
Behind one switch (Test tools "New time", `data/time.json` `on`, `--newtime`); off = time as before. With it on:
- One sunrise to sunrise on screen (still 210 s at normal speed) counts as **a week** in the rules; counts that ran by
  the day keep their numbers. The top bar shows "early June" / "late June" (4 sunrises a month), not a date; words that
  meant a day say week.
- One food icon is **a crate that feeds one family for that week**; every family eats **1 crate a sunrise**, from its
  larder of 2 (this sunrise's and a spare). No 19:00 meal. "Eating the spare" (yellow) warns a sunrise before hungry (red).
- **Variety, not volume:** level 2 needs 2 different kinds over its last 2 sunrises, level 3 and up 3 over their last 3.
- People, mules and carts walk **at a believable speed per real second**, the same by day and by night (person 4, mule
  4.3, cart 5 effort a second); a trip can run into the next sunrise. Nobody starts a trip after dusk.
- **The salting house saves leftovers (O7, 28 Dec 2026):** families shop first; from 15:00 the fish nobody wants is really carried to the
  nearest salting house, and what is there by 22:00 becomes salted fish (one salt for two fish). Close to the markets is best.
- Fishing boats land 9:00 to 10:30. Every food (fish, anchovies, tuna, shellfish, lemons, bread, cheese, salted fish) is
  carried live as crates; all seafood spoils at 22:00 the day after landing; lemons, bread, cheese, oil, wine, pottery, clothing and salted fish
  never spoil, and their makers rest while the town holds about three days of use (O8, O9, 28 Dec 2026).
- **A boat for fish takes what would rot (28 Dec 2026).** Counted from what really lies there, not from the day's sum: today's catch, less what the families bought on the best of the last three days. It is brought
  to the quay only on the evening before the boat sails, the freshest first. The trading ship the same, after the routes. Where the player has chosen a store house to load at, only what lies there goes.
- Stone, wood, cloth and pottery stay on the daily sum. Rent and upkeep amounts, the arrival clock and the 210 s day
  are unchanged. Spreading the end-of-sunrise work: measured, see PROGRESS.md (T8).

## One sea, several islands (built as Godot v1.89 to v1.90, 12 Dec 2026)

In `docs/design/islands-and-terraces.md`.

## The island (agreed 11 Dec 2026, built as Godot v1.65)

In `docs/design/islands-and-terraces.md`.

## Terraces built by the player (K7, 26 Dec 2026)

In `docs/design/islands-and-terraces.md`.

## Open questions

- Era, or era progression.
- Final art style.
- Economy depth: demand model, trade, seasons.
- How deliberate placement (quarry, work buildings, terraces) and organic growth share the
  same land.

## Engine (decided 8 Dec 2026)
The game is moving to **Godot** (chosen over Unity). The browser prototype stays as it is for
reference. The first Godot work is a small flat Ligurian test scene in `godot/` (piazza, one lane,
six houses, no generator), used to judge the look before any of the game is rebuilt. The generator
rules, the JSON data, this document and the reference library carry over; the Three.js rendering
code does not.

## Building kit (decided 8 Dec 2026)

In `docs/design/kit-and-plots.md`.

## Work order (agreed with Adam, 9 Dec 2026, "for now")

In `docs/design/kit-and-plots.md`.

## Paths and plots (decided 9 Dec 2026, first built as Godot v1.18)

In `docs/design/kit-and-plots.md`.

