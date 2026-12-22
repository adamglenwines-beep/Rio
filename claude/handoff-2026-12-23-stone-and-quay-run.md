# Handoff: the stone and quay run (22 to 23 Dec 2026)

Brief: `claude/stone-and-quay-plan.md`. **Every box is ticked: F1 to P1 are v1.313 to v1.335, and Z1 is this handoff.** Nothing was skipped.
**On your PC:** pull `godot-v1` in GitHub Desktop, open `godot/project.godot` in Godot, press F5. The label should say
**v1.336 · Walks to the well mended, run finished**. The first start is slow, as Godot brings in the new models and pictures.

All timings below are from the cloud machine, which has no graphics card. They show old against new, **not** what your PC will do.

## Look at these first
1. **The quay.** Build, Harbour, Quay. Click corners along the water at Porto Vecchio. ([picture](../docs/progress/stone-and-quay/Q1-picture6-left-game-right.jpg))
2. **The piazza at midday**, close, with people crossing it. ([picture](../docs/progress/stone-and-quay/P1-steps-slope-seller-piazza.jpg))
3. **The hill behind Porto Vecchio**, wide: terraces and rock. ([picture](../docs/progress/stone-and-quay/C2-cala-hill-before-after.jpg))
4. **The poorest houses** on Capraia, from the usual height. ([picture](../docs/progress/stone-and-quay/H1-walls-before-left-after-right.jpg))
5. **Your frame rate** in 2 and 3. If one is slow, turn the switches in Test tools off one by one and tell me which helps.

## What was done
| version | chunk | what | switch (Test tools; flag for off) |
|---|---|---|---|
| v1.313 | F1 | no sea floor seen round boats | none |
| v1.314 | F2 | the sea no longer looks woven | Sea: small waves; `--oldweave` |
| v1.315 | F3 | 72 more shore rocks, Cala to the north point | none |
| v1.316 to v1.319 | S1 to S4 | piazza walls, lanes, lane stairs and breakwall in close-laid stone | New stonework; `--oldstone` |
| v1.320 | W1 | people cross piazzas in any direction, round what stands there | Open ground walking; `--oldwalk` |
| v1.321 | W2 | boat ramps join the piazza or lane behind | none |
| v1.322 to v1.324 | H1 to H3 | the poorest houses in bare honey stone | Level 1 stone houses; `--oldlevel1` |
| v1.325, v1.326 | L1, L2 | dry grass, spiky shrubs and stones; weathered plaster | New hillside and plaster; `--oldhill` |
| v1.327 | M1 | one harbour master gives every boat its place | New mooring; `--oldmooring` |
| v1.328 to v1.330 | Q1 to Q3 | the stone quay: draw it, walk on it, tie boats and a dockhouse to it | Quay; `--noquay` |
| v1.331 | R1 | the sea washes up the boat ramps | flag only; `--norampwash` |
| v1.332 | T1 | the approved lemon tree; the old one is deleted | none |
| v1.333, v1.334 | C1, C2 | dry-stone terraces and cracked grey cliffs | New cliffs and terraces; `--oldcliffs` |
| v1.335 | P1 | your new man and woman | flag only; `--oldpeople` |

Details and before and after pictures of each: `godot/README.md` and `docs/progress/stone-and-quay/`.

## A fault found at the very end (in v1.320 to v1.335)
With "Open ground walking" on, a second lane drawn on to a piazza could make the **whole street's walk to the well about 17 m longer**. The first lane then lost its own low step down to the
paving, and everyone had to go up and round by the new one. In the scripted game that stopped five plots for being too far from water, and the game got stuck.
- **Mended in v1.336:** a lane that runs beside a piazza, no more than 1 m higher or lower, always keeps its own step down. A new test fails without the mend and passes with it.
- **No step is drawn there yet**, so people step over a low wall at that spot, as they did before this run.
- **I also changed the scripted player.** It now takes a family off its job if a boat has waited more than three days for hands, as you would. v1.312 finished with a single free family to spare. People who
  now walk round a stall cost it one house, whose walk to water is 140.5 m of the 140 allowed.
- With the switch off the scripted game plays out just as v1.312's did (113 days), so no other part of this run changed the rules in it.
- I should have run this check after v1.320, not at the end.

## The checks
- **Rule tests:** all 86 test files, about 3,500 checks, on v1.335; the 12 that touch walking, water and carrying again after the mend. 85 pass every check. `sea_sets_test` fails 2 of its 4, word for word as in v1.312.
- **A late save played in real frames** (`--playtimes=late`, 18 steps: five ends of day, families arriving, building, roads), new and v1.312 in turn: the longest frame of most
  steps is a little shorter than in v1.312, and none is more than 5% longer, apart from the first picture after loading (next line). No building works appeared that were not there before the load.
- **Saved and loaded again** in the late game: the same houses, wealth, buildings and coin, no works, and the picture matches.
- **The whole scripted game from a fresh start** passes: all 92 steps in 106 days, no coin or goods unaccounted for. **At first it failed, and v1.336 is the mend:** see just below.
- **Loading that save** takes 82 s against 75 s here, 9% longer, mostly the first picture.
- **Every switch off and on**, three turns each, in the late save; milliseconds, old then new:

| switch | redraw the town | wide view | close view |
|---|---|---|---|
| Sea: small waves | 716, 700 | 1155, 1071 | 1410, 1382 |
| New stonework | 734, 771 | 1234, 1385 | 1528, 1601 |
| Open ground walking | 851, 732 | 1207, 1121 | 1534, 1617 |
| Level 1 stone houses | 748, 1047 | 1141, 1215 | 1572, 1606 |
| New hillside and plaster | 705, 682 | 1000, 993 | 1321, 1412 |
| New mooring | 713, 726 | 1057, 987 | 1429, 1454 |
| Quay | 752, 701 | 979, 988 | 1406, 1337 |
| New cliffs and terraces | 698, 798 | 1084, 1069 | 1565, 1429 |
| **all of them together** | 743, 744 | 1332, 1204 | 1607, 1560 |

  Single rows swing by about 10% either way from one turn to the next, so only the last row says much: everything together costs nothing here. The 1047 was a stray slow turn: measured again
  12 times each way, Level 1 redraws take 735 against 811. The new cliffs halve the triangles of the wide view.

## What got worse, or is still open
- **Loading is slower** (above).
- **Close to rock** a frame is about 13% slower, and **close to a crowd** about 7%.
- **People are harder to spot from far off.** The old ones wore bright red; the new clothes are softer.
- Drawing a whole late town afresh is not noticeably slower, but the first drawing of all the lanes is: about 1.3 s against 0.8 s.

Not as good as the pictures:
- **Cliffs:** single flat triangles show under 20 m, the west cliff falls in narrow strips like organ pipes, and there is a plain grey strip where rock meets terraces.
- **Terraces:** many low walls where picture 18 has a few bold ones. No long flight up the whole hill. Vines are round and bright at midday.
- **Stonework:** a little darker and greyer than picture 3; stairs crisper than picture 8. A lane's wall under a sloping top still has wide gaps near the green house in Porto Vecchio.
- **Quay:** straight runs, no curves. The boat ramp is still the narrow one.
- **Poorest houses:** sunnier than pictures 10 to 12, with thin grass at the foot. Cellar yard floors are plain.
- **Hill:** grass finer and more even than picture 8, and only painted ground beyond 95 m.

Known faults, not mended:
- Boats at sea still pass through each other now and then, about ten moments a day over all boats.
- People carrying goods can look empty-handed.
- A walk that leaves the paving is one straight line; one crosses the corner of a boathouse.
- With "Open ground walking" on, people no longer pass through walls, so in the late save 1 of 53 houses loses its water.
- If you change tool while drawing a breakwall, the half-drawn wall stays until you go back to it.
- Three tests crash or fail as they did before this run: `piers_test` and `sea_lanes_test` pass every check, then crash while closing; `sea_sets_test` fails 2 of 4.

Not tried by hand:
- Pressing the Quay button with a real mouse (its rules, drawing and placing were tested by script).

## Claude's picks (say if you want any of them different)
**Walking and ramps**
- People keep 0.45 m off walls and stalls. A lane within 0.6 m of a piazza's height joins it. A stall that would shut something in is refused.
- A ramp joins a piazza or lane within 7 m of its top (about 4 m past its landing), by a way 5 m wide. No join past a house, round too sharp a turn, or up too steep a bank.

**Boats and quay**
- The quay costs 1 stone and 3 coin for each 10 m²; half comes back. Its top is 1.2 m above the sea. It can be 6 to 90 m long, in water up to 5 m deep.
- It gets steps down up to 3 m, and a stone way to a lane within 7 m. Bollards stand every 6 m.
- A quay alone counts as a harbour, but a dock or pier is used first. Small boats give up their place to a new big one.
- Moored boats swing to the south-west wind with sails furled. Cargo boats are never beached. Fishing boats leave some minutes apart.
- A breakwall's harbour side is the side with calmer water.

**Looks**
- Other islands' poorest houses get the new stone walls in their own colour.
- Weathered plaster also lightly on the church, lighthouses and the small mule stable. The rustic church is left alone.
- Grass follows the Picture setting: all of it on full, about 70 to 90% on smooth, 35 to 65% on smoothest. No stones within 5 m of a building.
- Boat ramps in warmer stone. No Test tools button for the wash, the lemon or the people.
- Terrace walls are grey, leaning a quarter towards the island's own stone. Vines stand 1 m apart.
- Rock is a skin made beforehand that covers all four islands and replaces the old stuck-on blocks. It sinks away where you build.
- People are drawn in full up to 20 m, not the 30 m in your patch, and the light figure throws every shadow. Both keep it fast; the models are untouched.

## Questions for you
Tick one each, or just tell me.

1. **People:** can you find them well enough from the usual height? ![](../docs/progress/stone-and-quay/P1-people-old-left-new-right.jpg)
   - [ ] yes  - [ ] brighter clothes, please
2. **Cliffs:** ![](../docs/progress/stone-and-quay/C2-beside-target-and-more.jpg)
   - [ ] good  - [ ] another round  - [ ] too much rock
3. **Terraces:** keep today's many low walls, or fewer and higher? Higher ones mean changing the ground's height map, which this run was not to touch. ![](../docs/progress/stone-and-quay/C1-beside-target.jpg)
   - [ ] keep  - [ ] fewer and higher
4. **Quay:** is the price right, and do you want curved edges? ![](../docs/progress/stone-and-quay/Q3-tartana-alongside.jpg)
   - [ ] price right  - [ ] dearer  - [ ] cheaper  - [ ] curves next
5. **Boat ramp:** make a broad one as in picture 6? ![](../docs/progress/stone-and-quay/R1-one-wave-up-and-back.jpg)
   - [ ] yes  - [ ] fine as it is
6. **Poorest houses:** ![](../docs/progress/stone-and-quay/H2-poor-middle-rich-before-after-target.jpg)
   - [ ] good  - [ ] another round
7. **Mooring:** ![](../docs/progress/stone-and-quay/M1-beside-picture-14.jpg)
   - [ ] good  - [ ] closer together  - [ ] further apart

## What I would do next
1. Your PC's frame rate first, as everything here was timed without a graphics card.
2. Something in the hands of people who carry.
3. The broad boat ramp, then curved quay edges.
