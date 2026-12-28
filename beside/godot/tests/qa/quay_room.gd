extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## G7 (plots, checks and cliffs run): on how much of the shore can a quay be drawn? Along the water's edge of every island, every --every=10
## metres, a straight stretch of --long=14 metres is tried at distances from the edge: minus = inland, plus = out over the water. Prints the share
## that may be built at each distance, why the rest may not, and how far out and in it goes. No window needed (some minutes):
##   godot --headless --path godot -- --play --qa=res://tests/qa/quay_room.gd
## --slide = each end first taken to the nearest place that will do, as the tool takes the clicks since G7.
## --qasave=<slot> = in a saved game, else on the empty islands. --where = every place, with the furthest it may stand in and out.

const AT := [-20.0, -16.0, -12.0, -9.0, -6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0, 24.0]


func run(m) -> void:
	var f = m.field
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	if QA.arg("qasave") == "":
		f.new_game()
		f.finish_steps()
	await m.get_tree().process_frame
	var every := float(QA.arg("every", "10"))
	var long := float(QA.arg("long", "14"))
	var t0 := Time.get_ticks_msec()
	var words := {}
	for k in Quay.cfg.words:
		words[str(Quay.cfg.words[k]).get_slice("%", 0).left(24)] = k
	var all := {}
	for k in Island.isles.size():
		var s: Dictionary = Island.isles[k]
		var at: Vector2 = s.get("at", Vector2.ZERO) if k > 0 else Vector2.ZERO
		var half: float = Island.half if k == 0 else float(s.half)
		var T := {"places": 0, "some": 0, "out": 0.0, "in": 0.0, "ok": {}, "why": {}}
		var seen := {}
		var n := int(half * 2.0 / 4.0)
		for iz in n:
			for ix in n:
				var p := at - Vector2(half, half) + Vector2(ix, iz) * 4.0
				var h := PlotField.height(p.x, p.y)
				for to: Vector2 in [Vector2(4, 0), Vector2(0, 4)]:
					if (h >= 0.0) == (PlotField.height(p.x + to.x, p.y + to.y) >= 0.0):
						continue
					var a := 0.0
					var b := 1.0
					for i in 8:
						var c := (a + b) * 0.5
						if (PlotField.height(p.x + to.x * c, p.y + to.y * c) >= 0.0) == (h >= 0.0):
							a = c
						else:
							b = c
					var q := p + to * a
					var cell := Vector2i((q / every).floor())
					if seen.has(cell) or seen.has(cell + Vector2i(1, 0)) and seen[cell + Vector2i(1, 0)].distance_to(q) < every * 0.8 or seen.has(cell + Vector2i(0, -1)) and seen[cell + Vector2i(0, -1)].distance_to(q) < every * 0.8 or seen.has(cell + Vector2i(-1, 0)) and seen[cell + Vector2i(-1, 0)].distance_to(q) < every * 0.8:
						continue
					seen[cell] = q
		for cell in seen:
			_try(f, seen[cell], long, T, words)
		_tell(str(s.get("name", k)), T)
		for x in T:
			if T[x] is Dictionary:
				var A: Dictionary = all.get_or_add(x, {})
				for y in T[x]:
					A[y] = A.get(y, 0) + T[x][y]
			else:
				all[x] = all.get(x, 0) + T[x]
		await m.get_tree().process_frame
	_tell("ALL", all)
	print("Quay room: done in %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	m.get_tree().quit()


func _try(f, q: Vector2, long: float, T: Dictionary, words: Dictionary) -> void:
	var up := Vector2(PlotField.height(q.x + 4, q.y) - PlotField.height(q.x - 4, q.y), PlotField.height(q.x, q.y + 4) - PlotField.height(q.x, q.y - 4))
	if up.length() < 0.05:
		return
	var out := -up.normalized()
	var side := out.orthogonal() * long * 0.5
	T.places += 1
	var far := -INF
	var inn := INF
	for d: float in AT:
		var ends := [q + out * d - side, q + out * d + side]
		if QA.has("slide"):                                          # as the tool takes the clicks since G7
			for k in 2:
				ends[k] = Quay.new().call("to_shore", ends[k], func(p: Vector2) -> float: return PlotField.height(p.x, p.y))
			if (ends[0] as Vector2).distance_to(ends[1]) < 3.0:
				T.why["%+03d the ends come together" % int(d)] = T.why.get("%+03d the ends come together" % int(d), 0) + 1
				continue
		var P: Dictionary = f.quays().look(ends)
		var why := str(P.get("why", "?"))
		if why == "" and float(P.len) < long * 0.6:               # (most of it was cut off)
			why = "cut short"
		if why == "":
			T.ok[d] = T.ok.get(d, 0) + 1
			far = maxf(far, d)
			inn = minf(inn, d)
		else:
			var w := str(words.get(why.left(24), ""))
			if w == "":
				for k in words:
					if k != "" and why.begins_with(k):
						w = words[k]
			T.why["%+03d %s" % [int(d), w if w != "" else why.left(30)]] = T.why.get("%+03d %s" % [int(d), w if w != "" else why.left(30)], 0) + 1
	if far > -INF:
		T.some += 1
		T.out += far
		T.in += inn
	if QA.has("where"):
		print("Quay place %.0f, %.0f: from %s to %s" % [q.x, q.y, str(inn), str(far)])


func _tell(name: String, T: Dictionary) -> void:
	var n: int = maxi(1, T.places)
	print("Quay room, %s: %d places along the shore; at %d (%.0f %%) a quay may be drawn somewhere, on average from %.1f m to %.1f m out" % [name, T.places, T.some, 100.0 * T.some / n, T.in / maxi(1, T.some), T.out / maxi(1, T.some)])
	print("   may be drawn at: " + ", ".join(AT.map(func(d): return "%+d m %.0f %%" % [int(d), 100.0 * T.ok.get(d, 0) / n])))
	var by := {}
	for k in T.why:
		var d := str(k).get_slice(" ", 0)
		by.get_or_add(d, []).append([T.why[k], str(k).trim_prefix(d + " ")])
	for d: float in AT:
		var L: Array = by.get("%+03d" % int(d), [])
		L.sort_custom(func(a, b): return a[0] > b[0])
		if not L.is_empty():
			print("   %+d m, refused: %s" % [int(d), ", ".join(L.map(func(e): return "%s %.0f %%" % [e[1], 100.0 * e[0] / n]))])
