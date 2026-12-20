# Handoff: the house card run (20 Dec 2026)

Brief: `claude/house-card-plan.md`. Run in a chat session on Adam's PC, in Claude's working copy. Adam: please copy this
file to the project.

## What was done
| Chunk | Version | What |
|---|---|---|
| HC1 | (not published) | The card's facts as one dictionary: `scripts/house_facts.gd`, gathered by `plot_field.gd` `card_facts(h)`. |
| HC2 | v1.285 | The Needs tab drawn after `docs/mockups/house-card/needs-tab.png`. The new card is on. |
| HC3 | v1.286 | Hover boxes on every need row. The upgrade box shows what has arrived while the builders are at work. |
| HC4 | v1.287 | People and Function tabs in the new style. |
| HC5 | v1.288 | Eating order: what spoils soonest is eaten first. Full checks. |

Switch: Test tools, "New house card: on/off"; `data/ui.json` `house_card.new_card`; flag `--oldhousecard`. Off gives the card
exactly as v1.282. The tag `before-house-card` is on v1.283; v1.284 (a roof colour for each island) came after the tag and
before HC1, and has nothing to do with the card.

Pictures: `docs/progress/house-card/`.

## What got worse
- The card is much bigger: 760 wide and up to about 680 tall at 1600 x 900, against 400 wide before. It hides more of the town.
- When the card fits on neither side of the house, the view slides across once so the house stands clear. The old card never
  moved the view.
- At the right edge of the screen the card can lap over the small map.
- A house with six or more needs and two families fills the card's height; a taller one scrolls inside the card.
- With the new time, a family now eats the food that spoils soonest, not the kind its variety wants most. Variety is still
  steered by what the shopper buys. Not measured over a long game.

## Claude's picks (change any of them)
- Header title is the game's own name for the function ("A fishing family's house"), not "Fishing House".
- Walk bands use the tracking arrows' limits (`track.json` pace): quick, slow, too far. "fair" from the mockup has no limit in
  the game, so it is not shown.
- Walk to the workplace: the slipway or berth where the boats lie; the shore for shore trades; the nearest woods, terraces or
  gathering spot for the others; "at the house" for a trade that works at home.
- Population is 2 adults and 2 children to a family (`ui.json` `house_card.new.people`). The game holds families, not people.
- Tax is the rent the house's families pay: 0, 1 or 2 coin each by band.
- The well and shrine distances are one short line in the table ("Well 27 away, limit 140"); the full sentence is in the hover box.
- The boat's blocking reason is said once ("there is no free gozzo"), not also as "short of free gozzo".
- Card height: it may reach down to just above the toasts (`bottom_reserve` 162).
- The automatic upgrade tick box reads "Upgrade every house when ready".
- People tab: "Works" and "Shops" stand for person 1 and person 2.
- Eating order when two foods spoil on the same day: the kind the family's variety wants, then the older crate.

## Lines left off the card because the game does not hold them
- What a worker who is not a fisher brought in today.
- What a house that is not a fishing house made today, and where it goes (the game sums these for the town, not the house).
- Where the shopper went last and what they carried home (the game holds only "has shopped today" and the larder's count).
- Which person in a family does which job (the game has families, not persons).
- A larder for fuel: wood is not kept at home, so the card says where it came from.
- The amber mark with the new time off: a larder of one meal cannot have a spare, so a fed family is green.

## Found on the way (not changed)
- With the new time, salted fish in a larder or on a stall is given 1 sunrise by the spoiling rule (`Keeping.keeps` has no
  number for it), though the notes say it never spoils. Worth a look.
- The test's clicks landed in the wrong place at window sizes other than 1600 x 900; fixed in the test (`_click_control`).

## Checks
- `tests/house_facts_test.gd`: 53 checks (two families, no free gozzo, too far from the well, larder marks, under way, text
  contrast 4.5 or more for every text and panel colour pair).
- `tests/live_fish_test.gd`: 44 checks, 7 new for the eating order.
- `--housecard`: opens three houses by a click, checks every part against the facts, the hover boxes, the under-way box, both
  other tabs, the card inside the screen and off the house. Passed at 1280 x 720, 1600 x 900 and 1920 x 1080 for HC2; at
  1600 x 900 for HC3 and HC4.
- Full test run and the late save in real frames: see the end of this file.

## Questions for Adam
- Fuel: [ ] show where it came from, as built  [ ] keep wood at home, so the card can show a store
- Fish larder with the new time off: [ ] one meal, as now  [ ] two, so a spare is possible
- Card width: [ ] fine  [ ] narrower  [ ] wider
- Light panels: [ ] keep  [ ] back to the dark brown of the old card
- Should the dock, stalls and workshops get cards in this style next?  [ ] yes  [ ] not yet
- The view sliding once when the card would cover the house: [ ] keep  [ ] never move the view
- Header: [ ] "A fishing family's house" (as built)  [ ] "Fishing House"

## Results of the last checks
- Every rule test (81 files): 80 pass. `sea_sets_test` fails 2 of its 4 checks (wave sets); the sea files were not touched in this
  run, so this was there before. Not looked into.
- Late save in real frames (`--playtimes` on a copy of Adam's 105-family save, 1920 x 1080): no script errors. Longest frame at the
  five ends of day 858, 591, 864, 849, 836 ms; usual frame 63 to 78 ms while nothing is being placed. Building works: 12 at the
  load, 13 after the first day (one house moved up by itself, as it should). Not compared against the version before: the card
  does nothing until a house is clicked.
- Not played by hand.
