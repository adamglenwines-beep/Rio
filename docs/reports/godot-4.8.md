# Moving the game to Godot 4.8 (K6, first half; 28 December 2026)

**My advice: yes. Move the game to 4.8, in a version of its own, once nothing else is half done.** The game runs on 4.8 without a single change to its scripts. Every check passed, and the towns grow exactly as before.
You will hardly see a difference. Expect a little more speed, not a leap.

The game has **not** moved yet. Until a version note says otherwise, open it with Godot 4.7.2.

## Is 4.8 finished?
Yes. The finished ("stable") version came out on 10 December 2026. There is no 4.8.1 yet. The makers' own pages were the source: godotengine.org and their pages on GitHub.

## What you gain
| | How much | How sure |
|---|---|---|
| **The graphics card has less to do for smooth edges.** 4.8 leaves out a step nobody needed | The makers measured 5% at the setting we use (2 samples) and 9% at 4, in their own test scene | Not measured on your PC |
| **The rules run a little faster** (families, goods, people) | About 7% less computing in the late test town | Measured in the cloud, five turns each. Your card sets the pace, not the rules, so it will show most at 10x |
| **A fast mouse no longer slows the game on Windows** | Only with a gaming mouse (2,000 signals a second or more) | From the makers' notes |

Two new looks can be switched on later. I tried both in the late town:
- **Light thrown back in dark corners.** Almost nothing to see in our town: no dot changed clearly. Not worth it now.
- **Small shadows close to things** (under sills, plants, stones). A small, crisp gain close by, on about 1 dot in 100. It costs time on the card. Worth one try with a timing on your PC, after the move.

"Loading pictures bit by bit" (texture streaming) is new too. It helps when the card's memory is full. The late town needs about 1 GB and your card has 4, so we do not need it.

## Does it work?
| Check | On 4.8 |
|---|---|
| Rule tests | 199 of 199 passed |
| Short stories of the Plots tool | 14 of 14 passed |
| A whole game played by script | Passed, with exactly the same result as on 4.7.2, day by day |
| Picture check on the late town | 36 changes, 4,366 looks at houses, 0 faults |
| New game | Nothing left over from the old town |
| The late town in real frames | No script errors. No building works that should not be there |
| New warnings in the debugger's list | None |

**Same pictures?** To the eye, yes: [old beside new](../progress/adam-feedback-2026-12-28/k6-godot-4.7.2-and-4.8.jpg). I took three views of the late town with both and compared them dot by dot.
Each version draws the same picture twice, to the last dot. Between the two versions:
- Most dots are a hair lighter or darker. Only 1 to 4 in 100 differ by more than 8 of 255 steps, and about 1 in 10,000 by more than 24.
- What differs is the fine grain of the ground, the rock, the quay and some roofs, not shapes, shadows, sea or clouds. Most likely 4.8 packs those pictures a little differently when it prepares them.
- Our cloud machines drew the cloud shadows in the wrong place with 4.7.2 at the usual smoothing. That was a known fault of those machines, not of your PC, and 4.8 cures it. The comparison above avoids it (4 samples for both).

**Time for a picture:** The same, as far as our machines can tell. They have no graphics card, so they cannot show what your card gains, and none of these figures is your PC's. Old and new took turns, twice: 3.3 and 3.3 seconds for the harbour, 1.6 and 1.6 close by, 4.0 and 4.2 from high up (one turn 9% slower, the other 2%: that is within the noise).

## What is risky
- **Nobody has run it on your PC yet.** All of this was done on Linux machines without a graphics card. That is the one real gap, and the timing below closes it.
- **Reported by one person: on Windows 11 the game window is shown as "not responding" when started from Godot with Play.** The makers have not confirmed it. If you see it, tell me, and go back to 4.7.2 (below).
- **Reported by a few: the game can hang while it loads very many things at once.** Our game loads only a few at a time. It never hung in all the runs above.
- **4.8 is 18 days old.** A 4.8.1 with repairs usually follows within weeks. Waiting for it is possible, but nothing I found makes it necessary.

## What has to change first
Nothing in the game's scripts. The move is ready on the side branch `wt-engine`, in two commits named "K6, the move itself":
- **747 small settings files** beside the pictures and models (`.import`): Godot 4.8 adds one to three lines to each, all of them "as before".
- **`godot/project.godot`**: one line says 4.8 in place of 4.7. No `.uid` file changes.
- **The two checks on GitHub** fetch 4.8 in place of 4.7.2.

When the move is made, new pictures or models from other jobs need the 4.8 lines too: open the project once in 4.8 and commit what it adds.

## Your steps (when the version note says "open with 4.8")
You have installed 4.8 already. If you ever need it again: go to https://godotengine.org/download/windows, click **Godot Engine 4.8** (not the one with ".NET"), right-click the zip file, **Extract All**. Keep the 4.7.2 files beside it.

1. Close the game and Godot.
2. In **GitHub Desktop**: branch `godot-v1`, then **Fetch origin**, then **Pull origin**.
3. Double-click **Godot_v4.8-stable_win64.exe**.
4. Is the game in the list? Double-click it. If not: **Import**, choose `godot/project.godot` in the game's folder, then **Import** again.
5. Wait. The first time, Godot prepares all pictures and models again: 3 to 4 minutes here, perhaps longer on your PC. This happens once.
6. Press **F5**. The first start may stutter a little while the card makes its programs. That happens once too.

If GitHub Desktop then lists `project.godot` as changed: right-click it, **Discard changes**. Godot tidies that file when it opens a project. 4.7.2 does the same.

Your saved towns stay where they are. Both versions use the same folder.

## The way back
There is one, and I tried it here:
- **Quick:** open the same folder with Godot 4.7.2 again. It may warn that the project was made with 4.8: open it all the same. In my test (without a window) it needed no new preparing, and the late town played.
- **Clean:** in GitHub Desktop open **History**, right-click the last version for 4.7.2 (the handover names it), **Checkout commit**, and open that with 4.7.2. To return: **Current branch**, `godot-v1`.
- A town saved in 4.8 opened in 4.7.2, and the other way round.

## Your PC test script (`run.ps1` in Rio-reference; not changed)
It does not have 4.7.2 built in. Each request names its Godot, and the script looks for that program in your games folder. So:
- **For tests of 4.8 versions:** write `"godot": "4.8"` in the request. `Godot_v4.8-stable_win64.exe` or its "console" twin must be in that folder. The script needs no change.
- **For 4.7.2 against 4.8 in one test,** two things must change:
  1. Each version in a request needs its own `godot` (`Do-Request` now finds one program for all of them).
  2. The folder a version is prepared in must carry the Godot version in its name (`Get-Version` names it by the commit only), or the two would share one set of prepared pictures.
- The test itself (`pc_test.gd`) loads in 4.8.

**First test I would run:** the last 4.7.2 version against the first 4.8 version, your late town, High, two turns. If 4.8 is not slower, we stay.
