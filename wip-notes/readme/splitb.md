Nothing changes in the game. This is the second and last part of splitting the biggest script files by subject.
- The harbour's file is now three: the harbour itself (docks, piers, ramps, breakwalls and quays), the towns' boats, and boats to other places (outposts, founding, exploring, routes, the trading ship).
- The file of the daily rules is now two: the live goods with the ways that carriers go, and the rest of each day.
- The file of the screens is now two: the cards, and the top bar with buttons, hints and questions.
- The scene's file is now two: the land (islands, rocks, terraces, the signs on the map), and the rest (starting up, light and sky, the test switches).
- Every function was moved whole, with its comments, and `tools/run/split_check.py` finds nothing lost, changed or doubled.
- The largest file of the six was 276 KB; the largest of the new ones is 111 KB. The list of the town's files, in their order, stands at the top of `field_base.gd`.
- The scripted game ends exactly as before, day by day and house by house.
