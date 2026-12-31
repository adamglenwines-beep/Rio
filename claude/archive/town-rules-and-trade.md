# Finished jobs: Town rules, crops and trade

Taken word for word out of `claude/plots-checks-and-cliffs-plan.md` on 30 December 2026 (ARCH1; Adam: "YES! move finished jobs to archive"). Nothing here is to be built. The list of all of them: `README.md` in this folder.

## From: Part N: Adam's feedback on v1.455 (added 27 Dec 2026, during the run)

- [x] v1.460 **N7 · Coin's hover panel:** "Net yesterday: +3 per day" in place of "Yesterday: +3." And the line "new homes" (`homes`) is what house upgrades cost: call it that.

- [x] v1.460 **N16 · Limits on the lime kiln's card.** "6 is too low." 6 is `keep_most` in `lime.json`. The town's limit for lime with - and + on the kiln's own card, the same setting as on the Production screen; and a higher start than 6 (Claude's pick: 20).

- [x] v1.460 **N37c · The well's price for a new town.** It says "free", but the site wants 8 stone and 50 coin, and more stone to level a slope. Say that, with the numbers for the spot under the mouse.

- [x] v1.460 **N42 · The goal card counts one town.** "33 plots approved, 32 with a house" counts every town under the name Porto Vecchio (`field_screens.gd`, end of the hint). Only the town it names. (Whether houses on Gorgona belong to the wrong town as well: he is sending a save. Not part of this box.)

## From: Part O: Adam's feedback on v1.464 (added 28 Dec 2026, 1:20 am)

- [x] v1.477 **O8 · go · Lemons do not spoil** (same message: "Lemons shouldn't perish"). `time.json` keeps.lemons is 2 sunrises now (that was Claude's pick). Make it never, as firewood and salted fish.
  - **They must not pile up without end:** his town picks up to 70 a day and families do not use them all. So growers rest while the town holds enough (Claude's pick: the town's own limit where limits are on, otherwise about three days of what it uses), and the grower's card says why. Old crates of one kind at one place are kept as one heap, so that the live count does not grow longer every day.
  - Small: numbers and words. Beside O5.

- [x] v1.477 **O9 · go · What keeps and what spoils** (Adam, 28 Dec, 2:06 am). Together with O8. Numbers and words, except for the makers' rest.
  - **All seafood spoils at one moment:** fish, anchovies, tuna and shellfish at 22:00 on the day after landing (`real_carry.json` fish.spoil_hour, spoil_days; the others go at the end of the day now). Salted fish never. O7 collects before that hour.
  - **Bread does not spoil** ("Remove bread as a perishable item").
  - **Olive oil and wine keep** ("They should keep"): `keeps_days` is 1 for them now, so what is not sold goes at the end of the day. Pottery and clothing have the same fault (day 122 of his save: 23 pottery, 32 clothing and 17 wine lost in one day): they keep too (Claude's pick, he was told).
  - What keeps must not pile up without end: makers rest at the town's limit, as the lemon growers do in O8, and their card says so.

- [x] v1.480 **O13 · go · Fertility by island** (his idea, after Manor Lords; "The fertility idea is great", "Agree with your fertility for now. Yes, happy with the table and your ideas", 2:30 am). After O11.
  - **All of it stands behind the terrace icon** (2:35 am), in two ways:
    1. **By itself:** he clicks a terrace crop there (olives, say), and the fertility for olives shows while that tool is in his hand. The same for lemons, vines and the salt pans.
    2. **A button of its own there, "Fertility":** a layer he turns on and off without building anything, "pretty much same as Manor Lords". It opens on one crop, with a small column of icons to go down: olives, vines, lemons, salt. One click changes the crop, a second click on the button (or Esc) puts the layer away. It stays on while he moves the view and goes to another island.
  - The ground turns green, yellow or red in a soft wash over the land. **Green** full harvest, **yellow** half, **red** cannot be planted. A shape beside the colour (full, half, crossed), for whoever cannot tell them apart. No resting of the soil.
  - **The table he agreed to:**

    | Island | Lemons | Vines | Olives | Salt |
    |---|---|---|---|---|
    | Capraia | some areas | some areas | none | none |
    | Gorgona | none | everywhere | some areas | none |
    | Palmaria | everywhere | none | some areas | yes |
    | Giannutri | none | some areas | everywhere | yes |

  - Claude's picks: "everywhere" = green, with some yellow high up; "some areas" = green patches of a clear size, yellow round them, red between, large enough and near enough to each spring that a town can live there; the same map in every game; numbers in the islands' data. The chart of an island shows by small icons what grows there, before he founds a town.
  - No olives on Capraia any more, so no oil from there: levels 4 and 5 need it by boat. The scripted game must still get a first town to level 3 without a second island; say what changed. Old saves do not matter. No island's ground is changed.

- [x] v1.483 **O14 · go · Salt pans, and dearer imported salt** (same message). After O13.
  - **Its button is behind the terrace icon too** (2:35 am), beside the crops.
  - A placed work by the sea, **large: about 600 square metres. He only clicks the place; the game finds the shape** ("rather than drawing the outline ourselves like a plot, I'd be happy for us just to place a salt pan area, and the game chooses how to fill it in that space"). Low stepped pools that follow the ground and the shore, at least about 8 m wide, at most 2 m from lowest to highest, round rocks and whatever stands there. The outline shows under the pointer before he clicks; where there is no room it says so with a red outline. Only where O13 allows salt: **Palmaria and Giannutri**. An island for salt is what he is after, so several side by side must look good. Measured: the largest pieces of such ground are about 2,570 m2 on Palmaria and 2,300 m2 on Giannutri.
  - Claude's picks, in data: two families work one; about 20 salt a day in summer, 10 in spring and autumn, none in winter; the pools look dry, wet or white by the season; small white heaps, wooden rakes, a hut. The salt is carried live to the store house and goes by boat to other towns, or is sold to the trading ship. Not timed on his card: keep the pools cheap to draw.
  - **Imported salt costs 3 coins instead of 1**, from the version in which the pans come. With 1 salt for 2 fish a salted fish would then cost 1.5 coins in bought salt and sell for 1, so salted fish sells for 2 (Claude's pick): bought salt leaves a little, salt of one's own leaves much more.
  - One version, up to three tries for its look.

## From: Frame rate: the target (Adam, 28 Dec 2026, 12:12 pm: "whatever is industry standard is a good target to aim for")

- [x] v1.514 **LIM1 · go · Furniture stops at a limit of 20, no hidden timber reserve** (Adam, the same message: "Remove that please. Instead set a default limit on the furniture maker that that stop making furniture when there's 20 in the town. I can then tweak those numbers if I want, like we currently do with other goods"). The limit is the one goods have already ("Stop at"), set to 20 in every new town. The last 8 timber kept for building go too (Adam, a little later): only his own "Keep back" holds makers back.

## From: Part W: from the next run sheet, what is clear enough to build (Adam, 28 Dec 2026, 10:54 pm)

- [x] v1.522, v1.557 **FOOD1 · added by the run · Two faults the finder showed.** A family that makes food eats only its own and so can never reach "2 or 3 kinds of food"; and the production screen sometimes names a wrong cause ("Keep back" with 790 in store, "Add fishers" where none are short).
  - **Adam, 30 Dec, 12:13 am, in the project chat: "A, more money".** That is A of the question about coin in the handover, part 5: put the mend (`wt-food`) in and leave the coin as it is, no higher running cost and no change to tax. Join it to the newest version, check it as usual, publish, and take the question out of the handover ("Waiting for you" 2, and part 5). What a finished town can spend coin on is a talk for later: build nothing for it.

- [x] v1.519 **WHY1 · go, but only the part nobody sees (WHY) · The finder of the first cause.** One place in the code that follows the chain from an unmet need to its first cause, with the test towns that each have one fault put in on purpose. If it is not sure, it says only what it knows. **No new screen, no new words on a card, no camera jump:** how it looks is drawn with him first. The production screen's "To fix it" may take its cause from it only if its look stays the same.

## From: Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

- [x] v1.560 **WHY2 · go · "Say why" on the screen.** Job 1 in `claude/next-run-sheet.md`: the part that finds the cause is in since v1.519; show it: the real cause in the card, and one click that takes the player there. Look at the newcomer's report first (NEW1), if it is there.

- [x] v1.573 **GOAL1 · go · The goal box that helps, and newcomers and their wood.** "Mend the goal box" (with the link to `docs/reports/newcomer.md`), "Yes mend newcomer wood fix. How though?" Number 1 of that report: the first goal names the Plots tool and lets go of it once a plot is drawn; after that the box speaks of what the town lacks now, never of lemons while something basic is missing. Wood: the price of the homes (1 stone, 2 wood each) stands beside what the town has while plots are drawn and approved; when homes wait for wood or stone the box says so, and one click leads to what brings it. No price, stock or rule changes. Last and least: **the first day's food number** is an estimate and drops to 0% until the first sunrise: "fix, but low priority". The "smaller things" of the report are not a go.

- [x] v1.571 **TRADE1 · go · What a town cannot make yet, it can buy.** "Import export is essential. Eg if it takes 3 years to grow your own vineyards and your people want it now, the only option you have really is to import it for the first 3v years. All the more rewarding when you can then produce it yourself". Today the trading ship buys wine, lemons, oil, pottery, clothing and furniture but sells none of them (`data/trade_post.json`: they have no `buy`).
  - The ship sells them too, at about three times what a town gets for its own, in whole coin (picks: lemons 2, wine 3, pottery 4, oil 5, clothing 5, furniture 9). So buying helps a town through, and making it yourself pays.
  - What is bought is carried like everything else (O11): from the quay to a store, and from there to where families get it. It meets their need as the town's own does.
  - The trade post's card: pictures and numbers, hardly a word.
  - Not part of it: which ship calls at a town of which size, and trees that need years (IDEAS and GROVES on the next run sheet).
  - *Done when* a town with an osteria and no winemaker gets its wine by ship alone, and card, graph and arrows say so; a town that imports nothing plays exactly as before; the fresh start passes.

## From: From the next run sheet, moved over (Adam, 30 Dec 2026, about 11:20 am)

- [x] v1.589 **GROW1 · go, TRADE1 is out · Trees that take years.** "Lemon trees take 1 year to grow, vineyards takes 3". Olives 2 (pick, ticked by him). A year is 16 sunrises.
  - Vines give a third in the second year, two thirds in the third, all after that (pick). Lemons and olives nothing until they are grown.
  - Trees that stand there from the start are full grown. So are all terraces in a save from before.
  - **It shows its age:** small plants that grow, and on the card a picture with the sunrises still to go. Until then the family carries, as one without a trade does (pick).
  - Salted olives (GROVES) are **not** part of it: still to be talked over.
  - **The risk:** the early town lives partly on lemons. Play the fresh start through before it goes out. If it starves on fish and bought food, make the first lemon terrace of a game quicker and say so.
  - *Done when* the three times are right, wine can be bought until the vines bear, and the fresh start passes.
