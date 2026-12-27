# n-screens (Part N batch 1), checkout /home/user/wt/haul, branch wt-n-screens (from v1.458)
All boxes built and committed: N4 N6 N7 N16 N23 N28 N30 N32 N33 N37c N42. Tests with real clicks: tests/qa/screens.gd (parts _N6 _N16 _N42 with the late save; _N33 _N37c _N32 _N28 on a new town).
Trial merge with v1.459 (3 small conflicts resolved): /tmp/.../n-screens/merge, detached worktree. git worktree remove it after use.
Scripted game: with 20 lime from the start the town ran short; the script now sets its kilns to 10 (fresh_start.json). With 6 it is line for line v1.459's game.

## Mended after the judge (27 Dec, second round)
- N6: was real. approve_upgrade() asks upgrade_price() first (new, in field_daily.gd; the same sums _pay_upgrade uses) and only says why when the town cannot pay. "Upgrade every ready house" at the well had the same fault (houses lost their mark, bar went below 0): mended in _pay_upgrade/_upgrade_waits; only in a town with a quay, pier or breakwall in work are goods still kept back for those houses (W1). The card's button is greyed out there too, so Shift and click refuses there too.
- N16: was real. No number in the line about yesterday (lime.gd, works.gd). A save from before shows the new words too.
- N32: three older mouse checks (harbour_sites, quays, breakwater) still looked for "Take it away"; now "Delete" and the question.
- Checks: tests/qa/screens.gd N6 (_short) and N16. his/ = scripts that load Adam's saves: stay here.
- All checks again (nmend): all pass. Scripted game's words on this branch, before and after the mends: 3fbbe79c2ecddb6bd876b941351ce19e, houses 941e07286e399abe220afe7dba768ec6 (the merge with v1.459 has its own: 32b64a4b..., faaefb46...; not run again after the mends).
- tests/qa/breakwater.gd: 4 of 62 fail (a cart on the breakwall); the same 4 on v1.458. Not from here.
