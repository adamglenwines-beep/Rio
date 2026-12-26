# Should Borgo move from Godot 4.7.2 to Godot 4.8?

*26 December 2026, tried with version v1.441 of the game. Nothing has been changed in the game you play: everything is ready on a branch of its own.*

## The answer: yes, move, on a day when you have half an hour

The game runs on Godot 4.8 without a single change to its rules or its drawing. It looks the same, except that **trees seen from afar are fuller**, and it loads and does its heavy work about a tenth faster.
There is no hurry: no part of the game is waiting for 4.8. The move and the way back were both tried and take a few minutes each.

One thing 4.8 may *not* do is cure the black screens of 26 December. See "The black screens" below.

If you would rather be careful: 4.8 came out on 10 December and there is no 4.8.1 yet (looked up on 26 December). Waiting for that is reasonable too, and costs us only the gains below.

## What gets better

**1. Far trees keep their leaves.** For things far off, Godot draws simpler copies that it makes by itself. 4.7.2 made those copies badly for our seven trees (stone pine, cypress, olive, carob, fig, oleander, palm): from about 100 metres
they went thin and ragged, and their shadows with them. 4.8 makes them properly.

![Trees far off](../progress/adam-answers-2026-12-26/godot48-trees.jpg)

**2. Loading and the game's heavy work are about a tenth faster.** Both versions took turns on one machine, eight times each, with the late save (three towns, day 106). Middle values; in every line the slowest turn of 4.8 beat the quickest of 4.7.2:

| What | 4.7.2 | 4.8 | |
|---|---|---|---|
| Starting the game with the late save | 17.8 s | 16.1 s | 10 % less |
| Drawing the whole town anew after a change | 255 ms | 234 ms | 8 % less |
| An ordinary moment of a day going by | 4.0 ms | 3.7 ms | 9 % less |
| The longest single hitch in 300 seconds of a day | 68 ms | 61 ms | 10 % less |
| Clearing the whole town for a new game | 1.24 s | 1.07 s | 14 % less |

These were run without a picture on the screen, on a cloud machine with Linux. Yours will be other numbers, and I cannot promise the same share on Windows.
"Removing many things at once is 220 times quicker", as the makers write, is true for a special case that our game does not have: we see the 14 % in the last line.

**Drawing a frame is not faster.** With the PC renderer, again in turns (six each, drawn without a graphics card): the town from 150 m took 2 to 3 % longer in 4.8, a look over the hills to the sea 2 % longer, close by the same (under half a percent). That fits the fuller trees. (Measured with edges smoothed 4 times, at full size and at a fifth of it. Your setting is 2 times at 77 %, and that was not timed.)
Starting the game was 12 % quicker here too (36.8 against 32.5 s). With the picture on, an ordinary moment of the day took the same in both (13.8 ms), the longest hitch was a fifth shorter (39 against 31 ms), and clearing the town 12 % quicker.

**3. A cleaner list of errors.** 4.8 gives no error or warning that 4.7.2 does not give, in all of these: the scripted game of 110 days, the 12 stories, the redraw check, the late save played in real frames, a new game, and the picture runs.
It gives fewer: two faults that 4.7.2 wrote thousands of times in the quick test window ("Too many instances using shader instance variables") are gone, and so is most of what was left over when the game closed.

**4. For our own checks, and perhaps for you:** in the cloud's pictures with your setting (edges smoothed 2 times) 4.7.2 left out the soft dark in the corners: under window sills, along the foot of walls, round market stalls. It also put the shadows of the clouds in the wrong place.
In 4.8 both are right. The makers name the cause: a machine that can smooth less than it is asked to ([change 124449](https://github.com/godotengine/godot/pull/124449)). Your card should be able to do what we ask, so most likely nothing changes for you. **If corners look a little darker on your PC after the move, it is this.**
It also means that the cloud pictures made with that setting until now showed the corners too light. With edges smoothed 4 times both versions have the soft dark.

![The soft dark in the corners](../progress/adam-answers-2026-12-26/godot48-shade.jpg)

## What stays the same

- **The game itself, to the last coin.** The scripted game of 110 days ended with the same check word in both for every day's coin, goods, families and levels, and for where the houses stand.
- **All 141 rule tests** pass on both. All 12 stories pass on both.
- **The picture.** 34 views, same save, same moment, edges smoothed 4 times (for 2 times see point 4 above). 4.7.2 against itself was alike to the last dot in most views, so what is left is really 4.8. Apart from the trees it is a very fine grain: about one step in 255, on ground and stone, not to be seen with the eye. Sky, haze,
  sea near and far, water depth, window lights, glass, shadows, leaves near by and the crews in the boats are as they were.

![Eight views](../progress/adam-answers-2026-12-26/godot48-views.jpg)

## What gets worse

- **The fuller trees cost a little drawing:** 2 to 8 % more triangles when many trees are far off, next to nothing in the town, and 2 to 3 % more time a frame in the cloud. What it is on your card, only your card can say.
- **Memory:** 12 to 15 MB more of the PC's own memory. The graphics card's memory is the same: 1.0 to 1.15 GB in this town at 1600 x 900, depending on how edges are smoothed.
- **Alt + Enter** now switches the game between a window and the full screen. That is new in Godot.
- **The editor looks a little different**: the tabs 2D, 3D, Script and Game are now panels that can be moved and closed, and the buttons above the Game tab are new.
- **If you ever delete the folder `.godot`**, 4.8 adds a line to about 630 small `.import` files, and GitHub Desktop then shows them as changed. That is harmless: choose "Discard all changes".

- **`project.godot` shows as changed in GitHub Desktop** once you have opened the game in the editor. 4.8 does this, and 4.7.2 does it too: Godot writes that file again in its own order and leaves our notes out. No setting is lost. It is harmless, but it can stop a pull (step 4 below).

## Risks

- 4.8 is two weeks old. Among the faults reported since, I found none that touches our game, but I did not read them all.
- I could only try Linux without a graphics card. Windows with your GTX 1050 Ti is the one thing that only you can try.
- The first start with 4.8 packs 26 pictures anew, on the graphics card. The driver has stumbled at that before (short flashes). It is about a fifteenth of what a full import does. Save what else you have open first.

## The black screens

Windows' own list says that the NVIDIA driver stopped and was started again. What the makers of Godot say about 4.8, from their own pages only:

- Their list of changes names **one** thing about NVIDIA: "Implement workaround for `STORE_OP_DONT_CARE` crash in NVIDIA drivers" ([change 121891](https://github.com/godotengine/godot/pull/121891)). It goes round a fault in NVIDIA's driver that ends in "device lost",
  which is what Windows calls a driver that stopped. 4.7.2 does not have it: I looked in its source.
- **But nothing says that this is your fault.** It was reported with two small pictures-in-the-picture of different smoothing and a flat background, on much newer cards. Our game does not draw that way.
- The release notes say nothing about black screens, driver resets on Windows or the GTX 10 cards.

So: 4.8 can only help here, but do not move *for* this. The clean installation of the driver is still the first thing to do.

## Texture streaming: tried, and not worth it for us now

Streaming keeps only the sharpness of each picture that is needed at the moment in the graphics card's memory. It is off unless we switch it on, and Godot calls it experimental. It takes a switch in the project's settings **and** every picture brought in anew in another form.
I tried it on a copy, with the late save at 1600 x 900 and edges smoothed 4 times (not your 2 times at 77 %):

| | Pictures in the card's memory | All of the card's memory |
|---|---|---|
| 4.7.2 | 739 MB | about 1,020 MB |
| 4.8, no streaming | 739 MB | about 1,015 MB |
| 4.8, only the pictures of models streamed (208) | about 565 MB | about 850 MB |
| 4.8, all that can be streamed (279) | about 510 MB | about 790 MB |

It works with our pictures and gave no errors. In the first case I saw no loss. In the second the **terrace walls went a little soft** close by, because our ground, rock and wall drawing does not tell Godot how sharp it needs them; that would have to be written.
A frame did not get quicker.

![Streaming](../progress/adam-answers-2026-12-26/godot48-streaming.jpg)

Your card has 4 GB and the game uses about 1. Godot's own advice is to leave streaming off when everything fits. So it stays off. If the game ever fills your card, the first case is the one to take: it saves about 170 MB.


## What you do to move

Tell Claude "move to 4.8" first. Claude then publishes a version that is made for it. After that, on your PC:

1. Close Godot, the game and the editor.
2. Go to <https://godotengine.org/download/archive/4.8-stable/> and download **Windows, x86_64, Standard** (not ".NET").
3. Unpack the zip into a new folder, for example `Godot 4.8`, beside the folder of 4.7.2. **Do not delete 4.7.2.** Nothing is installed.
4. GitHub Desktop, in this order:
   - Look at the list "Changes" on the left. If files stand there that you did not change yourself (`project.godot` is normal), right-click the list and choose **"Discard all changes"**. Your towns and your settings are kept somewhere else; nothing of yours is lost.
   - "Fetch origin", then "Pull origin".
   - If it refuses because files "would be overwritten", you have only missed the first point: cancel, discard, pull again.
5. Start `Godot_v4.8-stable_win64.exe`. If Borgo is not in the list: "Import", choose `godot/project.godot` in the Rio folder.
6. Open Borgo. If Godot offers to **upgrade the project's files**, choose to open it without that: Claude has done what is needed.
7. Wait until the bar at the bottom right is done: 7 trees and 26 pictures, half a minute or so. Press F5.
8. Look at the label at the top of the game, load your town, look at it from far and near, and fly about for ten minutes. If you like, write down "ms a frame" at the same place before and after (the button "Frame time shown").

Afterwards GitHub Desktop will show `project.godot` as changed again. That is normal; leave it, and discard it before the next pull.

From then on always open the game with 4.8. If you open it by mistake with 4.7.2, nothing breaks, but 4.7.2 writes "4.7" into `project.godot`, and 4.8 may then offer to upgrade the project. Close Godot and discard that change in GitHub Desktop, or open without upgrading.

## What you do to go back

1. Tell Claude "back to 4.7.2". Claude undoes the version (one step).
2. Close Godot. GitHub Desktop: if it shows changed files that you did not change (`project.godot` is normal), right-click, "Discard all changes". Then "Fetch origin" and "Pull origin".
3. Start the old `Godot_v4.7.2-stable_win64.exe` and press F5.

Tried: a project opened, changed and saved by 4.8 opened in 4.7.2 without an error, and all 141 rule tests passed. A town saved in 4.8 was also loaded in 4.7.2, with all its houses.
If anything looks odd, close Godot, delete the folder `godot/.godot` and open again; that takes a few minutes and always helps.

## What changes for Claude

Ready on the branch `wt-j-g48`, not published:

- `.github/workflows/tests.yml` and `pictures.yml`: the version and its check sum. GitHub's machines then use 4.8 by themselves.
- `tools/run/tests.sh`: the version in one message. `godot/project.godot`: "made for 4.8".
- 33 `.import` files: the lines that 4.8 adds, for 5 pictures and for the seven trees with theirs. The trees' lines are also what makes your PC bring the trees in anew; without them you would get 4.8 but not the fuller trees.

Still to do on the day: the link `/usr/local/bin/godot` in the cloud (left alone, as other work was using it), the README's two lines on the version, and `claude/engine-facts.md`. Also: bring the pictures and models added since v1.441 in once with 4.8 and commit the lines it adds to their `.import` files, or they show as changed on your PC.

Two things to know:

- `project.godot`: opened in a real window, both versions rewrite it, and git then refuses a pull that touches it (tried with a small copy; after discarding, the pull went through). If we publish the file in the form 4.8 writes, a second opening leaves it alone (tried on the same small copy). Our notes in it would have to move elsewhere.
- Not only the trees get other reduced copies in 4.8: 143 of 2,288 model parts in 49 models do, among them the tartana, the gozzo, the dockhouse and the wells. Only the trees can be told apart by eye. Your PC keeps the old copies of the others until `.godot` is deleted; that does no harm.

## How it was tried

Godot's own 4.8 for Linux (its check sum was right) beside 4.7.2, on GitHub's machines, each time both on the same machine. The PC renderer drew without a graphics card. Sources: Godot's [release page](https://godotengine.org/releases/4.8/),
[guide for moving](https://docs.godotengine.org/en/stable/tutorials/migrating/upgrading_to_godot_4.8.html), [list of changes](https://github.com/godotengine/godot/blob/4.8-stable/CHANGELOG.md) and [page on streaming](https://docs.godotengine.org/en/stable/tutorials/rendering/texture_streaming.html).
