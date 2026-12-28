Nothing changes in the game. The biggest script files are split by subject, so that a place is found sooner and jobs done side by side clash less.
- The file that drew the town is now four: the ground (lanes, back yards, the feet of houses), the piazzas, the buildings, and what is drawn over the town (plans, previews, marks).
- The town's main file is now four: walking and heights, placing and taking away, plots by the player's hand, and the rest (working the town out anew, the mouse and the keys).
- Every function was moved whole, with its comments. A new small check, `tools/run/split_check.py`, compares the old file with the new ones and finds anything lost, changed or doubled: 0 faults.
- The scripted game ends exactly as before, day by day and house by house.
- The check for a clean new game now looks at the shared values of these files too.
