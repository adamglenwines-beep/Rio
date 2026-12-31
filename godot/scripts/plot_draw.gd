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
static var one := false                # PLOT1: the tool draws one plot with one house (single_plot_tool.gd); such a zone has "one": true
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
	one = false
	picked = -1
	undo = []
	redo = []
	version += 1


## How plots are approved now, for a sentence: the red hammer with Draw plots on, else the approve brush.
static func how() -> String:
	return say("how_on" if on() else "how_off")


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

## How near the pointer must be, in metres, when one metre is `px_per_m` screen points here. A lane or a piazza catches a point from at least
## snap_min_m however far you zoom in (A9, v1.346: a shape that stops just short of its lane got houses that turn away from it); a house's
## walls and corners from snap_min_house_m, so that you can still draw close beside one.
static func reach(px_per_m: float, house := false) -> float:
	ready()
	return clampf(float(cfg.snap_px) / maxf(px_per_m, 0.001), float(cfg.snap_min_house_m if house else cfg.snap_min_m), float(cfg.snap_max_m))


## A snapped point: corners first, then the nearest edge. `rings`: [{"r": PackedVector2Array, "closed": bool,
## "id": String, "kind": "lane" / "piazza" / "house"}]. `in_lane` (Vector2 -> the nearest lane edge point, or
## null when the spot is not on a lane): inside a lane the nearer edge is taken however far it is.
## `r_house`: the reach of houses (-1 = the same as r).
## Returns {"p", "ring" ("" = free), "s" (place along the ring: segment + share), "corner", "kind"}.
static func snap(p: Vector2, rings: Array, r_lane: float, in_lane := Callable(), r_house := -1.0) -> Dictionary:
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
		var r := r_house if r_house >= 0.0 and str(g.kind) == "house" else r_lane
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


## v1.354 (C1): where on an edge a point lies (its place along it, as snap gives it), or -1 when it does not lie on it. The front corner of
## a house lies on the edge of its lane; a point beside it is caught by the house, not by the lane. So a shape that carried on a row from its last house
## went straight to the next point on the lane, and where the lane bent away from that line no house could reach it: "No houses fit here".
static func _s_on(g: Dictionary, p: Vector2) -> float:
	var near := float(cfg.same_edge_m)
	var bb: Rect2 = g.get("bb", Rect2())
	if bb.size != Vector2.ZERO and not bb.grow(near).has_point(p):
		return -1.0
	var pts: PackedVector2Array = g.r
	var n := pts.size()
	var best := -1.0
	for i in (n if bool(g.closed) else n - 1):
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_to(p) < near:
			near = q.distance_to(p)
			best = float(i) + a.distance_to(q) / maxf(a.distance_to(b), 1e-6)
	return best


## The way from point a to point b: along the edge when both lie on the same one (and that way is not
## much longer than the straight line), else straight.
static func link(a: Dictionary, b: Dictionary, rings: Array) -> PackedVector2Array:
	ready()
	var straight := PackedVector2Array([a.p, b.p])
	if str(a.ring) == "" or str(b.ring) == "":
		return straight
	var g := {}
	var sa := float(a.s)
	var sb := float(b.s)
	if str(a.ring) == str(b.ring):
		g = _ring(rings, str(a.ring))
	else:                                                     # v1.354 (C1): caught by two different things, or by two houses: is there one edge they both lie on?
		for r in rings:
			if str(r.kind) == "house":
				continue
			var on_a := _s_on(r, a.p)
			var on_b := _s_on(r, b.p) if on_a >= 0.0 else -1.0
			if on_b >= 0.0:
				g = r
				sa = on_a
				sb = on_b
				break
	if g.is_empty():
		return straight
	var pts: PackedVector2Array = g.r
	var n := pts.size()
	var ways := []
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
## A6 (v1.343): first goes what opens the shape at its edge, then what is joined to that, and so on inwards; only what stands free in the
## middle is left as a hole. So the same lanes cut the same ground, whichever was drawn first and from whichever end. (Before, a lane drawn
## from the middle outwards, or a loop drawn before its road, was a row of holes, and the houses along it had less room than at an edge.)
static func cut(shape: PackedVector2Array, obstacles: Array) -> Array:
	ready()
	if shape.size() < 3:
		return []
	var pieces := [{"poly": shape, "holes": []}]
	var bb := _bb(shape)
	var todo := obstacles.filter(func(o): return (o as PackedVector2Array).size() >= 3 and _bb(o).intersects(bb))
	var opened := true
	while opened and not todo.is_empty():
		opened = false
		var inside_it := []
		for o in todo:
			var res := _take_out(pieces, o, false)
			if res.is_empty() and not pieces.is_empty():
				inside_it.append(o)                              # it would only make a hole: later, when what lies between it and the edge is out
			else:
				pieces = res
				opened = true
		inside_it.reverse()                                     # (a lane drawn outwards comes in from its far end on the next round)
		todo = inside_it
	for o in todo:
		pieces = _take_out(pieces, o, true)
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


## These pieces with one outline taken out of them. Without `holes_too`: nothing at all when it lies free in the middle of a piece (it would
## make a hole there).
static func _take_out(pieces: Array, o: PackedVector2Array, holes_too: bool) -> Array:
	var out := []
	for pc in pieces:
		var outer := []
		var holes: Array = (pc.holes as Array).duplicate()
		for r in Geometry2D.clip_polygons(pc.poly, o):
			if Geometry2D.is_polygon_clockwise(r):
				if not holes_too:
					return []
				holes.append(r)
			else:
				outer.append(r)
		for r in outer:
			var hs := []
			for h in holes:
				if Geometry2D.is_point_in_polygon((h as PackedVector2Array)[0], r):
					hs.append(h)
			out.append({"poly": r, "holes": hs})
	return out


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
##
## A1 (v1.340): a step keeps the zones as they were, and for an approval the ids of the houses it approved. It used to keep the
## game's whole list of approved houses and put that back, so Ctrl+Z took away every home that had come since, families and all, and
## cottages nobody had drawn. Now:
##  - undo takes back only the step's own houses, and only those nobody lives in: they are planned again;
##  - a house comes back, by undo or by redo, only where its ground is still free.

static var last := {"took": 0, "stay": 0, "gone": 0}   # what the last undo or redo did: houses taken back or approved again, homes that stayed because a family lives there, houses whose ground is taken now


static var stands := Callable()        # v1.343, set by plot_field.gd: the lanes, buildings and piazzas there are now ({number: true}, a number for each as it lies)


static func _state() -> Dictionary:
	return {"zones": zones.duplicate(true), "next": next, "drawing": drawing.duplicate(true), "picked": picked, "stored": Play.fixed.keys(),
		"stands": stands.call() if stands.is_valid() else {}}


## Put a step's zones back. `free` (plot, known ids -> bool): is this house's ground still free? A house planned now as well was never away.
static func _put(s: Dictionary, free: Callable) -> void:
	var here := {}
	for h in all_houses():
		here[str(h.pid)] = h.poly
	zones = s.zones
	next = maxi(next, int(s.next))                            # a number once given is never given again: a home that stayed may carry it
	drawing = s.drawing
	picked = int(s.picked)
	var knew := _known(s)
	for zid in zones:
		if not free.is_valid():
			break
		var z: Dictionary = zones[zid]
		for pid in (z.houses as Dictionary).keys():
			var h: Dictionary = z.houses[pid]
			if Play.fixed.has(pid) or (here.has(pid) and here[pid] == h.poly):
				continue
			if bool(free.call(h, knew)):
				_drop_pieces(h, free, knew)
			else:
				drop_house(z, str(pid))
				last.gone += 1
		z.wedges = (z.wedges as Array).filter(func(w): return bool(free.call(strip(w), knew)))
	if picked >= 0 and not zones.has(picked):
		picked = -1
	version += 1


## What there was when a step was kept: the houses that stood or were planned, the lanes and the buildings. A house planned beside them then
## may stand beside them now.
static func _known(s: Dictionary) -> Dictionary:
	var out := {}
	out.merge(s.get("stands", {}))
	for pid in s.get("stored", []):
		out[str(pid)] = true
	for zid in s.zones:
		for pid in s.zones[zid].houses:
			out[str(pid)] = true
	return out


## The pieces added to a house go one by one, where something else has their ground now.
static func _drop_pieces(h: Dictionary, free: Callable, knew: Dictionary) -> void:
	if h.has("annexes"):
		h.annexes = (h.annexes as Array).filter(func(x): return bool(free.call(x, knew)))
	if h.has("paving"):                                       # (A7)
		h.paving = (h.paving as Array).filter(func(w): return bool(free.call(strip(w), knew)))


## A strip of paving as a shape to ask about: its outline, middle and reach.
static func strip(w: Array) -> Dictionary:
	var c := Vector2.ZERO
	for q in w:
		c += q
	c /= float(maxi(1, w.size()))
	var r := 0.0
	for q in w:
		r = maxf(r, c.distance_to(q))
	return {"poly": w, "c": c, "r": r}


## Take one planned house out of its zone, with the paving that lies against it.
static func drop_house(z: Dictionary, pid: String) -> void:
	var h: Dictionary = z.houses.get(pid, {})
	z.houses.erase(pid)
	z["had"] = true
	if not h.is_empty():
		z.wedges = (z.wedges as Array).filter(func(w): return not wedge_by(w, h))


## Does a strip of paving lie against this house?
static func wedge_by(w: Array, h: Dictionary) -> bool:
	for q in w:
		for c in h.poly:
			if (q as Vector2).distance_to(c) < 0.05:
				return true
	return false


## Keep an undo step. `approves`: the ids of the houses this step approves.
static func snapshot(approves := []) -> void:
	ready()
	var s := _state()
	if not approves.is_empty():
		s["approves"] = approves.duplicate()
	undo.append(s)
	redo = []
	while undo.size() > int(cfg.undo_max):
		undo.pop_front()


static func undo_step(free := Callable()) -> bool:
	if undo.is_empty():
		return false
	last = {"took": 0, "stay": 0, "gone": 0}
	var s: Dictionary = undo.pop_back()
	var now := _state()
	if s.has("approves"):
		now["approves"] = s.approves
		now["again"] = _take_back(s.approves)
	redo.append(now)
	_put(s, free)
	return true


static func redo_step(free := Callable()) -> bool:
	if redo.is_empty():
		return false
	last = {"took": 0, "stay": 0, "gone": 0}
	var s: Dictionary = redo.pop_back()
	var now := _state()
	if s.has("approves"):
		now["approves"] = s.approves
	undo.append(now)
	_put(s, free)
	var knew := _known(s)
	for pid in s.get("again", {}):                            # an approval done again: the houses undo took back, where nothing stands now
		if Play.fixed.has(pid):
			continue
		var a: Dictionary = s.again[pid]
		if free.is_valid() and not bool(free.call(a.plot, knew)):
			last.gone += 1
			continue
		if free.is_valid():
			_drop_pieces(a.plot, free, knew)
		Play.fixed[pid] = (a.plot as Dictionary).duplicate(true)
		Play.approved.append(a.plot.c)
		Play.approved_town.append(int(a.town))
		last.took += 1
	return true


## Undo of an approval: its houses with no family in them are planned again. Returns {id: {"plot", "town"}} for redo.
static func _take_back(pids: Array) -> Dictionary:
	var out := {}
	for pid in pids:
		if not Play.fixed.has(pid):
			continue                                              # gone some other way since (something was built on it)
		if int(Play.homes.get(pid, 0)) > 0:
			last.stay += 1
			continue
		var h: Dictionary = (Play.fixed[pid] as Dictionary).duplicate(true)
		out[pid] = {"plot": h.duplicate(true), "town": Play.plot_town(h)}
		Play.unapprove(h)
		last.took += 1
	return out


## What to say after an undo (or a redo): what was done, which homes stayed and why, and which houses could not come back.
static func told(redone := false) -> String:
	var t := say("redone" if redone else "undone")
	if not redone and int(last.stay) > 0 and int(last.took) == 0:
		t = say("undone_none")
	if int(last.stay) > 0:
		t += " " + (say("stay_one") if int(last.stay) == 1 else say("stay_many") % int(last.stay))
	if int(last.gone) > 0:
		t += " " + (say("gone_one") if int(last.gone) == 1 else say("gone_many") % int(last.gone))
	return t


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
	while Play.fixed.has("zone:%d:%d" % [zid, int(z.n)]):     # A1: undo put an older count back, and a home that stayed has this number
		z.n = int(z.n) + 1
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
