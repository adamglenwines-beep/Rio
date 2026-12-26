# Handoff: the plots, checks and cliffs run (23 to DATE)

Brief: `claude/plots-checks-and-cliffs-plan.md`. SUMMARY_OF_BOXES
**On your PC:** pull `godot-v1` in GitHub Desktop, open `godot/project.godot` in Godot, press F5. The label should say
**LASTVERSION**. The first start is slow, as Godot brings in new models and pictures.

All timings below are from the cloud machine, which has no graphics card. They show old against new, **not** what your PC will do.

## Look at these first
1. **Your crossing at Porto Vecchio.** Draw the two lanes of your purple-line picture and a plot shape round them, and tick it. The backs of the rows
   stand on one line and the corner is one house. ([your picture beside the game](../docs/progress/plots-checks-cliffs/b4-adams-ground.jpg))
2. **Undo in the Plots tool.** Approve a few houses, let families move in, press Ctrl+Z: nobody loses their home. Then raise more, undo, redo.
3. **A quay, curved, and nearly anywhere (v1.379).** Build menu, Harbour, Quay. Click along the water; the line bends through your clicks; Enter or a right-click builds it. The buttons
   Curved and Straight, or V, choose how the next stretch runs. A sharp turn stays a corner. Your first click may be anywhere near the shore, up on the beach or out on the water: it goes to the
   nearest place that will do. To go out over the water, click at the shore, out on the water (16 m at most now), along, and back to the shore.
   ([curved, before and after](../docs/progress/plots-checks-cliffs/d3-quays-before-after.jpg), [further back and further out](../docs/progress/plots-checks-cliffs/g7-quays.jpg))
1. **The terrace walls (v1.367). You wanted to judge these by playing.** Stand above Cala, where the terraces are: once close by (about 25 m), once from about 150 m, at midday and again in the evening (Test tools has the hour).
   ([before beside now](../docs/progress/plots-checks-cliffs/d2-terrace-walls.jpg), [beside the new cliffs](../docs/progress/plots-checks-cliffs/d2-with-the-new-cliffs.jpg)). Question 1 below: do they stay?
4. **The west cliff** and the coast by Cala, wide and close (v1.366, you approved it from the picture). ([before beside now](../docs/progress/plots-checks-cliffs/cliffs-try4-before-after.jpg))
5. **The breakwater** at both ends, and people on a piazza's steps. PICS
6. **The fishing boats** in the morning: GOZZO_AND_NET

## What was done
| version | chunk | what | switch |
|---|---|---|---|
| v1.340 | A1 | Ctrl+Z keeps homes with families in them | none |
| v1.341 | A2 | a house always takes its new trade colour | none |
| v1.342 | A3 | New game starts clean | none |
| tools | A4 | tests that crash, hang or say nothing now count as failed; the game no longer crashes as it closes | none |
| tools | A5 | the picture check looks at houses too | none |
| v1.343 | A6 | the same houses whichever way a lane is drawn | none |
| v1.344 | A7 | added pieces and paving stay after approval | none |
| v1.345 | A8 | three plot faults | none |
| v1.346 | A9 | small things in the Plots tool | none |
| v1.347 | B1 | row ends take in the scraps | Tidier rows; `--oldrows` |
| v1.348 | E1 | half-drawn things go away with a new tool | none |
| v1.349 | B2 | corner houses that fill the point | Tidier rows |
| v1.350 | B3 | lanes that come together end in paving | Tidier rows |
| v1.351 | B4 | rows share one straight back | Tidier rows |
| v1.352 | B5 | small loops keep their ring | Tidier rows |
| report | F4 | [the list of old switches](../docs/reports/old-switches.md): 127 of 224 can go, one group at a time | none |
| v1.353 | F1 | everything on foot asks one map; five Test tools buttons say what is on | none |
| v1.354 | C1 | the scripted game plays your way; a pause no longer starts the wait for the next family again | none |
| v1.355 | G2 | no pot plants on piazzas | none |
| v1.356 | G3 | the well goes up and down with its piazza: you were right, it was buried | none |
| v1.357 | D3, G6 | quays straight or curved, and a little out over the water | none |
| v1.358 | G1 | people, mules and the follow camera go up and down a piazza's steps, tread by tread | none |
| v1.359 | F2 | the tests moved out of the game's biggest file into 14 files of their own (`godot/tests/play/`); nothing new to see | none |
| v1.360 | E2 | people on foot carry what they carry: buckets, crates of fish, sacks, wood on the shoulder, baskets | none; `"on": false` in `godot/data/hand_loads.json` |
| v1.361 | G3 again | "Enlarge the piazza" no longer leaves the hill lying over the paving; a piazza by the shore stops 1.3 m over the sea | none; `above_sea` in `godot/data/levelling.json` |
| v1.362 | E3 | boats keep out of each other's way: 20 overlaps a day in the late save, now 4 | `--oldways`; `"on": false` in `godot/data/sea_traffic.json` |
| v1.363 | G4 | the breakwater's rocks close all the way round its outer end; a wall with a corner no longer shoots a brown beam over the sea | none |
| v1.364 | G5 | the breakwater's land end comes down in a slope to the lane, the ground or the quay; carts can drive on it; it can start from a quay | none |
| v1.365 | G5 again | a breakwater from a quay has its rocks to the sea, may start anywhere along the quay, and a click opens the thing you clicked on | none |
| v1.366 | D1 | the sea cliffs are solid rock: leaning slabs, long cracks, bushes at the edge, on all four islands (approved by you, 24 Dec) | `--blockcliffs` (the rock of v1.339) |
| v1.367 | D2 | terrace walls you notice: paler, thicker, a heavy top row, shade at the foot. **For you to judge** | roll back this version |
| v1.368 | H1 | the new gozzo, rowed by a man with a child in the stern; each boat has its own hours and is home in the second its fish lands | "New gozzo" in Test tools; `--oldgozzo` |
| v1.369 to v1.372 | F3 | the game's biggest file is five files now, moved word for word; nothing new to see | none |
| v1.373 | S1, group K | start words that did nothing are gone | none |
| v1.374 | S1, group J | fourteen rules that could only be switched off in a data file: the rules stay, the off-switches went | none |
| v1.375 | A10 | starting a breakwall no longer stops the game with an error | none |
| v1.376 | D6, A10 again | the long strip of roof tiles across the town is gone; no roof reaches further than 1.2 m past its house | none; `corner_reach` in `godot/data/roofs.json` |
| v1.377 | D8 | your deeper, less blue shade by day | Test tools, "Shade": "softer (v1.282)" is the way back |
| v1.378 | D7 | honey stone under houses of every level, and on their outside stairs ([before beside now](../docs/progress/plots-checks-cliffs/d7-honey-stone.jpg)) | none; numbers in `godot/data/level1_look.json` |
| v1.379 | G7 | a quay can be drawn at 215 of 222 places along the shores (it was 124): up on the beach, further out, in deeper water ([before beside now](../docs/progress/plots-checks-cliffs/g7-quays.jpg)) | none; the limits are in `godot/data/quay.json` |
| v1.380 | S1, group I | old haze, "no colour grade", "no soft dark edges" and the darker steps of shade are gone; the Shade button keeps its two steps | none |
| v1.381 | D4, D5 | nothing hangs in the air by the cliffs any more, no cross-hatch on the cut banks ([before beside now](../docs/progress/plots-checks-cliffs/d4-floating.jpg)); no log pile in front of a woodcutter's house | none |
| v1.382 | U2 | no palm grows up through a beached boat ([before beside now](../docs/progress/plots-checks-cliffs/u2-palm-and-boat.jpg)) | none |
| v1.383 | U3 | the lamps by the doors light the lane and the wall at night ([before beside now](../docs/progress/plots-checks-cliffs/u3-door-lamps.jpg)); the three other islands' cliffs no longer glow at night | none in Test tools; `--nodoorlights`; numbers in `godot/data/door_lamps.json` |
| v1.384 | S1, group E | the first house card, the old top bar and the old build bar can no longer be brought back; today's stay exactly as they were | none |
| v1.385 | S1, group B | old ways of paving and old stalls can no longer be brought back | none |
| v1.386 | S1, group D | the harbour and the boats as they were before v1.181 can no longer be brought back | none |
| v1.387 | S1, group G | the sea's first looks can no longer be brought back; today's sea is the same dot for dot | none |
| v1.388 | S1, group C | old rules for lanes, piazzas and where houses go can no longer be brought back | none |
| v1.389 | S1, group F | nineteen earlier looks of houses, yards, roofs and piazza stone can no longer be brought back | none |
| v1.390 | S1, group A | people as blocks, the first mule and cart, older poor houses and older moorings can no longer be brought back | none |
| v1.391 | S1, group H | earlier looks of ground, hills and plants can no longer be brought back. That was the last of the eleven groups; [the report](../docs/reports/old-switches.md) says what went, what stayed and why | none |
| v1.392 | U1 | **pause, 1x, 5x and 10x on the screen**, beside the clock; Space stops the game and sets it going again. The town is the same after the same days at any speed ([the buttons](../docs/progress/plots-checks-cliffs/u1-speed-buttons.jpg)) | none; the speeds are in `godot/data/play.json` |
| v1.393 | W1 | **a quay, pier or breakwall can be begun before the stone is there**: stakes and a rope mark it, and what the town can spare is carried there each day until it stands ([begun short](../docs/progress/plots-checks-cliffs/w1-started-short.jpg)) | a town short of stone can keep one waiting a long time, because houses come first; it grows in ten steps |
| v1.394 | P1 | **boats' crews step out on to the pier, dock, quay or ramp they are tied up beside, and nobody wades through the sea.** Piers and docks are part of the walking map. Counted over a day of the late town: 16 people in deep water and 71 through a railing before, none now ([where they walk](../docs/progress/plots-checks-cliffs/p1-from-the-boat.jpg)) | a new game goes a little differently from the day its first dock stands; a boat at a pier may still sail while its crew carries |
| v1.395 | R1 | **Logistics: a click on public steps makes them a ramp carts can use** (button Logistics or key J), a click on the ramp gives the steps back ([before and now](../docs/progress/plots-checks-cliffs/r1-ramps.jpg)). 1 in 5 where there is room, never steeper than 1 in 4, else the game says why not. On your late save there are 3 flights: 1 can become a ramp, 1 lane is too steep, 1 leads to open ground. On quays tried along the shore: 28 flights of quay steps: 7 can, 21 are refused; a piazza's stairs on to a quay: 6 of 6 can; 29 stone ways: 2 can | a thin trench beside a ramp from a lane; where steps are kept, a quay askew to its piazza has an open wedge at their head (older); a cart may cut on to the side of an ordinary flight of steps, up to 0.8 m (older) |
| v1.396 | X1 | **outside stairs, about half of them with worn slabs on a solid stone side and an aged iron rail** ([old and new](../docs/progress/plots-checks-cliffs/x1-stairs.jpg)). They keep clear of lanes, doors, windows and pipes, and passers-by, mules and carts walk round them. High stairs are rare: look on steep lanes and at doors on an upper floor | extra doors on an upper floor are only made where their stairs have room; in a very narrow lane with high stairs on both sides somebody may still walk through a step; the day's walks take 330 ms instead of 262 in the cloud, once a day, spread out |
| v1.397 | X2 | **the low step at a door faces the lane**, one to three rows of worn stone, no pots ([old and new](../docs/progress/plots-checks-cliffs/x2-low-step.jpg)). Counted on two grown test towns and both saves: none runs into anything | one 5 cm step in a third test town ran into the neighbour's wall |
| v1.398 | V1 | **pictures ready for the graphics card:** stone corners, fountains and planks no longer break up into grains from further off; pictures take 608 instead of 971 MB on the card in the late town ([close](../docs/progress/plots-checks-cliffs/v1-close.jpg), [the sea](../docs/progress/plots-checks-cliffs/v1-sea.jpg)). **At the first opening Godot prepares about 230 pictures, once, for some minutes** | pebbles under shallow water a little softer from 40 m; joints of rubble walls and paving a touch darker; in the cloud, without a card, a frame is 5 to 10 % dearer: only your PC can say what a card makes of it |
| v1.399 | T1 | **a new tartana and leudo:** planked hulls with worn paint in the look you approved, new sails, ropes and a mast with a long yard, rolled up at a berth; a third to a quarter of the old boats' triangles ([the three boats side by side](../docs/progress/plots-checks-cliffs/t1-three-boats.jpg), [tartana](../docs/progress/plots-checks-cliffs/t1-tartana.jpg), [leudo](../docs/progress/plots-checks-cliffs/t1-leudo.jpg), [on the beach](../docs/progress/plots-checks-cliffs/t1-beach.jpg)). Switch 'New big boats' |
| v1.400 | V3 | **shorter freezes:** after a lane, quay, pier, breakwater or building the game stands still for 0.1 to 0.2 s in our tests instead of 1.4 to 3.5; the end of a day 0.04 instead of 0.2; boats move over a second or two later. `--wholetown` = the old way |
| v1.401 | X4 | **clearer goods arrows:** fish starts at the boat, trips that share a lane are one line, numbers do not cover each other, one white line round a building in use ([before and now](../docs/progress/plots-checks-cliffs/x4-arrows.jpg)). Strange ways that are left, because people really walk them: fish from the beach landings (57,-88) and (61,-108) to the store house goes over the piazza (60 and 82 m, straight 38 and 48); goods to and from the store at (61,-42) go round by the piazza; in the second town wood and fuel go straight through a row of houses; food (61,-18) to (95,-16) 7 m through a house, fuel (91,-71) to (102,-6) 6 m. `--oldarrows` = the old way |
| v1.402 | X3 | **real hill plants:** rounded bushes, rock rose, spurge, broom and dry tufts in place of the spiky clumps, a third fewer ([old and new](../docs/progress/plots-checks-cliffs/x3-hill-plants.jpg)); from the usual height they are small dark dots, and they stand still (V7 is parked). Two small faults of the goods arrows mended with it. `--oldplants` = the old clumps |
| v1.403 | T2 | **the big boats sail:** sail hoisted after the berth and gathered in before the next, one wind for the whole game, the boat leans, turns through the wind with a slack sail, two men aboard, a short wake ([film](../docs/progress/plots-checks-cliffs/T2-sailing.mp4), [sails](../docs/progress/plots-checks-cliffs/t2-sails.jpg)). Falls short: from 150 m a turn is only a sail changing sides, in the evening the wake is lost in the glitter, a frame 4 to 5% dearer with five big boats out (cloud). `--nowakes`, `--oldbigboats`. Hill plants further than 45 m cast no shadow since then |
| v1.404 | yours | resource icons when you zoom out, whatever tool is chosen (made in your other session) | |
| v1.405 | R2 | **a ramp may end on open ground, a slope or a lane** (Adam, playing R1). People use it at once, carts once a lane or quay reaches its foot, and the game says which ([before and after](../docs/progress/plots-checks-cliffs/r2-ramps-on-ground.jpg)). Of 80 sloping places tried 51 take a ramp; the late save's one flight at (68,-76) does. Falls short: a lane that meets the old steps at a slant reaches the ramp by itself in 19 of 51 places, else draw it on; a tree in the way disappears; about 30 ms the first time you point at a flight |
| v1.406 | H2 | **he throws the net** (Adam: "try 5 is a pass"), on by default ([clip](../docs/progress/plots-checks-cliffs/H2-net.mp4), [moments](../docs/progress/plots-checks-cliffs/h2-net-moments.jpg)). Normal speed only. Falls short: right hand open for a second at 31 s, the net puffs up for a third of a second as he lays it down, the net's top rises to his hands at 7 s; from the usual height you see circle and ring but hardly the man; after "fastest" in the middle of a throw the boat is late and its man can be seen ashore first. Speed: cloud +2 to 6% from close, at the usual height +18% in every second turn (cause not proven): his PC decides |
| v1.407 | T4 | **the sailing gozzo has the new gozzo's hull**, with mast, yard, hung rudder, tiller and oars, each boat in its own colours ([before and now](../docs/progress/plots-checks-cliffs/t4-sailing-gozzo.jpg), [beside the rowing one](../docs/progress/plots-checks-cliffs/t4-side-by-side.jpg)). A quarter of the triangles. Falls short: from the usual height the colours hardly tell apart; crates and barrels a little smaller; on a beach it stands upright with its stern clear of the ground (as before) |
| v1.408 | R2, mended | **a finished ramp stays where it is when a lane reaches its foot** ([steps, ramp, lane, steps again](../docs/progress/plots-checks-cliffs/r2-ramp-lane-and-back.jpg)): in v1.405 the lane could move it, make it vanish or add a second flight. Nothing can be built over a ramp now. Falls short: on a steep hillside the lane itself may be too steep for carts, and the game does not say so |
| v1.409 | V11 | **windows at night**: each family has its own hours, behind a lit window there is a room, and it lights its sill, shutters and paving ([rooms](../docs/progress/plots-checks-cliffs/v11-rooms.jpg), [evening](../docs/progress/plots-checks-cliffs/v11-evening.jpg), [town at night](../docs/progress/plots-checks-cliffs/v11-town-at-night.jpg)) | from 100 m the town at night is darker than before, with fewer warm dots; knobs `never` and `far_strength` in `data/window_lights.json`; its small lights must be timed on his PC at night |
| v1.410 | V4 | **shadows follow the zoom**: from 100 to 150 m everything has its shadow ([from 150 m](../docs/progress/plots-checks-cliffs/v4-from-150m.jpg), [clip](../docs/progress/plots-checks-cliffs/v4-zoom.mp4)) | from about 16:30 the hill's shadow lies over the town, duller from high up (question to him); from 250 m about 40% dearer in the cloud: time it on his PC |
| v1.411 | V2 | **less painting where it cannot be seen**: no double drawing programs (155 to 0 made while a picture waits), no corner shade worked out from about 200 m up; looks the same ([difference, twenty times stronger](../docs/progress/plots-checks-cliffs/v2-difference.jpg)) | at 100 to 150 m it saves next to nothing in the cloud; a better painting order was built and is off (no proven gain) |
| v1.412 | R2, mended again | **deleting a lane beside a ramp is safe**: it gave script errors in 6 of 12 test towns and took 2 ramps away; now 0 in 14 places. People take the ramp instead of stepping over the wall beside it | at one almost level place of 42 people still step 0.29 m off the edge |
| v1.413 | V12 | **the sea, repairs**: round glints only where the sun falls, darker sand in the shallows, broken rock instead of dark blobs on the sea floor, an even blue seen low ([old and new](../docs/progress/plots-checks-cliffs/v12-repairs.jpg), [waterfront](../docs/progress/plots-checks-cliffs/v12-waterfront.jpg)) | the night harbour is much darker, few glints in the evening, low views late in the day rather flat, glints all alike close up |
| v1.414 | R2 | the last judge's small points: no detour at a lane's far end, a truer message when a raised piazza loses its ramp | a few kerb stones half sunk at one narrow corner |
| v1.415 | T3, net | **the tartana works a net from two poles**: side-on to the wind, two men haul it in and heave a bag of fish aboard ([pictures](../docs/progress/plots-checks-cliffs/t3-tartana-net.jpg), [film](../docs/progress/plots-checks-cliffs/T3-tartana-net.mp4)) | from the usual height only the boat lying still is seen; one boat still turns on the spot; the men's heads touch for 3 s as they empty the bag |
| v1.416 | V4 | the same shadows from high up for less work (a quarter to 70% fewer drawings); the hillside behind the waterfront has some too | in the cloud 150 m in the morning 5 to 10% dearer, 250 m about 11%: the old way drew hardly any shadows there |
| v1.417 | V10 | painted houses sit in the ground: soil, weeds, loose stones, a stain of damp; yards of earth and gravel | close by only; far fewer stones on slopes than in the target picture; lanes change little; went in on Adam's word before the last judge had finished |
| v1.418 | V12b | the sea floor at Cala: dark beds, a sand lane, a net of light, depth; the net in other bays too | the beds read as two clumps; deep boulders flat; no judge has looked, on Adam's word |
| v1.419 | T3, second half | the leudo and the trading ship load and unload with a rope from their own mast; crews aboard | only at piers in 3.5 m of water; the hatch stays shut; nothing to see from 150 m; no hoist where a dockhouse stands; close to one 14% dearer in the cloud; on Adam's word |
| v1.420 | P2 | the gozzo is pulled up the beach in heaves, up a ramp with a hand winch; in the morning they walk down from their door and push it out | 16 to 20 s instead of 10 to 15; at fast speed the child changes place in one step; 10 beach places on Giannutri swing over a pier's edge; on Adam's word |
| v1.421 | H2, P2 | two small repairs: a throw when the game is made faster in the middle of it; the child walks to the stern at the fast speed | nothing known |
| v1.422 | V13, first part | calmer sea (1.2 m from dip to crest), the swell reads from above, foam like lace that comes with the wave | from high up a little like soft cloth; foam round the rocks thin |
| v1.423 | V13 | second part: beds of stone and weed on the sea floor along all four islands, plain sand before every landing beach; none under steep cliffs. Fainter than Cala's; frame times in the cloud the same within a few per cent. |
| v1.424 | V5 | cloud shadows by day over land, roofs, trees, boats and sea alike | very gentle; shade gets darker too; not seen on a real graphics card yet (look: tall house fronts under a cloud); cost in the cloud about 1%, inside the noise |
| v1.425 | T5 | a fishing gozzo at a stone quay is tied up by its man, who tosses a loop over the bollard (first version) | only that boat, only at the normal speed; in the morning the rope just goes; needs a quay about 4 m out over the water |
| v1.426 | Y1 | boats that are tied up lie quiet: about 1 degree of lean in place of up to 7; at sea as before (first version) | every berth is equally quiet, open or sheltered |
| v1.427 | V14 | a living shore: waves come in singly every 6.8 s, break in stretches, run up the sand and draw back; calm behind headlands, breakwalls and quays; small boats leave a wake (first version) | from 100 m the crest line is quiet; breaking shows as patches of 2 to 8 m; the wet band on rock hardly shows; the calm behind a drawn quay and the ramp wash not looked at |
| v1.428 | Y5 | wind on the open sea in patches: small sharp waves, white caps, streaks of sun; the camera never goes under the water (first version) | calm patches rather plain from 150 m; windy patches fresher than the calm sea; ripples a bit soft 3 to 5 m above the water; they also show in the shallows |
| v1.429 | Y2 | a good berth saves time: fish ashore at once at a pier or dock, after 9.5 s at a quay, 16 on a boat ramp, 20 on a beach (first version) | an established town gets the same fish all the same: a weak reason to build; with two boats the first lies unattended 10 to 20 s; the men stand behind the boat as the fish comes out on the beach |
| v1.430 | Y4 | a sea floor with depth: crisp at the beach, softer and bluer further down; beds broken up; net of light in patches (first version) | a gentle change; net faint in places; from low down a rather even blue, and Giannutri's bay a little less turquoise; foam at rocks and quays unchanged |
| v1.431 | Y3 | **a crash mended:** since v1.394 the game could close by itself, without a word, when lanes, piers or buildings changed | nothing known; a test watches it now |
| v1.432, v1.433 | Y3 | the foot of the houses: no thin dark line, damp that climbs unevenly, weeds and stones in small groups, sand over the outer stones where paving ends at open ground (first version; v1.433 closes dark gaps between those stones) | most lanes in your late town have edging stones or a low wall, so the sand shows mainly where a lane ends in open ground; the damp is quiet in the shade |
| tools | B6 | the whole of Part B checked | |
| tools | C2 | the rule tests and stories run by themselves on GitHub at every push | none |
| tools | C3 | picture runs on GitHub's free machines: **worth it** (the same 15 pictures in 7.5 minutes instead of 33, and they look the same); used from now on ([report](../docs/reports/pictures-on-github.md)) | your late town was sent there after a look inside; it holds only the game's own words |

## What got worse, or is still open
- **The trading ship loads in a fixed order**, stone and roof tiles before salted fish. When a town sells a lot of stone, the fish may never leave. That was so before
  this run; the scripted game's old way showed it. Not changed.

- **Steps from a lane that meets a curved quay at a slant** fan out unevenly and look a bit rough.
- **Piazza steps:** a foot can hover a few centimetres at a step's edge, a mule tilts as one stiff piece, and a small three-cornered gap shows beside the first step where a flight leaves at an angle.
- **Goods for a house being made bigger** still have no walking figure (as before).
- **Boats:** 4 overlaps a day are left in the late save, all where boats back out of Porto Vecchio's crowded berths. After a load the boats' ways are laid out in one go; that took half a second to a second in the cloud.
- **Nobody walks out on a breakwater by themselves yet.** They can, but nothing calls them there. The people and the cart in the picture were sent by the check.
- **The cliffs from close by:** the face right at the west cape is one large flat plane; the broken rock at the foot is a busy net of lines; in the evening the west face is a little pink. In the late save a picture of the west coast from
  150 m took a fifth more work in the cloud than the old rock did (LATESAVE_SPEED); in a small town they are level.
- **The terrace walls beside your target picture:** the target's walls are browner, and lower beside taller vines. It also has side walls and long stairs that close a block of terraces; the game has none. A piazza laid over terraces
  still shows the ground's bare steps.
- **The gozzo:** from 150 m the two aboard are hard to make out, from 40 m they are clear. One gozzo brushes a tartana at its buoy for 3.5 seconds each morning in the late save. Nobody is seen while a boat slides down a beach or is hauled
  up. The bigger boats (tartane) still sail with nobody aboard. A boat that gets another berth while it is at sea still jumps to its new way.
- **A very long flight of steps**, from a piazzetta high on a steep slope, can come down across another piazza below it, or end in the water.

- **Quays:** one drawn against a standing dock cannot be taken away before the dock. "Take it away" beside a pier that lies at a slant may open the pier instead: click further along. A cart reaches a wall that starts from a quay
  only if the quay has a way without steps. Seen from straight above, small chinks of water show between a breakwater's rocks.
- **Piazzas:** large ones look a little bare without the pots, and a piazza cut deep into the hill has a smooth brown patch in its high wall.
- **A quay, pier or breakwall begun short (v1.393):** a town that is short of stone can keep one waiting a long time, because houses come first. It goes up in ten steps, not smoothly. From 110 m the rope is a thin dashed line; the words over it do the work.
- **Nobody wades (v1.394), what is left:** the wood store at (102, -6) in your late town stands in 0.6 m of water, so its last steps are waded and carts no longer go there. A boat at a pier may sail while its crew is still carrying (T3). On a beach a crew can step through the end of its own boat (P2). A new game goes a little differently from the day its first dock stands, because the dry way along the dock is longer: in the scripted game from day 28; it is not harder in general (first food for 32 of 38 families instead of 29).

- **"Errors (329)" in Godot's debugger** were not errors but Godot's advice about coding style (391 lines for a late save here). They are switched off now, so whatever that list still shows is a real
  fault: please tell Claude. A late save played for five days in real frames shows none.

## Claude's picks (say if you want any of them different)
**Two answers you never gave (drawn plots)**
- Points catch a lane from 2.5 m, house walls and corners from 1.1 m.
- A shape in which no house fits stays on the ground until you bin it.

**Plots tool**
- Undo and redo ask only about what came since that step.
- A strip of paving belongs to every house it lies against, and goes when any of them is binned.
- A piece that would stand before a turned house's door goes.
- The big bin also takes empty shapes; a small bin only its own.
- The round buttons come with the third point, on the side you have drawn, and stay put.
- Before the third point: right-click takes a point back, Esc drops the shape.

**How houses fit together**
- Leftovers that touch no lane stay open ground, also after plus and minus.
- Row houses up to 64 m², corner houses up to 60 m². No changed house gets a wall under 2.4 m.
- The last house before a point ends where the ground is 3.7 m deep.
- In small loops a leftover of 14.5 m² or more on the lane becomes a house of its own (elsewhere 16).
- On a steep lane, a scrap stays where the longer front would climb over 1.30 m.
- Switching "Tidier rows" plans unapproved shapes again at once.

**Harbour and piazzas**
- The button "Pots by rule" went with the pots. Pots at houses stay.
- What stands on a piazza (a shrine, stalls) goes up and down with it, not only the well.
- A quay starts curved; V or the buttons change it. A bend of 60° or more stays a corner.
- **Your message about the quay limits (v1.379):** its edge may stand up to 16 m out (it was 10), in water up to 8 m deep (6), and on ground up to 1.65 m over the sea (0.7). A click further up or further out counts as the
  nearest place that will do. Where it stands on dry land it gets a low wall and no boats tie up there; the game says so while you draw.
- A big boat lies at a curved quay only where the edge strays less than 0.9 m from straight over the boat's length.

- The first step of a piazza's flight starts right at the paving's edge (there was a gap of up to a metre).

- A piazza can be lowered to 1.3 m over the sea, no further. One whose ground is lower than that on average may still go down to that average.

- A breakwater's slope is as gentle as fits, 0.13 to 0.185 (a cart takes 0.2). It goes to a lane, piazza or quay within 12 m, else to the open ground. It stays level in a bend.
- Where no slope fits (below a cliff, a very short wall) you may still build it; the words beside the mouse say that nobody can go out on it.
- A breakwater may start from a quay, but not run on over one. The word in the game stays "breakwall".

**Cliffs and terraces**
- Where the rock had cut away the ground under a tree, the tree is not drawn. Rock, bushes and stones now keep out of placed buildings too (a mill, a lime kiln).
- Terrace walls shorter than a few metres are left out (the bank there is plain hill); a wall ends at a boulder or two; a wall stops at a placed building.

**Boats**
- Boats keep 4 m or more to the right of their course, and may leave a little later or be home a little sooner, if that keeps them clear of another. What they catch and carry is the same.
- The trading ship's water is kept free every day, also on days it does not call.
- He rows about 1.4 m a second (walking pace); they fish for about a minute; a family's second boat is home 9 to 24 seconds before the first.
- While the man and the child are at sea, anybody else who walks for that house is drawn as a woman or another child, so nobody is in two places.
- A boat on a beach or a ramp slides for 15 seconds with nobody in it. The bigger boats keep the new hours too, but get no crew.

**What people carry**
- Water: an empty bucket on the way to the well, a full one home. Buckets hang from the right hand, sacks and wood lie on the right shoulder, the rest is held in both arms.
- A load is put down half way through the stop. Pickers show only what they have picked so far.
- Up to 45 m from the camera you see the real model, further off one simple shape. From your usual height you can hardly see it.

**Your small wishes of 24 December**
- Beside a cliff nothing grows where the bank is too steep to hold it, so the banks right beside the rock are barer than before.
- Where a boat is drawn up on the beach, every tree on that ground gives way, not only palms, and comes back when the boat has gone.
- The door lamps are real lights without shadows, so their light can fall a little through a thin wall. They fade out when you are more than about 190 to 250 m away.
- These three went out before Part V's speed work, because they were ready and you had asked for them yourself.

**Game speed (v1.392)**
- The clock and the four buttons sit on a small plate under the top bar: in a big town the bar itself is full. "Families arrive" is gone from the Menu, because it changed the speed of the whole game.
- When a computer cannot draw fast enough for the speed chosen, the clock goes slower; no hour is skipped.

**Parked by you on 25 December:** V6 (shade with sky colour), V7 (one wind for washing, awnings, trees and vines), V8 (chimney smoke and gulls), V9 (painted decoration). None of them had been started.

**Checks**
- The scripted game draws a shape of 14 to 34 m along the free ground nearest the well, with 6 to 8 free homes in hand. Older checks that were written for the old town still play the old way.
- GitHub runs the tests when the game, its tools or the tests change, and stops after 40 minutes. It may e-mail you when a push fails them. You need do nothing.
- Story 2 is measured without a well; stories 9 and 11 use the old rows.

**Other**
- Speed after taking the old switches out (S1): the same. A redraw of the whole late town 384 ms before, 387 ms after (one quiet machine in the cloud, six times each in turns).
- An old fault in the walls' paint (house corners dark in the sun) shows only in the browser's renderer. In your PC renderer the pictures with and without it are the same, so there is nothing to decide.
- Picking the same tool again also drops what is half drawn. No message says so.
- E4: nothing changed. One house walks 140.1 m of 140 to water, round two stalls. You could move a stall, build a cistern, or allow 141 m.
- Order: your six points on v1.339 (Part G) went out before the inside work of Part F.

- **Where a crew steps out (P1):** at a pier, dock or quay on to the deck beside the boat; on a ramp up the ramp and round its building; on a beach beside the hull; from a mooring buoy at the water's edge near where they are going (the rowing ashore is not drawn).

## How to switch off or go back
- What has a switch is named in the last column of the table above. Test tools are in the Menu; a start word such as `--oldgozzo` goes in Godot under Project, Project Settings, Editor, "Main Run Args".
- To undo one version, tell Claude its number: "put v1.367 back to how it was before". Each version is one commit, so one can go without the others.
- To go back to the game as it was before this run: "put v1.339 back as a new version" (`10d8d9c`).

## Questions (answer in chat with the number)
1. **The terrace walls (v1.367): do they stay?** ([before beside now](../docs/progress/plots-checks-cliffs/d2-terrace-walls.jpg)) [ ] stay [ ] lower and plainer [ ] back to v1.366
2. **Drawing a plot: a point catches a lane from 2.5 m, at any zoom.** [ ] fine [ ] further (3.5 m) [ ] only when closer (1.5 m)
3. **A shape in which no house fits stays on the ground until you bin it.** [ ] fine [ ] it should go by itself, with a word
4. **The trading ship loads stone and roof tiles before salted fish,** so in a town that sells much stone the fish may never leave. [ ] leave it [ ] what is worth most first [ ] a share of each
5. **One house by the shore lane walks 140.1 m to the well, and the limit is 140.** [ ] leave it [ ] allow 141 m
6. **Old switches, groups L to Q** ([the list](../docs/reports/old-switches.md)): write the letters that may go: ______

<!-- facts for the end: net (H2) tries 1 to 4: 33 h by the clock (24 Dec 02:25 to 25 Dec 11:36 UTC, 7 h of it stopped by limits), 838,000 tokens written, 48 of about 560 units of the run; 70% of the working time was filming and waiting for it; half the usage was re-reading after waits of more than 5 minutes: since 25 Dec 13:10 helpers wait at most 270 s at a time. T2's judge: long mooring ropes near moored boats lie straight over the water and end at nothing beside the outpost boat's buoy at (94,-117), older than T2. -->

<!-- T5 falls short, for part 3: the man and child step from the bow to the bollard's side in one moment, already with their crates (older rule P1); past 100 m only the boat's glide is seen; three gozzi side by side: a rope can pass close over the neighbour's bow. Frame while one tosses about +3 % without the picture; redraw the same. -->
