class_name HarbourSiteView
extends RefCounted
## W1 (plots, checks and cliffs run): a quay, pier or breakwall that is still being built, drawn for plot_field.gd: the part that is paid
## for (the finished thing itself, cut at a share of its length), stakes with a rope round what is still to come, and heaps of the
## stone and timber that wait. Rules in scripts/harbour_site.gd, numbers in data/harbour_site.json.

var f: PlotField


func _init(field: PlotField) -> void:
	f = field


## The part that stands, as a placed thing of its own to be drawn; {} = nothing yet.
static func part(s: Dictionary) -> Dictionary:
	var go := HarbourSite.stands(s.site)
	if go <= 0.0:
		return {}
	var p := s.duplicate()
	p.erase("site")
	match str(s.kind):
		"quay":
			var c := HarbourSite.cut_quay(s, go, bool(s.site.get("far_end", false)))
			if c.is_empty():
				return {}
			p.merge(c, true)
		"breakwall":
			p["whole"] = s.pts
			p["pts"] = HarbourSite.cut_line(s.pts, go)
			p.erase("land")
			if (p.pts as Array).size() < 2:
				return {}
		"pier":
			p["laid"] = floori(go * laying(s).size() + 0.0001)
			if int(p.laid) <= 0:
				return {}
	return p


## The order a pier is laid in: for each 2.4 m of it its piles, then its planks, and its head last: [[which length, "piles" / "planks"], ...]
static func laying(s: Dictionary) -> Array:
	var out := []
	for k in int(s.get("n", 1)) + 1:
		out.append([k, "piles"])
		out.append([k, "planks"])
	return out


## The ground one is marked out on, as one outline.
static func outline(s: Dictionary) -> PackedVector2Array:
	match str(s.kind):
		"quay":
			return Quay.outline(s.poly)
		"breakwall":
			var g := Geometry2D.offset_polyline(PackedVector2Array(s.pts), float(Breakwall.cfg.width) * 0.5 + 0.3, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT)
			return g[0] if not g.is_empty() else PackedVector2Array()
		"pier":
			var L := Piers.line_of(s, 0.0)
			var d: Vector2 = L.dir
			var side := d.orthogonal()
			var w := float(Piers.cfg.walk_width) * 0.5 + 0.2
			var h := float(Piers.cfg.head_width) * 0.5 + 0.2
			var out := PackedVector2Array()
			for e in [[0.0, w], [float(L.walk) - 0.2, w], [float(L.walk) - 0.2, h], [float(L.len) + 0.2, h], [float(L.len) + 0.2, -h], [float(L.walk) - 0.2, -h], [float(L.walk) - 0.2, -w], [0.0, -w]]:
				out.append((L.at as Vector2) + d * float(e[0]) + side * float(e[1]))
			return out
	return PackedVector2Array()


## Is a spot by the part that stands already (so that no stake is wanted there)?
static func _built(s: Dictionary, p: Dictionary, q: Vector2) -> bool:
	if p.is_empty():
		return false
	match str(s.kind):
		"quay":
			return Quay.away(p.poly, q) < 0.25
		"breakwall":
			return Breakwall.dist(p.pts, q) < float(Breakwall.cfg.width) * 0.5 + 0.8
		"pier":
			return (q - (s.at as Vector2)).dot((s.dir as Vector2).normalized()) < ceilf(int(p.laid) * 0.5) * Piers.unit()
	return false


## Where it is begun, and the way from there to what comes next.
static func start(s: Dictionary) -> Array:
	match str(s.kind):
		"quay":
			var pts: Array = s.pts
			return [pts[-1], (pts[-1] as Vector2).direction_to(pts[-2])] if bool((s.get("site", {}) as Dictionary).get("far_end", false)) else [pts[0], (pts[0] as Vector2).direction_to(pts[1])]
		"breakwall":
			return [s.pts[0], (s.pts[0] as Vector2).direction_to(s.pts[1])]
	return [s.at, (s.get("dir", Vector2(1, 0)) as Vector2).normalized()]


## Dry ground near its beginning where nothing stands, as level as there is: where the heaps lie and the carriers come to.
func spots(s: Dictionary, n: int) -> Array:
	var b := start(s)
	var shut := HarbourSiteView.outline(s)
	var out := []
	for steep: float in HarbourSite.cfg.look.heap_steep:
		for far: float in HarbourSite.cfg.look.heap_off:
			for turn: float in [180.0, 150.0, 210.0, 120.0, 240.0, 90.0, 270.0]:
				var q: Vector2 = (b[0] as Vector2) + (b[1] as Vector2).rotated(deg_to_rad(turn)) * far
				if PlotField.height(q.x, q.y) < 0.25 or HarbourSiteView.fall(q).length() > steep or Geometry2D.is_point_in_polygon(q, shut) or PiazzaShape.edge_dist(shut, q) < 1.6:
					continue
				if out.any(func(o): return (o as Vector2).distance_to(q) < 3.2) or f.plots.lane_dist(q) < f.plots.half_w + 1.3:
					continue
				if f.plots.houses.any(func(h): return (h.c as Vector2).distance_squared_to(q) < 900.0 and Plots._inside(h.poly, q)):
					continue
				if f.services.any(func(o): return o != s and not (str(o.kind) in ["quay", "pier", "breakwall"]) and (o.at as Vector2).distance_to(q) < (Towns.radius_at(o.at) + 1.0 if Towns.has_piazza(str(o.kind)) else 4.0)):
					continue
				out.append(q)
				if out.size() >= n:
					return out
	return out


## How the ground falls under a heap: metres up for each metre along x and along z, over the 2.4 m it covers.
static func fall(q: Vector2) -> Vector2:
	return Vector2(PlotField.height(q.x + 1.2, q.y) - PlotField.height(q.x - 1.2, q.y), PlotField.height(q.x, q.y + 1.2) - PlotField.height(q.x, q.y - 1.2)) / 2.4


## What its drawing depends on: while this stays the same it is not drawn again.
func key(s: Dictionary) -> String:
	var W: Dictionary = s.site
	var heaps := []
	var waits := HarbourSite.heap(W)
	for g in HarbourSite.GOODS:
		heaps.append(_heap_size(int(waits.get(g, 0))))
	return str(hash([s.kind, s.at, s.get("pts"), s.get("n"), HarbourSite.step(W), heaps, W.get("far_end", false), PlotField.hill, f.plots.lines.size(), f.plots.lane_length()]))


static func _heap_size(n: int) -> int:
	return 0 if n <= 0 else (1 if n <= int(HarbourSite.cfg.look.heap_small) else (2 if n <= int(HarbourSite.cfg.look.heap_big) else 3))


## The words over it: what is being built and how far it is. They change each day; the rest is only drawn again when more of it stands.
func say(root: Node3D, s: Dictionary) -> void:
	var mark := root.get_node_or_null("Mark") as Label3D
	if mark:
		mark.text = str(HarbourSite.cfg.words.mark) % [str(Households.cfg.services[s.kind].name), floori(HarbourSite.share(s.site) * 100.0)]


## Its middle: half way along it.
static func middle(s: Dictionary) -> Vector2:
	if str(s.kind) == "pier":
		var L := Piers.line_of(s, 0.0)
		return (L.at as Vector2) + (L.dir as Vector2) * float(L.len) * 0.5
	return HarbourSite.cut_line(s.pts, 0.5)[-1]


func draw(root: Node3D, s: Dictionary) -> void:
	PropKit.ready()
	Upgrades.ready_cfg()
	Piers.ready()
	Breakwall.ready()
	root.position = Vector3.ZERO
	var p := part(s)
	if not p.is_empty():
		var built := Node3D.new()
		built.name = "Built"
		root.add_child(built)
		match str(s.kind):
			"quay": f.quays().draw(built, p, true)
			"breakwall": f._draw_breakwall(built, p)
			"pier": f._draw_harbour(built, p)
	_stakes(root, s, p)
	if Play.on:
		var mark := Label3D.new()                                # how far it is, over it, as over a house that is ready to move up
		mark.name = "Mark"
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.no_depth_test = true
		mark.pixel_size = float(HarbourSite.cfg.look.mark_size)
		mark.font_size = 64
		mark.outline_size = 12
		mark.modulate = Color(Upgrades.cfg.mark.colour[0], Upgrades.cfg.mark.colour[1], Upgrades.cfg.mark.colour[2])
		var mid := HarbourSiteView.middle(s)
		mark.position = Vector3(mid.x, maxf(0.0, PlotField.height(mid.x, mid.y)) + float(HarbourSite.cfg.look.mark_up), mid.y)
		root.add_child(mark)
		say(root, s)
	var waits := HarbourSite.heap(s.site)
	var at := spots(s, 2)
	var i := 0
	for g in HarbourSite.GOODS:
		var size := _heap_size(int(waits.get(g, 0)))
		if size > 0 and i < at.size():
			var q: Vector2 = at[i]
			var slope := HarbourSiteView.fall(q)
			var where := Vector3(q.x, PlotField.height(q.x, q.y), q.y)
			var heap: Node3D
			var turn := rad_to_deg(atan2((start(s)[1] as Vector2).x, (start(s)[1] as Vector2).y)) + 80.0
			if g == "stone":
				heap = PropKit.add(root, "townsite_stone", where, turn, "Heap%d" % maxi(2, size), {}, float(HarbourSite.cfg.look.heap_scale))   # (the smallest reads as a boulder)
			else:
				heap = PropKit.add(root, "log_pile", where, turn, "Fill%d" % size)
			if heap:                                                 # it lies on the ground as it slopes
				var up := Vector3(-slope.x, 1.0, -slope.y).normalized()
				heap.basis = Basis(Quaternion(Vector3.UP, up)) * heap.basis
			i += 1


## The corners of an outline where a stake must stand: where it turns by more than `turn` over `reach` metres to each side, the sharpest
## first and none nearer than `apart` to another. (A quay's back follows every small bend of the ground: a stake at each stood in a jumble.)
static func corners(ring: PackedVector2Array, reach: float, turn: float, apart: float) -> PackedInt32Array:
	var n := ring.size()
	var walk := func(i: int, way: int) -> Vector2:               # the point `reach` metres along the outline from corner i
		var left := reach
		var at := ring[i]
		for k in n:
			i = posmod(i + way, n)
			var d := at.distance_to(ring[i])
			if d >= left:
				return at.move_toward(ring[i], left)
			left -= d
			at = ring[i]
		return at
	var found := []
	for i in n:
		var a: float = absf((ring[i] - (walk.call(i, -1) as Vector2)).angle_to((walk.call(i, 1) as Vector2) - ring[i]))
		if a > turn:
			found.append([a, i])
	found.sort_custom(func(a, b): return a[0] > b[0] if absf(a[0] - b[0]) > 0.001 else a[1] < b[1])
	var out := PackedInt32Array()
	for c in found:
		var free := true
		for o in out:
			free = free and ring[o].distance_to(ring[c[1]]) >= apart
		if free:
			out.append(c[1])
	out.sort()
	return out


## The founding site's stakes, with a thicker, paler rope, round the part that is still to come, and that part's ground faintly tinted. Out in
## the water each stake stands on a thin pole. None stands against a lane's wall.
func _stakes(root: Node3D, s: Dictionary, p: Dictionary) -> void:
	var ring := HarbourSiteView.outline(s)
	if ring.size() < 3:
		return
	var L: Dictionary = HarbourSite.cfg.look
	var at := PackedVector2Array()                              # a stake at every corner that is one, and evenly between
	var turns := HarbourSiteView.corners(ring, 0.3, 0.5, 0.0) if str(s.kind) == "pier" else HarbourSiteView.corners(ring, 1.5, 0.6, float(L.stake_apart))
	if turns.is_empty():
		turns.append(0)
	for c in turns.size():
		var run := PackedVector2Array([ring[turns[c]]])
		var i := turns[c]
		while true:
			i = (i + 1) % ring.size()
			run.append(ring[i])
			if i == turns[(c + 1) % turns.size()]:
				break
		var long := Quay.length(Array(run))
		if long < 0.05:
			continue
		var n := maxi(1, roundi(long / float(L.stake_every)))
		for k in n:
			at.append(HarbourSite.cut_line(Array(run), float(k) / n)[-1] if k > 0 else run[0])
	var top := func(q: Vector2) -> float: return maxf(PlotField.height(q.x, q.y), float(L.stake_top))
	var big := float(L.stake_size)
	var ropes := MeshBuilder.new()
	for i in at.size():
		var a := at[i]
		var b := at[(i + 1) % at.size()]
		var a_in := _built(s, p, a) or f.plots.lane_dist(a) < f.plots.half_w + float(L.off_lane)
		var b_in := _built(s, p, b) or f.plots.lane_dist(b) < f.plots.half_w + float(L.off_lane)
		var d := (b - a).normalized()
		var ya: float = top.call(a)
		var yb: float = top.call(b)
		if not a_in:
			var yaw := rad_to_deg(atan2(-d.y, d.x))
			PropKit.add(root, "townsite_stake", Vector3(a.x, ya, a.y), yaw, "Stake", {}, big)
			var bed := PlotField.height(a.x, a.y)
			if bed < 0.0:
				var pole := PropKit.add(root, "dock_pile_shaft", Vector3(a.x, ya + 0.1, a.y), 0.0)
				if pole:
					pole.scale = Vector3(float(L.pole), maxf(0.2, ya + 0.4 - bed), float(L.pole))
		if not a_in and not b_in and a.distance_to(b) > 0.1:      # (the last stretch of rope before what stands is let go)
			_rope(ropes, Vector3(a.x, ya + 0.76 * big, a.y), Vector3(b.x, yb + 0.76 * big, b.y))
	_tint(ropes, s, p, ring)
	if ropes.surf.is_empty():
		return
	var rope := StandardMaterial3D.new()
	rope.vertex_color_use_as_albedo = true
	rope.vertex_color_is_srgb = true
	rope.roughness = 1.0
	var tint := StandardMaterial3D.new()
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.albedo_color = Color(L.tint[0], L.tint[1], L.tint[2], L.tint[3])
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tint.render_priority = 1
	var mi := MeshInstance3D.new()
	mi.name = "Marked"
	mi.mesh = ropes.commit({"rope": rope, "tint": tint})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## A rope from one stake to the next, hanging a little: a square strand.
func _rope(mb: MeshBuilder, a: Vector3, b: Vector3) -> void:
	var r := float(HarbourSite.cfg.look.rope_thick) * 0.5
	var C: Array = HarbourSite.cfg.look.rope_colour
	var col := Color(C[0], C[1], C[2])
	var side := Vector3(-(b - a).z, 0.0, (b - a).x).normalized() * r
	var up := Vector3.UP * r
	var was := a
	for k in range(1, 7):
		var t := k / 6.0
		var q := a.lerp(b, t) + Vector3.DOWN * (1.0 - pow(2.0 * t - 1.0, 2.0)) * minf(0.22, a.distance_to(b) * 0.05)
		for e in [[side, up, 1.0], [side, -up, -1.0], [-side, up, 1.0], [-side, -up, -1.0]]:
			mb.quad("rope", was + e[0], q + e[0], q + e[1], was + e[1], (e[0] + e[1]).normalized(), col)
		was = q


## The ground (and water) that is still to be built on, as a thin sheet lying over it.
func _tint(mb: MeshBuilder, s: Dictionary, p: Dictionary, ring: PackedVector2Array) -> void:
	var L: Dictionary = HarbourSite.cfg.look
	var box := Rect2(ring[0], Vector2.ZERO)
	for q in ring:
		box = box.expand(q)
	var step := maxf(1.0, sqrt(box.get_area() / 500.0))
	var lift := func(q: Vector2) -> Vector3: return Vector3(q.x, maxf(PlotField.height(q.x, q.y), 0.0) + float(L.tint_up), q.y)
	for i in ceili(box.size.x / step):
		for j in ceili(box.size.y / step):
			var o := box.position + Vector2(i, j) * step
			if _built(s, p, o + Vector2(step, step) * 0.5):
				continue
			for q in Geometry2D.intersect_polygons(PackedVector2Array([o, o + Vector2(step, 0), o + Vector2(step, step), o + Vector2(0, step)]), ring):
				var T := Geometry2D.triangulate_polygon(q)
				for k in range(0, T.size(), 3):
					mb.tri("tint", lift.call(q[T[k]]), lift.call(q[T[k + 1]]), lift.call(q[T[k + 2]]), Vector3.UP)
