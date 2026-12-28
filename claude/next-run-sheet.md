# Next run sheet (started 28 Dec 2026)

**DRAFT. BUILD NOTHING FROM THIS FILE YET.** It is for the run after the one going now (`claude/plots-checks-and-cliffs-plan.md`).
Code: do not start, plan, mock up or look into anything here until Adam has talked it over and this line says "go".

Everything below is Claude's recommendation, made for Adam from reading the game's rules at `147d7b1` (28 Dec, v1.490). He has agreed to none of
it yet. His answers go in the last part, and then each job gets a "go" or is taken out.

Where it comes from: what players loved and disliked in Manor Lords. They loved watching a small town live. They disliked not being told why
something went wrong, and a late game with little left to do.

## The short version

| Order | Job | In one line | Size (a guess) |
|---|---|---|---|
| 1 | **WHY** · Say why | The game names the real cause, and one click takes you there | 2 to 3 rounds |
| 2 | **SEA** · Seasons that matter | Each season has something plentiful and something short | 4 or more rounds, with Adam playing in between |
| 3 | **HOME** · One extra for each house | Hens, a vegetable patch, a lemon tree or a salting barrel | 2 to 3 rounds |

**Why this order.** Seasons make things go short on purpose. If the game cannot say why, that feels unfair, so WHY comes first. The house
extras are most useful in winter, so they come after the seasons.

**Not before:** O11 (every good carried live) and O6 with O12 are out and Adam has played them. All three jobs here lean on them.

---

## Job 1: WHY · Say why

### What is there already
A lot. The house card gives a reason for each unmet need, the production records keep reasons for idle makers, and UI2 will get a "To fix it" box.
The gap is that each reason stops one step too early:

| The game says now | What the player still does not know |
|---|---|
| "nothing left at the osteria" | Too few winemakers? Too few carriers? Too small a terrace? |
| "it needs 2 kinds of food" | Which kinds the family gets now, and which is nearest to being possible |
| "the fish stall did not reach this house" | Why it did not |

### What I recommend
1. **Follow the chain to the first cause.** No wine at this house. The osteria sold out. The town makes 8 and wants 14. The terrace is half in use
   because it is too small. The last one is the cause to show.
2. **Show it as a short row of pictures, at most three:** house, osteria, terrace, with a red mark on the one that is stuck. At most five words.
   The full line only on hovering. This follows Adam's rule "Screens speak in pictures".
3. **One click goes there.** The camera moves to the thing that is stuck, and it is marked on the map.
4. **For the whole town, the three things that hold back the most houses,** each with a number: "wine, 9 houses". At the well's card.
5. **One place in the code finds the cause,** and every card asks it: house card, town card, production screen. Then they can never disagree.
6. **If the game is not sure, it says only what it knows.** A wrong reason is worse than none.
7. **Good news too.** When a house moves up, say in a few words what did it ("Wine arrived"). A choice that worked should be felt.

### What I would leave out
- Pop-up warnings. Nothing interrupts. The town card shows it when he looks.
- A list of everything that is wrong. Three at most.
- Buttons that mend it for him. The game shows what is wrong; he decides what to do.

### Done when
- Small test towns, each with one fault put in on purpose (no seller, no carrier, too few makers, terrace too small, too far, no lane, at its limit,
  no input, winter), and the finder names that fault each time.
- In a late town, mending the top cause really lets houses move up. If not, the finder is wrong.
- The late town's end of day is no slower than 5% more.

### For Code
- Build on `Households.why_not`, `Trades` `out.why`, `Records` (`reasons`, `idle`) and `house_facts.gd`. Do not write a second set of reasons.
- The house card's look is being drawn with Adam. This job gives it the facts; it does not design the card.
- UI2's "To fix it" box should use the same finder. If UI2 is out first, move its cause into the finder.

---

## Job 2: SEA · Seasons that matter

### What is there already
- One sunrise is a week. Four sunrises are a season. So a year is 16 sunrises: **3 hours 12 minutes at 1x, 38 minutes at 5x, 19 minutes at 10x.**
- The top bar names the season. Only the salt pans care about it (full in summer, half in spring and autumn, nothing in winter).
- Since v1.477, lemons, bread, oil, wine and firewood never spoil, and leftover fish can be salted. **So a town can already store for winter.**
  That is the main reason seasons fit well now.

### The idea
**Every season has something plentiful and something short. The skill is to put away the plenty.**

- **Spring:** anchovies and lemons.
- **Summer:** anchovies, fish and salt. The time to salt fish and stack firewood.
- **Autumn:** the grape harvest, then the olives begin. The busiest time for carriers.
- **Winter:** olives and shellfish. Little fish, and homes burn more wood. The quiet time, good for building.

### The numbers I recommend
1 means as much as today. **Each row adds up to 4, so a whole year gives exactly what it gives now.** Nobody gets poorer over a year; only the
timing changes.

| | Spring | Summer | Autumn | Winter |
|---|---|---|---|---|
| Fish | 1 | 1.25 | 1 | 0.75 |
| Anchovies | 1.5 | 1.5 | 0.75 | 0.25 |
| Shellfish | 1 | 0.5 | 1 | 1.5 |
| Lemons | 1.5 | 1 | 0.5 | 1 |
| Wine | 0.5 | 0.5 | 2.5 | 0.5 |
| Olive oil | 0.25 | 0.25 | 1.5 | 2 |
| Firewood burned at home | 0.875 | 0.75 | 0.875 | 1.5 |

Salt stays as it is. Bread, pottery, clothing, stone, clay and wood cutting stay level, so there is always steady work.

The real Cinque Terre was the guide for grapes in September, olives around November, anchovies in early summer and lemons in May. The amounts, and the shellfish row, are my picks.

### I tried these numbers on small made-up towns
This was simple arithmetic, not the real game. It left out walking, carriers and stalls, so the real game will be somewhat harder.

| Town | What happens in winter |
|---|---|
| 20 families, 4 fishers | 1 family a week goes short |
| 20 families, 5 fishers | Nobody goes short |
| 20 families, 2 fishers and 3 anchovy families, nothing salted | 7 or 8 families a week go short |
| The same town, with its spare fish salted | Nobody goes short |
| 20 families, 2 woodcutters | The autumn wood pile is used up on the last day of winter, exactly |

That is the feeling to aim for: a town that lives on one thing suffers, and a town that put some away is fine.

### Three things in the game that would fight against it
1. **Makers rest when the town holds three days' worth** (O8, O9). Then nobody would bring in a harvest. A harvest good needs about six days' worth
   put by for the year. "Enough" must become: enough until the next harvest.
2. **The carriers.** In autumn, wine makers bring in two and a half times as much. In a large town the porters are already busy. Measure this after O11.
   If carriers choke, spread the harvest wider (autumn 1.75) before giving him more carriers for nothing.
3. **The caps on what a town keeps.** A town of about 100 families would pile up about 280 firewood by winter and may keep 200. Raise the cap with
   the size of the town.

### What the player sees
- The season as a picture in the top bar, with four small marks for its weeks.
- **A year strip** on the production screen: four boxes for each good, taller for more. No words needed.
- **One gentle warning in autumn,** as pictures: wood pile, a number of weeks, and green or red. "Wood for 3 of 4 weeks."
- Reasons from job 1 know the season: "Winter: few anchovies".

### Making it fair
- **The first year is at half strength.** The first winter comes after 2 hours 24 minutes at 1x. It should teach, not punish.
- **One choice when a new game starts: Seasons off, gentle or full.** Gentle is half strength. I would make gentle the default until Adam has played it.
- No storms, no failed harvests, no lost boats. Adam has said no threats for now. Winter can always be seen coming.
- No feast days (Adam, 17 Dec).

### What I would leave for later
- How it looks: vines turning gold and then bare, a winter sky, smoke from more chimneys, people picking grapes. These would sell the seasons more than
  any number, but the rules come first. Rain (N22) is a talk of its own.
- Prices at the trading ship that change with the season.

### Build it in three steps, each its own version
1. The numbers behind a switch, the first-year rule and the new "enough". The scripted game plays two full years.
2. The top bar, the year strip and the autumn warning.
3. After Adam has played a full year: tune.

### Done when
- With seasons off, the scripted game is exactly as before.
- Over a full year each good comes to within 5% of today's total.
- A careful town gets through winter with nobody hungry. A town on one food goes short, and the game told it so in autumn.
- No good piles up without end, and carriers catch up within one season after the harvest.

### For Code
- `SaltPans.season(day)` already works out the season, and `salt_pans.json` `seasons` is the pattern to follow. Move the season to one shared place.
- Shares go in one data file. Small catches round badly (a quarter of 4 is 1), so carry the fraction over to the next day.

---

## Job 3: HOME · One extra for each house

### What is there already
A house's function is its main job. N14 with N15 will let Adam fill gaps between houses, and one filling is a vegetable plot, "just visuals for now"
(his words, 27 Dec). His rule for plots is: no gardens on plots, the plot is the house.

### The idea
**From level 2, a house may have one small extra. Each is good at something different, and each costs a pair of hands.** In Manor Lords this is what
made a house feel like more than a house.

| Extra | Where it fits | What it gives that family | Its weakness |
|---|---|---|---|
| **Hens** | A small yard or gap beside the house | A little food all year | Needs a yard |
| **Vegetable patch, with basil** | A larger gap or a terrace beside the house | The most food, spring to autumn | Nothing in winter |
| **Lemon tree** | Almost anywhere, even a small pocket | A little food, mostly in spring | Gives the least |
| **Salting barrel** | Indoors, needs no ground; fishing families only | Saves its own spare fish for winter | Uses salt |

### The rules I recommend
1. **It feeds only that family.** Nothing is sold and nothing is carried to market. So it adds no traffic and cannot replace the growers.
2. **The price is the child's help.** The child tends it and no longer carries. A family's trip drops from 4 to 3. The player gives up a quarter of
   that family's carrying for food at home, which is a real choice.
3. **It costs a few coins once** and nothing after that. No feeding, no clicking, no chores.
4. **From level 2 only,** so it cannot be a short cut to level 2.
5. **It can be the family's second kind of food, but not the third.** Level 3 still needs a town that works.
6. **How much:** hens about 1 crate every 3 weeks, vegetables 1 every 2 weeks outside winter, the lemon tree 1 every 4 weeks. A family eats 1 a week, so none of them
   feeds a family alone.
7. **One for each house, and it can be changed.** The new one takes a season to grow in.
8. **You can see it.** Hens in the yard, a green patch, a lemon tree, a barrel by the door. That is half the point.
9. **"Fill for me"** for a whole street, so that a town of 100 houses is not 100 clicks. The game picks what fits the ground.

### How it fits his rule about plots
The plot stays the house. The extra uses ground that is left over: a gap from N14 with N15, a yard behind, or a terrace beside. **So this job would
turn his "just visuals" vegetable plot into a working one. That needs his yes.**

### The risk
It could make food too easy and make lemon growers pointless. The limits above are there to stop that. Test: with an extra on every house that can have
one, the town must still need at least four fifths of its food from the market.

### Done when
- The test above holds, and a town with no extras is exactly as before.
- Each of the four is the best choice somewhere. If one is never worth it, change it or drop it.
- A house with an extra can be told from one without it, from Adam's usual height.

---

## How sure I am
- **WHY:** quite sure. Most of the facts are in the game already. The hard part is few words.
- **SEA:** sure of the idea, not of the numbers. They will change once it is played.
- **HOME:** least sure. It is charming, but it is the easiest of the three to get wrong and the easiest to live without.
- If only one is built, build WHY. If two, add SEA.

## Questions for Adam (one topic at a time)
**WHY**
1. Is "the three things holding back the most houses" right for the well's card, or does he want it somewhere else?
2. Should clicking a cause move the camera there, or only mark it on the map?

**SEA**
3. Is a year of 3 hours 12 minutes at 1x right, now that seasons matter?
4. Gentle or full as the normal setting?
5. May people really go hungry in winter? This belongs with N21 (hunger, cold and people without a home), which is still to be talked over. Those
   penalties should be settled first or together with it.

**HOME**
6. May the vegetable plot from N15 become a working one?
7. Is the child's help the right price?
8. Are these four the right ones? Which would he drop?

## Adam's answers
None yet.
