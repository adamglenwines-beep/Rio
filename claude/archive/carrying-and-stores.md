# Finished jobs: Carrying, stores and goods on the move

Taken word for word out of `claude/plots-checks-and-cliffs-plan.md` on 30 December 2026 (ARCH1; Adam: "YES! move finished jobs to archive"). Nothing here is to be built. The list of all of them: `README.md` in this folder.

## From: Part K: Adam's answers to v1.441 (added 26 Dec, after the run had ended)

- [x] v1.452 **K3 · Goods arrows that move, and tell the truth** ("Please also check that all goods are now live, and that if I change the delivery destination of the good, the arrows are updated and are a true representation of
  where the goods are actually moving").

## From: Part O: Adam's feedback on v1.464 (added 28 Dec 2026, 1:20 am)

- [x] v1.502 **O6 · go · Mules and carts carry mixed goods** (same message: "I want mules and carts to be able to carry a mixture of goods, so they don't have to carry, for example, 12 lemons. They could carry 4 fish, 4 lemons, 4 salted fish"). He wished for it on 15 Dec too.
  - **Read, not run:** a load may hold several foods already (`items` in `live_fish.gd` name the food of each crate, and `_store_pass()` fills up from a link's `goods`), but a trip has only **one** place to go to, and most stalls sell one food. So in play a load is of one kind. A mixed load therefore needs **a round with more than one stop**: load at the store house, first stall, next stall, back.
  - Claude's picks, to be told to him: the stops are stalls near each other or on the way, at most 3; what spoils soonest and the stall that is shortest go first; the room (mule 12, cart 36, stone 2 spaces) and the rule "who would leave fullest goes first" count the whole load; a market's daily cap holds at each stop. People may do the same if it costs nothing extra. The other way too: on the way to a store house one mule may empty several boats or makers near each other.
  - Foods first, as they are the goods carried live. Goods still on the daily sum (wood, stone, clay and so on) only where it is easy; otherwise say so and leave them for later.
  - A click on the carrier and the number over it show each kind ("4 fish, 4 lemons, 4 salted fish"). Goods arrows stay true for each good (K3).
  - A lane or stall taken away in the middle of a round: the rest goes on to the next stop, or back. Saving in the middle of a round works. No crate is lost or doubled: the count test of the live foods.
  - It must not bring the freezes back: time it against the version that O4 ends with.

- [x] v1.478 **O7 · go · The salting house takes the leftover fish, carried late in the day** (Adam, 28 Dec, 1:54 am: "Yes, let's try leftovers being carried late in the day"; he wants it to be a strong reason to build one, and to build it close to the markets).
  - **Now** (`works.json`, `Works.wants`): it takes one share from each fishing family **before** the catch reaches the stalls, 6 fish or nothing, with 2 salt. In his save (7 fishing families) the second house stands idle. That way of taking fish goes.
  - **New:** families shop first. Late in the afternoon, before the last call for trips, porters (or a mule that is free) carry the fish that would spoil that night to the nearest salting house in reach: from the stalls, and also from landing places and store houses. Fish that a family has set out for is not touched. What has arrived by the time fish spoils (22:00) is saved. Nothing teleports.
  - Any amount counts, not only 6. Claude's picks, all in data: up to 20 a day for each house; **1 salt for 2 fish** (Adam, 2:06 am: "use more salt in the recipe"; it was 1 for 3); fish, tuna and anchovies, not shellfish or lemons. Next morning it is salted fish, and it is carried to the store house. It stops when the town holds as much salted fish as its limit allows, or has no salt, and its card says so.
  - Its card says what it did: "Saved 9 fish last night. 4 spoiled: too far to carry", or no salt, or full.
  - A setting to salt part of the catch first, for export, was offered to him and he has not answered: **do not build it.**
  - After O5, so that he can see on the graph what it saves. One version, then his feedback.

- [x] v1.466 **O10 · go · The goods arrows glide three times as fast** (same message). `track.json` move.busy 1.3 to 3.9, move.idle 0.35 to 1.05. The looks only, not the carriers.

- [x] v1.482, v1.496 **O11 · go · Every good is carried live** (same message: "Change so all food and goods and resources, so wood, stone, clay, etc., are carried live"; "I would rather you just do it all and then I play it").
  - Today only the foods in `real_carry.json` live_foods are. Wood and firewood, stone, clay, lime, tiles, fibre and cloth, clothing, pottery, wine, oil, salt, grain, flour, luxuries and building materials still go by the daily sum (`trades.gd`, `carrying.json`). All of them become crates that lie somewhere and are moved by somebody you can see, by the rules the foods have: one speed, the loads (stone 2 spaces), who leaves fullest goes first, a count that never loses or doubles a crate. Makers are supplied, and works, building sites and boats are loaded, from what is really there.
  - **The biggest job of this part.** Cut it into steps, a fresh helper for each, on a side branch. **He gets it as one version when all goods are done**, not good by good. Play the scripted game against the old one: say what changes in coin, growth and hunger, and tune so that a town does not starve for want of carriers.
  - The graph (O5), the records and the arrows take every good from the live count.
  - **Speed decides whether it goes out.** Many more loads will be under way. Time his day 122 town at 10x against the version O4 ends with: no new freezes, not over about 5% of a frame. Far-off carriers may be drawn cheaply or not at all, but they are always counted.

- [x] v1.502 **O12 · go: mock-up, then build it (see UNATTENDED RUN at the top) · He decides who delivers where, on the map** (same message: "please add it to codes list for a mock-up"). Pictures made over the running game, in his town, day; from his height. His town's pictures go to `Rio-reference`. Beside other jobs; it changes no game code. **Then judge it yourself and build it** (he is away: see the top).
  - **Picture 1, "Deliver to":** he clicks a building, then "Deliver to". The rest of the map loses most of its colour; only the buildings that this good can go to keep theirs, each with a green, yellow or red mark for how long the trip is. Too far or not possible: faint, with the reason. One click chooses, and the normal view comes back with the goods arrows of that building. "Nearest" is a choice and **stays the default: a player who changes nothing sees no difference**.
  - **Picture 2, who may carry, in icons** (Adam's idea, 2:16 am; he has tried a clickable mock-up of it, 2:25 am: "Let's go with that for now"): beside each arrow of the good that is shown sits a small pill with three icons, **porter, mule, cart**. Each is in one of three states: **allow** (plain), **prefer** (gold, with a star), **forbid** (faded, with a **red** line through it, his word). **Not as a traffic light:** he took that back (2:30 am), because green, yellow and red are the length of the trip on the arrow. His example: porters forbidden, carts preferred, mules allowed.
    - From far off the pill shows only where he has changed something; hovering over an arrow, or coming close, shows it on the others. So a map nobody touched stays clean.
    - One click on an icon goes to the next state: allow, prefer, forbid. It works at once, no OK button. Right click on the pill: back to normal.
    - **Control and click on an icon: the same for every route of that good in this town** (go; he took Shift back, 2:30 am: "How about we just hold Alt or Control?"; Control, because Alt and dragging turns the view). All its pills change together, so that he sees it. Control keeps its other uses (undo, quick save, on the plots) wherever the pointer is not on a pill. Shift stays with upgrading houses only.
    - **Prefer** = goes first when it is free; the allowed ones step in when it is not. If two are preferred, they share, by the rule "who would leave fullest". **All allowed is the default**, as the game does it now.
    - The last one cannot be forbidden: the icon shakes and stays, so that no route is ever shut by mistake.
    - A cart where the way has steps: greyed, with a small stair on it; hovering says "Steps on this route". If the steps go, his earlier choice comes back.
    - The good's own icon and the trip's green, yellow or red stay on the arrow as now. No sentences anywhere on it.
  - **Leave out for now:** the warning on an arrow when goods wait. He wants to be asked about it again once he has judged the first version (see "To talk over").
  - What is there already: the "Deliver to" button on a house that makes a live food (it steps through the choices by name, `deliver_row` in `field_screens.gd`), mules locked to one building, a store house's own stalls.
  - Building it comes after O11, for all goods at once, **together with O6 (mixed loads)**, because a round with several goods has to obey the choice made for each of them. So O6 is built here, too.

## From: Part R: new cards, approved from mock-ups (Adam, 28 Dec 2026, 10:23 am)

- [x] v1.510 **SH1 · go · The store house: new rules** (Adam, 28 Dec, 1:27, 1:41 and 2:59 pm). With UI4, which is no use without it. All numbers in data.
  1. **Space.** Level 1 holds **100**, Level 2 **200**, shared by all goods; stone takes 2, everything else 1. So 100 of one good or any mixture. What an old or new game already holds above that is never thrown away: the store is over-full and takes nothing more in.
  2. **A range for each good:** below the low number it is fetched, and then up to the high one. Between the two nobody sets out for it only because it is not full.
  3. **Goods not allowed** here are not brought. What is there already stays until it is used.
  4. **Supplied by** and **Deliver to**: as many places as he likes on each (his words: "a generous cap"). With none picked it is as now: the nearest that can. Use what is there: "Deliver to" on the fishing houses (RC4), the store's stalls that can be switched off, **and what O12 has built by then. O12 and this card change the same setting: one system, seen from the map or from the card, never two.**
  5. **Full loads.** A carrier that fills a store waits until there is a full load for it (what it may empty on one round counts), **unless** the store has none of that good, the food would spoil that night, or the maker has no room left and would have to stop. This is for filling stores only, never for stalls. Why: a day's walk that brings back one fish.
  6. **Workers.** Porters, mules and carts can each be locked to this store (mules can already, C1). Level 2 gives 2 more porters' places (Claude's pick). What Level 2 costs: Claude's pick, like a house's upgrade.
  7. **It must play well untouched:** sensible ranges and everything allowed from the start, and one good must not be able to fill the whole store. Check one of his late towns with the new limit before it goes out: with 100 spaces a town may need a second store or Level 2, and its card has to say so ("Full"). If towns stand still because of it, raise the numbers and tell him.
  - **Not now** (his words: "skip this for now for ease and come back to later"): an Empty out button, and emptying before Delete.

## From: Frame rate: the target (Adam, 28 Dec 2026, 12:12 pm: "whatever is industry standard is a good target to aim for")

- [x] v1.513 **REST1 · added by the run · Second round: goods that did not arrive** (fish boats, furniture, families with mixed loads; from "what falls short").

## From: Part W: from the next run sheet, what is clear enough to build (Adam, 28 Dec 2026, 10:54 pm)

- [x] v1.527 **HC1 · go · Hand carts for the dockworkers (HANDCART).** 5 crates a trip, not up stairs (his words). Picks: every dockhouse worker has one, free with the dockhouse; where only stairs lead, he goes by hand with the load he has now. Use the model and the carts' rule that are there. Play the scripted game old against new and say what changes.

## From: Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

- [x] v1.535 **HC2 · go · The dockworker's cart becomes an upright sack truck** (Adam, 29 Dec, about 8 am: "I agree with the sack truck"). The hand cart looks too big for 5 crates. Two small wheels, a tall wooden back with two handles, crates stacked upright, tipped back and pushed. "The 5 crates reaching head height, I agree that would look silly, but again, we don't need to visually represent the goods that are necessarily being carried. So I think give your best output as what would look sensible and look good." His idea for loads that do not stack: the top good in an open crate, closed crates below it; what he carries is told by clicking on him or the right-click track. Looks only: still 5 a trip, never over steps.

- [x] v1.582 **STORE1 · go · A new town begins with a small store.** (Called START1 for half an hour; that name belongs to the settings of a new game. Its "normal" starting supplies are these.) Adam, 30 Dec: "What about another option: all towns must be founded with a certain amount of stone already. Could we increase that and add wood as well?", then of the proposal: "How you'd do starting wood and stone approved, ok to build". The proposal: every new town begins with **8 stone and 12 wood in store**, enough for six homes after the six free ones. The first town simply has it. For a later town the old town sends it along with the well's own stone, so founding takes 16 stone, 12 wood and 50 coin in all and nothing comes from nowhere. The well's price stays; the warning about the woods stays. Numbers in `towns.json`.
