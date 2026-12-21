# Handoff: the real carrying run (21 Dec 2026, unattended)

Brief: `claude/real-carrying-plan.md`. **Live: v1.302 · Real carrying 5: map marks**
https://adamglenwines-beep.github.io/Rio/godot-web/ (Ctrl+F5). Real carrying is **on** by default (Test tools "Real
carrying"; off = v1.297).

## At the top: what fails
- **The fresh start fails with Real carrying on** (passes off): in its 127 days the town does not reach a route, a
  dockhouse, building over water or salted fish shipped (81 of 92 steps). The longer day and the new time (families eat
  once a sunrise, a sunrise a week) slow the town's growth. Not tuned in this run.
- **The end of a sunrise is slower:** same save (speed.save, 2 towns, 101 families), cloud, taking turns:

  | Real carrying | run 1 | run 2 |
  |---|---|---|
  | off | 315 ms | 301 ms |
  | on  | 412 ms | 413 ms |

  About +100 ms in the cloud, so perhaps +300 ms on your PC. Live fish itself goes from about 55 to 120 ms and its
  "rest of the day" from 30 to 100. What I would do: run live fish's steps only when something changes (a landing, a
  carrier coming free), not in fixed small steps, and keep the days' paths between towns.
- RC6's 30-sunrise tuning in the three test towns was **not done**; no numbers were tuned (`TUNING.md` unchanged).

## What was done
| version | chunk | what |
|---|---|---|
| v1.298 | RC1 | one walking speed (1.4 m/s, mule 2.1, cart 2.45) for rules and pictures; a 12 minute day (9 light, 3 night); seasons in the top bar; "Night: looks only" switch; anchovy boats leave mid-night; fish spoils 22:00 the day after landing |
| v1.299 | RC2 | loads child 1, adult 3, mule 12, cart 36; boats 24/72/144 on routes, founding and outposts alike; the fisher and a child carry, "fullest goes first" |
| v1.300 | RC3 | every fish carrier is drawn and moved by the rules; child behind its adult; nobody out at 02:00 (tested) |
| v1.301 | RC4 | "Deliver to" on a fishing house: store house or stall (first fish at the stall 13:32 via the store, 10:41 direct) |
| v1.302 | RC5 | no white 0s (red 0 stays); no numbers on shoppers going home; no larder marks |

## Not done (marked in the plan)
- RC1: no x10 speed step (the fastest step stays x4).
- RC2: stone still takes 1 space in boats.
- RC3: the empty walk back is not drawn; the fish waiting at a landing shows no number.
- RC4: a mule on a leg, a store house's choice of stalls, the dockhouse as a drop-off, carts.
- RC5: clicking a carrier for its card, right-click the generic food icon for all food, the all-food graph line; the
  mule's number was not seen in a picture.
- RC6: the 30-sunrise tuning; mending the fresh start.

## Claude's picks
- Mule 2.1 and cart 2.45 m/s (the old ratio). Even 24 hours with a 3x faster night (the other way: dawn 04:30, dusk 22:30).
- Anchovy boats out at 0.875 of the day, home 0.035 after dawn. Seasons Spring, Summer, Autumn, Winter, four weeks each.
- On the boat leg the fisher and **one** child carry (your two-family example needs exactly that); the other child is
  left for the shopping. A carrier never waits past dusk.
- Carriers are always drawn with Real carrying on; their numbers show only while fish is shown on the map.

## Questions for you
1. Does the walk look right?  [ ] yes  [ ] too slow  [ ] too fast
2. Is 9 minutes of day and 3 of night right?  [ ] yes  [ ] change: ____
3. Is the night dead or fine?  [ ] fine  [ ] too dead
4. Did you see both trips from a gozzo?  [ ] yes  [ ] no
5. Is the mule's number clear?  [ ] yes  [ ] no number  [ ] didn't see a mule
6. Did "Deliver to" do what you expected?  [ ] yes  [ ] no: ____

**Recording a clip on your PC:** click the game, then press **Windows + Alt + R** to start, and again to stop (the Xbox
Game Bar saves it under Videos, Captures). The Snipping Tool cannot record video.
