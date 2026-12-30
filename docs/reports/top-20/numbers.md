# TOP20: how it was counted, and every number

Belongs to [top-20.md](../top-20.md). Counted in the cloud, v1.572; the order here is by triangles.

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
- What was seen is painted twice (first only the distances, then the colours); that is why the order here counts it twice and the shadows once.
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
