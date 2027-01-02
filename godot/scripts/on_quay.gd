class_name OnQuay
## KA9 (28 Dec 2026): a placed building on a quay. It stands flat on the paving, wholly on it, its door towards the paving, and leaves free what the quay is for: the water's
## edge, steps, ramps, piers, the way to the lane and the spot where goods come and go. Rules only. Numbers, words and the buildings that keep to their own ground: data/on_quay.json.
## A building on a quay keeps "on_quay": true and "face" (as one beside a lane does). What stands on a quay holds it: QuayTool.holds().

static var cfg := {}
static var _offs := []                      # the spots to try round the pointer, the nearest first
static var _kept := {}                      # a quay's spot -> [what it was worked out for, what stands on it and has to stay free]


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/on_quay.json"))
		var n := roundi(float(cfg.slide) / float(cfg.slide_step))
		for x in range(-n, n + 1):
			for z in range(-n, n + 1):
				var o := Vector2(x, z) * float(cfg.slide_step)
				if o.length() <= float(cfg.slide):
					_offs.append(o)
		_offs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())


static func reset() -> void:
	_kept = {}


## May this kind stand on a quay at all?
static func knows(kind: String) -> bool:
	ready()
	return Quay.on() and Households.cfg.services.get(kind) is Dictionary and Households.cfg.services[kind].has("serves") and not (cfg.own_ground as Dictionary).has(kind)


## The quay a click at p means for this kind, or {}: the one under it, or the one just behind it when the pointer is over the water.
static func under(f: PlotField, kind: String, p: Vector2) -> Dictionary:
	if not knows(kind):
		return {}
	var q := f.quays().at(p)
	if q.is_empty() and PlotField.height(p.x, p.y) < 0.0:
		q = f.quays().at(p, float(cfg.catch))
	return q


## What a kind takes up on the paving, its loose things with it, in the model's own frame: [least x, least z, most x, most z].
static func room(kind: String) -> Array:
	ready()
	var hf := PlotField.svc_half(kind)
	var R := [-float(hf[0]), -float(hf[1]), float(hf[0]), float(hf[1])]
	for p in Households.cfg.services[kind].get("props", []):
		var hx := float(cfg.prop)
		var hz := hx
		if p.has("hut"):
			hx = float(p.hut[0]) * 0.5
			hz = float(p.hut[2]) * 0.5
		elif absf(float(p.at[0])) <= float(hf[0]) and absf(float(p.at[2])) <= float(hf[1]):
			continue
		R = [minf(R[0], float(p.at[0]) - hx), minf(R[1], float(p.at[2]) - hz), maxf(R[2], float(p.at[0]) + hx), maxf(R[3], float(p.at[2]) + hz)]
	return R


static func rect(at: Vector2, R: Array, yaw: float, more := 0.0) -> PackedVector2Array:
	var ux := Vector2(cos(yaw), -sin(yaw))
	var uz := Vector2(sin(yaw), cos(yaw))
	return PackedVector2Array([at + ux * (R[0] - more) + uz * (R[1] - more), at + ux * (R[2] + more) + uz * (R[1] - more),
		at + ux * (R[2] + more) + uz * (R[3] + more), at + ux * (R[0] - more) + uz * (R[3] + more)])


## Which side of the model the door is on, and how far out that side of its room is.
static func _door(kind: String, R: Array) -> Array:
	var d: Array = Households.cfg.services[kind].get("door", [0, 1])
	var v := Vector2(float(d[0]), float(d[1]))
	return [v, (R[2] if v.x > 0.5 else -R[0] if v.x < -0.5 else R[3] if v.y > 0.0 else -R[1])]


## Is it a building on a quay that one goes to by its door? (Not a stall: people stand all round one.)
static func has_door(s: Dictionary) -> bool:
	return s.has("on_quay") and not Towns.is_stall(str(s.kind))


## For who walks there: [its middle, the spot before its door, the door, its outline].
static func door(s: Dictionary) -> Array:
	var R := room(str(s.kind))
	var yaw := PlotField.svc_yaw(s)
	if is_nan(yaw):
		yaw = int(s.get("turn", 0)) * PI * 0.5
	var D := _door(str(s.kind), R)
	var out := PlotField.door_dir(str(s.kind), yaw)
	return [s.at, (s.at as Vector2) + out * (float(D[1]) + float(cfg.door)), (s.at as Vector2) + out * (float(D[1]) + 0.1), rect(s.at, R, yaw)]


## The paving before a door that stays free: from the door out, as wide as whoever goes in there.
static func _step(D: Array) -> PackedVector2Array:
	var out: Vector2 = ((D[1] as Vector2) - D[2]).normalized()
	var side := out.orthogonal() * float(cfg.door_free)
	return PackedVector2Array([D[2] + side, D[1] + out * float(cfg.door_free) + side, D[1] + out * float(cfg.door_free) - side, D[2] - side])


## Where a building of this kind goes when the pointer is at p, turned by hand `turn` quarters and `rest` radians more (DEMO-ROTATE): {} = not on a quay; else {"quay", "at", "face", "why" ("" = it may stand there)}.
## "face" has the `rest` in it; the quarters stay apart, in the building's "turn".
static func fit(f: PlotField, kind: String, p: Vector2, turn: int, rest := 0.0) -> Dictionary:
	var q := under(f, kind, p)
	if q.is_empty():
		return {}
	var W: Dictionary = cfg.words
	var K := keeps(f, q)
	if not Geometry2D.is_point_in_polygon(p, K.poly):
		p = _nearest(p, K.poly)
	var L := _edge(K, p)                                        # [the edge's direction beside it, the way to sea, metres to the water]
	var out: Vector2 = L[1]
	var back := 0.0
	while back < 60.0 and Geometry2D.is_point_in_polygon(p - out * (back + 0.5), K.poly):
		back += 0.5
	var look := out if float(L[2]) + float(cfg.sea_first) >= back else -out
	var R := room(kind)
	var d := _door(kind, R)[0] as Vector2
	var face := atan2(look.x, look.y) - atan2(d.x, d.y)
	var got := {"quay": q, "at": p, "face": face + rest, "why": ""}
	if HarbourSite.still_laid(q):
		got.why = str(W.laid)
		return got
	# First with its door to the wider paving; where it has no room that way, along the quay, and at last the other way about. Turned by hand it stays as he turned it.
	var side := 1.0
	for s: float in [1.0, -1.0]:
		var n := 0
		while n < 60 and Geometry2D.is_point_in_polygon(p + (L[0] as Vector2) * s * (n + 1.0), K.poly):
			n += 1
		side = s if s > 0.0 or n > back else side
		back = n
	var along := (L[0] as Vector2) * side
	var first := ""
	for q_: float in ([0.0, look.angle_to(along), -look.angle_to(along), PI] if turn == 0 and rest == 0.0 else [0.0]):
		var yaw := face - q_ + turn * PI * 0.5 + rest
		var tried := PackedVector2Array()
		for o: Vector2 in _offs:
			var at := p + (L[0] as Vector2) * o.x + out * o.y
			if first != "" and not Geometry2D.is_point_in_polygon(at, K.inner) or Array(tried).any(func(t: Vector2) -> bool: return t.distance_to(at) < 0.8):
				continue
			var why := _why(K, kind, at, R, yaw)
			if why == "":
				var shuts := _shuts(f, K, kind, at, R, yaw)
				if shuts == "":
					got.at = at
					got.face = face - q_ + rest
					return got
				why = str(W.shuts) % shuts if shuts != "door" else str(W.door)
				tried.append(at)
			if first == "":
				first = why
			if tried.size() >= int(cfg.tries):
				break
	got.why = first if _roomy(K, p, L, R, face) else _too_big(kind, R)
	return got


static func _too_big(kind: String, R: Array) -> String:
	return str(cfg.words.edge) % [str(Households.cfg.services[kind].name), ceilf(R[2] - R[0]), ceilf(R[3] - R[1]), float(cfg.water)]


## Is there paving enough near p at all, whatever stands on it? (If not, that is what to say, not what it would block there.)
static func _roomy(K: Dictionary, p: Vector2, L: Array, R: Array, face: float) -> bool:
	for turn: float in [0.0, PI * 0.5]:
		for i in range(0, _offs.size(), 3):
			var own := rect(p + (L[0] as Vector2) * _offs[i].x + (L[1] as Vector2) * _offs[i].y, R, face + turn)
			if Array(own).all(func(c: Vector2) -> bool: return Geometry2D.is_point_in_polygon(c, K.inner)) and not (K.blocks as Array).any(func(b: Array) -> bool: return b[3] == "water" and not Geometry2D.intersect_polygons(own, b[0]).is_empty()):
				return true
	return false


## Why it cannot stand just there ("" = it can, as far as room goes).
static func _why(K: Dictionary, kind: String, at: Vector2, R: Array, yaw: float) -> String:
	var W: Dictionary = cfg.words
	var own := rect(at, R, yaw)
	var on := true
	for c in own:
		if not Geometry2D.is_point_in_polygon(c, K.inner):
			on = false
			break
	var box := Quay.box_of(own)
	for b: Array in K.blocks:
		if box.intersects(b[1]) and not Geometry2D.intersect_polygons(own, b[0]).is_empty():
			if on or b[3] != "water":
				return b[2]
	if not on or not Geometry2D.clip_polygons(own, K.inner).is_empty():
		return _too_big(kind, R)
	for k in K.some:                                            # level ways on from one lane: some may go, one stays
		if (K.some[k] as Array).all(func(q: PackedVector2Array) -> bool: return not Geometry2D.intersect_polygons(own, q).is_empty()):
			return str(W.way) % str(cfg.ways.level)
	return ""


## Would it shut something in, or could nobody get to its own door?
static func _shuts(f: PlotField, K: Dictionary, kind: String, at: Vector2, R: Array, yaw: float) -> String:
	if Towns.is_stall(kind):
		return OpenGround.shut_by(K.ground, PackedVector2Array(PlotField.turned_rect(at, float(OpenGround.cfg.stall[0]), float(OpenGround.cfg.stall[1]), yaw)), (K.places as Array) + [[at, "stall"]])
	var D := door({"kind": kind, "at": at, "face": yaw})
	var free := _step(D)
	if not Geometry2D.is_point_in_polygon(D[1], K.poly) or (K.ground.blocks as Array).any(func(b) -> bool: return not Geometry2D.intersect_polygons(PackedVector2Array(b), free).is_empty()):
		return "door"
	return OpenGround.shut_by(K.ground, rect(at, R, yaw), (K.places as Array) + [[D[1], "door"]])


## What has to stay free on a quay, worked out once and kept until something on it or beside it changes:
## {"poly", "inner" (the paving without its rim), "runs", "blocks" ([[outline, box, the words, which], ...]), "some" (level ways, by the lane they come from), "ground", "places" (as OpenGround.shut_by asks)}
static func keeps(f: PlotField, q: Dictionary) -> Dictionary:
	var ws := f.quays().ways(q)
	var key := hash([f.quays()._ways[q.at][0], f.services.size(), f.plots.houses.size(), q.poly])
	if _kept.has(q.at) and int(_kept[q.at][0]) == key:
		return _kept[q.at][1]
	var W: Dictionary = cfg.words
	var poly := PackedVector2Array(q.poly)
	var K := {"poly": poly, "inner": poly, "blocks": [], "some": {}, "places": [], "runs": Quay.runs(q.poly, q.pts, 0.0, q.get("turns"))}
	var rim := Geometry2D.offset_polygon(poly, -float(cfg.edge), Geometry2D.JOIN_MITER)
	rim.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return Quay.size(a) > Quay.size(b))
	if not rim.is_empty():
		K.inner = rim[0]
	var add := func(shape: PackedVector2Array, words: String, which: String) -> void:
		if shape.size() > 2:
			K.blocks.append([shape, Quay.box_of(shape), words, which])
	var line := func(pts: PackedVector2Array, half: float, words: String, which: String, ends := Geometry2D.END_SQUARE) -> void:
		for s in Geometry2D.offset_polyline(pts, half, Geometry2D.JOIN_MITER, ends):
			if not Geometry2D.is_polygon_clockwise(s):
				add.call(s, words, which)
	for w in ws:
		var kind := str(w.kind)
		var half := float(w.get("half", cfg.half.get(kind, cfg.half["else"]))) + float(cfg.way)
		var pts := PackedVector2Array(w.pts)
		if kind == "pier":                                       # (where one steps on to it)
			pts = pts.slice(-2)
		if pts.is_empty():
			continue
		if kind in ["level", "quay"]:
			for s in Geometry2D.offset_polyline(pts, half, Geometry2D.JOIN_MITER, Geometry2D.END_BUTT):
				(K.some.get_or_add("%s %s" % [kind, w.get("touch", w.of.at if w.has("of") else "")], []) as Array).append(s)
		else:
			line.call(pts, half, str(W.way) % str(cfg.ways.get(kind, cfg.ways.level)), "way")
		if kind == "slope":
			add.call(Geometry2D.offset_polygon(Ramps.shape(w), float(Ramps.cfg.beside), Geometry2D.JOIN_MITER)[0], str(W.way) % str(cfg.ways.slope), "way")
		K.places.append([pts[-1], str(cfg.ways.get(kind, cfg.ways.level))])
	for e in f.quays().doors(q):                                # the stone way to a lane, with the room it asked for when it was found, or it would find itself another place
		if e[2].has("line"):
			var clear := RampJoin.half_of(e[2]) + float(RampJoin.cfg().clear) + float(cfg.beside)
			line.call(Quay.plainer(PackedVector2Array(e[2].line), 0.05, false), clear, str(W.way) % str(cfg.ways.way), "way")
			line.call(PackedVector2Array([e[0], e[2].line[-1]]), float(cfg.way), str(W.way) % str(cfg.ways.way), "way")
	var g := float(cfg.goods)
	add.call(PackedVector2Array(range(8).map(func(k: int) -> Vector2: return (q.at as Vector2) + Vector2.from_angle(TAU * k / 8.0) * g)), str(W.goods), "goods")
	K.places.append([q.at, "landing"])
	var far := float(q.far) + 14.0
	for s in f.services:
		if Towns.has_piazza(str(s.kind)) or str(s.kind) in ["quay", "dock", "pier", "breakwall", "slipway"] or (s.at as Vector2).distance_to(q.at) > far + float(s.get("far", 0.0)):
			continue
		var shapes := [rect(s.at, room(str(s.kind)), PlotField.svc_yaw(s) if s.has("face") else int(s.get("turn", 0)) * PI * 0.5, float(cfg.beside))] if knows(str(s.kind)) and not Stands.has(s) else PlotField.service_shapes(s, float(cfg.beside))
		for shape in shapes:
			add.call(PackedVector2Array(shape), str(W.thing) % str(Households.cfg.services[s.kind].name), "thing")
		if Geometry2D.is_point_in_polygon(s.at, poly):
			if has_door(s):
				add.call(_step(door(s)), str(W.shuts) % str(Households.cfg.services[s.kind].name), "door")
			K.places.append([door(s)[1] if has_door(s) else s.at, str(Households.cfg.services[s.kind].name)])
	for h in f.plots.houses:
		if (h.poly[0] as Vector2).distance_to(q.at) < far + 20.0:
			for shape in Geometry2D.offset_polygon(PackedVector2Array(h.poly), float(Households.cfg.services.clear), Geometry2D.JOIN_MITER):
				add.call(shape, str(W.house), "house")
	for L in f.plots.lines:
		var run := PackedVector2Array()
		for i in L.pts.size() + 1:
			if i < L.pts.size() and (L.pts[i] as Vector2).distance_to(q.at) < far:
				run.append(L.pts[i])
				continue
			if run.size() > 1:
				line.call(run, f.plots.half_w + float(cfg.lane), str(W.lane), "lane")
			run = PackedVector2Array()
	line.call(Quay.plainer(PackedVector2Array(q.pts), 0.05, false), float(cfg.water), str(W.water) % float(cfg.water), "water")
	var blocks := []                                           # (as QuayTool.ground, but the heaps of gear: those give way)
	for b in f.ground_blocks(q.at, float(q.far) + 2.0):
		if Array(b).any(func(p: Vector2) -> bool: return Quay.away(poly, p) < 1.0):
			blocks.append(b)
	for t in f.quays().bollards(q, ws):
		blocks.append(t.poly)
	blocks.append_array(f.quays()._on_paving(q))
	for w in ws:
		if str(w.kind) == "slope":
			blocks.append(Ramps.shape(w))
	K["ground"] = {"at": q.at, "y": float(q.y_deck), "outline": Quay.outline(q.poly), "blocks": blocks}
	_kept[q.at] = [key, K]
	return K


## The sea edge beside a spot: [the way it runs, the way to sea, how far off the water is].
static func _edge(K: Dictionary, p: Vector2) -> Array:
	var best := [INF, 0.0]
	var on := {}
	for L in K.runs:
		var e := Quay.nearest(L, p)
		if float(e[0]) < float(best[0]):
			best = e
			on = L
	if on.is_empty():
		return [Vector2(1, 0), Vector2(0, 1), 0.0]
	var s := Quay.spot(on, float(best[1]))
	return [s[1], s[2], best[0]]


static func _nearest(p: Vector2, poly: PackedVector2Array) -> Vector2:
	var best := p
	var bd := INF
	for i in poly.size():
		var e := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
		if e.distance_squared_to(p) < bd:
			bd = e.distance_squared_to(p)
			best = e
	return best


## Does a building on this quay stand where one steps on to a flight of steps at its edge? (N5: the player's own; the same room the flight keeps free afterwards.)
static func at_head(f: PlotField, q: Dictionary, top: Vector2, way: Vector2, half: float) -> bool:
	ready()
	var free := Geometry2D.offset_polyline(PackedVector2Array([top - way * 0.9, top]), half + float(cfg.way), Geometry2D.JOIN_MITER, Geometry2D.END_SQUARE)
	for s in f.services:
		if s.has("on_quay") and (s.at as Vector2).distance_to(top) < 30.0 and Geometry2D.is_point_in_polygon(s.at, PackedVector2Array(q.poly)):
			if not free.is_empty() and not Geometry2D.intersect_polygons(free[0], door(s)[3]).is_empty():
				return true
	return false


## A building beside a quay that stands partly on it: the words for that, or "".
static func half_on(f: PlotField, kind: String, own: Array) -> String:
	if not knows(kind):
		return ""
	var less := Geometry2D.offset_polygon(PackedVector2Array(own), -float(cfg.half_on), Geometry2D.JOIN_MITER)
	if less.is_empty():
		return ""
	for q in f.quays().standing():
		if (q.at as Vector2).distance_to(own[0]) < float(q.far) + 40.0 and not Geometry2D.intersect_polygons(less[0], PackedVector2Array(q.poly)).is_empty():
			return str(cfg.words.half_on)
	return ""


## What the player should know before he builds it there, though it may stand: nobody gets on to this quay, or no cart gets off it ("" = nothing).
static func warning(f: PlotField, kind: String, q: Dictionary) -> String:
	if not f.quays().joined(q):
		return str(cfg.words.no_way)
	if kind == "cart_shed":
		var well := Towns.well_of(int(q.get("town", 0)), f.services)
		if well >= 0 and not f._cart_way(q.at, f.services[well].at):
			return str(cfg.words.no_cart)
	return ""

