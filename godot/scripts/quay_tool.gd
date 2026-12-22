class_name QuayTool
extends RefCounted
## Q1 (stone and quay run): the Quay tool, and the quays that stand, for plot_field.gd: what the player clicks, the preview, building
## and taking away. Rules in scripts/quay.gd, drawing in scripts/quay_stone.gd, numbers and words in data/quay.json.

var f: PlotField
var pts := []                               # the corners clicked so far
var plan := {}                              # what would be built of them
var _hover := Vector2.INF                   # ... with the pointer as the next corner
var _hover_plan := {}


func _init(field: PlotField) -> void:
	f = field
	Quay.ready()


static func deck() -> float:
	return float(PlotField.harbour_cfg().deck_above_water)


func standing() -> Array:
	return f.services.filter(func(s): return str(s.kind) == "quay" and s.has("poly"))


## The quay a spot is on (or within `near` metres of), or {}.
func at(p: Vector2, near := 0.0) -> Dictionary:
	for s in standing():
		if (s.at as Vector2).distance_to(p) < float(s.get("far", 60.0)) + near and Quay.away(s.poly, p) <= near:
			return s
	return {}


## The way out to sea from a spot on a quay's edge (square to it), or ZERO.
func seaward(p: Vector2) -> Vector2:
	for s in standing():
		if (s.at as Vector2).distance_to(p) > float(s.far) + 1.0:
			continue
		var best := 0.6
		var way := Vector2.ZERO
		for i in s.pts.size() - 1:
			var d: float = Geometry2D.get_closest_point_to_segment(p, s.pts[i], s.pts[i + 1]).distance_to(p)
			if d < best:
				best = d
				way = ((s.pts[i + 1] as Vector2) - s.pts[i]).normalized().orthogonal()
				if Geometry2D.is_point_in_polygon(p + way * 0.8, PackedVector2Array(s.poly)):
					way = -way
		if way != Vector2.ZERO:
			return way
	return Vector2.ZERO


## Where a ramp leaves a quay its edge has no cap stones: [[middle, half width], ...]
func gaps(s: Dictionary) -> Array:
	var out := []
	for o in f.services:
		if str(o.kind) == "slipway" and not o.has("site") and Quay.away(s.poly, o.at) < 0.8:
			out.append([o.at, float(PlotField.harbour_cfg().slipway.join.half)])
	return out


## What Quay.plan asks. `but` = a quay left out (when it is drawn again).
func world(mid: Vector2, far: float, but := {}) -> Dictionary:
	var C := Quay.cfg
	var keep := float(C.keep)
	var list := []                                            # [outline, its box, name]
	var add := func(poly: Array, name: String) -> void:
		var p := PackedVector2Array(poly)
		var box := Rect2(p[0], Vector2.ZERO)
		for q in p:
			box = box.expand(q)
		if box.grow(1.0).has_point(mid) or Rect2(mid - Vector2.ONE * far, Vector2.ONE * far * 2.0).intersects(box):
			list.append([p, box, name])
	for h in f.plots.houses:
		if not Play.on or h.has("pid") or h.has("of_pid") or Play.is_approved(h) or str(h.get("kind", "")) == "annex":
			add.call(_grown(h.poly, keep), "house")
	for id in Play.fixed:
		if Play.fixed[id].has("poly"):
			add.call(_grown(Play.fixed[id].poly, keep), "plot you approved")
	for s in f.services:
		if s == but:
			continue
		var kind := str(s.kind)
		var name := str((Households.cfg.services.get(kind, {}) as Dictionary).get("name", kind))
		if Towns.has_piazza(kind):
			var m := (float(Levelling.cfg.margin) if s.has("pad_y") else 0.0) + float(C.lane_keep)
			var ring := []
			for k in 48:
				ring.append((s.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * (Towns.rim(s.at, TAU * k / 48.0) + m))
			add.call(ring, "piazza")
		elif kind in ["dock", "pier"]:
			for q in Piers.shapes(Piers.line_of(s, PlotField.dock_length() - Piers.head()), 0.1):
				add.call(q, name)
		elif kind == "breakwall":
			for q in Breakwall.shapes(s.pts, 0.1):
				add.call(q, name)
		elif kind == "quay":
			add.call(s.poly, name)
		elif kind == "slipway":
			var d: Vector2 = (s.dir as Vector2).normalized()
			var side := d.orthogonal() * (float(f.harbour_cfg().slipway.join.half) + 0.12)
			add.call([(s.at as Vector2) - d * 1.0 - side, (s.at as Vector2) - d * 1.0 + side, (s.at as Vector2) + d * 9.0 + side, (s.at as Vector2) + d * 9.0 - side], name)
			var r := f._ramp_run(s)                              # and its stone way in
			add.call(Array(RampJoin.shape(r, float(f.harbour_cfg().slipway.join.half) + 0.1)), name)
		else:
			add.call(PlotField.service_shape(s, keep), name)
	var lanes := []
	var hw := f.plots.half_w + float(C.lane_keep)
	for L in f.plots.lines:
		var p: PackedVector2Array = L.pts
		for i in p.size() - 1:
			if Geometry2D.get_closest_point_to_segment(mid, p[i], p[i + 1]).distance_to(mid) < far + hw:
				lanes.append([p[i], p[i + 1]])
	return {
		"ground": func(p: Vector2) -> float:
			if not but.is_empty() and Geometry2D.is_point_in_polygon(p, PackedVector2Array(but.poly)):
				return PlotField.height_raw(p.x, p.y)
			return PlotField.height(p.x, p.y),
		"stop": func(p: Vector2) -> String:
			for e in list:
				if (e[1] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, e[0]):
					return e[2]
			for l in lanes:
				if Geometry2D.get_closest_point_to_segment(p, l[0], l[1]).distance_squared_to(p) < hw * hw:
					return "lane"
			return ""}


static func _grown(poly: Array, by: float) -> Array:
	var g := Geometry2D.offset_polygon(PackedVector2Array(poly), by, Geometry2D.JOIN_MITER)
	return Array(g[0]) if not g.is_empty() else poly


func look(p: Array) -> Dictionary:
	if p.size() < 2:
		return {}
	var mid := Vector2.ZERO
	for q in p:
		mid += q / float(p.size())
	var far := 0.0
	for q in p:
		far = maxf(far, mid.distance_to(q))
	return Quay.plan(p, deck(), world(mid, far + float(Quay.cfg.deep_most) + 3.0))


## Why this quay may not be built ("" = it may), with its price and the harbours checked too.
func check(P: Dictionary, final := false) -> String:
	if P.is_empty() or str(P.why) != "":
		return str(P.get("why", Quay.cfg.words.first))
	var c := Quay.cost(float(P.area))
	if Play.on:
		var b := Towns.book(f.owner_town(P.pts[0], true))
		var who := str(b.name) if str(b.name) != "" else "The town"
		if int(c.stone) > int(b.stock.get("stone", 0)):
			return str(Quay.cfg.words.stone) % [who, int(c.stone), int(b.stock.get("stone", 0))]
		if int(c.coin) > int(b.purse):
			return str(Quay.cfg.words.coin) % [who, int(c.coin), int(b.purse)]
	if final and f.sea_shut_by(Quay.parts(P.poly, float(Quay.cfg.boats_keep))):
		return str(Quay.cfg.words.shut)
	return ""


func drawing() -> bool:
	return f.tool == "place" and f.place_kind == "quay"


func click() -> void:
	if not Quay.on():
		f.note = str(Quay.cfg.words.off)
	elif pts.is_empty():
		var h := PlotField.height(f._hover.x, f._hover.y)
		if h > float(Quay.cfg.edge_land):
			_say(str(Quay.cfg.words.inland))
		elif h < -float(Quay.cfg.max_depth):
			_say(str(Quay.cfg.words.deep))
		else:
			pts = [f._hover]
			f.note = str(Quay.cfg.words.next)
	elif (pts[-1] as Vector2).distance_to(f._hover) < float(Quay.cfg.least_run):
		_say(str(Quay.cfg.words.short) % [int(Quay.cfg.least_m), int(Quay.cfg.least_run)])
	else:
		pts.append(f._hover)
		plan = look(pts)
		f.note = words(plan)
	f._draw_preview()
	f._status()


func words(P: Dictionary) -> String:
	if P.is_empty():
		return str(Quay.cfg.words.next)
	var why := check(P)
	var c := Quay.cost(float(P.area))
	if float(P.area) <= 0.0:
		return why
	return str(Quay.cfg.words.preview) % [float(P.len), float(P.area), int(c.stone), int(c.coin), why if why != "" else str(Quay.cfg.words.next)]


func _say(t: String) -> void:
	f.note = t
	if f.game_ui:
		f.game_ui.toast(t)


## Enter or a right-click: build it, if it may be built. False when none was begun.
func finish() -> bool:
	if not drawing() or pts.is_empty():
		return false
	if pts.size() < 2:
		pts = []
		f._draw_preview()
		return true
	plan = look(pts)
	var why := build(plan)
	if why != "":
		_say(why)
		f._status()
	return true


## Build it. Returns why not, or "".
func build(P: Dictionary) -> String:
	var why := check(P, true)
	if why != "":
		return why
	var tid: int = f.owner_town(P.pts[0], true) if Play.on else 0
	var c := Quay.cost(float(P.area))
	var mid := Vector2.ZERO
	for q in P.poly:
		mid += q / float(P.poly.size())
	var far := 0.0
	for q in P.poly:
		far = maxf(far, mid.distance_to(q))
	var placed := {"kind": "quay", "at": mid, "y": 0.0, "y_deck": deck(), "pts": (P.pts as Array).duplicate(), "poly": (P.poly as Array).duplicate(), "far": far, "area": P.area, "town": tid, "level": 1}
	if Play.on:
		var b := Towns.book(tid)
		if Origins.on:
			Origins.spend(b, int(c.stone))
		b.stock["stone"] = int(b.stock.get("stone", 0)) - int(c.stone)
		b.purse = int(b.purse) - int(c.coin)
		Records.note(int(b.id), "stone", "building", int(c.stone))
		Records.note(int(b.id), "coin", "building", int(c.coin))
		placed["paid"] = c.duplicate()
	f.services.append(placed)
	f._save_services()
	f.quays_changed()
	pts = []
	plan = {}
	_hover_plan = {}
	_say(str(Quay.cfg.words.built) % [float(P.area), int(c.stone), int(c.coin)])
	if Households.on:
		f.refresh(false)
	else:
		f.services_changed()
	return ""


## What stands on a quay or starts from it ("" = nothing), so it cannot be taken away yet.
func holds(s: Dictionary) -> String:
	for o in f.services:
		if o == s or Towns.is_well(str(o.kind)) or str(o.kind) == "quay":
			continue
		if str(o.kind) in ["dock", "pier", "slipway", "dockhouse"] and Quay.away(s.poly, o.at) < 0.8 or Geometry2D.is_point_in_polygon(o.at, PackedVector2Array(s.poly)):
			return str(Households.cfg.services[o.kind].name)
	return ""


func undo() -> bool:
	if not drawing() or pts.is_empty():
		return false
	pts.pop_back()
	plan = look(pts)
	_hover_plan = {}
	f._draw_preview()
	f._status()
	return true


func drop() -> void:
	pts = []
	plan = {}
	_hover_plan = {}


func again() -> bool:
	if not drawing() or pts.is_empty():
		return false
	drop()
	f.note = str(Quay.cfg.words.gave) + str(Quay.cfg.words.first)
	f._draw_preview()
	f._status()
	return true


## The quay being drawn: its paving tinted white where it may be built and red where not, its edge as a line.
func preview(mb: MeshBuilder) -> void:
	var lift := deck() + 0.12
	var ok := Color(1, 1, 1, 0.9)
	var bad := Color(0.95, 0.2, 0.12, 0.9)
	if pts.is_empty():
		if f._hover_ok:
			var h := PlotField.height(f._hover.x, f._hover.y)
			f._dot(mb, f._hover, 0.9, ok if h <= float(Quay.cfg.edge_land) and h >= -float(Quay.cfg.max_depth) else bad)
		return
	var P := plan
	var line := pts.duplicate()
	if f._hover_ok and (pts[-1] as Vector2).distance_to(f._hover) > float(Quay.cfg.least_run):
		line.append(f._hover)
		if _hover.distance_to(f._hover) > 0.4 or _hover_plan.is_empty():
			_hover = f._hover
			_hover_plan = look(line)
		P = _hover_plan
	var col := ok if not P.is_empty() and check(P) == "" else bad
	if not P.is_empty() and not (P.poly as Array).is_empty():
		var poly := PackedVector2Array(P.poly)
		var t := Geometry2D.triangulate_polygon(poly)
		var soft := Color(col.r, col.g, col.b, 0.33)
		for i in range(0, t.size(), 3):
			var q := [poly[t[i]], poly[t[i + 1]], poly[t[i + 2]]]
			if ((q[1] as Vector2) - q[0]).cross((q[2] as Vector2) - q[0]) < 0.0:
				q.reverse()
			mb.tri("preview", Vector3(q[0].x, lift, q[0].y), Vector3(q[1].x, lift, q[1].y), Vector3(q[2].x, lift, q[2].y), Vector3.UP, soft)
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var n := (b - a).orthogonal().normalized() * 0.16
		mb.quad("preview", Vector3(a.x - n.x, lift + 0.05, a.y - n.y), Vector3(a.x + n.x, lift + 0.05, a.y + n.y), Vector3(b.x + n.x, lift + 0.05, b.y + n.y), Vector3(b.x - n.x, lift + 0.05, b.y - n.y), Vector3.UP, col)
	if not P.is_empty():
		f.note = words(P)
	if f.game_ui and f.game_ui.strip_hint:
		f.game_ui.strip_hint.text = f.tool_hint()


## Its stonework, laid once and then copied until something about it or beside it changes.
var _laid := {}
func draw(root: Node3D, s: Dictionary) -> void:
	root.position = Vector3.ZERO
	var W := world(s.at, float(s.far) + 3.0, s)
	var ring := QuayStone.fine(QuayStone.outward(PackedVector2Array(s.poly)), 1.2)
	var near := []
	for i in ring.size():
		var t := (ring[(i + 1) % ring.size()] - ring[i]).normalized()
		var p := ring[i] + Vector2(t.y, -t.x) * 0.4
		near.append([snappedf(W.ground.call(p), 0.02), W.stop.call(p)])
	var open := gaps(s)
	var key := hash([s.poly, s.y_deck, near, open, StoneWall.style])
	if _laid.has(s.at) and _laid[s.at][0] != key:
		_laid[s.at][1].free()
		_laid.erase(s.at)
	if not _laid.has(s.at):
		var node := Node3D.new()
		f._hold_laid().add_child(node)
		_laid[s.at] = [key, node]
		LaneStone.ready()
		QuayStone.draw(node, s, W.ground, W.stop, open, StoneWall.tint(Origins.colour(Origins.of_island(f.isle_name(s.at)))),
			f._floor_mat(int(Quay.cfg.look.paving_level), true, str(LaneStone.cfg.paving), false, {"at": s.at}))
	root.add_child((_laid[s.at][1] as Node3D).duplicate())


func forget() -> void:
	for k in _laid:
		_laid[k][1].free()
	_laid = {}
