extends RefCounted
const QA := preload("res://tests/qa/qa.gd")

## LOOK2: the ground shows use. Lines begin with "Use".
##   --play --plotdraw --askplots --qa=res://tests/qa/ground_use.gd --qasave=late        (without a window; about a minute)
##   --out=<dir>  pictures as well (PC renderer), each place with --rounds=3,2 (-r3 now, -r2 the second round, -r1 the first, -r0 the oldest): from Adam's usual height (-far) and close by (-near). --spots=4 --hour=14
##   --cost       how long a picture takes with it and with the second round, taking turns (--against=0: with the oldest) (--turns=6, --height=usual: only that one)
## Checked: no plant stands on a lane, on a piazza, in a house, on a dug yard or on the beach; a change somewhere works out only the ground round it, and comes to the same map as all of it anew.
var m
var f
var cover
var bad := 0


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Use %s: %s" % ["ok   " if ok else "WRONG", words])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func set_to(yes: bool) -> void:
	StoneRun.set_on("use", yes)
	m._stone_switched("use")


## 0 the oldest ground (v1.508), 1 the first round (v1.512), 2 the second (v1.523), 3 the third (LOOK23C: tufts and islands of grass)
var _own := []
func set_round(n: int) -> void:
	var T: Dictionary = cover.use.C.two
	if _own.is_empty():
		_own = [float(T.isles.much), float(T.tufts.share)]
	T.isles.much = _own[0] if n > 2 else 0.0
	T.tufts.share = _own[1] if n > 2 else 0.0
	for isle in cover._isle_kept:
		cover._isle_kept[isle][0] = -1                       # (its plants stand by the painted ground)
	StoneRun.set_on("use2", n != 1)
	set_to(n > 0)


func plants() -> Dictionary:
	var by := {"all": 0, "on a lane": 0, "in a house": 0, "on a piazza": 0, "in a yard": 0, "on the beach": 0, "before a door": 0, "tris": 0, "nodes": 0}
	for isle in cover._isle_kept:
		var kept: Array = cover._isle_kept[isle][1]
		for i in kept[0].size():
			var mm: MultiMesh = (kept[0][i] as MultiMeshInstance3D).multimesh
			by.nodes += 1
			by.tris += mm.mesh.get_faces().size() / 3 * mm.instance_count
			for p: Vector2 in kept[2][i]:
				by.all += 1
				if cover.wear_at(p) <= 0.0 and cover.use.at(p) <= 0.0:
					continue
				by["on a lane"] += 1 if f.plots.lane_at(p) != 0 else 0
				by["in a yard"] += 1 if f.cut_at(p) else 0
				by["on the beach"] += 1 if PlotField.height(p.x, p.y) < 1.0 else 0
				for h in f.plots.houses:
					if (h.m as Vector2).distance_squared_to(p) < 400.0:
						by["in a house"] += 1 if Geometry2D.is_point_in_polygon(p, PackedVector2Array(h.poly)) else 0
						by["before a door"] += 1 if StoneRun.on("use") and ((h.m as Vector2) - (h.back as Vector2) * 0.8).distance_to(p) < 0.7 else 0
				for s in f.services:
					by["on a piazza"] += 1 if Towns.has_piazza(str(s.kind)) and Towns.on_piazza(s.at, p) else 0
	return by


func run(m_) -> void:
	m = m_
	f = m.field
	cover = f.cover if "cover" in f else m.get_node("GroundCover")
	await frames(12)
	f.finish_steps()
	print("Use: worked out for the whole sea at the start: %.1f ms, %d squares, %d things" % [cover.use_ms, cover.use_squares, cover.use._have.size()])
	var kinds := {}
	for s in f.services:
		kinds[str(s.kind)] = int(kinds.get(str(s.kind), 0)) + 1
	print("Use: what stands there: %s; %d houses" % [kinds, f.plots.houses.size()])
	var way: Array = cover.use._have.keys().filter(func(s): return s[0] == 2)
	print("Use: %d pieces of track, %.0f m in all; laid, no way found: %s" % [way.size(), way.reduce(func(n, s): return n + (s[1] as Vector2).distance_to(s[2]), 0.0), cover.use_ways])
	for k in cover.use._ways:
		var l: PackedVector2Array = cover.use._ways[k][1]
		say(l.is_empty() or cover.use._among(f, l, f.plots.houses.map(func(h): return [h.m, PackedVector2Array(h.poly), Rect2(h.m, Vector2.ZERO).grow(20.0)]) + f.services.filter(func(s): return PlotField.whole_building(str(s.kind))).map(func(s): return [s.at, PackedVector2Array(PlotField.service_solid(s)), Rect2(s.at, Vector2.ZERO).grow(20.0)]), 8.0), "a way stays within 8 m of the town's things")
		print("Use: a way of %.0f m: %s" % [(k[0] as Vector2).distance_to(k[1]), "found" if not l.is_empty() else "none (%s)" % ("an end is on steep ground, beach, yard or vines" if cover.use._hard_going(f, PackedVector2Array([k[0]]), 1.0) or cover.use._hard_going(f, PackedVector2Array([k[1]]), 1.0) else "all bows blocked")])
	var now := plants()
	for k in ["on a lane", "in a house", "on a piazza", "in a yard", "on the beach", "before a door"]:
		say(now[k] == 0, "%d of %d plants %s" % [now[k], now.all, k])
	var t0 := Time.get_ticks_usec()
	cover.use.work()
	print("Use: nothing changed: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	set_to(false)
	var was := plants()
	print("Use: plants %d before, %d now; their triangles if all were seen close by %d before, %d now; nodes %d before, %d now" % [was.all, now.all, was.tris, now.tris, was.nodes, now.nodes])
	set_to(true)
	tufts()
	alone()
	if QA.arg("out") != "":
		await pictures()
	if QA.has("cost"):
		await cost()
	print("Use: DONE, %d wrong" % bad)
	m.get_tree().quit()


## LOOK23C: the low tufts beside worn earth round every building: how many, how long they take to find, and none on a lane, a piazza, a yard, before a door or by the sea.
func tufts() -> void:
	var g: HillGrass = m.hill_grass
	var seen := {}
	var bad_ones := {"on a lane": 0, "in a house": 0, "on a piazza": 0, "in a yard": 0, "by the sea": 0, "before a door": 0}
	var all := 0
	var most := 0
	var t := [0, 0]
	var T: Dictionary = cover.use.C.two.tufts
	var own: float = T.share
	for h in f.plots.houses + f.services:
		var c: Vector2 = h.get("m", h.get("at"))
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var k := Vector2i((c / 8.0).floor()) + Vector2i(dx, dz)
				if seen.has(k):
					continue
				seen[k] = true
				for n in [0.0, own]:                              # without them and with them, taking turns
					T.share = n
					var t0 := Time.get_ticks_usec()
					g._lay([0.0, k])
					t[0 if n == 0.0 else 1] += Time.get_ticks_usec() - t0
				var got: Array = g._squares[k].get("tufts", [])
				all += got.size()
				most = maxi(most, got.size())
				for x: Vector3 in got:
					var p := Vector2(x.x, x.z)
					bad_ones["on a lane"] += 1 if f.plots.lane_at(p) != 0 else 0
					bad_ones["in a yard"] += 1 if f.cut_at(p) else 0
					bad_ones["by the sea"] += 1 if x.y < 2.0 else 0
					for o in f.plots.houses:
						if (o.m as Vector2).distance_squared_to(p) < 400.0:
							bad_ones["in a house"] += 1 if Geometry2D.is_point_in_polygon(p, PackedVector2Array(o.poly)) else 0
							bad_ones["before a door"] += 1 if ((o.m as Vector2) - (o.back as Vector2) * 0.8).distance_to(p) < 0.9 else 0
					for s in f.services:
						bad_ones["on a piazza"] += 1 if Towns.has_piazza(str(s.kind)) and Towns.on_piazza(s.at, p) else 0
	print("Use: %d tufts in %d squares of 8 m, at most %d in one, a square takes %.2f ms without them and %.2f with" % [all, seen.size(), most, t[0] / 1000.0 / seen.size(), t[1] / 1000.0 / seen.size()])
	for k in bad_ones:
		say(bad_ones[k] == 0, "%d of %d tufts %s" % [bad_ones[k], all, k])


## A house's place goes and comes back: only the ground round it, and the same map as from nothing.
func alone() -> void:
	var h: Dictionary = f.plots.houses.pop_back()
	cover.use.work()
	print("Use: one house less: %.1f ms, %d squares" % [cover.use_ms, cover.use_squares])
	f.plots.houses.append(h)
	cover.use.work()
	print("Use: one house more: %.1f ms, %d squares" % [cover.use_ms, cover.use_squares])
	var a: PackedByteArray = cover.use.map.duplicate()
	cover.use._size = Vector2i.ZERO
	cover.use._have = {}
	cover.use.map = PackedByteArray()
	cover.use.work()
	var off := 0
	for i in a.size():
		off += 0 if absi(a[i] - cover.use.map[i]) <= 1 else 1
	say(off == 0, "%d squares differ from the map made from nothing" % off)
	cover.use._size = Vector2i.ZERO
	cover.use._have = {}
	cover.use.map = PackedByteArray()
	in_shares("all of it")
	for turn in 3:
		for n in [1, 2]:                                      # one house gone, with the first round and with the second, taking turns
			StoneRun.set_on("use2", n == 2)
			cover.use.work()
			h = f.plots.houses.pop_back()
			in_shares("one house less, round %d," % n)
			f.plots.houses.append(h)
			cover.use.work()


## In shares of 3 ms, as after a click.
func in_shares(what: String) -> void:
	var took := []
	var done := [false]
	var t0 := Time.get_ticks_usec()
	f.pace.share(t0 + 3000, func():
		await cover.use.work()
		done[0] = true)
	took.append((Time.get_ticks_usec() - t0) / 1000.0)
	while not done[0]:
		t0 = Time.get_ticks_usec()
		f.pace.share(t0 + 3000)
		took.append((Time.get_ticks_usec() - t0) / 1000.0)
	print("Use: %s in %d shares of 3 ms, the longest %.1f ms: %s" % [what, took.size(), took.max(), took])


## Where most open ground among houses is used, apart from each other: [middle, side to look from].
func places(n: int) -> Array:
	var all := []
	for h in f.plots.houses + f.services.filter(func(s): return PlotField.whole_building(str(s.kind)) or Towns.has_piazza(str(s.kind))):
		var p: Vector2 = h.get("m", h.get("at"))
		if PlotField.height(p.x, p.y) < 2.2:
			continue
		var sum := 0.0
		for k in 160:
			var q := p + Vector2.from_angle(k * 2.4) * sqrt(k) * 1.6
			if f.plots.lane_at(q) == 0 and not f.cut_at(q) and PlotField.height(q.x, q.y) > 2.0 and cover.wear_at(q) < 0.95 and cover.use.at(q) > 0.25:
				sum += 1.0
		all.append([sum, p])
	all.sort_custom(func(a, b): return a[0] > b[0])
	var out := []
	for a in all:
		if out.size() < n and not out.any(func(o): return (o as Vector2).distance_to(a[1]) < 22.0):
			out.append(a[1])
	return out


## Look at it from the side where most of what has changed is seen. How much that is.
func see(p: Vector2, d: float, pitch: float) -> float:
	var mid := Vector3(p.x, PlotField.height(p.x, p.y), p.y)
	var spots := []
	for i in 90:
		var q := p + Vector2.from_angle(i * 2.4) * sqrt(i) * d * 0.04
		if f.plots.lane_at(q) == 0 and not f.cut_at(q) and PlotField.height(q.x, q.y) > 1.8 and (cover.wear_at(q) < 0.98):
			spots.append([Vector3(q.x, PlotField.height(q.x, q.y) + 0.2, q.y), 0.15 + absf(cover.use.bare_at(q) - smoothstep(0.38, 0.62, cover.wear_at(q) * 1.25))])
	var best := [-1.0, 0.0]
	for k in 24:
		QA.look(m, mid, k * 15.0, pitch, d)
		m.cam.force_update_transform()
		var eye: Vector3 = m.cam.global_position
		var seen := 0.0
		for q in spots:
			if not f.house_between(q[0]) and not f.services.any(func(s): return PlotField.whole_building(str(s.kind)) and (s.at as Vector2).distance_to(p) < d and Geometry2D.segment_intersects_segment(Vector2(eye.x, eye.z), Vector2(q[0].x, q[0].z), PlotField.service_solid(s)[0], PlotField.service_solid(s)[2]) != null):
				seen += q[1]
		if seen > best[0]:
			best = [seen, k * 15.0]
	QA.look(m, mid, best[1], pitch, d)
	return best[0]


func pictures() -> void:
	var out := QA.arg("out")
	QA.prep(m, float(QA.arg("hour", "11")))
	if m.get_node_or_null("IslandMarks"):
		m.get_node("IslandMarks").visible = false
	var shots := []
	var n := 0
	var by := places(14).map(func(p): return [see(p, 20.0, -36.0) + see(p, 55.0, -44.0), p])
	by.sort_custom(func(a, b): return a[0] > b[0])
	var at: Array = by.slice(0, int(QA.arg("spots", "4"))).map(func(b): return b[1])
	var ways: Array = cover.use._ways.values().map(func(w): return w[1]).filter(func(l): return l.size() > 2)      # and the two longest tracks
	ways.sort_custom(func(a, b): return a[0].distance_to(a[-1]) > b[0].distance_to(b[-1]))
	for l in ways.slice(0, 2):
		at.append(l[l.size() / 2])
	for p in at:
		n += 1
		for v in [["far", 55.0, -44.0], ["near", 20.0, -36.0]]:
			see(p, v[1], v[2])
			shots.append([{"target": m.cam.target, "yaw": rad_to_deg(m.cam.yaw), "pitch": rad_to_deg(m.cam.pitch), "dist": m.cam.dist}, "%d-%s" % [n, v[0]]])
	for r in QA.arg("rounds", "3,2").split(","):
		var turn := "-r" + r
		set_round(int(r))
		for h in shots:
			m.cam.set_view(h[0])
			await QA.snap(m, "%s/%s%s.jpg" % [out, h[1], turn])
			var rid: RID = m.get_viewport().get_viewport_rid()
			print("Use: a picture %s%s: %d triangles, %d draw calls" % [h[1], turn, RenderingServer.viewport_get_render_info(rid, 0, 1) + RenderingServer.viewport_get_render_info(rid, 1, 1), RenderingServer.viewport_get_render_info(rid, 0, 2) + RenderingServer.viewport_get_render_info(rid, 1, 2)])
	set_round(3)


func cost() -> void:
	QA.prep(m, 11.0)
	var rid: RID = m.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var p: Vector2 = places(1)[0]
	for v in [["his usual height", 55.0, -44.0], ["close by", 20.0, -34.0], ["the ground only", 9.0, -80.0]]:
		if not str(v[0]).contains(QA.arg("height", "")):
			continue
		see(p, v[1], v[2])
		var got := {true: [], false: []}
		for t in int(QA.arg("turns", "6")):
			set_round(3 if t % 2 == 0 else int(QA.arg("against", "2")))
			m.get_viewport().disable_3d = true                  # the grass is laid again meanwhile, without a picture
			await frames(90)
			m.get_viewport().disable_3d = false
			await frames(3)
			for i in 6:
				await m.get_tree().process_frame
				got[t % 2 == 0].append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		for k in got:
			got[k].sort()
		var a: Array = got[true]
		var b: Array = got[false]
		print("Use: drawing a picture, %s: new %.1f ms (best quarter %.1f), old %.1f ms (%.1f)" % [v[0], a[a.size() / 2], a[a.size() / 4], b[b.size() / 2], b[b.size() / 4]])
	set_round(3)
