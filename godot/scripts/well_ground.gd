class_name WellGround
extends RefCounted
## COT2 (30 Dec 2026, Adam): how far the wells reach, asked of the ground itself and not only of the lanes, and where a cistern does some good. Sums only, nothing here draws
## (scripts/well_ground_view.gd does). It decides nothing: every answer is the rules' own, the walk along the lanes as Households.house_efforts measures it, from the same kept maps.
##   A spot: {"town", "wells" (that town has a well: it is limited), "well" (effort to the nearest well), "food" (to the nearest stall that sells food)}; INF = no way there.
##   A cistern's homes: wherever a cottage has room out of every well's reach (Cottages.room_at), and the houses without water that stand there already.
##   The picture: one point every `cell` metres round the lanes: red = the walk to a well, green = the walk of its homes to food (128 = as far as a family goes), blue = a cistern can stand there and has homes near.
## Worked out a little in each picture and kept until a lane, a well, a stall or a house changes. The numbers: data/water_line.json "ground".

const FAR := 255
const EDGE := 128                         # just out of reach

var f: PlotField
var picture := {}                         # what the view paints from: {"box": Rect2, "w", "h", "bytes"}
var version := 0                          # goes up with each new picture
var ms := 0.0                             # what the last one cost, all its pieces together
var dearest := {}                         # the longest piece of each sort of work, ms
var _for := 0                             # what the picture was worked out from
var _hooks_for := 0                       # and what the ways on to the lanes were
var _hooks := {}                          # cell -> [as a house there asks, as the towns are told apart]
var _seen := ""
var _do := []                             # the pieces of work that are left: Callables that say true when done
var _i := 0
var _cells := []
var _set := {}
var _vals := {}
var _maps := {}                           # town -> _town_maps
var _want := 0
var _things := []                         # what a cistern has to keep clear of (_thing)
var _yards := []                          # and what a cottage has to
var _homes := []                          # [where a home would be, or is; its walk to food; its town; its ways on to the lanes; the walk from there to every point of them]
var _lane_pts := PackedVector2Array()
var _squares := {}


func _init(field: PlotField) -> void:
	f = field


static func C() -> Dictionary:
	WaterLine.ready()
	return WaterLine.cfg.ground


static func food_reach() -> float:
	Households.ready()
	return float(Households.cfg.needs.food.reach)


## One spot, now (the words beside the pointer). The same sums as the picture's.
func spot(at: Vector2) -> Dictionary:
	var hh := f.walk_map()                                     # (_hooks_work and not hooks(): what is only pointed at is not kept, or it would all be asked again at the next lane)
	var tid := f.town_on_map(at, true, hh._hooks_work(at, f.height(at.x, at.y)))
	return _measure(hh._hooks_work(at, f.lane_y_at(at)), tid, _town_maps(tid))


## [has it a well?, the walk to its wells from every point of the lanes, and to its stalls].
func _town_maps(tid: int) -> Array:
	var mine: Array = f.walk_facts().services.filter(func(s): return int(s.get("town", -1)) == tid)
	var N: Dictionary = Households.cfg.needs
	return [WaterLine.towns_with_water(f.services).has(tid), f.households.effort_map(N.water.from, mine), f.households.effort_map(N.food.from, mine)]


func _measure(hks: Array, tid: int, M: Array) -> Dictionary:
	return {"town": tid, "wells": M[0], "well": Households.over(M[1], hks), "food": Households.over(M[2], hks)}


## No plot here for want of a well? (WaterLine.beyond, for one spot.)
static func dry(S: Dictionary) -> bool:
	return bool(S.wells) and not WaterLine.in_reach(float(S.well))


## What a cistern here would be worth: "" = homes come up round it, "well" = a well reaches it, "lane" = no lane near, "room" = no home has room near it, "food" = most of its homes
## could not walk to the market. (As the picture found it for the square of ground it lies in.)
func worth(at: Vector2) -> String:
	var S := spot(at)
	if WaterLine.in_reach(float(S.well)):
		return "well"
	if is_inf(float(S.well)) and is_inf(float(S.food)):
		return "lane"
	return str(_vals.get(Vector2i((at / float(C().cell)).round()), {}).get("worth", "")) if not picture.is_empty() else ""


## Asked in each picture while one of the tools is in hand: is the picture that of the town as it stands? If not, work on it until `until`.
func look(until: int) -> void:
	if not f._steps.is_empty() or f.town_behind():             # the town itself comes first
		return
	var seen: String = f._marks_key()
	if seen != _seen:
		_seen = seen
		var now := _from()
		if now != (_want if not _do.is_empty() else _for):
			_begin(now)
	while not _do.is_empty() and Time.get_ticks_usec() < until:
		var t := Time.get_ticks_usec()
		var _fn := FreezeLog.now()
		var what := str((_do[0] as Callable).get_method())
		if (_do[0] as Callable).call():
			_do.pop_front()
			_i = 0
		FreezeLog.fine("the wells' ground: " + what, _fn)
		var took := (Time.get_ticks_usec() - t) / 1000.0
		ms += took
		dearest[what] = maxf(took, float(dearest.get(what, 0.0)))
		if OS.get_cmdline_user_args().has("--dear") and took > 8.0:
			print("Wells: %s at %d of %d took %.1f" % [what, _i, _cells.size(), took])


func busy() -> bool:
	return not _do.is_empty()


## The whole of it at once (tests).
func whole() -> void:
	_seen = ""
	look(Time.get_ticks_usec() + 600000000)


func _from() -> int:
	var W := f.walk_facts()
	return hash([W.walk_key, W.services.map(func(s): return [str(s.kind), s.at, s.get("y", 0.0), s.get("town", 0)]), f.services.map(func(s): return [s.has("site"), s.get("turn", 0)]),
		f.plots.houses.map(func(h): return h.c), Play.approved, Levelling.pads.size(), WaterLine.on(), Households.cfg.needs.food.reach, Households.cfg.needs.water.reach])


func _begin(now: int) -> void:
	_want = now
	_i = 0
	ms = 0.0
	dearest = {}
	var key: int = f.walk_facts().walk_key
	if key != _hooks_for:
		_hooks_for = key
		_hooks = {}
		_cells = []
		_set = {}
	_vals = {}
	_maps = {}
	_do = [_find_cells, _find_hooks, _find_efforts, _find_things, _find_homes, _find_walks, _find_places, _paint]


## The squares of ground from which a door could get on to a lane or a piazza.
func _find_cells() -> bool:
	if not _hooks.is_empty():                                  # (the same lanes as before)
		return true
	f.walk_map()
	var P: PackedVector2Array = PackedVector2Array(f.households._p)
	var cell := float(C().cell)
	var far := float(Households.cfg.effort.max_off_lane)
	var n := ceili(far / cell)
	for k in 40:
		if _i >= P.size():
			_cells = _set.keys()
			return true
		var p := P[_i]
		_i += 1
		var c := Vector2i((p / cell).round())
		if _set.has(c) and _set[c]:                             # (another lane point in the same square has been here)
			continue
		for x in range(-n, n + 1):
			for z in range(-n, n + 1):
				var q := c + Vector2i(x, z)
				if not _set.has(q) and (Vector2(q) * cell).distance_to(p) < far + cell:
					_set[q] = false
		_set[c] = true
	return false


## Their ways on to the lanes: the dear part, so on every processor the computer has, and kept while the lanes are the same.
func _find_hooks() -> bool:
	f.walk_map()
	var cell := float(C().cell)
	var some := []
	var to := mini(_cells.size(), _i + 24)
	while some.size() < mini(int(C().at_once), OS.get_processor_count()) and _i < to:
		var c: Vector2i = _cells[_i]
		_i += 1
		if _hooks.has(c):
			continue
		var at := Vector2(c) * cell
		var y := f.height(at.x, at.y)
		if y < float(C().sea):
			_hooks[c] = []
			continue
		var there := f.lane_y_at(at)
		_hooks[c] = [[], []]
		some.append([c, at, there, 0])
		if there != y:
			some.append([c, at, y, 1])
	var hh := f.households
	hh._side_by_side(some, func(i: int) -> void: hh._done[i] = hh._hooks_work(hh._jobs[i][1], hh._jobs[i][2]))
	for i in some.size():
		_hooks[some[i][0]][some[i][3]] = hh._done[i]
		if i + 1 == some.size() or int(some[i + 1][3]) == 0:
			if int(some[i][3]) == 0:                             # (the lane is as high as the ground: one answer for both)
				_hooks[some[i][0]][1] = hh._done[i]
	hh._jobs = []
	hh._done = []
	return _i >= _cells.size()


func _find_efforts() -> bool:
	f.walk_map()
	var cell := float(C().cell)
	for k in 12:
		if _i >= _cells.size():
			return true
		var c: Vector2i = _cells[_i]
		_i += 1
		var H: Array = _hooks[c]
		if not H.is_empty():
			var at := Vector2(c) * cell
			var tid := f.town_on_map(at, true, H[1])
			if not _maps.has(tid):
				_maps[tid] = _town_maps(tid)
			_vals[c] = _measure(H[0], tid, _maps[tid])
	return false


## What stands in a cistern's way, and in a cottage's; and the lanes a cottage may lie at.
func _find_things() -> bool:
	_things = []
	_yards = []
	_homes = []
	var clear := float(Households.cfg.services.clear)
	for h in f.plots.houses:
		_things.append(_thing(h.poly, clear))
		if str(h.kind) != "annex" and not bool(h.get("bare", false)) and (h.has("pid") or Play.is_approved(h) or int(Play.homes.get(f.house_id(h), 0)) > 0):
			if not str(f.households.water_from.get(f.house_id(h), {}).get("by", "")) in ["well", Cisterns.KIND]:
				var S := spot(h.m)
				_home(h.m, float(S.food), int(S.town), h.m)
	for h in f._usable:
		if h.kind != "annex" and Play.is_approved(h):
			_things.append(_thing(h.poly, clear))
	for h in f._planned:
		if h.has("pid") or h.has("of_pid") or Play.is_approved(h):
			_yards.append(_thing(h.poly, 0.0))
	for s in f.services:
		for q in PlotField.service_shapes(s):
			_things.append(_thing(q, 0.0))
		for q in PlotField.service_shapes(s, clear):
			_yards.append(_thing(q, 0.0))
		if Towns.has_piazza(str(s.kind)):
			_yards.append(_thing(Towns.piazza(s.at), 0.0))
	_lane_pts = PackedVector2Array()
	for ln in f.plots.lines:
		var lp: PackedVector2Array = ln.pts
		for k in lp.size():
			_lane_pts.append(lp[k])
			if k > 0 and lp[k].distance_to(lp[k - 1]) > 1.5:
				_lane_pts.append((lp[k] + lp[k - 1]) * 0.5)
	_squares = Cottages._squares(_lane_pts)
	return true


## [its box and the room it wants all round, its outline, that room].
static func _thing(poly: Array, clear: float) -> Array:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	return [box.grow(clear + 0.02), poly, clear]


## Where a cottage has room out of every well's reach.
func _find_homes() -> bool:
	var cell := float(C().cell)
	if not Cottages.on():
		return true
	var asked := 0
	while asked < 2:
		if _i >= _cells.size():
			return true
		var c: Vector2i = _cells[_i]
		_i += 1
		if not _vals.has(c) or WaterLine.in_reach(float(_vals[c].well)) or is_inf(float(_vals[c].food)) and is_inf(float(_vals[c].well)):
			continue
		asked += 1
		var h := Cottages.room_at(Vector2(c) * cell, _lane_pts, _squares, f.plots.half_w, f.height, _yards)
		if h.is_empty():
			continue
		var S: Dictionary = _vals.get(Vector2i((Cottages.door_of(h) / cell).round()), {})
		if not S.is_empty() and not WaterLine.in_reach(float(S.well)):
			var p := Vector2(c) * cell
			if not _homes.any(func(H): return p.distance_to(H[0]) < float(C().home_apart)):
				_home(p, float(S.food), int(S.town), Cottages.door_of(h))
	return false


func _home(at: Vector2, food: float, tid: int, door: Vector2) -> void:
	_homes.append([at, food, tid, f.walk_map()._hooks_work(door, f.lane_y_at(door)), PackedFloat64Array()])


## The walk from each home to every point of the lanes: then each cistern's to its homes is a mere look.
func _find_walks() -> bool:
	var hh := f.walk_map()
	var some := _homes.slice(_i, _i + OS.get_processor_count())
	_i += some.size()
	hh._plain_stretches()
	hh._side_by_side(some, func(i: int) -> void: hh._done[i] = hh.spread(hh._jobs[i][3], -1.0)[0])
	for i in some.size():
		some[i][4] = hh._done[i]
	hh._jobs = []
	hh._done = []
	return _i >= _homes.size()


## The homes a cistern on this square would serve, as Cisterns.share does: the nearest by the walk, at most as many as it serves. How many there are, and how many of them can walk to the market.
func _homes_of(c: Vector2i, tid: int) -> Array:
	var at := Vector2(c) * float(C().cell)
	var near := []
	for H in _homes:
		var d := at.distance_to(H[0])
		if int(H[2]) != tid or d > float(Cottages.cfg.radius) or d < float(C().home_apart):
			continue
		var e := Households.over(H[4], _hooks[c][0])
		if e <= Cisterns.reach():
			near.append([e, 1 if float(H[1]) <= food_reach() else 0])
	near.sort_custom(func(a, b): return a[0] < b[0])
	near = near.slice(0, Cisterns.serves())
	return [near.size(), near.reduce(func(n, H): return n + int(H[1]), 0)]


## Can a cistern stand here? The ground's part of place_service (steepness, the sea, what stands there): not what it costs, for the town may have that tomorrow.
func fits(q: Vector2) -> bool:
	var S: Dictionary = Households.cfg.services[Cisterns.KIND]
	var at: Vector2 = f._place_spot(Cisterns.KIND, q)
	var own: Array = PlotField.service_keep(Cisterns.KIND, at) if is_nan(f.place_face) else PlotField.service_shape({"kind": Cisterns.KIND, "at": at, "face": f.place_face, "turn": 0})
	var box := Rect2(own[0], Vector2.ZERO)
	for p in own:
		box = box.expand(p)
	for T in _things:
		if (T[0] as Rect2).intersects(box):
			if Plots._overlap(T[1], own if T[2] == 0.0 else PlotField.service_keep(Cisterns.KIND, at, T[2])):
				return false
	var lo := INF
	var hi := -INF
	var p_lo := at
	var p_hi := at
	for k in own.size() * 2 + 1:
		var c: Vector2 = at if k == own.size() * 2 else own[k] if k < own.size() else ((own[k - own.size()] as Vector2) + (own[(k + 1) % own.size()] as Vector2)) * 0.5
		var y := f.height(c.x, c.y)
		if y < lo:
			lo = y
			p_lo = c
		if y > hi:
			hi = y
			p_hi = c
	var R: Dictionary = Households.cfg.services.get("slope_rule", {})
	return lo >= float(S.get("min_y", Households.cfg.services.building_min_y)) and hi - lo <= float(R.get("base_most", 4.5)) and (hi - lo) / maxf(0.5, p_hi.distance_to(p_lo)) <= float(S.get("too_steep", R.get("too_steep", 0.42)))


func _find_places() -> bool:
	var cell := float(C().cell)
	var face := f.place_face                                   # (_place_spot leaves its facing there; the building in hand keeps its own)
	var face_at := f._face_spot
	var done := _i >= _cells.size()
	while not done:                                            # (one at a time: on a slope a cistern looks for room for a terrace, up to 0.02 s)
		var c: Vector2i = _cells[_i]
		_i += 1
		var V: Dictionary = _vals.get(c, {})
		done = _i >= _cells.size()
		if V.is_empty() or WaterLine.in_reach(float(V.well)) or is_inf(float(V.well)) and is_inf(float(V.food)):
			continue
		var H := _homes_of(c, int(V.town))
		var far := int(H[1]) * 2 < int(H[0]) if int(H[0]) > 0 else float(V.food) > food_reach()
		V["worth"] = "food" if far else "room" if int(H[0]) == 0 else ""
		V["fits"] = str(V.worth) != "room" and fits(Vector2(c) * cell)
		break
	f.place_face = face
	f._face_spot = face_at
	return done


## The picture: what lies outside it, or has no way to a lane, is out of reach.
func _paint() -> bool:
	_for = _want
	version += 1
	picture = {}
	if _cells.is_empty():
		return true
	var cell := float(C().cell)
	var lo: Vector2i = _cells[0]
	var hi := lo
	for c: Vector2i in _cells:
		lo = lo.min(c)
		hi = hi.max(c)
	lo -= Vector2i.ONE
	hi += Vector2i.ONE
	var w := hi.x - lo.x + 1
	var h := hi.y - lo.y + 1
	var bytes := PackedByteArray()
	bytes.resize(w * h * 4)
	bytes.fill(FAR)
	for i in w * h:
		bytes[i * 4 + 2] = 0
	for c: Vector2i in _cells:
		var i := ((c.y - lo.y) * w + c.x - lo.x) * 4
		var V: Dictionary = _vals.get(c, {})
		if V.is_empty():                                       # the sea: as the land beside it, so that no edge is drawn along the shore
			var r := 0
			var n := 0
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				if _vals.has(c + d):
					r += _byte(_vals[c + d])
					n += 1
			if n > 0:
				bytes[i] = r / n
			continue
		bytes[i] = _byte(V)
		bytes[i + 1] = FAR if str(V.get("worth", "")) == "food" else 0
		bytes[i + 2] = 255 if bool(V.get("fits", false)) else 0
	picture = {"box": Rect2((Vector2(lo) - Vector2(0.5, 0.5)) * cell, Vector2(w, h) * cell), "w": w, "h": h, "bytes": bytes}
	return true


static func _byte(V: Dictionary) -> int:
	if not bool(V.wells):                                      # a town without a well yet is not limited
		return 0
	var share := float(V.well) / WaterLine.reach()
	return clampi(ceili(share * float(EDGE)) - (1 if share <= 1.0 else 0), 0, FAR) if not is_inf(share) else FAR
