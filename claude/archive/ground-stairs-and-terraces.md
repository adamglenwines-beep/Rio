# Finished jobs: Ground, stairs, ramps and terraces

Taken word for word out of `claude/plots-checks-and-cliffs-plan.md` on 30 December 2026 (ARCH1; Adam: "YES! move finished jobs to archive"). Nothing here is to be built. The list of all of them: `README.md` in this folder.

## From: Part K: Adam's answers to v1.441 (added 26 Dec, after the run had ended)

- [x] v1.444 **K2c · Terrace walls**: the new look a little weaker and more blended into the hill.

- [x] v1.453, v1.458, v1.459 **K7 · Terraces built by the player, first job** ("Draw one wall at a time. The walls are all standard height, so it will level out uphill from the wall to that standard height and make things above it just flat. It could be for
  vines, lemons, olives ... even ... houses"; "the map would start empty without any terraces"). A terrace icon, contour lines over the ground, one wall drawn at a time. **Fertility is a later, separate job.**

## From: Part N: Adam's feedback on v1.455 (added 27 Dec 2026, during the run)

- [x] v1.462 **N20 · Cart roads read the ground as it is shown now.** ("Cart road would read terrain after terrace, or what's now displayed rather than what previously existed.") Read: `CartRoads.map()` works on `Island.isles[i].h`, the island as it was made, so a flat that he built is still judged as the old slope.
  Terraces he builds and pulls down, piazzas, and anything else that changes the drawn ground must count: the check, the green, amber and red shading, the reason given, and the road's own height. Worked out again only round what changed. A terrace under a cart road cannot be pulled down, as with a house. Test: a slope that is refused, a
  terrace on it, the same line allowed. It belongs beside K7.

- [x] v1.462 **N17 · Terraces are built stone by stone, and may be begun before the stone is there**, as quays are (W1, K4). With or straight after K7.

- [x] v1.490 **N5 · Stairs you place yourself**, a button in Logistics (`05`). He clicks the edge of raised ground: piazza, quay, terrace, road. The flight shows before he clicks, says its price and why when it does not fit; it can become a ramp (R1) and be deleted. The goods arrows and everybody's ways use it at once. **After KA3**, which decides how such edges
  join. **"Please give your best of 4 attempts"**: his word for this one job, over the rule of three.

- [x] v1.492 **N5b · go · Everybody takes the shortest suitable trip, placed stairs included** (Adam, 28 Dec: "people should actually walk on placed stairs", then: "No, PPL should only take stairs if it gives them a shorter trip. They should always try to find the shortest suitable trip. **This is a rule for all pathfinding**"). So no preference for stairs. The job: find walkers for whom a placed flight is the shorter suitable trip and who do not take it, and mend that.

- [x] v1.493 **N5c · go · The stop after placing stairs or a ramp, two ways side by side** (Adam, 28 Dec: "Try showing stairs at once and spreading load as you propose and also try the same with C++. This will give us a good comparison and direction"). About half a second today, a ramp up to 1 s.
  - **Way 1:** the stairs show at once; the rest of the work is spread over the next pictures (as v1.487). Same results. It may be published when it works.
  - **Way 2:** the finding of ways once more in C++ on a side branch, same results, timed beside way 1 and beside both together. **A trial: it goes into no version before he has seen the numbers and said yes.** It is the first part of O15's C++ test.
  - For him: one small table with the four (today, spread, C++, both) and what it tells about C++ for the rest of the game.
  - **Measured for this already** (chat, 28 Dec; facts only, no change to the job): `claude/next-run-sheet.md`, the table "What Claude measured" under STEPS. In short: `refresh(false, true)`, as terraces use, halved the usual stop (95 to 46 ms); the very first click after loading was the worst (545 ms), cause not known; the fountain and the cart shed are drawn again for nothing. The rest of that file is still not to be built. The timing script itself: `claude/stairs-click-timing.gd.txt` (how to use it is at its top).

## From: Part V: closer to Manor Lords and his target picture (Adam, 28 Dec 2026, 10:36 pm)

- [x] v1.512 **LOOK2 · go · The ground shows use (GROUND).** Worn earth at doors and along busy ways; plants in groups with bare ground between them. On top of N14, N15 and FS1, not a second system. Doors, lanes and carriers' stops stay clear; no pot plants on a piazza. The bare hills stay as they are (he said they are good). A switch, old and new.

- [x] v1.517 **LOOK3 · go · Calmer piazza stones (PATTERNS).** Smaller, and closer to each other in colour. A switch, old and new. **Leave the green stone houses alone:** on the last check sheet he called Gorgona's stone good.

## From: Part W: from the next run sheet, what is clear enough to build (Adam, 28 Dec 2026, 10:54 pm)

- [x] v1.521 **ST1 · go · Stairs and ramps are built stone by stone (STEPS).** One minute at 1x in the game's time, whatever the length (his number). Pegs and rope first; people use them when the last stone lies; the town's work spread over many pictures, so that no stop comes at the end. "Steps into a ramp" the same way. N5c has made the click quick already: do not lose that.

- [x] not in the game: hardly seen from his usual height **LOOK23C · third and last round of LOOK2 and LOOK3** (Adam: "a second or third round" at the end). A little less brown in the shade of a piazza; low grass tufts at the edge of trodden earth. Goes out only if it is better from his usual height and no slower.

- [x] v1.523 **LOOK2b · second round of LOOK2** (the same).

- [x] v1.525 **LOOK3b · second round of LOOK3** (the same rule as TREE1b and LOOK2b).

## From: Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

- [x] v1.537 **TH1 · go · The height of a terrace is his to choose.** His idea: "you draw the length and then click on a couple of different height options to see what they would look like, and then when you're happy, click to build the same icon that we use to build the plots. Later on, if you click the terrace icon, there could be an increase or decrease icon in that ... click on the terrace, and it would go back to the planning mode for that terrace."
  - **New terrace:** he draws the length as now; it stays on the hill as a plan, nothing built or paid. Small height buttons beside it: 1.6, 2.4 (the normal one, chosen at first) and 3.2 m. A click shows the plan at that height with its price and how much flat ground it gives. The build icon of the plots builds it; Esc or its cross drops it.
  - **One that stands:** terrace icon, then the new increase or decrease icon, then a click on the terrace: a plan again, in which he picks the height and clicks build. The old one stays and works until then.
  - A height that does not fit is grey, with the reason (rock, a lane, a house, another terrace: a higher wall below may not reach the one above). Higher costs only the stone more; lower gives back what pulling down gives back, for the part that goes. Plants that still fit stay; he is told before he builds if any would go. With a house or a cart road on it: no change, as it cannot be pulled down.

- [x] v1.538 **ST2 · go · Stairs he shapes, first part.** Small buttons beside the green stairs while placing, and again when he clicks stairs that stand (taking them away gets a button of its own there): **straight, left, right**; **a landing with a turn** (L and U); **width** narrow, normal, grand; **sides** open, low stone wall, iron rail. They stay stairs. His reason: "not necessarily for mechanics, partly so, but more so for looks, so once again people can really change the appearance of their town."

- [x] v1.545 **ST3 · go · Spiral stone stairs.** Little ground, slower, on foot only; people really walk round the curve. After ST2, with its buttons. (29 Dec, by the run: the steepness of ST4 is built with it, by the same helper; dressing and the arch are built beside it.)

- [x] v1.541 and v1.545 **ST4 · go · Stairs he shapes, second part.** Steepness (steep, normal, gentle: less ground against easier to climb); dressing (flower pots, a lamp, a small shrine on a landing), never in anybody's way; an arch over the stairs. After ST2.
  - **Target for the arch (Adam, 29 Dec, 8:09 am): the archway in Alassio, a watercolour of about 1860.** His words: "The archway nails something that I've been thinking about".
    Picture: https://commons.wikimedia.org/wiki/Special:FilePath/DV307_no.60_Alassio,_Italy_March_1860.png · its page: https://commons.wikimedia.org/wiki/File:DV307_no.60_Alassio,_Italy_March_1860.png (Frances Elizabeth Wynne, CC0).
    Look at it before you draw anything. What it shows (Claude's reading): a wide round arch in a thick wall of rough brown stone and brick, with a ring of flat stones or bricks set on edge round the opening; both ends run straight into
    the walls beside it, so that it looks grown into the houses and not put there; a second, lower arch further down the lane; and through both a view of the sea.
    The picture has a flat lane, not stairs: take the look of the arch from it. This is about ST4's arch over the stairs. The archway between houses under "To talk over with Adam later" stays there until he says so.
  - **For all stairs:** built stone by stone in one minute (ST1), Ctrl+Z, saving, New game, "Steps into a ramp" where it still makes sense. People take the shortest suitable trip, whatever is prettier (his rule); carts never over steps. If nobody will use them, say so before he builds only where that is sure.

- [x] v1.544 **GROUND5 · added by the run, part of HI1 · The ground for less, with the same picture.** After the sea it is the dearest surface: 4 ms at the usual height, 7.5 to 8.4 close by (SURF1). And: after a big town is loaded, something keeps the processor busy for a while (65 ms a picture in the made town of 271 families, later 47): find it.

- [x] v1.568 **CT1 · go · Ground with the shape of a real Cinque Terre town.** "Copy cinque terre town topography". Read as: a piece of land to build on, with the real lie of the land of one of the five towns, taken from free height data. The run's choice: it comes beside the islands that are there, and none of them changes. Version 1, then he judges.
