class_name OpenGround
extends RefCounted
## W1 (stone and quay run, 23 Dec 2026): one paved piece of open ground: its outline, its height and the shapes that stand
## in the way. Rules only, no drawing. People cross it in any direction by the shortest clear way: a straight line where
## nothing stands between, else from corner to corner of what does. households.gd joins it to the lanes, so what a trip
## counts is what is walked. Numbers in data/open_ground.json.

static var cfg := {}
static var walled := {}                # places that were shut in and fell back to the old way: spot -> true (for the log and tests)
static var _lock := Mutex.new()

var y := 0.0
var outline := PackedVector2Array()
var convex := true
var raws: Array[PackedVector2Array] = []    # the blocked shapes as they stand
var grown: Array[PackedVector2Array] = []   # the same with a walker's room round them
var mids := PackedVector2Array()
var rads := PackedFloat32Array()
var corners := PackedVector2Array()         # the places to turn at ...
var before := PackedVector2Array()          # ... and the corner before and after each on the same shape
var after := PackedVector2Array()
# filled in by households.gd: which of its points lie on this ground
var first := 0                              # its first corner's number
var gates := PackedInt32Array()             # the points where lanes come on to it
var spots := PackedVector2Array()           # what stands on it and is walked to (a well, stalls)
var doors := []                             # KA9: the buildings on a quay, which are walked to at their door (OnQuay.door)
var by_gate := PackedVector2Array()         # KA9: the spots at buildings and stalls on a quay from which one leaves by the quay's ways on
var spot_first := 0                         # the first spot's number


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/open_ground.json"))


## shape: {"at", "y", "rim" (its edge in even directions) or "edge_r", or "outline"; "blocks": the shapes in the way}
static func of(shape: Dictionary) -> OpenGround:
	ready()
	var G := OpenGround.new()
	G.y = float(shape.get("y", 0.0))
	if shape.has("outline"):
		G.outline = PackedVector2Array(shape.outline)
	else:
		var at: Vector2 = shape.at
		var n: int = (shape.rim as PackedFloat32Array).size() if shape.has("rim") else 24
		for k in n:
			G.outline.append(at + Vector2.from_angle(TAU * k / n) * (float(shape.rim[k]) if shape.has("rim") else float(shape.get("edge_r", 0.0))))
	G.outline = simple(G.outline, 0.12)
	G.doors = shape.get("doors", [])
	G.by_gate = shape.get("by_gate", G.by_gate)
	if G.outline.size() < 3:
		return G
	if Geometry2D.is_polygon_clockwise(G.outline):
		G.outline.reverse()
	for b in shape.get("blocks", []):
		G._block(PackedVector2Array(b))
	G._turns()
	return G


## A closed shape with the points that hardly bend it left out.
static func simple(poly: PackedVector2Array, tol: float) -> PackedVector2Array:
	var out := poly.duplicate()
	var i := 0
	while out.size() > 3 and i < out.size():
		var a := out[(i + out.size() - 1) % out.size()]
		var b := out[(i + 1) % out.size()]
		if Geometry2D.get_closest_point_to_segment(out[i], a, b).distance_to(out[i]) < tol:
			out.remove_at(i)
			i += 1                                             # not two running, so a round edge stays round
		else:
			i += 1
	return out


func _block(raw: PackedVector2Array) -> void:
	if raw.size() < 3:
		return
	var hull := Geometry2D.convex_hull(raw)
	hull.remove_at(hull.size() - 1)                            # (it repeats its first point)
	var big := _grow(hull, float(cfg.clear))
	var c := Vector2.ZERO
	for p in hull:
		c += p / hull.size()
	var r := 0.0
	for p in big:
		r = maxf(r, p.distance_to(c))
	raws.append(hull)
	grown.append(big)
	mids.append(c)
	rads.append(r)


static func _grow(poly: PackedVector2Array, by: float) -> PackedVector2Array:
	var got := Geometry2D.offset_polygon(poly, by, Geometry2D.JOIN_MITER)
	return got[0] if not got.is_empty() else poly


## The places to turn at: the corners of what stands in the way, and where the paving's own edge bends inward.
func _turns() -> void:
	for k in raws.size():
		var ring := _grow(raws[k], float(cfg.clear) + float(cfg.corner))
		var tight := _grow(raws[k], float(cfg.clear) + 0.03)    # where that is off the paving or too near the next thing: hard by it
		for i in ring.size():
			if not _turn(ring[i], ring[(i + ring.size() - 1) % ring.size()], ring[(i + 1) % ring.size()]) and tight.size() == ring.size():
				_turn(tight[i], tight[(i + ring.size() - 1) % ring.size()], tight[(i + 1) % ring.size()])
	var n := outline.size()
	for i in n:
		var a := outline[(i + n - 1) % n]
		var p := outline[i]
		var b := outline[(i + 1) % n]
		var u := (p - a).normalized()
		var v := (b - p).normalized()
		if u.cross(v) < -0.06:                                 # it bends inward (the outline runs anti-clockwise)
			convex = false
			var into := (Vector2(-u.y, u.x) + Vector2(-v.y, v.x)).normalized() * float(cfg.inset)
			_turn(p + into, a + into, b + into)


func _turn(p: Vector2, prev: Vector2, next: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(p, outline):
		return false
	for k in grown.size():
		if p.distance_squared_to(mids[k]) < rads[k] * rads[k] and Geometry2D.is_point_in_polygon(p, grown[k]):
			return false
	corners.append(p)
	before.append(prev)
	after.append(next)
	return true


## Would anybody turn at corner i when going in this direction? (Only when the way just touches the shape there.)
func taut(i: int, dir: Vector2) -> bool:
	var a := dir.cross(before[i] - corners[i]) / maxf(0.01, dir.length() * before[i].distance_to(corners[i]))
	var b := dir.cross(after[i] - corners[i]) / maxf(0.01, dir.length() * after[i].distance_to(corners[i]))
	return a * b >= 0.0 or minf(absf(a), absf(b)) < 0.12


func has(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, outline)


## The same, kept: for the points of the lanes, which every way of the town asks about again (FPS2). A ground is made anew with each walking map, so nothing here is ever out of date.
var _had := {}

func has_kept(p: Vector2) -> bool:
	var on = _had.get(p)
	if on == null:
		on = has(p)
		if _had.size() > 20000:
			_had = {}
		_had[p] = on
	return on


## How far p is from the paving (0 on it).
func away(p: Vector2) -> float:
	return 0.0 if has(p) else onto(p, 0.0).distance_to(p)


## The nearest place on the paving, `inset` metres in from its edge; p itself when it stands on it.
func onto(p: Vector2, inset := -1.0) -> Vector2:
	if has(p):
		return p
	var best := p
	var bd := INF
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		if q.distance_squared_to(p) < bd:
			bd = q.distance_squared_to(p)
			best = q + (Vector2(a.y - b.y, b.x - a.x)).normalized() * (inset if inset >= 0.0 else float(cfg.inset))
	return best


## Where somebody at p steps off from: p itself on the paving or close beside it, else the nearest place on it.
func from(p: Vector2) -> Vector2:
	var q := onto(p)
	return p if q.distance_to(p) <= float(cfg.beside) + float(cfg.inset) else q


## The blocked shapes p stands in, their room counted.
func inside(p: Vector2) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in grown.size():
		if p.distance_squared_to(mids[k]) < rads[k] * rads[k] and Geometry2D.is_point_in_polygon(p, grown[k]):
			out.append(k)
	return out


## Is the straight line from a to b clear? ka, kb = inside(a), inside(b): somebody at a stall's counter, or in it, may leave it.
func sees(a: Vector2, b: Vector2, ka := PackedInt32Array(), kb := PackedInt32Array()) -> bool:
	for k in raws.size():
		var m := mids[k]
		if Geometry2D.get_closest_point_to_segment(m, a, b).distance_squared_to(m) >= rads[k] * rads[k]:
			continue
		var poly := grown[k]
		if ka.has(k) or kb.has(k):
			if (ka.has(k) and Geometry2D.is_point_in_polygon(a, raws[k])) or (kb.has(k) and Geometry2D.is_point_in_polygon(b, raws[k])):
				continue
			poly = raws[k]
		for i in poly.size():
			if Geometry2D.segment_intersects_segment(a, b, poly[i - 1], poly[i]) != null:
				return false
	if not convex:                                             # not across a bay in the paving
		var n := outline.size()
		var steps := int(a.distance_to(b) / 0.7)
		for s in range(1, steps):
			var q := a.lerp(b, float(s) / steps)
			if not Geometry2D.is_point_in_polygon(q, outline) and minf(q.distance_to(a), q.distance_to(b)) > float(cfg.beside) * 1.5:
				return false
	return true


## Where somebody coming from `from` to `at` stops: just outside the shape `at` stands in (a stall, a well), else at `at`.
func stop(from: Vector2, at: Vector2) -> Vector2:
	var out := at
	for k in raws.size():
		if not Geometry2D.is_point_in_polygon(at, raws[k]) or Geometry2D.is_point_in_polygon(from, grown[k]):
			continue
		for i in grown[k].size():
			var q = Geometry2D.segment_intersects_segment(from, at, grown[k][i - 1], grown[k][i])
			if q != null and (q as Vector2).distance_to(at) > out.distance_to(at):
				out = q
	return out


## Would another shape on this ground shut something in? places: [[spot, its name], ...] (what stands on the ground, the
## lanes' ends, doors at its edge). Returns the name of the first place that could be reached before and not after, or "".
static func shut_by(shape: Dictionary, extra: PackedVector2Array, places: Array) -> String:
	var now := of(shape)._reached(places)
	var with := shape.duplicate()
	with["blocks"] = (shape.get("blocks", []) as Array) + [extra]
	var then := of(with)._reached(places)
	for i in places.size():
		if now[i] and not then[i]:
			return str(places[i][1])
	return ""


## Which of the places hang together with most of the others, by clear ways.
func _reached(places: Array) -> PackedByteArray:
	var at := PackedVector2Array()
	var ins := []
	for p in places:
		at.append(from(p[0]))
		ins.append(inside(at[at.size() - 1]))
	var np := at.size()
	at.append_array(corners)
	var group := PackedInt32Array()
	group.resize(at.size())
	group.fill(-1)
	var most := 0
	var best := -1
	for a in at.size():
		if group[a] >= 0:
			continue
		group[a] = a
		var todo := [a]
		var n := 0
		while not todo.is_empty():
			var c: int = todo.pop_back()
			n += 1
			for b in at.size():
				if group[b] < 0 and sees(at[c], at[b], ins[c] if c < np else PackedInt32Array(), ins[b] if b < np else PackedInt32Array()):
					group[b] = a
					todo.append(b)
		if n > most:
			most = n
			best = a
	var out := PackedByteArray()
	for i in np:
		out.append(1 if group[i] == best else 0)
	return out


## Shut in: said once for each place.
static func shut_in(at: Vector2) -> void:
	_lock.lock()
	if not walled.has(at):
		walled[at] = true
		print("Open ground: %s is walled in; people there go the old way" % at)
	_lock.unlock()


## A way with its corners on open ground rounded off, and its ends outside what stands there.
static func smooth(path: PackedVector2Array, grounds: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in path:
		if p.is_empty() or p[p.size() - 1].distance_to(q) > 0.05:
			p.append(q)
	if p.size() < 2:
		return path
	for G: OpenGround in grounds:
		if G.away(p[0]) < float(cfg.reach):
			p[0] = G.stop(p[1], p[0])
		if G.away(p[p.size() - 1]) < float(cfg.reach):
			p[p.size() - 1] = G.stop(p[p.size() - 2], p[p.size() - 1])
	var out := PackedVector2Array([p[0]])
	for i in range(1, p.size() - 1):
		var on := false
		for G: OpenGround in grounds:
			if G.has_kept(p[i]):
				on = true
				break
		if not on:
			out.append(p[i])
			continue
		var u := p[i - 1] - p[i]
		var v := p[i + 1] - p[i]
		if u.normalized().dot(v.normalized()) < -0.995:
			out.append(p[i])
			continue
		var s := minf(float(cfg.round), minf(u.length(), v.length()) * 0.5)
		var a := p[i] + u.normalized() * s
		var b := p[i] + v.normalized() * s
		for t: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			out.append(a.lerp(p[i], t).lerp(p[i].lerp(b, t), t))
	out.append(p[p.size() - 1])
	return out
