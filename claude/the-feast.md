# The evening of lights on the water (FEAST1, 29 Dec 2026; FEAST2, 30 Dec 2026, three rounds)

Claude's own project; Adam has said yes to it. It is Claude's to shape: this page says what it wants to be and what was decided, so that a later
session does not turn it into something else. Rules `godot/scripts/feast.gd` and what each of them does there `godot/scripts/feast_life.gd`, drawing
`godot/scripts/feast_view.gd` and the people who stand there `godot/scripts/feast_folk.gd`, how whoever still works gets past them `godot/scripts/feast_pass.gd`, numbers and what each means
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

**Round 3: nobody walks through anybody.** It was the plainest fault, and it was not quite what it seemed. Counted through the whole evening, nearly all who walked through the people standing by
the water were people of the evening themselves, on the way to their places (all of 169 meetings in `late`, 233 of 236 in `town270`). Workers met mostly those who were still walking.
- **Places in the order of arrival.** Each family that comes gets places to which a straight free way leads from the lane, past all who stand there already. Who comes last goes home first, so the way
  back is free as well. (So a family with a child does not go first any more.) Who lives near stays longest, up to two minutes after the bell; everybody is home before dawn.
- **Nobody stands on a lane** or where the families come down (0.9 m), as long as there are places enough elsewhere.
- **Families do not walk in one another:** each sets out, and goes home, a few seconds earlier or later when another one would be on the same bit of lane.
- **Whoever still works goes round them,** the ones who stand and the ones who walk, with or without a load, mules and carts too. When he sets out it is known where everybody will be when he comes by, so
  he begins to go to the side three and a half metres before and comes back softly after. At most 1.4 m; never where there is a wall, a boat, water, a quay's edge or a step. **Only the figure does it:** his way, his hours
  and his load are the rules' and are not touched. Whoever is passed closely turns the head.
- **Sitting down:** the back stays up, one hand goes to the ground and takes the weight; on a quay one leg goes over the edge before the other. It takes 3.4 seconds instead of 2.6.
- **Nobody goes down a wall to the water.** Seen on the pictures: where a harbour's paved ground ends in a wall, who set a light stepped a metre down through it (since the second round). Now they stop at the edge.

Counted from the bell to the end of the night, 20 times a second; "meetings" = two drawn inside each other at least once, in brackets how many of them were deep:

| | `late`, before | now | `town270` (three towns), before | now |
|---|---|---|---|---|
| people of the evening through who stands | 169 (92) | 4 (0) | 233 (106) | 9 (1) |
| people of the evening through each other on the way | 212 (135) | 43 (22) | 446 (225) | 117 (54) |
| workers through who walks to the water or home | 1 (1) | 1 (1) | 73 (41) | 20 (5) |
| workers through who stands | 0 | 1 (0) | 0 | 1 (0) |
| mules through who walks | none there | none there | 31 (15) | 5 (3) |
| mules through who stands | none there | none there | 3 (1) | 1 (0) |

Two walkers of the evening are now inside each other for 2 to 3 in 100 of the time they were before. Nobody was led through a wall, off a quay or into the water in any of these pictures; the farthest step aside was 1.3 m. No cart came by
the harbours of these two saves on that evening: carts are only tested in `tests/feast_test.gd`.

**Round 4, a very little light in the dark ends: tried, looked at, kept.** No lamp was added. Whoever has small lights on the water before them, or a lantern in the hand of somebody beside them, is a little warmer on
the side that looks there (`look.face` 0.12, `look.face_m` 6 in `godot/data/feast.json`; 0 = off). The ground, the walls and the water stay as dark as they were, so the evening is deeper and not brighter. A lantern behind
somebody leaves their face dark. It is a commit of its own and can be taken out alone.

## What it costs

**After rounds 3 and 4** (30 Dec 2026, `late`, 64 people, old and new taking turns twice on one of GitHub's machines, without a graphics card): 1.23 thousandths of a second a picture on average instead of 1.19, the
dearest look 1.33 instead of 1.28. Machines differ: on a slower one the same evening took 1.9 instead of 1.8, so only old against new counts. The plan of the evening takes 0.46 s in all instead of 0.37, in small pieces
spread over many pictures; the longest piece is 23 thousandths of a second as before (in `town270` 31 to 39). A worker's way round is found in pieces too, one piece a picture, the longest 6 (`late`) and 15 (`town270`). On other
days nothing. Not measured on Adam's GTX 1050 Ti.

**The rules after rounds 3 and 4:** a day and night in `late` and in `town270` with and without the evening: the same, part by part.

**After the second round** (30 Dec 2026, `late`, 64 people, old and new taking turns twice on one of GitHub's machines):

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

- **Now and then two still brush each other:** in a narrow lane where a worker meets a family that walks two abreast there is no room to go round, and where a family leaves the lane for its places.
- Whoever goes round somebody keeps his pace; a person would slow down a little.
- **People in the dark part of a harbour are still dark shapes** when they have no light before them. That is meant.
- **Fewer people find a place in some harbours,** for nobody may stand where others have to pass (`town270`: 184 instead of 195 in its three towns; `late`: 64 as before).
- On a quay two who sit down side by side are close.
- Sitting on a quay is rare: only who stands right at a free edge can, two or three in `town270` and nobody in `late`, where they stand on the beach. The forearms on the knees are rarer still, and no picture shows them yet.
- A lantern on a boat is only a picture on its foredeck; nobody is aboard.
- Clicking somebody (One person's day) does not work for the people of this evening.

Pictures of the second go: `docs/progress/adam-feedback-2026-12-30/feast2-*.jpg`, of the third and fourth: `feast3-*.jpg` there.

## For whoever goes on with it

- Rounds 1 to 4 are done; nothing is half built. Adam may film himself sitting down: the three postures between standing and sitting are `DOWN` in `tools/kit/people/new/evening.py` (baked into `godot/kit/people/evening.res`), the seconds
  are `life.sit_s` in `godot/data/feast.json`.
- To see it: `--everyfeast` on the command line, or the button (Test tools, Look). To leave it out: `--nofeast`.
- Checks: `tests/feast_test.gd`; `tests/qa/feast.gd` with `late` and `town270` (`--way=rules` with and without `--nofeast` for the rules).
- Everything hangs on the clock and on seeded chance, so that it is the same after a load. The places must therefore never depend on who happens to be at work just now, only on the lanes and the families' ways.
- What I would do next, if anything: families that walk two abreast go behind one another where a lane is narrow; that is what is left of the brushing.
