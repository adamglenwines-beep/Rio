# WASH1: Washing that hangs like cloth

One job from the old list, word for word. State on the day of the split: ready. Needs first: in the order after BRUSH1, MIRROR1 and PLANT1, or beside them.

## The job

<!-- old list 303-311 -->
- [ ] **WASH1 · go · Washing that hangs like cloth.** Adam, 30 Dec, 12:32 pm, in the project chat, of his Gemini sheet and Claude's proposal for it: "Sounds good, approved". In a picture of a lane today's washing is stiff, flat and grey. One version, published, then he judges. The sheet is private: `Rio-reference`, `briefs/washing-2026-12-30/`, on its `main` branch (fetch it first): the look to aim for, modelled anew, not copied into this repo.
  - **Approved from the sheet:** 1 and 2 (sheets, single and layered; the most useful, they show from his usual height), 3 (striped tablecloth), 6 (tea towels, for short lines), 9 and 10 (shirts, trousers, apron), 11 (cloth over a balcony rail, on the game's own railing). Number 5 as plain woven cloth, not terry towels. **Not now:** 4 quilt, 7 lace, 12 wall rack.
  - **Colours:** the sheet is too beige and would vanish on cream walls. Add faded blue, brick red and white.
  - **Shape:** soft folds, a curved lower edge, a sagging rope, wooden pegs. Shirts are the riskiest: they must not look like card. If they do, leave them out and say so.
  - **Who has it:** poor and getting by houses. **None on prosperous fronts** (today `rich` 0.03 in `kit.json`, `washing.chance`: make it 0; `poor` 0.3 and `middle` 0.14 may stay: pick). The balcony cloth follows the same rule.
  - **What is there:** `kit/washing.glb` (LineA, LineB, 618 triangles, one width stretched from window to window) placed by `facade.gd`; the yards' washing in `yards.json`. Both get the new cloth. Stretching must not pull a shirt wide: space the pieces along the line instead.
  - **A gentle sway,** in the shader, from the game's one wind (`wind.gd`), still while the game is paused. For washing only: the rest of V7 stays parked.
  - **Light on his card:** folds up close, Godot's own simpler shapes further off. Time `late` old against new. If DECO1's "washing across a lane" is in, it uses these pieces.
  - *Done when* old and new stand side by side in a lane, close and from his usual height, with a poor, a getting by and a prosperous house.
<!-- end -->

## What stands above it in the old list (a copy; it may speak of other jobs too)

Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

<!-- copy 283-283 -->
His words: "add your terrace plan to the end of the run. I like all your stair ideas. Please go ahead and build all of those." Decide what is open, list it in the handover. One version each.
<!-- end -->
<!-- copy 297-297 -->
- **Adam's notes of 28 and 29 December, gone through with him on 30 Dec, about 9:20 am, in the project chat.** He sent a page of ideas and then said: "Things you have enough info for can start now". The seven below were clear enough and are **go**, one version each. His other ideas, with Claude's suggestions, stand in `claude/next-run-sheet.md` under IDEAS: those are **not a go**. What is not in his words here is a pick made for him: list it in the handover.
<!-- end -->

## What the old list says about it elsewhere (a copy)

<!-- copy 610-610 -->
- **WASH1 (Adam, 30 Dec, 12:32 pm)** is a looks job: after BRUSH1, MIRROR1 and the seven from the next run sheet, or beside them where the rule "Do not leave a job waiting" allows it. It never holds up a job of function.
<!-- end -->
<!-- copy 611-611 -->
- **PLANT1 and HOUSE1 (Adam, 30 Dec, 12:46 pm)** stand in the same place in the order as WASH1: PLANT1 first (small), then WASH1, then HOUSE1. HOUSE1 waits for BRUSH1 and COLOUR1 if they hold the same shader files.
<!-- end -->
<!-- copy 612-612 -->
- **CHIM1 (Adam, 30 Dec, 1:10 pm)** is a looks job in the same place in the order: after WASH1, before HOUSE1 (pick). It touches `house.gd` and `kit_house.gd`: not at the same time as another job that holds them.
<!-- end -->
