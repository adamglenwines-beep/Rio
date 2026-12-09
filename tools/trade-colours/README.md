# Trade colour look test (scratch, 10 Dec 2026) — NOT part of the game

Branch `scratch/trade-colours`, off `godot-v1` at cd927cc (v1.35). Do not merge: the switch is hard-coded and breaks the rule that game rules are data.
It lives at the end of `godot/scripts/plot_field.gd` (`_trade_look`), called from `_sync_houses`. With no environment variables set the game is unchanged.

Environment variables:
- `BORGO_TRADES`: `terrain` (trades by position), `fishing`, `wine`, `mixed` (scattered evenly), `early` (a few fishing houses, the rest lime).
- `BORGO_WHERE`: `wall` (whole wall takes the trade colour) or `trim` (shutters only).
- `BORGO_SHORE`, `BORGO_TOP` (z of the sea end and inland end of the town), `BORGO_MID`, `BORGO_HALF` (x of the middle, half width).
  Valley town: 55, -60, 2, 25. Hill village: 26, -50, 0, 55.

Family colours (RGB 0-1), guesses: fishing 0.36,0.60,0.80; wine 0.66,0.36,0.52; olive 0.60,0.70,0.46; shop 0.93,0.76,0.36; craft 0.84,0.47,0.28; lemon 0.95,0.88,0.50; no trade 0.92,0.88,0.79.
Per house: hue +/-0.05, saturation x0.45-1.2, value x0.80-1.08, from the house seed.

Run (edit the path at the top of run.sh):
`BORGO_TRADES=terrain BORGO_WHERE=wall BORGO_SHORE=55 BORGO_TOP=-60 BORGO_MID=2 BORGO_HALF=25 tools/trade-colours/run.sh gl /tmp/out --plots=valley --valley --nofade --cam=sea,2,8,5,0,-14,120,42 --cam=front,2,6,40,8,-7,46,50 --views=sea,front`
Hill village: `--plots=hillside --hill --nofade --cam=sea,0,10,0,0,-17,125,42 --cam=front,0,8,0,25,-9,70,50`.
`gl` = browser renderer (about a minute). `pc` = Forward+ on lavapipe: about 6 minutes a view, and two at once ran out of memory in an 8 GB workspace; run one at a time. It expects the lavapipe driver file at /opt/lavapipe/lvp_icd.json.

Pictures: Rio-reference `progress/trade-colours-2026-12-10/`. Findings: project doc `claude/pigments-and-colour.md`.
