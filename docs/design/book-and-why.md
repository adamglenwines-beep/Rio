# The town's book and window, one person's day, and saying why

A part of `DESIGN.md`, moved here word for word on 3 January 2027 (ARCH2). When a decision here changes, change it here in the same commit. The core and the list of parts: `DESIGN.md`.

## The town's book (BOOK1, 29 Dec 2026)

Each town has a small book that writes itself: the first family, the first boat, a hungry week, the year's end. Adam left it to Claude ("Again, only if you want").

- **Always true.** A line is written only for something that happened in this very game. What the game cannot know for certain (a reason, a feeling, a name that is not sure) is left out.
- **It is not a tool.** No statistics, no goals, no rewards, and no notice when a line is written: only a small ribbon on its button, beside the date.
- It only listens, once a week. It never changes anything in the game. Saved with the game; New game empties it; each town has its own.
- (BOOK2) Only the very first good has a line of its own. The later ones are told together at the year's end ("New this year: oil and cloth."), with the rarest thing that found no room in its week.
- (BOOK2) The family that came first is the thread: how long they have been here, their house growing, the day they leave. Only as long as the game is certain that it is still them in the same house without a break; after that the book never names them again.
- At most two lines a week, the rarer thing first. The same wording never comes twice within a year. Words and numbers: `godot/data/town_book.json`.
- The page is the sea chart's paper and ink, one year at a time. A click on a line about a place that still stands goes there.

### Its drawings, and the copy to print (BOOK3, 29 Dec 2026)
- A few lines of the book have an ink drawing: the well on the first day, the first house, boat, pier, piazza, terrace wall and stairs, a church, a new town, the town at 25, 50, 100 families. Each year ends with the whole town, seen from the same place every year.
- **At most four a year and the year's end**; the fourth place is kept for something rare. Never drawn: hunger, a family that left, a house taken down, a quiet season.
- **Nothing is staged and nothing is announced.** The drawing is made from the town as it stands, in daylight, at most two weeks after the thing happened. If it cannot be seen well from anywhere, there is no drawing.
- A drawing is a list of pen strokes, not a picture put through a filter: the page and the print draw the same strokes, each as finely as it can.
- The drawings lie beside the saved games (`user://saves/drawings`), the save holds only their names. A missing or broken one is simply not there.
- "A copy to print" writes the book as a PDF (A5, the letters and drawings packed in) into `user://books`. An older copy is never written over. While the town lives, its last page says "The book goes on."
- Files: `godot/scripts/book_art.gd` (what and when), `book_spot.gd` (from where), `book_eye.gd` (the small view), `book_pen.gd` (the pen), `book_pdf.gd` (the print). Words and numbers: `godot/data/town_book.json`, "drawing" and "printed".

## The town's window (WINDOW1, 30 Dec 2026)
The player chooses one view of a town, from the town's book, and the game takes that same picture once every season, in the same light (WINTER1: in winter that is earlier on the clock). Leafing through them, the frame stands still and only the town changes; below
stand the season and the year, nothing else. It never announces itself, counts nothing and changes no rule. What it wants to be and how it is made: `claude/one-window.md`.

## One person's day (DAY1, 29 Dec 2026)

Click somebody who is walking, and the camera goes with them until you let them go. Adam left it to Claude to shape.

- **No tool, no button, no notice.** A hand over somebody who walks is the only hint. It only watches: nothing in the game changes because somebody is followed.
- **Always true, as the book is.** One line says who it is and what they do, and the day so far stands above it. No first name, no age, no mood, no thought, no numbers.
- **Who somebody is.** Carriers, shoppers, porters and men with a rod have a name in the rules (`p2:<house>/<floor>`): the same name is the same person, all day. A walk for water, to a stall or to pick
  belongs to a house: it is one errand, and the next one that day is said to be nobody's in particular (it is not followed). In a house with a boat, the one of the boat and whoever carries while it is out are two people.
- **The camera is calm and never inside anything.** Behind and above, as the lane allows, and rather from the side than from right above; it tries its own way a few seconds ahead and goes up over the roofs in time. The player may turn and zoom; moving the map lets go.
- **When they go indoors, you wait outside.** It does not look for somebody more interesting.
- Not in the first version: mules, carts, boats. Rules `godot/scripts/one_day.gd`, camera and words on the screen `one_day_view.gd`, how high everything stands `one_day_roofs.gd`, words and numbers `godot/data/one_day.json`.

## Saying why (WHY2, 30 Dec 2026)

When something is wrong, the game names the real cause where the player looks, and one click goes to what mends it.

- **What stops the town is seen without pointing.** Three first-time players out of three waited for families that could not come, for want of stone and wood. So one small sign stands over the free plots, with pictures and "0/1". It is calm once somebody makes the goods, and gone when they are there.
- **A message that is not true every time is not read.** "Ready to upgrade" is said only when the town can pay; what is missing is said once, not for every house.
- **One short line, and no new box.** In the house card it stands under the name of the need that is not met. In the boxes under the numbers at the top it is one line more. In the list "Cannot go on" it is the line itself.
- **Only what is certain.** The finder of the first cause (`scripts/first_cause.gd`) works it out; when it is not sure, nothing is said.
- **The list tells of now.** It was yesterday's record: it came a day late, and stayed a day after the fault was mended. Only boats and outposts, which are counted once a day, still come from yesterday.
- **One answer to one question.** Two places that speak of the same thing say the same: the stock in the Production screen is the stock in the top bar, a house that is paid for "waits for its goods" everywhere, and families who moved in today are not counted as a shortage of fishers.
- **"Wanted" is one number, and red means one thing (NUM1, 31 Dec 2026).** Wanted = what was taken in the week (by families, by workshops, for building, sent away) and what those who went without would have taken: the same in the Production list, the chain and the top bar (`ProdFacts.want`). Red = families go without. Enough is there and does not reach them: a red crate of its own, and never the advice to add makers. Makers who stand idle: amber, with their reason. A week that is not over is not "nothing made".
- **A change says when it will show.** Whoever gathers, digs or fishes shows at the next sunrise; whoever works a material up shows one later (measured). "Change work" says for each trade what a family makes and uses, how many are at it here and how many more the town could use (`scripts/cards/prod_work.gd`).
- **A click goes to the cure.** The building is put in hand, or the camera goes to the place, or a free home opens with the square of the missing work marked. It never builds or chooses anything by itself.
- **It counts nothing and changes nothing.** The cause is worked out when a card or a box opens, never while nobody looks.
- Words and clicks `godot/data/why.json`, rules `godot/scripts/cards/why_go.gd`.
