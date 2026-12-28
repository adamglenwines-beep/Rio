## vX · "Needed per day" in the top bar (TB1)

- Pointing at **food** still shows each food with how much the town has. Under them it now says what a day takes: **"Needed per day: 104"**. (A day is one sunrise. The game says "week" for that in most of its words; this line keeps Adam's own word. `keep` in `godot/data/time.json` decides.)
- Pointing at **firewood** says the same of firewood.
- A new picture beside it (a pot) stands for **all other goods that families use up**: wine, clothing, pottery, oil, furniture, plain cloth, luxuries. Each has its picture, how much there is, and what a day needs. The small red number on the bar is of how many of them some families went without on the last day.
- The line is red when less than a day's worth is there.
- The number is the one the production screen calls wanted, from the same record, so the two cannot disagree.
- Building goods show only what is there, as before.
- To take the new picture off the bar: remove `goods` from `top_bar.left` in `godot/data/ui.json`.
