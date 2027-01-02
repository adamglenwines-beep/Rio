extends RefCounted
## DECO1 (30 Dec 2026): the Decorations tab of the Build menu: where a decoration may go, putting it there, turning it, taking it away, Ctrl+Z, and what becomes of it when the house, the lane
## or the ground under it changes. The list and what is saved: scripts/decor.gd. Drawing: scripts/decor_view.gd. Numbers and words: data/decorations.json. Used by preload, without a class_name.
##
## Walls are asked for as they are drawn: a ray on the shapes of the houses and buildings themselves. A piece of wall is clear when a small net of such rays all meet it at one depth: a door, a
## window, a shutter or a downpipe lies deeper or stands out.

const Decor := preload("res://scripts/decor.gd")
const View := preload("res://scripts/decor_view.gd")

var f: PlotField
var view: View
var kind := ""                               # what is in the hand ("" = nothing)
var bin := false                             # taking away
var turn := 0                                # notches of Shift + wheel (DEMO-ROTATE; was presses of R)
var look := 0                                # its colour
var first := {}                              # the first end of a line
var last := []                               # what Ctrl+Z takes back: [["add" / "gone", [pieces]], ...]
var now := {}                                # {"m": the piece as it would stand, "why": a word or ""}
var _near := {}                              # what is in the way round a spot, kept while nothing changes
var _near_for := 0
var _nth := 0


func _init(field: PlotField) -> void:
	f = field
	Decor.ready()
	view = View.new(field)
	field.add_child(view)


func on() -> bool:
	return f.tool == "decor"


## The tool was picked or put away.
func picked(t: String) -> void:
	if t == "decor":
		if kind == "" or not Decor.cfg.kinds.has(kind):
			kind = str(Decor.cfg.order[0])
	last = []
	bin = false
	first = {}
	now = {}
	_near = {}
	_all = {}
	view.show_ghost({}, true)
	if t == "decor":
		view.get_ready()


func pick(k: String) -> void:
	kind = k
	bin = false
	turn = 0
	first = {}
	_again()


func bin_now() -> void:
	bin = not bin
	first = {}
	_again()


func _again() -> void:
	f._draw_preview()
	if f.game_ui:
		f.game_ui.update()


func ui_key() -> String:
	return "d%s%s%d%d%s" % [kind, bin, last.size(), look, first.is_empty()]


func hint() -> String:
	if str(now.get("why", "")) != "":
		return Decor.words(str(now.why))
	return Decor.words("second") if not first.is_empty() else ""


# ------------------------------------------------------------------ what is in the way on the ground

## Everything round a spot that a standing thing has to keep clear of: {"polys": [[outline, box, the word]], "ways": [[from, to]], "houses"}.
func around(p: Vector2) -> Dictionary:
	_all_there()
	var c := Vector2i((p / 6.0).floor())
	if _near.has(c):
		return _near[c]
	var mid := (Vector2(c) + Vector2(0.5, 0.5)) * 6.0
	const FAR := 9.0
	var box := Rect2(mid, Vector2.ZERO).grow(FAR)
	var polys := []
	for q in _all.polys:
		if (q[1] as Rect2).intersects(box):
			polys.append(q)
	for g in f.ground_blocks(mid, FAR + 6.0):
		if g.size() > 2:
			var P := PackedVector2Array(g)
			var B := Quay.box_of(P)
			if B.intersects(box):
				polys.append([P, B, "house"])
	var ways := []
	for w in _all.ways:
		if box.intersects(w[2]):
			ways.append(w)
	for w in _trip_ways:
		if box.intersects(w[2]):
			ways.append(w)
	var decks: Array = _all.decks
	# DECO2: the houses whose door may be near
	var fronts := []
	for h in f.plots.houses:
		if (h.poly[0] as Vector2).distance_squared_to(mid) < 1300.0:
			var P := PackedVector2Array(h.poly)
			fronts.append([h, P, Quay.box_of(P).grow(float(Decor.cfg.ground.door))])
	_near[c] = {"polys": polys, "ways": ways, "decks": decks, "fronts": fronts}
	return _near[c]


## DECO2: all that may be in the way anywhere, gathered once while nothing changes (every new spot under the pointer gathered it anew before); the ways people go by themselves, as those change often.
var _all := {}
var _trip_ways := []
var _trips_for := -1

func _all_there() -> void:
	var key := hash([f.services.size(), f.plots.paths.size(), f.plots.houses.size(), Terraces.version, Ramps.version, Play.fixed.size()])
	var trips: int = f.movers.trips.size() if f.movers != null else 0
	if key == _near_for and trips == _trips_for and not _all.is_empty():
		return
	_near = {}
	if trips != _trips_for or key != _near_for:
		_trips_for = trips
		_trip_ways = []
		var known := {}
		for t in (f.movers.trips if f.movers != null else []):
			var path: PackedVector2Array = t.path
			var h := hash(path)
			if known.has(h):
				continue
			known[h] = true
			for i in path.size() - 1:
				_trip_ways.append([path[i], path[i + 1], Rect2(path[i], Vector2.ZERO).expand(path[i + 1]).grow(0.1)])
	if key == _near_for and not _all.is_empty():
		return
	_near_for = key
	var polys := []
	var add := func(q: Array, word: String) -> void:
		if q.size() > 2:
			var P := PackedVector2Array(q)
			polys.append([P, Quay.box_of(P), word])
	for h in f.plots.houses:
		if h.has("pid") or h.has("of_pid") or Play.is_approved(h) or str(h.get("kind", "")) == "annex":
			add.call(h.poly, "house")
	for id in Play.fixed:
		if Play.fixed[id].has("poly"):
			add.call(Play.fixed[id].poly, "house")
	var decks := []
	var ways := []
	for s in f.services:
		match str(s.kind):
			"dock", "pier":
				for q in Piers.shapes(Piers.line_of(s, PlotField.dock_length() - Piers.head()), 0.2):
					add.call(q, "way")
			"breakwall":
				for q in Breakwall.shapes(s.pts, 0.1) if s.has("pts") else []:
					add.call(q, "way")
			"slipway":
				var d: Vector2 = (s.dir as Vector2).normalized()
				var side := d.orthogonal() * 2.4
				add.call([(s.at as Vector2) - d * 4.0 - side, (s.at as Vector2) - d * 4.0 + side, (s.at as Vector2) + d * 9.0 + side, (s.at as Vector2) + d * 9.0 - side], "way")
			"quay":
				if s.has("poly"):
					decks.append(PackedVector2Array(s.poly))
			_:
				if not Towns.has_piazza(str(s.kind)):             # (also one still being built)
					add.call(PlotField.service_shape(s), "house")
				elif not s.has("site"):                           # the worn tracks over a piazza
					for g in f.piazza_gates(s):
						ways.append([g, s.at, Rect2(g, Vector2.ZERO).expand(s.at).grow(0.1)])
	for q in f.stairs().ground(0.0, 0.2):
		add.call(Array(q), "steps")
	for r in f.ramps().on_ground():
		add.call(Array(Ramps.shape(r, 0.0, 0.2)), "steps")
	for q in f.terrace_works():
		add.call(Array(q), "way")
	for q in f.gaps().solid():
		add.call(Array(q), "near")
	_all = {"polys": polys, "ways": ways, "decks": decks}


## May a thing of this kind stand here? "" or a word of decorations.json. `hard`: only what cannot be: in a wall, on a lane, in the water (for a piece that stands there already).
func stand_why(p: Vector2, K: Dictionary, but := {}, hard := false) -> String:
	if K.has("long"):                                            # a bench, a heap of nets: each of its three rounds has to be free
		for q in rounds(p, K, float(K.get("yaw", 0.0))):
			var w := stand_why(q[0], _round_of(K), but, hard)
			if w != "":
				return w
		return ""
	var G: Dictionary = Decor.cfg.ground
	var y := f.walk_y(p)
	if y < float(G.sea) or PlotField.land == "island" and Island.which(p.x, p.y) < 0:
		return "sea"
	var N := around(p)
	var r := float(K.r)
	for q in N.polys:
		var keep: float = -0.02 if hard else r + (float(K.house) if q[2] == "house" else 0.05)
		if (q[1] as Rect2).grow(maxf(0.0, keep)).has_point(p) and PiazzaShape.edge_dist(q[0], p) < keep:
			return q[2]
	var lane: float = f.plots.nearest_sample(p)[2]
	if lane < f.plots.half_w + (float(K.lane) - 0.35 if hard else float(K.lane) + r):
		return "lane"
	if hard:
		return ""
	for q in N.decks:
		var d := PiazzaShape.edge_dist(q, p)
		if d < 0.0 and d > -float(G.edge):
			return "edge"
	for q in N.ways:
		if Geometry2D.get_closest_point_to_segment(p, q[0], q[1]).distance_to(p) < r + float(G.way):
			return "way"
	for q in N.fronts:
		if (q[2] as Rect2).has_point(p) and PiazzaShape.edge_dist(q[1], p) < float(G.door) and f._before_a_door(q[0], p):
			return "door"
	var most := float(K.slope)
	for o: Vector2 in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
		if absf(f.walk_y(p + o) - y) > most * 0.5 + 0.03:
			return "steep"
	if Terraces.some and (Terraces.planted_at(p) or not Terraces.walls_at(p).is_empty()):
		return "near"
	for m in Decor.made:
		if is_same(m, but):
			continue
		for q in feet_of(m):
			if (q[0] as Vector2).distance_to(p) < float(q[1]) + r + float(G.apart):
				return "near"
	return ""


## DECO2: surely not here, by what costs next to nothing to ask (fewer heights than there: they are most of stand_why's time). Used where many spots are tried one after the other.
func _sure_not(p: Vector2, K: Dictionary, but: Dictionary, hard: bool) -> bool:
	var G: Dictionary = Decor.cfg.ground
	var N := around(p)
	var r := float(K.r)
	if float(f.plots.nearest_sample(p)[2]) < f.plots.half_w + (float(K.lane) - 0.35 if hard else float(K.lane) + r):
		return true
	for q in N.polys:
		var keep: float = -0.02 if hard else r + (float(K.house) if q[2] == "house" else 0.05)
		if (q[1] as Rect2).grow(maxf(0.0, keep)).has_point(p) and PiazzaShape.edge_dist(q[0], p) < keep:
			return true
	if hard:
		return false
	for q in N.ways:
		if Geometry2D.get_closest_point_to_segment(p, q[0], q[1]).distance_to(p) < r + float(G.way):
			return true
	if _feet_seen != Decor.version:
		_feet_seen = Decor.version
		_feet = {}
		for m in Decor.made:
			for q in feet_of(m):
				var c := Vector2i(((q[0] as Vector2) / 4.0).floor())
				if not _feet.has(c):
					_feet[c] = []
				_feet[c].append([q[0], float(q[1]), m])
	var c := Vector2i((p / 4.0).floor())
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			for q in _feet.get(c + Vector2i(dx, dy), []):
				if (q[0] as Vector2).distance_to(p) < float(q[1]) + r + float(G.apart) and not is_same(q[2], but):
					return true
	if f.walk_y(p) < float(G.sea):
		return true
	var most := 2.0 * (float(K.slope) * 0.5 + 0.03)             # (rising more from one side to the other than both halves may: one of them is too steep)
	for o: Vector2 in [Vector2(0.5, 0), Vector2(0, 0.5)]:
		if absf(f.walk_y(p + o) - f.walk_y(p - o)) > most:
			return true
	return false


var _feet := {}                             # what stands on the ground, by squares of 4 m
var _feet_seen := -1


## The room a thing takes that looks this way: [[where, how much], ...], its middle first.
static func rounds(p: Vector2, K: Dictionary, yaw: float) -> Array:
	var out := [[p, float(K.r)]]
	if K.has("long"):
		var side := Vector2(cos(deg_to_rad(yaw)), -sin(deg_to_rad(yaw))) * float(K.long)
		out.append_array([[p + side, float(K.r)], [p - side, float(K.r)]])
	return out


static func _round_of(K: Dictionary) -> Dictionary:
	var one := K.duplicate()
	one.erase("long")
	return one


## The same kind, looking this way (only a long thing needs to know).
static func _looking(K: Dictionary, yaw: float) -> Dictionary:
	if not K.has("long"):
		return K
	var q := K.duplicate()
	q["yaw"] = yaw
	return q


## What of a piece stands on the ground: [[where, how much room], ...]
static func feet_of(m: Dictionary) -> Array:
	if m.has("at"):
		return rounds(m.at, Decor.kind(m.k), float(m.get("yaw", 0.0)))
	if m.has("a"):
		return [m.a, m.b].filter(func(e): return e.on == "pole").map(func(e): return [Vector2(e.p.x, e.p.z), float(Decor.cfg.line.pole.r)])
	return []


## The free spot nearest to this one, or INF. (The word why not: `now.why`.)
func free_near(p: Vector2, K: Dictionary, far: float, but := {}, hard := false) -> Vector2:
	var why := stand_why(p, K, but, hard)
	if why == "":
		return p
	if why == "sea":                                             # DECO2: water all round as well: there is no land to look for (a hundred spots were asked for their height)
		var land := false
		for i in 14:
			land = land or f.walk_y(p + Vector2.from_angle(TAU * i / 14.0) * far) >= float(Decor.cfg.ground.sea)
		if not land:
			return Vector2.INF
	var r := 0.2
	while r <= far + 0.001:
		var n := 8 if r < 0.7 else 14
		for i in n:
			var q := p + Vector2.from_angle(TAU * (i + 0.5 * (int(r * 5.0) % 2)) / n) * r
			if not _sure_not(q, K, but, hard) and stand_why(q, K, but, hard) == "":
				return q
		r += 0.2
	return Vector2.INF


## Which way it looks by itself: an arm reaches over the lane or to the middle of the piazza.
func _facing(p: Vector2) -> float:
	var ns := f.plots.nearest_sample(p)
	var to := Vector2.ZERO
	if ns[0] >= 0 and ns[2] < 4.5:
		var pts: PackedVector2Array = f.plots.lines[ns[0]].pts
		to = pts[ns[1]] - p
		if ns[1] < pts.size() - 1:
			to = Geometry2D.get_closest_point_to_segment(p, pts[ns[1]], pts[ns[1] + 1]) - p
	else:
		for s in f.services:
			if Towns.has_piazza(str(s.kind)) and (s.at as Vector2).distance_to(p) < 30.0:
				to = (s.at as Vector2) - p
	return rad_to_deg(atan2(to.x, to.y)) if to.length() > 0.05 else 0.0


# ------------------------------------------------------------------ walls

## The shapes of a node, for rays: [[mesh, its triangles, its place in the node, its box in the node], ...], worked out once.
static func _shapes(node: Node3D) -> Array:
	if node.has_meta("decor_shapes"):
		return node.get_meta("decor_shapes")
	var out := []
	var back := node.global_transform.affine_inverse()
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.layers == SunReach.SHEET or not mi.visible or mi.has_meta("no_ray"):
			continue
		var xf := back * mi.global_transform
		out.append([mi.mesh, null, xf, xf * mi.mesh.get_aabb()])
	node.set_meta("decor_shapes", out)
	return out


## The nearest thing on this ray among the houses and buildings: {"p", "n", "d", "node"} or {}.
func hit(from: Vector3, dir: Vector3, far := 700.0, only: Array = [], narrowed := false) -> Dictionary:
	var best := {}
	var d := far
	for B in (only if narrowed else _bits(_candidates(from, dir, far))):
		var xf: Transform3D = B[0]
		var S: Array = B[2]
		var back: Transform3D = B[3]
		var a := back * from
		var v := (back.basis * dir).normalized()
		var box: AABB = S[3]
		if not box.has_point(a) and box.grow(0.01).intersects_ray(a, v) == null:
			continue
		if S[1] == null:
			S[1] = (S[0] as Mesh).generate_triangle_mesh()
		if S[1] == null:
			continue
		var in_: Transform3D = (S[2] as Transform3D).affine_inverse()
		var h: Dictionary = (S[1] as TriangleMesh).intersect_ray(in_ * a, (in_.basis * v).normalized())
		if h.is_empty():
			continue
		var p: Vector3 = xf * ((S[2] as Transform3D) * (h.position as Vector3))
		var away := from.distance_to(p)
		if away < d:
			d = away
			var n := (xf.basis * ((S[2] as Transform3D).basis.inverse().transposed() * (h.normal as Vector3))).normalized()
			best = {"p": p, "n": n if n.dot(dir) < 0.0 else -n, "d": away, "node": B[1]}
	return best


## The single meshes of these houses, ready for many rays; with a spot only those within r of it: [[where the house stands, the house, its shape, the way back], ...]
func _bits(nodes: Array, at := Vector3.INF, r := 0.0) -> Array:
	var out := []
	for node: Node3D in nodes:
		var xf := node.global_transform
		var back := xf.affine_inverse()
		for S in _shapes(node):
			if r == 0.0 or (S[3] as AABB).grow(r).has_point(back * at):
				out.append([xf, node, S, back])
	return out


## The houses and buildings near a ray.
func _candidates(from: Vector3, dir: Vector3, far: float) -> Array:
	var out := []
	var look_at := func(n: Node3D, r: float) -> void:
		var to := n.global_position - from
		var t := to.dot(dir)
		if t > -r and t < far + r and (to - dir * t).length() < r and n.visible:
			out.append(n)
	for key in f.house_nodes:
		look_at.call(f.house_nodes[key], 22.0)
	for n in f.services_node.get_children():
		if n is Node3D and n.global_position != Vector3.ZERO:
			look_at.call(n, 26.0)
	return out


## Is the wall behind this spot clear and flat, half[0] to either side and half[1] up and down? p on the wall, o out of it.
func flat(p: Vector3, o: Vector2, half: Array, bits := []) -> bool:
	var out := Vector3(o.x, 0, o.y)
	if bits.is_empty():
		bits = _bits(_candidates(p, out, 1.0), p, 1.5)
	var side := out.cross(Vector3.UP)
	var tol := float(Decor.cfg.wall.flat)
	for u: float in [0.0, -1.0, 1.0, -0.5, 0.5]:                # (close enough together that no downpipe slips through)
		for v: float in [0.0, -1.0, 1.0, -0.5, 0.5]:
			var from := p + out * 0.55 + side * u * float(half[0]) + Vector3.UP * v * float(half[1])
			var h := hit(from, -out, 0.55 + tol, bits, true)
			if h.is_empty() or absf(float(h.d) - 0.55) > tol or (h.n as Vector3).dot(out) < 0.8:
				return false
	return true


## Is this spot inside a house (or between two that touch)? A wall that a neighbour stands against has no outside there.
func inside(at: Vector3) -> bool:
	var p := Vector2(at.x, at.z)
	for h in f.plots.houses:
		if (h.poly[0] as Vector2).distance_squared_to(p) > 1600.0 or not f.house_nodes.has(h.key):
			continue
		if PiazzaShape.edge_dist(PackedVector2Array(h.poly), p) < -0.08 and not hit(at, Vector3.UP, 40.0, _bits([f.house_nodes[h.key]]), true).is_empty():
			return true
	return false


## The spot on a wall that is meant: what the pointer is on; on a roof or beside the wall the nearest front of that house. {"p", "o", "node"} or {}.
func _wall_meant(near: float) -> Dictionary:
	if f._ray.is_empty():
		return {}
	var h := hit(f._ray[0], f._ray[1])
	var ground := INF
	if f._hover_ok:
		ground = (f._ray[0] as Vector3).distance_to(Vector3(f._hover.x, f.walk_y(f._hover), f._hover.y))
	if not h.is_empty() and float(h.d) < ground + 0.4:
		if absf(h.n.y) < 0.35:
			return {"p": h.p, "o": Vector2(h.n.x, h.n.z).normalized(), "node": h.node}
		return _front(Vector2(h.p.x, h.p.z), 9.0, h.node)          # a roof: the front nearest to it
	return _front(f._hover, near) if f._hover_ok else {}


## The front of a house nearest to a spot: seen from outside, at the height of the ground there.
func _front(p: Vector2, near: float, of: Node3D = null) -> Dictionary:
	var best := {}
	var d := near
	for h in f.plots.houses:
		if (h.poly[0] as Vector2).distance_squared_to(p) > 1600.0 or not f.house_nodes.has(h.key) or of != null and f.house_nodes[h.key] != of:
			continue
		var P := PackedVector2Array(h.poly)
		for i in P.size():
			var a := P[i - 1]
			var b := P[i]
			var c := Geometry2D.get_closest_point_to_segment(p, a, b)
			if c.distance_to(p) >= d:
				continue
			var o := (b - a).normalized().orthogonal()
			if o.dot((a + b) * 0.5 - (h.m as Vector2)) < 0.0:
				o = -o
			if of == null and o.dot(p - c) < 0.0:
				continue
			d = c.distance_to(p)
			best = {"p": Vector3(c.x, f.walk_y(c + o * 0.5), c.y), "o": o, "node": f.house_nodes[h.key]}
	return best


## A clear piece of wall at or near this spot, no lower than `least` over the ground before it: {"p", "o"} or {"why"}.
func wall_spot(w: Dictionary, half: Array, high: float, least: float, seek: Array, apart := 0.0, but := {}) -> Dictionary:
	var o := (w.o as Vector2).snappedf(0.001)                     # (as it is saved: so that it fits after a load just as it does now)
	var out := Vector3(o.x, 0, o.y)
	var side := out.cross(Vector3.UP)
	var p: Vector3 = w.p
	var foot := f.walk_y(Vector2(p.x, p.z) + o * 0.5)
	if p.y < foot + least:
		p.y = foot + high
	var bits := _bits(_candidates(p, out, 1.0), p, 2.5 + float(seek[0]))     # (the neighbour too: the wall may run behind its)
	var us := [0.0]
	var du := 0.12
	while du <= float(seek[0]) + 0.001:
		us.append_array([du, -du])
		du += 0.12
	var vs := [0.0]
	var dv := 0.2
	while dv <= float(seek[1]) + 0.001:
		vs.append_array([-dv, dv])
		dv += 0.2
	var tried := []
	for u in us:
		for v in vs:
			tried.append([absf(u) + absf(v) * 1.6, u, v])
	tried.sort_custom(func(a, b): return a[0] < b[0])
	var shut := {}                                               # how far along -> a neighbour stands against the wall there
	for t in tried:
		if not shut.has(t[1]):
			shut[t[1]] = inside(p + side * float(t[1]) + out * 0.35)
		if shut[t[1]]:
			continue
		var from: Vector3 = p + side * float(t[1]) + Vector3.UP * float(t[2]) + out * 0.6
		if from.y < f.walk_y(Vector2(from.x, from.z)) + least:
			continue
		var h := hit(from, -out, 1.3, bits, true)
		if h.is_empty() or (h.n as Vector3).dot(out) < 0.85:
			continue
		h.p = (h.p as Vector3).snappedf(0.001)
		if not flat(h.p, o, half, bits):
			continue
		if apart > 0.0 and Decor.made.any(func(m): return m.has("p") and not is_same(m, but) and (m.p as Vector3).distance_to(h.p) < apart):
			continue
		return {"p": h.p, "o": o}
	return {"why": "flat"}


## A place for a thing that leans (oars) at this wall or a little along it: {"at", "yaw"} or {"why"}. w: a spot on the wall and the way out of it.
func lean_spot(w: Dictionary, K: Dictionary, far: float, but := {}) -> Dictionary:
	var L: Dictionary = K.lean
	var o: Vector2 = w.o
	var why := ""
	var du := 0.0
	while du <= far + 0.001:
		for u: float in ([du, -du] if du > 0.0 else [0.0]):
			var c := Vector2(w.p.x, w.p.z) + o.orthogonal() * u
			var no := stand_why(c + o * float(L.out), K, but)
			if no == "":
				var s := wall_spot({"p": Vector3(c.x, -1000.0, c.y), "o": o}, L.half, float(L.high), float(L.high) - 0.3, [0.0, 0.0])     # (-1000: at its own height over the ground, wherever the pointer is)
				if not s.has("why"):
					var at := (Vector2(s.p.x, s.p.z) + (s.o as Vector2) * float(L.out)).snappedf(0.001)
					no = stand_why(at, K, but)
					if no == "":
						return {"at": at, "yaw": fposmod(rad_to_deg(atan2(s.o.x, s.o.y)), 360.0)}
				else:
					no = s.why
			if why == "":
				why = no
		du += 0.2
	return {"why": why}


## The wall a leaning thing has behind it, as an end of a line has it.
func _wall_behind(m: Dictionary, K: Dictionary) -> Dictionary:
	var o := Vector2.from_angle(PI * 0.5 - deg_to_rad(float(m.yaw)))
	var c := (m.at as Vector2) - o * float(K.lean.out)
	return {"p": Vector3(c.x, f.walk_y(c + o * 0.5) + float(K.lean.high), c.y), "o": o}


# ------------------------------------------------------------------ the piece under the pointer

## The piece as it would be here: {"m", "why"}.
func make() -> Dictionary:
	var K := Decor.kind(kind)
	match str(K.get("how", "")):
		"ground":
			if K.has("lean"):
				var w := _wall_meant(1.8)
				if w.is_empty():
					return {"m": {}, "why": "wall"}
				var s := lean_spot(w, K, float(Decor.cfg.wall.seek[0]))
				if s.has("why"):
					return {"m": {"k": kind, "at": Vector2(w.p.x, w.p.z) + (w.o as Vector2) * float(K.lean.out), "yaw": rad_to_deg(atan2(w.o.x, w.o.y)), "look": 0}, "why": s.why}
				return {"m": {"k": kind, "at": s.at, "yaw": s.yaw, "look": 0}, "why": ""}
			if not f._hover_ok:
				return {"m": {}, "why": ""}
			var from: Vector2 = f._hover
			var faces := _facing(from) if K.has("faces") else 0.0
			if K.has("back"):
				var w := _wall_meant(1.3)
				if not w.is_empty():
					faces = rad_to_deg(atan2(w.o.x, w.o.y))
					if turn == 0:                                # right up to the wall
						var c := Vector2(w.p.x, w.p.z)
						from += (w.o as Vector2) * (float(K.r) + float(K.house) + 0.02 - (from - c).dot(w.o))
			K = _looking(K, faces + turn * float(K.turn))
			var p := free_near(from, K, float(Decor.cfg.ground.seek))
			var ok := p != Vector2.INF
			var why := "" if ok else stand_why(from, K)
			if not ok:
				p = from
			if K.has("faces") and not K.has("back"):
				faces = _facing(p)
			var m := {"k": kind, "at": p, "yaw": fposmod(faces + turn * float(K.turn) + (View._chance([_nth, kind]) * 360.0 if K.has("tree") else 0.0), 360.0), "look": look % int(K.get("looks", 1))}
			if K.has("size"):
				m["size"] = snappedf(lerpf(K.size[0], K.size[1], View._chance([_nth, kind, turn])), 0.001)
			return {"m": m, "why": why}
		"wall":
			var w := _wall_meant(1.8)
			if w.is_empty():
				return {"m": {}, "why": "wall"}
			var s := wall_spot(w, K.half, float(K.high), float(K.least), Decor.cfg.wall.seek, float(Decor.cfg.wall.apart))
			if s.has("why"):
				return {"m": {"k": kind, "p": w.p if w.p.y > f.walk_y(Vector2(w.p.x, w.p.z) + w.o * 0.5) + 1.0 else w.p + Vector3.UP * float(K.high), "o": w.o}, "why": s.why}
			return {"m": {"k": kind, "p": s.p, "o": s.o}, "why": ""}
		"line":
			var e := end_here()
			if first.is_empty():
				return {"end": e, "m": {}, "why": e.get("why", "")}
			if not e.has("on"):
				return {"m": {}, "why": e.get("why", "")}
			var m := {"k": kind, "a": first.duplicate(), "b": e, "look": look}
			var why := str(e.get("why", ""))
			if why == "":
				why = line_fit(m)
			return {"m": m, "why": why, "end": e}
	return {"m": {}, "why": ""}


## An end of a line where the pointer is: a lamp post or a post of another line near it, else the wall, else a post of its own on open ground.
func end_here() -> Dictionary:
	var L: Dictionary = Decor.cfg.line
	var w := _wall_meant(float(L.house_near))
	if f._hover_ok:
		var best := {}
		var d := float(L.post_near)
		for m in Decor.made:
			if m.has("at") and Decor.kind(m.k).has("hold") and (m.at as Vector2).distance_to(f._hover) < d:
				d = (m.at as Vector2).distance_to(f._hover)
				best = _to_post(m)
			for e in [m.a, m.b] if m.has("a") else []:
				if e.on == "pole" and Vector2(e.p.x, e.p.z).distance_to(f._hover) < d:
					d = Vector2(e.p.x, e.p.z).distance_to(f._hover)
					best = {"on": "pole", "p": e.p}
		if not best.is_empty():
			return best
	if not w.is_empty():
		var s := wall_spot(w, L.half, float(L.high), float(L.clear) - 0.2, [0.75, 0.6])
		if s.has("why"):
			return {"on": "wall", "p": w.p + Vector3.UP * (float(L.high) if w.p.y < f.walk_y(Vector2(w.p.x, w.p.z)) + 1.0 else 0.0), "o": w.o, "why": s.why}
		return {"on": "wall", "p": s.p, "o": s.o}
	if not f._hover_ok:
		return {}
	var K := _pole()
	var p := free_near(f._hover, K, float(Decor.cfg.ground.seek))
	var why := "" if p != Vector2.INF else stand_why(f._hover, K)
	if p == Vector2.INF:
		p = f._hover
	var e := {"on": "pole", "p": Vector3(p.x, f.walk_y(p) + float(L.pole.high) - 0.1, p.y)}
	if why != "":
		e["why"] = why
	return e


static func _pole() -> Dictionary:
	return Decor.cfg.line.pole


func _to_post(m: Dictionary) -> Dictionary:
	return {"on": "post", "id": int(m.id), "p": Vector3(m.at.x, f.walk_y(m.at) + float(Decor.kind(m.k).hold), m.at.y)}


## Does the line hang well? Its ends on walls are put higher where the middle would hang too low. "" or a word.
func line_fit(m: Dictionary) -> String:
	var L: Dictionary = Decor.cfg.line
	var long: float = (m.a.p as Vector3).distance_to(m.b.p)
	if long < float(L.shortest):
		return "short"
	if long > float(L.longest):
		return "long"
	var up := 0.0
	var was := [m.a.p, m.b.p]
	var why := "low"
	while up <= float(L.up) + 0.001:
		why = _hangs(m)
		if why != "low" or m.a.on != "wall" and m.b.on != "wall":
			break
		up += 0.3
		var moved := false
		for i in 2:
			var e: Dictionary = [m.a, m.b][i]
			if e.on != "wall":
				continue
			var s := wall_spot({"p": (was[i] as Vector3) + Vector3.UP * up, "o": e.o}, L.half, 0.0, 0.0, [0.36, 0.2])
			if s.has("p"):
				e.p = s.p
				moved = true
		if not moved:
			break
	return why


## "" when it hangs clear of heads and carts and runs through nothing.
func _hangs(m: Dictionary) -> String:
	var L: Dictionary = Decor.cfg.line
	var a := view.tie(m.a, m.b)
	var b := view.tie(m.b, m.a)
	var c := Decor.curve(a, b)
	var K := Decor.kind(m.k)
	for i in c.size():
		var y := f.walk_y(Vector2(c[i].x, c[i].z))
		if c[i].y - y < float(L.clear) + float(K.get("low", 0.0)) - (0.2 if not K.has("drop") and (i < 2 or i > c.size() - 3) else 0.0):
			return "low"
	var parts := 3
	var last_ := c.size() - 1
	for k in parts:                                             # (in three straight bits: near enough to the curve)
		var p := c[last_ * k / parts]
		var q := c[last_ * (k + 1) / parts]
		var d := (q - p).normalized()
		if k == 0:
			p += d * 0.12
		if k == parts - 1:
			q -= d * 0.12
		if p.distance_to(q) > 0.1 and not hit(p, d, p.distance_to(q)).is_empty():
			return "through"
		if K.has("drop"):                                         # washing: the room its cloth hangs and swings in
			var more := float(K.ends) - 0.12
			if k == 0:
				p += d * more
			if k == parts - 1:
				q -= d * more
			var side := d.cross(Vector3.UP).normalized() * float(K.blow)
			for s: Vector3 in [side, -side]:
				var foot := s - Vector3.UP * float(K.drop)
				if not hit(p, foot.normalized(), foot.length()).is_empty() or not hit(q, foot.normalized(), foot.length()).is_empty():
					return "through"
				for deep: float in [0.5, 1.0]:
					if p.distance_to(q) > 0.1 and not hit(p + foot * deep, d, p.distance_to(q)).is_empty():
						return "through"
	return ""


# ------------------------------------------------------------------ the mouse and the keys

func preview() -> void:
	if not on():
		return
	if not f.show_houses:
		now = {}
	elif bin:
		var m := under()
		now = {"m": m, "why": ""}
		view.show_ghost(m, false)
	else:
		now = make()
		if now.m.is_empty() and now.has("end") and now.end.has("on"):           # the first end: a hand's breadth of line shows where it is fixed
			var e: Dictionary = now.end
			var out := Vector2(e.o) if e.on == "wall" else Vector2(0.7, 0.7)
			view.show_ghost({"k": kind, "a": e, "b": {"on": "none", "p": (e.p as Vector3) + Vector3(out.x, -0.1, out.y) * 1.3}, "look": look}, str(now.why) == "")
		else:
			view.show_ghost(now.m, str(now.why) == "")
	if f.game_ui and f.game_ui.strip_hint:
		f.game_ui.strip_hint.text = hint()
		f.game_ui.strip_hint.visible = f.game_ui.strip_hint.text != ""


func click() -> void:
	if not f.show_houses:
		return
	if bin:
		var m := under()
		if not m.is_empty():
			remove(m)
		return
	now = make()
	if str(now.why) != "":
		_say(Decor.words(str(now.why)))
		return
	if str(Decor.kind(kind).how) == "line" and first.is_empty():
		if now.end.has("on"):
			first = now.end
			_again()
		return
	if now.m.is_empty():
		return
	put(now.m)
	first = {}
	_nth += 1
	_again()


## One is put there.
func put(m: Dictionary) -> Dictionary:
	Decor.add(m)
	last.append(["add", [m]])
	LastActs.did("built: decoration, " + str(m.k), _where(m))
	view.draw()
	return m


## Taken away, with the lines that are tied to it.
func remove(m: Dictionary) -> void:
	var gone := [m] + Decor.tied(int(m.id))
	for q in gone:
		Decor.drop(q)
	last.append(["gone", gone])
	LastActs.did("deleted: decoration, " + str(m.k), _where(m))
	view.draw()
	_again()


func take_back() -> bool:
	if not on() or last.is_empty():
		return false
	var L: Array = last.pop_back()
	if L[0] == "add":
		for m in L[1]:
			for q in [m] + Decor.tied(int(m.id)):
				Decor.drop(q)
	else:
		for m in L[1]:
			if f.show_houses:
				Decor.add(m)
	view.draw()
	_again()
	return true


## Shift + wheel, one notch (DEMO-ROTATE; was R or T). Ground pieces turn, lines and pots have other colours. (A lamp on a wall has nothing to turn.)
func turned(by: int) -> bool:
	if not on() or bin:
		return false
	var K := Decor.kind(kind)
	if K.has("looks") or K.has("cloth"):
		look = posmod(look + by, int(K.looks) if K.has("looks") else (K.cloth as Array).size())
	if K.has("turn") and not K.has("looks"):
		turn = posmod(turn + by, 360 / int(K.turn) + 1)
	_again()
	return true


## Is a decoration in hand that Shift + wheel turns, or give another look?
func turns() -> bool:
	if not on() or bin:
		return false
	var K := Decor.kind(kind)
	return K.has("looks") or K.has("cloth") or K.has("turn")


## Esc, or a right-click: the first end of a line is let go.
func closes() -> bool:
	if not on() or first.is_empty() and not bin:
		return false
	first = {}
	bin = false
	_again()
	return true


## The Delete tool, clicked on one.
func delete_click() -> bool:
	var m := under()
	if m.is_empty():
		return false
	remove(m)
	return true


static func _where(m: Dictionary) -> Vector2:
	return m.at if m.has("at") else Vector2(m.p.x, m.p.z) if m.has("p") else Vector2(m.a.p.x, m.a.p.z)


## The piece the pointer is on.
func under() -> Dictionary:
	if f._ray.is_empty():
		return {}
	var from: Vector3 = f._ray[0]
	var dir: Vector3 = f._ray[1]
	var best := {}
	var near := 1.0                                            # how many times its own reach away
	for m in Decor.made:
		var bits := []                                            # [from, to, how near counts]
		if m.has("at"):
			var K := Decor.kind(m.k)
			var y := f.walk_y(m.at)
			bits.append([Vector3(m.at.x, y, m.at.y), Vector3(m.at.x, y + (3.6 if K.has("lamp") else 1.3 if not K.has("tree") else 4.0), m.at.y), 0.3 if K.has("lamp") else 0.45 if not K.has("tree") else 1.1])
		elif m.has("p"):
			bits.append([m.p, (m.p as Vector3) + Vector3(m.o.x, 0, m.o.y) * 0.5, 0.35])
		else:
			var c := Decor.curve(m.a.p, m.b.p, 6)
			for i in 6:
				bits.append([c[i], c[i + 1], 0.35])
				if Decor.kind(m.k).has("drop"):                    # (the cloth itself can be pointed at)
					var half := Vector3.UP * float(Decor.kind(m.k).drop) * 0.5
					bits.append([c[i] - half, c[i + 1] - half, 0.45])
			for e in [m.a, m.b]:
				if e.on == "pole":
					bits.append([e.p, (e.p as Vector3) - Vector3.UP * 4.0, 0.25])
		for b in bits:
			var q := Geometry3D.get_closest_points_between_segments(from, from + dir * 600.0, b[0], b[1])
			var d := q[0].distance_to(q[1]) / (float(b[2]) + from.distance_to(q[1]) * 0.006)
			if d < near:
				near = d
				best = m
	return best


func _say(t: String) -> void:
	f.note = t
	if f.game_ui:
		f.game_ui.toast(t)


# ------------------------------------------------------------------ when the town changes

var _tidy_for := 0
var _known := {}                             # what stood when they were last looked at: a house, a building, a lane -> where
var _due := []                               # those near something that has come or gone: looked at a few in a picture (view._process)
var _went := 0

## After every new look at the town, when it stands: which decorations are near something that has come, gone or changed? Those are looked at again.
func after() -> void:
	view.visible = f.show_houses
	if not f.show_houses:
		return
	var key := hash([f.house_nodes.keys(), f.plots.paths, f.services.map(_mark), Terraces.version, Ramps.version, Play.fixed.keys()])
	if key != _tidy_for:
		_tidy_for = key
		_near = {}
		_all = {}
		var there := {}
		for k in f.house_nodes:
			there[k] = Rect2(f.house_nodes[k].global_position.x, f.house_nodes[k].global_position.z, 0, 0).grow(3.0)
		for s in f.services:
			there[_mark(s)] = Rect2(s.at, Vector2.ZERO).grow(16.0) if not s.has("own_plot") else Quay.box_of(s.own_plot.poly).grow(2.0)      # (YARD1: all its plot)
		for L in f.plots.paths:
			there[L.pts] = Quay.box_of(PackedVector2Array(L.pts)) if (L.pts as Array).size() > 0 else Rect2()
		there["ramps, walls"] = [Terraces.version, Ramps.version]
		for h in f.plots.houses:
			if there.has(h.key):
				there[h.key] = Quay.box_of(PackedVector2Array(h.poly))
		var all: bool = _known.is_empty() or there["ramps, walls"] != _known["ramps, walls"]
		if not Decor.made.is_empty() and not _known.is_empty():      # (just loaded: they stood well when it was saved)
			var other := []
			for k in there:
				if not _known.has(k):
					other.append(there[k])
			for k in _known:
				if not there.has(k):
					other.append(_known[k])
			for m in Decor.made:
				if not _due.has(m) and (all or other.any(func(r: Rect2): return r.grow(2.5).intersects(_box(m)))):
					_due.append(m)
		_known = there
		view.draw(all)                                                # (the ground under them may lie higher or lower)
	else:
		view.draw()


static func _mark(s: Dictionary) -> Array:
	return [s.kind, s.at, s.get("face", 0), s.get("level", 0), s.has("site"), s.get("pad_y", 0), s.get("piazza_r", 0)]


static func _box(m: Dictionary) -> Rect2:
	return Rect2(_where(m), Vector2.ZERO) if not m.has("a") else Rect2(m.a.p.x, m.a.p.z, 0, 0).expand(Vector2(m.b.p.x, m.b.p.z))


## A few of those that are due, for so many ms (0: all of them).
func look_again(ms := 0.0) -> void:
	if _due.is_empty() or not f.show_houses:
		return
	var until := Time.get_ticks_usec() + int(ms * 1000.0)
	while not _due.is_empty():
		var m: Dictionary = _due.pop_back()
		if not Decor.made.any(func(o): return is_same(o, m)):
			continue
		if stays(m):
			view.again(m)
		else:
			LastActs.did("decoration gave way, " + str(m.k), _where(m))
			for q in [m] + Decor.tied(int(m.id)):
				Decor.drop(q)
				_went += 1
				last = last.filter(func(L): return not (L[1] as Array).any(func(o): return is_same(o, q)))
		if ms > 0.0 and Time.get_ticks_usec() > until:
			return
	view.draw(true)
	if _went > 0:
		_say(Decor.words("gone") % _went if _went > 1 else Decor.words("gone1"))
		_went = 0


## Is there still a place for it? It is moved to where it fits, if that is near. False: it has to go.
func stays(m: Dictionary) -> bool:
	var K := Decor.kind(m.k)
	if m.has("at"):
		return _stand_again(m, "at", K)
	if m.has("p"):
		return _hang_again(m, K.half, float(K.high), float(K.least), Decor.cfg.wall.seek, m)
	var L: Dictionary = Decor.cfg.line
	for e: Dictionary in [m.a, m.b]:
		match str(e.on):
			"post":
				var P := Decor.by_id(int(e.id))
				if P.is_empty():
					return false
				e.p = _to_post(P).p
			"pole":
				var t := {"at": Vector2(e.p.x, e.p.z)}
				if not _stand_again(t, "at", _pole()):
					return false
				e.p = Vector3(t.at.x, f.walk_y(t.at) + float(L.pole.high) - 0.1, t.at.y)
			"wall":
				if not _hang_again(e, L.half, float(L.high), float(L.clear) - 0.2, [1.2, 0.6]):
					return false
	return _waits(m) or line_fit(m) == ""


func _stand_again(m: Dictionary, what: String, K: Dictionary) -> bool:
	if K.has("lean"):
		var e := _wall_behind(m, K)
		if _waits(e) or stand_why(m[what], K, m, true) == "" and flat(e.p, e.o, K.lean.half):
			return true
		var s := lean_spot(e, K, 1.2, m)
		if s.has("why"):
			return false
		m.merge(s, true)
		Decor.version += 1
		return true
	K = _looking(K, float(m.get("yaw", 0.0)))
	if stand_why(m[what], K, m, true) == "":
		return true
	var p := free_near(m[what], K, float(Decor.cfg.ground.seek), m)
	if p == Vector2.INF:
		return false
	m[what] = p
	Decor.version += 1
	return true


func _hang_again(e: Dictionary, half: Array, high: float, least: float, seek: Array, but := {}) -> bool:
	if _waits(e):
		return true
	var out := Vector3(e.o.x, 0, e.o.y)
	if flat(e.p, e.o, half) and not inside((e.p as Vector3) + out * 0.35):
		return true
	var h := hit((e.p as Vector3) + out * 1.0, -out, 2.2)
	if h.is_empty():                                             # (this storey is gone, or the house: is there still a wall lower down?)
		h = hit(Vector3(e.p.x, f.walk_y(Vector2(e.p.x, e.p.z) + e.o * 0.5) + high, e.p.z) + out * 1.0, -out, 2.2)
	if h.is_empty() or absf(h.n.y) > 0.35 or (h.n as Vector3).dot(out) < 0.6:
		return false
	var s := wall_spot({"p": h.p, "o": Vector2(h.n.x, h.n.z).normalized(), "node": h.node}, half, high, least, seek, 0.3 if not but.is_empty() else 0.0, but)
	if s.has("why"):
		return false
	e.p = s.p
	e.o = s.o
	Decor.version += 1
	return true


## The house it hangs on is not drawn yet, or is just being built anew: it is looked at when that stands.
func _waits(e: Dictionary) -> bool:
	if e.has("a"):
		return _waits(e.a) or _waits(e.b)
	if not e.has("o"):
		return false
	var p := Vector2(e.p.x, e.p.z) - (e.o as Vector2) * 0.4
	return f.plots.houses.any(func(h): return (h.poly[0] as Vector2).distance_squared_to(p) < 1600.0 and not f.house_nodes.has(h.key) and PiazzaShape.edge_dist(PackedVector2Array(h.poly), p) < 0.5 and f.house_id(h) != "" and int(Play.homes.get(f.house_id(h), 0)) > 0)


func forget() -> void:
	kind = ""
	turn = 0
	look = 0
	first = {}
	last = []
	now = {}
	bin = false
	_near = {}
	_all = {}
	_feet_seen = -1
	_near_for = 0
	_tidy_for = 0
	_known = {}
	_due = []
	_went = 0
	_nth = 0
	view.forget()
