# House plots: layout review · 22 December 2026

This is a report only. Nothing in the game changed. The version label did not change.

## The short answer

- **None of your six answers was ever built.** All six faults are still in the game.
- **All six can be built.** I tried each one in a private copy of the game. The pictures come from that copy.
- **Approved and built houses never moved**, in any test.
- **You would not notice a slowdown.** Ticking a shape takes 0.1 to 0.4 seconds now. All the changes together add
  0.01 to 0.02 seconds.
- **I found one more fault. It should be fixed first.** Small pieces on the plan vanish when you approve. See the
  next section.

**Why they were never built.** Your answers turned into the **Change plots** tool (v1.204 and v1.205). The plan for that
run says "The planner keeps suggesting as now". It also lists changes to the planner under "do not build". And the
**Merge** button in that tool does not work on houses in a shape you drew. So with Draw plots on, you cannot merge
these pieces by hand either.

| | Your answer | Built before? | Size of the job | Time added per shape |
|---|---|---|---|---|
| 1 | Sharp junction | No | Small. Medium if crossings are included | 0.002 s |
| 2 | Triangle beside a square plot | No | Medium. One job covers 2, 3 and 6 | 0.003 s |
| 3 | Sliver at the end of a row | No | Same job as 2 | Same |
| 4 | Small loop | No | The largest of the six | 0.002 s |
| 5 | Lanes that converge | No | Medium | 0.002 s |
| 6 | Scrap at the end of a back-to-back row | No | Same job as 2 | Same |

Small means under 100 lines of code. Medium means 200 to 350 lines. The largest is about 380 lines. I already have
working trial code for all of them, so none starts from nothing.

## Fix this first: pieces vanish when you approve

![Built houses, now and with the change](built-1-sharp-junction.jpg)

On the plan, a scrap shows as a small piece stuck to a house. When you approve the house, the game forgets that
piece. It is never built. You get a gap in the street, or a hole in the block. The red circles show both.

- In my test layouts, all 9 pieces out of 9 vanished this way. It happens when you approve all at once and one by one.
- Paving inside a drawn shape can vanish too. Answers 4 and 5 need that paving. Without a fix, the small loop lost 26
  of its 60 m² of paving. The converging lanes lost 22 of their 25 m².
- I think it is an oversight. The code was written for plots changed by hand, and those have no added pieces. Drawn
  shapes use the same code (`godot/scripts/play.gd` line 171, `godot/scripts/plot_draw.gd` line 85).

The picture on the right has this fix and answer 1. This fix alone would close the gaps, but each scrap would be a small
block with a roof of its own. The changes below make it part of the house.

- **Job:** small, about 15 lines. The paving must also be saved with the town.
- **What could break:** saving and loading.
- **Slows planning:** no.

## How to read the top-down pictures

- Left is the game now. Right is the change. The ground, the lanes and the drawn shape are the same.
- Red and green mark only what is different.
- The numbers are square metres of ground. A plus, such as +9, is an added piece stuck to a house.
- The pale bar is the front of the house.
- All are on Capraia, on the shore near the start of the main road. I drew the lanes and shapes with real clicks. The
  game pictures use the PC renderer.

## 1 · Sharp junction

![Sharp junction](1-sharp-junction.jpg)

- **Now:** the corner house stops short. A 5 m² sliver is left beside it.
- **Change:** the corner house grows from 50 to 57 m² and meets the row on both sides. The sliver is gone.

The +12 piece in the middle touches no lane, so it cannot be a house. It stays as an added piece (question 1).

**Lanes that cross.** Today the game makes a corner house only where a lane *ends* at another lane. Where two lanes
*cross*, it makes none, and you get odd plots:

![Lanes that cross](1b-crossing.jpg)

- **Now:** plots of 28 and 47 m² with an 8 m² scrap.
- **Change:** one corner house of 56 m².

This goes a little further than your answer, so I ask about it below (question 2). Built, it looks like this. The corner
house is at the top left. The circle shows the triangle from answer 2: a gap now, part of the house with the change.

![Lanes that cross, built](built-1b-crossing.jpg)

- **Job:** small for a plain junction, about 70 lines. Medium with crossings, about 230 lines.
- **What could break:** corner houses could get too big. One early try reached 93 m², so I set a limit of 60 m².
- **Slows planning:** no. About 0.002 seconds per shape.

## 2 · Triangle beside a square plot

![Triangle beside a square plot](2-triangle.jpg)

- **Now:** a 20 m² house with a 10 m² triangle stuck to it.
- **Change:** one four-sided house of 30 m².

(The shapes at the top right belong to the crossing in answer 1.)

This is a new step after the rows are laid out. The game looks at both ends of every row. If the last house can take in
the scrap, it does.

- **Job:** medium, about 320 lines. It covers answers 2, 3 and 6 together.
- **What could break:**
    - On a steep lane, a wider front would climb too much. There the step does nothing, and the scrap stays as now.
    - It can also close a small gap in the middle of a straight row (question 3).
- **Slows planning:** no. About 0.003 seconds per shape, for all three answers.

## 3 · Sliver at the end of a row

![Sliver at the end of a row](3-end-of-row.jpg)

- **Now:** 47 and 57 m², then a 9 m² sliver.
- **Change:** the last two houses share the ground, 54 and 54 m². Both have four sides. The next row's last house also
  grows, from 41 to 48 m², so the two rows meet.

The two share when one house alone would get too wide, or would end up much larger or smaller than the one beside it.

- **Job, what could break, speed:** the same step as answer 2.

## 4 · Small loop of lanes

![Small loop](4-small-loop.jpg)

- **Now:** six odd plots from 18 to 66 m², and two scraps.
- **Change:** four houses of 39 m² in two rows, sharing walls. The rest is paved.

![Small loop, built](built-4-small-loop.jpg)

**How small is a small loop?** I tried several sizes on the same ground. Up to about 16 m across, today's layout is a
mess. Above that, a block would lose half the homes. You choose in question 4. This picture is drawn from the plans, not
taken in the game.

![Loop sizes](4b-loop-sizes.jpg)

- **Job:** the largest, about 380 lines. It needs the paving fix first.
- **What could break:**
    - Fewer homes. In the first picture, 6 become 4.
    - Plus, minus and turn do nothing on these houses.
    - Two thin dark slits show in the paving, where it meets the edge of the lane. They need tidying.
    - If a house already stands inside the loop, or the ground is too steep for the whole block, the loop stays as now.
- **Slows planning:** no. About 0.002 seconds per shape.

## 5 · Lanes that converge

![Lanes that converge](5-converging-lanes.jpg)

- **Now:** two thin houses of 19 m² run out into the point.
- **Change:** one last house of 27 m², about the size of its neighbour. Then paving.

- **Job:** medium, about 280 lines. It needs the paving fix first.
- **What could break:** one home fewer here. More paving: 25 m² instead of 5 m².
- **Slows planning:** no. About 0.002 seconds per shape.

## 6 · Scrap at the end of a back-to-back row

![Scrap at the end of a back-to-back row](6-back-to-back-scrap.jpg)

- **Now:** a 25 m² house with an 8 m² scrap.
- **Change:** one four-sided house of 33 m².

- **Job, what could break, speed:** the same step as answer 2.

## What stays as it is

- **Inside of bends:** 28 test layouts. 26 came out exactly the same. The other two only lost a small gap in a straight
  part of the row.
- **Large loops:** 28 of 28 came out exactly the same.
- **Houses round a piazza:** exactly the same. I drew two shapes round the piazza with the well.

## Do approved houses ever move?

No.

- **In the real game:** I approved 38 houses in 8 runs and let families move in. Then I changed everything round them. I
  binned the rest and drew it again, used plus and minus, drew a new road, saved and loaded, and drew one large shape
  over it all. After every step, no house had moved and none was lost.
- **In the planner alone:** 2,498 approved houses in 280 random layouts. None moved. No new plot ran into one.
- **The game's own tests:** I ran 14 of its rule tests in my copy, 710 checks in all. None failed, with the changes on or
  off.

## The large random test

280 made-up layouts at 21 places on Capraia. I made them to bring out these shapes, so your own towns will show fewer.

| | Now | With all changes |
|---|---|---|
| Houses | 4,979 | 4,918 |
| Added pieces (scraps) | 606 | 319 |
| Plots under 24 m² | 1,054 | 900 |
| Plots that overlap a little | 71 | 33 |

- **Scraps drop by about half.** Of the 319 that stay, about 190 are on steep lanes, where a wider front would climb too
  much. Another 77 touch no lane. With the first fix they are at least built, so they no longer leave gaps.
- **There are about 1 in 80 fewer houses.** A bigger house holds no more families than a small one, so a town would have
  slightly fewer homes.
- **What got worse:** the changes fix more small faults than they make, but ten are new. A plot overlaps its neighbour or
  a lane, by about 1 m² at most. I would clean these up when building.

Each change on its own:

| Change | Layouts it altered, of 280 | Scraps left, of 606 | Houses |
|---|---|---|---|
| Row ends (2, 3, 6) | 146 | 450 | 1 more |
| Corner houses (1, with crossings) | 95 | 452 | 46 fewer |
| Converging lanes (5) | 17 | 598 | 7 more |
| Small loops (4) | 19 | 593 | 24 fewer |

## Speed

- **Planner alone**, old and new taking turns on 49 layouts: 0.118 seconds now, 0.138 seconds with all changes.
- **In the real game**, from tick to finished plan: usually 0.09 to 0.40 seconds now, and 0.11 to 0.36 seconds with all
  changes. The largest rise in one case was 0.06 seconds. Two runs of the same thing differ by as much.
- These times are from a cloud machine, not from your PC.

## Does the old review still hold?

Yes, for the shapes. Every number it lists is still the same in the game. One group of numbers is new (cliffs). These
rules changed since v1.182:

- New lanes also bend round planned houses, and never run over a cliff (rule 2).
- With Draw plots on, plots appear only inside your shapes. A corner house appears only if all of it fits inside
  (rules 12 to 14, 27 and 28).
- Ground along the backs of houses is no longer paved (rules 36, 38 and 40).
- Plots too far from water are left out. Nothing is suggested until you ask. Both are new since the review.
- The check for shut-in yards does not run while a drawn shape is planned (rule 41).

## What I did not check

- Your own PC and graphics card.
- A long game with houses upgrading by themselves.
- The game's own drawing test. It does not work on my cloud machine, with or without the changes. I tested the buttons
  with my own clicks instead: plus, minus, turn, pull a corner, undo, redo, the small hammer and the small bin.

I tested on v1.337, with Draw plots on and Suggest plots "when asked". v1.338 came out while I was writing. It only
changes the carts.

## The order I would build them in

Each one is its own version, so you can try it and roll it back alone.

1. **Keep pieces and paving when you approve.** Small. It closes the gaps at once, and answers 4 and 5 need it.
2. **Row ends (answers 2, 3 and 6).** Medium. It helps most often and costs no homes.
3. **Corner houses (answer 1).** Small, or medium with crossings. It removes as many scraps as step 2.
4. **Converging lanes (answer 5).** Medium. Rare, but a simple gain.
5. **Small loops (answer 4).** Last, because it is the largest job, it is rare, and it costs homes.

## Questions

Tick one box for each.

1. **Pieces in the middle that touch no lane** (the +12 in picture 1)
    - [ ] Build them as a small added block, as the plan shows (my pick)
    - [ ] Leave them as a small yard
2. **Lanes that cross at a sharp angle**
    - [ ] Make a corner house there too (my pick)
    - [ ] Only where a lane ends at another lane
3. **A small gap in the middle of a straight row**
    - [ ] Close it too (my pick)
    - [ ] Only tidy the ends of rows
4. **How large is a small loop?** Measured across the ground inside the lanes.
    - [ ] Up to 12 m
    - [ ] Up to 16 m (my pick)
    - [ ] Up to 18 m
5. **The largest corner house**
    - [ ] 60 m² (my pick)
    - [ ] Another size: ______ m²
6. **Where should the changes work?**
    - [ ] In drawn shapes and in Suggest plots (my pick). Small loops need a little more work for Suggest plots
    - [ ] Only in shapes I draw
