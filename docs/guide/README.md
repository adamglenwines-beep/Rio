# Borgo: how to go on alone

For Adam, from 31 December 2026. No terminal needed. Your most useful habit: **copy your saves now and then (part 1).**

GitHub Desktop and Godot change their buttons now and then, so a name here may be slightly different on your screen.

## 1. Playing

1. Close the game and Godot.
2. Open **GitHub Desktop**. At the top, **Current branch** must say `godot-v1`. (A branch is one line of versions; this is the game's.)
3. Click **Fetch origin**. If the button then says **Pull origin**, click it. That brings the newest version to your PC.
4. Open **Godot 4.8** and double-click the game in the list. Not in the list? **Import**, then choose `project.godot` in the folder `godot`.
5. Press **F5**. The version is written at the top of the game. **F8** in Godot stops it.

After a new version Godot may first work for a few minutes. Let it finish.
If Pull complains about files you changed yourself, see **Undo** in part 2: keep the change or discard it, then pull again.

**A new game.** The game opens with this screen, and **Menu**, **New game** opens it too. Click a land, click **Calm**, **Normal** or **Hard**, then **Start**. **Change** shows the single choices, **HEATHENS!** among them: a game in which nobody asks for a shrine, chapel or church. **Esc** goes back and changes nothing. For a town you saved: **Saved games** on that screen, or the Menu.

**Another land.** **Vernazza**, **Manarola** and **Riomaggiore** have the real ground of those towns. The game closes and opens again by itself. Each saved town opens on its own land.

**Short cuts in the top bar.** Click the **town's name**: its own panel, with its level, its needs and "Upgrade every ready house". Click the number beside a **boat**: the dock window. The small arrow beside the name goes to the next town.

**One house at a time.** In the **Plots** tool, click the second small picture, left of **Undo**. Click four corners. From the second click on you see the house that will stand there, and it follows the mouse. Red: no house fits, and the game says why. Hold **Shift** and turn the mouse wheel for another front, **Enter** takes it as it is shown. Pull a white dot later to change it, then click the red hammer. The first picture draws several houses in one shape, as before.

**Exploring by ship.** Click a dock, **Boats**, click a free boat, then **Steer her**. Each click on the water puts a point: in the usual view, on the small map, or on the old sea chart far out. **Backspace** takes the last one back, **Enter** sends her. She shows you only the coast she can see. Click her at sea to give her new points. Or let her find her own way: **Explore**, then pick a side of the sea. How far she sees: `unknown_sea.json`, `"sea": 100,` (then 40 m more in which it fades).

**Why does a mule stand still?** Open **Logistics** (key **J**). The list at the left shows every porter, mule, cart and boat: what each one carries and where to, or why he stands still. Those who stand come first, and in the town a small picture stands over each of them. Point at a row for more, click it to go there. The four pictures at the top show one kind only. The bars at the bottom are the crates left waiting at dusk, one bar a week. **Who carries**, above the tools, hides the list. The words and sizes are in `godot/data/logistics.json`.

**What does a route bring?** In the dock window, under each route: its trips and its crates of the last four weeks. **New route** shows how much of each good lies here, and what the other town is short of; click one of those to choose it.

**Send a boat once (DEMO-TRADE2).** In the dock window, Routes: pick a route and press the arrow button beside Pause, or in **New route** press the arrow beside the loop under Trip. The loop means the boat sails again and again; the arrow means one trip. The boat sails at the next dawn, lands its load, comes home, and the trip is gone from the list. If no boat of that kind is free, the boat of one of the town's routes goes, and that route shows "Boat sent once" and waits until it is back.

**Hints.** A new game shows small notes with an arrow when you do not get on. A click takes one away for good. **Menu**, **Hints** switches them on or off, **Show them all again** starts them anew. A town saved before has none. Their words and times are in `godot/data/hints.json`.

### Without Godot: the program

Borgo is also a Windows program that starts with a double click. It uses the same towns as Godot does.

1. Sign in to GitHub in your browser and open [this page](https://github.com/adamglenwines-beep/Rio/actions/runs/52598217610). At the bottom, under **Artifacts**, click **program**. That is v1.563. **GitHub deletes it on 29 March 2027, so download it before then** and keep the zip.
2. Right-click the zip, **Extract All**. Do the same with the zip inside it.
3. Open the folder `Borgo` and double-click **Borgo**. If Windows says it protected your PC: **More info**, **Run anyway**.

The program does not change when you pull or change a number. For a new one there are two ways:

- **On your PC:** double-click `make-borgo.cmd` in the Rio folder. It puts a link **Borgo** on the desktop. Nobody has tried this on a real Windows yet.
- **On GitHub:** once only, set **Settings**, **General**, **Default branch** to `main`. Then **Actions**, **Program**, **Run workflow**, and choose the branch `godot-v1`: that is where your own pushed changes are. It should land on the **Releases** page.

Play in one of them at a time, never in both at once.

### Copy your towns somewhere safe

They are only on your PC, not on GitHub.

1. Close the game.
2. Open any folder. Click in the address bar at the top, paste this line and press Enter:
   `%APPDATA%\Godot\app_userdata\Borgo Godot Test`
3. Copy the folder **saves** to a USB stick or a cloud drive. Put the date in the copy's name.

`1.save` to `10.save` are your ten slots; `auto.save` is the autosave, written over at every sunrise.
To put a town back: close the game and copy its file into `saves` again. Copy the folder `drawings` (it is inside `saves`)
back too: the drawings of the town's book lie there. So with the folder `windows` beside it: the pictures from your towns' windows. They are plain .jpg files; open or copy them as you like.

## 2. Changing the game yourself

Most numbers are in plain text files in the folder `godot/data`.

1. Close the game. Copy your saves first.
2. In Godot, bottom left (**FileSystem**), open `data` and double-click the file. Notepad works too.
3. Press **Ctrl+F** and paste the text from the table. If it is there more than once, the table says which one.
4. Change **only the number**. Leave quotes, commas and brackets alone. Write 0.6 with a point, not a comma.
5. **Ctrl+S**, then **F5**. It counts in your old towns too.

Change one thing at a time and play a few days. The word `about` in a file starts an explanation; the game does not use it.

### Coin first: a finished town gets rich

You chose the mend that feeds families better. They then pay more tax, so coin piles up. To tame it, try the first one first:

| What | File | Find this | Up or down | Sensible |
|---|---|---|---|---|
| **What a big town costs to run.** For each family above 20, coin a day | `coin.json` | `"crowd_extra": 0.5,` | Up: a big town keeps less. At 0.6 a town of 115 families pays about 10 coin a day more. A town under 20 families feels nothing | 0.5 to 0.8 |
| **When a family pays full tax.** The share of its needs it must have | `households.json` | `"prosperous": 0.8` | Up: fewer families pay 2 coin. Their houses also look less rich | 0.8 to 0.85 |
| **The price of a building,** here the osteria. All prices stand in that list | `coin.json` | `"osteria": 90,` | Up: dearer; you get half back when you delete it | half to double |
| **Stone and wood at the start.** So many times 8 stone and 12 wood | `game_start.json` | `"times": 0.5` (Hard), `1.0` (Normal), `2.0` (Calm) | Up: an easier beginning | 0 to 4 |
| **Coin at the start** of a new game | `coin.json` | `"start": 70,` | Up: an easier beginning | 50 to 200 |

Tried on v1.558 with the test game, in which a script plays a whole town by itself. Late in that game this much coin was left over each day:

| `crowd_extra` | Left over a day | Days until its plan was done |
|---|---|---|
| 0.5 (now) | about 27 | 90 |
| 0.6 | about 18 | 103 |
| 0.8 | about 6 | 109 |

**So begin with 0.6, and take 0.8 if coin still piles up.** The other way, full tax only from 0.85, is hard: that town ended a little in the red and took 158 days. Do not use both at once. You do not play like the script, so take the figures as a hint.

**Leave the tax itself alone** (`"prosperous": 2,` in `coin.json`). At 1 the test town ran out of coin and never founded a second town.

### Other things

| What | File | Find this | Up or down | Sensible |
|---|---|---|---|---|
| **How long a day lasts,** in seconds at 1x | `real_carry.json` | `"seconds": 720.0,` | Up: a longer day, more time to carry things; families arrive more slowly to match | 600 to 1200 |
| **The fastest speed** | `play.json` | `"fastest": 10.0` | Up: faster than 10x, if your PC can keep up. The button goes on saying 10x | 5 to 15 |
| **How fast people walk,** metres a second | `real_carry.json` | `"person": 1.4,` | Up: goods arrive sooner, and it looks hurried | 1.2 to 1.8 |
| **What a new town has in store on its first day** | `towns.json` | `"store": {"stone": 8, "wood": 12},` | Up: an easier beginning, but a later town costs the old one as much more. A home takes 1 stone and 2 wood; the first six are free | 0 to 12 stone, 0 to 20 wood |
| **How often the trading ship calls,** in days | `trade_post.json` | `"every_days": 2,` | Up: fewer visits, so you sell less and buy less. It does not tame the coin: in the test game even more piled up | 1 to 4 |
| **What the trading ship asks for its goods,** here wine | `trade_post.json` | `"buy": 3` in the line `"wine"` | Up: dearer to buy. Whole coin, and always above `sell`, or a town could earn by buying and selling in a circle | 2 to 6 |
| **What a mule carries** | `real_carry.json` | `"mule": 12,` | Up: fewer trips, fewer stables needed | 8 to 20 |
| **How fast families come** | `play.json` | `"seconds": 40.0,` (the first one) | Up: they come more slowly. At 60 a third fewer in the same time | 25 to 80 |
| **How long a house takes to be made bigger,** in days | `building_works.json` | `"days": 1.0,` | Up: scaffolding stands longer | 0.5 to 3 |
| **Weeks in a season** (one sunrise is a week) | `real_carry.json` | `"per_season": 4,` | Up: longer summers and winters. The date in a running town jumps | 2 to 8 |
| **How much earlier it gets dark in winter, and later in summer,** in hours | `day_length.json` | `"hours": {"Summer": 1.5, "Winter": -1.5},` | Further from 0: longer summer evenings, darker winter afternoons. 0 and 0: sunset at 18:00 all year. Only the light, and how long boats wait for daylight | -2 to 2 |
| **How slow a boat is until its sail is up** | `sea_speeds.json` | `"slow": 0.25,` | A share of its speed under sail. Up: less difference. A trip takes as long either way | 0.15 to 0.6 |
| **How many tuna a tartana brings** while the tuna run | `trades.json` | `"weeks": {"Spring": {"2": 7, "3": 10, "4": 10}, "Summer": {"1": 7}}` | Season, week, tuna a day for each tartana. In all other weeks it is 5 | 6 to 30 |
| **Quiet between two pieces of music,** least and most minutes | `music.json` | `"quiet_minutes": [3.0, 6.0],` | Up: music plays less often | 1 to 20 |
| **How loud sea, wind and people are** | `place_sound.json` | `"db": -9.0,` (the first one) | Closer to 0: louder. 6 more is about double the strength | -15 to -3 |
| **How strongly calm water mirrors the town** when you look low over it | `sea_mirror.json` | `"strength": 1.0,` | Up: more like a mirror. 1 is what real water does | 0.7 to 1.6 |
| **How far the camera stays when it follows somebody,** in metres | `one_day.json` | `"dist": 11.0,` | Up: further away. The wheel still works | 6 to 25 |
| **How far one notch of Shift + wheel turns a building,** in degrees | `play.json` | `"turn_step_deg": 15,` | Down: finer turning, more notches to go round. A number that goes into 90 (5, 10, 15, 30, 45) still lets it stand square | 5 to 45 |
| **How deep the brush marks on painted walls are** | `brush.json` | `"strength": 1.0,` | Up: rougher walls, the sun catches them more. 0 = smooth, as before. To compare in the game: Menu, Graphics, **Brush marks** | 0.5 to 1.6 |

**The light needs no file.** In the game: **Menu**, **Test tools**, the tab **Look**, **Light sliders**. Ten sliders for morning, noon and late afternoon. They are kept by themselves, and **F2** switches between your light and the game's own. Two older lights are one click away in the same tab: **Light: before 30 December** and **Light: v1.559**. The button **Dusk** there shows any day as in winter, as in summer or as before, without waiting for the season. The loudness of music and sounds is in the **Menu** too; the **list** button beside the music's switch shows every piece: play one now, or untick it to take it out (tick it to put it back).

**A picture of your town.** The small camera beside the date, or **F3**: all panels go, a slider moves the light, **Enter** saves a large picture, **Esc** brings everything back. The folder button shows where the pictures lie. If saving stops the game too long: `photo.json`, `"wide": 3840,`, down to 2880.

**Two traps.** The length of the day is also written in `coin.json`, and walking speed in `time.json`. Those two do nothing now: `real_carry.json` wins.

### A red cross on GitHub after your change

When you push, GitHub runs 239 small checks, the rule tests. They know the old numbers by heart, so some complain when you change one. **That is fine if the game plays well**; tell your next helper which number you changed.

- No complaints: `crowd_extra`, a building's price, how fast families come, music, sounds, camera.
- One to three complain: full tax, coin at the start, trading ship, fastest speed, building time.
- Three to seven complain: length of the day, walking speed, mule loads, weeks in a season.

It is **not** fine when the game itself shows red messages, or when far more than these fail.

### Undo

- **Not committed yet** (you only changed the file): GitHub Desktop, **Changes**, right-click the file, **Discard changes**.
- **To keep a change for good:** in **Changes** write a few words in the box at the bottom left, then **Commit to godot-v1**, then **Push origin**. (A commit is a saved step you can go back to. Push sends it to GitHub, where everybody can read it.)
- **Undo a committed change:** **History**, right-click it, **Revert Changes in Commit**, then **Push origin**.

If `project.godot` or files ending in `.import` show up under **Changes** and you did not touch them, Godot tidied them. Discard them.

## 3. Going back to an older version

1. **Copy your saves first.** The older game writes its own autosave over yours, and may not be able to read a newer town.
2. Close the game and Godot. In GitHub Desktop, **Changes** should be empty: commit or discard what is there.
3. Click **History**. Versions begin with their number, for example `v1.551: One person's day`.
4. Right-click the one you want, **Checkout commit**. The top now says **Detached HEAD**. That only means "you are looking at an old version".
5. Open Godot, wait until it has finished, press **F5**. For **v1.532 and older** use Godot 4.7.2.

**Coming back:** close Godot, click **Current branch**, choose `godot-v1`. Put your copied saves back if you need them.

Do not change or commit anything while it says Detached HEAD: it would be lost. To go on building from an old version, right-click it and choose **Create Branch from Commit** instead.

## 4. When something goes wrong

- **Something looks or works wrong.** Press **F1**, write a few words, **Enter**. It keeps a picture, your town and the last ten minutes. **Menu**, **Fault reports** packs the new ones into one zip file for whoever helps you. Nothing is sent by itself.
- **Red messages in Godot** (at the bottom, **Output**, or **Debugger** and then **Errors**). If the game plays on, copy the first red line and carry on.
- **"Parse JSON failed. Error at line 51".** You changed a file in `data` and a comma, quote or bracket is missing. Look at that line and the ones just above and below, or discard the change (part 2). The game cannot run properly until it is mended.
- **A slot shows as empty, or says it "is empty or from an older game version".** Do not save into it. Load the **Autosave** or another slot. Or close the game and put back your copy (part 1).
- **The game hangs.** Wait a minute. Then press **F8** in Godot, or **Ctrl+Shift+Esc**, click the game, **End task**. Start again and load the Autosave: you lose one day of the town at most.
- **It broke after an update.** Go back one version (part 3).
- **It is slow.** **Menu**, **Graphics**, **Medium** or **Low**.
- **It is not smooth.** **Menu**, **Graphics**, **Counter**, **On**. In the corner stands, for example, `24 a second · slowest 5%: 18`. The second number is the one you feel. It is good when it is at least four fifths of the first. When you close the game, the newest file in `freeze_logs` (part 6) ends with a line `SUM`: how smooth that evening was, and what made it stop. Give that file to whoever helps you.

## 5. Starting a new Claude, or another helper

1. Give it the repository `adamglenwines-beep/Rio` through the helper's own "connect GitHub" page. Choose **only this repository**.
2. **Never paste a password, a key or a code into a chat.** Sign in only on GitHub's own page. A helper that asks for a password in the chat is doing it wrong.
3. Paste this first:

> You are taking over Borgo, a city builder in Godot 4.8. I am the owner and not a developer: use plain words and short sentences.
> The repository is adamglenwines-beep/Rio, branch godot-v1. The game is in the folder godot. Leave the old browser game (src, index.html) alone.
> Before anything else read, in this order: CLAUDE.md (the rules), DESIGN.md (what the game wants to be), and the newest file in the folder claude whose name begins with "handover" (where things stand).
> Then tell me in ten lines at most: which version is the newest, what is unfinished, and what you would do first. Change nothing until I say yes.

The first job is best a small one, so that you see how it works. For a fault, give it the zip file from F1. It holds your town, so do not put it anywhere public.

The rules that matter most (all are in `CLAUDE.md`):

- Small steps, each committed and pushed, so that every one can be undone. **Never force-push** (that wipes out other work).
- Every version gets a new number at the top of the game, and you are told which one to expect.
- A question from you is a question: answer first, build after your yes.
- Numbers go in `godot/data`, not in the scripts.
- Looks: a picture before and after. Speed: measured before and after; your graphics card is the limit.
- Your saves, and anything private, never go into the repository. **Everybody can read it.**

## 6. What is where

| Place | What |
|---|---|
| `godot/project.godot` | what you open in Godot |
| `godot/data` | the numbers and most of the words |
| `make-borgo.cmd` | makes the Windows program |
| `godot/scripts` | the rules and the drawing (for a helper) |
| `godot/tests` | the rule tests (for a helper) |
| `godot/README.md` | what each version from v1.610 on brought (search for its number); older ones are in `docs/version-notes/` |
| `DESIGN.md` | what the game wants to be (the details: `docs/design/`) |
| `CLAUDE.md` | the rules for helpers |
| `claude` | plans and handovers |
| `docs/art-guide` | how things should look, in pictures |
| `src`, `index.html` | the old browser game; leave it |
| `%APPDATA%\Godot\app_userdata\Borgo Godot Test` | **on your PC only:** `saves`, `books` (the town's book, to print), `photos` (the pictures you save with the camera button), `fault_reports`, `freeze_logs` |
