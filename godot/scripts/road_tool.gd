extends RefCounted
## KA3 piece 6 (27 Dec 2026, Adam's photo 22: "drawing road to piazza is currently unclear where it will connect"): where a road that is being drawn joins what stands,
## and what one sees of it before the click. to() is asked by the click and by the preview, so that both always say the same. The road is shown at the heights it will
## have, from the same sums as a standing lane's (Meets.trial, LaneHeights.one). Numbers and words: data/meets.json. Used by preload, without a class_name.

const Meets := preload("res://scripts/meets.gd")
const LaneHeights := preload("res://scripts/lane_heights.gd")
const BAR := Color(1.0, 0.85, 0.2, 0.95)
const ROAD := Color(1, 1, 1, 0.45)
const RIM := Color(1.0, 0.95, 0.75, 0.8)

var f: PlotField
var says := ""                             # how the road under the pointer joins, for the line of help
var last := {}                             # the last trial (for the checks): {"line", "ys", "tilt", "gates", "opens", "rims"}
var _last_key := 0


func _init(field: PlotField) -> void:
	Meets.ready()
	f = field


## The record of the town as it stands, asked once a frame: finding out that it is still right costs as much as all the rest here.
var _rec: Meets = null
var _rec_for := []
func _record() -> Meets:
	var now := [Engine.get_process_frames(), f.plots.paths.size(), f.plots.lines.size(), f.services.size()]
	if _rec == null or now != _rec_for:
		_rec = f.meets()
		_rec_for = now
	return _rec


## Quays that are still being laid: they catch by their planned outline.
func _sites() -> Array:
	var out := []
	for s in f.services:
		if s.has("site") and str(s.kind) == "quay" and s.has("poly"):
			out.append([s.at, PackedVector2Array(s.poly), float(s.get("y_deck", PlotField.harbour_cfg().deck_above_water))])
	return out


## Is p on a quay, one that is being laid as well?
func on_quay(p: Vector2) -> bool:
	for s in f.services:
		if str(s.kind) == "quay" and s.has("poly") and (s.at as Vector2).distance_to(p) < float(s.get("far", 60.0)) + 2.0 and Geometry2D.is_point_in_polygon(p, PackedVector2Array(s.poly)):
			return true
	return false


## Where the road goes when the pointer is at p: {"kind": close, end, entrance, lane, edge or free; "point"; "pts": the road's points with this one; "refuse": why not; "words"; "edge": Meets.catch()}.
## In this order: its own start, a lane's end, the foot of a ramp, a lane, the edge of a piazza or quay, free.
func to(p: Vector2) -> Dictionary:
	var had: Array = f.drawing
	var from: Vector2 = had[-1] if not had.is_empty() else Vector2.INF
	var out: Dictionary = f.plots.snap(p, had)
	out["pts"] = had.duplicate()
	if out.kind == "close":
		return out
	var M := _record() if PlotField.hill else null
	if out.kind == "lane":
		var foot := f.ramps().lead(p)
		if not foot.is_empty():
			out.kind = "entrance"
			out.point = foot.point
			out["words"] = str(foot.words)
	if out.kind == "free":
		var lead := f.entrance_lead(out.point, f.cart_mode)      # plan P2: a model piazza takes roads at its entrances only; R2: a ramp's foot
		if lead.has("refuse"):
			out["refuse"] = str(lead.refuse)
		elif lead.has("point"):
			out.kind = "entrance"
			out.point = lead.point
			out["words"] = str(lead.words)
	if M != null and (out.kind == "free" and not out.has("refuse") or out.kind in ["lane", "end"] and _well_in(M, out.point)):
		var e: Dictionary = M.catch(p, from, _sites())
		if not e.is_empty():
			out.kind = "edge"
			out.point = e.point
			out["edge"] = e
	if out.kind == "free" and not f.cart_mode and M != null:   # TERR1: near stairs: if it ends here, it ends at their first step (PlotField.route_round)
		var s: Array = f.stairs().joins.near(out.point, from)
		if not s.is_empty():
			out["stairs"] = s
	if had.size() == 1 and M != null:                          # it began at an edge: straight out from there first
		var e0: Dictionary = M.catch(from, Vector2.INF, _sites())
		if not e0.is_empty() and (e0.point as Vector2).distance_to(from) < 0.05:
			_turn(out.pts, from, out.point, e0.way)
	if out.has("edge") and from != Vector2.INF:
		_turn(out.pts, out.point, from, out.edge.way)
	(out.pts as Array).append(out.point)
	return out


## A lane's stored end may lie well inside a paving: a road is led to the edge there.
func _well_in(M: Meets, p: Vector2) -> bool:
	var n := M.paving_at(p)
	return n >= 0 and Meets._off(M.surf[n].ring, p) > 0.6


## A road that would come to an edge (at `at`, way = out from it) from `other` at a sharp angle gets a point straight before it.
func _turn(pts: Array, at: Vector2, other: Vector2, way: Vector2) -> void:
	var by := float(Meets.cfg.catch_turn)
	var off := other - at
	if off.length() > by + 1.0 and off.normalized().dot(way) < sin(deg_to_rad(float(Meets.cfg.slant))) and off.normalized().dot(way) > -0.1:
		pts.append(at + way * by)


## The road through `pts` (as route_round gave them) as it will lie: see `last`.
func trial(pts: Array, closed: bool) -> Dictionary:
	if not PlotField.hill or pts.size() < 2:
		return {}
	var M := _record()
	var key := hash([pts, closed, f.cart_mode, f._meets_key])
	if key == _last_key and not last.is_empty():
		return last
	_last_key = key
	var step := float(f.plots.cfg.lane.sample_step)
	var own := Plots.smooth(pts, closed, step)
	var box := Quay.box_of(own).grow(9.0)
	var rims := {}
	var ends := {}
	for s in f.services:                                       # the piazzas it comes near: a corner of theirs moves to it (PlotField._shape_piazzas)
		if s.has("site") or not Towns.has_piazza(str(s.kind)) or not s.has("piazza_base") or not s.has("pad_y") or not f.piazza_model(s).is_empty() or not box.grow(Towns.radius_at(s.at) * 1.6).has_point(s.at):
			continue
		var near := Rect2(s.at, Vector2.ZERO).grow(Towns.radius_at(s.at) * 1.6 + 9.0)      # (a lane far from it cannot come in: left empty, so that the others keep their numbers)
		var came := f.piazza_lanes().map(func(l: PackedVector2Array): return l if Quay.box_of(l).intersects(near) else PackedVector2Array())
		came.append(own)
		var ents: Array = f.piazza_ents(s, came)
		if not Ramps.made.is_empty():
			ents = f.ramps().with_came_in(s, ents)
		if not ents.any(func(e): return int(e.get("lane", e.get("by", -1))) == came.size() - 1):
			continue
		var met := f.piazza_met(s.piazza_base, s.at, ents)
		var t: Dictionary = s.duplicate()
		t["lane_entries"] = met[1]
		var rim: PackedVector2Array = f.pad_of(s.at, float(s.pad_y), met[0]).poly
		rims[s.at] = [rim, t, f.pad_flight_places(t, rim)]
		for e in met[1]:                                        # (one that stopped short is drawn on to its corner)
			if int(e[4]) == came.size() - 1 and not closed:
				ends[-1 if int(e[5]) > 0 else 0] = Vector2(float(e[0]), float(e[1]))
	if not ends.is_empty():
		pts = pts.duplicate()
		if ends.has(0):
			pts.push_front(ends[0])
		if ends.has(-1):
			pts.push_back(ends[-1])
		own = Plots.smooth(pts, closed, step)
	if own.size() < 2:
		return {}
	var L := f.plots._line(own, closed)
	L["cart"] = f.cart_mode
	var T: Meets = Meets.trial(M, L, rims)
	var feet: Array = f.ramps().lane_feet()
	var H := LaneHeights.one(f, T, feet)
	var tilts := {0: H.tilt}
	var ys: PackedFloat32Array = f._led_to_ramps([H.ys], feet, tilts, [L])[0]
	last = {"line": L, "ys": ys, "tilt": tilts.get(0, PackedFloat32Array()), "gates": H.gates, "opens": T.opened(ys, H.tilt), "rims": rims, "on": T.inside(T.lines.size() - 1), "M": T}
	return last


## The road under the pointer, drawn into mb. R = to(), closed = it goes back to its start.
func preview(mb: MeshBuilder, pts: Array, closed: bool, R: Dictionary) -> void:
	var T := trial(pts, closed)
	says = ""
	if T.is_empty():
		f._ribbon(mb, Plots.smooth(pts, closed, 0.5), f.plots.half_w, 0.1, ROAD)
		return
	var L: Dictionary = T.line
	var p: PackedVector2Array = L.pts
	var hw: float = f.plots.half_w
	for i in p.size() - 1:
		if T.on[i] >= 0 and T.on[i + 1] >= 0:                   # (it lies on a paving there: that stays as it is)
			continue
		var c := []
		for k: int in [i, i + 1]:
			for sd: float in [-1.0, 1.0]:
				var y: float = T.ys[k] + (sd * hw * float(T.tilt[k]) if k < T.tilt.size() else 0.0)
				var q := p[k] + (L.nrm[k] as Vector2) * hw * sd
				c.append(Vector3(q.x, maxf(maxf(y, f.height(q.x, q.y)), 0.0) + 0.14, q.y))      # (where it will be cut into the hill it lies on the ground: else one does not see it)
		mb.quad("preview", c[0], c[1], c[3], c[2], Vector3.UP, ROAD)
	for at_ in T.rims:                                          # the piazza's edge as it will be
		var rim: PackedVector2Array = T.rims[at_][0]
		_outline(mb, rim, float(T.rims[at_][1].pad_y) + 0.16, 0.07, RIM)
	for g in T.opens:
		if T.M.surf[g.a].has("firm") or T.M.surf[g.a].k == "lane" and g.how == "level":
			_bar(mb, g.posts[0], g.posts[1], maxf(maxf(g.ya[0], g.yb[0]), 0.0) if g.how == "level" else maxf(float(g.ya[0]), 0.0), T.M.surf[g.a].has("firm"))
	for g in T.gates:
		var S: Dictionary = T.M.surf[g.on]
		var name := "piazza" if S.k == "piazza" else "quay"
		var at_end: bool = int(g.i) > p.size() / 2
		var w := ""
		match str(g.how):
			"level":
				w = "Joins the %s, level." % name
			"foot":
				var st: Array = g.flight
				_flight(mb, st[2], st[3], float(int(st[4])) * float(Levelling.cfg.step_tread), float(Levelling.cfg.step_width) * 0.5, float(S.y), float(st[1]))
				w = "Joins the piazza, %d steps up." % int(st[4])
			"steps":
				w = "Joins the %s, %s." % [name, _steps(float(g.dh), float(Levelling.cfg.step_rise), "")]
				if name == "quay":                                 # O1: where the road's own steps will lie
					var from := int(g.i)
					var to_ := from
					while from + int(g.go) >= 0 and from + int(g.go) < p.size() and absf(T.ys[from + int(g.go)] - T.ys[from]) <= PlotField.STEP_GRADE * p[from].distance_to(p[from + int(g.go)]) and p[from].distance_to(p[g.i]) < float(g.get("flat", 0.0)) + 1.0:
						from += int(g.go)
					to_ = from
					while to_ + int(g.go) >= 0 and to_ + int(g.go) < p.size() and absf(T.ys[to_ + int(g.go)] - T.ys[to_]) > PlotField.STEP_GRADE * p[to_].distance_to(p[to_ + int(g.go)]):
						to_ += int(g.go)
					if to_ != from:
						_flight(mb, p[to_], (p[from] - p[to_]).normalized(), p[to_].distance_to(p[from]), hw, T.ys[to_], T.ys[from])
			"drop":
				var W: Dictionary = Quay.cfg.walk
				var dh: float = float(g.dh) + T.M.lane_y(g.on) - float(S.y)      # over its paving, as its steps are counted (QuayTool._flight_at)
				var n := maxi(1, ceili(absf(dh) / float(W.rise)))
				var a: Vector2 = p[g.i]
				var way := Vector2.ZERO
				for o in T.opens:
					if o.a == g.on and o.get("i", -1) == g.i:
						a = o.at
						way = -(o.way as Vector2)
				if way != Vector2.ZERO and dh > 0.0:
					_flight(mb, a, way, n * float(W.tread), float(W.half), float(S.y) + dh, float(S.y))
				w = "Joins the quay, %s." % _steps(dh, float(W.rise), "")
		if w != "" and (at_end or says == ""):
			says = w
	if R.has("stairs"):
		says = str(f.stairs().joins.cfg().words)
		var side := (R.stairs[1] as Vector2).orthogonal() * float(R.stairs[3])
		_bar(mb, (R.stairs[0] as Vector2) + side, (R.stairs[0] as Vector2) - side, float(R.stairs[2]), false)
	elif R.has("edge") and R.edge.has("flight"):
		says = "Joins the steps of the %s." % str(R.edge.k)
	elif R.has("edge") and bool(R.edge.site):
		says = "Joins the quay that is being built."
		_across(mb, R.edge)


static func _steps(dh: float, rise: float, more: String) -> String:
	var n := maxi(1, ceili(absf(dh) / rise))
	return "%d step%s %s%s" % [n, "" if n == 1 else "s", "down" if dh > 0.0 else "up", more]


## Where a road would begin (nothing is drawn yet): the bar as wide as its opening.
func start(mb: MeshBuilder, R: Dictionary) -> void:
	says = ""
	if R.has("edge"):
		_across(mb, R.edge)
		says = "A road begins here, at the %s's edge." % str(R.edge.k)


func _across(mb: MeshBuilder, e: Dictionary) -> void:
	var side := (e.way as Vector2).orthogonal() * f.plots.half_w
	_bar(mb, (e.point as Vector2) + side, (e.point as Vector2) - side, float(e.y), true)


## A bright bar over an opening, and the block at each of its corners.
func _bar(mb: MeshBuilder, a: Vector2, b: Vector2, y: float, posts: bool) -> void:
	var t := (b - a).normalized()
	var n := t.orthogonal() * 0.2
	mb.quad("preview", _v(a - n, y + 0.2), _v(a + n, y + 0.2), _v(b + n, y + 0.2), _v(b - n, y + 0.2), Vector3.UP, BAR)
	if posts:
		var B: Array = Meets.cfg.block
		for q: Vector2 in [a - t * float(B[0]) * 0.5, b + t * float(B[0]) * 0.5]:
			mb.box("preview", Vector3(q.x, y + 0.2, q.y), Vector3(float(B[0]), 0.4, float(B[1])), Basis(Vector3(t.x, 0, t.y), Vector3.UP, Vector3(t.x, 0, t.y).cross(Vector3.UP)), BAR)


func _outline(mb: MeshBuilder, ring: PackedVector2Array, y: float, half: float, col: Color) -> void:
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var n := (b - a).normalized().orthogonal() * half
		mb.quad("preview", _v(a - n, y), _v(a + n, y), _v(b + n, y), _v(b - n, y), Vector3.UP, col)


## A flight of steps as it will be: its outline and its steps as lines.
func _flight(mb: MeshBuilder, top: Vector2, way: Vector2, long: float, half: float, y: float, y1: float) -> void:
	var side := way.orthogonal() * half
	var foot := top + way * long
	for s: float in [-1.0, 1.0]:
		var n := side.normalized() * 0.09
		mb.quad("preview", _v(top + side * s - n, y + 0.2), _v(top + side * s + n, y + 0.2), _v(foot + side * s + n, y1 + 0.2), _v(foot + side * s - n, y1 + 0.2), Vector3.UP, BAR)
	var n := maxi(1, roundi(long / 0.33))
	for k in n + 1:
		var c := top.lerp(foot, float(k) / n)
		var h := lerpf(y, y1, float(k) / n) + 0.2
		mb.quad("preview", _v(c - side - way * 0.04, h), _v(c + side - way * 0.04, h), _v(c + side + way * 0.04, h), _v(c - side + way * 0.04, h), Vector3.UP, BAR)


static func _v(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)
