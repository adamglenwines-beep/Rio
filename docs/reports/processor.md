# The late town and the processor (FPS2, 29 December 2026)

**At 1x the processor's work in the big harbour town fell from 66 to 28.5 ms a picture on Adam's PC (v1.550). At High the graphics card is now the limit: it needs about 45 ms by itself. More work on the processor cannot make High faster than that. What is left there is mostly the stutters.**

Adam asked for ways to take work off the processor, C++ included. This says where the time goes, what was done, and what I would do next.

## How to read the numbers
- A picture lasts as long as the slower of the two: the processor or the card. 33 ms is 30 pictures a second.
- "High" and "Low" are the picture levels. At Low the card has little to do, so Low shows what the processor needs.
- "1 in 10 over" is how long the slowest tenth takes. That is what one feels as unevenness.
- *PC* = measured on his machine (i7-3770, GTX 1050 Ti). *Cloud* = a rented machine that computes 2 to 3 times faster. Cloud numbers show what became less, not how fast it is for him.

## Where the time goes now
### 271 families with a big harbour (town270), 1x, PC
| | v1.549 | v1.550 |
|---|---|---|
| Low, a usual picture (what the processor needs) | 66.2 ms | **28.5** |
| Low, 1 in 10 over | 91.0 | **36.5** |
| High, a usual picture, once it has settled | 98.4 | **47.2** |
| High, 1 in 10 over | 124.2 | **51.5** |
| the card alone, High | 45 to 48 | 45 to 48 |

Of the 28.5 ms, about 10 are the engine handing the picture to the card, and the rest is mostly our scripts:

| part | v1.549 | v1.550 |
|---|---|---|
| the sea under the boats, wakes | 21.5 | 4.3 |
| fish and food carriers | 8.5 | 3.3 |
| fishing boats | 4.3 | 2.9 |
| people and carts | 5.4 | 2.0 |
| bars and panels | 4.3 | 1.0 |
| the boats' ways | 8.7 | 0.7 |
| trading boats | 1.4 | 0.6 |

Within these, no single function stands out any more. The dearest takes 0.35 ms a picture in the cloud.

### The late town (`late`), 1x, PC
Low: 23.8 -> **17.4 ms**, 1 in 10 over 39.4 -> **19.9**. High: 42.2 -> 42.3, because the card needs 41.5.

### 633 families (town630)
**Not measured on his PC.** In the cloud a usual picture needs less than half of what it did: see "Before and now" below.

## What was done
### In v1.550
- The sea's height is worked out for all boats together, and with a simpler sum for those far off or out of sight.
- Whom a boat must give way to is worked out on a second core.
- Who walks where is written down and asked again only when something changes.
- The bars are drawn only when a word in them changes.
- The time meter looked for a Linux file on Windows, thirty times a picture. It no longer does.

### New since v1.550 (this branch)
- **Slow after loading a town.** His PC took 62 ms a picture for the first 75 seconds, with the clock standing still, where the cloud was quick. **Likely cause, not proven until his PC answers tests 065 and 066:** Git on Windows ends each line with one sign more. The game then thought its own rules had changed and threw away all 2,067 ways saved with the town. With such files the cloud became slow as well: 10.1 s of work instead of 0.7. It now goes by the words in a file and not by its line ends: 0.8 s.
- **After a new version** the ways really have to be found again. For the 1,426 ways on foot that took 4.3 s and takes 2.0 (cloud), and they are the same ways to the last bit (6,717 pairs of places in three towns).
- People's heights on lanes and stairs are kept, and after a load everybody is on the road sooner.
- **Fewer stutters.** Once a second the whole top bar was worked out in one picture; now a part of it in each. When somebody set off or came home, everyone on the road was looked at anew; now only who changed. When the town is drawn again (a family comes, a house grows), four long stretches of work are cut into small ones. With 271 families the longest was 117 ms and the longest left is about 35 (cloud). The work is the same, spread over about a third more pictures.

### Before and now, cloud, 1x
Everything of FPS2 together: v1.546 against this branch. Computing only, no picture drawn, 1,500 pictures in the morning, on one quiet machine, three times in turns. The middle of the three, in ms; the three were at most 14 % apart, the usual picture at most 4:

| town | | a usual picture | 1 in 10 over | 1 in 50 over | the longest |
|---|---|---|---|---|---|
| `late` | v1.546 | 3.7 | 7.7 | 11.4 | 28.7 |
|  | **now** | 2.8 | 3.8 | 4.6 | 14.7 |
| 271 families | v1.546 | 9.4 | 17.9 | 29.4 | 58.4 |
|  | **now** | 4.5 | 7.4 | 19.3 | 46.5 |
| 633 families | v1.546 | 17.4 | 37.1 | 77.1 | 159.1 |
|  | **now** | 8.2 | 26.2 | 49.9 | 143.3 |

In the two big towns the longest pictures come while the town is drawn again. With 633 families one such picture still takes about 140 ms.

## C++: tried, and where it stands
C++ works and gives the same game (`docs/reports/cpp-test.md`). It needs a Windows library in the repository, and each rule that moves there has to be kept twice, so that the game also plays without it.

| job | scripts before | scripts mended | C++ | choice |
|---|---|---|---|---|
| waves under the boats and wakes, each picture (cloud) | 2.7 ms | about 1.4 (another run) | about 0.9 | scripts |
| ways after a new version, once (cloud) | 4.3 s | **2.0 s** | about 1.2 s (estimate) | scripts |
| the same on several cores | 4.3 s | | 0.6 to 0.9 times as fast with 2 to 6 at once | no |

In both cases asking less often brought more than half of what C++ could. What C++ could still win is small: at most 2 ms a picture in the big towns (cloud, estimate), for some 300 to 600 lines kept twice. I would come back to it if a much bigger town becomes the aim.

## What is left, best first (gain against risk)
| idea | what it could bring | risk |
|---|---|---|
| **1. The card.** Lighter High level, or Adam plays at a middle level | High is held at about 45 ms by the card. Everything below 33 ms has to come from there | he must like the look |
| **2. The drawing hand-over on a core of its own** (a Godot setting) | PC, Low: town270 29.2 -> 18.6 ms, late 18.0 -> 14.8. Little at High, where the card is the limit | Godot calls it experimental; one 251 ms picture has no explanation. Only after a long run without fault. An offer, in no version |
| 3. Lanes, door steps and the trades, cut into small parts too when the town is drawn again | the last stutters of a redraw: 25 to 40 ms with 271 families, up to 140 with 633 (cloud) | small; they hold on to things while they work |
| 4. C++ for the sea, the boats and the walkers | about 2 ms in the cloud, perhaps 5 for him | a library to build, rules kept twice |
| 5. Fewer things for the engine to hand over | up to a few of its 10 ms | tried with the houses, see below: it got worse |

**Tried and dropped:** packing many wall pieces of houses into fewer things. There were half as many things, yet a far view took longer (7.3 instead of 6.1 ms, cloud) and the card got more to draw. The engine already draws equal pieces in one go. One shape made of all 12,899 wall pieces would take 300 to 500 MB of the card's memory.

## What was checked
All on the last state of this branch, with v1.553 merged in, unless it says otherwise.
- The scripted game of many days ends in the same coin, goods, families, levels and houses as before.
- Where everything stands: 271 families, morning, evening and night, near and far, against v1.553. From the 22nd picture after the load on, every boat, person and load is in the same place to the last digit written. In the very first picture 22 fewer people are drawn; by the 12th all are there.
- The ways: 6,717 pairs of places in three towns, the same to the last bit.
- 208 rule tests, 14 stories, a new game after an old one, three days of the late town: all pass.
- Is every picture up to date after 36 changes in the late town: no fault. With 271 families: the one old fault below (tried just before v1.553 was merged in).
- Closing the game early, 60 tries (five ways out, six moments, two towns): always gone within 3 seconds.

## What falls short
- **His PC, 30 Dec (tests 069, 070; v1.550 against this, High, 1x).** 271 families: 61.7 and 59.9 ms a picture in the first 20 s after loading, 61.4 and 47.8 in the next 25, then 47.1 and 47.1: the card holds it there. Longest stop in those 45 s: 252 and 198 ms. At Low, 1 picture in 10 took over 36.9 and 33.7 ms: the aim of 35 is met. Late town: the same within the noise (42.4 and 42.3). Saved in the cloud, both towns lost their ways on his PC, so they were slow at first. A town saved there keeps them, with v1.550 as with this version (tests 075, 076): the clock stands about 1 s in place of about 30. Never timed there: town630.
- The picture check on town270 still says "2 faults" when terrace walls are pulled down. v1.546 says the same. It is six corners in the paving of one piazza, drawn 0.03 mm apart (rounding). Nobody can see it.
