# One window, all the years (WINDOW1)
Claude's own project, with Adam's yes (30 Dec 2026, "All 6 approved"). The plan's words: "The player chooses a view; the game quietly takes the same picture every season, to leaf through later."

**What it is.** Somewhere in the town there is a view you like. You say "this is my window". From then on the game takes the same picture once every season, at the same hour of the day. Years later you leaf through
them: first a bare hill, then three houses, then a quay. The frame never moves. Only the town does.

## What it is not
- No numbers of the town, no praise, no "before and after". Under the picture stand the season and the year, nothing else.
- It never says that a picture was taken. No sound, no flash, no message, no stop.
- Nothing in the rules changes, and nothing is counted.

## How a player does it
1. Open the town's book (the small book beside the date). At the top left of its page is a small window. Click it.
2. Everything else goes away, and an open window lies in the middle of the screen. Move, turn and zoom as always until the view is right. What is in the window is the picture.
3. Click "This is my window" (or Enter). "Not now" or Esc: nothing is chosen.
4. Later the same small window in the book opens the pictures. Arrows, the arrow keys or the wheel leaf through them; Home and End go to the first and the last.
5. "Another window", at the top left there, chooses another view. A new row begins and the old one is kept.

## Decided by Claude's helper while Adam slept
- **One window for each town** (the brief allowed two). Two would need a choice each time one opens it. Old rows stay, each under its years ("first to third year").
- **In the book, not beside it.** The bar at the top gets no new button. Whoever never opens the book never hears of it.
- **The hour is the hour at which you choose.** What you see when you say yes is what you will see again: choose at dusk, and it is dusk in all of them.
- **The same light, whatever the season** (WINTER1, 31 Dec 2026: the sun sets earlier in winter). The picture is taken when the sun stands where it stood when you chose; on the clock that can be up to three hours earlier or later (`TownWindow.hour_on`). The drifting shadows of clouds are left out of the picture. The sky's clouds go by the hour, so they are the same every time.
- **The first picture is taken at once;** then one on the first day of each season on which the hour comes about while the town lies there at rest: no tool in hand, no layer of the map, nothing half built up after
  loading. Else the next day of that season. A season without such a moment has no picture and leaves no hole.
- **A lost or broken picture is an empty sheet** with its season and year under it.
- **The picture is a plain one in colour,** not a pen drawing as in the printed book. The drawings leave things out, and here everything that changed is to be seen.
- **1200 x 800 dots.** 1440 x 960 was tried first; it cost more in each picture of the game and larger files, and in the album it is shown at about 1000 x 680 on his screen anyway.

## How it is taken (scripts/window_eye.gd)
- In **ten level bands**, one in each picture of the game, by a second eye that sees only that band (`Camera3D.set_frustum`). They are laid together and written down on another processor.
- Level bands and not upright ones: how fine the models are drawn goes by the width of what the eye sees, so all bands show the same models.
- Each band is a little higher than what is kept (the soft dark in corners looks that far), and as wide as the whole picture is from corner to corner: the engine lays the sun's shadows round an eye that looks
  straight ahead, and the outer bands had a dark triangle on the sea without it.
- The reach of the shadows belongs to the lights, not to the eye. The lights get the window's reach just before the band is painted and their own back before the player's picture is painted, in the same picture of the game.
- The sea is drawn for the window by a sheet of its own (`Sea.other`), else the horizon stands a dot or two higher or lower, depending on where the player is.
- The grass near the window grows a little before its hour (`HillGrass.also`); a far island shows its near shape to the window only.
- Signs, plot outlines and cloud shadows are on a layer that the window does not see (`MARK`).

## Cost and size
- **On disk:** 0.2 to 0.33 MB a picture. Twenty years are 80 pictures: about 25 MB for one town. Moving the window does not add to that. Pictures no save knows any more are cleared away with the book's drawings' own rule.
- **Time:** the whole picture costs about three times what one picture of the game costs. Spread over ten, each of the ten takes about a third longer, the heaviest half as long again (save `booktown`, 1920 x 1080,
  measured four times over on a machine without a graphics card; it says how the work is shared out, not how many milliseconds it takes on Adam's card. **Not yet timed on his PC.**)
  The game's own part of it (outside the painting) is 2 ms at most. The first time in a session the sheet of sea may have to be made: up to 14 ms once, as when one zooms.

## Where things are
`data/town_window.json` numbers and words; `scripts/town_window.gd` the rules (when, which row, what is kept in a save); `window_eye.gd` and `window_glance.gd` the taking; `window_view.gd` choosing and leafing.
Pictures: `user://saves/windows/<town> year NN S season xxxxxxxx.jpg`. Tests: `tests/town_window_test.gd`; `tests/qa/town_window.gd` plays it.

## Known to be weak
- The PC renderer only; nothing is taken in the old one or without a window.
- Seasons look alike, because the game's hills do not change with the season. What changes is the town.
- While the player is elsewhere the shadow of a moored boat on the sea floor can be missing, and walkers near the window may be fewer.
- A small texture that is not let go when the program ends is noted in the log; the game had that before.
