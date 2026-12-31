# The ground of Vernazza, Manarola and Riomaggiore (CT1 and CT2, 30 Dec 2026)

Adam: "Copy cinque terre town topography". A land to begin a game on, in Capraia's place, with the real lie of the land of one of the five towns.

## Where the heights come from

- **Used: Regione Liguria, "DTM - Modello Digitale del Terreno - Liguria ed. 2023"** (r_liguri:D.2056). A height every 5 m, in whole metres, of the bare
  ground without houses. For the province of La Spezia it comes from the 1:5000 survey begun in 2017; its own page gives an error of about 0.6 m.
  **Licence: CC BY 4.0**, written in its metadata (https://srvcarto.regione.liguria.it/geoservices/REST/metadata/scheda_xml/2056), with no limit on access. It may be
  used in a game that is sold, if the source is named (done: `CREDITS.md`, `godot/data/credits.json`, so also in the game's own credits).
- Taken on 29 Dec 2026 from the region's public map service, without an account:
  `https://geoservizi.regione.liguria.it/geoserver/M2056/wcs?service=WCS&version=2.0.1&request=GetCoverage&coverageId=M2056__L6952&format=image/geotiff&subset=X(1553000,1561500)&subset=Y(4881500,4890000)`
  (8 MB, all the coast from Vernazza to Riomaggiore; coordinates EPSG:3003). `vernazza/vernazza_5m.png` is the 600 m round Vernazza out of it.
- Looked at and not needed: TINITALY 1.1 (10 m, CC BY 4.0), Copernicus GLO-30 (30 m). The ministry's lidar (1 m) is given out only on request, so it was left alone.
- The coast is taken from the same heights. Nothing from OpenStreetMap.

## Why Vernazza

| | land in 520 m | flat enough to build on | what it is |
|---|---|---|---|
| Riomaggiore | 235,000 m2 | 33% | a steep gully down to a cleft in the rock, hardly a harbour |
| Manarola | 253,000 m2 | 25% | the same, on a bend, with no room by the water |
| **Vernazza** | 201,000 m2 | 26% | **a real harbour behind a hook of rock, flat ground behind it, and the stream's valley as the main street** |

Vernazza is the only one of the three where boats can lie and a piazza fits by the water, so it came first. The other two followed the same day (CT2, at the end of this page).

## How it is made

    python3 tools/island/make_town_ground.py tools/island/vernazza_source.json
    python3 tools/sea/isle_beds.py --plan --only=vernazza; python3 tools/sea/shore_waves.py --only=vernazza; python3 tools/sea/lace_ways.py --only=vernazza
    godot --headless --path godot -s res://tools/bake_hills.gd -- --land=vernazza
    tools/cliffs/bake.sh vernazza                                          (the rock on the steep ground)
    python3 tools/textures/set_imports.py && godot --headless --path godot --import     (a new land: its rock pictures packed for the graphics card)
    python3 tools/seachart/draw_chart.py islands --only=vernazza
    python3 tools/island/check_island.py vernazza
    godot --headless --path godot -s tests/lands_test.gd

- **Its real size:** one metre in the game is one metre there, along the ground and in height. (Capraia is about 1/21.) The square is 384 m, as Capraia's.
- **Real:** the harbour and its hook, the castle's rock (34 m), the flat ground behind the harbour, the valley with the main street and its bend to the north, the slopes on both sides.
- **Invented:** the back. The real land climbs on to 800 m; here it is cut off and falls into the sea over a face of rock. The valley runs on inland in reality; here a saddle 40 m high closes it.
  The sea floor. The two small skerries in the bay are left out.
- **Changed a little:** the harbour's shore is made low, so that boats can be drawn up; the ground round each spring is levelled.
- **Springs, woods, quarries, clay, fishing grounds, what grows where:** Claude's picks, in `godot/data/islands/vernazza.json`.
- **Room:** 26,600 m2 to build on, all of it within a walk of the three springs: 1.3 times Capraia by `island_size.py`.

## In the game

`godot/data/lands.json` lists the lands, `godot/scripts/lands.gd` does the rest. Menu, "New game", "Vernazza", Start (or start flag `--land=vernazza`). The game closes and opens again, because very much is
worked out from the ground once. Capraia lies elsewhere then and is not in the sea; Giannutri, Palmaria and Gorgona are where they always are. A saved town knows its land: loading it from the other one opens the game again there.

Played: `bash tools/run/fresh_start.sh <log> --land=vernazza` (plan: `godot/data/fresh_start_vernazza.json`): 38 days, 29 houses, 55 families, dock, trading ship, a boat to Palmaria.
From land to land and back through the Menu and the saves: `godot/tests/qa/lands_menu.gd`. Pictures: `godot/tests/qa/vernazza_look.gd`.
The bare ground costs more to draw than Capraia's (there is 2.2 times as much of it): about 10% a frame from the usual height, 20% with the whole land in view (`godot/tests/qa/land_cost.gd`, software renderer).

# Manarola and Riomaggiore (CT2, 30 Dec 2026)

Adam circled the parts he likes on a picture of the real heights ("a rough guide"), wants Riomaggiore shrunk to 70%, and shores that differ: "one port might have space for 1 or 2 boats, the
other one might have space for 2 or 3". Small towns, where the ground is the limit. Same heights, same download and licence as Vernazza; the pieces are `manarola/manarola_5m.png` and
`riomaggiore/riomaggiore_5m.png`.

    for n in manarola riomaggiore: the commands above, with python3 tools/island/make_town_ground.py tools/island/$n_source.json first and python3 tools/seachart/draw_chart.py spots last

| | Manarola | Riomaggiore |
|---|---|---|
| size | real (1 to 1) | 70% in all three directions, so its slopes are as steep as the real ones |
| real | the cove, the headland beside it (30 m), the street from the cove round the foot of the hill (12 to 40 m), the hill of the vineyards (over 100 m) | the cleft with the marina, both valleys, the ridge between them (60 m), the rocky shore |
| trimmed | about 15 m of the headland's tip | nothing he circled |
| made up | the north and east: the hills keep their tops and fall into the sea over steep faces with ledges (`back.ledge`), up to 125 m high | the same; and a low rim where each valley runs on inland in reality (`rims`) |
| changed | the edge of the rock at the cove: a small shore 11 m wide and a way up to the street (`harbour.slips`) | the same, 8 m wide |
| gozzi on the shore | 3 (2 beside a dock) | 2 (1 beside a dock) |
| room to build | 21,300 m², 745 families by `island_size.py` (Capraia 19,500 and 705, Vernazza 26,600 and 927) | 25,800 m², 688 families; two thirds of it steep |
| played (`fresh_start.sh <log> --land=<name>`) | 37 days: 29 houses, 55 families, dock, trading ship, a boat to Palmaria | 37 days: 15 houses, 27 families, the same; its first valley is full then |

Which got which: Manarola's real cove is the wider one. Riomaggiore's is a cleft, and shrunk to 70% as well.
