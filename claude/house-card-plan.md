# House card run: the plan and checklist (Adam, 20 Dec 2026)

> **22 Dec 2026: PC only, no live link (Adam).** Ignore everything below about the browser version, the web export,
> `godot-web/`, its size limit, the Pages deploy and the live link. The rule is in `CLAUDE.md`, "Workflow".

This file is the whole brief for the house card run. Every session reads it, does the next unticked chunk, ticks it
off here, and carries on until every box is ticked or marked. Do not ask Adam anything and do not wait for a yes.
Details marked "Claude's pick" are ones he has not checked; list them in the handoff.

Live when this was written: v1.282. Fetch first and build on the newest `godot-v1`.

## What Adam wants
A new house info card. He drew a mockup, Claude and he went through it, and he approved the second mockup
("ok to go", 20 Dec). **The information matters more than the look** (his words): plain panels are fine, no ornate
frame, no new painted art.

- **The target:** `docs/mockups/house-card/needs-tab.png` (the approved Needs tab). Look at it before writing code.
- `docs/mockups/house-card/adam-first-mockup.png` is his first picture, for the idea only. Its level 2 needs
  (Plain Cloth), its per-house Approval and its "Contribution" are **not** wanted.
- All three tabs are in this run. Only the Needs tab has a mockup; People and Function are described below and are
  Claude's picks in the same style.

## Rules for the run
- As in `claude/live-goods-plan.md`, "Rules for the run" and "Running unattended". Setup, checking and publishing
  are in `claude/run-plan.md`. Read `CLAUDE.md`, `godot/README.md`, `claude/engine-facts.md` and the newest handoff.
- **Read this file again after every chunk.** Adam may add to it.
- Adam is watching usage. Small checks for small chunks: one click test (`--housecard`) with pictures, the rule
  tests, one build per published chunk. No full test sweep until HC5.
- Every word and number on the card lives in `godot/data/ui.json` under `house_card` (as now). Facts come from the
  rules scripts; the card only draws them.
- **Show only what the game really holds.** If a fact below is not tracked (for example a store of wood at home),
  do not invent it: show what is true, as the card does now, and list it in the handoff.
- Old saves do not matter.

## Going back
- One switch, "New house card: on / off", in Test tools, `"new_card"` in `ui.json`, flag `--oldhousecard`.
  Off = the card exactly as v1.282. It goes **on** at HC2 and stays on.
- Tag the last commit before HC1 `before-house-card` and push the tag.

## What is there to build on (read from the code at v1.282)
- `godot/scripts/house_card.gd`: `fill()` builds the card; `_needs_tab`, `_families_tab`, `_function_tab`;
  `need_row`, `cost_tile`, `pips`, `ladder`. Lines 297 to 326 already show the larder, the last meal and, with the
  new time, "Eating the spare". Width is 400 px (`ui.json house_card.width`).
- A house holds several families, one a floor, each a rung lower (a level 3 house holds 3, 2 and 1). The card today
  shows the lowest floor's family in full and the others as short lines.
- Reach is measured in **effort** (metres plus climb, `households.json`), each need with its own limit.
- The click test is `--housecard[=folder]` in `main.gd`.

## Decisions (Adam's, 20 Dec, unless marked)
1. **Tax**, not Contribution or rent, on the card: "Tax +12 a day". With the new time on it reads "a week"
   (both wordings in data).
2. **Population** under Tax: "4" with "2 adults, 2 children" beneath. Every family is 2 adults and 2 children, so a
   house of two families shows 8 (4 adults, 4 children).
3. **Walk from this house**: to the workplace (named, such as "the slipway"), to the piazza, and to the well
   (the well is Claude's pick). Shown as effort, not metres, because effort is what the rules use. Coloured green,
   yellow or red with the same bands as the tracking arrows (find them in the data and reuse them; do not copy the
   numbers). One word after the number: quick, fair, slow; "too far" when it is over that need's limit.
4. **Header**: the function's name and "Level 1 of 4" (the house's real top level). No "(4 people)". No approval.
5. **Three marks for a need**:
   - green tick: met, and there is a spare at home;
   - amber tick: met, and nothing spare at home;
   - red cross: not met.
   A short key line sits under the table, as in the mockup.
   - Water, faith, chapel and other "in reach" needs are never stored: they are green or red only, and their right
     hand column says how far and the limit ("The well is 190 away. The limit is 140.").
   - **No water storage in houses** (Adam: "my gut says no").
   - Claude's pick: amber is only used where a spare is possible. With the game as it runs today (new time off) the
     larder holds one meal of fish and nothing else is kept at home, so a fed family shows a green tick and the
     words "Bought fresh, nothing to store", not amber on every house. With the new time on (larder of 2), amber is
     the family that ate its spare ("Eating the spare").
6. **The Food row** says what the family last ate, in words and with that food's own icon ("Last ate: fish").
   The fish icon means fish only.
7. **The right hand column, "At home, or in reach"**: for goods kept at home, one square per place in the larder,
   filled or dashed, and a few words ("Larder empty", "2 crates"). For goods not kept at home, where it came from,
   as the card says now ("from the wood stall"). The mockup's "2 wood stored" is an example only: do not add a wood
   store to the rules.
8. **Why a need is not met** is in the row (the reason line the game already has) and, in full, on hover.
   Every row has a hover box in plain words.
9. **"Level 2 will also need"**: only the needs level 2 adds, each with whether the town has it now ("None at the
   market", "None in reach", or a green "In reach"). A line beneath says these do not stop the upgrade. Read the
   needs from `households.json`; never write them on the card by hand.
10. **Upgrade box**: a tile for each cost with what the town holds ("250 coin, have 410"), **including the boat**
    where a fishing house needs one ("1 free gozzo, have 0"; a tartana needs a boatyard and a deep berth). A missing
    tile is tinted red. The button is greyed out when blocked, with one plain line under it giving every reason
    ("Blocked: water is not met, and there is no free gozzo."). "Upgrade gives" sits below it with real numbers
    ("+1 family, +1 gozzo, +5 fish a day"). Keep the automatic upgrade tick box.
11. **While an upgrade is under way** (scaffolding up), the upgrade box shows what has arrived instead:
    "Wood 4 of 10", and the building time left.
12. **Eating order** (Adam asked "larder first or last"; Claude's pick, he agreed to Claude deciding): a family eats
    the food that will spoil soonest first and keeps the longest lasting as its spare. So fresh fish is eaten before
    stored lemons, and nothing is thrown away to keep a spare.

## The other two tabs (Claude's picks; no mockup)
**People** (today's FAMILIES tab, renamed):
- One block for each family, top floor last: "Floor 1 family, level 1", its band, "2 adults, 2 children".
- Person 1, the worker: the job, where they work, the walk there (effort and colour), and what they brought in
  today.
- Person 2, who shops and runs the home: where they shopped last and what they came home with, or why they came
  home with nothing.
- Its larder and last meal, and "has / lacks" for its needs, as now.

**Function**:
- At the top, what this house does now: the workplace, its boats (how many, which kind, where they lie), what it
  made today, and where that goes (store house or stall, with the walk).
- Below, "Change function": the grid of buttons as now, with the reason on any that is greyed out.

## Layout
- Wider than today: about 760 px at 1600 x 900 (Claude's pick), left column about a third. It must still fit, with
  nothing cut off, at 1280 x 720, 1600 x 900 and 1920 x 1080, and never cover the house that was clicked.
- Light panels with dark text as in the mockup, colours in `ui.json`. Text contrast checked by numbers, as for the
  other panels. The house picture is the portrait the card already makes, larger.
- Icons from `data/icons.json`. No emoji, no new art.

## Chunks
- [x] **HC1 · The facts, no drawing.** (done 20 Dec: `scripts/house_facts.gd`, `plot_field.gd card_facts`, `tests/house_facts_test.gd` 51 checks; not published) One function that returns everything the card shows for a house as a plain
  dictionary: each need's mark (green, amber, red), its reason, its distance and limit; larder places; last meal;
  tax; population; the three walks; next level's added needs and whether the town has them; each upgrade cost and
  what is held; every blocking reason; what the upgrade gives. Rule tests on small set-up towns, including a house
  with two families, a fishing house with no free gozzo, and a house too far from the well. Not published.
  *Done when* the tests pass and `--housecard` prints the dictionary for one house.
- [x] **HC2 · The Needs tab.** (done 20 Dec, v1.285; pictures in `docs/progress/house-card/`; a house with six needs scrolls inside the card) Draw it from HC1's dictionary to match `needs-tab.png`: header, left column, needs
  table with the key, "Level 2 will also need", the upgrade box. Lower floors' families stay as short lines under
  the table. The switch goes on. *Done when* a picture of a level 1 fishing house beside `needs-tab.png` shows the
  same parts in the same places, and the three screen sizes fit. Published.
- [x] **HC3 · Hover boxes and the upgrade under way.** (done 20 Dec, v1.286; the amber and under-way pictures are staged by the test, as the 30-day test town has neither) Decisions 8 and 11. *Done when* pictures show a hover box on
  a met, an amber and an unmet need, and a house with scaffolding showing "4 of 10". Published.
- [x] **HC4 · People and Function tabs.** (done 20 Dec, v1.287; lines left out are listed in `godot/README.md` v1.287 and the handoff) As above. Leave out any line the game does not hold and list it.
  *Done when* pictures of both tabs for a fishing house and a lemon grower read correctly. Published.
- [x] **HC5 · Eating order, and the checks.** (done 20 Dec, v1.288; handoff `claude/handoff-2026-12-20-house-card-run.md`) Decision 12, in the rules: read how a family chooses what to eat now
  (old time and new time); change it only if it differs; rule test. Then the full test run, the late save in real
  frames (`--playtimes`), and the handoff. Published.

## Handoff
Write `claude/handoff-2026-12-20-house-card-run.md` (and ask Adam to copy it to the project): what was done, what
got worse, every Claude's pick, every line left off the card because the game does not hold it, and these questions:
- Fuel: [ ] show where it came from, as built  [ ] keep wood at home, so the card can show a store
- Fish larder with the new time off: [ ] one meal, as now  [ ] two, so a spare is possible
- Card width: [ ] fine  [ ] narrower  [ ] wider
- Light panels: [ ] keep  [ ] back to the dark brown of the old card
- Should the dock, stalls and workshops get cards in this style next?  [ ] yes  [ ] not yet
