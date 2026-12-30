class_name Cottages
extends RefCounted
## Country cottages round a cistern (v1.217, Adam): stand-alone houses that are not fitted to a lane's plots.
## Rules only, no drawing: where they may stand, and the plot each one is kept as. Numbers in data/cottages.json.
##
## A cottage is an ordinary stored, approved plot (Play.fixed), so families, levels, functions, saving and the
## planner treat it like any other house. It carries "cottage" (its model), "cot_at" (where the model stands),
## "cot_yaw", "cot_y" (the level of its yard) and "cot_low" (the lowest ground under the yard).

static var cfg := {}
static var off := false                # --nocottages
static var next := 1
static var why := {}                    # what the last search found, for the tests
static var removed := []               # spots whose cottage the player took away: none comes back there


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/cottages.json"))


static func on() -> bool:
	ready()
	return bool(cfg.on) and not off


static func reset() -> void:
	next = 1
	removed = []
	why = {}


static func to_save() -> Dictionary:
	return {"next": next, "removed": removed}


static func from_save(d: Dictionary) -> void:
	next = int(d.get("next", 1))
	removed = d.get("removed", [])


static func say(key: String, vals := {}) -> String:
	ready()
	var s := str(cfg.words[key])
	for k in vals:
		s = s.replace("{%s}" % k, str(vals[k]))
	return s


static func is_one(h: Dictionary) -> bool:
	return h.has("cottage")


## The same by the house's name alone (plot() gives it), for the rules that know a house by no more.
static func is_id(id: String) -> bool:
	return id.begins_with("cot:")


## COT2 (30 Dec 2026, Adam: "Cottages stop at level 2 yes"): a cottage goes no higher, whatever water it has: a well that comes near later changes nothing.
static func capped(id: String, level: int) -> bool:
	return is_id(id) and level >= Cisterns.level_most()


## A point given in the model's own metres (x right, z to the front) on the ground.
static func spot(at: Vector2, yaw: float, x: float, z: float) -> Vector2:
	return at + Vector2(cos(yaw), -sin(yaw)) * x + Vector2(sin(yaw), cos(yaw)) * z


## A rectangle [left, right, back, front] of the model, as an outline whose first side is the front.
static func rect(at: Vector2, yaw: float, r: Array, more := 0.0) -> Array:
	var l := float(r[0]) - more
	var ri := float(r[1]) + more
	var b := float(r[2]) - more
	var f := float(r[3]) + more
	return [spot(at, yaw, l, f), spot(at, yaw, ri, f), spot(at, yaw, ri, b), spot(at, yaw, l, b)]


## The highest and lowest ground under a yard: [low, high].
static func ground(at: Vector2, yaw: float, r: Array, height: Callable) -> Array:
	var lo := INF
	var hi := -INF
	for i in 4:
		for j in 4:
			var p := spot(at, yaw, lerpf(r[0], r[1], i / 3.0), lerpf(r[2], r[3], j / 3.0))
			var y := float(height.call(p.x, p.y))
			lo = minf(lo, y)
			hi = maxf(hi, y)
	return [lo, hi]


## The height of the yard between its lowest and highest ground: dug in a little on a slope.
static func level(lo: float, hi: float) -> float:
	var fall := hi - lo
	if fall <= float(cfg.cut_from):
		return hi + 0.04
	return hi - minf(float(cfg.cut_most), fall * float(cfg.cut_share))


## The lanes' points sorted into squares, so that a spot looks only at those near it (28 Dec 2026: every spot went through all of them, 0.4 s of a click in a big town).
const SQUARE := 6.0
static func _squares(pts: PackedVector2Array) -> Dictionary:
	var out := {}
	for i in pts.size():
		(out.get_or_add(Vector2i((pts[i] / SQUARE).floor()), []) as Array).append(i)
	return out


## The lane point nearest `p`, of those not further than `most`: [distance, the point]. (INF: none.)
static func _near(p: Vector2, pts: PackedVector2Array, squares: Dictionary, most: float) -> Array:
	var bd := INF
	var bi := -1
	var me := Vector2i((p / SQUARE).floor())
	for ring in int(ceil(most / SQUARE)) + 1:
		if bi >= 0 and SQUARE * (ring - 1) > sqrt(bd):
			break
		for x in range(-ring, ring + 1):
			for y in (range(-ring, ring + 1) if absi(x) == ring else [-ring, ring]):
				for i: int in squares.get(me + Vector2i(x, y), []):
					var d := p.distance_squared_to(pts[i])
					if d < bd or d == bd and i < bi:
						bd = d
						bi = i
	return [sqrt(bd), pts[bi] if bi >= 0 else p]


## Places for up to `room` cottages round a cistern at `at`.
##  lanes: points along the lanes nearby, not more than about 2 m apart; half_w: a lane's half width;
##  height: (x, z) -> metres; keep: outlines nothing may overlap (houses, plots, buildings, piazzas);
##  water: ([spots]) -> [true where a house would live on this kind of water].
## Returns [{"model", "tight", "at", "yaw", "y", "low"}].
static func plan(at: Vector2, room: int, lanes: PackedVector2Array, half_w: float, height: Callable, keep: Array, water: Callable) -> Array:
	return plan_ahead.call(at, room, lanes, half_w, height, keep, water, Callable())


## The same a little at a time: `breathe` is asked now and then; it waits for the next picture when this one's time is up, and says true when nobody wants the answer any more (null).
static func plan_ahead(at: Vector2, room: int, lanes: PackedVector2Array, half_w: float, height: Callable, keep: Array, water: Callable, breathe: Callable):
	ready()
	var out := []
	if room <= 0 or lanes.is_empty():
		return out
	var st := float(cfg.step)
	var rad := float(cfg.radius)
	var cands := []
	var squares := _squares(lanes)
	var n := int(rad / st)
	for ix in range(-n, n + 1):
		if breathe.is_valid() and await breathe.call():
			return null
		for iz in range(-n, n + 1):
			var p := at + Vector2(ix, iz) * st
			if p.distance_to(at) > rad:
				continue
			var near := _near(p, lanes, squares, float(cfg.lane_most))
			if float(near[0]) > float(cfg.lane_most) or float(near[0]) < half_w + 3.0:
				continue
			if float(height.call(p.x, p.y)) < float(cfg.min_y) or removed.any(func(q): return p.distance_to(q) < 7.0):
				continue
			cands.append([p.distance_to(at) + float(near[0]) * 0.5, p, near[1]])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	cands = cands.slice(0, int(cfg.most_tries))
	if cands.is_empty():
		return out
	why = {"spots": cands.size(), "taken": 0, "steep": 0, "dry": 0, "free": 0}
	var taken := keep.duplicate()
	var boxes: Array[Rect2] = []                               # round each of them: only what lies near is looked at closely
	for o in taken:
		boxes.append(_box(o))
	var todo := []                                            # the spots still to be measured, nearest first
	for c in cands:
		if breathe.is_valid() and await breathe.call():
			return null
		var p: Vector2 = c[1]
		var stands := false
		for k in keep.size():
			if boxes[k].has_point(p) and Plots._inside(keep[k], p):
				stands = true
				break
		if stands:
			why.taken += 1
			continue
		var gx := (float(height.call(p.x + 4.0, p.y)) - float(height.call(p.x - 4.0, p.y))) / 8.0
		var gz := (float(height.call(p.x, p.y + 4.0)) - float(height.call(p.x, p.y - 4.0))) / 8.0
		if Vector2(gx, gz).length() > float(cfg.too_steep):
			why.steep += 1
			continue
		todo.append([c[0], p, c[2], gx, gz])
	if todo.is_empty():
		return out
	var wet := []                                             # (last, for the walk to the water costs most)
	var most := 24 if breathe.is_valid() else todo.size()
	for from in range(0, todo.size(), most):
		wet.append_array(water.call(todo.slice(from, from + most).map(func(c): return c[1])))
		if breathe.is_valid() and await breathe.call():
			return null
	why.dry = wet.count(false)
	for k in range(todo.size() - 1, -1, -1):
		if not bool(wet[k]):
			todo.remove_at(k)
	var names: Array = cfg.models.keys()
	var ways := {}                                            # model -> [[cost, place, its outline grown by the gap], ...] of the spots measured so far
	for nm in names:
		ways[nm] = []
	var next := 0                                             # A way costs no less than its spot's own distance: a spot further off than the best one known need not be measured yet
	var dead := {}
	while out.size() < room and dead.size() < names.size():   # the three in turn, so neighbours differ
		var found := false
		for k in names.size():
			var nm: String = names[(out.size() + k) % names.size()]
			if dead.has(nm):
				continue
			var list: Array = ways[nm]
			while true:
				var best := _cheapest(list)
				while next < todo.size() and (best < 0 or float(list[best][0]) > float(todo[next][0])):
					var had := list.size()
					if _measure(todo[next], ways, names, half_w, height, lanes, squares):
						why.free += 1
					next += 1
					if breathe.is_valid() and await breathe.call():
						return null
					if list.size() > had and (best < 0 or float(list[-1][0]) < float(list[best][0])):
						best = list.size() - 1
				if best < 0:
					break
				var w: Array = list.pop_at(best)
				var box := _box(w[2])
				var clash := false
				for t in taken.size():
					if boxes[t].intersects(box) and Plots._overlap(w[2], taken[t]):
						clash = true
						break
				if clash or not bool(water.call([door_of(w[1])])[0]):   # (COT2: a house is asked for at its front, and that lies some metres from the spot: at the edge of a well's reach the well can come to it)
					continue
				out.append(w[1])
				taken.append(rect(w[1].at, w[1].yaw, yard_of(w[1])))
				boxes.append(_box(taken[-1]))
				found = true
				break
			if found:
				break
			dead[nm] = true
	return out


static func _cheapest(list: Array) -> int:
	var best := -1
	for i in list.size():
		if best < 0 or float(list[i][0]) < float(list[best][0]):
			best = i
	return best


## The box round an outline, a hair wider.
static func _box(poly: Array) -> Rect2:
	var b := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		b = b.expand(q)
	return b.grow(0.02)


## How each model could stand at this spot ([distance, spot, the lane point it faces, the slope x and z]), put into `ways`. False: none can.
static func _measure(c: Array, ways: Dictionary, names: Array, half_w: float, height: Callable, lanes: PackedVector2Array, squares: Dictionary) -> bool:
	var p: Vector2 = c[1]
	var gx: float = c[3]
	var gz: float = c[4]
	var to: Vector2 = ((c[2] as Vector2) - p).normalized()
	var lane_yaw := atan2(to.x, to.y)
	var yaws := [lane_yaw, lane_yaw + PI * 0.25, lane_yaw - PI * 0.25]
	if Vector2(gx, gz).length() > 0.04:
		yaws.append(atan2(-gx, -gz))
	var any := false
	for nm in names:
		for tight in [false, true]:
			var r: Array = cfg.models[nm].tight if tight else cfg.models[nm].yard
			var fall := float(cfg.drop_most) if tight else float(cfg.roomy_drop)
			var mx := (float(r[0]) + float(r[1])) * 0.5
			var mz := (float(r[2]) + float(r[3])) * 0.5
			var best := {}
			var bc := INF
			for yaw in yaws:
				var rough := absf(gx * cos(yaw) - gz * sin(yaw)) * (float(r[1]) - float(r[0])) + absf(gx * sin(yaw) + gz * cos(yaw)) * (float(r[3]) - float(r[2]))
				if rough > fall * 1.35:                          # clearly too steep this way round: not worth measuring
					continue
				var o := p - spot(Vector2.ZERO, yaw, mx, mz)
				if _on_lane(rect(o, yaw, r, float(cfg.lane_clear) + half_w), lanes, squares):
					continue
				var g := ground(o, yaw, r, height)
				var drop := float(g[1]) - float(g[0])
				if drop > fall or float(g[0]) < float(cfg.min_y):
					continue
				var cost := drop + float(cfg.face_weight) * (1.0 - cos(yaw - lane_yaw))
				if cost < bc:
					bc = cost
					best = {"model": nm, "tight": tight, "at": o, "yaw": yaw, "y": level(g[0], g[1]), "low": float(g[0])}
			if not best.is_empty():
				any = true
				(ways[nm] as Array).append([float(c[0]) + bc * 4.0, best, rect(best.at, yaw_of(best), r, float(cfg.gap))])
				break                                             # the whole yard fits: no need of the tight one
	return any


## COT2: is there room for a cottage at this spot? One that fits ({} = none), as plan_ahead would find it; only its water is not asked for. keep: [[box, outline], ...].
static func room_at(p: Vector2, lanes: PackedVector2Array, squares: Dictionary, half_w: float, height: Callable, keep: Array) -> Dictionary:
	ready()
	var near := _near(p, lanes, squares, float(cfg.lane_most))
	if float(near[0]) > float(cfg.lane_most) or float(near[0]) < half_w + 3.0 or removed.any(func(q): return p.distance_to(q) < 7.0):
		return {}
	var gx := (float(height.call(p.x + 4.0, p.y)) - float(height.call(p.x - 4.0, p.y))) / 8.0
	var gz := (float(height.call(p.x, p.y + 4.0)) - float(height.call(p.x, p.y - 4.0))) / 8.0
	if Vector2(gx, gz).length() > float(cfg.too_steep):
		return {}
	var by := keep.filter(func(K): return (K[0] as Rect2).grow(12.0).has_point(p))
	if by.any(func(K): return (K[0] as Rect2).has_point(p) and Plots._inside(K[1], p)):
		return {}
	for nm in cfg.models:
		var ways := {nm: []}
		if _measure([0.0, p, near[1], gx, gz], ways, [nm], half_w, height, lanes, squares):
			var w: Array = ways[nm][0]
			var box := _box(w[2])
			if not by.any(func(K): return (K[0] as Rect2).intersects(box) and Plots._overlap(w[2], K[1])):
				return w[1]
	return {}


static func yaw_of(c: Dictionary) -> float:
	return float(c.yaw)


## The level ground a placed one stands on: c = {"model", "tight"}.
static func yard_of(c: Dictionary) -> Array:
	return cfg.models[c.model].tight if bool(c.get("tight", false)) else cfg.models[c.model].yard


static func _on_lane(poly: Array, lanes: PackedVector2Array, squares: Dictionary) -> bool:
	var b := _box(poly)
	var a := Vector2i((b.position / SQUARE).floor())
	var z := Vector2i((b.end / SQUARE).floor())
	for x in range(a.x, z.x + 1):
		for y in range(a.y, z.y + 1):
			for i: int in squares.get(Vector2i(x, y), []):
				if b.has_point(lanes[i]) and Plots._inside(poly, lanes[i]):
					return true
	return false


## The middle of its front, where the walks to it begin (PlotEdit.shape's "m").
static func door_of(c: Dictionary) -> Vector2:
	var r := rect(c.at, c.yaw, yard_of(c))
	return ((r[0] as Vector2) + (r[1] as Vector2)) * 0.5


## The stored plot of one cottage, with everything the game expects of a plot.
static func plot(c: Dictionary, tints: int, trims: int, shutters: int) -> Dictionary:
	ready()
	var poly := rect(c.at, c.yaw, yard_of(c))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([roundi(c.at.x * 2.0), roundi(c.at.y * 2.0), "cottage"])
	var h := PlotEdit.shape({"kind": "strip", "path": -1, "side": 0.0, "s0": 0.0, "s1": 0.0, "joined": false, "floors": 2,
		"seed": rng.randi() % 100000, "wealth": "middle", "tint": rng.randi() % maxi(1, tints), "trim": rng.randi() % maxi(1, trims),
		"shutter": rng.randi() % maxi(1, shutters)}, poly)
	h.erase("hand")
	h["pid"] = "cot:%d" % next
	next += 1
	h["annexes"] = []
	h["cottage"] = str(c.model)
	h["cot_at"] = c.at
	h["cot_yaw"] = float(c.yaw)
	h["cot_y"] = float(c.y)
	h["cot_low"] = float(c.low)
	h["cot_tight"] = bool(c.get("tight", false))
	return h
