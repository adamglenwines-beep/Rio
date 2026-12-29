extends RefCounted
## WHY2 (30 Dec 2026): a new small town with the troubles a first-time player met (28 to 29 Dec 2026): food that "did not reach" although it was bought, no wood store, no stone for the next home, houses that want
## to move up without lime. Prints what the game knows and what it says of it. No window needed.
##   godot --headless --path godot -- --play --qa=res://tests/qa/why_small.gd
const QA := preload("res://tests/qa/qa.gd")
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


func say(what: String) -> void:
	f.refresh(false)
	var C := WhyFacts.of(f, 0)
	print("Small: ---- %s, hour %.1f, day %d: %d families, room %d, stock %s, short '%s', purse %d" % [what, f.day_hour(), Records.today, Play.families(0), int(Play.room_by.get(0, 0)), str(Towns.book(0).stock), str(f.home_short.get(0, "")), int(Towns.book(0).purse)])
	for fam in C.fams:
		var fk := "%s/%d" % [fam.house, fam.floor]
		var h = f.plots.houses.filter(func(q): return f.house_id(q) == str(fam.house))[0]
		for need in fam.needs:
			if not bool(fam.needs[need].met):
				var A := FirstCause.of(C, fam, str(need))
				print("Small:   %s (%s) %s: says '%s'; finder %s sure %s good %s known %s; ate '%s' larder %s fed %s" % [fk, h.get("use", "home"), need, Households.why_not(need, fam.needs[need], f.need_context(need, h)), A.cause, A.sure, A.good, A.known, str(C.T.get("ate_food", {}).get(fk, "")), str(C.T.get("larder", {}).get(fk, [])), str(C.T.get("fed", {}).has(fk))])
	print("Small:   makers' reasons %s" % str((C.work.get("why", []) as Array).map(func(y): return "%s|%s|%s" % [y.id, y.reason, y.words])))
	print("Small:   triangle %s; ready %d" % [str(f.bar_facts(0).stuck), Upgrades.ready.size()])


func run(m) -> void:
	f = m.field
	for i in 6:
		await m.get_tree().process_frame
	fs = start(m)
	for s in STEPS:
		print("Small: %s: %s" % [s.do, await fs._do(s)])
	hours(3)
	print("Small: ", await fs._do({"do": "place", "kind": "fish_stall", "at": [60.5, -68.5]}))
	say("one stall")
	for i in 40:
		if await fs._do({"do": "function", "trade": "fishing", "near": [88, -64], "keep_plain": 0}) == "":
			break
		hours(0.5)
	say("a fishing house")
	hours(2.0)
	print("Small: ", await fs._do({"do": "function", "trade": "woodcutter", "near": [74, -58], "keep_plain": 0}))
	say("a woodcutter")
	hours(2.0)
	say("two hours on")
	print("Small: ", await fs._do({"do": "function", "trade": "fishing", "near": [88, -64], "keep_plain": 0}))
	say("a second")
	f.plots.add_path([Vector2(92, 12), Vector2(90, 26), Vector2(84, 40)], false)
	f.refresh()
	say("one more lane")
	hours(3.0)
	say("later")
	var d := Records.today
	while Records.today == d:
		hours(0.5)
	say("a new day")
	await fs._do({"do": "brush", "pts": [[85.4, -46.1], [96.7, -52.6], [86.8, -43.3], [99.7, -44.7], [87.2, -39.3], [100.1, -40.8], [87.6, -35.3], [100.6, -36.8]]})
	hours(4)
	say("more plots")
	hours(24)
	say("a day later")
	hours(24)
	say("a day later")
	m.get_tree().quit()
