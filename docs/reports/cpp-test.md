# The C++ test (O15, 28 December 2026)

**C++ works and gives exactly the same game, but it makes a picture only about 2 ms shorter in the big towns. Four small mends in the scripts we already have do more for the slow moments at 10x, and cost him nothing.**

Everything here lies on a side branch (`wt-cpp2`, from v1.499). Nothing of it is in the game.

## Where the time goes, and what C++ could take away at most
Milliseconds of one picture, 1x / 10x, computing only, one GitHub machine. Marked * = my estimate, not tried.

| part | town270 | town630 | C++ could take away at most |
|---|---|---|---|
| Carriers, people and carts, drawn walking | 7.5 / 4.1 | 11.2 / 7.9 | about half* |
| Waves under the boats, and wakes | 2.7 / 2.7 | 3.7 / 3.9 | **tried: 1.8** |
| Fishing and trading boats | 1.9 / 1.9 | 6.0 / 5.0 | about 1* (many small rules, much of it handed to the engine) |
| Planning the boats' ways | 0.2 / 0.4 | up to 4 / 2.0 | done sooner, not cheaper in each picture* |
| Families' day | 0.1 / 0.2 | 0.1 / 1.0 | 0.5* |
| The live day's hours | 0.1 / 0.3 | 0.1 / 0.5 | 0.4* |
| Finding ways, the walking map | under 1 | about 1 | up to a fifth of the longest pictures* (first trial: 5 to 20 times faster) |

The live day, which we took for the best candidate, is next to nothing. The carriers and people cost more than the waves, but half of that is the engine's. The waves are pure sums, the same at both speeds, and easy to cut out. So they were written in C++.

## Old and new
A usual picture / one in ten is over / the longest, in ms. "Mended" = the four mends below, no C++.

| | today | waves in C++ | scripts mended | both |
|---|---|---|---|---|
| `late`, 1x | 6.1 / 11 / 59 | 5.9 / 8 / 26 | 6.1 / 9 / 38 | 5.9 / 8 / 24 |
| town270, 1x | 13.8 / 25 / 65 | 12.0 / 23 / 54 | 13.8 / 22 / 73 | 12.0 / 20 / 60 |
| town630, 1x | 23.7 / 48 / 154 | 21.4 / 48 / 147 | 23.0 / 38 / 158 | 21.3 / 34 / 91 |
| `late`, 10x | 5.4 / 9 / 91 | 4.9 / 8 / 91 | 5.5 / 9 / 85 | 4.9 / 8 / 84 |
| town270, 10x | 11.2 / 25 / 282 | 9.1 / 21 / 280 | 10.8 / 21 / 194 | 9.2 / 19 / 186 |
| town630, 10x | 23.7 / 53 / 673 | 21.8 / 52 / 671 | 23.0 / 40 / 497 | 20.9 / 38 / 496 |

- The first two numbers: all on one machine, the four ways in turns of a dozen pictures. On a second, slower machine both gained more: C++ about 4 ms in the big towns, the mends up to 10 in town630.
- The longest at 10x: two whole days for each way by itself, twice, each town on a machine of its own. The longest at 1x is partly luck.
- Whole days of town630 show the mends better, because a redraw begun one way also ends that way: a usual picture 42 to 43 ms today, 38 to 42 with C++, **31 to 32 mended**, 29 to 30 with both. Pictures over 100 ms: about 320, 290, **170**, 155.
- The sums for the waves alone are 3 to 7 times faster in C++.

**The same game:** two days in each town end in the same word for coin, goods, families, levels, houses, crates and loads. So does the scripted game of 92 days with everything on (0acf1700, houses 39d3b8c3). 180,000 heights of the sea and 68,000 boats at rest or under way were compared to the last digit: none differs.

## The cheaper answer: four mends in the scripts
At 10x the biggest single thing was working out how high the ground is along everybody's way: about a quarter of a picture in town630. It asked the same questions over and over:
1. **Which quays are there?** Looked up anew for every spot, through all buildings. Now once for each way.
2. **Which steps does each piazza have?** All buildings were compared again for every piazza. Now once a picture.
3. **Is this spot on a levelled place?** Every levelled place was tried. Now only those close by.
4. **How many plots has this town?** (the line in the bar) The wells were searched again for every plot. Now once.

About 25 lines, no new files for him, same results.

A correction to `big-towns.md`: the boats' ways in town630 (4 ms) are not checked again for nothing. After loading, the ways of 246 boats are really being planned, a little in each picture, for one and a half to two and a half minutes. Then it costs 0.2 ms. Step 3 there would not help.

## What C++ cannot help
**Drawing.** At his level High the graphics card sets the pace (50 ms in the usual view); no C++ changes that. Also not the part of every script that only hands things to the engine.

## What it costs him
- **One compiled file for each kind of computer** (Windows 1.3 MB; Linux and Mac their own). He installs nothing. The Windows file is made but has never been started on a Windows PC. A virus scanner may object to it.
- **Rules that are harder to change:** these 190 lines exist twice, in C++ and in the script, and must be changed in both and compared each time.
- **One more step before publishing:** build the file again after each such change; without that, the old rule goes on in C++.

## Recommendation
**Put the four mends into the next version and leave C++ out for now; take it up again, with the waves and the walking figures together, only if 1x in towns of 300 families and more is still too slow once the graphics card has been relieved.**
