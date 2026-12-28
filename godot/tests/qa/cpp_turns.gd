extends RefCounted
## O15 C++ test, times. --turns: 1x settled, the four ways in turns of 40 pictures in one run. Else --days=N at 10x with one way only (--nocpp / --nocheap).
const QA := preload("res://tests/qa/qa.gd")
var tree: SceneTree
static func cpu() -> float:
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(f.get_line().get_slice(" ", 0)) / 1e6
func say(what: String, one: Array) -> void:
	one.sort(); var all: float = one.reduce(func(a, b): return a + b, 0.0)
	print("TT %s: %d pictures, together %.0f, each %.2f, usual %.2f, 1in10 %.1f, 1in100 %.1f, longest %.0f, over100 %d" % [what, one.size(), all, all / one.size(), one[one.size() / 2], one[one.size() * 9 / 10], one[one.size() * 99 / 100], one[-1], one.filter(func(x): return x > 100.0).size()])
func run(m) -> void:
	tree = m.get_tree(); var f = m.field
	Play.ready(); Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true; PlotField.spread = true; MoversView.on = true
	Growth.speed = "paused"
	for i in 90: await tree.process_frame
	while not f._steps.is_empty(): await tree.process_frame
	Engine.max_fps = 30
	FreezeLog.ready(); FreezeLog.on = true; FreezeLog.cfg.limit_ms = 1.0e9; FreezeLog.fine_on = true
	print("TT library %s cheap %s" % [SeaNative.ready(), Cheap.on])
	var days := int(QA.arg("days", "2")); var c := 0.0
	if QA.has("turns"):
		Growth.speed = "slow"
		var t0 := Time.get_ticks_msec(); var k := 0
		while Time.get_ticks_msec() - t0 < float(QA.arg("settle", "80")) * 1000.0:
			await tree.process_frame
			k += 1
			if k % 300 == 0: print("TT .")
		await round_and_round("1x", int(QA.arg("rounds", "25")), 0)
		Growth.speed = "fastest"
		await round_and_round("10x", 100000, days)
	else:
		Growth.speed = "fastest"
		var name: String = "10x " + {"truefalse": "C++", "falsefalse": "today", "falsetrue": "scripts mended", "truetrue": "both"}[str(SeaNative.on) + str(Cheap.on)]
		var last := int(Records.today) + days; var one := []; c = cpu(); FreezeLog.usual = {}
		while int(Records.today) < last:
			await tree.process_frame
			var c2 := cpu(); one.append(c2 - c); c = c2
			if one.size() % 400 == 0: print("TT .")
		var n := one.size(); say(name, one)
		var ks: Array = FreezeLog.usual.keys(); ks.sort_custom(func(a, b): return FreezeLog.usual[a] > FreezeLog.usual[b])
		print("TT ", name, " parts: ", ", ".join(ks.slice(0, 12).map(func(q): return "%s %.2f" % [q, FreezeLog.usual[q] / 1000.0 / n])))
	print("TT END"); tree.quit()

## the four ways one after the other, a dozen pictures each, in an order that changes
func round_and_round(speed: String, rounds: int, days: int) -> void:
	var ways := [[false, false], [true, false], [false, true], [true, true]]; var names := ["today", "C++", "scripts mended", "both"]
	var one := [[], [], [], []]; var parts := [{}, {}, {}, {}]; var last := int(Records.today) + days; var r := 0
	var dice := RandomNumberGenerator.new(); dice.seed = 3
	while r < rounds * 3 and (days == 0 or int(Records.today) < last):
		var order := [0, 1, 2, 3]
		for i in 3: var k := dice.randi_range(i, 3); var x = order[i]; order[i] = order[k]; order[k] = x
		for w in order:
			SeaNative.on = ways[w][0]; Cheap.on = ways[w][1]
			await tree.process_frame
			var was := FreezeLog.usual.duplicate(); var c := cpu()
			for i in 11:
				await tree.process_frame
				var c2 := cpu(); one[w].append(c2 - c); c = c2
			for q in FreezeLog.usual: parts[w][q] = int(parts[w].get(q, 0)) + int(FreezeLog.usual[q]) - int(was.get(q, 0))
		r += 1
		if r % 10 == 0: print("TT .")
	for w in 4:
		say(speed + " turns " + names[w], one[w])
		var ks: Array = parts[w].keys(); ks.sort_custom(func(a, b): return parts[w][a] > parts[w][b])
		print("TT ", speed, " turns ", names[w], " parts: ", ", ".join(ks.slice(0, 12).map(func(q): return "%s %.2f" % [q, parts[w][q] / 1000.0 / one[w].size()])))
