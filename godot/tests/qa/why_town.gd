extends RefCounted
## WHY2 (30 Dec 2026): a new small town for the checks and pictures of "say why" (why_small.gd, why_shots.gd). It knows nothing of the new part, so it runs on the version before it too.
const STEPS := [{"do": "place", "kind": "fountain", "at": [66, -66]}, {"do": "lane", "pts": [[72, -58], [86, -58], [93, -46], [95, -28], [92, -8], [92, 12]]},
	{"do": "brush", "free": 6, "pts": [[74.0, -51.5], [74.0, -64.5], [78.0, -51.5], [78.0, -64.5], [82.0, -51.5]]}]
var f: PlotField
var fs: FreshStart


static func start(m) -> FreshStart:
	var f: PlotField = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	PlotDraw.mode = "off"                                     # (plots are suggested and approved with the brush here: no clicks)
	Suggest.mode = "every"
	f.refresh()
	Growth.speed = "slow"
	var fs := FreshStart.new()
	FreshStart.ready()
	Play.ready()
	fs.field = f
	fs.quiet = true
	f.new_game()
	return fs


func hours(n: float) -> void:
	var step := float(Coin.cfg.rent.every_seconds) / 480.0
	for i in int(n * 20.0):
		f._play_tick(step)


func without(need: String) -> Array:
	return (f.fams_by.get(0, []) as Array).filter(func(fam): return fam.needs.has(need) and not bool(fam.needs[need].met))
