# CHIM1: Chimneys that show the house's level, and smoke in winter

One job from the old list, word for word. State on the day of the split: ready. Needs first: in the order after WASH1; not beside another job that changes house.gd or kit_house.gd.

## The job

<!-- old list 329-344 -->
- [ ] **CHIM1 · go · Chimneys that show the house's level, and smoke in winter.** Adam, 30 Dec, 1:10 pm, in the project chat, of Claude's proposal: "let's tie this to house level, eg 1 to 5 etc. can then read a houses LEVEL from its roof". One version, published, then he judges. It takes over the chimney smoke of V8. Pictures: private repo `Rio-reference`, `main` branch (fetch it first), `briefs/chimneys-2026-12-30/`: the look to aim for, modelled anew, not copied into this repo.
  - **By level, never by wealth** (his words: it is not realistic that getting by houses would change their chimneys). So H3's brick stack for poor houses (`plain_poor`) no longer decides the chimney; its timber ends under the gable stay. The five shapes are picks:
    - **1:** a short, square brick stack, open at the top, much as H3's now.
    - **2:** the same height in plaster, with two clay tiles leaning together on top.
    - **3:** a plain plaster shaft with a small tiled cap on four posts. No moulded ledge.
    - **4:** taller, a one-step ledge, a larger tiled cap.
    - **5:** his Gemini picture: a stepped ledge, plaster posts, a big tiled cap, a lead strip where it meets the roof.
  - **To be told apart from his usual height,** by outline and height, not by fine detail. That is the point of the job. If two look alike from there, make them differ more.
  - **Cottages have their own** (they stop at level 2): a short stack in the cottage's own rough stone with a flat stone slab on small stones; at level 2 a little taller, with two leaning tiles.
  - The chimney changes when the building work of a new level is done. If a house ever goes down a level, its chimney follows (pick), or the roof would say something wrong.
  - Real curved tiles only on the cap's ridges and edge, where the outline shows; the rest in the surface. Plaster paler than now, with soot under the ledge and streaks; the house's own wall colour still shows. On slate roofs the cap is slate. Small differences in height, turn and soot from house to house. BRUSH1's strokes stay on plastered ones.
  - **Speed:** follow `docs/reports/top-20.md`: at most 300 triangles close by (level 4 and 5: 500, pick), 100 from 40 m, 20 from 100 m; one shared picture, 1 or 2 paints; a shadow in one simple piece as now (`SunReach.box`). No more drawing orders for each house than today.
  - **Smoke only in winter** (his words). **At most 15% of the town's houses at once, to start** (his words); the number goes in data, easy to change. Picks: rounded down, but one house at least; only homes with a family living in them; mostly morning and evening; the houses take turns, not all starting together. Lime kilns keep smoking whenever they burn and do not count.
  - **The look:** not `kiln_smoke.gd`'s hard-edged puffs, which look like paper cut-outs here. Thin, soft, faint puffs that start inside the opening, never beside the shaft, lean with the game's one wind (`wind.gd`), spread and fade. About 4 to 6 puffs a chimney (pick), none from far away, still while the game is paused. The kiln's own smoke stays as it is.
  - A switch in Test tools for the chimneys, old and new, and one for the smoke, with "smoke now" so that he need not wait for winter.
  - *Done when* the five levels and the two cottages stand side by side, close and from his usual height; no more than 15% smoke in a big winter town and none in the other seasons; and `late` in winter is timed old against new, chimneys and smoke apart. If his PC is not on, get the test ready and go on. If the smoke is too dear, fewer houses smoke, not fewer pictures a second.
<!-- end -->

## What stands above it in the old list (a copy; it may speak of other jobs too)

Part X: terraces and stairs he can shape (Adam, 29 Dec 2026, about 8 am, in the run's chat)

<!-- copy 283-283 -->
His words: "add your terrace plan to the end of the run. I like all your stair ideas. Please go ahead and build all of those." Decide what is open, list it in the handover. One version each.
<!-- end -->
<!-- copy 312-312 -->
- **Two more looks jobs, Adam, 30 Dec, 12:46 pm, in the project chat: "All approved, all technical decisions deferred to you as the expert".** Pictures: private repo `Rio-reference`, `main` branch (fetch it first), `briefs/house-look-2026-12-30/`; read its README, it says which parts of the pictures are mistakes. The look to aim for, modelled anew, not copied into this repo. The how below is Claude's pick: change it where measuring says so, and list it in the handover.
<!-- end -->

## What the old list says about it elsewhere (a copy)

<!-- copy 612-612 -->
- **CHIM1 (Adam, 30 Dec, 1:10 pm)** is a looks job in the same place in the order: after WASH1, before HOUSE1 (pick). It touches `house.gd` and `kit_house.gd`: not at the same time as another job that holds them.
<!-- end -->
<!-- copy 667-667 -->
Parked by Adam on 25 Dec: V6 (shade with sky colour), V7 (one wind for washing, awnings, trees and vines), V9 (painted decoration). V8 is no longer parked: its gulls are out (GULL1), its chimney smoke is in CHIM1.
<!-- end -->

It is also named in: `KILN1.md`.
