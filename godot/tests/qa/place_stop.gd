extends RefCounted
## SMOOTH1 (30 Dec 2026): how long do pictures take in the seven seconds after a building is set down? Six buildings, one after another, the same places every time; real time, not the game's own computing time
## (waiting for the other cores counts). It also runs in an older version (with its whole path), to hold the two side by side.
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/place_stop.gd --qasave=late [--count=6] [--speed=fastest (10x)]
const QA := preload("res://tests/qa/qa.gd")
var m; var f; var tree: SceneTree


func run(main) -> void:
	m = main; f = m.field; tree = m.get_tree()
	seed(28)
	Play.ready()
	Play.cfg["autosave"] = false
	PlotField.spread = true
	MoversView.on = true
	m.get_viewport().disable_3d = true
	Engine.max_fps = 0
	FreezeLog.ready()
	FreezeLog.on = true
	FreezeLog.fine_on = true
	FreezeLog.cfg["limit_ms"] = 60.0
	f.set_speed("paused")
	var spots := _places(int(QA.arg("count", "6")))
	f.set_speed(QA.arg("speed", "slow"))
	await _pictures(25.0)                                      # the ways after the load are found meanwhile
	var firsts := []
	var over := 0
	var all := 0.0
	for s in spots:
		var why: String = f.place_service(s[0], s[1])
		var L := await _pictures(7.0)
		var longest: Array = L.duplicate()
		longest.sort_custom(func(a, b) -> bool: return a[0] > b[0])
		firsts.append(longest[0][0])
		for x in L:
			if x[0] > 60.0:
				over += 1
				all += x[0]
		print("Place stop: %s at %.0f, %.0f%s: %s; the longest: %s" % [s[0], s[1].x, s[1].y, "" if why == "" else " NOT PLACED: " + why, ", ".join(PackedStringArray(longest.slice(0, 5).map(func(x) -> String: return "%.0f ms (%.1f s after)" % [x[0], x[1]]))), longest[0][2]])
		print("Place stop:   made of: %s" % longest[0][3])
	firsts.sort()
	print("Place stop: %d buildings: the longest picture after each: %s ms; %d pictures over 60 ms, %.0f ms in all" % [spots.size(), ", ".join(PackedStringArray(firsts.map(func(x) -> String: return "%.0f" % x))), over, all])
	tree.quit()


func _places(most: int) -> Array:
	for t in Towns.books:
		Towns.book(int(t)).purse = 50000
		for g in ["stone", "wood"]:
			Towns.book(int(t)).stock[g] = 900
	var well: Vector2 = Towns.book(int(Towns.ids()[0])).at
	var spots := []
	for kind in ["store_house", "wood_store", "shrine", "fish_stall"]:
		var had := spots.size()
		for L in f.plots.lines:
			for i in range(1, L.pts.size() - 1, 4):
				for sd: float in [-7.0, 7.0, -11.0, 11.0]:
					if spots.size() >= mini(most, had + 3):
						break
					var q: Vector2 = f.place_spot(kind, L.pts[i] + ((L.pts[i + 1] - L.pts[i - 1]) as Vector2).normalized().orthogonal() * sd)
					if q.distance_to(well) < 200.0 and spots.all(func(s: Array) -> bool: return (s[1] as Vector2).distance_to(q) > 24.0) and f.place_service(kind, q, false, true) == "":
						spots.append([kind, q])
	return spots


## [ms, seconds since the start, what the small pieces were] for every picture.
func _pictures(seconds: float) -> Array:
	var L := []
	var t0 := Time.get_ticks_usec()
	var last := t0
	FreezeLog.fine_parts = {}
	while Time.get_ticks_usec() - t0 < int(seconds * 1.0e6):
		await tree.process_frame
		var t := Time.get_ticks_usec()
		var F: Dictionary = FreezeLog.fine_parts
		var ks := F.keys().filter(func(k) -> bool: return int(F[k]) >= 5000)
		ks.sort_custom(func(a, b) -> bool: return F[a] > F[b])
		L.append([(t - last) / 1000.0, (t - t0) / 1.0e6, ", ".join(PackedStringArray(ks.slice(0, 5).map(func(k) -> String: return "%s %.0f" % [k, F[k] / 1000.0]))), ""])
		FreezeLog.fine_parts = {}
		if L.size() > 1 and L[-2][3] == "" and L[-2][0] > 60.0:   # (the diary tells of a picture at the top of the next one)
			L[-2][3] = str(FreezeLog.last_line).get_slice(" | ", 6)
		last = t
	return L
