extends "res://tests/qa/stops.gd"
## Tool stops (29 Dec 2026): the Map's lines and numbers of a good, made in one go (as before) and a little in each picture with every way still to be found: is it the same in the end? And how long until the numbers, the first
## lines and all lines are there?
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/map_lines.gd [--goods=food,wood]
## "Map lines: ... the same" for each good; ends "Map lines: PASS" or "FAIL".

var V: TrackView
var bad := 0


func _forget() -> void:
	f._land_ways = {}; f._cart_ways = {}; f._led_near = {}; f._way_cache = {}; f._way_ends = {}; f._way_unsure = {}; f._efforts = {}
	f.feet()._done = [{}, {}]
	f.feet()._led = {}


func _is_ahead() -> bool:
	return LiveFish.towns.keys().all(func(t): return LiveFish._ahead.has(t) and LiveFish._ahead[t].has("flows")) and f._live_sig == f._live_key()


func _ahead() -> void:
	for i in 20: await m.get_tree().process_frame
	while not _is_ahead(): await m.get_tree().process_frame
	for i in 60: await m.get_tree().process_frame


func _sorted(L: Array) -> Array:
	L.sort()
	return L


func _said() -> Dictionary:
	var out := {}
	for k in V.last:
		out[k] = str(V.last[k])
	out["badges"] = str(V._badges.map(func(b): return [b.id, b.at, b.wide]))
	out["texts"] = str(V.find_children("*", "Label3D", true, false).filter(func(l): return l.is_visible_in_tree() and not l.is_queued_for_deletion()).map(func(l): return [l.text, l.modulate]))
	out["white"] = str(V._kept.filter(func(n): return n.has_meta("round")).map(func(n): return [n.get_class(), n.transform, n.visible]))
	out["rows"] = str(V._rows.map(func(r): return [r.sea, r.to, r.lines.map(func(l): return l.key)]))
	for mi in V._kept:
		if not mi.has_meta("round") and mi.visible:
			for q in mi.mesh.get_surface_count():
				out["mesh %d" % q] = hash(mi.mesh.surface_get_arrays(q))
	out["pills"] = str(m.get_tree().root.find_children("WhoPills", "", true, false).map(func(w): return _sorted(w.pills.keys()).map(func(k): return [k, w.pills[k].at, w.pills[k].way.can, w.pills[k].colour])))
	out["stray"] = str(V.get_children().filter(func(n): return n is Node3D and not n.visible and not n.is_queued_for_deletion()).size())
	return out


func run(main) -> void:
	m = main; f = m.field; V = f.track_view
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	PlotField.spread = true
	MoversView.on = true
	for i in 300: await m.get_tree().process_frame
	for g in QA.arg("goods", "food,fish,wood").split(","):
		if Track.good != "": Track.stop()
		await m.get_tree().process_frame
		PlotField.spread = false
		f._live_sig = ""
		Track.toggle(g)
		await _ahead()                                           # (the carriers' day ahead is worked out while a food is on show)
		Track.stop()
		await m.get_tree().process_frame
		_forget()
		var t := Time.get_ticks_usec()
		f._live_sig = ""                                      # (as when something was built in the pause: the carriers' plan is made again too)
		Track.toggle(g)
		await m.get_tree().process_frame
		var once := (Time.get_ticks_usec() - t) / 1000.0
		await _ahead()
		var A := _said()
		Track.stop()
		await m.get_tree().process_frame
		_forget()
		PlotField.spread = true
		f._live_sig = ""
		Track.toggle(g)
		var most := 0.0
		var made := []
		FreezeLog.on = true
		FreezeLog.fine_on = true
		var at := [-1, -1, -1]
		var n := 0
		while n < 6000:
			FreezeLog.fine_parts = {}
			var c := cpu()
			await m.get_tree().process_frame
			if cpu() - c > most:
				most = cpu() - c
				made = [n, FreezeLog.fine_parts.keys().filter(func(k): return FreezeLog.fine_parts[k] > 1500).map(func(k): return "%s %.0f" % [k, FreezeLog.fine_parts[k] / 1000.0])]
			n += 1
			if at[0] < 0 and not V._badges.is_empty(): at[0] = n
			if at[1] < 0 and not V.last.lines.is_empty(): at[1] = n
			if n > 20 and not V._making and not V._missing and f._asked.is_empty() and not f._looking and _is_ahead(): break
		at[2] = n
		for i in 20: await m.get_tree().process_frame
		var B := _said()
		var other := []
		for k in A:
			if A[k] != B.get(k): other.append(k)
		for k in B:
			if not A.has(k): other.append(k)
		bad += other.size()
		print("Map lines: %s: %d marks, %d lines, " % [g, V.last.marks.size(), V.last.lines.size()] + str(A.pills.count("porter")) + " pills: %s | in one go %.0f ms; now the longest picture %.0f ms, the numbers after %d pictures, the first lines after %d, all after %d" % ["the same" if other.is_empty() else "OTHER: " + str(other), once, most, at[0], at[1], at[2]])
		print("Map lines: the longest was picture %d: %s" % made)
		FreezeLog.fine_on = false
		if not other.is_empty():
			var k = other[0]
			print("  before ", str(A.get(k)).left(400), "\n  now    ", str(B.get(k)).left(400))
	print("Map lines: %s" % ("PASS" if bad == 0 else "FAIL"))
	m.get_tree().quit()
