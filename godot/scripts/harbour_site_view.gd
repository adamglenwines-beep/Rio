class_name HarbourSiteView
extends RefCounted
## W1 (plots, checks and cliffs run): a quay, pier or breakwall that is still being built, drawn for plot_field.gd: the part that is paid
## for (the finished thing itself, cut at a share of its length), stakes with a rope round what is still to come, and heaps of the
## stone and timber that wait. Rules in scripts/harbour_site.gd, numbers in data/harbour_site.json.

## K-quay (26 Dec 2026): a quay goes up stone by stone (scripts/quay_laying.gd): its stones are made once, and look() sets how far the work is, each frame.

var f: PlotField
var _work: Array = []                       # the quays being laid now: [the placed thing, its node, QuayLaying, the things on it that have a turn, its heaps, their size, the hundredths last told]


func _init(field: PlotField) -> void:
	f = field


## K-quay: is it shown stone by stone?
static func by_stones(s: Dictionary) -> bool:
	HarbourSite.ready()
	return str(s.kind) == "quay" and QuayLaying.on() or str(s.kind) in ["terrace", "slipway"] or HarbourSite.paced(s.get("site", {}))      # (N11: a boat ramp) (HARB1: a pier and a breakwall)


## K-quay: the ground of a quay that is being laid is dug level as soon as the first stone is there: {"poly"}, or {}.
static func bed(s: Dictionary) -> Dictionary:
	if not by_stones(s):
		return part(s)
	return {"poly": s.poly} if HarbourSite.share(s.site) > 0.0 else {}


## Is less of it standing than it is to be? (K-quay: also one that counts as finished while its last stones go in)
static func growing(s: Dictionary) -> bool:
	return HarbourSite.is_one(s) or HarbourSite.still_laid(s)


## In how many tenths of its length the wall along the water stands (a quay laid stone by stone), or how much of it all stands.
static func step(s: Dictionary) -> int:
	HarbourSite.ready()
	if not by_stones(s):
		return HarbourSite.step(s.site)
	if str(s.kind) == "breakwall":                              # HARB1: its finished stretch
		return floori(HarbourSite.ready_stretch(s) * float(HarbourSite.cfg.steps) + 0.0001)
	if str(s.kind) == "pier":
		return floori(float(HarbourSite.laid(s)[0]) * float(HarbourSite.cfg.steps) + 0.0001)
	var R: Array = QuayLaying.cfg.risen
	var n := float(HarbourSite.cfg.steps)
	return floori(clampf((float(HarbourSite.laid(s)[0]) - float(R[0])) / (float(R[1]) - float(R[0])), 0.0, 1.0) * n + 0.0001)


## The part that stands, as a placed thing of its own; {} = nothing yet. (Of a quay laid stone by stone: as far as its wall stands out of the water.)
static func part(s: Dictionary) -> Dictionary:
	if str(s.kind) == "slipway":                                 # (N11: nobody asks for a part of a boat ramp)
		return {}
	var go := float(step(s)) / float(HarbourSite.cfg.steps)
	if go <= 0.0:
		return {}
	var p := s.duplicate()
	p.erase("site")
	match str(s.kind):
		"quay":
			var c := HarbourSite.cut_quay(s, go, bool((s.get("site", s.get("laying", {})) as Dictionary).get("far_end", false)))
			if c.is_empty():
				return {}
			p.merge(c, true)
		"breakwall":
			p["whole"] = s.pts
			if HarbourSite.paced(s.get("site", {})):
				go = HarbourSite.ready_stretch(s)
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
		"slipway":                                              # N11: from the shore behind its flat part to its foot
			return RampLaying.outline(s)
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
			return Breakwall.dist(p.pts, q) < float(Breakwall.cfg.width) * 0.75 + 0.8   # (at a bend the outline's corner lies further out)
		"pier":
			return (q - (s.at as Vector2)).dot((s.dir as Vector2).normalized()) < ceilf(int(p.laid) * 0.5) * Piers.unit()
	return false


## Where it is begun, and the way from there to what comes next.
static func start(s: Dictionary) -> Array:
	match str(s.kind):
		"quay":
			var pts: Array = s.pts
			return [pts[-1], (pts[-1] as Vector2).direction_to(pts[-2])] if bool((s.get("site", {}) as Dictionary).get("far_end", false)) else [pts[0], (pts[0] as Vector2).direction_to(pts[1])]
		"slipway":                                              # (N11: from the shore: its flat part stands out over the water)
			var back := (s.dir as Vector2).normalized()
			return [(s.at as Vector2) - back * float(s.get("out", 0.0)), back]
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
	if by_stones(s):                                             # K-quay: its stones and its heaps change by themselves (look())
		return str(hash([s.kind, s.at, s.get("pts"), HarbourSite.share(W) > 0.0, W.get("far_end", false), PlotField.hill, f.plots.lines.size(), f.plots.lane_length()]))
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
		mark.text = str(HarbourSite.cfg.words.mark) % [str(Households.cfg.services[s.kind].name), floori(HarbourSite.far(s.site) * 100.0)]


## Its middle: half way along it.
static func middle(s: Dictionary) -> Vector2:
	if str(s.kind) == "pier":
		var L := Piers.line_of(s, 0.0)
		return (L.at as Vector2) + (L.dir as Vector2) * float(L.len) * 0.5
	if str(s.kind) == "slipway":
		return (s.at as Vector2) + (s.dir as Vector2).normalized() * 2.0
	return HarbourSite.cut_line(s.pts, 0.5)[-1]


func draw(root: Node3D, s: Dictionary) -> void:
	PropKit.ready()
	Upgrades.ready_cfg()
	Piers.ready()
	Breakwall.ready()
	root.position = Vector3.ZERO
	var p := part(s)
	var stones := by_stones(s)
	var lay: QuayLaying = null
	if stones:
		if HarbourSite.share(s.site) > 0.0:
			var whole := Node3D.new()
			whole.name = "Built"
			root.add_child(whole)
			match str(s.kind):
				"slipway": lay = f.draw_ramp_works(whole, s)
				"breakwall": lay = f.draw_wall_works(whole, s)
				"pier":
					var all := s.duplicate()
					all["laid"] = true
					f._draw_harbour(whole, all)
				_: lay = f.quays().draw(whole, s, true, true)
		p = {}
	if not p.is_empty():
		var built := Node3D.new()
		built.name = "Built"
		root.add_child(built)
		match str(s.kind):
			"quay": f.quays().draw(built, p, true)                     # (data/quay_build.json on = false)
			"breakwall": f._draw_breakwall(built, p)
			"pier": f._draw_harbour(built, p)
	_stakes(root, s, p, lay)
	if HarbourSite.paced(s.site):                              # HARB1
		WorksYard.draw(self, root, s, f.works_spot(int(s.get("town", 0))))
	var mark := Label3D.new()                                # how far it is, over it, as over a house that is ready to move up
	mark.name = "Mark"
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.fixed_size = true                                     # (as large from far off as from near by: that it was begun is to be seen from anywhere)
	mark.pixel_size = float(HarbourSite.cfg.look.mark_size)
	mark.visibility_range_end = float(HarbourSite.cfg.look.mark_far)
	mark.render_priority = 3
	mark.outline_render_priority = 2
	mark.font_size = 32                                      # (about as large as it is shown: a larger one shown small looks ragged)
	mark.outline_size = 9
	mark.modulate = Color(Upgrades.cfg.mark.colour[0], Upgrades.cfg.mark.colour[1], Upgrades.cfg.mark.colour[2])
	var mid := HarbourSiteView.middle(s)
	mark.position = Vector3(mid.x, maxf(0.0, PlotField.height(mid.x, mid.y)) + float(HarbourSite.cfg.look.mark_up), mid.y)
	root.add_child(mark)
	say(root, s)
	var waits := HarbourSite.heap(s.site)
	var at := spots(s, 2) if str(s.kind) != "slipway" else spots(s, 16).filter((lay as RampLaying).beside_way)      # (N11: not where its steps will come)
	var i := 0
	if stones:                                                  # all three sizes of its heap: look() shows the one that fits
		var heaps := []
		for size in ([2, 3] if not at.is_empty() and not HarbourSite.paced(s.site) else []):      # (HARB1: what waits lies in the roped yard)
			heaps.append(_heap(root, s, "stone", size, at[0]))
		_begin(s, root, lay, heaps)
		return
	for g in HarbourSite.GOODS:
		var size := _heap_size(int(waits.get(g, 0)))
		if size > 0 and i < at.size():
			_heap(root, s, g, size, at[i])
			i += 1


## A heap of what waits, as large as `size` says (1 to 3), on the ground at q.
func _heap(root: Node3D, s: Dictionary, g: String, size: int, q: Vector2) -> Node3D:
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
	return heap


## ---- K-quay: stone by stone

## Its stones have been drawn under `root`: from now on look() shows how far they are.
func _begin(s: Dictionary, root: Node3D, lay: QuayLaying, heaps := []) -> void:
	_work = _work.filter(func(w): return is_instance_valid(w[1]) and w[1] != root and not (w[1] as Node).is_queued_for_deletion() and w[0].at != s.at)
	_work.append([s, root, lay, QuayLaying.turned(root), heaps, -1, -1])
	_show(_work[-1])


## A quay the rules count as finished, whose last stones are still being laid.
func draw_last(root: Node3D, s: Dictionary) -> void:
	_begin(s, root, f.quays().draw(root, s, false, true))


## Each frame: how far each quay is. When the last stone lies, the finished quay takes the place of the one in stones.
func look() -> void:
	f.ramps_done()                                               # N11
	for i in range(_work.size() - 1, -1, -1):
		var w: Array = _work[i]
		if not is_instance_valid(w[1]) or (w[1] as Node).is_queued_for_deletion():
			_work.remove_at(i)
			if not f.services.has(w[0]) and str(w[0].kind) == "quay":                         # (taken away before it was finished)
				f.quays().laid(w[0])
			if not f.services.has(w[0]) and str(w[0].kind) == "breakwall":
				f.wall_works_over(w[0])
			continue
		if str(w[0].kind) != "slipway" and not HarbourSite.is_one(w[0]) and not HarbourSite.still_laid(w[0]):
			_work.remove_at(i)
			for c in (w[1] as Node).get_children():
				c.free()
			match str(w[0].kind):
				"breakwall":
					f._draw_breakwall(w[1], w[0])
					f.wall_works_over(w[0])
				"pier": f._draw_harbour(w[1], w[0])
				_:
					f.quays().draw(w[1], w[0])
					f.quays().laid(w[0])
			f._moored_sig = ""                                   # (now the boats may tie up to it)
			continue
		_show(w)
		if HarbourSite.is_one(w[0]) and HarbourSite.paced(w[0].site):      # HARB1: the masons between the yard and the work
			WorksYard.walk(f, w[0])


func _show(w: Array) -> void:
	var s: Dictionary = w[0]
	var L := HarbourSite.laid(s)
	if (HarbourSite.timed(s) or HarbourSite.is_one(s) and HarbourSite.paced(s.site)) and w[6] != floori(float(L[0]) * 100.0):      # N11: how far it is, over it, as it goes on
		w[6] = floori(float(L[0]) * 100.0)
		say(w[1], s)
	if w[2] == null and not (w[3] as Array).is_empty():          # HARB1: a pier: whole pieces only
		var g := maxf(float(L[2]) * float(QuayLaying.cfg.settle), 0.0002)
		QuayLaying.turn_things(lerpf(float(L[3]), float(L[1]) + g, float(L[4])), float(L[3]), float(L[1]), g, w[3])
	if w[2] != null:
		var lay: QuayLaying = w[2]
		if lay.left:
			lay.more(float(QuayLaying.cfg.each_frame_ms))
		var grow := maxf(float(L[2]) * float(QuayLaying.cfg.settle), 0.0002)
		lay.go(lerpf(float(L[3]), float(L[1]) + grow, float(L[4])), float(L[3]), float(L[1]), grow, w[3])      # (the last stone has come down when the time is up)
	if not (w[4] as Array).is_empty() and HarbourSite.is_one(s):
		var size := (3 if float(L[0]) < 0.4 else (2 if float(L[0]) < 0.85 else 0)) if HarbourSite.timed(s) else _heap_size(ceili(int(s.site.get("stone", 0)) - float(L[0]) * int(s.site.price.stone) - 0.001))
		if size != int(w[5]):
			w[5] = size
			for k in 2:
				(w[4][k] as Node3D).visible = size > 0 and maxi(2, size) == k + 2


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


## The founding site's stakes, with a thicker, paler rope, round the part that is still to come. Out in
## the water each stake stands on a thin pole. None stands against a lane's wall.
func _stakes(root: Node3D, s: Dictionary, p: Dictionary, lay: QuayLaying = null) -> void:
	var ring := HarbourSiteView.outline(s)
	if ring.size() < 3:
		return
	var L: Dictionary = HarbourSite.cfg.look
	var turns_ := lay != null or str(s.kind) == "pier" and HarbourSiteView.by_stones(s) and HarbourSite.share(s.site) > 0.0      # (each is pulled out when the work comes to it)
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
	var top := func(q: Vector2) -> float: return maxf(PlotField.height(q.x, q.y) if lay == null else PlotField.height_raw(q.x, q.y), float(L.stake_top))   # (K-quay: its bed is dug: beside it the ground lies as it did)
	var big := float(L.stake_size)
	var ropes := MeshBuilder.new()
	var n_at := at.size()
	var gone := []                                              # no stake here: it stands already, or a lane's wall is there
	for q in at:
		gone.append(_built(s, p, q) or f.plots.lane_dist(q) < f.plots.half_w + float(L.off_lane))
	var tied := []                                              # a rope from this one to the next
	for i in n_at:
		tied.append(not gone[i] and not gone[(i + 1) % n_at] and at[i].distance_to(at[(i + 1) % n_at]) > 0.1)
	for i in n_at:
		var a := at[i]
		var b := at[(i + 1) % n_at]
		var d := (b - a).normalized()
		var ya: float = top.call(a)
		var yb: float = top.call(b)
		if tied[i] or tied[i - 1]:                                # (a stake no rope comes to is left out)
			var yaw := rad_to_deg(atan2(-d.y, d.x))
			var stake := PropKit.add(root, "townsite_stake", Vector3(a.x, ya, a.y), yaw, "Stake", {}, big)
			var bed := PlotField.height(a.x, a.y) if lay == null else PlotField.height_raw(a.x, a.y)
			if turns_ and stake:                              # K-quay: it is pulled out when the stones come to it
				QuayLaying.at_turn(stake, _gone_at(s, lay, a), true)
			if bed < 0.0:
				var pole := PropKit.add(root, "dock_pile_shaft", Vector3(a.x, ya + 0.1, a.y), 0.0)
				if pole:
					pole.scale = Vector3(float(L.pole), maxf(0.2, ya + 0.4 - bed), float(L.pole))
					if turns_:
						QuayLaying.at_turn(pole, _gone_at(s, lay, a), true)
		if tied[i]:                                              # (the last stretch of rope before what stands is let go)
			if turns_:
				ropes = MeshBuilder.new()
			_rope(ropes, Vector3(a.x, ya + 0.76 * big, a.y), Vector3(b.x, yb + 0.76 * big, b.y))
			if turns_:
				QuayLaying.at_turn(_marked(root, ropes), minf(_gone_at(s, lay, a), _gone_at(s, lay, b)), true)
	if not turns_ and not ropes.surf.is_empty():
		_marked(root, ropes)


## K-quay: when the stones come to a stake: the wall, where it stands at the water; the paving elsewhere.
func _gone_at(s: Dictionary, lay: QuayLaying, q: Vector2) -> float:
	if lay is RampLaying:                                         # N11
		return (lay as RampLaying).stake(q)
	if lay is WallLaying:                                         # HARB1
		return lay.number(lay.turn(Vector3(q.x, 0.0, q.y), QuayLaying.WALL))
	if str(s.kind) == "pier":
		return clampf((q - (s.at as Vector2)).dot((s.dir as Vector2).normalized()) / Piers.length(int(s.n)), 0.001, 0.98)
	var wet := PlotField.height_raw(q.x, q.y) < float(s.y_deck) - 0.4
	return maxf(0.001, lay.number(lay.turn(Vector3(q.x, float(s.y_deck) - (0.8 if wet else 0.0), q.y), QuayLaying.WALL if wet else QuayLaying.PAVING)))


func _marked(root: Node3D, ropes: MeshBuilder) -> MeshInstance3D:
	var rope := StandardMaterial3D.new()
	rope.vertex_color_use_as_albedo = true
	rope.vertex_color_is_srgb = true
	rope.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.name = "Marked"
	mi.mesh = ropes.commit({"rope": rope})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi


## A rope from one stake to the next, hanging a little: a square strand.
func _rope(mb: MeshBuilder, a: Vector3, b: Vector3, thick := 0.0) -> void:    # (ST1: thinner round stairs)
	var r := (thick if thick > 0.0 else float(HarbourSite.cfg.look.rope_thick)) * 0.5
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
