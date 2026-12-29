# The evening of lights on the water (FEAST1, 29 Dec 2026)

Claude's own project; Adam has said yes to it. It is Claude's to shape: this page says what it wants to be and what was decided, so that a later
session does not turn it into something else. Rules `godot/scripts/feast.gd`, drawing `godot/scripts/feast_view.gd`, numbers and what each means
`godot/data/feast.json`, tests `godot/tests/feast_test.gd` (rules) and `godot/tests/qa/feast.gd` (a whole evening in a real town).

## What it is

One evening a year, in high summer, a town that has a church or a chapel sets small lights on the water. The model is Stella Maris at Camogli (the
first Sunday of August). After the evening bell people come down by their own lanes and stand at the water, some with a child, some with a lantern.
When the first light is on the water the bell rings once more. The lights drift out and burn down one by one. People go home. In the morning
nothing is left.

It must stay quiet. No fireworks, no dancing, no music, no crowd noise. The game does not announce it: no message, no reward, no points. Somebody
who is not looking misses it, and that is all right.

## What was decided, and why

- **Which evening:** the third week of summer. A sunrise is a week and a year has 16, so it is week 7, 23, 39, 55 ... of a game: once in 16 days of
  playing. Fixed, not by chance, because such a day is fixed.
- **Which towns:** a church or a chapel that stands, at least 4 families, and at least 8 places to stand at the water. A town without either has no
  such evening; so there is something to see that a church brings, but nobody says so.
- **Nothing in the rules changes.** Nothing of the evening is asked by any rule, nothing is saved. It is worked out from the clock and the town as it
  stands, with seeded chance. So at 5x and 10x it only goes by faster, and after a load it is where it was.
- **Who comes:** only families of whom nobody is out at the bell and who have no boat that fishes that night. Whoever still carries something goes on
  carrying, as on any evening. That is the honest way: the people of the evening are not taken away from any work. Porters who belong to no house
  cannot be told; they are few, and carry on too.
- **At most 64 people a town**, and nobody who would walk longer than about a minute: they would not be home before dawn. In a big town that means
  the houses near the harbour come and those far up the hill do not.
- **Boats stay at their moorings.** Making them sail would touch what the rules know of them. They lie there with a lantern on the foredeck. The boats
  that fish at night go out at midnight as always, without one.
- **The lines hang on the houses**, along the fronts that look on the harbour, a little above the doors, and lanterns stand at the outer side of piers
  and quays, just below the planks. No poles: a pole beside the sea stands in somebody's way.
- **The bell** rings with the game's own bell, once more, at about eight in the evening, at 1x like every bell.
- **The town's book** writes "In the evening lights were set on the water." the first time, and then not before three years have gone by. "Nobody
  worked." is added only when it was so: from the first light until midnight nobody of that town carried a load. In a big busy town it is mostly not so.
- **To look at it without waiting:** start the game with `--everyfeast` after the `--` (every evening is that evening), or set `every_evening` in
  `data/feast.json`. The book does not write of those. `--nofeast` or `on: false` switches it off.
- **Clicking somebody there** does not take the camera along (One person's day): the people of the evening are only drawn, that tool asks the rules.

## What it costs

COSTS

## What could be better

WEAK
