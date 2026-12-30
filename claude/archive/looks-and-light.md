# Finished jobs: Looks, light, plants and feasts

Taken word for word out of `claude/plots-checks-and-cliffs-plan.md` on 30 December 2026 (ARCH1; Adam: "YES! move finished jobs to archive"). Nothing here is to be built. The list of all of them: `README.md` in this folder.

## From: Part K: Adam's answers to v1.441 (added 26 Dec, after the run had ended)

- [x] v1.442 **K2a · Small ones he ticked**: a pause also stops cloud shadows, plants, smoke and lamps; cloud shadows stronger; his words for the coin's sums; the fade ashore about one second.

## From: Part N: Adam's feedback on v1.455 (added 27 Dec 2026, during the run)

- [x] v1.472 **N41 · The night sky** (`41b` is the target: the sky only). Now `sky.gdshader` draws stars as square cells, few and large. Small round stars of many sizes and slightly different colours, a Milky Way with dark lanes, a little twinkle, fading at the horizon and in the evening and morning light, turning slowly with the night, behind the
  clouds. Not so bright that the town's windows lose. All of it in the sky's shader or one picture made by us; time it.

## From: Part T: graphics settings, and better plants and objects (Adam, 28 Dec 2026, about 5 pm)

- [x] v1.499, v1.504 **AS1 · go · Better plants and objects.** After N14 with N15 is out (same files). His pictures: private repo, `briefs/better-assets-2026-12-28/` (Gemini's redrawing of our own 40 pieces: the look to aim for, not to be copied into the public repo).
  1. **Order:** potted flowers and vegetables, then the pots' clay, then wood, wicker and iron, then the green bench and the table with chairs (older shape). Those that look right already (stone bench, barrel, lemon basket, fish crate, rope, lemon tree) stay.
  2. **How:** leaves and petals as cut-out pictures on simple shapes, as the lemon tree has; surfaces painted here or from free (CC0) photos already in the project. Wood somewhat lighter and more bleached by the sun than in Gemini's pictures. The cactus of pot group C has pads that hang in the air: mend.
  3. **No heavier than today:** each piece at most as many triangles as now, few materials, timed old against new; then on his PC.
  4. The same pieces stand at houses, yards and stalls: look at those too. First version that works, publish, go on (looks rule). A sheet old beside new on white, and pictures in the town.

## From: Part U: the stone pine (Adam, 28 Dec 2026, 10:35 pm)

- [x] v1.509 **TREE1 · go · The stone pine with real needles. ONE ROUND FIRST** (his words: "rather than doing 2 or 3 rounds, just do 1 round and then move on"). Make it, publish it, go on with the next job. **A second and third round only at the end of the list: see "Second and third rounds" in Part V.**
  1. **His needles:** private repo `Rio-reference`, branch `main`, `briefs/stone-pine-2026-12-28/` (read its `README.md`). He made the sheet for the game: the pieces cut out of it may go into this public repo, the whole sheet not.
  2. **Keep today's shape and trunk.** Only the needles change, and the light and dark in the crown: dark hollows between the clumps, a few thin places, small differences in green. The remade pine of 22 Dec was turned down as a downgrade, because its crown was heavy and solid.
  3. Cut out cleanly: the needle edges carry a slight purple tint from the background; make them green. The broad clumps of row 2 carry the crown, the tips of row 1 its edge; the brown sprig only here and there.
  4. **Three versions of the tree,** so that a wood does not repeat. The number of trees and where they stand stay as they are. The olive, cypress, fig, carob and lemon are not touched.
  5. Godot's own simplifying strips leaves off (see `tools/kit/props/TREES.md`): look at the tree from far off too, for bare or white crowns.
  6. **Speed:** no more triangles than today's pine (10,127), time old against new in a view full of pines, and add it to the next test on his PC.
  7. A Test tools switch, old and new. Pictures old beside new: his usual height, close by, far off. If the new one is plainly worse than today's, leave the switch on the old one and say so in the handover.
  - **When:** beside the others when it is safe, but SH1 with UI4 and FPS1 have the first claim. Before S2.

## From: Part V: closer to Manor Lords and his target picture (Adam, 28 Dec 2026, 10:36 pm)

- [x] v1.511 **LOOK1 · go · Light sliders, so that he sets the light himself (NUDGE).** About six, in Test tools, working at once in his own town: how strong the sun is, how warm it is, how dark the shade is, how blue the shade is, how strong the colours are, how hazy it is. One key for old and new. "Keep this" writes his numbers down with a picture and packs them as FR1 does. Noon only at first. Nothing he sees changes until he moves a slider.

- [x] v1.536 **LOOK4 · go · Four more light sliders, and a light of its own for morning and late afternoon** (Adam, 29 Dec 2026, 8:20 am: "Yep, agree. Build that in, please."). On top of LOOK1: the same panel, F2, "Keep this" and `light_set.gd`, not a second system. His aim: "to get the absolute most beautiful and impressive graphics we possibly can."
  1. **Sun height.** Lower = longer shadows, higher = shorter. It moves only where the sun stands, never the game's clock. Everything that follows the sun goes with it (shadows, cloud shadows, the glint on the sea, the sky's disc). How much a slider set counts still follows the hour, not the lowered sun, or the sliders would switch themselves off. Stop the slider before shadows break up or run past the reach they are drawn to.
  2. **Contrast.** Today it is fixed at 1.04 (`_apply_lighting`). Keep the ends mild: at neither end may the shade go solid black or pale walls solid white.
  3. **Brightness.** The exposure (`tonemap_exposure`), beside contrast, because moving one usually asks for the other.
  4. **Corner shade.** How strong the soft dark under eaves and at the foot of walls is (`corner_full`). It still fades out as the camera goes up, and stays off where Menu, Graphics has it off. Say so in its tip.
  5. **Three sets: morning, noon, late afternoon,** each with all ten sliders. Three small picture buttons where "12:00" is now: a click holds the sun at that hour and shows that set. In play the light glides from one set to the next, without a jump. Night stays as it is. A small button copies the set shown to the other two.
  - What he has already set in LOOK1 (`user://light.json`) becomes his noon set and is not lost. "Keep this" packs all three sets, with pictures of each, old and new.
  - With every slider at 0 the picture is exactly as today, at every hour. Pictures and icons first, one short word each; the panel must fit at 1280x720 and leave the town in view.
  - **Not in this job:** separate colour strength for sea, plants, roofs and walls (a bigger job; he has not said go), glow, sharpening.
  - **Speed:** the four use work the game does already, so next to nothing is expected. Time it, the low sun above all (longer shadows), and add it to the next test on his PC.
  - **When:** beside the jobs in hand where it is safe. Nothing in hand is stopped for it. One version, then he judges.

## From: Part W: from the next run sheet, what is clear enough to build (Adam, 28 Dec 2026, 10:54 pm)

- [x] v1.524 **LEAF1 · added by the run · Trees keep their leaves from far off.** From high up, at As now and lower levels, Godot's simpler copies strip leaves: the cypresses lose their foot. The new stone pine's cure for the other trees.

- [x] not in the game **TREE1b · second round of TREE1** (Adam: "a second or third round" at the end; nothing else is left to start).

## From: Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

- [x] v1.539 **EDGE1 · added by the run, part of HI1 · The softest shadow edges for less, with the same picture.** His PC showed that Godot 4.8 loses 4 to 6 ms a picture there. 16 looks a dot in place of 32, the edge as wide as before.

- [x] v1.555 **PAIR1 · added by the run, plain faults that DAY1 showed · Two people in one place, and the small jumps of the camera.** A boat's man and child stand in one another at the boat for about 4 seconds (`haul_day.gd`: 396 faults in `late`), `step_ashore.gd` reports 1, and the camera of DAY1 jumps up to 0.7 m at tight corners. Mend them without changing who walks when, or any number in the game. Paths that cut through a house: only find out why and what a mend would change.

- [x] v1.556 **BAKE1 · go (Adam, 29 Dec: "Sounds good"), after the mend for the hang at closing · The steepness of the bare hills comes with the game.** Adam's thought: why work it out for four islands when he looks at one? The hills never change, so nobody's PC needs to work it out: made once by a tool, stored as files in `godot/data/islands/`, read when a town opens. The same to the last bit as the sums give now. A test fails when an island's ground or the numbers in `cart_roads.json` change and the files were not made again. **His question, to be a test: a terrace changes the ground.** What is built is worked in over the stored hills, only round it, as today: build, change the height, take away, save and load; the colours and what a cart road may do equal a fresh working-out of the whole island each time. Time the reading first; if it is not clearly better than the sums, build his idea instead: only the island in view, the next one when the camera goes there.

- [x] v1.559 **LIGHT1 · go, first of the open jobs · The light, set from Adam's target picture.** Adam, 30 Dec, 12:30 am, in the project chat, about the light: "If you find something of benefit, I approve you adding this to the code run as a priority job, placing it before other less important jobs on the run list." **Only numbers change, so it costs the graphics card nothing.** Found and looked at in the real game (v1.551, his slot 8 town, in the cloud). Read `docs/mockups/light-map/README.md` first; the pictures are private: `Rio-reference`, `briefs/light-2026-12-30/`.
  - **Why:** the shade still has a violet veil, though the art guide says "not blue". In Porto Vecchio three quarters of the piazza lie in shade at noon and all of it from 14:30, so the shade is most of what he sees there.
  - **`godot/data/light.json`, `own`.** Morning: sun 47, warm 3, shade 62, blue -64, colour -25, contrast -11, bright -15. Noon: sun 10, blue -64, colour -10, contrast 5. Everything else 0. The morning's come from a program that compared the game with `look-target-v4` (real game, 4.2 before, 2.5 after, 0 = the same spread of colours). The noon ones only take the veil out.
  - **Late: not tried.** By then the hill shades all of Porto Vecchio. Start from the morning's numbers and judge them in a town that still has sun at 16:40.
  - **Do not give noon the morning's dark shade:** the piazza goes gloomy. Look at 9:00 to 11:00, where one set glides into the other.
  - **Check, old beside new, from his usual height and close by:** the other islands and their stone, the sea, a cloud over the town, High and As now, and that nothing changes once the lamps are lit.
  - **If he has kept numbers of his own by then ("Keep this"), his count, not these.** `LightSet.read()` forgets his sliders when `own` changes: tell him so in the handover.
  - The old light stays one click away in Test tools ("Light: before 30 December"), because F2 will compare with the new one. One round, publish, then his feedback.

- [x] v1.578, v1.597 **LIGHT2 · go, but time it first · A map of light: shade that knows where it is.** The same approval. Today the light in the shade is the same at every spot, so a narrow lane gets as much as the open quay, and no slider can suit both. The map holds, for points a metre apart round a town, how much sky is seen from there and how much sunlight comes back from the ground and walls close by. How it was worked out, and the traps: the same README. After LIGHT1.
  - **Step 1 is only a timing, on his PC, at High:** the main surfaces read such a map (made-up numbers will do) and the dark corners are off, against High as it is, in turns, in `late` and town270, from close by and his usual height. The dark corners cost 8.5 to 12.5 ms there (FPS1). **Go on only if this is faster than High now.** If not, stop, write the numbers down and tick the box as "not worth it". If his PC is not on, get the test ready and go on with other jobs.
  - **Step 1 is done, 30 Dec (his PC, tests 071 and 072): faster, so step 2 is a go.** With the map and without the dark corners High takes 2.4 ms less from his usual height and 3.0 close by in `late`, 3.5 and 2.8 in town270 (in a pause; the same at 1x), far beyond the noise. The map itself costs 0.2 to 1.4 ms.
  - **Step 2, if it is faster:** the map for real. Worked out in small pieces while the game runs, again only round what was built, and for the sunlight part when the sun has moved; no stop he can feel. Night, lamps and the sea stay as they are.
  - **Behind a switch, old and new, off until he has seen it.** First version, pictures old beside new (a lane, the piazza at noon, the quay), then his feedback. Three tries at most.
  - It belongs with offer A of HI1: if it works, the dark corners can go at High without the walls losing their depth.

- [x] v1.561 **FEAST1 · go · The feast of the patron saint (Claude's passion project).** One evening a year: lanterns along the harbour, the bell, boats out with lights, and people come down to the water. No reward and no points, no number in the game changes.

- [x] v1.572, v1.588 **FEAST2 · go, up to 4 rounds · The feast, further (Claude's passion project).** "Love the feast! You should be proud! If you'd like, please work on this for up to 4 more rounds. It looks beautiful". Claude chooses what; `claude/the-feast.md`, "What could be better", is the start. No number in the game changes.

- [x] v1.567 **LIGHT3 · go, two rounds · Refinements of the light.** "2 more runs sand refinements on light approved" (read as: two more rounds and refinements on the light). After LIGHT1, only numbers and what costs the card nothing: the greyer sea in the morning, a town in the hill's shade early in the day, the late hours. LIGHT2 keeps its own rule: only if his PC shows it is faster.
