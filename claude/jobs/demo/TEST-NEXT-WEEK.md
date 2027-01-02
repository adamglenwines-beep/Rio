# What to test next week (sessions 1a, 1b and 2)

Adam, 2 Jan 2027: "I won't be able to play for a week. Ask these tests that you do this week i will test then."
One list for everything in sessions 1a, 1b and 2. Each line: what to try, where to click, what to look for. Nothing here was seen on your PC yet.

**Before you start:** in GitHub Desktop pull `godot-v1` (or `main`: both hold the same), open `godot/project.godot` in Godot 4.8 and press F5.
The label at the top of the game should show the newest version named below. The saves are in `claude/jobs/demo/saves/`.

## Session 1a (v1.610 to v1.613)

1. **Fishing net (DEMO-FISH, v1.610).** Load EFFORT1.save and watch a fishing boat at sea. Look for: the net is thrown (about 3 throws a day).
2. **Walking pace (DEMO-EFFORT1, v1.611).** Load EFFORT1.save and follow the fishing family of zone:12:1 carrying fish to stall 2. Look for: normal pace on the piazza and the level, slow only on the steps. Everyone who carries goods walks this way.
3. **Lemons (DEMO-LOGI, v1.612).** Watch lemon pickers finish on a terrace. Look for: the crates lie at the terrace, and the family carries them from there to the stall or store, with no stop at home. The card says "From: the lemon terraces".
4. **Fish numbers (DEMO-NUMBERS1, v1.613).** Load EFFORT1.save and open the fish in the production screen. Look for: all ten families fed every day, "who made" says 12, and the map mark at a fisher's door reads like "3 sold at the door, 2 left there".

## Session 1b (from v1.614)

5. **1x after a pause (DEMO-TIME1, v1.614).** Set the game to 5x or 10x, press Space (or the pause button), then press it again. Look for: it always goes on at 1x. Clicking 5x or 10x while paused starts at that speed.
6. **Delete a terrace (DEMO-TERR2, v1.614).** Build, then Terraces. Look for a new **Delete** button with a bin, after Height. Press it and click a terrace wall. Look for: the wall goes, and half its stone comes back. Esc to finish.
7. **Green door side (DEMO-ENTRY, v1.614).** Build, then Plots, and draw a plot; or pick a building to place. Look for: the door side is a green bar, easy to see on grass and on stone, from your usual height. Yellow still means no lane reaches it. Is the green right?
8. **Sea floor at Cala (DEMO-TEST1, v1.614).** Menu, Test tools. Look for: no "Sea floor at Cala" buttons any more. Look at the water at Cala del Ceppo: the boulders, weed and dark beds should be there as before.
9. **Turning a building (DEMO-ROTATE, v1.615).** Build, pick a store house or the chapel, hold **Shift** and roll the mouse wheel. Look for: it turns 15 degrees a notch, to any angle, and the wheel doesn't zoom while it turns. Place it beside a lane and in open ground: do the door, the paving in front and the walking paths fit? Press **R** with a building in hand: the view tilts and the building stays as it is. Also try Shift + wheel on stairs (Logistics), a decoration, and a one-house plot (Plots: another front).
10. **Walking downhill (DEMO-EFFORT2, v1.616).** Load EFFORT1.save and follow the fishing family of zone:12:1. Look for: they climb the steps to stall 2 slowly, then come back down at the same pace as on the level, and are free about 86 seconds sooner than before. Does it look realistic? Also look at a house card's walking effort and the route arrows: a way down now counts less.
11. **Light tab (DEMO-LIGHT2, v1.617).** Menu, Graphics, then the **Light** tab. Look for: the morning, noon and late buttons, the ten sliders and Keep this, with your numbers as you left them. Try **Colours: ACES** and **Far haze from the sky: On** at noon and late in the day, then back to Filmic and Off: nothing should look different from before then. Check the page fits your screen. Menu, Test tools, Look no longer has the light sliders' button. Then pick which of the switches listed in `claude/jobs/DEMO-LIGHT2.md` should move to Graphics.

## Session 2 (Screens, from v1.618)

12. **Build icons (DEMO-ICONS1, v1.618).** Look at the bottom row. Look for: Roads, Approve plots, Change plots, Functions, Boxes, Build, Terraces, Logistics, Production. Click **Roads**: a **Cart road** button sits beside Delete a path (K still works). Click **Build**: the little garden wall after Decorations is **Fill a gap** (U still works). Draw a cart road and fill a gap to see both still work.
13. **Grey buttons (DEMO-TOOM1, v1.619).** Start a new game. Look for: only Roads, Plots, Approve plots, Change plots, Build and Terraces bright; in Build only Town and water, Work and stores, Harbour. Hover over a grey one: "Build a water supply first…". Build a well: everything lights up.
14. **House card (DEMO-INFO, v1.620).** Load EFFORT1.save and click a house. Look for: small chips on the picture (people, tax, the walk to work: green Quick, red when far). Under each need, where it comes from and how far, like "Well · 40 m". Under the Upgrade bar, what is short, like "0/1". Enough, or too much?
15. **Loading tips (DEMO-LOAD1, v1.620).** Start the game, then load a saved town. Look for: one short tip on a dark band near the bottom of the painting, a different one each time. Easy to read?
16. **Song name (DEMO-MUSIC1, v1.620).** About 20 seconds after the start, the piece's name and composer fade in at the bottom left. Click the two arrows to skip, or the cross to take the piece out. Menu: the list button beside the music switch shows every piece; play one, untick one, tick it again. Restart: a piece taken out stays out.
17. **Gulls by the shore (DEMO-SOUNDS1, v1.620).** At 1x by day, bring the camera low over the shore and listen for a minute or two. Look for: a gull now and then (every 30 to 80 seconds), softer inland or high up, none at night or at 5x and 10x. Annoying after 10 minutes?

## Session 2b (Rules and music, from v1.621)

18. **New music (DEMO-MUSIC2, v1.621).** Menu, the music list: 19 pieces, among them Spring Largo, Autumn Adagio, Oboe concerto Andante, Stabat Mater, Cavalleria Intermezzo, Minuet, Tartini Sonata, Motet Larghetto, Concerto grosso in G minor. Press Play on the Concerto grosso (10 min), the Tartini (9) and the Motet (7.5): does each play to its end, as loud as the rest? Remove any you don't like. Menu, Credits: each new piece is listed with its licence.
19. **Vegetable plots (DEMO-VEG, v1.622).** Build, Fill a gap, Vegetable plot, next to a few houses. Wait for a sunrise. Click the plot: a house picture with a number like "2/3". Click a house right beside it: in its food circles, vegetables with a small vegetables picture; hover over it. A house about 40 m away has none. A level-2 house beside the plot should meet "two kinds of food" with only fish at its stalls. A little boost, or too much?
20. **Send a boat once (DEMO-TRADE2, v1.623).** Click your dock, Routes. Each route has a small loop before "Every day". Click a route, then the arrow square beside Pause: the **Send once** box opens with its town and good; press the green Send once. A row with an arrow and **Once** appears. Play a day: next morning the boat sails, lands its load and comes home; the morning after, the Once row is gone. In **New route**, try the loop and the arrow beside **Trip**. Save while the boat is out, load, and check the trip still finishes.
21. **Store yards (DEMO-STORE, v1.624).** Build, Work and stores, **Store yard**: click four corners on gentle ground by a lane. Beside the pointer: "Small yard" or "Medium yard" with its m² and spaces; draw it larger and watch Small turn into Medium. Click the yard: fish, cheese, lime and the like are grey with a crossed-out store house ("Needs a roof"); stone can be set. Then Build, Work and stores, Store house, and the "On a plot of four corners" picture: draw it; the card says LEVEL 1 · LARGE, and its space bar shows under a roof 100, outside N. The "Building only" picture is the store house as before. Play a few days at 5x with a yard near a quarry: stone and timber go in, no fish.
