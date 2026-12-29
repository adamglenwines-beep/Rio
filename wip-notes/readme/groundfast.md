The ground costs the graphics card less at High, and looks the same (GROUND5).

- Paving, lanes and piazzas: the depth between the stones was looked for in 10 to 28 steps at every dot, though the shift is only one or two dots on the screen. Now it takes as many steps as the shift needs, mostly two to four.
- The paving is laid twice, turned against itself, so that it does not repeat. Every dot read the pictures of both. Now only the one that shows is read.
- Every dot of a piazza asked up to 24 walkways and 6 worn tracks how far away they are. Now they are painted once into a small picture from above, and painted again only when something on the piazza changes (`scripts/trodden.gd`).
- Open ground: the bumps of grass and of dry earth are read only where that kind shows, and what lies under a trodden way is not read at all. It saves only about a tenth of the reading, so little is to be expected from 60 m up.
- With the soft dark in corners on, every dot is painted twice. The ground is now worked out only once from 10 m on. Before, that was from 30 m on, so close by everything was done twice. The number is in `data/less_painting.json`, `first_pass`, `ground_near`.
- Measured on Adam's PC at High in the made town `late` (tests 048 and 049), the whole picture: close by 36.4 to 34.4 ms. From 60 m and 120 m up it brings nothing (42.8 and 42.9; 49.8 and 50.0).
- After loading a town, the game is slower for up to a minute. It works out the day's walks and the boats' ways. Since v1.538 most of that is kept in the save. A save made by an older version still needs it once.
