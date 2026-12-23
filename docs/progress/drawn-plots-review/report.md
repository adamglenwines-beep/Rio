# Drawn plots: from the first click to the finished house · 23 December 2026

This is a report only. Nothing in the game changed. The version label did not change.

## The short answer

- **Houses are built exactly as the plan shows them.** Approved houses never moved or turned: not when they upgraded, not
  after saving and loading, not when I drew more round them.
- **But Ctrl+Z in the Plots tool can take away homes with families in them.** The Undo button does the same. This is the
  worst fault. I would fix it first.
- **How you draw a lane changes how many houses fit.** One lane gave 11 houses drawn one way, and 5 drawn the other way.
- **There are four smaller faults.** They are in the table.
- **Every fix is a small job.** Together they are about 190 lines of code. I tried each one in a private copy of the game.
  The pictures come from that copy.
- **None of the fixes moves an approved or built house.**
- **The game has no working test that draws a shape.** That is how these faults got through. I wrote ten, see below.

| | What goes wrong now | How often | Lines of code |
|---|---|---|---|
| 1 | Ctrl+Z takes away homes with families. It can also put houses on a lane or in a building | When you press it after families moved in, or after you built something | 60 |
| 2 | The way you draw a lane changes how many houses fit | Lanes that bend or loop inside the shape | 45 |
| 3 | Added pieces and paving vanish | Every shape that has them | 25 |
| 4 | Two houses on one spot | Rare: 2 of 162 test layouts | 12 |
| 5 | A shape where no house fits cannot be removed | Ground too far from water, or too steep | 25 |
| 6 | Plus and minus stop working | Rows round a strong bend | 20 |

None of the fixes makes planning slower in a way you would notice. Only fault 6 adds a little, and only on loops.

## 1 · Ctrl+Z takes away homes with families in them

![Ctrl+Z, now and with the change](1-undo.jpg)

- **Now:** I drew two shapes and approved 13 houses. Families moved in. Two days later I pressed Ctrl+Z twice. By the
  next day, 6 homes and their families were gone.
- **Change:** a home with a family stays. Houses nobody lives in go back to being planned, as now.

**It also takes away homes you never drew:**

![Cottages round a cistern](1b-cottages.jpg)

- **Now:** I drew and approved two houses. Then I built a cistern. Five cottages came by themselves, and five families
  moved in. One Ctrl+Z took all five cottages away at once, families too. They had not come back 11 days later.
- **Change:** they all stay.

**Why.** Ctrl+Z in the Plots tool puts back the whole list of approved houses, as it was before that step. It does not
look at what happened since. It remembers up to 200 steps, however many days ago they were. The game only says
"Undone." The Approve plots tool already has the right rule: it will not take back a plot with a family in it.

**It can also put houses where something else stands now:**

![A house on a new lane](1c-undo-lane.jpg)

- **Now:** I binned a plan, drew a side lane there, and pressed Ctrl+Z. The planned houses came back, one of them on the
  new lane. I could approve it, and it was built there.
- **Change:** a house comes back only if its ground is still free. Here two stay away. The second one reached just over the
  edge of the lane.

![Houses built into a store house](built-1d-redo-building.jpg)

- **Now:** I approved a plan, took it back with Ctrl+Z, and put a store house there. Then I pressed Ctrl+Y. Two houses
  were built into the store house.
- **Change:** those two are left out.

And the job itself:

- **Job:** small, about 60 lines.
- **What could break:** Ctrl+Z will do less than you may expect. So the message must say so. For example: "Undone.
  6 homes have families, so they stay."
- **Slows planning:** no.
- **Until it is fixed:** loading a saved town empties the undo list. After that, Ctrl+Z cannot reach back to earlier days.

## 2 · The way you draw a lane changes how many houses fit

![The same lane drawn both ways](2-lane-direction.jpg)

The arrows show which way I drew the lane.

- **Now:** 11 houses if you draw the lane inwards. 5 if you draw the same lane outwards.
- **Change:** 11 inwards, 10 outwards.

![A loop drawn before its road](2b-loop-first.jpg)

- **Now:** a loop drawn first and its road second gives 8 houses. The road first gives 19.
- **Change:** 21 and 19.

A lane that lies wholly inside the shape has the same fault. My test gave 3 houses now, and 5 with the change.

**Why.** The lanes cut your shape piece by piece, in the order you drew them. A piece at the edge opens the shape up. A
piece in the middle makes a hole instead. The game is stricter at the rim of a hole than at the edge of the shape, so on
a bend most houses are refused.

**How often.** I made 216 layouts of lanes on Capraia and drew each one several ways. I chose layouts that bring this
out, so your own towns will show it less.

| | Now | With the change |
|---|---|---|
| Houses, drawn one way | 3,792 | 4,453 |
| Houses, every lane drawn from its other end | 3,735 | 4,395 |
| Layouts where the way of drawing changes the count by 5 or more | 17 | 0 |
| Worst case | 23 houses or 9 | 25 houses or 21 |

One to four houses of difference can stay. That is normal: a row is laid out from the start of its lane.

- **Job:** small, about 45 lines.
- **What could break:** more houses means a few more small overlaps. They stay as rare as now: about 1 for every 60
  houses, nearly all under 2 m².
- **Slows planning:** no.

## 3 · Added pieces and paving vanish

This is step 1 of my first report. The picture comes from there too. Added pieces are the small scraps stuck to a house.

![Pieces that vanish](../layout-review/built-1-sharp-junction.jpg)

This time I looked at when it happens:

- **Now:** the piece and the paving are built first, and can stand there for days. They vanish the next time you draw a
  lane or place a building, anywhere in the town, or load it. In one test, 5 pieces became none, and 424 strips of paving
  became 207.
- **Change:** they stay. If you bin a shape, its paving goes with it.
- **Job:** small, about 25 lines. The paving must be saved with the town.
- **What could break:** saving and loading.
- **Slows planning:** no.

## 4 · Two houses on one spot

![Two houses on one spot](4-one-spot.jpg)

- **Now:** a house of 21 m² is planned inside one of 46 m². Both could be approved. Both were built, and a family moved
  into each.
- **Change:** one house on that spot.

**Why.** After the rows are laid out, the game puts houses on ground that is left over. If a house already stands wholly
inside that ground, the game forgets to cut it out.

- **Job:** small, about 12 lines.
- **What could break:** very little. In my test the number of houses stayed the same: 4,984 before and 4,983 after.
- **Slows planning:** no.

## 5 · A shape where no house fits cannot be removed

![A shape with no houses](5-empty-shape.jpg)

- **Now:** no house fits here, because it is too far from drinking water. The bin is lit, but it does nothing. Only
  Ctrl+Z removes the shape. After saving and loading, Ctrl+Z cannot reach it either. Then nothing I tried removed it, and
  I could not draw on that ground again. It can also leave strips of paving with no houses.
- **Change:** the bin takes the shape away. No paving where no house fits.
- **Job:** small, about 25 lines.
- **What could break:** the large bin would also take away any other empty shapes in the town.
- **Slows planning:** no.

## 6 · Plus and minus stop working on a strong bend

![Plus and minus](6-plus-minus.jpg)

- **Now:** the first press works. Then both buttons go grey. The game says the houses "must stand side by side in one
  run". They do. The game reads their order wrongly when the row turns more than about a quarter circle.
- **Change:** the game reads the order from wall to wall. Both buttons keep working.
- **Job:** small, about 20 lines.
- **What could break:** which buttons are grey. Straight rows work as before.
- **Slows planning:** only when a loop lies inside the shape. There, ticking takes 0.15 seconds longer, because
  plus and minus now have a long row to work out. That can wait until you point at the buttons.

## A question: a shape that stops just short of a lane

![A shape just short of a lane](7-short-of-lane.jpg)

- **Now:** the shape's corners are 2 m from the lane. Zoomed in, a point only catches a lane from about 1 m away. So 3
  houses turn away from the lane. Two of them have no lane to their door, and cannot be approved.
- **Change:** a point catches the lane from 2.5 m away, however close you are. 2 houses face the lane. The X key still
  turns catching off.
- **Job:** very small, one number in a data file. See question 2.

## What holds

- **Your shape:** clicked round the other way, or from another corner, it gives the same houses. This held in all 216
  layouts.
- **Two shapes side by side:** the same houses, whichever you draw first.
- **Bin it and draw it again, or Ctrl+Z and Ctrl+Y on a plan:** the same houses.
- **Approving:** all at once or one by one, every built house had the outline and the front that the plan showed.
- **Approving some, binning the rest and drawing again:** no approved house moved.
- **Saving and loading:** plans and built houses came back exactly.
- **A long game:** a scripted town drew its 52 houses with your Plots tool and played 108 days. Houses reached levels 1
  to 5. None moved, turned or vanished. With all the changes in, the result was the same.
- **A late town:** I loaded a town on day 80 and drew 6 more houses. Then I played 25 days, saved, loaded and played 10
  more. Nothing moved. I did it again with all the changes in, on the same old save. Nothing moved then either.

## The tests the game needs

**Why these faults got through.** The game has 87 rule tests. None of them draws a plot shape. There is one scripted
drawing test (`--drawtest`), but it cannot finish. Its second click lands on one of the tool's own round buttons, "take
back the last point". So points are missing, and it stops with an error. Its other parts look for free ground, and found
none in the two towns I gave it.

**I wrote ten short stories to replace it.** A story is a short list of things a player does, then a check of what is on
the map. They play the real game with real clicks. All ten take about 100 seconds together:

1. A lane drawn from either end
2. A loop before or after its road
3. Ctrl+Z when families live there
4. Ctrl+Z over a new lane
5. Ctrl+Y over a new building
6. No two houses on one spot
7. A shape where no house fits
8. Plus, then minus, on a bend
9. Pieces and paving after a new lane and a load
10. Ctrl+Z after a cistern has brought cottages

- **Today all ten fail.** With the changes all ten pass. They also pass with the changes from my first report added.
- I would add each story to the game in the same version as its fix. Then the fault cannot come back unseen.
- The 87 rule tests give the same results with and without the changes. One fails both ways, so it fails in the game
  today: `sea_sets_test`. It is about waves, not plots.

## Speed

Ticking a shape takes 0.2 to 0.36 seconds now. With all the changes it takes the same, give or take 0.01 seconds. The one
exception is a loop inside the shape: 0.51 seconds instead of 0.36 (see fault 6). These times are from a cloud machine,
not from your PC.

## What I did not check

- Your own PC and graphics card.
- How often you meet these faults in your own towns. My layouts are made up.
- A house that turns to face a new road behind it. I think it loses its added piece, but I did not see it happen.
- Shapes on other islands. Everything here is on Capraia.
- The undo of the Change plots tool. From the code it looks safe: it forgets its steps when you close the tool.

I tested on v1.339, with Draw plots on and Suggest plots "when asked".

## Small things I noticed

- **A round button can sit where you want to click next.** Your click then presses the button. It can take back a point,
  drop the drawing, or finish the shape too soon. I saw it twice in the game. By my sums it hits up to 1 in 14 thin shapes
  when you are zoomed far out, and almost none when you are close.
- **Plus takes away an added piece for good.** Minus does not bring it back.
- **The message after plus counts only the part of the shape you picked,** not the whole shape.
- **After New game, the garden walls of the old town stay on the empty ground.** They stay until the first house with a
  back yard is built.

## The order I would build them in

1. **Ctrl+Z keeps homes** (fault 1). It is the only fault that takes homes away.
2. **Lane direction** (fault 2). It gives you the most. In the pictures above, the same shape holds twice the houses.
3. **Keep pieces and paving** (fault 3). This is also step 1 of the first report.
4. **The three small ones** (faults 4, 5 and 6), together in one version.

After that, steps 2 to 5 of the first report. Each step is its own version, with its stories, so you can roll it back
alone.

## Questions

Tick one box for each. Or just write the letters in the chat, such as "1a 2a 3a 4a".

1. **What should Ctrl+Z do when families live in the houses?**
    - [ ] a. Keep those homes, take back the rest, and say so (my pick)
    - [ ] b. Take back nothing, and say why
    - [ ] c. Ask me first
2. **A shape that stops just short of a lane**
    - [ ] a. Points catch the lane from 2.5 m, at any zoom (my pick)
    - [ ] b. Leave it as it is
3. **A shape where no house fits**
    - [ ] a. Keep it until I bin it, so I can pull it to better ground (my pick)
    - [ ] b. Take it away at once, and only say why
4. **What comes first?**
    - [ ] a. These faults, then the rest of the first report (my pick)
    - [ ] b. The first report, then these faults

## Where it is in the code

For the Claude session that builds this. All in `godot/`, line numbers from v1.339.

- **1:** `scripts/plot_draw.gd` `_put` (378) puts back `Play.approved` and `Play.fixed` whole. `scripts/plot_field.gd`
  `_zd_after_undo` (16334) never checks the ground.
- **2:** `scripts/plots.gd` `in_zones` (719) gives the shape's edge 0.3 m of slack and a hole none. `scripts/plot_draw.gd`
  `cut` (275) takes the lane pieces in the order they were drawn. The trial gave both the same slack, and cut first what
  is joined to the edge.
- **3:** `scripts/play.gd` (171) empties `annexes`. `scripts/plot_draw.gd` (85) drops the shape and its paving. The paving
  must also be part of the undo step.
- **4:** `scripts/plots.gd` `_pocket_pieces` (1967) keeps only outer rings after `clip_polygons`. The trial split the
  ground in two through the hole first.
- **5:** `scripts/plot_field.gd` `zd_bin` (17099) stops when there are no houses. `_zd_plan_zone` (16575) lays paving after
  `_keep_watered` has dropped the houses.
- **6:** `scripts/plot_edit.gd` `merge_plan` (231) sorts the row by the direction of its first plot.
- **Short of a lane:** `data/plot_draw.json` `snap_min_m`, 1.1 now.
- **Garden walls after New game:** `scripts/plot_field.gd` `_draw_backyards` (10220) stops when there are no yards. So
  `_stone_yards` never clears the old walls.
- **Only matters for tests:** `_cot_sig` (13077) is not cleared in `new_game`. A test that plays the same town twice in
  one run gets no cottages the second time.
- **The ten stories** ran through the game's own `--qa=<script>` switch, with `--plotdraw --askplots`.
