# Finished jobs: Houses, plots and what stands round them

Taken word for word out of `claude/plots-checks-and-cliffs-plan.md` on 30 December 2026 (ARCH1; Adam: "YES! move finished jobs to archive"). Nothing here is to be built. The list of all of them: `README.md` in this folder.

## From: Part K: Adam's answers to v1.441 (added 26 Dec, after the run had ended)

- [x] v1.448 **K8 · Rooms behind the windows from his two Gemini sheets** ("Use combo of these 2 gemini rooms images please"). One version, then his feedback.

- [x] v1.451 **KA1 · The soft foot at Level 1 stone houses too** (Adam: "Soft edge level 1 is a go"). On open ground they have their strip of dirt, stones and grass. Where a bare stone wall meets **paving** there is nothing: `soft_foot.gd`
  `draw()` gives a bare house an empty part, and `_foot_open()` stops the strip at paving. Give them what painted houses got in V10 and Y3: the soft shade at the join, dirt in the joints, a few weeds, a faint uneven damp on the stone.
  Not in front of doors, on steps or on quays. One version, then his feedback.
  **Start it only when no helper and no game run is waiting for memory or cores** (rule 3 of "Do not leave a job waiting").

- [x] v1.464 **KA3** · done; its text is in `plots-checks-and-cliffs-done.md`.

- [x] v1.456 **KA6 · go · Big doors stand on the ground.** "These big doors don't make sense if they're not touching" (his note is cut off there). `facade.gd` gives a workshop its wide arched door without looking at the ground below. Only where the sill
  meets the ground; just above it, a small stone step ("Would make sense if small stone step", a "Minor issue"); higher up, another bay or no big door.

- [x] v1.457 **KA7 · go · No stone steps through doors.** In your list of his photos; the other chat has not seen a picture of it. The steps stop clear of the door, and the door can still be reached.

- [x] v1.464 **KA8** · done; its text is in `plots-checks-and-cliffs-done.md`.

## From: Part N: Adam's feedback on v1.455 (added 27 Dec 2026, during the run)

- [x] v1.460 **N23 · Boat House and Tall Boat House go** from the Build menu, with their data ("they don't do anything"; `households.json`: "for its looks: no rule yet"). `data/play.json` places them in a scripted town.

- [x] v1.461 **N9 · A built house keeps its floor height.** ("agree") A new road up the hill behind a row made one house jump up a storey, on a blank wall with stairs that end at the neighbour (`09a` to `09c`). Read: `_floors()` takes the floor from the house's lane; a house by the piazza has none (`path` -1), so
  `lane_y_at()` takes the nearest lane, however high. An approved house keeps the floor it was given (kept with the house, as its door steps are). A new house without a lane of its own takes the ground or the piazza at its door, never a lane behind it. Test: his row, then the road.

- [x] v1.475 **N25 · The stone base under a building on a slope is hidden with the spring rings.** His small mule stable hangs in the air (`25`). Found and seen in his town (v1.457, the cloud): the base is made, 4 m deep, but `services_changed()` puts it in `springs_mi`, the mesh of the blue spring rings, and
  `_apply_layers()` hides that mesh whenever no building tool is chosen (the clean view, v1.282). Everything else in the same `MeshBuilder` goes with it: pads, stall legs, footings over water. Only the rings belong to the layer; the stonework gets a mesh of its own, always drawn, and it casts a shadow. Before and after:
  `docs/mockups/gaps-and-slopes/item-25-missing-stone-base.jpg`. Test: no tool chosen, the base is there.

- [x] v1.461 **N38 · No sea through a piazza that is being built**, nor in the boxes view. Read: `sync_pads()` lists a town site's piazza at once and `_cut_pads()` cuts the ground away for it, while its paving is laid only when the town is founded (quays already wait for theirs). The boxes view hides the paving with the buildings
  (`services_node.visible`). Bare levelled earth until the paving lies; paving stays in the boxes view.

- [x] v1.461 **N10 · The boulder behind the houses at Porto Vecchio goes** (`10`, the one in the red frame; the big cliff on the right stays). "Too restrictive for town planning." Ground there that can be built on.

- [x] v1.461 **N43 · Gorgona's green stone less green** ("looks unnatural"): grey with a breath of green (`stone.json`, `gorgona`). Old beside new.

- [x] v1.486 **N26 · Placed buildings sit at the midpoint of their slope.** ("Yes, add it", to: "at the midpoint, cut into the hill behind and with a stone terrace in front, as in the mock-up".) `item-26-buildings-on-slopes.jpg`. After N25 and KA3.
  - The floor is halfway between the lowest and the highest ground under the building's outline. Now the chapel (`own_base`) takes the ground under its middle and its apron hangs in the air, and the small mule stable (`base_low`) takes the highest corner.
  - Where the hill stands higher it is cut away, with a low stone wall holding it back. Where it is lower, the building stands on a walled stone terrace of the town's own stone. In the mock-up: 0.5 to 0.75 m of paving at the sides and back, 2.9 m in front of the chapel, 1.15 m in front of the stable.
  - Steps from the door's side down to the ground. When the fall in front is too much for them (the stable: about 2 m, straight over the lane), a level way in from the side, where the hill is as high as the floor. People, mules and carriers really go that way.
  - The terrace is ground like any other: the rules' height, walking, plants, cart roads (N20) and the ghost before he clicks all know it, and it needs its room free of lanes, houses and other buildings. On nearly level ground nothing changes. Placed buildings only: no houses, wells, piazzas or harbour pieces. The
    churches and the lime kiln have their own way of sitting on a slope: leave them, unless they look wrong beside the others. No extra price for now (Claude's pick, told to him).

- [x] v1.495 **N14, N15 · One tool that fills the gaps between houses.** `item-14-small-pocket.jpg`, `item-15-larger-gap-from-the-lane.jpg`, `item-15-larger-gap-from-above.jpg`. After N26, which cuts and walls the ground in the same way. It also answers "The gaps left inside a ring of houses", further down.
  - He points at free ground that is shut in by houses, walls, lanes or a piazza; the gap is outlined; he clicks and chooses what fills it, each choice with its picture and price. The tool makes the small terraces, walls and steps by itself, and it can be deleted again.
  - **Small pocket** (up to about 15 m2): pots and a stone bench; fishing gear; a lemon tree and a bench. All three.
  - **Larger gap:** a cobbled court; a lemon garden; a vegetable plot. All three. **The vegetable plot is only for its looks for now** ("just visuals for now"): no new food, nobody works there, nothing is sold. The lemon garden and the court are for looks too (Claude's pick, told to him).
  - **"Informed by surrounding environment or buildings"** (his own words, added to the small pocket's choices). Taken as: what the tool offers first, and the pieces it puts there, follow what stands round the gap, and he can still choose another. By the harbour or fishing houses, nets and pots; by an osteria or a piazza, bench and flower
    pots; by lemon growers or gardens, the lemon tree. Colours, stone and pots follow the houses beside it. The same for the larger gap where it makes sense.
  - Doors, stairs, ways, the kiln's mouth and stalls stay free, and people can walk in from the lane. If he draws plots over a filled gap, it gives way, and the game says so. In the mock-up a pot stands a little inside the house wall and the handcart is in the way by the kiln: do better. Use the game's own plants where there are any.
  - **Not beside the sea** (Adam, 28 Dec, on the first pictures: "These mock-ups are good, but where you've got the vegetable garden going out into the ocean, I dislike. Nothing should appear there, it's too close to the ocean."): ground near the water is no part of a gap, for every filling.

## From: Part O: Adam's feedback on v1.464 (added 28 Dec 2026, 1:20 am)

- [x] v1.479, v1.481, v1.485 **O1 · go · KA3, try 2** ("Mend the faults listed above and do a second try"; "Better, but some issues still found"). Before N5 and N26, which build on it. In pieces, a fresh helper for each (KA3's helpers grew too big).
  - **His new picture** (`ka3-road-over-the-steps-boxes-view.png`, `slot-9-day-75.save`): a lane ends as a thin sheet over the top of a flight of steps, with a dark gap under its edge; small dark slits at the side of the flight and in the cobbles where two pavings meet. Find that spot in the save first.
  - **The four known faults:** a slanting road at a quay ends in two flights turned against each other; the hole of 1 to 2 m in the outer wall round the piazza at Cala dello Spalmatoio; more tufts and flat stones in the earth beside steps, as in his target picture; the slits in the cut hill beside a house (`cut-face-slits-half-done.patch`).
  - Show him try 1 beside try 2, the same views, his new spot among them. Then his feedback: no try 3 without it.

- [x] v1.473 **O2 · go · The olive press is a house, not a building of its own** ("So wrong. For one it's far too big a footprint"; "actually just make it a new house type for now"; "add new assets or procedurally generated elements for this"). **Round 1 only, then his feedback.**
  - Its footprint and shape come from the ordinary house rules, as any plot's. It may go up to 3 storeys, but not outwards. Today it is a fixed building of 12 by 7 m, one storey (`main.gd`, "Press").
  - "Keep the icon where it is under placed buildings, but place one by selecting a house and colouring it in like we do currently." So its button stays among the placed buildings; pressing it starts choosing a house, as the house functions do. `osteria_house` (O1 of v1.215) is a pattern to follow.
  - **Not in the row of house functions:** "house function is currently at max display capacity" (`press-from-above-and-function-row.png`: the row runs off both sides at 1920 wide). Do not add the press to it. How that row is laid out is job O17.
  - It should be known as a press from the lane: for example the stone mill, pressing mats, oil jars, a wide work door where it meets the ground. They stand clear of doors and the lane.
  - Claude's picks, to be told to him: one press still serves 3 grower families, at the same price of 40 coin; the family of the house works the press. The big building is no longer offered. Old saves do not matter.

- [x] v1.500 **O16 · go · The furniture maker** (Adam, 28 Dec, 2:35 am: "you just decide for me for now"; earlier: "a building, like a residential building or house", furniture "consumed maybe only once a month"). After O11. Everything below is Claude's pick: list it in the handover.
  - **A house function, in the smaller menu of O17**, not among the placed buildings (this is how his words of 2:37 and 2:40 am are read; put it in the handover). The olive press stays among the placed buildings, as he said.
  - **Families from level 3 up want it** (confirmed by him, 2:37 am: "let's try it with level 3 houses"): one piece a month, that is every 4 sunrises. Levels 1 and 2 do not ask for it. A family without it does not fall a level and does not go hungry: it pays a little less rent, and it does not move up to level 4 until it has had a piece.
  - One piece takes 2 wood from the town's stock, carried live. One family makes 3 pieces a sunrise, enough for 12 families. It keeps, and the maker rests at the town's limit. Families fetch it at the maker's door, so no new stall is needed. Surplus goes by boat or to the trading ship, at 3 coins (tune with the scripted game).
  - **Nothing stands outside it** (his word, 2:37 am: "I don't want to see planks, workbench, or finished chairs outside"). The house looks as it did; only its function's colour and icon show what it is, as with the others.

## From: Part S: from the talk on Foundation and Manor Lords (Adam, 28 Dec 2026, 10:39 am: "Love all your other points! Approved")

- [x] v1.507 **FS1 · go · The ground round a placed building is filled with things that suit it** (his words: placed buildings, "unlike procedurally generated buildings that fill the space", always have space round them). With N14 and N15, which fill the gaps between houses: one tool and one set of rules if that is simplest.
  1. When placed, a building sits tight against its lane, quay or neighbour where it can, so that less ground is left over. It must still be free to stand elsewhere.
  2. The ground left between it and a lane, house, quay or piazza near by is paved or walled to suit. Use N26's terraces; do not make a second system. Open country is not filled.
  3. Things stand on it. Store house: crates, barrels, sacks, a handcart. Church and chapel: a low dry-stone wall, a stone bench, a cypress. Mule stable and cart shed: a trough, hay, a cart. Others: Claude's pick, from models the game has.
  - Doors, walking ways, carriers' stops and lanes stay clear. No pot plants on a piazza. When something is built there later, the things make room by themselves.
  - Speed: they fade with distance and are drawn in groups. First version, publish, then he judges it. His example: a store house near the docks in his own save.

## From: Part W: from the next run sheet, what is clear enough to build (Adam, 28 Dec 2026, 10:54 pm)

- [x] v1.516 **PL1 · go · Easier placing of buildings (PLACE).** All three: choose the level while placing, with the full price and the real size; right-click a button in the Build menu to visit those buildings in this town, one after another; thin green arrows to the others of the same kind (this town, the nearest five). The store house has levels too once SH1 is out.

## From: Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

- [x] v1.574 **COT2 · go · Cottages stop at level 2, and seeing how far water reaches.** "Cottages stop at level 2 yes. They can only be built in areas where the spring doesn't reach." So always, also when a well comes near later. "i want a way to see when selecting plot tool the areas that are outside well area, maybe making these grey or with horizontal lines through them. Want an alternate view with cisterns: green areas where they can be placed and where a too far from the market." Two views on the ground: with the Plots tool, what no well reaches; with the cistern in hand, green where one can stand and another look where it is too far from the market. Looks: version 1, then he judges.

- [x] v1.580 **YARD1 · ready to join (project chat, 30 Dec, 12:30 pm) · Three placed buildings on a plot of four corners.** "id like a version of some placed buildings to test doing in 4 corner plot version. Choose 3 please and make those for me to try. Include the cistern fed cottages into one of those. These plots could be built exactly like manor lords, with size affecting what gets into the plot (no 2nd house though like ml, just decorations)". Chosen: the chapel with a forecourt and garden, the store house with a working yard, and a country cottage with its own cistern and kitchen garden. The way they are placed today stays beside it.
  - **Branch `chat/four-corners`**, v1.576 merged into it, `VERSION` not touched. Join it like any helper's work: check, publish, tick. He is waiting to try it. What it is, how it is made, every check with its result, and what is weak: `claude/yard1-notes.md`. Pictures: `docs/progress/yard1-2026-12-30/`.
  - **Checked in the cloud, all passed:** its own script `godot/tests/qa/own_plots.gd`, saved and loaded again, `redraw_check.sh` on a town with these plots, the stories (14 of 14), `gaps.gd`, `ground.gd`, the 23 rule tests round it, the fresh start (at v1.575). **Not run:** all rule tests at once, and nothing on his PC.
  - **After joining, on his PC:** `own_plots.gd --qasave=late --clicks` (what a click costs with a plot and without one), and one look at each of the three by day.
  - **It also mends a fault of today's game** (`live_view.gd`): a store house taken away while goods are on their way to it gave a script error in every picture, and carriers were not drawn.
  - **Picks, for the handover:** which three; "building only" is what is picked at first; a plot costs a little coin and stone for each m2, and half of it comes back; the cottage only where no well reaches, its cistern for that home alone, level 2 at most; all in the plot is for looks. The other placed buildings follow, or not, when he has tried these.
  - **For him to look at:** Build, then chapel, store house or cistern, then the right one of the two pictures over the bar, then four clicks.

- [x] v1.584 **SHR1 · ready to join (project chat, 30 Dec) · The roadside shrine lighter, and two more to choose from.** "update and optimise shrine. Look at Wikimedia commons and create 2 altnate versions, so player can pick which one they want. Allowed 1 version, then handover for comment. I'll then get Gemini to optimise and handback". It grows on the branch `chat/shrines`. Adam, 11:44 am, on the first version: "The first version of the 3 shrines are all approved and okay to be put into the ground".
  - **Join the branch `chat/shrines` now, before the looks jobs:** it was brought up to v1.580, two small joins by hand in `field_placing.gd` and `place_help.gd`. No VERSION and no `godot/README.md` section yet: those are yours.
  - **What he gets:** with a shrine in hand, three small pictures in place of levels (click, or keys 1 to 3), all at the old price. Saved as `look`, never as `level`. Shrines that stand already become the lighter stone one: 20,584 triangles to 1,066, 18 draw pieces to 1. A small rubble footing in place of the white slab.
  - **Checked:** `place_help.gd --parts=LOOKS` (real clicks, paid once, saved and loaded) on v1.580. On v1.575: `fresh_start.sh` PASS, `redraw_check.sh` 36 changes and 0 faults, all rule tests (two of them mended after). On v1.580 ten rule tests near it; **the rest were not run again there.** Not timed on his PC, not seen in the PC renderer inside a town.
  - More: the end of `tools/kit/props/SHRINES.md`. Pictures: `docs/progress/shrines-2026-12-30/`.
