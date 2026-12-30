# Finished jobs: Boats and voyages

Taken word for word out of `claude/plots-checks-and-cliffs-plan.md` on 30 December 2026 (ARCH1; Adam: "YES! move finished jobs to archive"). Nothing here is to be built. The list of all of them: `README.md` in this folder.

## From: Part K: Adam's answers to v1.441 (added 26 Dec, after the run had ended)

- [x] v1.446 **K1 · The rope man gets solid legs and better trousers** ("In some places, he looks like his legs or arms are hollow"; "Give the rope man solid legs and betters trousers as one version for me to judge"). The toss only;
  the same man in the net throw, the hauling, the winch and the rowing follows after his feedback.

- [x] v1.443 **K2b · Bigger boats**: the leudo rocks less at its berth and its men fade in; tartana and leudo toss a rope too.

## From: Part N: Adam's feedback on v1.455 (added 27 Dec 2026, during the run)

- [x] v1.460 **N4 · A boat shows only the fish that is for the town.** It shows 6, then 4 are carried (3 + 1) and 1 waits in the boat: the family keeps 1. "This is misleading to player ... please instead just catch and display 5." Showing only: `LiveFish.aboard()` counts `own`; the catch, the family's
  meal and the times stay. The house card says that the family has eaten of its own catch.

- [x] v1.460 **N30 · Coin takes no room in a boat's hold** when a town is founded (now 5 coin take 1 space). The boat still says how much coin it carries.

- [x] v1.463 **N34, N36 · Boats sail at a real speed.** Read: every trip is counted in whole days (`Voyages.days_for`, at least 1; `reach` 300 m a day for a gozzo) and the boat is drawn along its course by the share of the day. When the day went from 210 to 720 s (v1.298 on), the gozzo went from 1.4 to 0.4 m/s; people
  walk at 1.4. Gorgona: 2 days of 3.5 minutes, now 2 weeks of 12. **A larger `reach` alone does not mend it**: one day is still 12 minutes.
  - One table of sailing speeds in metres a second at 1x, for founding, exploring, routes and outposts: **gozzo 2.5, tartana 3.2, leudo 4.0** (Claude's proposal, told to Adam). A trip takes its course's length by that speed, and what it brings is there when the boat is, not at the next dawn. Words: "there today, about 14:00".
  - How often a route sails, what it carries and costs stay. Fishing boats keep their own hours. Turns, wakes and lean must still look right at the new speed. The scripted game: say what changes in coin and growth.

- [x] v1.463 **N37 · A town being built can be sent goods.** (a) It is on the list of places for a route from the day its building begins. (b) By gozzo, if a boat can be beached there; not under a cliff, and then say so. (c) A second and third boat can go to the same site: `Send the loaded gozzo here` exists, but only
  on the site's own card while a boat is loaded, and he did not find it. Offer it on the dock's New town page too: "to <name>, still wants 4 stone".

- [x] v1.469 **N35 · Boats come ashore like boats** (`35`). "It looks like it runs along on tracks, or is driven like a car." In his clip a rowed gozzo keeps its speed almost to the berth and swings a quarter turn in half a second to a second, about its own middle, its bow always exactly on the line. **He filmed at 5x.** Take the way off over the last
  15 m or so, a wide bend begun early, the stern sliding a little outwards, one oar holding water while the other pulls, a last small push, a soft touch and a rock. At 1x and 5x; at 10x plainer. After N34, before anything else on boats' movement.

- [x] v1.476 **N1 · A fishing family without a boat fishes from the shore with a rod.** It feeds itself and one other family: 1 fish is carried to the stall or wherever its fish goes. Somebody of the family stands at the water near the house, casts, waits, lands a fish. When it gets a boat, it rows again.

## From: Part O: Adam's feedback on v1.464 (added 28 Dec 2026, 1:20 am)

- [x] v1.471 **O3 · go · The rope man's new clothes for his other movements** ("Good. Give the other movements the same clothes"): rowing, hauling, the net. Clothes, legs and boots only; the movements he has passed do not change.

## From: Frame rate: the target (Adam, 28 Dec 2026, 12:12 pm: "whatever is industry standard is a good target to aim for")

- [x] v1.518 **LD1 · go · Less route planning after loading** (Adam, the same message: "Yes"). In a big town the ways of all boats are planned anew for 1.5 to 2.5 minutes after each load, and the first 20 to 60 seconds are slow. The same routes come out.

## From: Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

- [x] v1.576 **BOAT1 · go · The stop after a load: the boats' courses.** Adam, 30 Dec, in the run's chat: "Spreading it, potentially caching it, potentially C++ ... I approve whatever you think is the best approach." On his PC (test 077) one picture stands still for about 2.5 s right after a load; 2 s of it are the courses of all boats, worked out in one go (`boat_ways.gd`, `look()`: `all or plan == null`).

- [x] v1.585 **TUNA1 · go · The tuna run.** Today a tartana brings 5 tuna every day of the year. In the real sea off Liguria they come from April to June.
  - **A gift, never a loss (pick):** outside the run everything stays as it is. In spring weeks 2, 3 and 4 and summer week 1 a tartana brings more: 10, 15, 15 and 10. So no town is worse off, and nothing here decides about seasons as a whole: SEA stays to be talked over. The numbers in `trades.json` beside the catch; a switch in Test tools.
  - **What to do with so much:** the salting house takes tuna already, so this is its great moment. The rest goes to the stall, or spoils as other fish does. See whether carriers and the house's limit of 20 a day make it pointless; if they do, say what would help and change nothing else.
  - **What he sees:** a small tuna beside the season in the top bar in those weeks, a line in the town's book the first time each year, and the gulls of GULL1 behind the tartanas. No message.
  - *Done when* a year in `late` with it and one without show the four weeks, nobody worse off, and how much was salted, sold and spoiled; a town without a tartana plays exactly as before; the fresh start passes.
