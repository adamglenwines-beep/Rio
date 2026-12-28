- **The dock has a new card, after your mock-up:** dark, in the middle of the screen, with the pages Boats, Routes and New town. Click the dock as before. The tools at the foot of the screen step aside while it is open; Esc or the
  round cross closes it. A town without a dock has the same card: its town card's Boats tab opens it.
- **Along the top: boats free and owned** of each kind, and the berths in use. Click the berths for the dock itself: how many berths are deep enough for which boat, how calm its water is, and Delete.
- **One row a route:** what it carries, where to, how often, its boats, and what is aboard (or came with the last trip) of what fits in. Point at a row for more: which store it loads from and lands in, when it is there, coin a day,
  what waits or stayed behind and why. A route that cannot sail is red with the reason ("No free berth", "Too shallow").
- **The map shows the routes** and where the picked route's boats are now. Click a town to pick its route. Islands nobody has charted are dim, with a question mark.
- **Under the map, the picked route:** boats − and +, how often − and +, pause, and delete.
- **New: more boats on one route.** They sail as one row and count as one of the town's four routes.
- **New: pause a route.** Its boat stays at home, takes nothing and costs nothing until you let it go on. A trip already begun is finished.
- **New route opens a box:** the town, the good (by its picture), the boat or by land, how often, and which store house at each end where there is a choice. What it takes, when it is there and what it costs stand below. What cannot be is
  grey; point at it for the reason.
- The Boats and New town pages have their old lines and buttons in the new card for now. With a boat loaded for a new town, "Choose a spring" closes the card and takes the well in hand.
- For developers: the parts of the card are in `scripts/cards/card_kit.gd`, for the production screen, the house card and the store house card to use too.
- **The production screen is new** (UI2, after your approved picture). Open it as before: its button, its key, or a good in the top bar.
- **Every good has two bars:** green is what was made, gold is what was wanted. Red with a warning sign means that families go without it, or that a maker stands idle. Point at the sign to see which. The last number is what is in store; point at it to see how long it lasts.
- **"Wanted" is one count for every good:** what was taken that week, and what families went without. So 98 fish taken and 6 families without is 104 wanted.
- **On the right, the good you picked:** its two lines over 1, 7, 30 or all weeks, how many families are short, and what would mend it. A click on "To fix it" takes you to the place, or opens the list of reasons. When the game does not know a cause, the box is not there.
- **Under it, small buttons:** who makes it and who uses it (click a line to go there), what spoiled, what is in store (the graph changes to that), and how it was carried.
- **Each town has its own name at the top.** You can look at another town without leaving the one you are in. With many towns, "+3" opens a list.
- "Stop at", "Keep back" and "Copy to" are where they belong, under the good. The chain and "Show on map" are the two big buttons.
- Esc closes it. The tools step aside while it is open.
- Mended on the way: timber no longer says that families are short of it. What they want is firewood, and that has its own line.
- **Menu, Graphics: the words light, medium and heavy are measured now** (GTX 1050 Ti, a late town, three views; the milliseconds stand in `data/quality.json`). The sea was called heavy and is light in views of the town.
