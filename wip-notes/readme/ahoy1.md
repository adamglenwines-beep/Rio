**Land ahoy! (AHOY1)** When one of your exploring boats comes near its island, you are told, and the news waits for you.

- **When:** when the boat has 90 metres of its own course left, about three quarters of a minute before it is there at 1x. On a very short way not before it has 60 % of it behind it.
- **What:** two strokes of a ship's bell, and at the right edge of the screen a round green button with a telescope. The words "Land ahoy!" and the name of the island stand beside it for nine seconds; later they come back while the mouse is on it.
- **A click takes the camera there,** out of the old sea chart too, if that is showing. The button stays until it is clicked, or until the second sunrise. Once the boat is there, it says "Giannutri, charted".
- **The line of text of before is gone** when the button has told you: nothing is said twice.
- The button keeps clear of every box, sign and card. If one is in the way it moves down, or to the left edge; under a very big card (the dock's, Production) it waits until that is closed.
- The bell obeys the slider and the switch "Sound of the place" in the Menu, and rings at every speed. Two islands in the same moment: two buttons, one bell.
- It is saved with the town: a loaded game shows its button again, without the bell. A new game has none.
- **The bell** is a real recording, given to everybody by its maker (CC0): craigsmith, "S29-12 Ship's time bells", freesound.org.
- Numbers: `godot/data/news.json`. More good news can use the same button: a kind in that file, a white picture in `godot/ui/news/`, and one line where it happens: `News.tell("land", key, where, "second line")` (see `scripts/news.gd`).
- No price, hour, stock or rule changes.
