extends RefCounted
## FS1 (28 Dec 2026): the ground round a placed building. What lies between it and a lane, a house, a quay or a piazza near by is levelled and paved (or trodden earth), and things
## that suit the building stand there and on its own terrace (N26). Numbers: data/place_ground.json.
##
## No second system: what stands near is gathered, cut into floors and levelled by scripts/gap_ground.gd, the things find their places by scripts/suits.gd, and all of it is drawn with
## the filled gaps by scripts/gap_view.gd (Fills.around: the same make as a filled gap, without a price).
##
## For looks only. No rule of the game asks here: not where one may build, not the ground's height, not the ways. It is never saved: it is worked out from the town, a building at a time
## and only where something near it has changed. So it makes room by itself for whatever is built later, and the buildings of a loaded town have theirs too.
## Used by preload, without a class_name.

const Fills := preload("res://scripts/gap_fills.gd")
const Ground := preload("res://scripts/gap_ground.gd")

static var cfg := {}

var f: PlotField
var ground: Ground
var _have := {}                             # building -> [what it was worked out from, the ground round it (or {})]
var _all_for := 0
var _flat := []                             # for who walks there: [the box, the outline, its height]
var _steps := []


static func ready() -> void:
	if not cfg.is_empty():
		return
	Fills.ready()
	Suits.ready()
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/place_ground.json"))
	for k in cfg.kinds:
		Fills.looks["round:" + k] = cfg.kinds[k]
		for W: Dictionary in cfg.kinds[k].things:
			W["tries"] = int(cfg.tries)


func _init(field: PlotField) -> void:
	f = field
	ready()
	var C: Dictionary = Fills.cfg.duplicate(true)
	(C.find as Dictionary).merge(cfg.find, true)
	(C.ground as Dictionary).merge(cfg.ground, true)
	ground = Ground.new(field, C)


## Does this one get its ground? (Not on a quay: that is paved already, and too near to the water.)
static var off := false                      # (for a picture of the town as it was before)
static func knows(s: Dictionary) -> bool:
	return not off and (cfg.kinds as Dictionary).has(str(s.kind)) and not s.has("on_quay") and not s.has("over_water") and not s.has("site") and not s.has("dir") and not s.has("own_plot")      # (YARD1: that has its ground)


# ------------------------------------------------------------------ keeping it up to date

## A step of the redraw, before anything is drawn: a little in each picture.
func work() -> void:
	if not PlotField.hill or PlotField.land != "island":
		return
	var all := hash([f._standing_no, f._lane_ys_key, Terraces.version, Ramps.version, preload("res://scripts/step_works.gd").version, Fills.version, f.plots.houses.size(), Play.fixed.size(), f.plots.half_w,
		f.services.map(func(s): return [s.kind, s.at, s.get("face", 0), s.get("turn", 0), s.has("site"), s.get("pad_y", 0), s.get("piazza_r", 0)])])
	if all == _all_for:
		return
	var me := f.pace.begin("round")
	var still := {}
	var new := false
	for s in f.services.duplicate():
		if not knows(s):
			continue
		if f.pace.over() and await f.pace.gone("round", me):
			return
		var id := hash([s.kind, s.at])
		still[id] = true
		var key := _key(s)
		if _have.has(id) and _have[id][0] == key:
			continue
		var m = await _make(s, me)
		if m == null:                                           # (the town has changed again: the next redraw does it)
			return
		_have[id] = [key, m]
		new = true
	for id in _have.keys():
		if not still.has(id):
			_have.erase(id)
			new = true
	_all_for = all
	if new or Fills.around.size() != _have.values().filter(func(e): return not e[1].is_empty()).size():
		_known()


## At the end of a redraw: a house drawn just now (all of them, after loading) has its doors and outside stairs known only from here on. Where the ground round a building lies under
## one of these it is worked out once more (`due`: PlotField._process then has it drawn).
var due := false
var _doors_seen := 0
func after() -> void:
	if Fills.around.is_empty():
		return
	var key := hash([f._standing_no, f.door_steps.list.size(), f.house_nodes.size()])
	if key == _doors_seen:
		return
	_doors_seen = key
	ground._doors_for = -1
	ground.know_doors()
	var there := []
	for D: Array in ground._doors:
		var a: Vector2 = D[1] * float(D[3])
		there.append(PackedVector2Array([D[0] - a, D[0] + a, D[0] + a + D[2] * 0.9, D[0] - a + D[2] * 0.9]))
	for q in f.door_steps.outlines():
		if q.size() > 2:
			there.append(PackedVector2Array(q))
	for id in _have:
		var m: Dictionary = _have[id][1]
		if m.is_empty():
			continue
		for q: PackedVector2Array in there:
			if q[0].distance_squared_to(m.at) < 625.0 and (Ground.over(m.floors, q) or m.things.any(func(t): return Geometry2D.is_point_in_polygon(t.at, q))):
				_have[id][0] = 0
				due = true
				break
	if due:
		_all_for = 0


## A gap was filled just now: what stands where its floor is goes at once; the paving follows with the next redraw.
func make_room() -> void:
	for m in Fills.around:
		m.things = m.things.filter(func(t): return Fills.at(t.at).is_empty())


func _known() -> void:
	Fills.around = _have.values().filter(func(e): return not e[1].is_empty()).map(func(e): return e[1])
	_flat = []
	_steps = []
	for m in Fills.around:
		for F in m.floors:
			_flat.append([Quay.box_of(F.poly), F.poly, float(F.y)])
		for s in m.steps:
			_steps.append(s)


## All that the ground round one building hangs on.
func _key(s: Dictionary) -> int:
	var at: Vector2 = s.at
	var far := float(cfg.find.half) + 4.0
	var box := Rect2(at, Vector2.ZERO).grow(far)
	var K := [Terraces.version, Ramps.version, f.stairs().ground().filter(func(q): return q.size() > 0 and box.has_point(q[0]))]
	for h in f.plots.houses:
		if (h.m as Vector2).distance_squared_to(at) < far * far:
			K.append([h.poly, h.get("use", "")])
	for h in Play.fixed.values():
		if h.has("poly") and (h.poly[0] as Vector2).distance_squared_to(at) < far * far:
			K.append(h.poly)
	for y in f.yards:
		if (y.poly[0] as Vector2).distance_squared_to(at) < far * far:
			K.append(y.poly)
	for o in f.services:
		if (o.at as Vector2).distance_to(at) < far + maxf(20.0, float(o.get("far", 0.0))):
			K.append([o.kind, o.at, o.get("face", 0), o.get("turn", 0), o.get("own_stand", 0), o.get("pad_y", 0), o.get("piazza_r", 0), o.get("piazza_poly", 0), o.get("poly", 0)])
	for i in f.plots.lines.size():
		if i < f.plots._boxes.size() and box.intersects(f.plots._boxes[i]) or f.plots._boxes.size() != f.plots.lines.size():
			K.append([f.plots.lines[i].pts, f.lane_ys[i] if i < f.lane_ys.size() else 0])
	for m in Fills.made:
		if (m.at as Vector2).distance_squared_to(at) < far * far * 2.0:
			K.append(m.floors)
	return hash(K)


# ------------------------------------------------------------------ the ground round one building

## What it is made of (as in scripts/gap_fills.gd), {} = nothing to be done, null = not wanted any more.
func _make(s: Dictionary, me: int):
	var K: Dictionary = cfg.kinds[s.kind]
	var N: Dictionary = cfg.find
	var at: Vector2 = s.at
	ground.forget()
	ground._w = {"mid": at, "stage": 0}
	while int(ground._w.stage) < 3:
		ground._gather()
		ground._w.stage += 1
		if f.pace.over() and await f.pace.gone("round", me):
			return null
	var B := PackedVector2Array()                               # the building, with its terrace
	var keep := []                                              # what stays free
	var solid := []                                              # everybody else's
	var near := []                                               # what it is joined to
	for e: Array in ground._w.solid:
		if e[3] is Dictionary and is_same(e[3], s):
			if e[2] == 2 and B.is_empty():
				B = e[1]
			else:
				keep.append(e[1])
			continue
		solid.append(e)
		if e[3] is String:                                       # (an empty plot or a field's wall: open country, as far as the paving goes)
			continue
		if e[2] in [1, 2] or e[3] is Dictionary and str(e[3].kind) == "quay":
			near.append(e[1])
	if B.is_empty():
		return {}
	var top := float(s.own_stand.y) if Stands.has(s) else -INF    # (how high the ground is it stands on, where that has an edge)
	var S: Dictionary = Households.cfg.services[s.kind]
	var slab := not Stands.has(s) and (s.has("base_low") or bool(S.get("terrace", false)) and float(s.get("y", 0.0)) - float(s.get("low", s.get("y", 0.0))) > 1.0)
	if slab:                                                    # (a church on a slope: the plain terrace of G7 under it is wider than the church)
		B = Geometry2D.offset_polygon(B, float(S.get("base_margin", 1.2)) * 0.5, Geometry2D.JOIN_MITER)[0]
		top = float(s.y) - 0.08
	ground._w.solid = solid + [[Quay.box_of(B), B, 2, s]]
	ground._w["close"] = ground._w.solid
	var R := _between(B, near, float(K.apron))
	if f.pace.over() and await f.pace.gone("round", me):
		return null
	for e: Array in ground._w.solid:
		var next := []
		for q: PackedVector2Array in R:
			next.append_array(Ground._less(q, e[1]) if Quay.box_of(q).intersects(e[0]) else [q])
		R = next
	var bits := []
	var thin := float(N.thin) * 0.5
	for q: PackedVector2Array in R:
		for a in Geometry2D.offset_polygon(q, -thin, Geometry2D.JOIN_MITER):
			for b in Geometry2D.offset_polygon(a, thin, Geometry2D.JOIN_MITER):
				if Suits.size_of(b) >= float(N.least):
					bits.append(b)
	var m := {"fill": "round:" + str(s.kind), "round": true, "at": at, "floors": [], "steps": [], "open": [], "rows": [], "things": [], "seed": hash([snappedf(at.x, 0.1), snappedf(at.y, 0.1), s.kind])}
	if slab:
		m["slab"] = B
		m["base"] = [{"poly": B, "y": top + 0.004}]               # (paved like the rest: it was a bare pale slab)
	var walls := []
	var free := keep.duplicate()
	for b: PackedVector2Array in bits:
		if f.pace.over() and await f.pace.gone("round", me):
			return null
		var dry = await _dry(b, me)
		if dry == null:
			return null
		for q: PackedVector2Array in dry:
			q = Ground._plain(q, 0.04)
			if q.size() < 3 or Suits.size_of(q) < float(N.least) or Geometry2D.triangulate_polygon(q).is_empty():
				continue
			var g := {"at": at, "poly": q, "area": Suits.size_of(q), "why": "", "todo": 4}
			ground.plan(g)
			if g.why != "" or g.floors.size() > int(cfg.floors_most) or g.floors.any(func(F): return Geometry2D.triangulate_polygon(F.poly).is_empty()):
				continue
			_calm(g, B, near, top, K.has("wall"))
			for w in g.walls:
				if _leans(w, g.floors[w[3]], B, top):
					walls.append([w[0], w[1], w[2], int(w[3]) + m.floors.size()])
			m.floors.append_array(g.floors.map(func(F): return {"poly": F.poly, "y": F.y}))
			m.steps.append_array(g.steps)
			free.append_array(g.keep)
	if f.pace.over() and await f.pace.gone("round", me):
		return null
	free.append_array(_before(s, K))
	var stands: Array = m.floors.duplicate()
	if Stands.has(s) and _all_dry(s.own_stand.poly):              # its own terrace is there already: things stand on it too
		var F := Stands.frame(s)
		var ring := Stands._ring(at, F, [0.02, 0.02, 0.02, 0.02])
		free.append(Stands._ring(at, F, [0.0, 0.0, 0.0, 0.0]))
		for k in 4:
			var o: Vector2 = [F[2], F[1], -F[2], -F[1]][k]
			walls.append([ring[k], ring[(k + 1) % 4], o, stands.size()])
		stands.append({"poly": PackedVector2Array(s.own_stand.poly), "y": float(s.own_stand.y)})
	if stands.is_empty():
		return m if slab else {}
	m.things = Suits.stand(stands, walls, free, K.things, Suits.round_about(f, at), int(m.seed))
	if K.has("wall"):
		_low_wall(m, free)
	return m


## The outlines of what lies between the building and each of its neighbours, and along its own walls as far as they are near one.
static func _between(B: PackedVector2Array, near: Array, apron: float) -> Array:
	var N: Dictionary = cfg.find
	var r := float(N.close)
	var box := Quay.box_of(B)
	var wide := box.grow(r * 2.0 + float(N.reach) + 2.0)
	var frame := PackedVector2Array([wide.position, Vector2(wide.end.x, wide.position.y), wide.end, Vector2(wide.position.x, wide.end.y)])
	var out := []
	var B_r := Geometry2D.offset_polygon(B, r, Geometry2D.JOIN_ROUND)[0]
	var B_far := Geometry2D.offset_polygon(B, float(N.reach), Geometry2D.JOIN_ROUND)[0]
	var B_apron := Geometry2D.offset_polygon(B, apron, Geometry2D.JOIN_MITER)[0]
	for n: PackedVector2Array in near:
		if not wide.intersects(Quay.box_of(n)):
			continue
		for o in Geometry2D.intersect_polygons(n, frame):
			if Geometry2D.intersect_polygons(o, B_far).is_empty() and Geometry2D.intersect_polygons(o, B_r).is_empty():
				continue
			var grown := Geometry2D.offset_polygon(o, r, Geometry2D.JOIN_ROUND)
			if not grown.is_empty() and not Geometry2D.intersect_polygons(grown[0], B_r).is_empty():
				for q in Geometry2D.merge_polygons(B_r, grown[0]):                    # (both grown until they meet, then taken in again: what was between them stays filled)
					if Geometry2D.is_polygon_clockwise(q):
						continue
					for c in Geometry2D.offset_polygon(q, -r, Geometry2D.JOIN_ROUND):
						for e in Geometry2D.intersect_polygons(c, B_far):
							_join(out, e)
			for a in Geometry2D.offset_polygon(o, float(N.beside), Geometry2D.JOIN_ROUND):
				for e in Geometry2D.intersect_polygons(a, B_apron):
					_join(out, e)
	return out


## One more outline to those that lie there: what overlaps becomes one.
static func _join(to: Array, q: PackedVector2Array) -> void:
	if Geometry2D.is_polygon_clockwise(q):
		return
	var i := 0
	while i < to.size():
		if not Geometry2D.intersect_polygons(to[i], q).is_empty():
			var both := Geometry2D.merge_polygons(to[i], q).filter(func(p): return not Geometry2D.is_polygon_clockwise(p))
			if both.size() == 1:
				q = both[0]
				to.remove_at(i)
				i = 0
				continue
		i += 1
	to.append(q)


## Rather less than too much: of what was planned for one piece only level aprons stay. Each lies against the building and against what it is joined to; one that stands on walls (or gets
## the low wall round it) is nowhere narrower than `wide`, and no higher or lower than `drop_most` beside the ground, or beside the building's terrace; and there are no steps.
func _calm(g: Dictionary, B: PackedVector2Array, near: Array, top: float, walled: bool) -> void:
	var C: Dictionary = cfg.calm
	var level := float(C.level)
	var list: Array = g.floors.duplicate()
	list.sort_custom(func(a, b): return Suits.size_of(a.poly) > Suits.size_of(b.poly))
	var kept := []
	for F in list:
		var y := float(F.y)
		if top != -INF and absf(top - y) > float(C.drop_most):
			continue
		var off := 0.0
		for q in Ground._edge_points(F.poly, 0.4):
			if PiazzaShape.edge_dist(B, q[0]) > 0.3 and not ground._touches(q[0], 2, 0.35):
				off = maxf(off, absf(ground.outside(q[0], q[1], []) - y))
		if off > float(C.drop_most):
			continue
		var parts := [F.poly]
		if walled or off > level:
			parts = []
			for a in Geometry2D.offset_polygon(F.poly, -float(C.wide) * 0.5, Geometry2D.JOIN_MITER):
				for b in Geometry2D.offset_polygon(a, float(C.wide) * 0.5, Geometry2D.JOIN_MITER):
					parts.append_array(Geometry2D.intersect_polygons(b, F.poly))
		for q: PackedVector2Array in parts:
			if q.size() < 3 or Geometry2D.is_polygon_clockwise(q) != Geometry2D.is_polygon_clockwise(F.poly) or Suits.size_of(q) < float(C.least) or Geometry2D.triangulate_polygon(q).is_empty():
				continue
			if not _along(q, [B]) or not _along(q, near):
				continue
			if kept.any(func(o): return absf(float(o.y) - y) > level and not Geometry2D.intersect_polygons(Geometry2D.offset_polygon(o.poly, 0.3)[0], q).is_empty()):
				continue
			kept.append({"poly": q, "y": y, "band": F.band})
	g.floors = kept
	g.steps = []
	g.keep = []
	g.open = []
	g.walls = []
	if not kept.is_empty():
		ground._walls(g)


## Does this outline lie against one of those, for at least `along` metres?
static func _along(q: PackedVector2Array, those: Array) -> bool:
	var n := 0
	for e in Ground._edge_points(q, 0.25):
		if those.any(func(o): return absf(PiazzaShape.edge_dist(o, e[0])) < 0.35):
			n += 1
	return n * 0.25 >= float(cfg.calm.along)


## Too close to the sea, too low, or his planted ground? (gap_ground.gd has the rule for the sea)
func _wet(p: Vector2, quay: Callable) -> bool:
	return PlotField.height(p.x, p.y) < float(cfg.find.above_sea) or Terraces.some and Terraces.planted_at(p) or Ground.by_the_sea(p, Fills.cfg.sea, quay, float(Fills.cfg.sea.wall))


func _all_dry(q: PackedVector2Array) -> bool:
	var quay := ground._quay_here()
	return not Array(q).any(func(p): return _wet(p, quay))


## The parts of an outline where the sea never comes. (null: not wanted any more)
func _dry(q: PackedVector2Array, me: int):
	var c := float(cfg.find.cell)
	var quay := ground._quay_here()
	var B := Quay.box_of(q).grow(c)
	var n := ceili(maxf(B.size.x, B.size.y) / c) + 2
	var inside := {}
	var all := true
	for iz in range(1, n - 1):
		if f.pace.over() and await f.pace.gone("round", me):
			return null
		for ix in range(1, n - 1):
			var p := B.position + Vector2(ix + 0.5, iz + 0.5) * c
			var d := PiazzaShape.edge_dist(q, p)
			if d > c:
				continue
			if _wet(p, quay):
				all = false
			else:
				inside[iz * n + ix] = true
	if all:
		return [q]
	if inside.is_empty():
		return []
	var loop := Ground._plain(Ground._outline(inside, n, c, B.position), c * 0.75)
	var out := []
	for a in Geometry2D.offset_polygon(loop, -0.25, Geometry2D.JOIN_MITER):
		out.append_array(Geometry2D.intersect_polygons(q, a).filter(func(x): return not Geometry2D.is_polygon_clockwise(x)))
	return out


## May things lean here? At the building itself and at walls that hold the hill, not at other people's houses.
func _leans(w: Array, F: Dictionary, B: PackedVector2Array, top: float) -> bool:
	var mid: Vector2 = ((w[0] as Vector2) + (w[1] as Vector2)) * 0.5
	if absf(PiazzaShape.edge_dist(B, mid)) < 0.15:
		return top == -INF or top > float(F.y) - 0.2      # (level with its terrace: they stand along that)
	for e: Array in ground._w.solid:
		if e[2] == 2 and (e[0] as Rect2).grow(0.35).has_point(mid) and PiazzaShape.edge_dist(e[1], mid) < 0.35:
			return false
	return true


## What stays free for those who come and go: before its door, the way on to its terrace, and all round a furniture maker.
func _before(s: Dictionary, K: Dictionary) -> Array:
	var F := Stands.frame(s)
	var door: Vector2 = (s.at as Vector2) + (F[2] as Vector2) * (F[0] as Vector2).y
	var out := [Ground._strip(door, F[2], float(cfg.door_long), float(K.door))]
	if Stands.has(s) and not (s.own_stand.way as Dictionary).is_empty():
		var W: Dictionary = s.own_stand.way
		var pts := PackedVector2Array(W.get("pts", []))
		for i in pts.size() - 1:
			if pts[i].distance_to(pts[i + 1]) > 0.05:
				out.append(Ground._strip(pts[i], (pts[i + 1] - pts[i]).normalized(), pts[i].distance_to(pts[i + 1]), 0.65))
		out.append(Ground._strip((W.at as Vector2) - (W.out as Vector2) * 1.2, W.out, 4.0, 0.9))
	for o in f.services:                                        # (and before the doors of the other buildings)
		if not is_same(o, s) and (o.at as Vector2).distance_squared_to(s.at) < 900.0 and (cfg.kinds as Dictionary).has(str(o.kind)) and not o.has("dir"):
			var G := Stands.frame(o)
			out.append(Ground._strip((o.at as Vector2) + (G[2] as Vector2) * (G[0] as Vector2).y, G[2], 3.2, minf(float(cfg.kinds[o.kind].door), 2.0)))
	for h in f.plots.houses:                                    # (and a strip along the front of every house)
		if (h.m as Vector2).distance_squared_to(s.at) < 900.0 and h.has("c") and (h.m as Vector2).distance_to(h.c) > 0.1:
			out.append(Ground._strip(h.m, ((h.m as Vector2) - (h.c as Vector2)).normalized(), 0.9, 2.5))
		if (h.m as Vector2).distance_squared_to(s.at) < 900.0 and (cfg.bare as Array).has(str(h.get("use", ""))):
			out.append(Geometry2D.offset_polygon(PackedVector2Array(h.poly), float(cfg.bare_round), Geometry2D.JOIN_MITER)[0])
	return out


## Where the paving of a church ends in open ground: the middles of the pieces of edge that get a low wall (cut up as GapView._edges does it).
func _low_wall(m: Dictionary, free: Array) -> void:
	var W: Dictionary = cfg.wall
	var step := float(Fills.cfg.ground.step)
	var out := []
	var quiet := free.map(func(q): return Geometry2D.offset_polygon(PackedVector2Array(q), float(W.off), Geometry2D.JOIN_MITER)).filter(func(q): return not q.is_empty()).map(func(q): return q[0])
	for F in m.floors:
		var P: PackedVector2Array = F.poly
		var cw := -1.0 if Geometry2D.is_polygon_clockwise(P) else 1.0
		var run := []
		var long := 0.0
		for i in P.size() + 1:
			var a := P[i % P.size()]
			var b := P[(i + 1) % P.size()]
			var l := a.distance_to(b)
			if l < 0.06:
				continue
			var o := Vector2(b.y - a.y, a.x - b.x) / l * cw
			var n := maxi(1, roundi(l / step))
			for j in n:
				var mid := a.lerp(b, (j + 0.5) / n)
				var ends := i == P.size()
				if ends or ground._touches(mid, 1, 0.5) or ground._touches(mid, 2, 0.4) or ground._touches(mid, 3, 0.4) or quiet.any(func(q): return Geometry2D.is_point_in_polygon(mid, q)) \
						or m.floors.any(func(G): return Geometry2D.is_point_in_polygon(mid + o * 0.2, G.poly)) or Levelling.on_pad(mid + o * 0.3):
					if long >= float(W.least):
						out.append_array(run)
					run = []
					long = 0.0
					continue
				run.append(mid)
				long += l / n
	m["wall"] = out
	m["high"] = float(W.high)
	m["thick"] = float(W.thick)
	m.things = m.things.filter(func(t): return not out.any(func(p): return (t.at as Vector2).distance_to(p) < 0.35))


# ------------------------------------------------------------------ for the drawing

## Its floors, for where the hill is cut away.
func pads() -> Array:
	var out := []
	for m in Fills.around:
		if not m.floors.is_empty():
			out.append_array(Fills.pads(m))
	return out


## For the keys that say whether the ground has to be drawn anew.
func marks() -> Array:
	return Fills.around.map(func(m): return ["round", m.at, m.floors, m.steps, m.fill])


## FPS2: all that y_at looks at, to see whether it is another one.
func stands() -> Array:
	return [_flat, _steps]


## How high somebody stands here who would stand at y without it.
func y_at(p: Vector2, y: float) -> float:
	for F in _flat:
		if (F[0] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, F[1]):
			y = float(F[2]) + 0.012
			var S: Dictionary = Fills.cfg.ground.steps
			for s in _steps:
				var d := (p - (s[0] as Vector2)).dot(s[1])
				if d > 0.0 and d < int(s[2]) * float(S.tread) and absf((p - (s[0] as Vector2)).dot((s[1] as Vector2).orthogonal())) < float(s[3]):
					return float(s[4]) - (floorf(d / float(S.tread)) + 1.0) * float(S.rise)
			return y
	return y


# ------------------------------------------------------------------ when it is placed

## Snug: along a lane (way = the lane's own direction) or over open ground (way = ZERO) the building slides a little, until it stands against a house, a building or a quay beside it.
## own(at) -> its footprint there. How far to go, or ZERO: nothing near enough, or something is there already.
func slide(at: Vector2, way: Vector2, own: Callable) -> Vector2:
	var most := float(cfg.snug.side)
	var clear := float(Households.cfg.services.clear) + float(cfg.snug.keep)
	var here := PackedVector2Array(own.call(at))
	var things := _about(at, Quay.box_of(here).grow(most + clear))
	if things.is_empty():
		return Vector2.ZERO
	var meets := func(go: Vector2) -> bool:
		var q := Geometry2D.offset_polygon(PackedVector2Array(own.call(at + go)), clear, Geometry2D.JOIN_MITER)[0]
		return things.any(func(t): return Suits.meet(q, t))
	if meets.call(Vector2.ZERO):
		return Vector2.ZERO
	var ways := [way, -way]
	if way == Vector2.ZERO:                                      # (straight at the nearest of them)
		var best := INF
		for t: PackedVector2Array in things:
			for i in t.size():
				for p in here:
					var c := Geometry2D.get_closest_point_to_segment(p, t[i], t[(i + 1) % t.size()])
					if c.distance_to(p) < best:
						best = c.distance_to(p)
						ways = [(c - p).normalized()]
				for k in here.size():
					var c := Geometry2D.get_closest_point_to_segment(t[i], here[k], here[(k + 1) % here.size()])
					if c.distance_to(t[i]) < best:
						best = c.distance_to(t[i])
						ways = [(t[i] - c).normalized()]
	for k in range(1, int(most / 0.1) + 1):
		for w: Vector2 in ways:
			if meets.call(w * k * 0.1):
				return w * (k - 1) * 0.1
	return Vector2.ZERO


## The houses, buildings and quays in a box.
func _about(at: Vector2, box: Rect2) -> Array:
	var things := []
	for h in f.plots.houses:
		if (h.m as Vector2).distance_squared_to(at) < 900.0 and box.intersects(Quay.box_of(PackedVector2Array(h.poly))):
			things.append(PackedVector2Array(h.poly))
	for s in f.services:
		if (s.at as Vector2).distance_to(at) < 40.0 + float(s.get("far", 0.0)) and (PlotField.whole_building(str(s.kind)) or str(s.kind) == "quay"):
			for q in PlotField.service_shapes(s, 0.0):
				if box.intersects(Quay.box_of(PackedVector2Array(q))):
					things.append(PackedVector2Array(q))
	return things


## Is there room for it here, with what the rules ask for all round?
func free_at(at: Vector2, own: Callable) -> bool:
	var q := Geometry2D.offset_polygon(PackedVector2Array(own.call(at)), float(Households.cfg.services.clear) + 0.01, Geometry2D.JOIN_MITER)[0]
	return not _about(at, Quay.box_of(q)).any(func(t): return Suits.meet(q, t))
