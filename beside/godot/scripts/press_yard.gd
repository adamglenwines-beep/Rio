class_name PressYard
extends RefCounted
## O2 (28 Dec 2026, Adam: "far too big a footprint ... just make it a new house type for now"): the olive press is a
## house whose family presses olives. Here: which house may become one and what it costs, how many there are, and what
## tells it from the lane: a millstone, mats and oil jars at its wall, and the mill and the screw press beside the
## house where there is room. Rules first (static, asked by the tests), then the looking and drawing for one field.
## Numbers and words: data/press_yard.json. The place tool chooses the house (PlotField), like a brush of one house.

const USE := "olive_press"

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/press_yard.json"))


## Is this placed thing a house's function, given by clicking a house? The function's name, or "".
static func as_use(kind: String) -> String:
	return str((Households.cfg.services.get(kind, {}) as Dictionary).get("as_use", ""))


## How many houses of a town press olives (`houses` as the trades know them: function, town, home_floors).
static func count(houses: Array, use: String, tid: int) -> int:
	var n := 0
	for h in houses:
		if str(h.get("function", "home")) == use and int(h.get("town", -1)) == tid and int(h.get("home_floors", 1)) > 0:
			n += 1
	return n


## Where along a front the pieces go. `taken`: [[from, to], ...] in metres along the wall (doors, with what must stay
## clear beside them; [from, to, true]: only in the way of what hangs on the wall); `mid`: what they gather round (the wide door); `fits`: (piece, u) -> bool, is the ground there free?
## Returns [{the piece, "u": its middle along the wall}].
static func along_front(length: float, taken: Array, mid: float, fits: Callable) -> Array:
	ready()
	var F: Dictionary = cfg.front
	var full := taken.duplicate()
	var out := []
	for P in F.pieces:
		var best := NAN
		var u := float(F.corner) + float(P.from)
		while u <= length - float(F.corner) - float(P.to):
			if (is_nan(best) or absf(u - mid) < absf(best - mid)) \
					and not full.any(func(t): return (t.size() < 3 or P.has("up")) and u + float(P.to) > float(t[0]) and u - float(P.from) < float(t[1])) and fits.call(P, u):
				best = u
			u += 0.1
		if is_nan(best):
			continue
		full.append([best - float(P.from) - float(F.gap), best + float(P.to) + float(F.gap)])
		var got: Dictionary = P.duplicate()
		got["u"] = best
		out.append(got)
	return out


# ---------------------------------------------------------------- one field's presses

var f: PlotField
var _kept := {}                      # house id -> [how all stood, its places]


func _init(field: PlotField) -> void:
	f = field
	ready()


## Why this house cannot become a press, or "". `h` null: there is no house under the pointer.
func why_not(h) -> String:
	var W: Dictionary = cfg.words
	if h == null:
		return str(W.no_house)
	if str(h.get("use", "home")) == USE:
		return str(W.already)
	if int(Play.homes.get(Play.plot_id(h), 0)) <= 0:
		return str(W.empty)
	var why := Uses.can(h, USE)
	return why if why != "" else Coin.cannot_afford(USE, int(h.get("town", 0)))


## The house becomes a press: its town pays. "" when done, else why not.
func make(h) -> String:
	var why := why_not(h)
	if why == "":
		why = Uses.choose(f.plots.houses, h, USE)
	if why != "":
		return why
	Coin.pay(USE, int(h.get("town", 0)))
	f.refresh(f.plan_stale())
	return ""


## The houses that are presses now: {house id: its town}. Asked before and after functions are given, for back().
func now() -> Dictionary:
	var out := {}
	for h in f.plots.houses:
		if h.kind != "annex" and str(h.get("use", "home")) == USE:
			out[f.house_id(h)] = int(h.get("town", 0))
	return out


## Presses that have been given another function: part of the price comes back, as for a building taken away.
func back(was: Dictionary) -> void:
	if was.is_empty():
		return
	var left := now()
	for h in f.plots.houses:
		var id: String = f.house_id(h)
		if h.kind != "annex" and was.has(id) and not left.has(id):
			Coin.refund(USE, int(was[id]))


## For the card: how many olive grower families of the town have room at its presses: [served, room].
func load_of(tid: int) -> Array:
	var growers := 0
	var presses := 0
	for h in f.plots.houses:
		if h.kind == "annex" or int(h.get("town", -1)) != tid:
			continue
		if str(h.get("use", "home")) == USE:
			presses += 1
		elif str(h.get("use", "home")) == "olive_grower":
			growers += maxi(1, int(h.get("families", 1)))
	var room := presses * int(Trades.cfg.trades.olive_grower.press.each)
	return [mini(growers, room), room]


# ---------------------------------------------------------------- what stands there

## The houses that are presses, drawn (not those still going up).
func houses() -> Array:
	return f.plots.houses.filter(func(h): return h.kind != "annex" and str(h.get("use", "home")) == USE and not h.has("cottage"))


## What stands at one press house: [{"prop", "variant", "scale", "at", "yaw", "y", "r" (0 = at the wall)}].
func places(h: Dictionary) -> Array:
	if not f.house_nodes.has(h.key) or not (f.house_nodes[h.key] as Node).has_meta("info"):
		return []
	var id: String = f.house_id(h)
	var sig := hash([h.key, h.m, h.poly, f._f2_sig.get("geo", ""), f._f2_sig.get("lanes", ""), f._f2_sig.get("places", ""), f.door_steps.list.size(), StoneRun.on("stairs"), StoneRun.on("lowstep")])
	if _kept.has(id) and _kept[id][0] == sig:
		return _kept[id][1]
	var out := _at_front(h)
	out.append_array(_in_yard(h, out))
	_kept[id] = [sig, out]
	return out


func _bays(h: Dictionary, i: int) -> Array:
	var walls: Array = f.house_nodes[h.key].get_meta("info").walls
	return walls[i].bays if i < walls.size() else []


func _at_front(h: Dictionary) -> Array:
	var F: Dictionary = cfg.front
	var w: Dictionary = f._wall(h, 0)
	var taken := []
	var mid := float(w.len) * 0.5
	var out := []
	var turn := rad_to_deg(atan2((w.out as Vector2).x, (w.out as Vector2).y))
	var spot := func(u: float, o: float) -> Vector2: return (w.p as Vector2) + (w.dir as Vector2) * u + (w.out as Vector2) * o
	for b in _bays(h, 0):
		if b.ground in ["door", "archdoor"]:
			taken.append([float(b.u) - float(F.door_half), float(b.u) + float(F.door_half)])
			if not _bays(h, 0).any(func(q): return q.ground == "boat"):
				mid = float(b.u)
		elif b.ground in ["boat", "shop"]:
			var half := minf(float(b.w) - float(F.wide_wall), float(F.wide_most)) * 0.5 + float(F.wide_frame)
			taken.append([float(b.u) - half, float(b.u) + half])
			mid = float(b.u)
			if not b.has("lost"):
				out.append({"prop": str(F.board), "variant": "", "scale": 1.0, "at": spot.call(mid, 0.03), "y": float(h.get("floor_y", 0.0)), "r": 0.0, "yaw": turn})
		elif b.ground == "window":
			taken.append([float(b.u) - float(F.window_half), float(b.u) + float(F.window_half), true])
	for lamp in (f.house_nodes[h.key].get_meta("info").walls[0].node as Node).get_children():
		if lamp is MeshInstance3D and (lamp as MeshInstance3D).mesh == Kit.mesh("walllamp", "Lamp"):
			var lu := (lamp as Node3D).position.x
			taken.append([lu - float(F.lamp_half), lu + float(F.lamp_half), true])
	var fits := func(P: Dictionary, u: float) -> bool:
		if P.has("up"):
			return true
		var off_lane: bool = float(P.deep) > float(F.into_lane)
		for du: float in [-float(P.from), 0.0, float(P.to)]:
			for o: float in [0.1, float(P.deep)]:
				var q: Vector2 = spot.call(u + du, o)
				if f.door_steps.on_steps(q, 0.05) or off_lane and f.plots.lane_dist(q) < f.plots.half_w or absf(_ground(q) - _ground(spot.call(u, 0.3))) > float(F.drop) \
						or _in_house(q, h):
					return false
		return true
	for P in along_front(float(w.len), taken, mid, fits):
		var at: Vector2 = spot.call(float(P.u), float(F.from_wall) + float(P.get("out", 0.0)))
		var y := INF
		for o: float in [0.1, float(P.deep)]:
			y = minf(y, _ground(spot.call(float(P.u), o)))
		if P.has("up"):
			y = float(h.get("floor_y", 0.0)) + float(P.up)
		out.append({"prop": str(P.prop), "variant": str(P.get("variant", "")), "scale": float(P.get("scale", 1.0)), "at": at, "y": y, "r": 0.0, "yaw": turn})
	return out


## The mill and the screw press: beside the house, where the ground is free and level, as near to the lane as may be.
func _in_yard(h: Dictionary, at_wall: Array) -> Array:
	var Y: Dictionary = cfg.yard
	var out := []
	var ways := []                                            # before each door: nothing stands there
	for i in (h.local as Array).size():
		var w: Dictionary = f._wall(h, i)
		for b in _bays(h, i):
			if b.ground in ["door", "archdoor", "boat", "shop"] or int(b.get("door_floor", 0)) > 0:
				var a: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * float(b.u)
				ways.append([a, a + (w.out as Vector2) * float(Y.door_out), 1.3 if b.ground in ["boat", "shop"] else float(Y.door_way)])
	var stands := at_wall.map(func(P): return [P.at, 0.6])
	for P in Y.pieces:
		var r := float(P.r)
		var best := {}
		for i in (h.local as Array).size():
			var w: Dictionary = f._wall(h, i)
			if w.face == "party" or float(w.len) < 1.0:
				continue
			var u := 0.0
			while u <= float(w.len):
				for o in Y.outs:
					var at: Vector2 = (w.p as Vector2) + (w.dir as Vector2) * u + (w.out as Vector2) * (r + float(o))
					var d: float = at.distance_to(h.m)
					var score: float = f.plots.lane_dist(at) + d * float(Y.front_pull) + float(o)
					if d <= float(Y.far) and (best.is_empty() or score < float(best.score)) and _free(at, r, h, ways, stands):
						best = {"at": at, "score": score, "out": w.out}
				u += float(Y.step)
		if best.is_empty():
			continue
		stands.append([best.at, r])
		var n: Vector2 = f.plots.nearest(best.at).get("point", h.m)       # turned so that its best side looks at the lane
		var to: Vector2 = (n - best.at) if n.distance_to(best.at) < 20.0 else best.out
		var hi := -INF
		var lo := INF
		for q in _round(best.at, r):
			hi = maxf(hi, _ground(q))
			lo = minf(lo, _ground(q))
		out.append({"prop": str(P.prop), "variant": "", "scale": 1.0, "at": best.at, "y": hi + float(Y.slab.high), "low": lo, "r": r,
			"yaw": rad_to_deg(atan2(to.x, to.y))})
	return out


func _ground(q: Vector2) -> float:
	return f.door_ground(q) if f.hill else 0.0


func _in_house(q: Vector2, own: Dictionary) -> bool:
	for h in f.plots.houses:
		if (h.c as Vector2).distance_squared_to(q) < 400.0 and Plots._inside(h.poly, q) and h != own:
			return true
	return false


static func _round(at: Vector2, r: float) -> Array:
	return [at] + range(10).map(func(k): return at + Vector2.from_angle(TAU * k / 10.0) * r)


func _free(at: Vector2, r: float, h: Dictionary, ways: Array, stands: Array) -> bool:
	var Y: Dictionary = cfg.yard
	if f.plots.lane_dist(at) < f.plots.half_w + r + float(Y.lane_gap):
		return false
	for s in stands:
		if (s[0] as Vector2).distance_to(at) < r + float(s[1]) + 0.1:
			return false
	for w in ways:
		if Geometry2D.get_closest_point_to_segment(at, w[0], w[1]).distance_to(at) < r + float(w[2]):
			return false
	for s in f.services:
		var hf: Array = PlotField.svc_half(str(s.kind))
		if (s.at as Vector2).distance_to(at) < Vector2(float(hf[0]), float(hf[1])).length() + r and not Towns.has_piazza(str(s.kind)):
			return false
		if Towns.on_piazza(s.at, at, r) and Towns.has_piazza(str(s.kind)):
			return false
	var lo := INF
	var hi := -INF
	for q: Vector2 in _round(at, r) + _round(at, r * 0.5):
		var y := _ground(q)
		lo = minf(lo, y)
		hi = maxf(hi, y)
		if hi - lo > float(Y.level) or f.door_steps.on_steps(q, 0.1) or not Terraces.wall_at(q).is_empty() or PlotField.height_raw(q.x, q.y) < 0.6 and f.hill:
			return false
		for o in f.plots.houses + f._empty:
			if (o.c as Vector2).distance_squared_to(q) < 400.0 and Plots._inside(o.poly, q):
				return false
	return true


## Does a mill or a screw press stand before this wall of its house? (Then no pots and barrels go there.)
func beside(h: Dictionary, w: Dictionary) -> bool:
	return places(h).any(func(P): return float(P.r) > 0.0 and Geometry2D.get_closest_point_to_segment(P.at, w.p, w.q).distance_to(P.at) < float(P.r) + 1.6)


## The round of ground each mill and press covers, for the plants and the trodden ground: [[Vector2, ...], ...].
func rounds() -> Array:
	var out := []
	for h in houses():
		for P in places(h):
			if float(P.r) > 0.0:
				out.append(_round(P.at, float(P.r)).slice(1))
	return out


## All of it, into `root`.
func draw(root: Node3D) -> void:
	var mb := MeshBuilder.new()
	var any := false
	for h in houses():
		for P in places(h):
			PropKit.add(root, str(P.prop), Vector3(P.at.x, P.y, P.at.y), float(P.yaw), str(P.variant), {}, float(P.scale))
			if float(P.r) > 0.0:
				any = true
				_slab(mb, P)
	if any:
		var mi := MeshInstance3D.new()
		mi.name = "PressSlabs"
		mi.mesh = mb.commit(f.mats)
		root.add_child(mi)


## Flat stones under a mill, so that it stands level where the ground is not.
func _slab(mb: MeshBuilder, P: Dictionary) -> void:
	var S: Dictionary = cfg.yard.slab
	var r := float(P.r) + float(S.past)
	var top := float(P.y)
	var deep := top - float(P.low) + float(S.deep)
	var c := Vector3(P.at.x, top - deep, P.at.y)
	var n := 14
	for k in n:
		var a := Vector3(cos(TAU * k / n), 0, sin(TAU * k / n)) * r
		var b := Vector3(cos(TAU * (k + 1) / n), 0, sin(TAU * (k + 1) / n)) * r
		var up := Vector3(0, deep, 0)
		mb.tri("rubble", c + up, c + a + up, c + b + up, Vector3.UP)
		mb.quad("rubble", c + a, c + b, c + b + up, c + a + up, (a + b).normalized())
