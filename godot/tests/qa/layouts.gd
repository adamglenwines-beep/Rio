extends "res://tests/qa/stories.gd"
## A6: many made-up layouts of lanes on Capraia, each with one drawn shape over them, planned and measured: how many houses come, how many scraps
## (added pieces), how many small plots, how many overlaps, and whether the way a lane was drawn matters. No window needed, about a second a layout:
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/layouts.gd
## Flags: --layouts=216  --ways (each layout also with every lane drawn from its other end, and with the lanes drawn in the other order)
##        --kinds=loop,bend (only these)  --each (a line for every layout)  --seed=1  --only=12,40 (only these numbers)
##        --both (B6: each layout with the old rows and with "Tidier rows", taking turns)  --steps=ends,corners (only these steps of them on)
##        --plans=<file.json> (every plan written down; tools/run/draw_plans.py draws them, old beside new)

const KINDS := ["bend", "spur", "tee", "sharp", "cross", "converge", "loop", "free", "pair", "loop_end", "grid", "wave"]


func run(main) -> void:
	m = main
	f = m.field
	Growth.speed = "slow"
	Play.ready()
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = true
	var n := int(QA.arg("layouts", "216"))
	var kinds: Array = Array(QA.arg("kinds").split(",")) if QA.arg("kinds") != "" else KINDS
	var ways: Array = ["as drawn", "other end", "other order"] if QA.has("ways") else (["old rows", "tidier rows"] if QA.has("both") else ["as drawn"])
	var only: Array = Array(QA.arg("only").split(",")) if QA.arg("only") != "" else []
	var plans := []                                            # for --plans
	QA.row_steps(f.plots)
	f.new_game()
	f.finish_steps()
	f.after_refresh = Callable()                              # (plants and trees are not looked at here, and take most of the time)
	var rng := RandomNumberGenerator.new()
	var sum := {}
	for w in ways:
		sum[w] = {"houses": 0, "scraps": 0, "small": 0, "over": 0, "over_m2": 0.0, "ground": 0.0, "ms": 0.0, "ms_max": 0.0, "none": 0}
	var by_kind := {}
	var apart := {}                                            # difference between the ways -> how many layouts
	var worst := [0, 0, "", 0]
	var t0 := Time.get_ticks_msec()
	var list := _list(n, kinds, rng)
	n = list.size()
	for i in n:
		if not only.is_empty() and not str(i) in only and not str(list[i].get("name", "")) in only:
			continue
		var lay: Dictionary = list[i] if list[i].has("lanes") else _layout(list[i].kind, rng, i)
		var kind: String = list[i].kind
		var got := []
		for w in (ways if i % 2 == 0 or not QA.has("both") else [ways[1], ways[0]]):
			var r := _plan(lay, w)
			if QA.arg("plans") != "":
				plans.append(_noted(str(list[i].get("name", "%d %s" % [i, kind])), w, lay, r))
			var s: Dictionary = sum[w]
			for k in ["houses", "scraps", "small", "over", "over_m2", "ground", "ms"]:
				s[k] += r[k]
			s.ms_max = maxf(s.ms_max, r.ms)
			s.none += int(r.houses == 0)
			got.append(r.houses)
			if w == ways[0]:
				if not by_kind.has(kind):
					by_kind[kind] = [0, 0]
				by_kind[kind][0] += 1
				by_kind[kind][1] += r.houses
		var d: int = got.max() - got.min()
		apart[d] = int(apart.get(d, 0)) + 1
		if d > worst[0]:
			worst = [d, i, kind, got]
		if QA.has("each"):
			print("Layout %3d %-9s %s" % [i, kind, " / ".join(got.map(func(x): return str(x)))])
		if i % 24 == 23:
			await _frames(1)
			print("Layouts: %d of %d, %.0f s" % [i + 1, n, (Time.get_ticks_msec() - t0) / 1000.0])
	for w in ways:
		var s: Dictionary = sum[w]
		print("Layouts, %-11s: %d houses, %d scraps, %d plots under 24 m2, %d overlaps (%.1f m2), %.0f m2 of plots, %d shapes with no house; a tick %.0f ms (longest %.0f)" % [w,
			s.houses, s.scraps, s.small, s.over, s.over_m2, s.ground, s.none, s.ms / n, s.ms_max])
	if ways.size() > 1:
		var five := 0
		for d in apart:
			five += int(apart[d]) if d >= 5 else 0
		var ds: Array = apart.keys()
		ds.sort()
		print("Layouts, the way of drawing changes the count by: %s; by 5 or more in %d of %d; worst %s (layout %d, %s)" % [
			", ".join(ds.map(func(d): return "%d in %d" % [d, apart[d]])), five, n, str(worst[3]), worst[1], worst[2]])
	if QA.arg("plans") != "":
		var out := FileAccess.open(QA.arg("plans"), FileAccess.WRITE)
		out.store_string(JSON.stringify(plans))
		out.close()
	print("Layouts, houses by kind: " + ", ".join(by_kind.keys().map(func(k): return "%s %.1f" % [k, by_kind[k][1] / float(by_kind[k][0])])))
	print("Layouts: done, %d layouts in %.0f s" % [n, (Time.get_ticks_msec() - t0) / 1000.0])
	m.get_tree().quit(0)


## The layouts to try: made-up ones here; tests/qa/rows.gd has named ones instead.
func _list(n: int, kinds: Array, _rng: RandomNumberGenerator) -> Array:
	return range(n).map(func(i): return {"kind": kinds[i % kinds.size()]})


## One plan, written down for tools/run/draw_plans.py.
func _noted(title: String, way: String, lay: Dictionary, r: Dictionary) -> Dictionary:
	var flat := func(pts) -> Array: return Array(pts).map(func(q): return [snappedf(q.x, 0.01), snappedf(q.y, 0.01)])
	var plots := []
	for h in _planned():
		plots.append({"poly": flat.call(h.poly), "kind": h.kind, "of": false})
		for x in h.annexes:
			plots.append({"poly": flat.call(x.poly), "kind": x.kind, "of": true})
	return {"name": title, "way": way, "lanes": f.plots.lines.map(func(l): return flat.call(l.pts)), "shape": flat.call(lay.shape),
		"plots": plots, "paved": f.plots.strips.map(func(q): return flat.call(q)), "houses": r.houses, "scraps": r.scraps, "small": r.small, "over": r.over}


## The layout put on the empty island and its shape ticked. Returns what came of it.
func _plan(lay: Dictionary, way: String) -> Dictionary:
	PlotRows.off = way == "old rows" or "--oldrows" in OS.get_cmdline_user_args()
	var lanes: Array = (lay.lanes as Array).duplicate(true)
	if way == "other end":
		for l in lanes:
			l.reverse()
	elif way == "other order":
		lanes.reverse()
	f.plots.clear()
	PlotDraw.reset()
	for k in lanes.size():
		f.plots.add_path(lanes[k], k in lay.get("closed", []))
	f.refresh()
	f.finish_steps()
	f.set_tool("zone")
	PlotDraw.drawing = (lay.shape as Array).map(func(q): return {"p": q, "ring": "", "s": 0.0, "corner": false, "kind": ""})
	var t := Time.get_ticks_usec()
	f.zd_finish()
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	return _measure(ms)


func _measure(ms: float) -> Dictionary:
	var list := _planned()
	var r := {"houses": list.size(), "scraps": 0, "small": 0, "over": 0, "over_m2": 0.0, "ground": 0.0, "ms": ms}
	var all := []
	for h in list:
		var a := absf(PlotDraw._area(PackedVector2Array(h.poly)))
		r.ground += a
		r.small += int(a < 24.0)
		all.append(h.poly)
		for x in h.annexes:
			r.scraps += 1
			r.ground += absf(PlotDraw._area(PackedVector2Array(x.poly)))
			all.append(x.poly)
	for i in all.size():
		for j in range(i + 1, all.size()):
			var o := _shared(all[i], all[j])
			if o > 0.5:
				r.over += 1
				r.over_m2 += o
	return r


## One made-up layout: its lanes and the corners of the shape drawn over them, on open ground somewhere on the island.
func _layout(kind: String, rng: RandomNumberGenerator, i := 0) -> Dictionary:
	rng.seed = hash([int(QA.arg("seed", "1")), i])
	var lanes := []
	for tries in 4000:
		var at := Vector2(rng.randf_range(-140, 600), rng.randf_range(-620, 280))   # (the island lies in this square)
		if not _good(at, 28.0):
			continue
		var turn := rng.randf_range(0, TAU)
		lanes = []
		for l in _lanes(kind, rng):
			lanes.append((l as Array).map(func(q): return at + (q as Vector2).rotated(turn)))
		var shape := []
		var n := rng.randi_range(5, 7)
		for k in n:
			shape.append(at + Vector2.from_angle(turn + TAU * (k + rng.randf_range(-0.2, 0.2)) / n) * rng.randf_range(19.0, 27.0))
		return {"lanes": lanes, "shape": shape}
	return {"lanes": [], "shape": []}


## Open ground for so many metres round: on land, and as gentle as it comes here (the island is steep: little is gentler than one in two and a half).
func _good(at: Vector2, r: float) -> bool:
	var y0 := PlotField.height(at.x, at.y)
	if y0 < 2.0:
		return false
	for k in 12:
		for d in [0.4, 0.75, 1.0]:
			var q := at + Vector2.from_angle(TAU * k / 12.0) * r * float(d)
			var y := PlotField.height(q.x, q.y)
			if y < 1.2 or absf(y - y0) > r * float(d) * 0.4:
				return false
	return true


func _arc(c: Vector2, r: float, a0: float, a1: float, n: int) -> Array:
	var out := []
	for i in n + 1:
		out.append(c + Vector2.from_angle(lerpf(a0, a1, i / float(n))) * r)
	return out


func _lanes(kind: String, rng: RandomNumberGenerator) -> Array:
	var L := 36.0
	var r := rng.randf_range(8.0, 16.0)
	var bow := rng.randf_range(-9.0, 9.0)
	var main_lane := [Vector2(-L, 0), Vector2(-L * 0.4, bow), Vector2(L * 0.4, bow), Vector2(L, 0)]
	match kind:
		"bend":                                                 # one lane, bent
			var a := rng.randf_range(0.6, 1.5)
			return [[Vector2.from_angle(PI - a) * L, Vector2(rng.randf_range(-3, 3), rng.randf_range(2, 9)), Vector2.from_angle(a) * L]]
		"spur":                                                 # a bent lane that ends in the middle of the shape
			return [[Vector2(-L, -8), Vector2(-16, bow - 4), Vector2(-4, bow * 0.6), Vector2(rng.randf_range(4, 9), rng.randf_range(4, 12))]]
		"tee":
			return [main_lane, [Vector2(rng.randf_range(-6, 6), bow), Vector2(rng.randf_range(-4, 4), bow + 14), Vector2(rng.randf_range(-6, 6), L)]]
		"sharp":                                                # a lane that leaves another at a sharp angle
			var a := deg_to_rad(rng.randf_range(28, 55))
			return [[Vector2(-L, 0), Vector2.ZERO, Vector2(L, 0)], [Vector2(-10, 0), Vector2(-10, 0) + Vector2.from_angle(a) * 20.0, Vector2(-10, 0) + Vector2.from_angle(a + rng.randf_range(-0.15, 0.15)) * 42.0]]
		"cross":
			var a := deg_to_rad(rng.randf_range(55, 125))
			return [[Vector2(-L, rng.randf_range(-3, 3)), Vector2.ZERO, Vector2(L, rng.randf_range(-3, 3))], [Vector2.from_angle(a + PI) * L, Vector2.ZERO, Vector2.from_angle(a + rng.randf_range(-0.15, 0.15)) * L]]
		"converge":                                             # two lanes that come together slowly
			var a := deg_to_rad(rng.randf_range(12, 26))
			return [[Vector2(-26, 0), Vector2(5, 0), Vector2(L, 0)], [Vector2(-26, 0), Vector2(-26, 0) + Vector2.from_angle(a) * 32.0, Vector2(-26, 0) + Vector2.from_angle(a) * 66.0]]
		"loop":                                                 # a loop, then its road
			var ring := _arc(Vector2.ZERO, r, 0.4, 0.4 + TAU * 0.93, 12)
			return [ring, [Vector2(L, rng.randf_range(-12, 12)), Vector2(r + 8, 0), Vector2.from_angle(0.1) * r]]
		"free":                                                 # a lane wholly inside the shape
			return [[Vector2(-13, bow * 0.6), Vector2(-4, bow * 0.2 - 3), Vector2(5, 2), Vector2(13, bow * -0.5)]]
		"pair":                                                 # two lanes side by side, joined at one end
			var d := rng.randf_range(10.0, 15.0)
			return [[Vector2(-L, -d), Vector2(0, -d + bow * 0.2), Vector2(L, -d)], [Vector2(L, -d), Vector2(L + 2, 0), Vector2(L, d)], [Vector2(L, d), Vector2(0, d + bow * 0.2), Vector2(-L, d)]]
		"loop_end":                                             # a road that ends in a loop
			return [[Vector2(-L, bow), Vector2(-r - 9, 0), Vector2(-r, 0)] + _arc(Vector2.ZERO, r, PI, PI + TAU * 0.92, 12).slice(1)]
		"grid":
			var d := rng.randf_range(9.0, 14.0)
			return [[Vector2(-L, -d), Vector2(L, -d)], [Vector2(-L, d), Vector2(L, d + bow * 0.4)], [Vector2(bow * 0.5, -L), Vector2(bow * 0.5, L)]]
	return [[Vector2(-L, 0), Vector2(-20, bow), Vector2(-7, -bow), Vector2(7, bow), Vector2(20, -bow), Vector2(L, 0)]]
