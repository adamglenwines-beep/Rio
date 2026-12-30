extends RefCounted
## YARD1 (30 Dec 2026, Adam: "a version of some placed buildings to test doing in 4 corner plot version [...] exactly like manor lords, with size affecting what gets into the plot"):
## a placed building on a plot of four corners. Rules only, no drawing and no mouse: is the shape good, where the building stands in it, how the ground is cut into level floors, where the
## gate and the walls are, and what stands there. The tool: scripts/own_plot_tool.gd. Numbers: data/own_plots.json. Used by preload, without a class_name.
##
## No second system: what stands near is gathered by scripts/gap_ground.gd, things find their places by scripts/suits.gd, and the ground is kept, levelled, saved and drawn as a filled gap is
## (scripts/gap_fills.gd, gap_view.gd), with "of" = the spot of the building it belongs to. It never gives way, and it goes when its building goes.
##
## plan() -> {"why": "" or a word, "kind", "poly": the plot, "at", "yaw", "y": the building, "box": its ground, "floors", "steps", "wall", "things", "rows", "gate", "area", "free", "coin", "stone",
##            "house": {"model", "tight", "at", "yaw", "y", "low"} for a cottage (then "at" is the cistern's)}

const Fills := preload("res://scripts/gap_fills.gd")
const Ground := preload("res://scripts/gap_ground.gd")

static var cfg := {}

var f: PlotField
var ground: Ground
var _gathered := 0
var _mid := Vector2.INF


static func ready() -> void:
	if not cfg.is_empty():
		return
	Fills.ready()
	Suits.ready()
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/own_plots.json"))
	for k in cfg.kinds:
		Fills.looks["own:" + k] = cfg.kinds[k].look


static func words(k: String) -> String:
	ready()
	return str(cfg.words.get(k, k))


static func has(kind: String) -> bool:
	ready()
	return bool(cfg.on) and (cfg.kinds as Dictionary).has(kind)


## The ground that belongs to this building, or {}.
static func of(s: Dictionary) -> Dictionary:
	if not s.has("own_plot"):
		return {}
	for m in Fills.made:
		if m.has("of") and (m.of as Vector2).distance_squared_to(s.at) < 0.01:
			return m
	return {}


static func size_name(area: float) -> String:
	ready()
	var n := ""
	for e in cfg.size_names:
		if area >= float(e[0]):
			n = str(e[1])
	return n


func _init(field: PlotField) -> void:
	f = field
	ready()
	var C: Dictionary = Fills.cfg.duplicate(true)
	(C.find as Dictionary).merge(cfg.find, true)
	(C.ground as Dictionary).merge(cfg.ground, true)
	C.find["half"] = float(cfg.shape.half)
	ground = Ground.new(field, C)


func forget() -> void:
	_gathered = 0
	_mid = Vector2.INF


# ------------------------------------------------------------------ the shape

## What is wrong with the four corners as they were drawn, or "".
static func shape_why(q: PackedVector2Array) -> String:
	var S: Dictionary = cfg.shape
	if q.size() != 4:
		return "next"
	for i in 4:
		var l := q[i].distance_to(q[(i + 1) % 4])
		if l < float(S.side_least):
			return "short"
		if l > float(S.side_most):
			return "long"
	if Geometry2D.segment_intersects_segment(q[0], q[1], q[2], q[3]) != null or Geometry2D.segment_intersects_segment(q[1], q[2], q[3], q[0]) != null:
		return "cross"
	if Suits.size_of(q) > float(S.area_most):
		return "big"
	return ""


## All that stands round this spot, gathered once and again when something has changed.
func _gather(mid: Vector2) -> void:
	var at := (mid / 6.0).round() * 6.0
	var mark: int = hash([ground._mark(at), f.services.size(), Fills.version])
	if mark == _gathered and at == _mid:
		return
	ground.forget()
	ground._w = {"mid": at, "stage": 0}
	while int(ground._w.stage) < 3:
		ground._gather()
		ground._w.stage += 1
	_gathered = mark
	_mid = at


## Ground nobody may take: the sea's edge, too low, his planted terraces. "" = good.
func _bad_ground(P: PackedVector2Array, K: Dictionary) -> String:
	var quay := ground._quay_here()
	var S: Dictionary = Fills.cfg.sea.duplicate()
	S["off"] = float(K.sea_off)
	var low := float(K.get("above_sea", cfg.shape.above_sea))
	S["high"] = low
	for e in Ground._edge_points(P, 2.5):
		var p: Vector2 = e[0]
		if PlotField.height(p.x, p.y) < low or Ground.by_the_sea(p, S, quay):
			return "sea"
		if Terraces.some and Terraces.planted_at(p):
			return "crop"
	return ""


# ------------------------------------------------------------------ the whole plan

## corners = four of them, as PlotDraw.snap gives them. turn = which side is in front, counted from the one the game takes. level = the building's.
func plan(kind: String, corners: Array, turn := 0, level := 1) -> Dictionary:
	return plan_ahead.call(kind, corners, turn, level, Callable())


## The same a little at a time, while the pointer moves on: `breathe` is asked now and then; it waits for the next picture when this one's time is up, and says true when nobody wants the
## answer any more (then null).
func plan_ahead(kind: String, corners: Array, turn: int, level: int, breathe: Callable):
	var K: Dictionary = cfg.kinds[kind]
	var drawn := PackedVector2Array(corners.map(func(c): return c.p))
	var out := {"kind": kind, "why": shape_why(drawn), "poly": drawn, "turn": turn, "level": level}
	if out.why != "":
		return out
	var c := (drawn[0] + drawn[1] + drawn[2] + drawn[3]) * 0.25
	_gather(c)
	if breathe.is_valid() and await breathe.call():
		return null
	var line := PlotDraw.outline(corners, f.zd_rings())             # (along a lane's bend, as his house plots do)
	if Geometry2D.triangulate_polygon(line).is_empty():
		line = drawn
	var bits := PlotDraw.cut(line, ground._w.solid.map(func(s: Array): return s[1]))
	if bits.is_empty():
		out.why = "taken"
		return out
	var P := Ground._plain(bits[0].poly, 0.05)
	if Geometry2D.is_polygon_clockwise(P):
		P.reverse()
	out.poly = P
	out["area"] = Suits.size_of(P)
	if not (bits[0].holes as Array).is_empty():
		out.why = "taken"
		return out
	if float(out.area) < float(cfg.shape.keep_least) * Suits.size_of(drawn):
		out.why = "lost"
		return out
	ground._w["close"] = ground._w.solid.filter(func(s: Array): return (s[0] as Rect2).grow(1.0).intersects(Quay.box_of(P)))
	out.why = _bad_ground(P, K)
	if out.why != "":
		return out
	if breathe.is_valid() and await breathe.call():
		return null
	var tid := f.owner_town(c)
	out["town"] = tid
	if not bool(Towns.book(tid).founded):
		out.why = "town"
		return out
	var land := func(p: Vector2) -> float: return PlotField.height(p.x, p.y)
	# the gate: on the side at a lane, else on the one drawn first
	var front := 0
	var near := float(cfg.shape.at_lane)
	var at_lane := false
	for i in 4:
		var d := 0.0
		for u: float in [0.25, 0.5, 0.75]:
			d += (float(f.plots.nearest(drawn[i].lerp(drawn[(i + 1) % 4], u)).dist) - f.plots.half_w) / 3.0
		if d < near - 0.05:
			near = d
			front = i
			at_lane = true
	var up := _fall(P, land)                                        # [the way uphill, how steep, ...]
	if bool(K.get("slope", false)):                                 # GOAT1: a pen: the hill stays as it is
		return await _pen(out, K, P, drawn, front, turn, up, land, breathe)
	# which way its door looks: at the gate; or sideways, where the hill is kinder to it (a long building along the slope needs half the digging) or only so is there room for it. R and T: as he likes
	var ways := []
	for k: int in ([0, 1, 3] if turn == 0 else [turn]):
		var gate := front if at_lane and k != 2 or k == 0 else (front + k) % 4
		ways.append([_digging(K, kind, drawn, (front + k) % 4, up) + (0.9 if k != 0 else 0.0), (front + k) % 4, gate])
	ways.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	var first := ""
	for w in ways:
		var got = await _lay(out.duplicate(), K, P, drawn, int(w[1]), int(w[2]), up, land, tid, at_lane, breathe)
		if got == null:
			return null
		if got.why == "":
			return got
		if first == "" or got.why == "steep":
			first = got.why
			out = got
	return out


# ------------------------------------------------------------------ a goat pen (GOAT1)

## Its ground is not levelled: goats like it steep. Only the shed gets a small level floor; the wall follows the hill, and what stands there stands on the hill.
func _pen(out: Dictionary, K: Dictionary, P: PackedVector2Array, drawn: PackedVector2Array, front: int, turn: int, up: Array, land: Callable, breathe: Callable):
	var C: Dictionary = K.pen
	if float(out.area) < float(C.area_least):
		out.why = "small"
		return out
	if float(up[1]) > float(C.steep_most) or _broken(P, land, float(C.step_most)) > float(C.broken_most):
		out.why = "steep_pen"
		return out
	var bare := _broken(P, land, -1.0)                              # (how much of it is a cliff's rock: no goat lives of that)
	if bare > float(C.rock_most):
		out.why = "rock_pen"
		return out
	if breathe.is_valid() and await breathe.call():
		return null
	var c := (drawn[0] + drawn[1] + drawn[2] + drawn[3]) * 0.25
	var ga := drawn[front]
	var gb := drawn[(front + 1) % 4]
	var gt := (gb - ga).normalized()
	var gn := gt.orthogonal()
	if gn.dot(c - ga) < 0.0:
		gn = -gn
	# which way the shed's door looks: over the pen, its back to a wall; long along the hill, so that it needs little digging
	var ways := []
	for k: int in ([0, 1, 2, 3] if turn == 0 else [turn]):
		var side := (front + k) % 4
		var t := (drawn[(side + 1) % 4] - drawn[side]).normalized()
		var n := t.orthogonal()
		if n.dot(c - drawn[side]) < 0.0:
			n = -n
		ways.append([_digging(K, str(out.kind), drawn, side, up) + maxf(0.0, -(up[0] as Vector2).dot(n)) * float(up[1]) * 1.5 + (0.4 if k == 2 else 0.0), side, t, n])
	ways.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	out.why = "small"
	for w in ways:
		var t: Vector2 = w[2]
		var n: Vector2 = w[3]
		var side: int = w[1]
		var aside := (1.0 if (up[0] as Vector2).dot(t) >= 0.0 else -1.0) * float(K.aside)
		var S := _stand(K, str(out.kind), P, drawn[side], drawn[(side + 1) % 4], t, n, up, aside)
		if S.is_empty():
			continue
		var h := PlotField.svc_half(str(out.kind))
		var F := _rect((S.at as Vector2) - n * (float(C.apron) - float(C.behind)) * 0.5, t, n, float(h[0]) + float(C.beside), float(h[1]) + (float(C.apron) + float(C.behind)) * 0.5)
		if not Suits._within(F, P):
			continue
		var lo := INF
		var hi := -INF
		for e in Ground._edge_points(F, 0.8):
			var y: float = land.call(e[0])
			lo = minf(lo, y)
			hi = maxf(hi, y)
		var low := hi - float(C.cut_most)                               # as high as the ground before the door, if the hill allows it
		var high := lo + float(C.fill_most)
		if low > high:
			out.why = "steep_pen"
			continue
		var before: Vector2 = (S.at as Vector2) - n * (float(h[1]) + float(C.apron) * 0.5)
		var y := snappedf(clampf(((land.call(before - t * float(h[0])) as float) + (land.call(before + t * float(h[0])) as float)) * 0.5, low, high), 0.01)
		if y < float(Households.cfg.services[str(out.kind)].get("min_y", Households.cfg.services.building_min_y)):
			out.why = "sea"
			continue
		# the goats must be able to get in before the door: a free spot in front of the floor's middle, no more than a hop away
		var ways_in := 0
		for u: float in [-1.5, -1.0, -0.5, 0.0, 0.5, 1.0, 1.5]:
			var q := before - n * (float(C.apron) * 0.5 + 0.75) + t * u
			ways_in += int(Geometry2D.is_point_in_polygon(q, P) and PiazzaShape.edge_dist(P, q) < -0.6 and absf((land.call(q) as float) - y) < float(C.hop_most)
				and not Terraces.on_rock(q) and not range(4).any(func(k): return Terraces.on_rock(q + Vector2.from_angle(k * PI * 0.5) * 1.0)))
		Goats.ready()
		var door: Vector2 = (S.at as Vector2) - n * (float(h[1]) + float(Goats.cfg.beds.front))
		if ways_in < 3 or range(8).any(func(k): return Terraces.on_rock(door + Vector2.from_angle(k * PI * 0.25) * 0.75)):      # (no cliff's rock before the door)
			continue
		# the gate: in the side at the lane, where the way in is free
		var G := {}
		for u: float in [0.5, 0.42, 0.58, 0.35, 0.65, 0.27, 0.73, 0.2, 0.8, 0.12, 0.88]:
			var q := ga.lerp(gb, u) + gn * 0.6
			if not Geometry2D.is_point_in_polygon(q, P) or Terraces.on_rock(q) or Terraces.on_rock(q + gn * 1.5) or _edge_in(q - gn * 1.5, q + gn * 1.5, land):
				continue
			var g := _gate(P, q, -gn, float(K.gate))
			if g.is_empty() or (g.out as Vector2).dot(-gn) < 0.8 or float(g.half) < float(K.gate) * 0.5 - 0.05:      # (a short jog of the plot's edge is no place for a gate)
				continue
			var inn: Vector2 = (g.at as Vector2) - (g.out as Vector2) * 1.2
			if not Geometry2D.is_point_in_polygon(inn, P) or PiazzaShape.edge_dist(P, inn) > -0.6 or range(4).any(func(k): return Terraces.on_rock(inn + Vector2.from_angle(k * PI * 0.5 + 0.4) * 0.8)):
				continue
			if Suits.meet(Ground._strip(g.at, -(g.out as Vector2), float(C.gate_free), float(g.half) + 0.3), F):
				continue
			G = g
			break
		if G.is_empty():
			out.why = "gate_pen"
			continue
		out.merge(S, true)
		out.why = ""
		out.poly = G.poly
		out["gate"] = G
		out["y"] = y
		out["floors"] = [{"poly": F, "y": y, "mat": "earth"}]
		out["steps"] = []
		out["rows"] = []
		out["ring"] = G.poly
		out["goats"] = Goats.count(float(out.area) * (1.0 - bare))
		out["free"] = float(out.area) - Suits.size_of(S.box)
		out["wall"] = _low_wall([{"poly": G.poly}], G.poly, G)
		var around := 0.0
		for i in P.size():
			around += P[i].distance_to(P[(i + 1) % P.size()])
		out["coin"] = roundi(float(out.free) * float(K.coin_m2))
		out["stone"] = maxi(1, roundi(around * float(C.stone_m)))
		_pen_things(out, K, S, F, G, y, t, n, land)
		return out
	return out


## Does the ground break off on the straight way from a to b (a wall of a terrace, a cliff's edge), so that nobody could walk it?
static func _edge_in(a: Vector2, b: Vector2, land: Callable) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.15))
	var was: float = land.call(a)
	for i in range(1, n + 1):
		var y: float = land.call(a.lerp(b, float(i) / n))
		if absf(y - was) > 0.3:
			return true
		was = y
	return false


## The share of a plot's ground where it breaks off too steeply (a cliff, a terrace's wall): more than `most` metres up for one along. most < 0: the share under a cliff's rock.
static func _broken(P: PackedVector2Array, land: Callable, most: float) -> float:
	var B := Quay.box_of(P)
	var n := 0
	var bad := 0
	var z := B.position.y + 0.5
	while z < B.end.y:
		var x := B.position.x + 0.5
		while x < B.end.x:
			var p := Vector2(x, z)
			if Geometry2D.is_point_in_polygon(p, P):
				n += 1
				if most < 0.0:
					bad += int(Terraces.on_rock(p))
					x += 1.0
					continue
				var y: float = land.call(p)
				if maxf(absf((land.call(p + Vector2(0.5, 0)) as float) - y), absf((land.call(p + Vector2(0, 0.5)) as float) - y)) > most * 0.5:
					bad += 1
			x += 1.0
		z += 1.0
	return float(bad) / maxf(1.0, n)


## The trough and the hay before the shed, on its floor; rocks to climb on the hill, deep enough in it to stand on a slope.
func _pen_things(out: Dictionary, K: Dictionary, S: Dictionary, F: PackedVector2Array, G: Dictionary, y: float, t: Vector2, n: Vector2, land: Callable) -> void:
	var C: Dictionary = K.pen
	var h := PlotField.svc_half(str(out.kind))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([snappedf(S.at.x, 0.5), snappedf(S.at.y, 0.5), out.kind])
	out["seed"] = absi(int(rng.seed)) % 1000000
	var things := []
	var out_ := -n                                                  # (out of its door)
	var sd := 1.0 if rng.randf() < 0.5 else -1.0
	for e in C.before:
		var s := PropKit.size(str(e.p), "") if str(e.p) != "hay" else Vector3(1.6, 1.2, 1.35)
		var at: Vector2 = (S.at as Vector2) + t * sd * float(e.side) * (float(h[0]) + float(C.beside) - s.x * 0.5 * float(e.s) - 0.1) + out_ * (float(h[1]) + float(C.apron) - s.z * 0.5 * float(e.s) - 0.12)
		things.append({"p": str(e.p), "v": str(e.get("v", "")), "at": at, "y": y, "yaw": rad_to_deg(atan2(out_.x, out_.y)), "s": float(e.s)})
	var R: Dictionary = C.rocks
	var taken := [F, Ground._strip(G.at, -(G.out as Vector2), float(C.gate_free), float(G.half) + 0.8)]
	var B := Quay.box_of(out.poly)
	var want := clampi(roundi(float(out.area) / float(R.m2)), int(R.n[0]), int(R.n[1]))
	for k in 60:
		if want <= 0:
			break
		var p := B.position + Vector2(rng.randf(), rng.randf()) * B.size
		if not Geometry2D.is_point_in_polygon(p, out.poly) or PiazzaShape.edge_dist(out.poly, p) > -float(R.wall) or Terraces.on_rock(p) or taken.any(func(q): return PiazzaShape.edge_dist(PackedVector2Array(q), p) < float(R.off)):
			continue
		want -= 1
		var s := rng.randf_range(float(R.s[0]), float(R.s[1]))
		var low := INF
		for a in 6:
			low = minf(low, land.call(p + Vector2.from_angle(a * TAU / 6.0) * 0.7 * s))
		var mid: float = land.call(p)
		things.append({"p": "goat_rock", "v": ["A", "B", "C"][rng.randi() % 3], "at": p, "y": snappedf(lerpf(mid, low, 0.35) - 0.05, 0.001), "yaw": rng.randf_range(0.0, 360.0), "s": s})
		taken.append(_rect(p, Vector2.RIGHT, Vector2.DOWN, 1.4, 1.4))
	out["things"] = things


## How much higher the ground is at one end of the building than at the other, if its door looks at this side.
func _digging(K: Dictionary, kind: String, drawn: PackedVector2Array, side: int, up: Array) -> float:
	var t := (drawn[(side + 1) % 4] - drawn[side]).normalized()
	var h: Array = PlotField.svc_half(kind) if not bool(K.get("cottage", false)) else [4.9, 3.0]
	return float(up[1]) * 2.0 * (absf((up[0] as Vector2).dot(t)) * float(h[0]) + absf((up[0] as Vector2).dot(t.orthogonal())) * float(h[1]))


## The plot laid out with the door at one of its sides and the gate at the same or another one. "why" says what is wrong with it.
func _lay(out: Dictionary, K: Dictionary, P: PackedVector2Array, drawn: PackedVector2Array, side: int, gate: int, up: Array, land: Callable, tid: int, at_lane: bool, breathe: Callable):
	var c := (drawn[0] + drawn[1] + drawn[2] + drawn[3]) * 0.25
	var frame := func(i: int) -> Array:                                # [its left end, its right end, along it, into the plot]
		var a := drawn[i]
		var b := drawn[(i + 1) % 4]
		var t := (b - a).normalized()
		var n := t.orthogonal()
		return [a, b, t, n if n.dot(c - a) > 0.0 else -n]
	var A: Array = frame.call(side)
	var E: Array = frame.call(gate)
	var t: Vector2 = A[2]
	var n: Vector2 = A[3]
	# where the building stands: at the higher end of its side; one that looks sideways nearer to the gate
	var aside := (1.0 if (up[0] as Vector2).dot(t) >= 0.0 else -1.0) * float(K.aside)
	if side != gate:
		aside = (1.0 if (E[3] as Vector2).dot(t) < 0.0 else -1.0) * float(K.sideways)
	var S := _stand(K, str(out.kind), P, A[0], A[1], t, n, up, aside)
	if S.is_empty():
		out.why = "small"
		return out
	out.merge(S, true)
	if bool(K.get("cottage", false)):
		if not at_lane and float(f.plots.nearest(S.yard_at).dist) > float(Cottages.cfg.lane_most):
			out.why = "lane"
			return out
		if WaterLine.on() and not _dry(S.yard_at, tid):
			out.why = "well"
			return out
	if breathe.is_valid() and await breathe.call():
		return null
	# the gate: where the way from the door comes out, straight or round one corner
	var bend: Vector2 = S.door
	if side != gate:
		for d: float in [2.4, 1.8, 1.2]:
			bend = (S.door as Vector2) - n * d
			if Geometry2D.is_point_in_polygon(bend, P) and -PiazzaShape.edge_dist(P, bend) > float(K.path):
				break
	var G := _gate(P, bend, -(E[3] as Vector2), float(K.gate))
	if G.is_empty() or side != gate and S.solid.any(func(r): return Suits.meet(Ground._strip(G.at, (bend - (G.at as Vector2)).normalized(), bend.distance_to(G.at), 0.6), r)):
		out.why = "small"
		return out
	P = G.poly
	out.poly = P
	var g := {"at": c, "poly": P, "area": out.area, "why": "", "floors": [], "steps": [], "keep": [], "open": [], "walls": []}
	_terraces(g, S.on_main, G, bend, up, land)
	if g.why != "":
		out.why = g.why
		return out
	g.keep.append_array(S.keep)
	g.keep.append_array(_way_in(g, G, K))
	if breathe.is_valid() and await breathe.call():
		return null
	_flights(g, [G.at, bend])
	if not _leads_in(g, G):
		out.why = "steep"
		return out
	out["y"] = float(g.floors[g.main].y)
	if float(out.y) < float(Households.cfg.services[str(out.kind)].get("min_y", Households.cfg.services.building_min_y)):
		out.why = "sea"
		return out
	out["steps"] = g.steps
	out["gate"] = G
	for r in S.solid:                                               # (a cistern may stand on another floor than the house)
		if _floor_of(g, r) < 0:
			out.why = "steep"
			return out
	if S.has("house"):
		out.house["y"] = out.y
		out.house["low"] = float(out.y) - 0.05
		out["cist_y"] = float(g.floors[_floor_of(g, S.solid[1])].y)
	var free := float(out.area)
	for r in S.solid:
		free -= Suits.size_of(r)
	out["free"] = free
	out["coin"] = maxi(0, roundi(free * float(K.coin_m2)))
	out["stone"] = maxi(0, roundi(free * float(K.stone_m2)))
	g["bend"] = bend
	if breathe.is_valid() and await breathe.call():
		return null
	if not await _parts(out, g, K, S, G, t, n, drawn[0], breathe):
		return null
	return out


## Does no well reach the cottage? (COT2: cottages stand only where the wells do not reach.)
func _dry(at: Vector2, tid: int) -> bool:
	f.water_efforts([{"at": at, "y": f.lane_y_at(at) if PlotField.hill else 0.0, "town": tid}], [], true)
	return str(f.water_by[0]) != "well"


## Which way the ground rises, and how much a metre: a plane laid through the plot.
static func _fall(P: PackedVector2Array, land: Callable) -> Array:
	var B := Quay.box_of(P)
	var every := clampf(sqrt(Suits.size_of(P)) / 11.0, 0.5, 1.3)
	var pts := PackedVector2Array()
	var hs := PackedFloat32Array()
	var z := B.position.y + every * 0.5
	while z < B.end.y:
		var x := B.position.x + every * 0.5
		while x < B.end.x:
			var p := Vector2(x, z)
			if Geometry2D.is_point_in_polygon(p, P):
				pts.append(p)
				hs.append(land.call(p))
			x += every
		z += every
	for p in P:
		pts.append(p)
		hs.append(land.call(p))
	var m := Vector2.ZERO
	var mh := 0.0
	for i in pts.size():
		m += pts[i] / pts.size()
		mh += hs[i] / pts.size()
	var xx := 0.001
	var xz := 0.0
	var zz := 0.001
	var xh := 0.0
	var zh := 0.0
	for i in pts.size():
		var d := pts[i] - m
		xx += d.x * d.x
		xz += d.x * d.y
		zz += d.y * d.y
		xh += d.x * (hs[i] - mh)
		zh += d.y * (hs[i] - mh)
	var det := xx * zz - xz * xz
	var up := Vector2((xh * zz - zh * xz) / det, (zh * xx - xh * xz) / det) if absf(det) > 0.0001 else Vector2.ZERO
	return [up.normalized() if up.length() > 0.01 else Vector2.RIGHT, up.length(), m, mh, pts, hs]


static func _rect(at: Vector2, t: Vector2, n: Vector2, hx: float, hz: float, more := 0.0) -> PackedVector2Array:
	var x := t * (hx + more)
	var z := n * (hz + more)
	return PackedVector2Array([at - x - z, at + x - z, at + x + z, at - x + z])


## Where the building stands: {"at", "yaw", "box", "door", "solid": outlines nobody walks through, "on_main": what has to lie on the main floor, "keep"} and "house" for a cottage.
func _stand(K: Dictionary, kind: String, P: PackedVector2Array, a: Vector2, b: Vector2, t: Vector2, n: Vector2, up: Array, aside: float) -> Dictionary:
	var o := (a + b) * 0.5
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p in P:
		var q := Vector2((p - o).dot(t), (p - o).dot(n))
		lo = lo.min(q)
		hi = hi.max(q)
	var depth := hi.y - maxf(lo.y, 0.0)
	var C: Array = K.court
	var court := clampf(depth * float(C[0]), float(C[1]), float(C[2]))
	var margin := float(K.margin)
	var yaw := atan2(-n.x, -n.y)                                     # the door looks at the front
	if not bool(K.get("cottage", false)):
		var h := PlotField.svc_half(kind)
		var at := _fit(P, o, t, n, float(h[0]) + margin, float(h[1]) + margin, court, aside, lo, hi)
		if at == Vector2.INF:
			return {}
		var box := _rect(at, t, n, float(h[0]), float(h[1]))
		return {"at": at, "yaw": yaw, "box": box, "door": at - n * (float(h[1]) + 0.15), "solid": [box], "on_main": [box], "keep": [_rect(at, t, n, float(h[0]), float(h[1]), 0.12)]}
	Cottages.ready()
	var names: Array = Cottages.cfg.models.keys()
	var from := absi(hash((a / 3.0).round())) % names.size()               # (another first corner, another cottage; the same while the plot is pulled larger)
	var ch := float(PlotField.svc_half(kind)[0]) + 0.3
	for tight: bool in [false, true]:
		for k in names.size():
			var nm: String = names[(from + k) % names.size()]
			var r: Array = Cottages.cfg.models[nm].tight if tight else Cottages.cfg.models[nm].yard
			var hx := (float(r[1]) - float(r[0])) * 0.5
			var hz := (float(r[3]) - float(r[2])) * 0.5
			var at := _fit(P, o, t, n, hx + margin, hz + margin, court, aside, lo, hi)
			if at == Vector2.INF:
				continue
			var yard := _rect(at, t, n, hx, hz)
			var face := -n
			var right := Vector2(cos(yaw), -sin(yaw))
			var spot := at - right * (float(r[0]) + float(r[1])) * 0.5 - face * (float(r[2]) + float(r[3])) * 0.5     # (its models stand off the middle of their yards)
			var W: Array = Cottages.cfg.models[nm].walls
			var walls := PackedVector2Array(Cottages.rect(spot, yaw, W))
			var best := Vector2.INF
			var cost := INF
			for e: Array in [[-1, 0], [1, 0], [-1, 1], [1, 1], [0, 1], [-1, -1], [1, -1]]:                     # its cistern: beside it, behind it, or before it at one end
				for more: float in [0.5, 1.5, 3.0]:
					var q := at + t * float(e[0]) * (hx + ch + more if int(e[1]) == 0 else maxf(0.0, hx - ch)) + n * (float(e[1]) * (hz + ch + more) if int(e[1]) != 0 else clampf(hz - ch, -9.0, 9.0) * (1.0 if hz > ch else 0.0))
					var R := _rect(q, t, n, ch, ch)
					if not Suits._within(R, P) or Suits.meet(R, yard):
						continue
					if int(e[1]) < 0 and absf((q - at).dot(t)) < ch + 1.4:                    # (not in the way from the gate)
						continue
					var way: Vector2 = up[0]
					var c := q.distance_to(at) * 0.35 + absf((q - at).dot(way)) * float(up[1]) * 2.0 + (1.5 if int(e[1]) < 0 else 0.0)
					if c < cost:
						cost = c
						best = q
			if best == Vector2.INF:
				continue
			var tank := _rect(best, t, n, ch - 0.3, ch - 0.3)
			var door := at + face * (hz + 0.15)
			return {"at": best, "yaw": yaw, "box": tank, "door": door, "solid": [yard, tank], "on_main": [yard], "yard_at": at, "house": {"model": nm, "tight": tight, "at": spot, "yaw": yaw}, "walls": walls,
				"keep": [_rect(at, t, n, hx, hz, 0.1), _rect(best, t, n, ch, ch), Ground._strip(best - n * (ch - 0.3), -n, 1.2, 0.7)]}
	return {}


## The middle of a building of this size (half its width, half its depth) in the plot: `court` metres back from the front, `aside` = -1 at the left end, 0 the middle, 1 the right end. INF: no room.
static func _fit(P: PackedVector2Array, o: Vector2, t: Vector2, n: Vector2, hx: float, hz: float, court: float, aside: float, lo: Vector2, hi: Vector2) -> Vector2:
	var want := Vector2((lo.x + hi.x) * 0.5 + aside * maxf(0.0, (hi.x - lo.x) * 0.5 - hx), maxf(lo.y, 0.0) + court + hz)
	var list := []
	var x := lo.x + hx
	while x <= hi.x - hx + 0.01:
		var z := lo.y + hz
		while z <= hi.y - hz + 0.01:
			list.append([absf(z - want.y) + absf(x - want.x) * (0.55 if aside != 0.0 else 1.1), Vector2(x, z)])
			z += 0.8
		x += 0.8
	list.append([-1.0, want])
	list.append([0.4, Vector2(want.x, minf(want.y, hi.y - hz))])
	list.sort_custom(func(p, q): return p[0] < q[0])
	for e in list:
		var at: Vector2 = o + t * (e[1] as Vector2).x + n * (e[1] as Vector2).y
		if Suits._within(_rect(at, t, n, hx, hz), P):
			return at
	return Vector2.INF


# ------------------------------------------------------------------ the gate

## The opening straight before the door: {"at": its middle, "out": the way out, "half", "poly": the plot, with the ends of the opening as corners of its own}.
static func _gate(P: PackedVector2Array, door: Vector2, out: Vector2, wide: float) -> Dictionary:
	var best := INF
	var side := -1
	var at := Vector2.ZERO
	for i in P.size():
		var q = Geometry2D.segment_intersects_segment(door - out * 0.05, door + out * 90.0, P[i], P[(i + 1) % P.size()])
		if q != null and (q as Vector2).distance_to(door) < best:
			best = (q as Vector2).distance_to(door)
			side = i
			at = q
	if side < 0:
		return {}
	var a := P[side]
	var b := P[(side + 1) % P.size()]
	var d := (b - a).normalized()
	var l := a.distance_to(b)
	var half := minf(wide, l - 0.3) * 0.5
	var u := clampf(a.distance_to(at), half + 0.1, maxf(half + 0.1, l - half - 0.1))      # (not round a corner of the plot)
	at = a + d * u
	var o := Vector2(d.y, -d.x)
	if o.dot(out) < 0.0:
		o = -o
	var Q := PackedVector2Array()
	for i in P.size():
		Q.append(P[i])
		if i == side:
			Q.append(a + d * (u - half))
			Q.append(a + d * (u + half))
	return {"at": at, "out": o, "half": half, "poly": Q, "along": d}


# ------------------------------------------------------------------ level ground

## The plot cut into floors: the building's own (g.main), and narrower ones above and below it.
func _terraces(g: Dictionary, on_main: Array, gate: Dictionary, door: Vector2, up: Array, land: Callable) -> void:
	var G: Dictionary = cfg.ground
	var P: PackedVector2Array = g.poly
	var way: Vector2 = up[0]
	var slope: float = up[1]
	var pts: PackedVector2Array = up[4]
	var hs: PackedFloat32Array = up[5]
	var lo := INF
	var hi := -INF
	for p in P:
		lo = minf(lo, p.dot(way))
		hi = maxf(hi, p.dot(way))
	var at_lane := ground._touches(gate.at, 1, 0.6)
	var y_gate: float = f._pave_y((gate.at as Vector2) + (gate.out as Vector2) * 0.6) if at_lane else float(land.call((gate.at as Vector2) + (gate.out as Vector2) * 0.35))
	g["y_gate"] = y_gate
	g["way"] = way
	g["main"] = 0
	if slope * (hi - lo) <= float(G.one):
		var y: float = up[3]
		if absf(y_gate - y) <= float(G.shift):
			y = y_gate
		g.floors = [{"poly": P, "y": snappedf(y, 0.01), "band": 0}]
		return
	var high := func(t: float) -> float: return float(up[3]) + slope * (t - (up[2] as Vector2).dot(way))
	var a := INF
	var b := -INF
	for r in on_main:
		for p in r:
			a = minf(a, (p as Vector2).dot(way))
			b = maxf(b, (p as Vector2).dot(way))
	a -= float(G.beside)
	b += float(G.beside)
	var most := float(G.cut_most) + float(G.fill_most)
	var to := (gate.at as Vector2).dot(way)                          # what lies before the door belongs to it, as far as the hill allows
	if to < a:
		a = minf(a, maxf(to - 0.3, b - most * 0.82 / slope))
	elif to > b:
		b = maxf(b, minf(to + 0.3, a + most * 0.82 / slope))
	if a - lo < float(G.deep_least):
		a = lo
	if hi - b < float(G.deep_least):
		b = hi
	if slope * (b - a) > most:
		g.why = "steep"
		return
	var y0: float = high.call(a)
	var y1: float = high.call(b)
	var y := (y0 + y1) * 0.5
	if to > a - 0.4 and to < b + 0.4:
		y = y_gate
	y = clampf(y, y1 - float(G.cut_most), y0 + float(G.fill_most))
	var cuts := [a, b]                                               # where one floor ends and the next begins, from low to high
	var kinds := [1]
	for e: Array in [[lo, a, -1], [b, hi, 1]]:
		var long := float(e[1]) - float(e[0])
		if long < 0.05:
			continue
		var k := clampi(ceili(slope * long / float(G.rise)), 1, maxi(1, floori(long / float(G.deep))))
		if slope * long / k > float(G.rise_most):
			k = clampi(ceili(slope * long / float(G.rise_most)), 1, maxi(1, floori(long / float(G.deep_least))))
		if slope * long / k > float(G.rise_most) * 1.2:
			g.why = "steep"
			return
		for i in k:
			if int(e[2]) < 0:
				cuts.push_front(float(e[1]) - long * (i + 1) / k)
				kinds.push_front(0)
			else:
				cuts.append(float(e[0]) + long * (i + 1) / k)
				kinds.append(2)
	var main := kinds.find(1)
	var across := way.orthogonal() * 120.0
	var shift := way.orthogonal() * (up[2] as Vector2).dot(way.orthogonal())
	var floors := []
	for k in kinds.size():
		var u := float(cuts[k]) - (1.0 if k == 0 else 0.0)
		var v := float(cuts[k + 1]) + (1.0 if k == kinds.size() - 1 else 0.0)
		var band := PackedVector2Array([way * u - across + shift, way * v - across + shift, way * v + across + shift, way * u + across + shift])
		for q in Geometry2D.intersect_polygons(P, band) if kinds.size() > 1 else [P]:
			q = Ground._plain(q, 0.02)
			if q.size() < 3 or Suits.size_of(q) < 0.05:
				continue
			var sum := 0.0
			var c := 0
			for i in pts.size():
				if Geometry2D.is_point_in_polygon(pts[i], q):
					sum += hs[i]
					c += 1
			floors.append({"poly": q, "y": y if k == main else (sum / c if c > 0 else float(high.call((float(cuts[k]) + float(cuts[k + 1])) * 0.5))), "band": k})
	# each floor lies between its neighbours; those beside the main one come a little nearer to it, and one that is nearly as high becomes part of it
	var was := y
	for k in range(main - 1, -1, -1):
		for F in floors:
			if int(F.band) == k:
				F.y = minf(float(F.y) + (float(G.ease) if k == main - 1 else 0.0), was)
				if was - float(F.y) < float(G.same):
					F.y = was
		was = floors.filter(func(F): return int(F.band) == k).reduce(func(m, F): return minf(m, float(F.y)), was)
	was = y
	for k in range(main + 1, kinds.size()):
		for F in floors:
			if int(F.band) == k:
				F.y = maxf(float(F.y) - (float(G.ease) if k == main + 1 else 0.0), was)
				if float(F.y) - was < float(G.same):
					F.y = was
		was = floors.filter(func(F): return int(F.band) == k).reduce(func(m, F): return maxf(m, float(F.y)), was)
	# the floor at the gate meets the lane where that is only a little
	var K := _at(floors, (gate.at as Vector2) - (gate.out as Vector2) * 0.25)
	if K >= 0 and int(floors[K].band) != main and absf(y_gate - float(floors[K].y)) <= float(G.shift):
		var over_ := float(floors[K].band) > main
		if over_ and y_gate >= y or not over_ and y_gate <= y:
			floors[K].y = y_gate
	for F in floors:
		F.y = snappedf(float(F.y), 0.01)
	g.floors = floors
	for k in floors.size():
		if on_main.all(func(r): return Suits._within(PackedVector2Array(r), floors[k].poly)):
			g.main = k
			return
	g.why = "steep"


static func _at(floors: Array, p: Vector2) -> int:
	for k in floors.size():
		if Geometry2D.is_point_in_polygon(p, floors[k].poly):
			return k
	return -1


## The floor that an outline lies on as a whole (-1: on none; two that are level count as one).
static func _floor_of(g: Dictionary, r: PackedVector2Array) -> int:
	var k := _at(g.floors, (r[0] + r[2]) * 0.5)
	if k < 0:
		return -1
	for p in r:
		var j := _at(g.floors, p.lerp((r[0] + r[2]) * 0.5, 0.02))
		if j < 0 or absf(float(g.floors[j].y) - float(g.floors[k].y)) > 0.02:
			return -1
	return k


## In through the gate: level, or by steps that are let into the floor (where it lies higher than the lane) or come down on to it. What stays free there.
func _way_in(g: Dictionary, gate: Dictionary, K: Dictionary) -> Array:
	var G: Dictionary = cfg.ground
	var T: Dictionary = Fills.cfg.ground.steps
	var at: Vector2 = gate.at
	var inn: Vector2 = -(gate.out as Vector2)
	var k := _at(g.floors, at + inn * 0.25)
	if k < 0:
		return []
	var F: Dictionary = g.floors[k]
	var dy := float(F.y) - float(g.y_gate)
	var half := minf(float(G.stairs_half), float(gate.half) - 0.1)
	gate["level"] = absf(dy) <= float(G.level)
	if gate.level:
		return []
	var n := ceili(absf(dy) / float(T.rise) - 0.25)
	var long := n * float(T.tread)
	if not Suits._within(Ground._strip(at + inn * 0.02, inn, long + 0.5, half + 0.04), F.poly):
		return []
	if dy > 0.0:                                                    # up from the lane: the steps lie in the floor
		if not _let_in(g, F, Ground._strip(at - inn * 0.4, inn, long + 0.4, half + 0.03), float(g.y_gate)):
			return []
		gate["steps"] = n
		g.steps.append([at + inn * long, gate.out, n, half, float(F.y)])
		return [Ground._strip(at + inn * long, inn, 1.0, half + 0.15)]
	gate["steps"] = n
	g.steps.append([at, inn, n, half, float(g.y_gate)])
	return [Ground._strip(at, inn, long + 0.9, half + 0.15)]


## A slot for steps, taken out of a floor: paved at the height of the ground they come down to. false = that would cut the floor in two.
func _let_in(g: Dictionary, F: Dictionary, slot: PackedVector2Array, y: float) -> bool:
	var mine := Geometry2D.intersect_polygons(slot, F.poly)
	var rest := Geometry2D.clip_polygons(F.poly, slot)
	if mine.size() != 1 or rest.size() != 1:
		return false
	F.poly = rest[0]
	g.floors.append({"poly": mine[0], "y": snappedf(y, 0.01), "band": -9, "mat": "cobbles", "slot": true})
	return true


## Steps from each floor down to the next: on the way from the gate to the door where that crosses, else near the middle of their common edge. Where the lower floor is too narrow for them
## they lie in the upper one, as far as they must.
func _flights(g: Dictionary, axis: Array) -> void:
	var S: Dictionary = Fills.cfg.ground.steps
	var way: Vector2 = g.way
	var half := float(cfg.ground.stairs_half)
	var free := float(S.free)
	g["joins"] = []                                                 # which floors one can walk between
	for U in g.floors.duplicate():
		if U.has("slot"):
			continue
		var best := {}
		for L in g.floors:
			if L.has("slot") or int(L.band) != int(U.band) - 1:
				continue
			var dy := float(U.y) - float(L.y)
			var n := maxi(1, ceili(dy / float(S.rise) - 0.25))
			var long := n * float(S.tread)
			var P: PackedVector2Array = U.poly
			for i in P.size():
				var a := P[i]
				var b := P[(i + 1) % P.size()]
				if a.distance_to(b) < 0.3 or absf((b - a).normalized().dot(way)) > 0.1 or PiazzaShape.edge_dist(L.poly, a.lerp(b, 0.5)) > 0.2 and PiazzaShape.edge_dist(L.poly, a.lerp(b, 0.25)) > 0.2:
					continue
				if dy < 0.03:
					g.joins.append([U, L])
					best = {"level": true}
					break
				if a.distance_to(b) < half * 2.0 + 0.3:
					continue
				var tries := []
				var x = Geometry2D.segment_intersects_segment(axis[0], axis[1], a, b)
				if x != null:
					for off: float in [0.0, 0.6, -0.6, 1.2, -1.2]:
						tries.append([absf(off) * 0.1, clampf((a.distance_to(x) + off) / a.distance_to(b), 0.02, 0.98)])
				for u: float in [0.5, 0.35, 0.65, 0.2, 0.8, 0.1, 0.9]:
					tries.append([1.0 + absf(u - 0.5), u])
				for e: Array in tries:
					var p := a.lerp(b, float(e[1]))
					if p.distance_to(a) < half + 0.12 or p.distance_to(b) < half + 0.12:
						continue
					for k in n + 1:                                       # (k of its steps in the upper floor)
						var inn := k * float(S.tread)
						var c := float(e[0]) + inn * 0.05
						if not best.is_empty() and c >= float(best.c):
							break
						if not Suits._within(Ground._strip(p - way * 0.05, -way, long - inn + 0.35, half + 0.05), L.poly):
							continue
						if not Suits._within(Ground._strip(p + way * 0.05, way, inn + 0.6, half + 0.1), P):
							break                                              # (nor would it with more of them)
						if g.keep.any(func(q): return Suits.meet(Ground._strip(p - way * (long - inn), way, long + 0.5, half), PackedVector2Array(q))):
							break
						best = {"c": c, "at": p, "n": n, "long": long, "in": inn, "L": L}
						break
			if best.has("level"):
				break
		if best.is_empty() or best.has("level"):
			continue
		var top: Vector2 = best.at + way * float(best["in"])
		if float(best["in"]) > 0.0 and not _let_in(g, U, Ground._strip(best.at - way * 0.3, way, float(best["in"]) + 0.3, half + 0.03), float(best.L.y)):
			continue
		g.joins.append([U, best.L])
		g.steps.append([top, -way, int(best.n), half, float(U.y)])
		g.keep.append(Ground._strip(top, -way, float(best.long) + free, half + 0.12))
		g.keep.append(Ground._strip(top, way, free, half + 0.12))


## Can one walk in at the gate and up (or down) to the building?
func _leads_in(g: Dictionary, gate: Dictionary) -> bool:
	if not bool(gate.get("level", false)) and not gate.has("steps"):
		return false
	var here := []
	var k := _at(g.floors, (gate.at as Vector2) - (gate.out as Vector2) * 0.25)
	if k >= 0 and g.floors[k].has("slot"):
		var slot: Dictionary = g.floors[k]
		if gate.has("steps"):                                          # (up the steps that lie in the floor)
			k = _at(g.floors, (gate.at as Vector2) - (gate.out as Vector2) * (int(gate.steps) * float(Fills.cfg.ground.steps.tread) + 0.3))
		else:                                                          # (one comes in at the foot of other steps)
			k = -1
			for i in g.floors.size():
				if not g.floors[i].has("slot") and absf(float(g.floors[i].y) - float(slot.y)) < 0.03 and Ground.over([{"poly": g.floors[i].poly}], Geometry2D.offset_polygon(slot.poly, 0.1)[0], 0.02):
					k = i
	if k < 0 or g.floors[k].has("slot"):
		return false
	here.append(g.floors[k])
	var i := 0
	while i < here.size():
		if is_same(here[i], g.floors[g.main]):
			return true
		for j in g.joins:
			for e: Array in [[j[0], j[1]], [j[1], j[0]]]:
				if is_same(e[0], here[i]) and not here.any(func(h): return is_same(h, e[1])):
					here.append(e[1])
		i += 1
	return false


# ------------------------------------------------------------------ what gets in

## The ground in parts, each with its floor and what stands on it; and the wall round it.
## (false: not wanted any more)
func _parts(out: Dictionary, g: Dictionary, K: Dictionary, S: Dictionary, gate: Dictionary, t: Vector2, n: Vector2, a: Vector2, breathe: Callable) -> bool:
	var big: PackedVector2Array = S.solid[0]                          # the building, or the cottage's yard: its front left corner first, seen from inside
	var o := big[0]
	var back := (big[2] - o).dot(n)
	var wide := (big[1] - o).dot(t)
	var P: PackedVector2Array = g.poly
	var half_plane := func(from: float, to: float, along: Vector2) -> PackedVector2Array:
		var s := along.orthogonal() * 200.0
		return PackedVector2Array([o + along * from - s, o + along * to - s, o + along * to + s, o + along * from + s])
	var where := {"all": [P]}
	where["court"] = Geometry2D.intersect_polygons(P, half_plane.call(-99.0, 0.0, n))
	if K.has("beds"):                                                # a cottage's garden: on the largest open side of the house the vegetables, the rest of it and the other sides for fruit trees
		var D: Dictionary = K.beds
		var gap := float(D.gap)
		var before := float(D.before)
		var sides := []
		for e: Array in [[n, back + gap], [-t, gap], [t, wide + gap], [-n, before]]:
			var L: Array = []
			for q in Geometry2D.intersect_polygons(P, half_plane.call(float(e[1]), 299.0, e[0])):
				for m in S.solid:                                             # (without the cistern)
					if not is_same(m, big):
						for x in Ground._less(q, Geometry2D.offset_polygon(m, 0.5)[0]):
							L.append(x)
			sides.append([L.reduce(func(sum, q): return sum + Suits.size_of(q), 0.0), e[0], e[1], L])
		sides.sort_custom(func(x, y): return float(x[0]) > float(y[0]))
		var B: Array = sides[0]
		var all := float(B[0])
		var long := 0.0
		for q: PackedVector2Array in B[3]:
			for p in q:
				long = maxf(long, (p - o).dot(B[1]) - float(B[2]))
		var room: float = sides.reduce(func(sum, e): return sum + float(e[0]), 0.0)
		var beds := minf(room, float(D.first)) + maxf(0.0, room - float(D.first)) * float(D.share)
		var deep := clampf(long * beds / maxf(all, 1.0), float(D.deep[0]), float(D.deep[1])) if all > 1.0 else 0.0
		if long - deep < 2.2:
			deep = long
		where["beds"] = Geometry2D.intersect_polygons(P, half_plane.call(float(B[2]), float(B[2]) + deep, B[1]))
		where["orchard"] = Geometry2D.intersect_polygons(P, half_plane.call(float(B[2]) + deep, 299.0, B[1]))
		for e in sides.slice(1):
			if float(e[0]) > float(D.least):
				where.orchard.append_array(Geometry2D.intersect_polygons(P, half_plane.call(float(e[2]), 299.0, e[1])))
	var left_over := [P]
	var parts := []
	for D: Dictionary in K.parts:
		var mine := []
		for q: PackedVector2Array in (left_over if str(D.where) in ["rest", "all"] else where.get(D.where, [])):
			for w: PackedVector2Array in left_over:
				mine.append_array(Geometry2D.intersect_polygons(q, w).filter(func(x): return not Geometry2D.is_polygon_clockwise(x)) if not is_same(q, w) else [q])
		parts.append([D, mine])
		for q: PackedVector2Array in mine:
			var next := []
			for w: PackedVector2Array in left_over:
				next.append_array(Ground._less(w, q))
			left_over = next.filter(func(x): return Suits.size_of(x) > 0.02)
	# the floors, cut along the parts
	var floors := []
	var of_part := []
	for i in parts.size():
		for q: PackedVector2Array in parts[i][1]:
			for F in g.floors:
				if F.has("slot"):
					continue
				for x in Geometry2D.intersect_polygons(F.poly, q):
					x = Ground._plain(x, 0.015)
					if x.size() > 2 and Suits.size_of(x) > 0.03 and not Geometry2D.is_polygon_clockwise(x) and not Geometry2D.triangulate_polygon(x).is_empty():
						floors.append({"poly": x, "y": float(F.y), "mat": str(parts[i][0].mat)})
						of_part.append(i)
	for F in g.floors:
		if F.has("slot"):
			floors.append({"poly": F.poly, "y": float(F.y), "mat": "cobbles"})
			of_part.append(-1)
	out["floors"] = floors
	out["wall"] = _low_wall(floors, P, gate)
	# what stands there
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([snappedf(a.x, 1.0), snappedf(a.y, 1.0), out.kind])
	out["seed"] = absi(int(rng.seed)) % 1000000
	var T := Suits.round_about(f, g.at)
	var taken: Array = g.keep.duplicate()
	var bend: Vector2 = g.bend                                       # from the gate to the door
	for w: Array in [[gate.at, bend], [bend, S.door]]:
		if (w[0] as Vector2).distance_to(w[1]) > 0.1:
			taken.append(Ground._strip(w[0], ((w[1] - w[0]) as Vector2).normalized(), (w[0] as Vector2).distance_to(w[1]) + 0.3, float(K.path)))
	taken.append(Ground._strip(gate.at, -(gate.out as Vector2), 1.6, float(gate.half)))
	var things := []
	var rows := []
	for i in parts.size():
		var D: Dictionary = parts[i][0]
		var mine := []
		for k in floors.size():
			if int(of_part[k]) == i:
				mine.append(floors[k])
		if mine.is_empty():
			continue
		var solid: Array = S.solid.map(func(r): return PackedVector2Array(r))
		var room := 0.0
		for F in mine:
			room += Suits.size_of(F.poly)
			for r in solid:
				for x in Geometry2D.intersect_polygons(F.poly, r):
					room -= Suits.size_of(x)
		var walls := _lean(mine, floors, P, gate, S)
		for W: Dictionary in D.things:
			if room < float(W.get("from", 0.0)):
				continue
			if breathe.is_valid() and await breathe.call():
				return false
			var got := []
			if W.has("pair"):
				got = _pair(W, mine, taken, gate, S, n)
			elif W.has("line"):
				got = _line(W, mine, P, gate, taken, rng)
			elif W.has("grid"):
				got = _grid(W, mine, taken, rng, t, n)
			elif W.has("trees"):
				got = _orchard(W, mine, taken, rng, room)
			else:
				var X := W.duplicate()
				X["tries"] = int(cfg.tries)
				if X.has("per") and X.get("n") is Array:                   # (counted by the open ground of this part, without the building)
					X["n"] = clampi(roundi(room / float(W.per)), int(W.n[0]), int(W.n[1]))
					X.erase("per")
				got = Suits.stand(mine, walls, taken, [X], T, rng.randi())
			for e in got:
				taken.append(round_of(e))
			things.append_array(got)
		if bool(D.get("rows", false)):
			rows.append_array(_rows(K.look.rows, mine, taken, S.door, rng))
	out["things"] = things
	out["rows"] = rows
	return true


## The ground one thing takes. (A tree: its trunk and what is under its lowest branches.)
static func round_of(e: Dictionary, more := 0.1) -> PackedVector2Array:
	var face := Vector2(sin(deg_to_rad(float(e.yaw))), cos(deg_to_rad(float(e.yaw))))
	var big := Vector2.ONE * 0.6
	if str(e.p) == "hay":
		big = Vector2(1.6, 1.35) * float(e.s)
	elif not str(e.p).begins_with("tree:"):
		var s := PropKit.size(str(e.p), str(e.v)) * float(e.s)
		big = Vector2(s.x, s.z)
	return Suits.box(e.at, face, big, more)


## Edges that things may lean on: the plot's wall, the house, and the walls that hold the floor above.
func _lean(mine: Array, floors: Array, P: PackedVector2Array, gate: Dictionary, S: Dictionary) -> Array:
	var out := []
	for k in mine.size():
		var Q: PackedVector2Array = mine[k].poly
		var y := float(mine[k].y)
		for i in Q.size():
			var a := Q[i]
			var b := Q[(i + 1) % Q.size()]
			var l := a.distance_to(b)
			if l < 0.7:
				continue
			var o := Vector2(b.y - a.y, a.x - b.x) / l
			var mid := (a + b) * 0.5
			if absf(PiazzaShape.edge_dist(P, mid)) < 0.06:
				if Geometry2D.get_closest_point_to_segment(gate.at, a, b).distance_to(gate.at) > 0.1:
					out.append([a, b, -o, k])
				continue
			var j := _at(floors, mid + o * 0.2)
			if j >= 0 and float(floors[j].y) > y + 0.35:
				out.append([a, b, -o, k])
	for r: PackedVector2Array in (S.solid if not S.has("walls") else [S.solid[1]]):      # (a cottage has its own things round it)
		for i in 4:
			var a := r[i]
			var b := r[(i + 1) % 4]
			var o := Vector2(b.y - a.y, a.x - b.x).normalized()
			if o.dot((a + b) * 0.5 - (r[0] + r[2]) * 0.5) < 0.0:
				o = -o
			var k := _at(mine, (a + b) * 0.5 + o * 0.3)
			if k >= 0:
				out.append([a + o * 0.05, b + o * 0.05, o, k])
	return out


static func _free(q: PackedVector2Array, mine: Array, taken: Array) -> int:
	if taken.any(func(o): return Suits.meet(q, PackedVector2Array(o))):
		return -1
	for k in mine.size():
		if Suits._within(q, mine[k].poly):
			return k
	return -1


## Is there room for a trunk? (It may stand near the edge of a part, where the next part is as high.)
static func _root(p: Vector2, mine: Array, taken: Array, clear := 0.4) -> int:
	if taken.any(func(o): return PiazzaShape.edge_dist(PackedVector2Array(o), p) < clear):
		return -1
	return _at(mine, p)


static func _tree(W: Dictionary) -> bool:
	return str(W.get("p", "")).begins_with("tree:")


static func _pick(W: Dictionary, k: int) -> String:
	return str(W.v[k % W.v.size()]) if W.get("v") is Array else str(W.get("v", ""))


static func _scale(W: Dictionary, rng: RandomNumberGenerator) -> float:
	return rng.randf_range(float(W.s[0]), float(W.s[1])) if W.get("s") is Array else float(W.get("s", 1.0))


## Two alike, left and right of the gate or of the door.
func _pair(W: Dictionary, mine: Array, taken: Array, gate: Dictionary, S: Dictionary, n: Vector2) -> Array:
	var gate_: bool = str(W.pair) == "gate"
	var at: Vector2 = gate.at if gate_ else S.door
	var inn: Vector2 = -(gate.out as Vector2) if gate_ else -n
	var side := inn.orthogonal()
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var sc := _scale(W, rng)
	for sd: float in [-1.0, 1.0]:
		var p := at + inn * float(W["in"]) + side * sd * maxf(float(W.off), (float(gate.half) + 0.5) if gate_ else 0.0)
		var e := {"p": str(W.p), "v": _pick(W, 0), "at": p, "y": 0.0, "yaw": rad_to_deg(atan2(inn.x, inn.y)), "s": sc}
		var k := _root(p, mine, taken, 0.3) if _tree(W) else _free(round_of(e, 0.02), mine, taken)
		if k < 0:
			return []                                              # (both or none)
		e.y = float(mine[k].y)
		out.append(e)
	return out if absf(float(out[0].y) - float(out[1].y)) < 0.02 else []


## Along the plot's wall, one every so often.
func _line(W: Dictionary, mine: Array, P: PackedVector2Array, gate: Dictionary, taken: Array, rng: RandomNumberGenerator) -> Array:
	var out := []
	var inner := Geometry2D.offset_polygon(P, -float(W["in"]), Geometry2D.JOIN_MITER)
	if inner.is_empty():
		return out
	var Q: PackedVector2Array = Ground._plain(inner[0], 0.1)
	var apart := float(W.apart)
	for i in Q.size():
		var a := Q[i]
		var b := Q[(i + 1) % Q.size()]
		var l := a.distance_to(b)
		var d := (b - a) / maxf(l, 0.01)
		if absf(d.dot(gate.out)) < 0.6 and (str(W.line) == "side" or absf((a - (gate.at as Vector2)).dot(gate.out)) < float(W["in"]) + 0.8):       # (not along the side with the gate)
			continue
		var k := maxi(1, roundi(l / apart))
		for j in k + 1:
			var p := a.lerp(b, float(j) / k) + Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))
			if out.any(func(e): return (e.at as Vector2).distance_to(p) < apart * 0.7):
				continue
			var on := _root(p, mine, taken, 0.45)
			if on >= 0:
				out.append({"p": str(W.p), "v": _pick(W, j), "at": p, "y": float(mine[on].y), "yaw": rng.randf_range(0.0, 360.0), "s": _scale(W, rng)})
	return out


## Stacks in rows in the open middle, with ways between them.
func _grid(W: Dictionary, mine: Array, taken: Array, rng: RandomNumberGenerator, t: Vector2, n: Vector2) -> Array:
	var out := []
	var F := {}
	for q in mine:                                                  # (on the largest floor)
		if F.is_empty() or Suits.size_of(q.poly) > Suits.size_of(F.poly):
			F = q
	var inner := Geometry2D.offset_polygon(F.poly, -float(W.clear), Geometry2D.JOIN_MITER)
	if inner.is_empty():
		return out
	var mid := Quay.box_of(inner[0]).get_center()
	var kinds: Array = W.grid
	var ax := float(W.apart[0])
	var az := float(W.apart[1])
	for j in range(-7, 8):
		var row: Array = kinds[posmod(j * 2, kinds.size())]                # (a row is of one or two sorts, as in a real yard)
		for i in range(-8, 9):
			var K: Array = row if i % 3 != 0 else kinds[posmod(j * 2 + 1, kinds.size())]
			var p := mid + t * i * ax + n * j * az + Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))
			var e := {"p": str(K[0]), "v": str(K[1]), "at": p, "y": float(F.y), "yaw": rad_to_deg(atan2(-n.x, -n.y)) + rng.randf_range(-4.0, 4.0), "s": 1.0}
			var q := round_of(e, 0.12)
			if out.size() >= int(W.most) or not Suits._within(q, inner[0]) or taken.any(func(o): return Suits.meet(q, PackedVector2Array(o))):
				continue
			out.append(e)
	return out


## Fruit trees in loose lines, then wherever there is room left between them; the big ones only where there is much room.
func _orchard(W: Dictionary, mine: Array, taken: Array, rng: RandomNumberGenerator, room: float) -> Array:
	var kinds := []
	var big := room >= float(W.big)
	for k in W.trees:
		if big or k != "olive":
			for i in int(W.trees[k]):
				kinds.append(k)
	var apart := float(W.apart if big else W.small_apart)
	var clear := float(W.clear)
	var out := []
	var plant := func(p: Vector2, F: Dictionary, edge: float, near: float) -> bool:
		if not Geometry2D.is_point_in_polygon(p, F.poly) or -PiazzaShape.edge_dist(F.poly, p) < edge or out.any(func(e): return (e.at as Vector2).distance_to(p) < near) or _root(p, mine, taken, 0.9) < 0:
			return false
		var k: String = kinds[rng.randi() % kinds.size()]
		var S: Array = W.s[k]
		out.append({"p": "tree:" + k, "v": "", "at": p, "y": float(F.y), "yaw": rng.randf_range(0.0, 360.0), "s": rng.randf_range(float(S[0]), float(S[1]))})
		return true
	for F in mine:
		var Q: PackedVector2Array = F.poly
		var size := Suits.size_of(Q)
		if size < 5.0:
			continue
		var along := _long_way(Q)
		var side := along.orthogonal()
		var box := Quay.box_of(Q)
		var mid := box.get_center()
		var had := out.size()
		if size > 30.0:
			for j in range(-9, 10):
				for i in range(-9, 10):
					plant.call(mid + along * (i + (0.5 if j % 2 != 0 else 0.0)) * apart + side * j * apart * 0.88 + Vector2(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.35, 0.35)), F, clear, apart * 0.8)
		var want := ceili(size / (apart * apart * 1.15))
		for i in 80:
			if out.size() - had >= want:
				break
			plant.call(box.position + Vector2(rng.randf(), rng.randf()) * box.size, F, clear * 0.6, apart * 0.85)
	return out


static func _long_way(Q: PackedVector2Array) -> Vector2:
	var best := Vector2.RIGHT
	var l := 0.0
	for i in Q.size():
		var d := Q[(i + 1) % Q.size()] - Q[i]
		if d.length() > l:
			l = d.length()
			best = d / l
	return best


## Rows of vegetables, basil in the one nearest the house: [[a, b, the floor's height, what grows], ...]
func _rows(C: Dictionary, mine: Array, taken: Array, door: Vector2, _rng: RandomNumberGenerator) -> Array:
	var out := []
	var sorts: Array = C.sorts.keys()
	var lines := []
	for F in mine:
		var Q: PackedVector2Array = F.poly
		var along := _long_way(Q)
		var side := along.orthogonal()
		var mid := Quay.box_of(Q).get_center()
		for inner in Geometry2D.offset_polygon(Q, -float(C.edge)):
			for j in range(-24, 25):
				var o := mid + side * j * float(C.apart)
				var bits: Array = Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([o - along * 60.0, o + along * 60.0]), inner)
				for q in taken:
					var left := []
					for grown in Geometry2D.offset_polygon(PackedVector2Array(q), float(C.wide) * 0.5):
						for b in bits:
							left.append_array(Geometry2D.clip_polyline_with_polygon(b, grown))
						bits = left
						left = []
				bits = bits.filter(func(b): return b.size() > 1 and b[0].distance_to(b[-1]) >= float(C.least))
				if not bits.is_empty():
					lines.append([Geometry2D.get_closest_point_to_segment(door, o - along * 60.0, o + along * 60.0).distance_to(door), bits, float(F.y)])
	lines.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
	for k in lines.size():
		for b: PackedVector2Array in lines[k][1]:
			out.append([b[0], b[-1], float(lines[k][2]), sorts[k % sorts.size()]])
	return out


## For who walks there: the low wall of a plot as thin outlines, one for each straight stretch. (m: as in scripts/gap_fills.gd. They end a little short of the gate, so that it is no squeeze.)
static func fence(m: Dictionary) -> Array:
	var out := []
	var W: Array = m.wall
	var i := 0
	while i < W.size():
		var j := i
		while j + 1 < W.size() and (W[j] as Vector2).distance_to(W[j + 1]) < 1.0 and (j == i or absf(((W[j + 1] - W[j]) as Vector2).normalized().cross(((W[j] - W[i]) as Vector2).normalized())) < 0.06):
			j += 1
		if j > i:
			out.append(Ground._strip(W[i], ((W[j] - W[i]) as Vector2).normalized(), (W[i] as Vector2).distance_to(W[j]), 0.22))
		i = maxi(j, i + 1)
	return out


## The middles of the pieces of edge that get the low wall (cut up as GapView._edges does it): all round the plot but for the gate, and not where a house or a building already closes it.
func _low_wall(floors: Array, P: PackedVector2Array, gate: Dictionary) -> Array:
	var step := float(Fills.cfg.ground.step)
	var out := []
	var d: Vector2 = gate.along
	var open := float(gate.half) + float(cfg.wall.off)
	for F in floors:
		var Q: PackedVector2Array = F.poly
		for i in Q.size():
			var a := Q[i]
			var b := Q[(i + 1) % Q.size()]
			var l := a.distance_to(b)
			if l < 0.06:
				continue
			var n := maxi(1, roundi(l / step))
			for j in n:
				var mid := a.lerp(b, (j + 0.5) / n)
				if absf(PiazzaShape.edge_dist(P, mid)) > 0.05 or ground._touches(mid, 2, 0.3):
					continue
				var to := mid - (gate.at as Vector2)
				if absf(to.dot(d)) < open and absf(to.dot(gate.out)) < 0.3:
					continue
				out.append(mid)
	return out
