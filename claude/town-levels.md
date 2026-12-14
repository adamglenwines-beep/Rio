# Borgo — town levels (draft ladder)

**Status:** second draft, 10 Dec 2026. Discussion stage: nothing here is built. It sits alongside `claude/game-framework.md` (households, resources, buildings) and uses that doc's household levels and buildings. When Adam signs a version off, fold it into the framework doc.

Two kinds of content below: **Decided by Adam**, and **Claude's picks for now** (Adam said "you decide on those still open things for now" — they are working choices he has not reviewed line by line, and all are open to change).

## Decided by Adam (10 Dec 2026)

- The game starts with the player settling on empty land, maybe with a single fishing house.
- Town levels work close to Manor Lords' settlement levels.
- Piazza size is one of the requirements, not the main measure, and it does not apply to the lowest level or two.
- Start with five levels and tweak later if needed.

## How Manor Lords does it (checked 10 Dec 2026)

- Seven named levels: Settler's Camp, Small / Medium / Large Village, Small / Medium / Large Town (https://www.videogamer.com/guides/manor-lords-settlement-level-development-points/).
- Levels are counted in burgage plots at a given level: five level-1 plots for the first step (https://www.escapistmagazine.com/?p=207158), 15 plots of level 3 or higher for the last (https://game8.co/games/Manor-Lords/archives/451435).
- Each new level gives development points and new building options.

## The ladder (Claude's picks; all numbers are placeholders)

"Households" means families, one per house floor, as in the framework doc. A household at a higher level also counts towards lower-level requirements, as in Manor Lords.

| Level | Name | Households | Landmark or service | Piazza |
| --- | --- | --- | --- | --- |
| 1 | Landing | Start: one fishing house and a mooring | — | — |
| 2 | Hamlet | 5 | Roadside shrine; a fountain or well | — |
| 3 | Village | 12, with 4 at Level 2 | Chapel | 150 m² or more, holding the market |
| 4 | Parish | 25, with 10 at Level 2 and 5 at Level 3 | Parish church with bell tower | 350 m² or more |
| 5 | Borgo | 40, with 15 at Level 3 | Harbour (the landmark) | 700 m² or more, with a fountain |

- The landmarks follow the faith tiers already in the framework (shrine, chapel, parish church), then the harbour as the final landmark.
- Household Level 4 is not used anywhere, because whether it ships is undecided.

## Claude's picks on the open points

**Names.** Landing, Hamlet, Village, Parish, Borgo. "Borgo" is the top level, so reaching it is reaching the game's title. Level 4 is "Parish" because the parish church is what earns it.

**What counts as piazza.** A piazza is a paved open space the player lays out. It counts towards town level only if both are true:

- buildings front at least half of its edge, and
- it holds or faces at least one of: the market, a fountain, a church or chapel.

This stops a big bare paved square from passing.

**How size is measured (changed 14 Dec 2026, v1.189, plan B3).** By area in square metres, taking the **total** of the town's main piazza and its piazzettas (and a second well's piazza, once B4 is in), not only the single largest. As built: the "buildings front its edge" test is made on the main piazza only; a piazzetta adds its area whatever stands round it. Before v1.189 it was the single largest piazza. The three thresholds are in the table. They are guesses to be tuned once piazzas can be drawn in the game.

**What each level gives.** New buildings only, for now. No development-point tree yet; that can be added later without changing the ladder. Each level unlocks what the households need to reach the next one:

| On reaching | Unlocks |
| --- | --- |
| 1 Landing (start) | Lanes and steps, casa-torre, moorings, fountain or well, spring house, woodcutter, orto, store house, roadside shrine |
| 2 Hamlet | Chapel, piazza and piazza market, quarry, clay pit and potter, vineyard terrace, wine press and cantina, cooper, mill and bakery, chestnut grove, granary, eel traps, ground-floor uses; basic trade by boat from the moorings (grain, salt) |
| 3 Village | Parish church, olive terrace and olive press, weaver, lime kiln, cistern, salting house, boatyard, net maker, osteria, lavatoio, shellfish beds, mule stable |
| 4 Parish | Harbour, smith, charcoal burner, fountain piazza |
| 5 Borgo | Trade ships and imported luxuries; the slot for household Level 4 if it ships |

One wrinkle this settles: grain is import-only and bread is a household Level 2 need, so some trade has to exist well before the harbour. Pick: small boats trade grain and salt from the moorings from Hamlet on; the harbour is needed only for trade ships and luxuries.

**Other requirements** (number of moorings, food variety, trade ships visiting): not added. The household-level counts already imply food variety and goods, and a shorter list is easier to read.

**Later-era ideas from Riomaggiore's history** (castle 1260, parish church 1340, plague oratory 1480, tower houses mostly 16th century, railway in the later 1800s): parked. None are in the five levels. The railway is the candidate if a sixth level or end-game landmark is ever wanted; the castle sits awkwardly with "no threats" unless it is only a landmark.
