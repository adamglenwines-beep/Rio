# Handover for Adam

Kept up to date after every job, so it is right whenever you come back. **Open the game in Godot 4.7.2** until this line says otherwise (last version for 4.7.2 so far: v1.465).

## 1. Finished
- **v1.465, music (N12):** Vivaldi and Braga play now and then. Menu: the row with the note. © beside it lists who plays.

## 2. What I decided for you
- **O15, the test town of 250 to 1,000 families:** comes after O11 and only measures. To change it: say so in the plan.

- **N12, © list:** the game had no credits screen, so a small © in the Menu shows them. To drop it: say so.
- **N12, how it plays:** 3 to 6 minutes of quiet between pieces, slider at 70%. Change: `godot/data/music.json`.
- **N12, the loudness was set by measuring; nobody has listened to it.** To take a piece out: remove its line in `music.json`.

## 3. Not finished
- **N12, the Paganini is missing:** its site asks "are you human". Download file 123663 (Andante) from the IMSLP page in the plan and give it to Claude.
Everything on the list from O4 on.

## 4. Try this first
Leave the game running a minute with the sound on: the first piece begins after about 20 seconds.

## 5. Questions for you
- O4: only your PC can prove the 75%. The test script in Rio-reference (`pc-tests/README.md`) times it there by itself while its window is open; without it, please play about 20 minutes at 10x once O4 is out. When you are done with the tests: close that window and delete `C:\Adam\Games\Borgo-tests`.
- O12: do you want a warning on an arrow when goods wait for a carrier? (Asked once you have judged the first version.)
