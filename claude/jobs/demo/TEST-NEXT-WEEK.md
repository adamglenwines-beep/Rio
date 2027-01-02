# What to test next week (sessions 1a and 1b)

Adam, 2 Jan 2027: "I won't be able to play for a week. Ask these tests that you do this week i will test then."
One list for everything in sessions 1a and 1b. Each line: what to try, where to click, what to look for. Nothing here was seen on your PC yet.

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

## Session 2 (Screens)

- **Tips on the loading screen (DEMO-LOAD1).** Close and open the game a few times, and load a saved town. Look for: one short tip on a dark band near the foot of the painting, a different one each time. Easy to read? If the load is long, the next tip comes after 6 seconds.
- **Gulls by the shore (DEMO-SOUNDS1).** At 1x, by day, look at the shore from close and low, and wait a few minutes. Look for: a gull call now and then (about once a minute), each a little different. Zoom out high or look far inland: faint. At night: none. Not annoying after 10 minutes?
