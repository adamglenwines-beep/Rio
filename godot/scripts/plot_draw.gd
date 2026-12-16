class_name PlotDraw
extends RefCounted
## Plot drawing plan (D1 to D5, 16 Dec 2026): house plots drawn by hand, as zones the game's planner fills.
## Rules and state only: the zones, the shape being drawn, snapping, the outline along an edge, cutting a
## shape to the free ground, undo and redo, the save. No mouse and no drawing here: plot_field.gd has the
## tool's input and its drawing, game_ui.gd its buttons. Numbers and words in data/plot_draw.json.
##
## A zone: {"id": int, "town": int, "pts": the drawn points (each {"p", "ring", "s", "corner", "kind"}),
## "at": a spot inside its piece (a shape cut in two gives two zones from the same points), "poly": its free
## ground (PackedVector2Array), "holes": [PackedVector2Array] (things standing inside it), "face": which
## side its houses face (0 = every road it touches; 1, 2... one of them in turn), "locked": true once one of
## its houses was approved or taken away on its own, "houses": {pid: plot} (planned, not approved),
## "wedges": [[pid, pid, quad]] (the paving between two of its houses), "why": why nothing fits ("" = fine)}.
## A planned house is a plot as the planner made it, with "pid" = "zone:<zone>:<n>", "zone": its zone and
## "hand": true, so it is handed to the planner with the stored plots and stored for good when approved
## (Play.fix_plots), exactly as a hand-changed plot is (plot_edit.gd).

static var cfg := {}
static var mode := ""                  # "on" or "off" ("" = not set yet: data's "on")
static var off := false                # --noplotdraw
static var zones := {}                 # zone id -> zone
static var next := 1                   # the next zone id
static var drawing := []               # the points of the shape being drawn
static var picked := -1                # the zone picked up again (-1 = none)
static var snap_on := true             # X switches snapping off and on
static var undo := []                  # whole states, newest last
static var redo := []
static var version := 0                # goes up with every change (the drawing and the buttons follow it)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/plot_draw.json"))
	if mode == "":
		mode = "on" if bool(cfg.on) else "off"


## The switch "Draw plots: on / off".
static func on() -> bool:
	ready()
	return mode == "on" and not off


static func reset() -> void:
	zones = {}
	next = 1
	drawing = []
	picked = -1
	undo = []
	redo = []
	version += 1


static func say(what: String) -> String:
	ready()
	return str(cfg.words.get(what, what))


static func houses_n(n: int) -> String:
	return "%d house%s" % [n, "" if n == 1 else "s"]


static func colour(name: String) -> Color:
	ready()
	var a: Array = cfg.colours[name]
	return Color(a[0], a[1], a[2], a[3])


## ---- what the planner is given

## Every planned house of every zone, in a steady order, for plots.gd `fixed`. A house approved since (it is
## in `stored`, Play.fixed) leaves its zone first; a zone left with nothing in it that once had houses goes.
static func fixed_extra(stored: Dictionary) -> Array:
	var out := []
	var ids: Array = zones.keys()
	ids.sort()
	for zid in ids:
		var z: Dictionary = zones[zid]
		var hs: Dictionary = z.houses
		for pid in hs.keys():
			if stored.has(pid):
				hs.erase(pid)
				z["had"] = true
		if hs.is_empty() and bool(z.get("had", false)) and not bool(z.get("planning", false)):   # (a zone being planned again is empty for a moment)
			zones.erase(zid)
			if picked == int(zid):
				picked = -1
			continue
		var pids: Array = hs.keys()
		pids.sort()
		for pid in pids:
			out.append(hs[pid])
	return out


## Every planned house, as a flat list (with each one's zone).
static func all_houses() -> Array:
	var out := []
	for zid in zones:
		for pid in zones[zid].houses:
			out.append(zones[zid].houses[pid])
	return out


static func zone_of(pid: String) -> int:
	if not pid.begins_with("zone:"):
		return -1
	return int(pid.get_slice(":", 1))


## ---- snapping (Adam: the mockup's snapping feels good; its distances are in screen points as well as metres)

## How near the pointer must be, in metres, when one metre is `px_per_m` screen points here.
static func reach(px_per_m: float) -> float:
	ready()
	return clampf(float(cfg.snap_px) / maxf(px_per_m, 0.001), float(cfg.snap_min_m), float(cfg.snap_max_m))


## A snapped point: corners first, then the nearest edge. `rings`: [{"r": PackedVector2Array, "closed": bool,
## "id": String, "kind": "lane" / "piazza" / "house"}]. `in_lane` (Vector2 -> the nearest lane edge point, or
## null when the spot is not on a lane): inside a lane the nearer edge is taken however far it is.
## Returns {"p", "ring" ("" = free), "s" (place along the ring: segment + share), "corner", "kind"}.
static func snap(p: Vector2, rings: Array, r: float, in_lane := Callable()) -> Dictionary:
	ready()
	var free := {"p": p, "ring": "", "s": 0.0, "corner": false, "kind": ""}
	if not snap_on:
		return free
	var best := {}
	var best_score := INF
	var cs := float(cfg.corner_share)
	var bonus := float(cfg.house_bonus_m)
	for g in rings:
		var pts: PackedVector2Array = g.r
		var n := pts.size()
		if n < 2:
			continue
		var closed: bool = g.closed
		var bb: Rect2 = g.get("bb", Rect2())
		if bb.size != Vector2.ZERO and not bb.grow(r).has_point(p):
			continue
		var segs := n if closed else n - 1
		for i in n:
			var a := pts[i]
			var d := a.distance_to(p)
			if d >= r * cs:
				continue
			var corner := false
			if not closed and (i == 0 or i == n - 1):
				corner = true                                    # the end of a lane edge
			else:
				var z := pts[(i - 1 + n) % n]
				var b := pts[(i + 1) % n]
				corner = (a - z).normalized().dot((b - a).normalized()) < 0.85
			if corner and d - 5.0 < best_score:
				best_score = d - 5.0
				best = {"p": a, "ring": str(g.id), "s": float(i), "corner": true, "kind": str(g.kind)}
		for i in segs:
			var a := pts[i]
			var b := pts[(i + 1) % n]
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			var d := q.distance_to(p)
			if d >= r:
				continue
			var sc := d - (bonus if str(g.kind) == "house" else 0.0)
			if sc < best_score:
				var L := a.distance_to(b)
				best_score = sc
				best = {"p": q, "ring": str(g.id), "s": float(i) + (a.distance_to(q) / L if L > 1e-6 else 0.0), "corner": false, "kind": str(g.kind)}
	if best.is_empty() and in_lane.is_valid():
		var e = in_lane.call(p)
		if e != null:
			best = snap(e, rings, 0.05)
			if best.is_empty() or str(best.ring) == "":
				best = {"p": e, "ring": "", "s": 0.0, "corner": false, "kind": "lane"}
	return free if best.is_empty() else best


static func _ring(rings: Array, id: String) -> Dictionary:
	for g in rings:
		if str(g.id) == id:
			return g
	return {}


static func _at_s(pts: PackedVector2Array, s: float) -> Vector2:
	var n := pts.size()
	var i := clampi(int(floor(s)), 0, n - 1)
	return pts[i].lerp(pts[(i + 1) % n], s - floor(s))


## The way from point a to point b: along the edge when both are snapped to the same one (and that way is not
## much longer than the straight line), else straight.
static func link(a: Dictionary, b: Dictionary, rings: Array) -> PackedVector2Array:
	ready()
	var straight := PackedVector2Array([a.p, b.p])
	if str(a.ring) == "" or str(a.ring) != str(b.ring):
		return straight
	var g := _ring(rings, str(a.ring))
	if g.is_empty():
		return straight
	var pts: PackedVector2Array = g.r
	var n := pts.size()
	var ways := []
	var sa := float(a.s)
	var sb := float(b.s)
	var closed: bool = g.closed
	if closed or sb >= sa:
		ways.append(_walk(pts, sa, sb, closed, a.p, b.p))
	if closed or sb <= sa:
		var w := _walk(pts, sb, sa, closed, b.p, a.p)
		w.reverse()
		ways.append(w)
	var best := straight
	var best_l := INF
	for w in ways:
		var l := _length(w)
		if l < best_l:
			best_l = l
			best = w
	var lim := (a.p as Vector2).distance_to(b.p) * float(cfg.follow_ratio) + float(cfg.follow_slack_m)
	return best if best_l <= lim else straight


## Along a ring from place s0 to place s1 (forwards; round the end of a closed ring).
static func _walk(pts: PackedVector2Array, s0: float, s1: float, closed: bool, p0: Vector2, p1: Vector2) -> PackedVector2Array:
	var n := pts.size()
	var o := PackedVector2Array([p0])
	var i1 := int(floor(s1))
	if closed and s1 < s0:
		i1 += n
	for i in range(int(floor(s0)) + 1, i1 + 1):
		if o[o.size() - 1].distance_to(pts[i % n]) > 0.01:
			o.append(pts[i % n])
	if o[o.size() - 1].distance_to(p1) > 0.01:
		o.append(p1)
	return o


static func _length(w: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, w.size()):
		l += w[i - 1].distance_to(w[i])
	return l


## The whole outline of a list of points, closed (the last point links back to the first) or not.
static func outline(list: Array, rings: Array, closed := true) -> PackedVector2Array:
	var o := PackedVector2Array()
	var n := list.size()
	for i in n:
		if not closed and i == n - 1:
			if o.is_empty() or o[o.size() - 1].distance_to(list[i].p) > 0.01:
				o.append(list[i].p)
			break
		var w := link(list[i], list[(i + 1) % n], rings)
		for k in w.size() - 1:
			if o.is_empty() or o[o.size() - 1].distance_to(w[k]) > 0.01:
				o.append(w[k])
	if closed and o.size() > 1 and o[0].distance_to(o[o.size() - 1]) < 0.01:
		o.remove_at(o.size() - 1)
	return o


## ---- cutting a shape to the free ground

static func _bb(poly: PackedVector2Array) -> Rect2:
	var bb := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		bb = bb.expand(q)
	return bb


## The free ground of an outline: everything in `obstacles` (outlines) taken out. Returns its pieces, biggest
## first, each {"poly", "holes", "at" (a spot well inside it), "area"}; pieces under min_area_m2 are dropped.
static func cut(shape: PackedVector2Array, obstacles: Array) -> Array:
	ready()
	if shape.size() < 3:
		return []
	var pieces := [{"poly": shape, "holes": []}]
	var bb := _bb(shape)
	for ob in obstacles:
		var o: PackedVector2Array = ob
		if o.size() < 3 or not _bb(o).intersects(bb):
			continue
		var out := []
		for pc in pieces:
			var res := Geometry2D.clip_polygons(pc.poly, o)
			var outer := []
			var holes: Array = (pc.holes as Array).duplicate()
			for r in res:
				if Geometry2D.is_polygon_clockwise(r):
					holes.append(r)
				else:
					outer.append(r)
			for r in outer:
				var hs := []
				for h in holes:
					if Geometry2D.is_point_in_polygon((h as PackedVector2Array)[0], r):
						hs.append(h)
				out.append({"poly": r, "holes": hs})
		pieces = out
	var keep := []
	for pc in pieces:
		var a := absf(_area(pc.poly))
		for h in pc.holes:
			a -= absf(_area(h))
		if a < float(cfg.min_area_m2):
			continue
		pc["area"] = a
		pc["at"] = _inner_spot(pc.poly, pc.holes)
		keep.append(pc)
	keep.sort_custom(func(x, y): return float(x.area) > float(y.area))
	return keep


static func _area(poly: PackedVector2Array) -> float:
	var s := 0.0
	var n := poly.size()
	for i in n:
		s += poly[i].x * poly[(i + 1) % n].y - poly[(i + 1) % n].x * poly[i].y
	return s * 0.5


## A spot well inside a piece (its middle if that is inside, else the inside point furthest from its edges
## among a few tried).
static func _inner_spot(poly: PackedVector2Array, holes: Array) -> Vector2:
	var c := Vector2.ZERO
	for q in poly:
		c += q
	c /= float(poly.size())
	if inside(poly, holes, c):
		return c
	var bb := _bb(poly)
	var best := poly[0]
	var bd := -1.0
	for i in 12:
		for j in 12:
			var q := bb.position + bb.size * Vector2((i + 0.5) / 12.0, (j + 0.5) / 12.0)
			if not inside(poly, holes, q):
				continue
			var d := INF
			for k in poly.size():
				d = minf(d, Geometry2D.get_closest_point_to_segment(q, poly[k], poly[(k + 1) % poly.size()]).distance_to(q))
			if d > bd:
				bd = d
				best = q
	return best


static func inside(poly: PackedVector2Array, holes: Array, q: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(q, poly):
		return false
	for h in holes:
		if Geometry2D.is_point_in_polygon(q, h):
			return false
	return true


## The zone a spot lies in (-1 = none), the picked one first.
static func zone_at(q: Vector2) -> int:
	if picked >= 0 and zones.has(picked) and inside(zones[picked].poly, zones[picked].holes, q):
		return picked
	for zid in zones:
		if inside(zones[zid].poly, zones[zid].holes, q):
			return int(zid)
	return -1


## ---- changes (each keeps an undo step first)

static func _state(with_play: bool) -> Dictionary:
	var s := {"zones": zones.duplicate(true), "next": next, "drawing": drawing.duplicate(true), "picked": picked}
	if with_play:
		s["play"] = {"approved": Play.approved.duplicate(), "approved_town": Play.approved_town.duplicate(), "fixed": Play.fixed.duplicate(true)}
	return s


static func _put(s: Dictionary) -> void:
	zones = s.zones
	next = int(s.next)
	drawing = s.drawing
	picked = int(s.picked)
	if s.has("play"):
		Play.approved = s.play.approved
		Play.approved_town = s.play.approved_town
		Play.fixed = s.play.fixed
	version += 1


## Keep an undo step (with_play: the step approves houses, so the approvals are kept too).
static func snapshot(with_play := false) -> void:
	ready()
	undo.append(_state(with_play))
	redo = []
	while undo.size() > int(cfg.undo_max):
		undo.pop_front()


static func undo_step() -> bool:
	if undo.is_empty():
		return false
	var s: Dictionary = undo.pop_back()
	redo.append(_state(s.has("play")))
	_put(s)
	return true


static func redo_step() -> bool:
	if redo.is_empty():
		return false
	var s: Dictionary = redo.pop_back()
	undo.append(_state(s.has("play")))
	_put(s)
	return true


## A new zone from a piece of a cut shape. Returns its id.
static func add_zone(pts: Array, piece: Dictionary, town: int) -> int:
	var zid := next
	next += 1
	zones[zid] = {"id": zid, "town": town, "pts": pts.duplicate(true), "at": piece.at, "poly": piece.poly, "holes": piece.holes,
		"face": 0, "locked": false, "houses": {}, "wedges": [], "why": "", "n": 0}
	version += 1
	return zid


## The next free house id in a zone.
static func new_pid(zid: int) -> String:
	var z: Dictionary = zones[zid]
	z.n = int(z.get("n", 0)) + 1
	return "zone:%d:%d" % [zid, int(z.n)]


## ---- the save

static func to_save() -> Dictionary:
	return {"mode": mode, "zones": zones, "next": next}


static func from_save(d) -> void:
	reset()
	if typeof(d) != TYPE_DICTIONARY:
		return
	if str(d.get("mode", "")) != "":
		mode = str(d.mode)
	zones = d.get("zones", {})
	next = int(d.get("next", 1))
