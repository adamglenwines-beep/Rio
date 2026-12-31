extends RefCounted
## N14, N15 (28 Dec 2026): draws the filled gaps (scripts/gap_fills.gd): their paving or trodden earth, the low walls and steps between the floors (the stones N26's terraces are built
## of), the rows of vegetables, and what stands there. Things of all fillings are drawn in groups of a piece of ground each, and fade with distance. Also the outline under the
## pointer and the small pictures one chooses from. Numbers: data/gaps.json, `show`. Used by preload, without a class_name.

const Fills := preload("res://scripts/gap_fills.gd")
const SoftFoot := preload("res://scripts/soft_foot.gd")
const Plants := preload("res://scripts/gap_plants.gd")

var f: PlotField
var _root: Node3D = null
var _floors := {}                           # what one is made of -> its node
var _known := {}                            # what its edges were found by -> its edges
var _tiles := {}                            # the piece of ground -> [what stands there, its node]
var _ahead := {}                            # YARD1: made ahead of draw(), a little in each picture: what a floor is made of -> its node (not seen yet)

static var _pieces := {}                    # a thing in one colouring -> [[mesh with its materials, its place in the thing], ...]
static var _soil: StandardMaterial3D = null


func _init(field: PlotField) -> void:
	f = field


func clear() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_floors = {}
	_known = {}
	_tiles = {}
	_ahead = {}


# ------------------------------------------------------------------ what stands

## YARD1: the ground of a building's plot has some hundred metres of dry-stone wall, stone by stone: that is laid here, a little in each picture, before draw() puts it in place.
func ahead() -> void:
	if _root == null or not is_instance_valid(_root) or not Fills.made.any(func(m): return m.has("of")):
		return
	StoneWall.ready()
	LaneStone.ready()
	var me := f.pace.begin("plots of buildings")
	for m in Fills.made.duplicate():
		if not m.has("of"):
			continue
		var by := _by(m)
		if not _known.has(by):
			var edges = await _edges(m, me)
			if edges == null:
				return
			_known[by] = edges
		var key := _key(m, _known[by])
		if _floors.has(key) or _ahead.has(key):
			continue
		var node = await _floor(m, _known[by], me)
		if node == null:
			return
		(node as Node3D).visible = false
		_ahead[key] = node


func _key(m: Dictionary, edges: Array) -> int:
	return hash([m.at, m.fill, m.get("base", 0), m.floors, m.steps, m.rows, edges, StoneWall.style, LaneStone.plants.size()])


## soon = straight after a click, before the ground itself is drawn anew: the floor of one taken away stays until then (there would be a hole), what stood on it goes at once.
func draw(soon := false) -> void:
	var all := Fills.all()
	if all.is_empty() and _root == null:
		return
	if _root == null or not is_instance_valid(_root):
		clear()
		_root = Node3D.new()
		_root.name = "FilledGaps"
		f.add_child(_root)
	StoneWall.ready()
	LaneStone.ready()
	var keep := {}
	var seen := {}
	for m in all:
		if (m.floors as Array).is_empty() and not m.has("base"):
			continue
		var by := _by(m) if not (m.floors as Array).is_empty() else hash(m.base)
		var edges := []
		if not (soon and m.has("of") and not _known.has(by)):      # (YARD1: straight after the click only its paving and what stands there; its walls come with the redraw)
			seen[by] = _known[by] if _known.has(by) else (_edges.call(m) if not (m.floors as Array).is_empty() else [])
			edges = seen[by]
		var key := _key(m, edges)
		if _floors.has(key):
			keep[key] = _floors[key]
			_floors.erase(key)
		elif _ahead.has(key):
			keep[key] = _ahead[key]
			(keep[key] as Node3D).visible = true
			_ahead.erase(key)
		else:
			keep[key] = _floor.call(m, edges)
	for key in _floors:
		var at: Vector2 = _floors[key].get_meta("at")
		if soon and not all.any(func(m): return (m.at as Vector2).distance_to(at) < 0.5):
			keep[key] = _floors[key]
			continue
		(_floors[key] as Node).queue_free()
	for key in _ahead:
		(_ahead[key] as Node).queue_free()
	_ahead = {}
	_floors = keep
	_known = seen
	_things()


## All that its edges are made by: when it is the same, they are not looked for again.
func _by(m: Dictionary) -> int:
	var box: Rect2 = Quay.box_of(m.floors[0].poly)
	for F in m.floors:
		box = box.merge(Quay.box_of(F.poly))
	var near := box.grow(3.0)
	var key := [m.at, m.fill, m.floors, m.steps, f._lane_ys_key, Terraces.version]
	for h in f.plots.houses:
		if near.grow(12.0).has_point(h.m) and near.intersects(Quay.box_of(PackedVector2Array(h.poly))):
			key.append(h.poly)
	for s in f.services:
		if near.grow(20.0).has_point(s.at):
			key.append([s.at, s.kind, s.get("pad_y", 0.0), s.get("yaw", 0.0)])
	for p in Levelling.stands:
		if near.grow(float(p.r)).has_point(p.at):
			key.append([p.at, p.y])
	if Fills.look(m.fill).get("one_level", false):                # FLAT1
		key.append(f.stairs().ground().filter(func(q): return near.intersects(Quay.box_of(PackedVector2Array(q)))))
	return hash(key)


## The edges of its floors: [[a, b, the ground outside at a, at b, which floor, what: 0 nothing, 1 = a wall down, 2 = a low wall that holds what is higher], ...]
## me: a little in each picture (Pace's number for this job; null: not wanted any more); else in one go, asked with .call().
func _edges(m: Dictionary, me := -1):
	var G: Dictionary = Fills.cfg.ground
	var out := []
	var walls := []                                              # (what holds the ground there already: houses, buildings, yards)
	var box := Quay.box_of(m.floors[0].poly)
	for F in m.floors:
		box = box.merge(Quay.box_of(F.poly))
	box = box.grow(1.0)
	for h in f.plots.houses:
		if box.intersects(Quay.box_of(PackedVector2Array(h.poly))):
			walls.append(PackedVector2Array(h.poly))
	for s in f.services:
		if (s.at as Vector2).distance_to(m.at) < 40.0 and PlotField.whole_building(str(s.kind)):
			walls.append(PackedVector2Array(PlotField.service_solid(s)))
	if m.has("slab"):                                          # FS1
		walls.append(m.slab)
	var held := []                                               # (and the walls of the terraces beside it)
	for w in Terraces.walls:
		for i in range(0, w.line.size() - 1):
			if box.grow(2.0).has_point(w.line[i]) or box.grow(2.0).has_point(w.line[i + 1]):
				held.append([w.line[i], w.line[i + 1]])
	var stairs: Array = f.stairs().ground(0.0, 0.05).filter(func(q): return box.intersects(Quay.box_of(PackedVector2Array(q)))) if Fills.look(m.fill).get("one_level", false) else []      # FLAT1: no low wall across the head of his own stairs
	for k in m.floors.size():
		var P: PackedVector2Array = m.floors[k].poly
		var y := float(m.floors[k].y)
		var cw := -1.0 if Geometry2D.is_polygon_clockwise(P) else 1.0
		for i in P.size():
			if me >= 0 and f.pace.over() and await f.pace.gone("plots of buildings", me):
				return null
			var a := P[i]
			var b := P[(i + 1) % P.size()]
			var l := a.distance_to(b)
			if l < 0.06:
				continue
			var o := Vector2(b.y - a.y, a.x - b.x) / l * cw
			var n := maxi(1, roundi(l / float(G.step)))
			for j in n:
				var p := a.lerp(b, float(j) / n)
				var q := a.lerp(b, float(j + 1) / n)
				var mid := (p + q) * 0.5
				var what := 0
				if walls.any(func(w): return PiazzaShape.edge_dist(w, mid) < 0.12):
					out.append([p, q, y, y, k, 0, o])
					continue
				if m.has("round") and Levelling.stands.any(func(p): return (p.at as Vector2).distance_squared_to(mid) < float(p.r + 0.3) * float(p.r + 0.3) and PiazzaShape.edge_dist(p.poly, mid + o * 0.1) < 0.02):
					out.append([p, q, y, y, k, 0, o])                        # (FS1: a building's terrace: it has its own walls there)
					continue
				var lane := float(f.plots.nearest(mid).dist) < f.plots.half_w + float(Fills.cfg.find.off_lane) + 0.35
				var gp := _ground(m, p + (q - p) * 0.1, o, lane)
				var gq := _ground(m, q - (q - p) * 0.1, o, lane)
				if minf(gp, gq) < y - 0.05:
					what = 1
				elif (gp + gq) * 0.5 > y + float(Fills.cfg.ground.level) and not (m.floors as Array).any(func(F): return Geometry2D.is_point_in_polygon(mid + o * 0.15, F.poly)):
					what = 2
				if what == 2 and held.any(func(w): return Geometry2D.get_closest_point_to_segment(mid, w[0], w[1]).distance_to(mid) < 0.9):
					what = 0
				for s in m.steps:                                    # (its steps lie before the wall: they are in front of it)
					if what == 2 and (s[0] as Vector2).distance_to(mid) < float(s[3]):
						what = 0
				if what == 2 and stairs.any(func(q): return Geometry2D.is_point_in_polygon(mid, PackedVector2Array(q))):
					what = 0
				if what in [0, 1] and m.has("wall") and (m.wall as Array).any(func(w): return mid.distance_squared_to(w) < 0.0009):
					what = 3                                                 # FS1: the low wall round a church's ground
				out.append([p, q, gp, gq, k, what, o])
	if m.has("ring"):                                          # GOAT1: a pen's wall goes round its plot on the hill as it is: each piece with the ground's height at both its ends
		var P: PackedVector2Array = m.ring
		var cw := -1.0 if Geometry2D.is_polygon_clockwise(P) else 1.0
		for i in P.size():
			if me >= 0 and f.pace.over() and await f.pace.gone("plots of buildings", me):
				return null
			var a := P[i]
			var b := P[(i + 1) % P.size()]
			var l := a.distance_to(b)
			if l < 0.06:
				continue
			var o := Vector2(b.y - a.y, a.x - b.x) / l * cw
			var n := maxi(1, roundi(l / float(G.step)))
			for j in n:
				var p := a.lerp(b, float(j) / n)
				var q := a.lerp(b, float(j + 1) / n)
				var mid := (p + q) * 0.5
				if (m.wall as Array).any(func(w): return mid.distance_squared_to(w) < 0.0009):
					out.append([p, q, _hill(p, o, float(m.thick)), _hill(q, o, float(m.thick)), 0, 3, o, [PlotField.height(p.x, p.y), PlotField.height(q.x, q.y)]])
				else:
					out.append([p, q, 0.0, 0.0, 0, 0, o])
	return out


## The lowest ground under a wall of this thickness.
static func _hill(p: Vector2, o: Vector2, thick: float) -> float:
	return minf(PlotField.height(p.x, p.y), PlotField.height(p.x + o.x * thick, p.y + o.y * thick))


func _ground(m: Dictionary, p: Vector2, o: Vector2, lane: bool) -> float:
	var q := p + o * 0.22
	for F in m.floors:
		if Geometry2D.is_point_in_polygon(q, F.poly):
			return float(F.y)
	if lane:
		return f._pave_y(p + o * 0.5)
	return PlotField.height(q.x, q.y)


## (me: as in _edges)
func _floor(m: Dictionary, edges: Array, me := -1):
	var hold := Node3D.new()
	hold.name = "Gap"
	hold.set_meta("at", m.at)
	var F: Dictionary = Fills.look(m.fill)
	var G: Dictionary = Fills.cfg.ground
	var laid: Array = m.floors + m.get("base", [])
	var off := Vector3(m.at.x, float(laid[0].y), m.at.y)
	hold.position = off
	_root.add_child(hold)
	hold.visible = me < 0
	for fl in laid:
		var cobbles := str(fl.get("mat", F.floor)) == "cobbles"      # (YARD1: each floor of a building's plot has its own)
		_surface(hold, fl.poly, float(fl.y), off, f._floor_mat(3, true, "cobbles", false, {"at": m.at}) if cobbles else SoftFoot.yard_material(), cobbles)
	var tint := StoneWall.tint(Origins.colour(Origins.of_island(f.isle_name(m.at))))
	var sw := StoneWall.new(hash([snappedf(m.at.x, 0.01), snappedf(m.at.y, 0.01), "gap"]))
	sw.by_place = true
	sw.datum = off.y
	var back := MeshBuilder.new()
	var dark := StoneWall.backing()
	var i := 0
	while i < edges.size():
		if me >= 0 and f.pace.over() and await f.pace.gone("plots of buildings", me):
			hold.queue_free()
			return null
		var what: int = edges[i][5]
		var j := i
		while j + 1 < edges.size() and edges[j + 1][5] == what and edges[j + 1][4] == edges[i][4] and (edges[j + 1][0] as Vector2).distance_to(edges[j][1]) < 0.01 and edges[j + 1].size() == edges[i].size():
			j += 1
		if what != 0:
			var y := float(m.floors[edges[i][4]].y)
			var line := PackedVector2Array()
			var bot := PackedFloat32Array()
			var top := PackedFloat32Array()
			for k in range(i, j + 2):
				var e: Array = edges[mini(k, j)]
				var g: float = e[2] if k <= j else e[3]
				line.append(e[0] if k <= j else e[1])
				if e.size() > 7:                                      # GOAT1: on the hill
					bot.append(g - float(G.under))
					top.append(float(e[7][0 if k <= j else 1]) + float(m.high))
					continue
				bot.append(minf(g, y) - float(G.under) if what in [1, 3] else y - 0.02)
				top.append(y if what == 1 else (y + float(m.high) if what == 3 else maxf(g, y) + float(G.over)))
			var o: Vector2 = edges[i][6]
			var left := (line[1] - line[0]).orthogonal().dot(o)       # (StoneWall's face: +1 = to this side of the line, as StandView gives it for a ring that runs the other way)
			var side := (1.0 if left < 0.0 else -1.0) if what == 1 else (-1.0 if left < 0.0 else 1.0)
			if what == 1:
				sw.wall(line, bot, top, side, tint, false)
				sw.caps(line, top, side, tint)
			elif what == 3:                                            # (it stands free: two faces, its cap stones over both, its ends closed)
				var thick := float(m.thick)
				var outer := PackedVector2Array()
				for k in line.size():
					outer.append(line[k] + (edges[mini(i + k, j)][6] as Vector2) * thick)
				if m.has("ring"):                                     # GOAT1: each face looks away from the other, so that the cap stones lie over both (with `side` as it is above both look at each other and a gap stays open between them)
					side = -side
					var C: Dictionary = StoneWall.w()
					var under := PackedFloat32Array(Array(top).map(func(t): return t - float(C.cap.height)))
					sw.wall(line, bot, top, side, tint, true, thick + 2.0 * (float(C.proud) + float(C.cap.overhang)), Callable(), 0.0)
					sw.wall(outer, bot, under, -side, tint, false, 0.0, Callable(), 0.0)
				else:
					sw.wall(line, bot, top, side, tint, true, thick + 0.06, Callable(), 0.0)
					sw.wall(outer, bot, top, -side, tint, false, 0.0, Callable(), 0.0)
				for e in [0, line.size() - 1]:
					var ends := PackedVector2Array([line[e], outer[e]])
					sw.wall(ends, PackedFloat32Array([bot[e], bot[e]]), PackedFloat32Array([top[e], top[e]]), side * (1.0 if e == 0 else -1.0), tint, false, 0.0, Callable(), 0.0)
			else:
				sw.wall(line, bot, top, side, tint, true, 0.4, Callable(), 0.4)
			for k in line.size() - 1:
				var n := Vector3(o.x, 0, o.y) * (1.0 if what == 1 else -1.0)
				var q := [Vector3(line[k].x, bot[k], line[k].y) - off, Vector3(line[k + 1].x, bot[k + 1], line[k + 1].y) - off, Vector3(line[k + 1].x, top[k + 1] - 0.03, line[k + 1].y) - off, Vector3(line[k].x, top[k] - 0.03, line[k].y) - off]
				back.quad("rubble", q[0], q[1], q[2], q[3], n, dark)
				back.quad("rubble", q[3], q[2], q[1], q[0], -n, dark)
				if what == 3:
					var w3 := Vector3(o.x, 0, o.y) * (float(m.thick) - 0.04)
					back.quad("rubble", q[0] + w3, q[1] + w3, q[2] + w3, q[3] + w3, n, dark)
					back.quad("rubble", q[3] + w3, q[2] + w3, q[1] + w3, q[0] + w3, -n, dark)
					back.quad("rubble", q[3], q[2], q[2] + w3, q[3] + w3, Vector3.UP, dark)
					back.quad("rubble", q[3] + w3, q[2] + w3, q[2], q[3], Vector3.UP, dark)
				if what == 2:                                         # (the edge of the cut lies under this)
					var w := o * (float(G.behind) + 0.2)
					var a := line[k]
					var b := line[k + 1]
					var qa := maxf(PlotField.height(a.x + w.x, a.y + w.y), y) - 0.02
					var qb := maxf(PlotField.height(b.x + w.x, b.y + w.y), y) - 0.02
					var top_ := [Vector3(a.x, top[k] - 0.05, a.y) - off, Vector3(b.x, top[k + 1] - 0.05, b.y) - off, Vector3(b.x + w.x, qb, b.y + w.y) - off, Vector3(a.x + w.x, qa, a.y + w.y) - off]
					back.quad("rubble", top_[0], top_[1], top_[2], top_[3], Vector3.UP, dark)
					back.quad("rubble", top_[3], top_[2], top_[1], top_[0], Vector3.UP, dark)
		i = j + 1
	var S: Dictionary = G.steps
	for s in m.steps:
		var d: Vector2 = s[1]
		var side := d.orthogonal()
		for n in range(1, int(s[2]) + 1):
			var b: Vector2 = (s[0] as Vector2) + d * (n - 1) * float(S.tread)
			sw.step(b + d * float(S.tread), side, b, side, float(s[3]), float(s[4]) - n * float(S.rise), float(S.rise), tint, LaneStone.cfg.stairs, n)
	sw.commit(hold, off)
	var mi := MeshInstance3D.new()
	mi.name = "Behind"
	mi.mesh = back.commit({"rubble": f.mats.get("rubble", f.mats.get("stone", f.flat_mat))})
	hold.add_child(mi)
	if not (m.rows as Array).is_empty():
		_beds(hold, m, off)
	return hold


## One floor: flat, a hand over the ground.
static func _surface(root: Node3D, poly: PackedVector2Array, y: float, off: Vector3, mat: Material, cobbles: bool) -> void:
	var tri := Geometry2D.triangulate_polygon(poly)
	if tri.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, tri.size(), 3):
		var a := poly[tri[i]]
		var b := poly[tri[i + 1]]
		var c := poly[tri[i + 2]]
		for q in ([a, c, b] if (b - a).cross(c - a) < 0.0 else [a, b, c]):
			st.set_normal(Vector3.UP)
			st.set_tangent(Plane(1, 0, 0, 1))
			st.set_uv(Vector2.ZERO if cobbles else Vector2(1.2, 0.0))
			st.set_color(Color.WHITE)
			st.add_vertex(Vector3(q.x, y + 0.012, q.y) - off)
	var mi := MeshInstance3D.new()
	mi.name = "Paving"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## The raised beds of the vegetable plot.
func _beds(hold: Node3D, m: Dictionary, off: Vector3) -> void:
	var C: Dictionary = Fills.look(m.fill).rows
	if _soil == null:
		_soil = StandardMaterial3D.new()
		_soil.albedo_texture = load("res://textures/paving/yard_earth_c.jpg")
		_soil.albedo_color = Color(0.98, 0.76, 0.58)
		_soil.uv1_triplanar = true
		_soil.uv1_world_triplanar = true
		_soil.uv1_scale = Vector3.ONE * 0.55
		_soil.roughness = 1.0
		_soil.metallic_specular = 0.1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var high := float(C.high)
	for r in m.rows:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var y := float(r[2])
		var d := (b - a).normalized()
		var s := d.orthogonal() * float(C.wide) * 0.5
		var n := maxi(1, roundi(a.distance_to(b) / 0.7))
		var lines := []
		for k in n + 1:                                            # (never dead straight: the bed swells and shrinks a little)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([snappedf(a.x, 0.01), snappedf(a.y, 0.01), k])
			var p := a.lerp(b, float(k) / n)
			var wide := rng.randf_range(0.82, 1.12)
			var h := high * rng.randf_range(0.8, 1.15) * (0.55 if k == 0 or k == n else 1.0)
			lines.append([p - s * wide, p - s * 0.5 * wide, p + s * 0.5 * wide, p + s * wide, y, y + h])
		for k in n:
			var L: Array = lines[k]
			var M: Array = lines[k + 1]
			for e in 3:
				var hs := [[L[4], L[5]], [L[5], L[5]], [L[5], L[4]]][e] as Array
				var ht := [[M[4], M[5]], [M[5], M[5]], [M[5], M[4]]][e] as Array
				var q := [Vector3(L[e].x, hs[0], L[e].y) - off, Vector3(M[e].x, ht[0], M[e].y) - off, Vector3(M[e + 1].x, ht[1], M[e + 1].y) - off, Vector3(L[e + 1].x, hs[1], L[e + 1].y) - off]
				var nrm := ((q[1] - q[0]) as Vector3).cross(q[3] - q[0]).normalized()
				if nrm.y < 0.0:
					nrm = -nrm
				for i in ([0, 1, 2, 0, 2, 3] if ((q[1] - q[0]) as Vector3).cross(q[2] - q[0]).y < 0.0 else [0, 2, 1, 0, 3, 2]):
					st.set_normal(nrm)
					st.add_vertex(q[i])
	var mi := MeshInstance3D.new()
	mi.name = "Beds"
	mi.mesh = st.commit()
	mi.material_override = _soil
	hold.add_child(mi)


# ------------------------------------------------------------------ things, in groups

## A thing's meshes with the materials it wears here, and where each sits in it.
static func pieces(id: String, variant: String, colours: Dictionary) -> Array:
	var key := "%s|%s|%d" % [id, variant, hash(colours)]
	if _pieces.has(key):
		return _pieces[key]
	var out := []
	if id == "hay":                                             # FS1
		out.append([Plants.hay() if variant != "plain" else Plants.hay_plain(), Transform3D.IDENTITY, ""])
	elif id.begins_with("tree:"):
		var M := IslandTrees.meshes(id.trim_prefix("tree:"))
		for part in ["trunk", "leaves", "far"]:
			out.append([M[part], Transform3D.IDENTITY, part])
	else:
		var hold := Node3D.new()
		PropKit.add(hold, id, Vector3.ZERO, 0.0, variant, colours, 1.0)
		for mi: MeshInstance3D in hold.find_children("*", "MeshInstance3D", true, false):
			if mi.layers == SunReach.SHEET or not mi.visible or mi.mesh == null:
				continue
			var t := Transform3D.IDENTITY
			var n: Node = mi
			while n != hold and n is Node3D:
				t = (n as Node3D).transform * t
				n = n.get_parent()
			var mesh: Mesh = mi.mesh
			var first := mesh.surface_get_material(0)
			if first != null and first.resource_name == "Plants":         # AS1: the potted plants: one material for all; the colours of the house go to the group (_group)
				out.append([mesh, t, "", colours])
				continue
			var own := false
			for i in mesh.get_surface_count():
				own = own or mi.get_surface_override_material(i) != null
			if own or mi.material_override != null:
				mesh = mesh.duplicate()
				for i in mesh.get_surface_count():
					var mat := mi.material_override if mi.material_override != null else mi.get_surface_override_material(i)
					if mat != null:
						mesh.surface_set_material(i, mat)
			out.append([mesh, t, ""])
		hold.free()
	_pieces[key] = out
	return out


func _things() -> void:
	var W: Dictionary = Fills.cfg.show
	var side := float(W.tile)
	var by := {}                                                  # tile -> {what is drawn alike -> [pieces, how it is shown, [where]]}
	for m in Fills.all():
		var cols := HousePlants.colours(absi(int(m.seed)) % 5)      # (a few colourings, so that many stand in one group)
		cols.merge(f.pot_slots(m.at), true)
		for t in m.things:
			var plant := str(t.p).begins_with("pot_") or str(t.p).begins_with("urn_") or str(t.p).begins_with("bowl_")
			var c := cols if plant else {}
			_put(by, side, "%s|%s|%d" % [t.p, t.v, hash(c)], pieces(t.p, t.v, c), "tree" if str(t.p).begins_with("tree:") else ("plant" if plant else "prop"),
				Transform3D(Basis(Vector3.UP, deg_to_rad(float(t.yaw))).scaled(Vector3.ONE * float(t.s)), Vector3(t.at.x, float(t.y) + 0.012, t.at.y)))
		var sorts: Dictionary = Fills.look(m.fill).get("rows", {}).get("sorts", {})
		var high := float(Fills.look(m.fill).get("rows", {}).get("high", 0.0))
		for r in m.rows:
			var a: Vector2 = r[0]
			var b: Vector2 = r[1]
			var apart := float(sorts.get(r[3], 0.5))
			var n := maxi(1, int((a.distance_to(b) - 0.2) / apart))
			for i in n:
				var rng := RandomNumberGenerator.new()
				rng.seed = hash([snappedf(a.x, 0.01), snappedf(a.y, 0.01), i, "bed"])
				if rng.randf() < 0.05:                                  # (one has not come up)
					continue
				var p := a.lerp(b, (i + 0.5) / n) + Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
				var v := rng.randi() % 3
				_put(by, side, "%s%d" % [r[3], v], [[Plants._plant(r[3], v), Transform3D.IDENTITY, "", {}]], "veg",
					Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.72, 1.15)), Vector3(p.x, float(r[2]) + high - 0.02, p.y)))
	for k in _tiles.keys():
		if not by.has(k) or hash(by[k].map_key) != _tiles[k][0]:
			(_tiles[k][1] as Node).queue_free()
			_tiles.erase(k)
	for k in by:
		if _tiles.has(k):
			continue
		var node := Node3D.new()
		node.name = "Things_%d_%d" % [k.x, k.y]
		node.position = Vector3((k.x + 0.5) * side, 0, (k.y + 0.5) * side)
		_root.add_child(node)
		for what in by[k]:
			if what is String and what == "map_key":
				continue
			var L: Array = by[k][what]
			for piece in L[0]:
				_group(node, piece, L[1], L[2])
		_tiles[k] = [hash(by[k].map_key), node]


static func _put(by: Dictionary, side: float, what: String, made_of: Array, how: String, at: Transform3D) -> void:
	var k := Vector2i(floori(at.origin.x / side), floori(at.origin.z / side))
	if not by.has(k):
		by[k] = {"map_key": []}
	if not by[k].has(what):
		by[k][what] = [made_of, how, []]
	by[k][what][2].append(at)
	by[k].map_key.append([what, at])


static func _group(node: Node3D, piece: Array, how: String, ats: Array) -> void:
	var W: Dictionary = Fills.cfg.show
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = how == "tree"
	mm.mesh = piece[0]
	mm.instance_count = ats.size()
	var low := INF
	for i in ats.size():
		var t: Transform3D = ats[i]
		t.origin -= node.position
		low = minf(low, t.origin.y)
		mm.set_instance_transform(i, t * (piece[1] as Transform3D))
		if how == "tree":
			mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if piece.size() > 3:
		mi.material_override = PropKit.PLANTS
		PropKit.plant_colours(mi, piece[3])
	var far := float(W.props_m)
	if how == "tree":
		far = float(W.trees_m)
		var near := float(IslandTrees.cfg().near)
		mi.lod_bias = 0.35 if piece[2] == "trunk" else 128.0
		if piece[2] == "leaves":
			mi.visibility_range_end = near
		elif piece[2] == "far":
			mi.visibility_range_begin = near
	elif how == "veg":
		far = float(W.plants_m)
	if how in ["plant", "veg"] or how == "prop" and (piece[0] as Mesh).get_aabb().size.y < float(W.shadow_from):      # (small things throw no shadow of their own: each one is drawn again for it)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if piece[2] != "leaves":
		mi.visibility_range_end = far
		mi.visibility_range_end_margin = float(W.margin_m)
		if how != "tree":
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	node.add_child(mi)


# ------------------------------------------------------------------ before the click

func outline(mb: MeshBuilder, g: Dictionary, k: String) -> void:
	var W: Dictionary = Fills.cfg.show
	var col := func(n: String) -> Color:
		return Color(W[n][0], W[n][1], W[n][2], W[n][3])
	var up := float(W.lift)
	var floors: Array = g.get("floors", [])
	var rim: Color = col.call("rim") if k == "ok" else Color(W.no[0], W.no[1], W.no[2], 0.95)
	if floors.is_empty() or int(g.get("todo", 0)) > 0:
		var line := PackedVector2Array(g.poly)
		line.append(line[0])
		f.ramps()._line_marks(mb, Array(line), Array(line).map(func(p): return PlotField.height(p.x, p.y)), rim)
		return
	for F in floors:
		var P: PackedVector2Array = F.poly
		var y := float(F.y) + up
		var tri := Geometry2D.triangulate_polygon(P)
		for i in range(0, tri.size(), 3):
			var v := [f._v3(P[tri[i]], y), f._v3(P[tri[i + 1]], y), f._v3(P[tri[i + 2]], y)]
			mb.tri("preview", v[0], v[1], v[2], Vector3.UP, col.call(k))
			mb.tri("preview", v[2], v[1], v[0], Vector3.UP, col.call(k))
		var line := Array(P)
		line.append(P[0])
		f.ramps()._line_marks(mb, line, line.map(func(_p): return float(F.y)), rim)
	for s in g.steps:
		var S: Dictionary = Fills.cfg.ground.steps
		var d: Vector2 = s[1]
		var side := d.orthogonal() * float(s[3])
		for n in int(s[2]):
			var a: Vector2 = (s[0] as Vector2) + d * n * float(S.tread)
			var b := a + d * float(S.tread)
			var y := float(s[4]) - (n + 1) * float(S.rise) + up
			mb.quad("preview", f._v3(a - side, y), f._v3(a + side, y), f._v3(b + side, y), f._v3(b - side, y), Vector3.UP, rim)


class Beside:                                # the small pictures stand beside the gap while the view moves
	extends PanelContainer
	var f: PlotField
	var at := Vector3.ZERO

	func _process(_dt: float) -> void:
		if f == null or f.cam == null:
			return
		var view := get_viewport().get_visible_rect().size
		var p: Vector2 = f.cam.unproject_position(at)
		position = Vector2(clampf(p.x - size.x * 0.5, 8.0, maxf(8.0, view.x - size.x - 8.0)), clampf(p.y - size.y - 60.0, 56.0, maxf(56.0, view.y - size.y - 170.0)))


## The small pictures one chooses from.
func panel(tool, g: Dictionary) -> void:
	var C := Fills.cfg
	var box := Beside.new()
	box.name = tool.PANEL
	box.f = f
	var mid := Quay.box_of(g.floors[0].poly).get_center() if not g.has("poly") else Quay.box_of(g.poly).get_center()
	box.at = Vector3(mid.x, float(g.floors[0].y) + 0.5, mid.y)
	box.add_theme_stylebox_override("panel", GameUI.panel_style(true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var was: Dictionary = g if g.has("fill") else {}
	for fill in tool.offers(float(g.area), mid, bool(g.get("shore", false))):
		var F: Dictionary = C.fills[fill]
		var P := Fills.price(fill, float(g.area))
		var short: String = tool.short_of(fill, float(g.area), mid, was)
		var steep: String = tool.too_steep(g.get("level", {})) if tool.one_level(fill) else ""      # FLAT1
		if steep != "":
			short = steep
		var b := Button.new()
		b.name = "Fill_" + fill
		GameUI.style_button(b, was.get("fill", "") == fill)
		b.custom_minimum_size = Vector2(148, 142)
		b.tooltip_text = str(F.name) + ("\n" + short if short != "" else "")
		b.disabled = short != ""
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.offset_left = 6
		col.offset_top = 6
		col.offset_right = -6
		col.offset_bottom = -4
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(col)
		var pic := TextureRect.new()
		var file := "res://ui/gaps/%s.jpg" % fill
		if ResourceLoader.exists(file):
			pic.texture = load(file)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(136, 102)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.modulate.a = 0.45 if short != "" else 1.0
		col.add_child(pic)
		var cost := HBoxContainer.new()
		cost.alignment = BoxContainer.ALIGNMENT_CENTER
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(cost)
		if steep != "":
			var no := Label.new()
			no.text = Fills.words("one_level_card")
			no.add_theme_font_size_override("font_size", 12)
			cost.add_child(no)
		for q in [] if steep != "" else [["coin", P[0]], ["stone", P[1]]]:
			if int(q[1]) > 0:
				_cost(cost, q[0], str(q[1]), short != "")
		b.pressed.connect(func(): tool.choose(fill))
		row.add_child(b)
	if not was.is_empty():
		var B: Array = tool._back(was)
		var bin := GameUI.style_button(Button.new())
		bin.name = "Bin"
		bin.icon = load("res://ui/tools/bin.svg")
		bin.expand_icon = true
		bin.add_theme_constant_override("icon_max_width", 34)
		bin.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bin.custom_minimum_size = Vector2(62, 142)
		bin.tooltip_text = Fills.words("bin") % ("%d coin" % B[0] + (", %d stone" % B[1] if B[1] > 0 else ""))
		bin.pressed.connect(func():
			tool.close()
			tool.remove(was))
		row.add_child(bin)
	f.game_ui.add_child(box)


static func _cost(to: Control, icon: String, words: String, short: bool) -> void:
	var pic := TextureRect.new()
	pic.texture = GameUI.icon(icon)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(20, 20)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(pic)
	var l := GameUI.style_label(Label.new(), "short" if short else "text")
	l.text = words
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(l)
