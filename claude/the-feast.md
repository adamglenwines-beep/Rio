# The evening of lights on the water (FEAST1, 29 Dec 2026; FEAST2, 30 Dec 2026)

Claude's own project; Adam has said yes to it. It is Claude's to shape: this page says what it wants to be and what was decided, so that a later
session does not turn it into something else. Rules `godot/scripts/feast.gd` and what each of them does there `godot/scripts/feast_life.gd`, drawing
`godot/scripts/feast_view.gd` and the people who stand there `godot/scripts/feast_folk.gd`, numbers and what each means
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
- **About 64 people a town**, and nobody who would walk longer than about a minute: they would not be home before dawn. In a big town that means
  the houses near the harbour come and those far up the hill do not.
- **Boats stay at their moorings.** Making them sail would touch what the rules know of them. They lie there with a lantern on the foredeck. The boats
  that fish at night go out at midnight as always, without one.
- **The lines hang on the houses**, along the fronts that look on the harbour, a little above the doors, and lanterns stand at the outer side of piers
  and quays, just below the planks. No poles: a pole beside the sea stands in somebody's way.
- **The bell** rings with the game's own bell, once more, at about eight in the evening, at 1x like every bell.
- **The town's book** writes "In the evening lights were set on the water." the first time, and then not before three years have gone by. "Nobody
  worked." is added only when it was so: from the first light until midnight nobody of that town carried a load. In a big busy town it is mostly not so.
- **To look at it in any town:** Test tools, Look, "Lights on the water: this evening". On: every evening is that evening until it is switched off;
  after the bell it counts from the next day. It is not saved; a new game or a load leaves it as it is. If there will be nothing to see in the town he
  looks at, the button says why (no church or chapel, fewer than 4 families, no room by the water, nobody lives near it).
- **The same from outside:** start the game with `--everyfeast` after the `--` (every evening is that evening), or set `every_evening` in
  `data/feast.json`. The book does not write of those. `--nofeast` or `on: false` switches it off.
- **Clicking somebody there** does not take the camera along (One person's day): the people of the evening are only drawn, that tool asks the rules.

- **Checks:** `tests/feast_test.gd`, a few lines in `tests/place_sound_test.gd` (the bell), and in a real town `tests/qa/feast.gd` (who stands where, a load and a new game
  in the middle, the morning after; `--way=rules` with and without `--nofeast` for the rules; `--way=close` for closing in the middle).

## The second go (FEAST2, 30 Dec 2026)

Adam saw it: "Love the feast! You should be proud! If you'd like, please work on this for up to 4 more rounds. It looks beautiful". So the question of each round
was not what could be added but what was missing. What it must not become is in "What it is" above.

**Round 1: the people live while they stand there.**
- **Whoever sets a light goes to the water and bends down for it.** It is lit in the hand, the hand lets it go near the water, they stay down for a breath,
  rise and step back. A child does it rather than a grown-up, when a family has one.
- **They look.** Each follows one light with their head: their own, or one that was set near them. Two who stand beside each other turn to each other for a few
  seconds, the second a moment after the first. A child that has set a light sometimes points at it, and a grown-up looks down to it.
- **Nobody stands like the next one.** Some hold their hands together before them; a few sit: on the beach with their arms round their knees, on a quay with their legs
  over the edge, now and then with the forearms on their knees. At most nine in a town, children more often. Old paintings of people talking in Riomaggiore and Lerici, which Adam pointed to, were
  looked at for that. Not taken from them: rings that face each other (this evening everybody looks at the water) and leaning on a wall (they stand where there is none).
- **How:** 27 postures of the man and of the woman, worked out from the game's own standing figures by `tools/kit/people/new/evening.py` (the walk is taken
  apart into stiff pieces, feet and hands are told where to be, knees and elbows follow, a skirt falls on the legs) and kept in `kit/people/evening.res`. The game goes softly from one to another (`shaders/evening_people.gdshader`).
  The file is read in when such a day begins. Whoever makes `people.res` anew has to make this one anew too; a test says so.
- What each does when is seeded and hangs on the clock alone, like everything of the evening: after a load everybody goes on where they were.

**Round 2: the lights are not beads on a string.**
- **A breeze over the bay:** a slow pattern, another one each year, moves all lights to and fro on their way out. Those near each other go together; between two such places they gather or
  part. Two that meet push each other aside. It is tried out beforehand, so that none is blown on to the land or under a pier; where there is no room, there is less breeze.
- **Boats:** none drifts into a boat that lies there, and when one comes in or goes out at night they part before it and lie beside it.
- **They do not all burn alike:** about one in seven burns down early, after half a minute or less. Each flickers before it goes out. And **one burns longest**, one of those far out, alone on the dark water until just before dawn. Nothing says so.

## What it costs

**After FEAST2** (30 Dec 2026, `late`, 64 people, old and new taking turns twice on one of GitHub's machines):

- **On the evening** the processor needs 1.4 to 1.5 thousandths of a second a picture instead of 0.8 to 0.9: the people 1.0 to 1.1 (before 0.3), the lights and lanterns 0.4 to 0.5
  (before 0.55 to 0.6). So 0.6 to 0.7 more. Who only looks about is worked out in every second picture, farther off in every third.
- **For the graphics card** at most 17 calls more of 1,300 to 5,200, and about as many triangles as before (mostly within 1 in 100, once 4 in 100 more). Its time on Adam's GTX 1050 Ti is not measured.
- **On other days:** `evening.res` (4.3 MB) is not even read in.
- **The rules:** a day and night in `late` and in `town270` with and without the evening, compared again: the same, part by part.

**The first go**, measured on 29 Dec 2026 in the save `late`, with 64 people, 47 lights on the water and 53 lanterns:

- **On every other day:** one comparison, 0.15 millionths of a second a picture; no mesh, no light, no walker.
- **On the evening:** about 1 thousandth of a second a picture for the processor (lanterns 0.6, people 0.4), 8 or 9 things more to draw (of 2,167), 160,000 to
  420,000 triangles more (the people, of 3 to 4 million). Three real lights, no shadow. Not measured on Adam's GTX 1050 Ti.
- **To work it out:** about 0.65 s for one town on the cloud's machine, cut into 450 pieces of at most 2.5 thousandths of a second a picture; a few single pieces
  (the first way to a new spot) took up to 30.
- **The rules:** one day and night in `late` and in `town270` (all three towns) with the evening and without it give the same saved game, part by part, but for the time
  it was saved. (The kept ways are the same ones, 766 and 2,017 of them, but lie in
  another order; between two runs without the evening they do too.) The town's book is left
  out of that: it has its line.

## What could be better

- **Whoever still works walks past, and now and then through, the people who stand there,** as if it were any evening. A next round could lead them round, in the drawing alone.
- **People in the dark part of a harbour are hardly seen:** only two places have a real light. A next round could give those ends a little light of their own; it must stay dark.
- Sitting down and getting up is a straight change from one posture to the next: seen from close by, a man bends down very low on the way. On a quay two who sit down side by side are close.
- Sitting on a quay is rare: only who stands right at a free edge can, two or three in `town270` and nobody in `late`, where they stand on the beach. The forearms on the knees are rarer still, and no picture shows them yet.
- Up to 66 people come down a few lanes within a minute; near a narrow door or stair some walk close to each other or through each other.
- A lantern on a boat is only a picture on its foredeck; nobody is aboard.
- Clicking somebody (One person's day) does not work for the people of this evening.

Pictures of the second go: `docs/progress/adam-feedback-2026-12-30/feast2-*.jpg`.
