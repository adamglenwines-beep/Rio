# The big test towns (O15)

`build.gd` builds a game with several hundred families, the same every time, through the game's own rules (the same calls a player's clicks make), and saves it
as an ordinary saved game. `towns.json` says what stands where: lanes, buildings, trades, stocks, how high the houses have grown.

    godot --headless --path godot -- --play --plotdraw --askplots --qa=$PWD/tools/bigtown/build.gd --spec=$PWD/tools/bigtown/towns.json --size=250 --days=9 --help=5 --out=/some/where/town250.save

- `--size=250`, `500` or `1000`: names of the lists in `towns.json`, not the exact number of families (1,000 do not fit on the islands).
- For the first `--help` days the stocks are filled up; after that the town lives on what it makes. The last lines of the log say how it does.
- It is saved in the slot `town<size>` of the user folder and copied to `--out`.

`measure.gd` tells what such a town costs the processor: `--qa=$PWD/tools/bigtown/measure.gd --qasave=town250 --slow=60 --days=2` (seconds at 1x; days at 10x).
`planpic.py` draws the plan of a town over the map of the slopes (it needs the `plan_<size>.json` that build.gd writes beside itself).

No game rule reads anything here.
