extends RefCounted
## O4 (28 Dec 2026): how long does the game stand still while a grown town is played at 10x? A saved town is played in real frames for so many of its
## own days, with nobody touching it, and every frame over the limit is counted: how long, on the clock and in the game's own computing time, and
## which of the freeze log's parts it was made of. The picture of the island is not drawn, so this is the scripts' share only.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/frozen_minutes.gd [--days=5] [--limit=250] [--fps=20] [--each] [--fine]
## To compare two versions: the same save and the same days, old and new taking turns.
const QA := preload("res://tests/qa/qa.gd")


## The game's own computing time so far, in ms (Linux; elsewhere the clock).
static func _cpu() -> float:
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(f.get_line().get_slice(" ", 0)) / 1000000.0 if f != null else Time.get_ticks_usec() / 1000.0


func run(m) -> void:
	var f = m.field
	var tree: SceneTree = m.get_tree()
	m.get_viewport().disable_3d = true
	PlotField.spread = true                                    # (as he plays it: a run with flags would do each change in one go, and have nobody in the streets)
	MoversView.on = true
	Growth.speed = "paused"
	for i in 90:                                               # (what a load still has to do is not counted)
		await tree.process_frame
	while not f._steps.is_empty():
		await tree.process_frame
	Engine.max_fps = int(QA.arg("fps", "20"))                  # (pictures a second as on a slower computer that has to draw the island as well: 0 = as many as it can)
	FreezeLog.ready()
	FreezeLog.on = true
	var limit := float(QA.arg("limit", "250"))
	FreezeLog.cfg.limit_ms = limit
	FreezeLog.fine_on = QA.has("fine")
	var day0 := int(Records.today)
	var last := day0 + int(QA.arg("days", "5"))
	print("Frozen minutes: day %d to %d, %d houses, %d towns, speed 10x, frames over %.0f ms" % [day0, last, f.plots.houses.size(), Towns.ids().size(), limit])
	Growth.speed = "fastest"
	await tree.process_frame
	var t0 := Time.get_ticks_usec()
	var c0 := _cpu()
	var t := t0
	var c := c0
	var clock0 := Coin.clock
	var n := 0
	var frames := 0
	var over := {150.0: [0, 0.0], 200.0: [0, 0.0], 250.0: [0, 0.0], 300.0: [0, 0.0], 400.0: [0, 0.0], 500.0: [0, 0.0], 1000.0: [0, 0.0]}
	var frozen := 0.0
	var frozen_cpu := 0.0
	var where := {}
	var why := {}
	var quick := []
	FreezeLog.last_line = ""
	var cms := 0.0
	var fine: Dictionary = FreezeLog.fine_parts
	while int(Records.today) < last and Time.get_ticks_usec() - t0 < int(QA.arg("secs", "1500")) * 1000000:   # (--secs: a short look)
		var cms_was := cms                                     # (the log's line for a frame comes at the top of the next one: seen here another frame later)
		var fine_was := fine
		FreezeLog.fine_parts = {}
		await tree.process_frame
		fine = FreezeLog.fine_parts
		var t2 := Time.get_ticks_usec()
		var c2 := _cpu()
		var ms := (t2 - t) / 1000.0
		cms = c2 - c
		t = t2
		c = c2
		frames += 1
		for k in over:
			if ms > k:
				over[k][0] += 1
				over[k][1] += ms
		if ms <= limit:
			quick.append(ms)
		if FreezeLog.last_line != "":
			var parts := FreezeLog.last_line.split(" | ")
			var how := float(parts[3].trim_prefix("FREEZE ").trim_suffix(" ms"))
			n += 1
			frozen += how
			frozen_cpu += cms_was
			for w in parts[6].split(", "):
				if w.begins_with("("):
					break
				var at := w.rfind(" ")
				var name := w.left(at)
				if name.begins_with("waiting)"):
					name = "the rest"
				elif not w.right(-at - 1).is_valid_float():
					continue
				where[name] = float(where.get(name, 0.0)) + float(w.right(-at - 1))
			var cause: String = parts[4].trim_prefix("set off by: ")
			var y: Array = why.get_or_add(cause, [0, 0.0])
			y[0] += 1
			y[1] += how
			if QA.has("each"):
				print("   day %d %.1f  %s | %s | %s%s" % [int(Records.today), Coin.clock, parts[3], parts[4], parts[6].get_slice(", (the graphics", 0).replace("the rest (input, the engine, waiting)", "REST"), ("\n        " + _fine(fine_was)) if FreezeLog.fine_on else ""])
			FreezeLog.last_line = ""
	var secs := (Time.get_ticks_usec() - t0) / 1000000.0
	Growth.speed = "paused"
	quick.sort()
	print("Frozen minutes: %d days in %.0f s (%.0f s of computing), %d frames, a usual one %.1f ms" % [int(Records.today) - day0, secs, (_cpu() - c0) / 1000.0, frames, quick[quick.size() / 2] if not quick.is_empty() else 0.0])
	print("Frozen minutes: %d freezes over %.0f ms, %.1f s in all = %.2f s for each minute played (%.2f in computing time), %.2f s for each day" % [n, limit, frozen / 1000.0, frozen / 1000.0 / secs * 60.0, frozen_cpu / 1000.0 / secs * 60.0, frozen / 1000.0 / maxf(1.0, int(Records.today) - day0)])
	print("Frozen minutes: at other limits: " + ", ".join(over.keys().map(func(k): return "over %d: %d, %.1f s" % [int(k), over[k][0], over[k][1] / 1000.0])))
	var names := where.keys()
	names.sort_custom(func(a, b): return where[a] > where[b])
	for w in names:
		print("Frozen minutes:   %-44s %6.1f s  %4.1f%%" % [w, where[w] / 1000.0, 100.0 * where[w] / maxf(1.0, frozen)])
	for w in why:
		print("Frozen minutes:   set off by %-60s %3d, %.1f s" % [w, why[w][0], why[w][1] / 1000.0])
	var FL: Script = load("res://scripts/freeze_log.gd")       # (asked by name: a version from before O4 has no such sums)
	if FL.get("usual") is Dictionary and int(FL.get("usual_n")) > 0:
		var U: Dictionary = FL.get("usual")
		var un := U.keys()
		un.sort_custom(func(a, b): return U[a] > U[b])
		print("Frozen minutes: an ordinary picture, in ms: " + ", ".join(un.slice(0, 16).map(func(k): return "%s %.1f" % [k, U[k] / 1000.0 / int(FL.get("usual_n"))])))
	print("Frozen minutes: the town at the end: %d houses, %d families, word %s" % [f.plots.houses.size(), Towns.ids().reduce(func(a, tid): return a + Play.families(tid), 0), str(hash(f.plots.houses.map(func(h): return [h.key, h.get("level", 1), h.get("floors", 0)])))])
	tree.quit()


static func _fine(parts: Dictionary) -> String:
	var names := parts.keys().filter(func(k): return int(parts[k]) > 8000)
	names.sort_custom(func(a, b): return int(parts[a]) > int(parts[b]))
	return ", ".join(names.map(func(k): return "%s %d" % [str(k).strip_edges(), int(parts[k]) / 1000]))
