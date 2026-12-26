# Handoff: the plots, checks and cliffs run (23 to 26 December 2026)

Brief: `claude/plots-checks-and-cliffs-plan.md`. Every box is ticked, except four that you parked yourself (V6 to V9).
**On your PC:** pull `godot-v1` in GitHub Desktop, open `godot/project.godot` in Godot, press F5. The label should say
**v1.441 · The rope man is drawn from bones**. The first start is slow, as Godot brings in new models and pictures.

Unless it says "your PC", every timing below comes from a cloud machine without a graphics card. It compares old with new and does **not** say how fast the game runs for you. "Dearer" means that a picture takes longer to draw.

**The whole run in one picture:** [the same places before the run and at v1.432](../docs/progress/plots-checks-cliffs/before-and-after-the-run.jpg). The boat ramp, the lower Gorgona and the other changes after that are not in it.

Four words that come back often: your *late town* is the saved town of 114 days with 50 and more houses; the *scripted game* is one that the computer plays by itself; a *redraw* is the town being drawn again after you change something; *triangles* are the little
pieces every model is made of, and fewer is lighter.

## Look at these five first
1. **A morning in the harbour, at 1x speed.** Load a town and stay close (20 to 40 m) from first light. The gozzi are rowed out and throw their nets, the tartane sail and
   haul a net, everybody comes home to a berth: at once at a pier, 9.5 s at a quay (with a rope tossed over the bollard), 16 s on a boat ramp, 20 s hauled up a beach. Only then is the fish ashore.
2. **The sea and its shore at Cala** (the beach at the foot of the piazza), from 40 to 100 m, then low over the water: single waves that run up the sand, dark beds on the floor, wind in patches further out.
3. **The newest things (you approved them on 26 December; look closely when you like).** A boat ramp in your harbour, from 10 to 40 m: single worn stones, two timbers, new bollards (question 7). Then the island of Gorgona from the sea: its mountains are half as high (question 9b).
4. **Your crossing at Porto Vecchio.** Draw the two lanes of your purple-line picture and a plot shape round them, and tick it. The backs of the rows stand on one line and
   the corner is one house ([picture](../docs/progress/plots-checks-cliffs/b4-adams-ground.jpg)). Then press Ctrl+Z after families moved in: nobody loses their home.
5. **A curved quay, nearly anywhere.** Build menu, Harbour, Quay. Click along the water; the line bends through your clicks; Enter or a right-click builds it. Curved and Straight, or V, choose how the next
   stretch runs; a sharp turn stays a corner. For one that stands out over the water: click at the shore, out on the water (16 m at most), along, and back to the shore ([picture](../docs/progress/plots-checks-cliffs/d3-quays-before-after.jpg)).

Also new to use: **Logistics (key J)**: a click on public steps makes them a ramp for carts, another click gives the steps back; a ramp may end on a quay, a lane or open ground.
**Space** stops the game; 1x, 5x and 10x are beside the clock. A quay, pier or breakwall can be begun before the stone is there.

## What was done
| version | letter in the plan | what | how to switch it off, or what falls short |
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
| v1.401 | X4 | **clearer goods arrows:** fish starts at the boat, trips that share a lane are one line, numbers do not cover each other, one white line round a building in use ([before and now](../docs/progress/plots-checks-cliffs/x4-arrows.jpg)). Some lines still look strange, because people really walk that way: in your late town, fish from two beach landings goes round over the piazza to the store house (60 and 82 m, where straight would be 38 and 48), and goods for one store go round by the piazza too. Wood and fuel in the second town, and two other trips, go straight through houses. `--oldarrows` = the old way |
| v1.402 | X3 | **real hill plants:** rounded bushes, rock rose, spurge, broom and dry tufts in place of the spiky clumps, a third fewer ([old and new](../docs/progress/plots-checks-cliffs/x3-hill-plants.jpg)); from the usual height they are small dark dots, and they stand still (V7 is parked). Two small faults of the goods arrows mended with it. `--oldplants` = the old clumps |
| v1.403 | T2 | **the big boats sail:** sail hoisted after the berth and gathered in before the next, one wind for the whole game, the boat leans, turns through the wind with a slack sail, two men aboard, a short wake ([film](../docs/progress/plots-checks-cliffs/T2-sailing.mp4), [sails](../docs/progress/plots-checks-cliffs/t2-sails.jpg)). Falls short: from 150 m a turn is only a sail changing sides, in the evening the wake is lost in the glitter, a frame 4 to 5% dearer with five big boats out (cloud). `--nowakes`, `--oldbigboats`. Hill plants further than 45 m cast no shadow since then |
| v1.404 | yours | resource icons when you zoom out, whatever tool is chosen (made in your other session) | |
| v1.405 | R2 | **a ramp may end on open ground, a slope or a lane** (Adam, playing R1). People use it at once, carts once a lane or quay reaches its foot, and the game says which ([before and after](../docs/progress/plots-checks-cliffs/r2-ramps-on-ground.jpg)). Of 80 sloping places tried 51 take a ramp; the late save's one flight at (68,-76) does. Falls short: a lane that meets the old steps at a slant reaches the ramp by itself in 19 of 51 places, else draw it on; a tree in the way disappears; about 30 ms the first time you point at a flight |
| v1.406 | H2 | **he throws the net** (Adam: "try 5 is a pass"), on by default ([clip](../docs/progress/plots-checks-cliffs/H2-net.mp4), [moments](../docs/progress/plots-checks-cliffs/h2-net-moments.jpg)). Normal speed only. Falls short: right hand open for a second at 31 s, the net puffs up for a third of a second as he lays it down, the net's top rises to his hands at 7 s; from the usual height you see circle and ring but hardly the man; a throw when the game was made faster in the middle of it left the boat late (mended in v1.421). Speed in the cloud: 2 to 6% slower from close; from the usual height 18% slower in half of the timings, and we do not know why. The check on your PC will tell |
| v1.407 | T4 | **the sailing gozzo has the new gozzo's hull**, with mast, yard, hung rudder, tiller and oars, each boat in its own colours ([before and now](../docs/progress/plots-checks-cliffs/t4-sailing-gozzo.jpg), [beside the rowing one](../docs/progress/plots-checks-cliffs/t4-side-by-side.jpg)). A quarter of the triangles. Falls short: from the usual height the colours hardly tell apart; crates and barrels a little smaller; on a beach it stands upright with its stern clear of the ground (as before) |
| v1.408 | R2, mended | **a finished ramp stays where it is when a lane reaches its foot** ([steps, ramp, lane, steps again](../docs/progress/plots-checks-cliffs/r2-ramp-lane-and-back.jpg)): in v1.405 the lane could move it, make it vanish or add a second flight. Nothing can be built over a ramp now. Falls short: on a steep hillside the lane itself may be too steep for carts, and the game does not say so |
| v1.409 | V11 | **windows at night**: each family has its own hours, behind a lit window there is a room, and it lights its sill, shutters and paving ([rooms](../docs/progress/plots-checks-cliffs/v11-rooms.jpg), [evening](../docs/progress/plots-checks-cliffs/v11-evening.jpg), [town at night](../docs/progress/plots-checks-cliffs/v11-town-at-night.jpg)) | from 100 m the town at night is darker than before, with fewer warm dots; knobs `never` and `far_strength` in `data/window_lights.json`; its small lights must be timed on his PC at night |
| v1.410 | V4 | **shadows follow the zoom**: from 100 to 150 m everything has its shadow ([from 150 m](../docs/progress/plots-checks-cliffs/v4-from-150m.jpg), [clip](../docs/progress/plots-checks-cliffs/v4-zoom.mp4)) | from about 16:30 the hill's shadow lies over the town, duller from high up (you said: keep); from 250 m about 40% dearer in the cloud when it came out, about 11% since v1.416 |
| v1.411 | V2 | **less painting where it cannot be seen**: no double drawing programs (155 to 0 made while a picture waits), no corner shade worked out from about 200 m up; looks the same ([difference, twenty times stronger](../docs/progress/plots-checks-cliffs/v2-difference.jpg)) | at 100 to 150 m it saves next to nothing in the cloud; a better painting order was built and is off (no proven gain) |
| v1.412 | R2, mended again | **deleting a lane beside a ramp is safe**: it gave script errors in 6 of 12 test towns and took 2 ramps away; now 0 in 14 places. People take the ramp instead of stepping over the wall beside it | at one almost level place of 42 people still step 0.29 m off the edge |
| v1.413 | V12 | **the sea, repairs**: round glints only where the sun falls, darker sand in the shallows, broken rock instead of dark blobs on the sea floor, an even blue seen low ([old and new](../docs/progress/plots-checks-cliffs/v12-repairs.jpg), [waterfront](../docs/progress/plots-checks-cliffs/v12-waterfront.jpg)) | the night harbour is much darker, few glints in the evening, low views late in the day rather flat, glints all alike close up |
| v1.414 | R2 | the last judge's small points: no detour at a lane's far end, a truer message when a raised piazza loses its ramp | a few kerb stones half sunk at one narrow corner |
| v1.415 | T3, net | **the tartana works a net from two poles**: side-on to the wind, two men haul it in and heave a bag of fish aboard ([pictures](../docs/progress/plots-checks-cliffs/t3-tartana-net.jpg), [film](../docs/progress/plots-checks-cliffs/T3-tartana-net.mp4)) | from the usual height only the boat lying still is seen; one boat still turns on the spot; the men's heads touch for 3 s as they empty the bag |
| v1.416 | V4 | the same shadows from high up for less work (a quarter to 70% fewer drawings); the hillside behind the waterfront has some too | in the cloud 150 m in the morning 5 to 10% dearer, 250 m about 11%: the old way drew hardly any shadows there |
| v1.417 | V10 | painted houses sit in the ground: soil, weeds, loose stones, a stain of damp; yards of earth and gravel | close by only; far fewer stones on slopes than in the target picture; lanes change little; went in on Adam's word before the last judge had finished |
| v1.418 | V12b | the sea floor at Cala: dark beds, a sand lane, a net of light, depth; the net in other bays too | the beds read as two clumps; deep boulders flat; no judge has looked, on Adam's word |
| v1.419 | T3, second half | the leudo and the trading ship load and unload with a rope from their own mast; crews aboard | only at piers in 3.5 m of water; the hatch stays shut; nothing to see from 150 m; no hoist where a dockhouse stands; close to one 14% dearer in the cloud; on Adam's word |
| v1.420 | P2 | the gozzo is pulled up the beach in heaves, up a ramp with a hand winch; in the morning they walk down from their door and push it out | 16 to 20 s instead of 10 to 15; at fast speed the child changed place in one step (mended in v1.421); sea water in the stern of a boat drawn up (mended in v1.436); 10 beach places on Giannutri swing over a pier's edge; on Adam's word |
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
| v1.434 | Y7 | **in a pause the sea stands still**: waves, foam, glints and the boats on them stop with the clock and go on from where they were (first version) | cloud shadows, plants, smoke and the flicker of lamps still move: question 9a |
| v1.435 | Y11, Y12 | **no water inside the boats** ([before and now](../docs/progress/plots-checks-cliffs/y11-dry-boats.jpg)); **point at the coin and see the sum** behind the day's gold, town by town ([picture](../docs/progress/plots-checks-cliffs/y12-coin-hover.jpg)) | what the towns earn is unchanged; the word "Cala dello Spalmatoio" is still cut off in the bar |
| v1.436 | Y6 | **the boat ramp after your picture**, and new stone bollards everywhere, on quays too ([before, now, your picture](../docs/progress/plots-checks-cliffs/y6-boat-ramp.jpg), [bollard](../docs/progress/plots-checks-cliffs/y6-bollard.jpg), [film](../docs/progress/plots-checks-cliffs/y6-ramp.mp4)); no sea in the stern of a boat drawn up a ramp or beach (first version) | warmer stone than your grey picture; darker than the old one at dusk; from 100 m and more it looks as before; `--oldramp` |
| v1.437 | Y8 | **the crew fades from the boat on to the quay or pier** in half a second, inside the 9.5 seconds ([film](../docs/progress/plots-checks-cliffs/y8-step-ashore.mp4), [moments](../docs/progress/plots-checks-cliffs/y8-step-ashore.jpg)) (first version) | made of fine dots from very close; hardly seen from the usual height; `--sharpstep` |
| v1.438 | Y10 | **Gorgona's mountains are half as high**: top 46 m in place of 93, three tops, valleys, bushes; still no way across, by lane or on foot ([before, now, a lower and a higher shape](../docs/progress/plots-checks-cliffs/y10-gorgona.jpg)) (first version) | bare brown patches and notches in the rock can look like holes; level lines in the rock (you: "looks fine, leave as is"); the three tops read as one ridge from the south-west; whether a lonely lane can be drawn on top was not tried; no switch |
| v1.439 | Y9 | **a test, off: the rope toss kept as bones**; a tenth of the memory (0.59 MB in place of 6.22) and a blind judge could not tell the two apart ([side by side](../docs/progress/plots-checks-cliffs/y9-rope-toss-bones.jpg), [film](../docs/progress/plots-checks-cliffs/y9-rope-toss-bones.mp4)). One try of the two you allowed | about 8.5 ms in place of 6.5 to draw him, in the cloud, not measured on your card; to see it, change `"bones": {"on": false` to `true` in `godot/data/toss.json` and back again afterwards; some skin shows through the back of his shirt near the end, in both ways |
| v1.440 | Y13 | **the winch at a boat ramp turns without stopping**, more slowly, and the boat comes up in one even pull; still 16 seconds in all ([before and now, film](../docs/progress/plots-checks-cliffs/y13-winch.mp4)) (first version) | the child beside the boat gets his balance back with slightly quicker steps than before; beaches and the morning keep their heaves |
| v1.441 | Y9 | **the rope man is drawn from bones**, now on (you, 26 Dec: "everything approved to put in game") | `"bones": {"on": true` to `false` in `godot/data/toss.json` |
| tools | B6 | the whole of Part B checked | |
| tools | C2 | the rule tests and stories run by themselves on GitHub at every push | none |
| tools | C3 | picture runs on GitHub's free machines: **worth it** (the same 15 pictures in 7.5 minutes instead of 33, and they look the same); used from now on ([report](../docs/reports/pictures-on-github.md)) | your late town was sent there after a look inside; it holds only the game's own words |

**Part done or left out, and why**
- Terrace walls (v1.367): in the game, but not approved by you yet (question 10).
- Leudo's hoist (v1.419): works only at some piers; swaying load and leaning man not made (question 8).
- Rope toss (v1.425): one kind of boat only, as you asked (question 5).
- Rope toss kept as bones: on for the man who tosses the rope (v1.441). The other crews keep the old way; nothing is planned for them.
- A better order of painting (part of v1.411): built, but off, because no gain could be shown.
- One house just too far from the well (E4): nothing changed (question 27).
- Shade with sky colour, moving washing and trees, chimney smoke and gulls, painted decoration (V6 to V9): parked by you, not started.

## What got worse, or is still open
**In short:** pictures take longer to draw than before the run (how much on your PC is not known, see the check below). The harbour and the town are darker at night, and the town seen from high up is duller from about 16:30. A town short of stone can keep a quay waiting for a long time. The trading
ship may never load the salted fish. The rest of this list is smaller.

- **The trading ship loads in a fixed order**, stone and roof tiles before salted fish. When a town sells a lot of stone, the fish may never leave. That was so before
  this run; the scripted game's old way showed it. Not changed.

- **Steps from a lane that meets a curved quay at a slant** fan out unevenly and look a bit rough.
- **Piazza steps:** a foot can hover a few centimetres at a step's edge, a mule tilts as one stiff piece, and a small three-cornered gap shows beside the first step where a flight leaves at an angle.
- **Goods for a house being made bigger** still have no walking figure (as before).
- **Boats:** 4 overlaps a day are left in the late save, all where boats back out of Porto Vecchio's crowded berths. After a load the boats' ways are laid out in one go; that took half a second to a second in the cloud.
- **Nobody walks out on a breakwater by themselves yet.** They can, but nothing calls them there. The people and the cart in the picture were sent by the check.
- **The cliffs from close by:** the face right at the west cape is one large flat plane; the broken rock at the foot is a busy net of lines; in the evening the west face is a little pink. In the late save a picture of the west coast from
  150 m took a fifth to a third more work in the cloud than the old rock did; in a small town they are level.
- **The terrace walls beside your target picture:** the target's walls are browner, and lower beside taller vines. It also has side walls and long stairs that close a block of terraces; the game has none. A piazza laid over terraces
  still shows the ground's bare steps.
- **The gozzo:** from 150 m the two aboard are hard to make out, from 40 m they are clear. One gozzo brushes a tartana at its buoy for 3.5 seconds each morning in the late save. The bigger boats have a helmsman and crew since v1.403. A boat that gets another berth while it is at sea still jumps to its new way.
- **A very long flight of steps**, from a piazzetta high on a steep slope, can come down across another piazza below it, or end in the water.

- **Quays:** one drawn against a standing dock cannot be taken away before the dock. "Take it away" beside a pier that lies at a slant may open the pier instead: click further along. A cart reaches a wall that starts from a quay
  only if the quay has a way without steps. Seen from straight above, small chinks of water show between a breakwater's rocks.
- **Piazzas:** large ones look a little bare without the pots, and a piazza cut deep into the hill has a smooth brown patch in its high wall.
- **A quay, pier or breakwall begun short (v1.393):** a town that is short of stone can keep one waiting a long time, because houses come first. It goes up in ten steps, not smoothly. From 110 m the rope is a thin dashed line; the words over it do the work.
- **Nobody wades (v1.394), what is left:** the wood store at the water's edge in your late town stands in 0.6 m of water, so its last steps are waded and carts no longer go there. Near one pier on Giannutri a crew can step through the end of its own boat. A new game goes a little differently from the day its first dock stands, because the dry way along the dock is longer: in the scripted game from day 28; it is not harder in general (first food for 32 of 38 families instead of 29).

- **"Errors (329)" in Godot's debugger** were not errors but Godot's advice about coding style (391 lines for a late save here). They are switched off now, so whatever that list still shows is a real
  fault: please tell Claude. A late save played for five days in real frames shows none.

**The looks of 25 and 26 December: what is not right yet** (most are first versions, and no second one starts before you say so. You have already approved the houses' foot, the waves at the shore, the berthing and the evening shadows; those are listed only so that you know their weak points)
- **Houses' foot (v1.417, v1.433):** most lanes in your late town have edging stones or a low wall, so the sand shows mainly where a lane ends in open ground. The damp is quiet in the shade.
- **Sea floor (v1.418, v1.423, v1.430):** a gentle change; the net of light is faint in places; from low down Cala is still a rather even blue; the beds at the other islands are fainter than Cala's; a few single dark blotches off Gorgona.
- **Waves at the shore (v1.427):** from 100 m the line of a wave coming in is quiet; breaking shows as patches of 2 to 8 m; the wet band on rock hardly shows. There is less white than before round Giannutri and under Palmaria's cliffs.
  From close by (20 m) the water's edge on the sand runs in 1 m steps. The ground itself has them, and the new white edge makes them easier to see. A half mend (only the outer edge gets rounder) is kept on the side branch, not in the game: question 9.
- **Open sea (v1.428):** calm patches look like dark ovals from 300 to 600 m, with faint upright bands; at 17:30 from 150 m it is nearly plain dark blue; the ripples also show in the shallows; more white among the shore rocks at Porto Vecchio.
- **Cloud shadows (v1.424):** very gentle. Look at tall house fronts under a cloud on your PC: they may stay too bright.
- **Berthing (v1.429):** a weak reason to build so far, because an established town gets the same fish at any berth; only a young town feels it (6 of 9 families fed on day 5 in place of 8). With two boats, the first lies unattended for 10 to 20 s. On a beach the men stand behind the boat while the fish comes out.
  What you see from close by is mostly this: the boat now reaches the shore when the fish used to land, and the fish comes after the berthing. The long tip of the Fishing brush runs off the right edge of a 1600-wide window, so its new sentence cannot be read there.
- **Rope toss (v1.425):** one kind of boat only. From 120 m nothing of it is seen. In the morning the rope simply goes.
- **Leudo's hoist (v1.419):** only at piers that reach water 3.5 m deep and have no dockhouse; the hatch stays shut; the load does not sway, nobody leans into the work, and the plank goes through the rope of the pier's rail. Not touched: question 8.
- **Hauling the gozzo up (v1.420):** at 10 of 133 beach places, all near one pier on Giannutri, the hull swings over the pier's edge.
- **The tartana's net (v1.415):** good from 10 to 25 m, nothing to see from 120 m; one boat turns 136° on the spot.
- **Windows at night (v1.409):** the town is darker from 100 m than before, as families go to bed. **Sea repairs (v1.413):** the harbour at night is darker too.
- **Evening shadows (v1.410):** the town from high up is duller from about 16:30, because the hill's shadow now lies on it. You said: keep.
- **Water in a pause (v1.434):** the clouds' shadows drift on over the still water; plants, smoke and the flicker of lamps go on too.
- **Boat ramp (v1.436):** darker than the old one at dusk; where a quay's edge runs aslant behind a ramp a short piece has no edge stones (as before); not timed on your PC.
- **Fade at the quay (v1.437):** fine dots from very close, hardly seen from the usual height. Where a house has two tartane and the second is home 9 s before the first, nobody is seen ashore for about 1.5 s.
- **Gorgona (v1.438):** bare brown patches and notches in the rock can look like holes. No switch for the old mountain.
- **Ramps for carts (v1.395 to v1.414):** 51 of 80 sloping places tried take one. On a steep hillside a lane may still be too steep for carts, and the game does not say so.

**What it costs, in the cloud (no graphics card: your PC may differ)**
- About the same or a few per cent dearer: waves (+1 to 4 % near a beach), soft foot (+0.4 to 1.4 %), clouds (about 1 %), sea floors (within 1 %), depth (0 to 2.6 %), rope toss (+3 to 5 % while one is tossed).
- Clearly dearer in some views: the net throw from 150 m (+18 % while it lasts), close to a leudo at the hoist (+14 %), shadows in the morning from 150 m (+5 to 10 %) and from 250 m (+11 %), the hill over the harbour from 120 m (+20 % at one place).
- **Moving the boats, waves and people** (the game's own sums, apart from drawing) takes about twice as long in your late town: 1.4 thousandths of a second a picture then, 2.9 now. Most of it is the boats that sail, work and lie at berths, and the waves at the shore. If the check on your PC shows it, that is the first place to save.
- Cheaper: Gorgona in view (7 to 12 %), the big boats (a third to a quarter of the triangles), a zoomed-out town at 300 m (17 % less), and the standstill after building something (0.1 to 0.2 s in place of 1.4 to 3.5).

**On your own PC** (from the diary the game keeps there, 24 to 26 December; a rough comparison): while playing with 30 or more houses the average picture took about 36 ms in v1.372 (16 minutes), 37 in v1.401 (3 minutes), 38 to 40 in v1.403 (18 minutes) and 36 in v1.422 (7 minutes; 23 ms while it stood paused for two and a half hours). A rough comparison, because the views were not the same, but there is no sign of the game getting slower between v1.372 and v1.422. **Not known yet: v1.423 to v1.440 in a town**; the only play of v1.433 was an empty island (28 ms). **In the cloud, without a graphics card,** where every pixel of a new look costs far more than on a real card, the same late town was drawn 15 to 70 % slower in v1.432 than in v1.339, the game's own work per picture went from 12.6 to 18.5 ms, and a whole redraw from 430 to 297 ms (30 % quicker). The same comparison again with v1.439 on two other machines: 13 to 81 % slower, a whole redraw 30 % quicker: so v1.433 to v1.439 cost nothing that can be told from the noise. v1.440 was not timed: it changes one movement.

**What each look costs, in the cloud** (each switched off in turn on the same late town, six machines; two of the seven views jumped about by up to 25 % and are left out, and gaps under about 5 % are no more than a hint):

| Look | How much slower a picture is with it | Video memory |
|---|---|---|
| The new boats (gozzo, tartana, leudo) | 7 to 9 % with the harbour or town in view, nothing elsewhere | 165 MB |
| The soft foot of the houses, damp and stones | 3 to 9 % | 2 MB |
| The deeper shadows by day | up to 7 % | nothing |
| The living shore | 4 % | nothing |
| The clouds' shadows | 0 to 4 % | nothing |
| All the other looks of the sea together | 2 to 6 % | 10 MB |
| The open sea | 1 to 3 % | nothing |
| The sea floor with depth | 1 to 3 % | nothing |
| Lit rooms, hill plants, outside stairs, the boats' work at sea | nothing to be measured | boats' work 88 MB |

No single look is to blame. If it has to be quicker one day, the boats' memory and the foot of the houses are the first two to look at. A real graphics card may put them in another order.

**Small things seen in passing, older than this run, not touched:** big boats can swing round by up to 172° at a berth; faint round grey discs on the sea from 250 m; upright dark stripes in the other islands' cliffs
seen from the sea; grey-brown blotches when the camera is very low over the water; long mooring ropes near (94, -117) that end at nothing; a hauled-out sailing gozzo stands with its stern off the ground; a shrine, mill, kiln or
pier can be placed on a finished quay; the shape of a planned house is partly hidden on slopes.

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
- The bigger boats keep the same hours as the gozzi.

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

**Boats and berths (25 and 26 December)**
- The day's landing hour is when the boat *arrives*; your 9.5, 16 or 20 seconds come after it. A family with several boats lands everything when its last boat is berthed. A mooring buoy counts as before.
- On very gentle beaches the boat runs up 1 to 2 m further than before, so that hauling always takes 20 s.
- Every berth is equally quiet: about 1° of lean, at piers, quays and buoys alike.
- The rope toss and the net throw show at normal speed only; faster, the boat is simply tied up. The hoist makes fewer lifts at 5x and none at 10x. The rope goes from the bow to the nearest bollard.
- The hoist works at piers only where the plank has room; loads left on the pier stay as long as you are looking.
- No mooring posts where a quay's edge stands on dry land.

**Ramps**
- 1 in 5 where there is room, never steeper than 1 in 4. On a quay with a ramp, people and carts leave by its ways only. Nothing can be built over a ramp.
- On open ground people use a ramp at once, carts as soon as a lane, path or quay reaches its foot.

**Gorgona**
- Its top is 46 m, well below Capraia's 74. The walls over both plains are 20 to 30 m. On every island nobody on foot climbs a rock wall in a zigzag any more: a lower mountain would have let them through.

**Sea and shore**
- 6.8 seconds between waves; they slow down and turn towards the beach sooner than real ones, because the shores are so steep. Breakwalls and quays calm the water behind them, piers do not.
- The waves' directions and lengths are as they were, only their height is lower (0.61 of it).
- The calm patches on the open sea are the darker ones. The view turns round a point on the water, so the camera stays above it.
- No stones on the sea floor where it drops steeply, and plain sand before every landing beach. Deep beds stay as a soft blue shadow.

**Houses, light and hills**
- Sand lies only at the edge of lanes without edging stones, and stays off piazzas, quays, steps and walls with a top row.
- The lights of windows at night are real small lights, 339 at most; each family has its own bedtime.
- Outside stairs with an iron rail: about half of all, only where a flight has room.

**Work**
- Several versions went out on your word ("finish the current version of each and put into game") before a last judge had looked: v1.417 to v1.420. v1.422 to v1.439 are first versions, shown to you in the chat, except the repairs (v1.431, v1.433, v1.435) and the test (v1.439). v1.440 came after those, at your word, and is a first version too.
- Order: your own requests always went before the rest of the list.

## How to switch off or go back
- What has a switch is named in the last column of the table above up to v1.392, and from v1.396 on in the table of buttons below (v1.400: only the start word `--wholetown`). Test tools are in the Menu; use the buttons where there is one. A start word is mostly for Claude. If you do want one: in Godot open Project, Project Settings, switch on "Advanced Settings" at the top right, choose Editor, Run in the list, and write in "Main Run Args" the whole line `-- --play --plotdraw --askplots --byhand --oldgozzo` (the last word is the one you want; the two dashes and the four words before it are needed). Clear the line again afterwards. With any start word the short freezes after building are longer, so never compare speed that way.
- To undo one version, tell Claude its number: "put v1.367 back to how it was before". Each version is one commit, so one can go without the others.
- To go back to the game as it was before this run: "put v1.339 back as a new version" (`10d8d9c`).

- **The looks of 25 and 26 December are on by default** (the rope toss as bones too, since v1.441). These have a button in Menu, Test tools:

| Button | Start word for the old way | Since |
|---|---|---|
| Net throwing | `--nonet` | v1.406 |
| Tartana's net | `--notarnet` | v1.415 |
| Pull the boats up | `--nohaul` | v1.420 |
| Stairs with a rail | `--oldstairs` | v1.396 |
| Low step at doors | `--oldlowstep` | v1.397 |
| New big boats | `--oldbigboats` | v1.399 |
| New sailing gozzo | `--oldsailgozzo` | v1.407 |
| Real hill plants | `--oldplants` | v1.402 |
| Clearer goods arrows | `--oldarrows` | v1.401 |
| Leudo's hoist, crews | `--nohoist` | v1.419 |
| Wakes | `--nowakes` | v1.403 |
| Windows at night: rooms inside | `--oldwindows` | v1.409 |
| Sun shadows follow the zoom | `--oldshadows` | v1.410 |
| Sea: repairs | `--oldsea` | v1.413 |
| Soft foot at plastered houses | `--oldfoot` | v1.417 |
| Sea floor at Cala: dark beds | `--oldfloor` | v1.418 |
| Sea: calmer waves, lace foam | `--oldwaves` | v1.422 |
| Sea: floors of all islands | `--oldisles` | v1.423 |
| Cloud shadows | `--noclouds` | v1.424 |
| Rope tossed to the bollard | `--notoss` | v1.425 |
| Sea: waves run up the shore | `--oldshore` | v1.427 |
| Sea: wind on the open water | `--oldopen` | v1.428 |
| Sea: a floor with depth | `--flatfloor` | v1.430 |
| New boat ramp and bollards | `--oldramp` | v1.436 |

  "Sea: repairs" off also switches off everything newer in the sea. "Sea: calmer waves, lace foam" off also switches off the living shore and the open sea. "Sea floor at Cala: dark beds" off also switches off the floors of all islands and the floor with depth.
  The fade at the quay has only its start word, `--sharpstep`. The even winch has none: to go back, ask for v1.439's way as a new version.
  Berthing times, quiet boats and the still water in a pause have no button; their numbers are in `godot/data/berthing.json` and `godot/data/water.json`. Gorgona's lower mountains, the dry boats and the coin's sums have no switch at all: to go back, ask for that version to be undone.

## Your PC went black on 26 December
Windows' own list says that the graphics driver stopped and was started again (it did so in short flashes before, while Godot was bringing in new pictures). It is not a fault found in the game's code. You were given the link to NVIDIA's
driver 582.78: a clean installation, and the card and its cable pressed home. If it happens again, tell Claude what was on the screen. Offered, not done: letting the processor, not the card, pack the pictures when Godot brings them in.

## One speed check on your PC (about 10 minutes)
The game's own diary on your PC gives only a rough idea up to v1.422 (about 36 to 40 thousandths of a second a picture in a town). Nothing is known about v1.423 to v1.439 in a town, and no single look has been timed there.
1. Load your latest town. Menu, Test tools, "Frame time shown: on". In the bottom left corner you now see "frames a second" and "ms a frame". Use 10x until the clock says about 11 in the morning, then go back to 1x. At each of these places wait five seconds and write down the number before "ms a frame":
   a. the harbour from about 45 m, b. the whole town from about 150 m, c. the beach at Cala from about 60 m, d. the west cliff from about 150 m, e. the town from 150 m at 21:00.
2. Stay at the place with the worst number and switch these off one at a time, each time writing down the number and switching it on again:
   Sea: repairs · Sea: calmer waves, lace foam · Sea: floors of all islands · Cloud shadows · Sun shadows follow the zoom · Soft foot at plastered houses · Real hill plants · New big boats · New boat ramp and bollards · Net throwing (while one is thrown) · Sea: waves run up the shore · Windows at night: rooms inside (this one only at place e)
3. Build a short lane and count how long the picture stands still. Zoom out once past 200 m (it may catch once, the first time only).
4. Send Claude the numbers. Under 16.7 ms is 60 pictures a second, under 33 ms is 30.

You offered to let Claude use your PC for this. That would work too. Claude will ask you before it connects.

## Questions (answer in the chat with the number)
**Your answer of 26 December, after this was written:** bollards, the fade ashore and the boat ramp are approved, and "everything approved to put in game. I'll look at it in detail later." So all first versions stay in the game as they are, and 7, 9b, 9c, 9d and 9e are closed unless you bring them up. The rest is there for when you look in detail; nobody works on it before you say so.

Approved already, no answer needed: the new gozzo, the cliffs, the big boats' hulls, the net, evening shadows, quiet boats, waves at the shore, the foot of the houses, the berthing times, the berthing animations, the level lines in Gorgona's rock.

**Of what is left, these matter most: 9a (what else stops in a pause) and 26 (the trading ship).** The numbers are the same as in the chat. 1, 4 and 19 are missing or closed because you have answered them.

**The newest, which hold up a second version**
2. **The sea floor with depth** ([picture](../docs/progress/plots-checks-cliffs/y4-sea-floor.jpg)): [ ] the depth I missed [ ] go further
3. **The open sea** ([picture](../docs/progress/plots-checks-cliffs/y5-open-sea.jpg), [film](../docs/progress/plots-checks-cliffs/Y5-sea.mp4)): [ ] right amount of wind [ ] calmer
5. **The rope toss** ([film](../docs/progress/plots-checks-cliffs/T5-toss.mp4)): the movement passed ("Berthing animations pass"). Should the bigger boats have it too? [ ] yes [ ] no
6. **Cloud shadows** ([film](../docs/progress/plots-checks-cliffs/V5-clouds.mp4)): [ ] good [ ] stronger
7. **The new boat ramp and bollards** (v1.436, [picture](../docs/progress/plots-checks-cliffs/y6-boat-ramp.jpg), [film](../docs/progress/plots-checks-cliffs/y6-ramp.mp4)): [ ] good as it is [ ] change: ______ (greyer stone? the bollard's square foot thicker, as in your picture?)
8. **Leudo's hoist** ([film](../docs/progress/plots-checks-cliffs/t3-leudo-hoist.mp4)): sway of the load, a man who leans, the plank clear of the rail: [ ] do these [ ] fine as it is

9. **The edge of the water on the sand runs in small steps when you are close** ([picture, top right](../docs/progress/plots-checks-cliffs/v14-shore.jpg)): [ ] leave it [ ] round it off, inside and outside
   - 9a. **In a pause the sea now stands still** ([film](../docs/progress/plots-checks-cliffs/y7-pause.mp4)). **Should the cloud shadows, plants, smoke and the flicker of lamps stop too?** [ ] yes [ ] leave them moving
   - 9b. **Gorgona's mountains** ([picture](../docs/progress/plots-checks-cliffs/y10-gorgona.jpg)): [ ] good (top 46 m) [ ] lower (34 m) [ ] higher (56 m)
   - 9c. **A smaller way to store how the rope man moves** (the "bones" test, off; [side by side](../docs/progress/plots-checks-cliffs/y9-rope-toss-bones.jpg), [film](../docs/progress/plots-checks-cliffs/y9-rope-toss-bones.mp4)). It looks the same and needs a tenth of the memory, but took a little longer to draw in the cloud. [ ] use it for him [ ] use it for all crews (would save about 90 MB, an estimate) [ ] leave it
   - 9d. **The fade at the quay** ([film](../docs/progress/plots-checks-cliffs/y8-step-ashore.mp4)): [ ] good [ ] slower [ ] change: ______
   - 9e. **The winch without stopping** ([film](../docs/progress/plots-checks-cliffs/y13-winch.mp4)): [ ] good [ ] change: ______

**Older ones, no hurry**

10. **Terrace walls** ([picture](../docs/progress/plots-checks-cliffs/d2-terrace-walls.jpg)): [ ] stay [ ] lower and plainer [ ] back to the old walls
11. **Outside stairs with an iron rail** ([picture](../docs/progress/plots-checks-cliffs/x1-stairs.jpg)): [ ] good [ ] change: ______
12. **Low step at doors** ([picture](../docs/progress/plots-checks-cliffs/x2-low-step.jpg)): [ ] good [ ] change: ______
13. **Sails and ropes of the tartana and leudo** ([picture](../docs/progress/plots-checks-cliffs/t2-sails.jpg), [under sail](../docs/progress/plots-checks-cliffs/T2-sailing.mp4)): [ ] good [ ] change: ______
14. **The sailing gozzo** ([picture](../docs/progress/plots-checks-cliffs/t4-sailing-gozzo.jpg)): [ ] good [ ] change: ______
15. **The tartana's net** ([film](../docs/progress/plots-checks-cliffs/T3-tartana-net.mp4)): [ ] good [ ] change: ______
16. **Goods arrows** ([picture](../docs/progress/plots-checks-cliffs/x4-arrows.jpg)): [ ] good [ ] change: ______
17. **Hill plants** ([picture](../docs/progress/plots-checks-cliffs/x3-hill-plants.jpg)): [ ] good [ ] change: ______
18. **Windows at night** ([picture](../docs/progress/plots-checks-cliffs/v11-evening.jpg)): [ ] good [ ] more lit [ ] fewer
19. Hauling the gozzo up: answered ("Berthing animations pass").
20. **Quays nearly anywhere** ([picture](../docs/progress/plots-checks-cliffs/g7-quays.jpg)): [ ] right [ ] too free [ ] still too strict
21. **Speed buttons** ([picture](../docs/progress/plots-checks-cliffs/u1-speed-buttons.jpg)): [ ] good [ ] elsewhere: ______
22. **A build begun short of stone waits behind the houses** ([picture](../docs/progress/plots-checks-cliffs/w1-started-short.jpg)): [ ] good [ ] it should get stone first
23. **Ramps** ([picture](../docs/progress/plots-checks-cliffs/r2-ramps-on-ground.jpg)): [ ] good [ ] change: ______
24. **Drawing a plot: a point catches a lane from 2.5 m.** [ ] fine [ ] further (3.5 m) [ ] closer (1.5 m)
25. **A shape in which no house fits stays until you bin it.** [ ] fine [ ] it should go by itself, with a word
26. **The trading ship loads stone and tiles before salted fish,** so the fish may never leave. [ ] leave it [ ] what is worth most first [ ] a share of each
27. **One house walks 140.1 m to the well; the limit is 140.** [ ] leave it [ ] allow 141 m
28. **Old switches, groups L to Q** ([the list](../docs/reports/old-switches.md)): letters that may go: ______

**To talk over with you, nothing started:**
- **Lanes, roads and where they meet**, together with the edging stones: you want to review these first. Nothing is built for it.
- **Godot 4.8:** the game is on 4.7.2. Nothing was tried.
- **Drawing people:** a picture marked up by you before anything is modelled; the line where water meets a hull or a stone, mirror images on the water, and spray. Ideas from the pages you sent, talked about only.
- **What a small town earns.** You wrote that 2 gold a day is little; then you chose only the sums on hover. Rents are as they were.

**To talk over some day, not jobs:** an archway between houses; gaps inside a ring of houses; upkeep or a limit for harbours and quays; roads, stairs and piazzas that join more smoothly.

## How the work went
**The time I told you on 26 December, and what it took** (counted from 02:47 UTC, when the table was made)

| job | told: in the game after | real |
|---|---|---|
| Rope toss (T5) | 0.75 h | 0.05 h |
| Quiet boats (Y1) | 1.25 h | 0.2 h |
| Waves at the shore (V14) | 1.5 h | 0.45 h |
| Berthing (Y2) | 2.25 h | 1.1 h |
| Houses' foot (Y3) | 3 h | 1.8 h (v1.432 at 04:35), 2 h with the mended gaps |
| Sea floor with depth (Y4) | 3.5 h | 1.1 h |
| Open sea and camera (Y5) | 4 h | 0.7 h |
| Your answers of that morning (Y6 to Y8, Y11, Y12) | not in the table | 05:06 to 07:42: 2.6 h for five jobs |
| Gorgona and the rope test (Y10, Y9) | not in the table | 06:13 to 07:52 for Gorgona: 1.7 h; the rope test: 07:42 to 08:46: 1.1 h |
| The winch without stopping (Y13) | not in the table | 08:50 to 09:26: 0.6 h, half of it waiting for the films |
| Last checks (Z1) | 5.5 h | about 6.7 h (09:30): eight more jobs came in between |
| This handoff | 6 h | about 6.8 h (09:35) |

Why faster: one version each instead of two or three rounds, six jobs side by side, and picture runs on GitHub's machines (4 minutes in the middle case). In the four jobs before that, 41 % of the time was waiting for a command to finish,
44 % thinking and writing, 15 % tests and the rest.

**Where the usage goes, counted a second time** ([report](../docs/reports/audit-2026-12-25/README.md)). In the two big jobs of the first count, half of all usage was reading old conversations again at full price after a long wait
(57 % for the net, 49 % for the speed job). In the six jobs since the rule "never wait longer than 4½ minutes" it was 0 to 30 %. The six together cost 14 units; the net alone cost 50. Most of the rest of that gain is "one version, then your word".

**Carrying on by itself after a usage limit (the trial):** a message to myself was booked for five minutes after each reset, and moved on each time. Since the trial began no limit stopped the work, so it has shown that the message
arrives and does no harm (04:47 UTC on 26 December), not yet that it saves a stopped run. Nothing extra was bought or switched on. The bookings are cancelled now.

