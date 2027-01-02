# DEMO-MUSIC1

From Adam's sheet Feedback-v2.xlsx (2 Jan 2027), its JOB LIST tab, word for word. The sheet is in `claude/jobs/demo/`.

- **Status:** ✅ done, v1.620 (three questions for Adam; not heard in the cloud)
- **Priority (as stated by Adam):** -
- **Size (as judged by Claude):** M
- **Session:** 2 Screens, order 5
- **Version run:** v1.620

## Adam's words (Details)

When music plays, have name of song and composer fade in over second in bottom left. 
Player can Skip to jump to next song, or Remove from Playlist (stops this song from being played again. Library of songs that player can augment

## What Claude found / how to do it

Today there are 10 pieces and no song name, Skip or Remove. Needs: name and composer fading in bottom left, Skip, Remove, and a list where removed songs can be put back.

## Done when

Removed songs stay away after a restart and can be put back.

## Log

- 2 Jan 2027: put in the repo from the sheet. Nothing built yet.
- 2 Jan 2027: built (session 2 helper).

## What was built

- When a piece begins, its name and composer fade in at the bottom left (1 second), stay 8 seconds and fade out (2 seconds). With the pointer on it, it stays. Beside it: **Skip** (two arrows and a bar: the next piece begins at once, softly as always) and **Remove** (a cross: it stops, the next begins, and this one is never played again by itself).
- **Menu**, beside the music's switch: a new **list** button (three lines). It opens a list of every piece: a play button (plays it now, even if taken out, and switches the music on), a tick (ticked = in the round; untick = taken out; tick again = put back), the title, the composer and its minutes. The piece playing shows in gold.
- Taken-out pieces are kept in `user://sound.json` ("removed"), beside the volume and switch, so they stay out after a restart. If every piece is taken out, the music stays quiet.
- Files: `godot/scripts/music.gd` (the rules: skip, remove, put back, play), `godot/scripts/music_screen.gd` (new: the name and the list), `godot/scripts/game_ui.gd` (3 lines: it makes the screen), `godot/data/music.json` (a title, composer and minutes for each piece; the "screen" block with the timings, sizes and words).

## What was checked, and how

- `godot/tests/music_test.gd` (124 checks, all pass): skip plays the next at once; remove stops it, the next begins; removed stays removed after a restart (a new Music reads the file); a removed piece is never played round and round; Play from the list plays it though taken out; put back, also after a restart; all removed = quiet, and plays again when put back; every piece has a title, composer and the right minutes. The old checks (order, pauses, off and on, soft ends) still pass. `place_sound_test` passes.
- Pictures (quick renderer, gl_compatibility, not the PC renderer): `docs/progress/demo-session2/music1-name-1280.jpg` (the name at the bottom left, clear of the tool bar, at 1280 x 720) and `music1-list-1600.jpg` (the list open beside the Menu, one piece taken out). Made with `tests/qa/music_screen.gd`.

## Not proved

- Not heard: this machine has no sound. Skip and Remove were tested by the rules, not by ear.
- The unticked box in the list is dark and hard to see; the words "taken out" beside the piece say it too.

## Questions for Adam

1. **Remove** now also skips to the next piece at once. Or should it let the piece finish first?
2. The name stays 8 seconds and then goes. Should it stay the whole time a piece plays? (The number is `"stay"` in `godot/data/music.json`.)
3. "Library of songs that player can augment": this version lets you take pieces out and put them back. Did you also mean adding your own music files (for example a folder the game reads)?
- 2 Jan 2027: published as v1.620.
