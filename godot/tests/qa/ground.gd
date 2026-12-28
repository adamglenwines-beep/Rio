extends RefCounted
const QA := preload("res://tests/qa/qa.gd")

## FS1: the ground round placed buildings. Lines begin with "Ground".
##   --play --plotdraw --askplots --qa=res://tests/qa/ground.gd --qasave=late              (without a window; about a minute)
##   --out=<dir>  pictures as well (PC renderer): each kind of building in the town, from Adam's usual height (-far) and close by (-near), each with the ground and without it (-was)
##   --views=<file> the pictures from the places that stand in it
##   --cost       and what it costs to draw: draw calls with and without, from three heights
## Checked: what stands there stands on level ground, clear of its own walls, of houses, lanes, doors, steps and piazzas, never within the sea's reach, never outside a furniture maker;
## no rule knows of it (the ground's height is as before); it gives way to a building placed over it; the buildings of a loaded town have it at once; a building is set down snug.
var m
var f
var G
var R
var bad := 0


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Ground %s: %s" % ["ok   " if ok else "WRONG", words])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func own(g: Dictionary) -> Dictionary:
	return f.services.filter(func(s): return (s.at as Vector2).distance_to(g.at) < 0.05)[0]


func shape(t: Dictionary) -> PackedVector2Array:
	var big := Vector2(0.4, 0.4)
	if str(t.p) == "hay":
		big = Vector2(1.6, 1.35) * float(t.s)
	elif not str(t.p).begins_with("tree:"):
		big = Vector2(PropKit.size(t.p, t.v).x, PropKit.size(t.p, t.v).z) * float(t.s)
	return Suits.box(t.at, Vector2.from_angle(PI * 0.5 - deg_to_rad(float(t.yaw))), big, -0.02)


func look_over(words: String) -> void:
	var up := 0
	for g in G.Fills.around:
		up += g.steps.size() + g.floors.filter(func(F): return not R._along(F.poly, [PackedVector2Array(PlotField.service_solid(own(g)))] + ([PackedVector2Array(own(g).own_stand.poly)] if Stands.has(own(g)) else []) + ([g.slab] if g.has("slab") else []))).size()
	say(up == 0, "%s: %d floors that do not lie at their building, or flights of steps" % [words, up])
	var n := 0
	var wrong := {"on a house": 0, "in a building": 0, "in a lane": 0, "before a door": 0, "on a piazza": 0, "by the sea": 0, "at a furniture maker": 0, "off its ground": 0, "in another thing": 0}
	var doors: Array = f.door_steps.doors().filter(func(D): return int(D.upf) == 0)
	var quay: Callable = R.ground._quay_here()
	for g in G.Fills.around:
		for i in g.things.size():
			var t: Dictionary = g.things[i]
			var q := shape(t)
			n += 1
			for h in f.plots.houses:
				if (h.m as Vector2).distance_to(t.at) < 25.0:
					if Suits.meet(q, PackedVector2Array(h.poly)):
						wrong["on a house"] += 1
					if str(h.get("use", "")) == "furniture_maker" and PiazzaShape.edge_dist(PackedVector2Array(h.poly), t.at) < 2.0:
						wrong["at a furniture maker"] += 1
			for s in f.services:
				if (s.at as Vector2).distance_to(t.at) < 40.0:
					if PlotField.whole_building(str(s.kind)) and Suits.meet(q, PackedVector2Array(PlotField.service_solid(s))):
						wrong["in a building"] += 1
					if Towns.has_piazza(str(s.kind)) and Suits.meet(q, PackedVector2Array(Towns.piazza(s.at))):
						wrong["on a piazza"] += 1
					if R.knows(s):
						var F := Stands.frame(s)
						if Suits.meet(q, R.Ground._strip((s.at as Vector2) + F[2] * F[0].y, F[2], 3.0, 0.8)):
							wrong["before a door"] += 1
			for D in doors:
				if (D.at as Vector2).distance_to(t.at) < 5.0 and Suits.meet(q, R.Ground._strip(D.at, D.out, 0.9, float(D.half))):
					wrong["before a door"] += 1
			if float(f.plots.nearest(t.at).dist) < f.plots.half_w:
				wrong["in a lane"] += 1
			if R.Ground.by_the_sea(t.at, G.Fills.cfg.sea, quay):
				wrong["by the sea"] += 1
			var on: bool = g.floors.any(func(F): return absf(float(F.y) - float(t.y)) < 0.01 and Geometry2D.is_point_in_polygon(t.at, F.poly)) or absf(PlotField.height(t.at.x, t.at.y) - float(t.y)) < 0.02
			wrong["off its ground"] += 0 if on else 1
			for j in i:
				if Suits.meet(q, shape(g.things[j])):
					wrong["in another thing"] += 1
	for k in wrong:
		say(wrong[k] == 0, "%s: %d of %d things %s" % [words, wrong[k], n, k])


func run(m_) -> void:
	m = m_
	f = m.field
	G = f.gaps()
	R = G.round
	await frames(12)
	f.finish_steps()
	var mine: Array = f.services.filter(func(s): return R.knows(s))
	say(mine.is_empty() or not G.Fills.around.is_empty(), "straight after loading %d of %d buildings have ground round them" % [G.Fills.around.size(), mine.size()])
	for s in mine:
		var t0 := Time.get_ticks_usec()
		var g = await R._make(s, f.pace.begin("round"))
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		print("Ground: %s, %s, %.0f ms: %d floors, %.0f m2, %d steps, %d m of low wall, things: %s" % [s.kind, "on a terrace" if Stands.has(s) else "level", ms, g.get("floors", []).size(),
			g.get("floors", []).reduce(func(a, F): return a + Suits.size_of(F.poly), 0.0), g.get("steps", []).size(), int(g.get("wall", []).size() * 0.6), str(g.get("things", []).map(func(t): return t.p))])
	look_over("in the town")
	var same: bool = Levelling.stands.size() == f.services.filter(func(s): return Stands.has(s)).size() + G.Fills.made.reduce(func(a, o): return a + o.floors.size(), 0)
	say(same, "the rules' level ground is what it was")
	var t0 := Time.get_ticks_usec()
	R._all_for = 0
	await R.work()
	print("Ground: looked whether anything changed: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	speed()
	await build()
	if QA.arg("out") != "":
		await pictures()
	if QA.has("cost"):
		await cost()
	print("Ground: DONE, %d wrong" % bad)
	m.get_tree().quit()


## What it costs a picture: worked out for the whole town in shares of 3 ms, and what the ghost under the pointer asks.
func speed() -> void:
	R._have = {}
	R._all_for = 0
	var took := []
	var done := [false]
	var t0 := Time.get_ticks_usec()
	f.pace.share(Time.get_ticks_usec() + 3000, func():
		await R.work()
		done[0] = true)
	took.append((Time.get_ticks_usec() - t0) / 1000.0)
	while not done[0] and took.size() < 5000:
		t0 = Time.get_ticks_usec()
		f.pace.share(Time.get_ticks_usec() + 3000)
		took.append((Time.get_ticks_usec() - t0) / 1000.0)
	took.sort()
	print("Ground: worked out in %d shares of 3 ms: half took under %.1f, nine of ten under %.1f, the longest %.1f ms" % [took.size(), took[took.size() / 2], took[took.size() * 9 / 10], took[-1]])
	var a := []
	var b := []
	for L in f.plots.lines:
		for i in range(1, L.pts.size() - 1, 6):
			var p: Vector2 = L.pts[i] + Vector2(3.0, 3.0)
			t0 = Time.get_ticks_usec()
			f._place_spot("store_house", p)
			var t1 := Time.get_ticks_usec()
			f.place_spot("store_house", p)
			a.append((t1 - t0) / 1000.0)
			b.append((Time.get_ticks_usec() - t1) / 1000.0)
	a.sort()
	b.sort()
	if not a.is_empty():
		print("Ground: the spot under the pointer: before half under %.2f, longest %.2f ms; now %.2f and %.2f" % [a[a.size() / 2], a[-1], b[b.size() / 2], b[-1]])


## Set down by hand: snug, with ground round it, and what stands there gives way.
func build() -> void:
	for t in Towns.books:
		for k in ["stone", "wood"]:
			Towns.book(int(t)).stock[k] = 900
		Towns.book(int(t)).purse = 50000
	for kind in ["store_house", "chapel", "small_mule_stable"]:
		var spot := Vector2.INF
		f.place_turn = 0
		var slid := 0
		var whys := {}
		var asked := 0
		for L in f.plots.lines:
			for i in range(1, L.pts.size() - 1, 3):
				for sd: float in [-1.0, 1.0]:
					var p: Vector2 = L.pts[i] + ((L.pts[i + 1] - L.pts[i - 1]) as Vector2).normalized().orthogonal() * 5.5 * sd
					if slid >= 3 or float(f.plots.nearest(p).dist) > 6.0 or Island.coast(p.x, p.y) < 14.0:
						continue
					var q: Vector2 = f.place_spot(kind, p)
					var no: String = f.place_service(kind, q, true, true)
					if no != "":
						whys[no.left(60)] = int(whys.get(no.left(60), 0)) + 1
					else:
						asked += 1
						if q.distance_to(f._place_spot(kind, p)) > 0.2:
							slid += 1
							spot = p
						elif spot == Vector2.INF:
							spot = p
		if spot == Vector2.INF:
			print("Ground: no room for a %s at a lane: %s" % [kind, str(whys)])
			continue
		var q: Vector2 = f.place_spot(kind, spot)
		var t0 := Time.get_ticks_usec()
		var why: String = f.place_service(kind, q, true)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		f.finish_steps()
		await frames(3)
		f.finish_steps()
		var s: Dictionary = f.services[-1]
		var got: Array = G.Fills.around.filter(func(g): return (g.at as Vector2).distance_to(s.at) < 0.1)
		say(why == "" and str(s.kind) == kind, "%s placed (%s), %.0f ms, %d of %d spots slid against a neighbour" % [kind, why, ms, slid, asked])
		var wet: bool = got.is_empty() and R.Ground.by_the_sea(s.at, G.Fills.cfg.sea, Callable(), 6.0)
		print("Ground: it stands %.0f m from the coast, %.1f m from a lane, y %.1f" % [Island.coast(s.at.x, s.at.y), float(f.plots.nearest(s.at).dist), s.y])
		say(not got.is_empty() or wet, "it has ground: %s" % ("" if got.is_empty() else str(got[0].things.map(func(t): return t.p))))
	look_over("after building")
	for g in G.Fills.around.duplicate():                          # something is built on it
		if g.things.is_empty():
			continue
		for k in 240:
			var p: Vector2 = (g.at as Vector2) + Vector2.from_angle(TAU * (k % 24) / 24.0) * (5.0 + k / 24 * 0.6)
			var own := PackedVector2Array(PlotField.service_keep("cistern", p))
			if not g.floors.any(func(E): return R.Ground.over([E], own)) or f.place_service("cistern", p, true, true) != "":
				continue
			f.place_service("cistern", p, true)
			f.finish_steps()
			var box := PackedVector2Array(PlotField.service_solid(f.services[-1]))
			say(not G.Fills.around.any(func(o): return o.floors.any(func(E): return R.Ground.over([E], box))), "a cistern built on it: the paving makes room")
			look_over("after the cistern")
			return
	print("Ground: no paving with room for a cistern on it")


func see(s: Dictionary, d: float, pitch: float) -> void:
	var F := Stands.frame(s)
	var side: Vector2 = F[2]
	var best := [-99.0, 0.0]
	var mid := Vector3(s.at.x, float(s.y) + 1.0, s.at.y)
	for k in 24:
		QA.look(m, mid, k * 15.0, pitch, d)
		m.cam.force_update_transform()
		var seen := 0.0
		for g in G.Fills.around:
			if (g.at as Vector2).distance_to(s.at) < 0.1:
				for t in g.things:
					seen += 0.0 if f.house_between(Vector3(t.at.x, float(t.y) + 0.4, t.at.y)) else 1.0
				for E in g.floors:
					var c := Quay.box_of(E.poly).get_center()
					seen += 0.0 if f.house_between(Vector3(c.x, float(E.y) + 0.1, c.y)) else 0.6
		var to := Vector2(m.cam.global_position.x, m.cam.global_position.z) - (s.at as Vector2)
		seen += 0.8 * to.normalized().dot(side) + 0.5 * absf(to.normalized().dot(side.orthogonal()))
		for a: float in [3.0, 6.0, 10.0]:                          # (no roof before the lens)
			var e: Vector3 = m.cam.global_position.lerp(mid, a / d)
			for h in f.plots.houses:
				if (h.m as Vector2).distance_to(Vector2(e.x, e.z)) < 14.0 and Geometry2D.is_point_in_polygon(Vector2(e.x, e.z), PackedVector2Array(h.poly)) and e.y < PlotField.height(h.m.x, h.m.y) + 13.0:
					seen -= 3.0
		if seen > best[0]:
			best = [seen, k * 15.0]
	QA.look(m, mid, best[1], pitch, d)


func pictures() -> void:
	var out := QA.arg("out")
	QA.prep(m, 14.0)
	if m.get_node_or_null("IslandMarks"):
		m.get_node("IslandMarks").visible = false
	var n := {}
	var list: Array = f.services.filter(func(s): return R.knows(s))
	list.sort_custom(func(a, b): return worth(a) > worth(b))
	var shots := []
	for s in list:
		n[s.kind] = int(n.get(s.kind, 0)) + 1
		if n[s.kind] > int(QA.arg("each", "2")):
			continue
		for v in [["far", 45.0, -42.0], ["near", 21.0, -38.0]]:
			see(s, v[1], v[2])
			shots.append([{"target": m.cam.target, "yaw": rad_to_deg(m.cam.yaw), "pitch": rad_to_deg(m.cam.pitch), "dist": m.cam.dist}, "%s-%d-%s" % [s.kind, n[s.kind], v[0]], s, v])
	if QA.arg("views") != "":                                   # (the same views as another time: name -> [x, y, z, yaw, pitch, distance])
		shots = []
		var V: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(QA.arg("views")))
		for k in V:
			shots.append([{"target": Vector3(V[k][0], V[k][1], V[k][2]), "yaw": V[k][3], "pitch": V[k][4], "dist": V[k][5]}, k])
	for turn in ["", "-was"]:
		R.off = turn != ""
		R._all_for = 0
		f.refresh(false)
		f.finish_steps()
		for h in shots:
			m.cam.set_view(h[0])
			await QA.snap(m, "%s/%s%s.jpg" % [out, h[1], turn])
			print("Ground: a picture %s%s" % [h[1], turn])
	R.off = false
	R._all_for = 0
	f.refresh(false)
	f.finish_steps()


func worth(s: Dictionary) -> float:
	for g in G.Fills.around:
		if (g.at as Vector2).distance_to(s.at) < 0.1:
			return g.things.size() + 0.05 * g.floors.reduce(func(a, F): return a + Suits.size_of(F.poly), 0.0)
	return 0.0


func cost() -> void:
	QA.prep(m, 14.0)
	var rid: RID = m.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var list: Array = f.services.filter(func(s): return R.knows(s))
	list.sort_custom(func(a, b): return worth(a) > worth(b))
	for v in [["his usual height", 45.0], ["close by", 18.0], ["far", 120.0]]:
		QA.look(m, Vector3(list[0].at.x, float(list[0].y), list[0].at.y), 150.0, -40.0, v[1])
		await frames(6)
		var got := {true: [], false: []}
		var info := {}
		for t in 2:
			var on := t % 2 == 0
			G.view._root.visible = on
			await frames(3)
			for i in 4:
				await m.get_tree().process_frame
				got[on].append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.viewport_get_measured_render_time_gpu(rid))
			info[on] = RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		for on in got:
			got[on].sort()
		print("Ground: ms a picture, %s: with %.1f, without %.1f; draw calls %d and %d" % [v[0], got[true][2], got[false][2], info[true], info[false]])
