Two things in the town's book, both Claude's own ideas: it draws and can be printed, and a town can have a window.

**The book as a real book (BOOK3)**

- The town's book has drawings now, in ink. The well on the first day, the first house, the first boat, the first pier, piazza, terrace wall and stairs, each church or chapel, a new town, and the town at 25, 50, 100 families and on.
- Every year ends with a drawing of the whole town, always from the same place, so you can leaf through and watch it grow.
- At most four drawings a year, and the one at the year's end. The last place is kept for something rare. Hunger, a family that left, a house taken down and a quiet season are never drawn.
- You notice nothing of it: no sound, no message, no flash. It is drawn in daylight; what happened late in the day is drawn the next morning. If nothing can be seen well from any side, there is no drawing.
- In the open book there is a new button, "A copy to print". It writes the whole book as a PDF for small pages (A5), with its drawings, in the game's own folder "books". The book then says where it lies, and a click on that opens the folder. An older copy is never written over.
- The first page has the town's name and its first and last year. Each year begins on a new page. While the town lives, the last page says "The book goes on."
- A town you started before this version gets drawings from now on. What happened earlier stays without one.
- The drawings lie in small files beside your saved games. If one is missing or broken there is just no drawing, and nothing else happens.
- No number in the game has changed, and the words of the book are the same.
- Numbers to turn: `data/town_book.json`, "drawing" (what is drawn, how many a year, from where) and "printed" (the page, the letters, the words).
- Known: a town on an island far from where you look can be drawn without its terrace walls.

**One window, all the years (WINDOW1)**

- A town can have a window now. Open the town's book: at the top left of its page is a small window with shutters. Click it, move the map until you like what you see in the frame, and click "This is my window".
- From then on the game takes that same picture once every season, at the same hour of the day. No buttons, signs or outlines are in it.
- Later the small window opens the pictures. Leaf with the arrows, the arrow keys or the wheel. The frame stands still and the next picture comes softly over the last, so you see only what has changed. Below it stand the season and the year, nothing else.
- "Another window" chooses a new view. A new row begins, and the old one is kept.
- Nothing is announced: no sound, no message. The town starts with a picture on the day you choose the view. Earlier years have none.
- Each picture is taken in ten strips, one in each picture of the game, so that you should not feel it. If the hour is missed, it is taken on a later day of the same season.
- The pictures are plain .jpg files in the folder "windows" beside your saved games, about 0.3 MB each: about 25 MB for twenty years of one town. If one is lost there is an empty sheet in its place, and nothing else happens.
- No rule and no number of the game has changed.
- Numbers to turn: `data/town_window.json` (size of the picture, strips, how softly one follows the other, the words).
- Picture of the drawings: `docs/progress/adam-feedback-2026-12-29/book3-drawings.jpg`; six years in one window: `docs/progress/adam-feedback-2026-12-30/window-row.jpg`.
