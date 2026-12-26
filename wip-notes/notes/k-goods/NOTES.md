# K3 goods arrows (checkout /home/user/wt/boats, branch wt-k-goods; saves XDG_DATA_HOME=$S/xdg-k-goods, slot late)
## Found by reading
- Only fish is live (data/real_carry.json live_foods; Adam asked fish only on 21 Dec for that run). Other 6 foods: daily sum.
- ROOT FAULT: arrows' hauls come from Trades.work trips (daily sum): field_screens.track_facts + field_daily._live_marks; "Deliver to" (LiveFish.deliver) only changes LiveFish plan. So arrows ignore Deliver to.
- Suspect: fish imported by boat route (book.brought) never enters LiveFish: eaten by nobody.
## Plan
1 all 7 foods in live_foods; 2 arrows from LiveFish itself: run a copy of the town a day ahead by the same rules (LiveFish.flows); 3 Deliver to for each live food's trade; 4 imports as landing at dock; 5 shader movement; 6 test, pictures, film, goods.md
## State (after context break)
- Rules DONE uncommitted: all 7 foods live, everyone fed 8 days (goods_live.gd l5.log); own shares, porters, town mules, imports (_live_plan_town), caps, doors, exports (live_held), Deliver to for all foods, LiveFish.flows/day_ahead -> track_facts/_live_marks, live_replan.
- Now: track_view.gd moving pattern (shader side written: arrows.gdshaderinc busy texture RG: busy, sea), then test goods_destination_test.gd, DESIGN.md, pictures, film, goods.md, full checks.

## 26 Dec, last part
- `--others` (supply switch, route, pulled down, in a pause): 6 right. LiveFish.place_gone + field._place_gone renumber places, loads, plan; live_look remakes the plan in a pause; live_plan reads a store's "off" itself.
- Fresh start (his way) FAILED "coin piles up" (856 coin, 110 families): porters/mules were counted twice (live food cost no carrying work of the day's sum, so wood all came). Mended: Carrying.also charges the work (fish stays free: real_carry.json live_foods.no_work). Now PASS both ways: 104 families, peak 293; old way 336 peak, 1 day over.
- porters_most 12, 6, 4 made no difference to that.
- Timing (KT, middle picture): nothing shown 3 -> 4 us; fish 146 -> 177; food 164 -> 447; wood 31 -> 42; dearest picture fish 31 -> 39 ms, food 38 -> 42.
- Runs: d1 (destination pictures), f1 (film), lt (goods_live 8 days), farfull k-goodsf (full.out).
Done: full checks k-goodsf all pass; pictures and film in docs. Handed in.

## Mending after the judge (26 Dec)
Behind-house marks blended as a layer, behind_marks 0.7; godot-v1 v1.448 merged (Play.on gone); full checks k-goodsm pass (k-goods-mend/full.out).
