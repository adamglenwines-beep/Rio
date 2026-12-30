# The twenty dearest things we draw (TOP20, 30 December 2026)

**The count is done; the milliseconds of his PC are still to come, and they decide the order.** Nothing was changed: no model, no setting, no look.

## In short
- **Window shutters come first in nearly every picture:** 17 to 24 of every 100 triangles the card works through. Each leaf has up to 872 (the tall ones 1,108), every slat a shape of its own, and Godot keeps them all until 375 to 530 m away. At the usual height a leaf is 11 dots wide and 34 high.
- **All small parts of houses together** (shutters, windows, doors, flowers, trims) take more than a third at every height, in both towns.
- **The twenty in the table take 79 of 100.** The next ones each take about 1 or less.
- **Close by, most of the work is for shadows:** at 22 m the made town `late` has 1.3 million triangles in the picture and 6.9 million more for its shadows, because each thing near by is drawn into up to four shadow pictures, also what stands outside the picture and might throw a shadow into it.
- **At 60 m exactly, shutters still throw shadows; a step further off they do not** (`thin.from` in `godot/data/sun_shadows.json`). At his usual height that one number is worth 0.9 to 1.7 million triangles.
- **Big batches work against us:** the stones of walls, the feet of houses, the bushes on the cliffs and the rocks on the hills are drawn in batches. A batch is drawn whole, however little of it is in the picture. And all of it is as fine as its nearest piece needs, so far bushes and rocks get the shape meant for near ones.
- **Triangles are not milliseconds.** The sea and the ground have few triangles and are still dear, because of their paint. Earlier tests on his PC: small parts of houses 5.8 ms, trees 0.7, people 0.6; shadows of small parts only 0.5. So a long row in this table may turn out cheap. Hence the test.

## The twenty, by triangles

"Share" = of all the triangles the graphics card works through for one picture, in per cent, the middle of the two towns: close by (22 m) / usual height (60 m) / from high up (120 m). "Drawn" and "for shadows" = triangles at the usual height, in thousands, `late` / town270. The places are the count's; **they will be put in the order of the ms when his PC has answered.**

| | | What | One piece has | Share, % | Drawn | Again for shadows | Orders | **Card, ms** | **Processor, ms** |
|---|---|---|---|---|---|---|---|---|---|
| 1 | ![](top-20/window-shutters.jpg) | **Window shutters** | one leaf 752 to 1,108, a poor one 440 | 17 / 22 / 17 | 434 / 557 | 941 / 1,743 | 471 / 932 | | |
| 2 | ![](top-20/stones-of-terrace-and-garden-walls.jpg) | **Stones of terrace and garden walls** | one stone 48 | 14 / 10 / under 1 | 459 / 511 | 7 / 11 | 83 / 153 | | |
| 3 | ![](top-20/feet-of-houses.jpg) | **Feet of houses (plinth, corner stones)** | one 2.4 m piece 744 | 12 / 6 / 6 | 170 / 268 | 175 / 272 | 48 / 53 | | |
| 4 | ![](top-20/windows.jpg) | **Windows (glass, frame, stone edge)** | wall piece with glass 640, stone edge 220 to 700 | 9 / 5 / 9 | 217 / 331 | 1 / 7 | 113 / 197 | | |
| 5 | ![](top-20/rocks-on-the-hills-and-in-the-sea.jpg) | **Rocks on the hills and in the sea** | one rock 432 | 3 / 5 / 6 | 285 / 168 | 45 / 46 | 93 / 96 | | |
| 6 | ![](top-20/bushes-on-the-cliffs.jpg) | **Bushes on the cliffs** | one bush up to 534 | 1 / 2 / 10 | 116 / 137 | 0 / 0 | 6 / 7 | | |
| 7 | ![](top-20/market-stalls-and-their-goods.jpg) | **Market stalls and their goods** | a stall 3,006, a pile of baskets 7,344 | 4 / 3 / 2 | 65 / 100 | 65 / 160 | 72 / 140 | | |
| 8 | ![](top-20/goods-and-gear-in-yards-and-on-boats.jpg) | **Goods and gear in yards and on boats** | lobster pot 4,750, group of barrels 5,212, fish crate up to 4,498 | 3 / 3 / 2 | 82 / 105 | 97 / 179 | 121 / 206 | | |
| 9 | ![](top-20/the-ground.jpg) | **The ground** | one tile up to 8,712 | 2 / 2 / 3 | 50 / 49 | 102 / 103 | 57 / 61 | | |
| 10 | ![](top-20/small-windows.jpg) | **Small windows** | wall piece 552, stone edge 220 to 700 | 3 / 1 / 3 | 57 / 80 | 0 / 0 | 40 / 46 | | |
| 11 | ![](top-20/the-sea.jpg) | **The sea** | one sheet of 85,000 to 123,000 | 2 / 2 / 2 | 104 / 104 | 0 / 0 | 1 / 1 | | |
| 12 | ![](top-20/stone-pines.jpg) | **Stone pines** | trunk 4,355, crown 5,772, far crown 1,924 | 1 / 2 / 2 | 17 / 55 | 113 / 107 | 27 / 28 | | |
| 13 | ![](top-20/grass-and-bushes-on-the-hills.jpg) | **Grass and bushes on the hills** | one clump up to 520 | 2 / 2 / 1 | 120 / 79 | 0 / 1 | 140 / 143 | | |
| 14 | ![](top-20/roof-tiles-close-by.jpg) | **Roof tiles close by (every tile a shape)** | one roof 3,000 to 7,100 | 2 / 2 / under 1 | 63 / 29 | 121 / 73 | 60 / 34 | | |
| 15 | ![](top-20/cottages.jpg) | **Cottages** | 11,000 to 26,000 | under 1 / 2 / 2 | 0 / 120 | 0 / 217 | 0 / 86 | | |
| 16 | ![](top-20/wooden-dock.jpg) | **Wooden dock** | end piece 13,320 | under 1 / 2 / 2 | 41 / 56 | 71 / 99 | 47 / 60 | | |
| 17 | ![](top-20/flowers-in-window-boxes.jpg) | **Flowers in window boxes** | one box 1,167 to 3,014 | under 1 / 2 / 2 | 103 / 113 | 0 / 0 | 16 / 20 | | |
| 18 | ![](top-20/people-on-the-lanes.jpg) | **People on the lanes** | one person up to 8,610 close by, 1,099 further off | under 1 / 1 / 2 | 3 / 96 | 6 / 115 | 8 / 29 | | |
| 19 | ![](top-20/gozzi-under-sail-and-moored.jpg) | **Gozzi under sail and moored** | hull 5,009, sail and mast 1,408 | under 1 / 1 / 2 | 27 / 15 | 34 / 181 | 13 / 26 | | |
| 20 | ![](top-20/house-doors.jpg) | **House doors** | wall piece up to 1,251, stone arch up to 916 | 1 / under 1 / 2 | 43 / 34 | 1 / 1 | 95 / 82 | | |

## What could be done, and what he would see of it

None of this is built. "From 40 m" = once the camera is so far from the thing. The last column is what Claude expects; pictures of old beside new come before any of it goes into the game.

| What | What could be done | What he would see |
|---|---|---|
| Window shutters | First the cheap way: let Godot's own simpler leaf (232) come from about 40 m, one number for the kind, and no shadow of its own from about 44 m on. If the slats suffer: slats as a picture on a flat board | From the usual height hardly anything ([picture of simpler house parts](../progress/adam-feedback-2026-12-28/hi1-shapes-houses.jpg)). The hair-thin shadow line of an open shutter goes a little sooner |
| Stones of terrace and garden walls | From about 40 m stones of 12 to 20 triangles; the stones' shadows from the plain wall behind them | Corners of stones a little squarer, if one looks for it |
| Feet of houses (plinth, corner stones) | Its own bumps in a picture and a flat piece from 40 m; batches for each street in place of a whole town, so that what is out of sight is left out | Nothing from the usual height; close by it stays as it is |
| Windows (glass, frame, stone edge) | The simpler frame and stone edge that Godot has ready, from about 40 m (today not before 350 to 1,900 m) | Next to nothing: the edge of a stone frame is one or two dots there |
| Rocks on the hills and in the sea | Smaller batches, so that far rocks get the simpler shape that Godot has ready | Nothing |
| Bushes on the cliffs | Smaller batches, and a plainer bush from 60 m; today a whole stretch of coast is drawn as finely as its nearest bush | From high up nothing; the leaves have to be looked at |
| Market stalls and their goods | Baskets and fruit woven in a picture, not in triangles; one shape for the shadow | Close by a flatter weave |
| Goods and gear in yards and on boats | The five heaviest made anew under the limit below | Close by a little plainer |
| The ground | Little to win in triangles. Its cost is paint (see late-town-frames.md) | - |
| Small windows | The same as the windows | Next to nothing |
| The sea | Done already (SEA5). Its cost is paint | - |
| Stone pines | A plainer trunk from 40 m (today from 199 m) | Nothing |
| Grass and bushes on the hills | Smaller batches, or shorter reach for the heaviest bushes | Fewer small bushes far off |
| Roof tiles close by (every tile a shape) | No shadow from single tiles (the plain roof can throw it); one kept shape for equal roofs: they fill the most memory of all | Nothing, or a slightly straighter shadow edge under the eaves |
| Cottages | Under the limit below, and one shape for its shadow close by too | Little |
| Wooden dock | Bolts, ropes and weed left out from 40 m; fewer paints | Nothing from the usual height |
| Flowers in window boxes | Good already: 3 to 5 times lighter from 46 m. Could begin at 35 m | A little fewer petals |
| People on the lanes | Known: nobody drawn at all saves 0.6 ms. Leave them | - |
| Gozzi under sail and moored | A plainer hull from 40 m, for its shadow too | Nothing |
| House doors | A plainer arch from 40 m | Next to nothing |

## A triangle limit to suggest for each kind of new model
The thought behind it: one metre is 58 dots wide in the picture at 22 m, 21 at 60 m and 11 at 120 m. A triangle smaller than about four dots shows nothing and still costs. A shutter leaf (half a metre by 1.6 m) covers some 360 dots at the usual height and has 872 triangles.

| Kind | Close by, at most | From 40 m | From 100 m | Different paints |
|---|---|---|---|---|
| Part of a house that is there hundreds of times (shutter, window, door, lamp, pipe) | 300 | 100 | 20 | 1 or 2 |
| Piece of a house wall or its foot | 200 | 40 | 10 | 1 |
| Stones laid by the thousand | 48 | 16 | 12 | 1 |
| Flowers, pots | 1,500 | 400 | 150 | 1 |
| Goods and gear (basket, crate, barrel, net) | 1,500 | 400 | 100 | 1 or 2 |
| Market stall with its goods | 4,000 | 1,200 | 400 | 3 |
| Shrine, well, small monument | 4,000 | 1,000 | 300 | 3 |
| Building there once or twice (osteria, storehouse, church, cottage) | 12,000 | 5,000 | 2,000 | 6 |
| Dock, for each 5 m | 4,000 | 1,500 | 500 | 3 |
| Boat with its rig | 6,000 | 2,500 | 800 | 2 |
| Tree: trunk / crown | 2,000 / 5,000 | 700 / 5,000 | 200 / 1,900 | 1 / 1 |
| Bush, tuft | 300 | 120 | 40 | 1 |
| Rock in the sea | 432 | 216 | 60 | 1 |
| Person | 5,000 | 1,100 | 300 | 1 |

- **The limit "from 40 m" is the one that matters**, because that is where he plays. Godot makes the simpler shapes itself, but for slats, bars and carved edges far too carefully: look at what distance it really changes over (`godot/tests/qa/top20_count.gd` tells), and set it by hand where it is too late.
- **The shadow:** at most a quarter of the triangles, in one piece. Close by nearly everything is drawn for the shadows up to four times.
- These are Claude's suggestions, from the count alone. The ms may change them.

## Does the count add up?

Yes. With everything hidden Godot reports nothing drawn at all, so nothing was forgotten. The parts one by one, added up, against Godot's own total for the same picture:

| Town, height | Godot's total, seen + for shadows | The parts added up | Apart | With every copy counted | Drawing orders: Godot / added up |
|---|---|---|---|---|---|
| late, 22 m | 7,084,210 | 7,078,918 | 0.07 % | **8,220,451** | 6,034 / 6,040 |
| late, 60 m | 4,551,155 | 4,549,235 | 0.04 % | **5,464,982** | 2,708 / 2,711 |
| late, 120 m | 3,626,861 | 3,626,861 | 0.00 % | **5,105,378** | 2,660 / 2,656 |
| town270, 22 m | 8,678,360 | 8,674,352 | 0.05 % | **10,414,830** | 7,768 / 7,747 |
| town270, 60 m | 7,413,438 | 7,412,190 | 0.02 % | **8,413,877** | 4,371 / 4,374 |
| town270, 120 m | 6,727,903 | 6,727,903 | 0.00 % | **8,264,251** | 3,628 / 3,615 |

- **Why the bold number is higher:** when one drawing order draws a whole batch of equal pieces (stones, bushes, rocks) and the piece also has simpler shapes, Godot 4.8 counts it once in its own total, not times the number of copies. The card has to draw every copy. So every "triangles in the picture" the game or an older report gives is too low, by 14 to 41 per cent in these six pictures. The tool puts that right, batch by batch.
- What was seen is painted twice (first only the distances, then the colours); that is why "share" counts it twice and the shadows once.
- The small gap between the two totals comes from things that move or fade between two looks. Orders differ by a few because Godot joins equal pieces a little differently when all are there.
- The tool: `godot/tests/qa/top20_count.gd` (names: `top20_names.gd`). It hides everything, shows one asset after the other and reads Godot's own numbers. Same places and heights as the earlier tests: the well of the biggest town, 22, 60 and 120 m, ten in the morning, High, 1920 x 1061. The numbers do not depend on the machine, so they hold for his PC. **No time was measured in the cloud.**
- Not counted: pictures (textures) in the card's memory, what an asset covers on the screen (its paint), and what it costs the processor to move it.
- In `late` at 22 m the camera stands close behind a roof that fills almost half of the picture (the same place as in all earlier tests). So little of the town is seen there, and the shadows weigh all the more.
- The small pictures only show which thing is meant. People and doors are lightened; the cottage is an older picture from above.

## Every number: both towns, three heights

Thousands of triangles seen + again for shadows. Copies = pieces drawn at the usual height (a batch is drawn whole, also what lies outside the picture). Memory = its shapes in the card's memory, without its pictures.

| What | Kind | late 22 m | late 60 m | late 120 m | town270 22 m | town270 60 m | town270 120 m | Copies, 60 m | Memory, MB |
|---|---|---|---|---|---|---|---|---|---|
| Window shutters | small parts of houses | 26 + 1,585 | 434 + 941 | 766 + 0 | 55 + 1,918 | 557 + 1,743 | 1,157 + 0 | 512 / 676 | 1.1 |
| Stones of terrace and garden walls | laid stones | 244 + 1,165 | 459 + 7 | 19 + 0 | 258 + 884 | 511 + 11 | 88 + 0 | 9,555 / 10,780 | 0.0 |
| Feet of houses (plinth, corner stones) | walls of houses | 160 + 672 | 170 + 175 | 174 + 171 | 268 + 1,073 | 268 + 272 | 270 + 268 | 417 / 517 | 0.3 |
| Windows (glass, frame, stone edge) | small parts of houses | 29 + 779 | 217 + 1 | 376 + 0 | 45 + 1,054 | 331 + 7 | 665 + 0 | 394 / 554 | 0.4 |
| Rocks on the hills and in the sea | rocks and cliffs | 110 + 174 | 285 + 45 | 373 + 45 | 57 + 165 | 168 + 46 | 255 + 45 | 669 / 399 | 0.1 |
| Bushes on the cliffs | plants | 7 + 0 | 116 + 0 | 529 + 0 | 120 + 0 | 137 + 0 | 529 + 0 | 297 / 310 | 0.3 |
| Market stalls and their goods | stalls and goods | 81 + 214 | 65 + 65 | 57 + 57 | 106 + 378 | 100 + 160 | 106 + 144 | 25 / 43 | 2.4 |
| Goods and gear in yards and on boats | stalls and goods | 44 + 206 | 82 + 97 | 77 + 78 | 49 + 318 | 105 + 179 | 98 + 134 | 66 / 92 | 4.1 |
| The ground | sea and ground | 42 + 140 | 50 + 102 | 91 + 112 | 42 + 139 | 49 + 103 | 91 + 112 | 16 / 16 | 3.8 |
| Small windows | small parts of houses | 0 + 230 | 57 + 0 | 105 + 0 | 0 + 316 | 80 + 0 | 197 + 0 | 111 / 140 | 0.2 |
| The sea | sea and ground | 123 + 0 | 104 + 0 | 85 + 0 | 123 + 0 | 104 + 0 | 85 + 0 | 1 / 1 | 2.5 |
| Stone pines | trees | 3 + 99 | 17 + 113 | 78 + 120 | 45 + 125 | 55 + 107 | 69 + 117 | 10 / 34 | 0.3 |
| Grass and bushes on the hills | plants | 151 + 3 | 120 + 0 | 63 + 0 | 46 + 3 | 79 + 1 | 53 + 0 | 5,247 / 3,326 | 0.2 |
| Roof tiles close by (every tile a shape) | roofs | 3 + 279 | 63 + 121 | 25 + 25 | 3 + 158 | 29 + 73 | 24 + 24 | 20 / 10 | 28.9 |
| Cottages | buildings | 0 + 0 | 0 + 0 | 0 + 0 | 0 + 239 | 120 + 217 | 159 + 217 | 0 / 8 | 5.5 |
| Wooden dock | buildings | 0 + 91 | 41 + 71 | 57 + 71 | 7 + 109 | 56 + 99 | 54 + 99 | 40 / 67 | 4.1 |
| Flowers in window boxes | small parts of houses | 24 + 0 | 103 + 0 | 75 + 0 | 44 + 0 | 113 + 0 | 100 + 0 | 93 / 137 | 1.0 |
| People on the lanes | people | 0 + 5 | 3 + 6 | 9 + 9 | 54 + 126 | 96 + 115 | 138 + 138 | 3 / 93 | 1.8 |
| Gozzi under sail and moored | boats | 0 + 35 | 27 + 34 | 30 + 30 | 0 + 18 | 15 + 181 | 87 + 319 | 10 / 6 | 0.7 |
| House doors | small parts of houses | 5 + 144 | 43 + 1 | 91 + 0 | 10 + 101 | 34 + 1 | 88 + 0 | 55 / 45 | 0.7 |
| Carob trees | trees | 2 + 27 | 18 + 67 | 66 + 89 | 27 + 45 | 28 + 57 | 55 + 89 | 10 / 16 | 0.5 |
| Shrines | buildings | 25 + 74 | 25 + 33 | 35 + 21 | 21 + 119 | 46 + 68 | 53 + 41 | 2 / 4 | 2.2 |
| Scaffolds of building sites | buildings | 0 + 0 | 0 + 0 | 0 + 0 | 0 + 71 | 0 + 268 | 140 + 268 | 0 / 0 | 0.3 |
| Cliff faces | rocks and cliffs | 5 + 28 | 33 + 64 | 51 + 74 | 5 + 28 | 33 + 64 | 51 + 74 | 12 / 12 | 2.9 |
| Osteria | buildings | 22 + 44 | 22 + 22 | 22 + 22 | 22 + 136 | 47 + 70 | 47 + 68 | 1 / 6 | 1.2 |
| Bands and trims on walls | small parts of houses | 1 + 110 | 29 + 55 | 50 + 0 | 1 + 89 | 26 + 85 | 62 + 0 | 347 / 243 | 0.0 |
| Loose stones on the cliffs | rocks and cliffs | 5 + 45 | 25 + 50 | 43 + 61 | 15 + 57 | 28 + 50 | 46 + 61 | 682 / 789 | 0.0 |
| Fishing gozzi with net and crew | boats | 37 + 95 | 48 + 46 | 63 + 32 | 0 + 0 | 0 + 13 | 13 + 43 | 39 / 2 | 1.5 |
| Balconies | small parts of houses | 2 + 97 | 28 + 18 | 47 + 18 | 4 + 89 | 25 + 24 | 57 + 24 | 49 / 43 | 0.2 |
| Stables | buildings | 0 + 55 | 14 + 28 | 28 + 28 | 28 + 55 | 28 + 35 | 28 + 35 | 1 / 2 | 1.2 |
| Pots and flowers on balconies | small parts of houses | 6 + 0 | 65 + 0 | 55 + 0 | 9 + 0 | 37 + 0 | 37 + 0 | 26 / 20 | 2.6 |
| Storehouse | buildings | 0 + 36 | 12 + 24 | 24 + 24 | 0 + 72 | 24 + 48 | 35 + 48 | 1 / 2 | 0.8 |
| Trade post | buildings | 19 + 78 | 19 + 19 | 19 + 19 | 0 + 39 | 19 + 19 | 19 + 19 | 1 / 1 | 1.2 |
| Corner stones of houses | walls of houses | 1 + 21 | 5 + 12 | 8 + 0 | 5 + 97 | 32 + 85 | 56 + 0 | 70 / 345 | 0.1 |
| Paving of lanes, yards and piazzas | sea and ground | 8 + 28 | 12 + 8 | 12 + 8 | 18 + 64 | 26 + 26 | 34 + 26 | 18 / 41 | 8.7 |
| Cut earth faces | sea and ground | 9 + 0 | 16 + 0 | 18 + 0 | 29 + 0 | 48 + 0 | 60 + 0 | 6 / 10 | 10.7 |
| Pots at doors, sills and walls | small parts of houses | 5 + 3 | 38 + 2 | 36 + 0 | 10 + 4 | 32 + 3 | 27 + 0 | 32 / 35 | 1.8 |
| Other small things made in code | other | 1 + 22 | 6 + 6 | 5 + 5 | 19 + 84 | 24 + 28 | 25 + 28 | 11 / 90 | 2.3 |
| Churches | buildings | 0 + 29 | 0 + 14 | 14 + 14 | 0 + 57 | 21 + 36 | 21 + 36 | 0 / 2 | 1.5 |
| Big boats | boats | 0 + 6 | 6 + 6 | 6 + 6 | 0 + 3 | 3 + 77 | 53 + 77 | 1 / 0 | 1.3 |
| Wells and cisterns | buildings | 4 + 13 | 4 + 4 | 2 + 2 | 7 + 49 | 19 + 43 | 27 + 42 | 1 / 4 | 0.8 |
| Window boxes (the box itself) | small parts of houses | 0 + 34 | 7 + 17 | 16 + 0 | 0 + 41 | 7 + 41 | 30 + 0 | 12 / 12 | 0.1 |
| Oleanders | trees | 0 + 24 | 9 + 30 | 10 + 36 | 5 + 8 | 7 + 20 | 11 + 36 | 12 / 12 | 0.2 |
| Stones of quays and breakwalls | laid stones | 0 + 0 | 0 + 0 | 0 + 0 | 29 + 130 | 38 + 1 | 1 + 0 | 0 / 782 | 0.0 |
| Pipes and gutters | small parts of houses | 0 + 33 | 9 + 20 | 18 + 0 | 1 + 34 | 9 + 29 | 21 + 0 | 104 / 104 | 0.0 |
| Plants at the foot of walls | plants | 17 + 0 | 30 + 0 | 4 + 0 | 22 + 0 | 29 + 0 | 9 + 0 | 484 / 566 | 1.3 |
| Rubble at the foot of houses | laid stones | 22 + 0 | 25 + 0 | 4 + 0 | 23 + 0 | 23 + 0 | 7 + 0 | 290 / 250 | 0.6 |
| Cypresses | trees | 9 + 17 | 6 + 15 | 10 + 20 | 2 + 21 | 6 + 20 | 12 + 23 | 12 / 14 | 0.2 |
| House stairs | small parts of houses | 7 + 23 | 8 + 6 | 8 + 6 | 11 + 36 | 11 + 9 | 11 + 9 | 164 / 226 | 0.0 |
| Fig trees | trees | 3 + 16 | 10 + 16 | 11 + 23 | 6 + 6 | 9 + 11 | 10 + 21 | 10 / 10 | 0.2 |
| Boatyard | buildings | 0 + 9 | 6 + 7 | 7 + 7 | 7 + 31 | 13 + 22 | 15 + 22 | 6 / 12 | 0.5 |
| Oil press | buildings | 0 + 17 | 8 + 8 | 8 + 8 | 0 + 17 | 0 + 25 | 17 + 25 | 1 / 0 | 4.0 |
| Palms | trees | 10 + 41 | 4 + 4 | 3 + 3 | 2 + 2 | 2 + 7 | 7 + 9 | 8 / 6 | 0.1 |
| Dockhouse | buildings | 0 + 11 | 11 + 11 | 11 + 11 | 0 + 10 | 5 + 5 | 5 + 5 | 1 / 1 | 0.7 |
| Lime kiln | buildings | 5 + 9 | 5 + 5 | 5 + 5 | 0 + 19 | 5 + 14 | 9 + 14 | 1 / 1 | 0.3 |
| Boulders | rocks and cliffs | 5 + 19 | 5 + 5 | 5 + 5 | 5 + 19 | 5 + 5 | 5 + 5 | 1 / 1 | 1.9 |
| *Everything* | | 1,288 + 6,932 | 3,048 + 2,417 | 3,833 + 1,272 | 1,687 + 8,728 | 3,760 + 4,654 | 5,478 + 2,786 | | |
