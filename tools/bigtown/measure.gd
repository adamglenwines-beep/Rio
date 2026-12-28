extends RefCounted
## O15: what a town costs the computer's processor (the island is not drawn): at 1x right after loading, at 10x over some days, and at 1x right after that.
##   --qasave=SLOT --slow=60 (seconds at 1x) --days=2 (at 10x) --fps=30 [--tag=NAME]
const QA := preload("res://tests/qa/qa.gd")
var tree: SceneTree
var tag := ""
func p(t: String) -> void: print("MS %s %s" % [tag, t])
static func cpu() -> float:
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(f.get_line().get_slice(" ", 0)) / 1e6 if f else Time.get_ticks_usec() / 1000.0
static func rss() -> int:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f == null: return 0
	while not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("VmRSS"): return int(l.get_slice(":", 1).strip_edges().get_slice(" ", 0)) / 1024
	return 0
func run(m) -> void:
	tag = QA.arg("tag", QA.arg("qasave")); tree = m.get_tree()
	var f = m.field
	Play.ready(); Play.cfg["autosave"] = QA.has("autosave")
	m.get_viewport().disable_3d = not QA.has("draw")
	PlotField.spread = true; MoversView.on = true
	Growth.speed = "paused"
	print("MS start"); p("loaded: %d ms after the program began; %d MB in use (scripts %d MB)" % [Time.get_ticks_msec(), rss(), OS.get_static_memory_usage() / 1048576])
	var ts := Time.get_ticks_msec()
	for i in 90: await tree.process_frame
	while not f._steps.is_empty(): await tree.process_frame
	p("still drawing after the load: %d ms; now %d MB" % [Time.get_ticks_msec() - ts, rss()])
	var kids := 0
	p("town: %s" % ", ".join(Towns.ids().map(func(t): return "%s %d families" % [t, Play.families(int(t))])))
	p("houses %d, nodes %d, services %d, loads under way %d, building works %d" % [f.plots.houses.filter(func(h): return h.kind != "annex").size(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), f.services.size(), LiveFish.towns.values().reduce(func(a, T): return a + (T.get("loads", {}) as Variant).size(), 0), BuildingWorks.list.size()])
	Engine.max_fps = int(QA.arg("fps", "30"))
	FreezeLog.ready(); FreezeLog.on = true; FreezeLog.fine_on = true; FreezeLog.cfg.limit_ms = 1.0e9
	await stretch("1x first", "slow", float(QA.arg("slow", "60")), 0)
	await stretch("10x", "fastest", 1500.0, int(QA.arg("days", "2")))
	await stretch("1x after 10x", "slow", float(QA.arg("slow", "60")), 0)
	Growth.speed = "paused"
	var t0 := Time.get_ticks_usec()
	var d := SaveGame.collect(f)
	var t1 := Time.get_ticks_usec()
	var s := var_to_str(d)
	p("saving: gathering %d ms, writing down %d ms, %d kB; memory at the end %d MB" % [(t1 - t0) / 1000, (Time.get_ticks_usec() - t1) / 1000, s.length() / 1024, rss()])
	p("END")
	tree.quit()

func stretch(name: String, speed: String, secs: float, days: int) -> void:
	Growth.speed = speed
	FreezeLog.usual = {}; FreezeLog.usual_n = 0
	var c0 := cpu(); var c := c0; var t0 := Time.get_ticks_usec(); var t := t0
	var last := int(Records.today) + days
	var one := []; var clock := []; var was := {}; var big := []; var ten := {}; var at5 := {}
	while (days > 0 and int(Records.today) < last or days == 0) and Time.get_ticks_usec() - t0 < secs * 1e6:
		await tree.process_frame
		var c2 := cpu(); var t2 := Time.get_ticks_usec()
		var ms := c2 - c; one.append(ms); clock.append((t2 - t) / 1000.0)
		var k := int((t2 - t0) / 5e6)
		if not ten.has(k) and k % 10 == 0: print("MS . %d s" % (Time.get_ticks_msec() / 1000))
		if not ten.has(k): at5[k] = FreezeLog.usual.duplicate()
		ten.get_or_add(k, []).append(ms)
		var parts := {}
		for q in FreezeLog.usual:
			var x: int = int(FreezeLog.usual[q]) - int(was.get(q, 0))
			if x > 20000: parts[q] = x / 1000
		was = FreezeLog.usual.duplicate()
		big.append([ms, snappedf(Coin.clock / float(Coin.cfg.rent.every_seconds), 0.01), parts, one.size()])
		c = c2; t = t2
	var n := one.size(); var all := c - c0
	var so := one.duplicate(); so.sort(); clock.sort()
	p("%s: %d pictures in %.0f s, computing %.1f s; a usual one %.1f ms, 1 in 10 over %.1f, 1 in 100 over %.1f, longest %.0f (clock: usual %.0f, longest %.0f)" % [name, n, (t - t0) / 1e6, all / 1000.0, so[n / 2], so[n * 9 / 10], so[n * 99 / 100], so[-1], clock[n / 2], clock[-1]])
	for lim in [50, 100, 150, 250, 500, 1000]:
		var o := so.filter(func(x): return x > lim)
		if not o.is_empty(): p("%s:   over %d ms: %d, together %.1f s" % [name, lim, o.size(), o.reduce(func(a, b): return a + b, 0.0) / 1000.0])
	var names := FreezeLog.usual.keys(); names.sort_custom(func(a, b): return FreezeLog.usual[a] > FreezeLog.usual[b])
	var per := float(maxi(1, days)) if days > 0 else 1.0
	for q in names.slice(0, 22):
		var x: float = FreezeLog.usual[q] / 1000.0
		if x > all * 0.004: p("%s:   part %-44s %8.0f ms  %4.1f%%  %.2f ms a picture%s" % [name, q, x, 100.0 * x / all, x / n, "  %.0f ms a day" % (x / per) if days > 0 else ""])
	big.sort_custom(func(a, b): return a[0] > b[0])
	for b in big.slice(0, 6): p("%s:   long %.0f ms, picture %d, clock %s: %s" % [name, b[0], b[3], b[1], b[2]])
	if days == 0:
		var l := []
		for k in ten:
			var a: Array = ten[k]; a.sort(); l.append("%.1f" % a[a.size() / 2])
		p("%s: a usual picture in each 5 seconds: %s" % [name, " ".join(l)])
		for k in ten:
			if k > 5: continue
			var now5: Dictionary = at5.get(k + 1, FreezeLog.usual); var pc := []
			for q in names:
				var ea: float = (int(now5.get(q, 0)) - int(at5[k].get(q, 0))) / 1000.0 / (ten[k] as Array).size()
				if ea >= 0.7: pc.append("%s %.1f" % [q, ea])
			p("%s:   seconds %d to %d, ms a picture: %s" % [name, k * 5, k * 5 + 5, ", ".join(pc)])
