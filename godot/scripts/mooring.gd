class_name Mooring
extends RefCounted
## M1 (stone and quay run): the harbour master's eyes and hands. Gathers a town's boats, docks, beaches and water for
## HarbourMaster (the rules), keeps what it said in the town's book, works out each boat's way to the open sea, and draws the
## ropes and buoys. Whoever draws or counts a boat asks spot(key). Numbers: data/mooring.json.

const Pace := preload("res://scripts/pace.gd")

var f: PlotField
var spots := {}                         # boat key -> its place (HarbourMaster)
var version := 0                        # goes up when any place changes
var ms := 0.0                           # how long the last working-out took
var ms_parts := []
var _sig := ""
var _ground_sig := ""
var _beach := {}
var _buoys := {}
var _solids: Array = []
var _lanes: Array = []


func _init(field: PlotField) -> void:
	f = field
	HarbourMaster.ready()


func spot(key: String) -> Dictionary:
	return spots.get(key, {})


static func size_of(kind: String) -> Vector2:                 # length and beam, as drawn
	var M: Dictionary = Boatyard.cfg.get("moored", {})
	var k := BoatSizes.scale(kind)
	return Vector2(float(M.get("length", {}).get(kind, 7.1)), float(M.get("beam", {}).get(kind, 2.2))) * k


static func _boat(key: String, kind: String, town: int, from: Vector2, drop: Vector2, reach := INF, ramp := false) -> Dictionary:
	var z := size_of(kind)
	return {"key": key, "kind": kind, "ln": z.x, "bm": z.y, "need": maxf(Routes.depth_need(kind), float(HarbourMaster.cfg.gozzo.least_depth)), "town": town, "from": from, "drop": drop, "reach": reach, "ramp": ramp}


static func _cargo(key: String, kind: String, town: int, from: Vector2, drop: Vector2) -> Dictionary:
	var b := _boat(key, kind, town, from, drop)
	b["beach"] = false
	return b


## Every boat of every town, in the order they choose: boats for founding, sea routes and outposts, the fishing
## families', visitors from other towns and then the idle ones; big boats first in each town, as only they need the deep berths.
func boats() -> Array:
	var out := []
	Routes.ready()
	Boatyard.ready()
	var centre := {}
	for tid in Towns.ids(false):
		var d = f._dock_of(tid)
		var yards := f.town_boatyards(tid)
		centre[int(tid)] = d.at if d != null else (yards[0].at if not yards.is_empty() else Towns.book(tid).at)
	for v in Voyages.list:                                     # UI6: a founding boat keeps its place until it casts off
		if v.has("berth") and str(v.berth.key).begins_with("found:") and Voyages.waits(v) and centre.has(int(v.from)):
			out.append(_boat(str(v.berth.key), str(v.boat), int(v.from), centre[int(v.from)], centre[int(v.from)]))
	for r in Routes.list:
		if Routes.is_land(r) or f._dock_of(int(r.from)) == null or not centre.has(int(r.to)):
			continue
		if f._dock_of(int(r.to)) == null:                       # N37: a town with no dock (being built, say): the boat is run up its beach
			visited(int(r.to))
		out.append(_cargo("route:%d" % int(r.id), str(r.boat), int(r.from), centre[int(r.from)], centre[int(r.from)]))
	for s in f.services:
		if s.has("outpost") and not s.has("site") and int(s.outpost.workers) > 0 and centre.has(int(s.outpost.home)):
			var h := int(s.outpost.home)
			out.append(_cargo("outpost:" + str(s.at), str(s.outpost.boat), h, centre[h], centre[h]))
	var bs: Dictionary = f.trade.get("boats", {})
	var kinds: Dictionary = f.trade.get("boat_kinds", {})
	var reach := float(HarbourMaster.cfg.reach)
	for h in f.plots.houses:
		var hid := f.house_id(h)
		if h.kind == "annex" or not bs.has(hid):
			continue
		var K: Dictionary = kinds.get(hid, {})
		var drop := _drop(hid, h)
		for k in int(bs[hid]):
			var big := not K.is_empty() and k >= int(K.get("gozzo", 0))
			out.append(_boat("fish:%s:%d" % [hid, k], "tartana" if big else "gozzo", int(h.get("town", 0)), h.m, drop, reach, k == 0 and not big and not f.night_house(h)))
	for r in Routes.list:                                     # a visitor is there only by day, so the town's own boats choose before it
		if not Routes.is_land(r) and f._dock_of(int(r.from)) != null and centre.has(int(r.to)):
			out.append(_cargo("visit:%d" % int(r.id), str(r.boat), int(r.to), centre[int(r.to)], centre[int(r.to)]))
			if f._dock_of(int(r.to)) == null:                     # N37: with nothing to tie up to it lands on the beach, as the rule says (A3)
				out[-1]["beach"] = true
	var n := {}
	for e in f.moored_boats():
		var kk := "%d:%s" % [int(e.town), str(e.kind)]
		n[kk] = int(n.get(kk, 0)) + 1
		out.append(_boat("idle:%s:%d" % [kk, int(n[kk]) - 1], str(e.kind), int(e.town), centre[int(e.town)], centre[int(e.town)]))
	for i in out.size():
		out[i]["i"] = i
	out.sort_custom(func(a, b): return a.i < b.i if HarbourMaster.is_big(a) == HarbourMaster.is_big(b) and a.ln == b.ln else a.ln > b.ln)
	return out


## Where a fishing house's catch goes: the store house or stall of the day's trade, else the nearest one, else its own door.
func _drop(hid: String, h: Dictionary) -> Vector2:
	var best: Vector2 = h.m
	var bd := INF
	for s in f.services:
		if s.has("site") or int(s.get("town", 0)) != int(h.get("town", 0)):
			continue
		if str(s.kind) == "fish_stall" or Trades.cfg.get("stores", {}).has(s.kind):
			var d := (s.at as Vector2).distance_to(h.m)
			if d < bd:
				bd = d
				best = s.at
	return best


## V3 (25 Dec 2026): what refresh() will ask for, found out ahead a little at a time (`breathe`: SeaLanes.ahead): the courses boats sail, the beaches and the
## places for buoys that were asked for the last time. They hang only on the ground and what stands on it, so whoever calls refresh() in the
## meantime simply finds some of it done. False: broken off.
func ahead(breathe: Callable) -> bool:
	if PlotField.land != "island":
		return true
	for e in f.boat_ends():
		if e.size() < 3 and not await SeaLanes.ahead(e[0], e[1], breathe):
			return false
	var g := _ground()
	if g != _ground_sig:
		var asked := [_beach.keys(), _buoys.keys()]
		_new_ground(g)
		_solids = _solid_things()
		_lanes = f.boat_courses()
		for tid in asked[0]:
			if await breathe.call():
				return false
			if Towns.ids(false).has(tid):
				await _find_beach(tid, breathe)
		for k in asked[1]:
			if await breathe.call():
				return false
			if Towns.ids(false).has(k[0]):
				await _find_buoys(k[0], k[1], breathe)
	return true


func _new_ground(g: String) -> void:
	_ground_sig = g
	_beach = {}
	_buoys = {}


## Every place as refresh() would give it, worked out ahead and put aside: [what it was worked out for, the places].
var _next := []

## V3: then those places, and the courses from them (nobody sees them before refresh() puts them in place).
func places_ahead(breathe: Callable) -> bool:
	if PlotField.land != "island":
		return true
	var list := boats()
	var sig := _places_sig(list, _ground())
	if sig == _sig:
		return true
	if await breathe.call():
		return false
	_solids = _solid_things()
	_lanes = f.boat_courses()
	var got := {}
	var known := world()                                       # a beach or buoys nobody has asked for yet: noted, looked for a little at a time, and once more
	var asked := {}
	known["beach"] = func(tid: int) -> Array:
		if not _beach.has(tid):
			asked[tid] = true
		return _beach.get(tid, [])
	known["buoys"] = func(tid: int, big: bool) -> Array:
		if not _buoys.has([tid, big]):
			asked[[tid, big]] = true
		return _buoys.get([tid, big], [])
	while true:
		asked.clear()
		got = HarbourMaster.allot(list, known, _kept())
		if asked.is_empty():
			break
		for k in asked:
			if k is Array:
				await _find_buoys(k[0], k[1], breathe)
			else:
				await _find_beach(k, breathe)
			if _ground() != _ground_sig or await breathe.call():   # (the ground has changed meanwhile, or nobody wants it any more)
				return false
	_next = [sig, got]
	for b in list:                                             # (28 Dec 2026) where the crew of a boat at a buoy comes ashore: some 25 whole ways each, 0.2 s together after every change
		if got.has(b.key) and not await f.feet().ashore_ahead(got[b.key], b, breathe):
			return false
	var legs := []                                             # from where to where the courses go that course() and course_to() will ask for
	for r in Routes.list:
		var pa: Dictionary = got.get("route:%d" % int(r.id), {})
		var pb: Dictionary = got.get("visit:%d" % int(r.id), {})
		if not pa.is_empty() and not pb.is_empty():
			legs.append([_off(pa), _off(pb)])
	for s in f.services:
		var pa: Dictionary = got.get("outpost:" + str(s.at), {})
		if s.has("outpost") and not pa.is_empty():
			var ab := f.outpost_ends(s)
			if not ab.is_empty():
				legs.append([_off(pa), ab[1]])
	for e in legs:
		if not await SeaLanes.ahead(e[0], e[1], breathe):
			return false
	return not await breathe.call()


func _places_sig(list: Array, g: String) -> String:
	var sig := g
	for b in list:
		sig += "%s%s%s;" % [b.key, b.kind, str(b.drop) if (b.key as String).begins_with("fish") else ""]
	return sig + ("" if BeachHaul.on() else "glide")             # P2: off a beach the course begins elsewhere with the switch off


func _kept() -> Dictionary:
	var kept := {}
	for tid in Towns.ids():                                   # kept in the town's book until a dock, pier, ramp or breakwall changes
		var bk := Towns.book(tid)
		if str(bk.get("berths_for", "")) == _harbour_sig(tid):
			kept.merge(bk.get("berths", {}))
	return kept


## Has places_ahead() just found what refresh() will ask for? (V3; not when a boat has come while it was at it)
func known() -> bool:
	if PlotField.land != "island":
		return true
	var sig := _places_sig(boats(), _ground())
	return sig == _sig or (not _next.is_empty() and _next[0] == sig)


## Has a boat, a dock or the ground by the water changed since the places were given out? (V3)
func changed() -> bool:
	return PlotField.land == "island" and _places_sig(boats(), _ground()) != _sig


## UI6: the boat that lies here is called something else from now on, and keeps its place.
func rename(was: String, now: String) -> void:
	for b in [spots] + Towns.ids().map(func(t): return Towns.book(t).get("berths", {})):
		if b.has(was):
			b[now] = b[was]
			b.erase(was)


## Work out every place again if so. Returns true if any place did change.
func refresh() -> bool:
	if PlotField.land != "island":
		return false
	var list := boats()
	var g := _ground()
	var sig := _places_sig(list, g)
	if sig == _sig:
		return false
	_sig = sig
	var t0 := Time.get_ticks_usec()
	if g != _ground_sig:
		_new_ground(g)
	var t1 := t0
	var _fn := FreezeLog.now()
	if not _next.is_empty() and _next[0] == sig:
		spots = _next[1]
	else:
		_solids = _solid_things()
		_lanes = f.boat_courses()
		t1 = Time.get_ticks_usec()
		spots = HarbourMaster.allot(list, world(), _kept())
	_next = []
	for b in list:                                            # P1: where its people step out and get back in, beside their own boat
		if spots.has(b.key):
			spots[b.key]["land"] = f.feet().step_out(spots[b.key], b)
	put_aside(list)
	FreezeLog.fine("   harbour: places given", _fn)
	var t2 := Time.get_ticks_usec()
	for tid in Towns.ids():
		var mine := {}
		for k in spots:
			if int(spots[k].town) == int(tid):
				mine[k] = spots[k].id
		var bk := Towns.book(tid)
		bk["berths"] = mine
		bk["berths_for"] = _harbour_sig(tid)
	version += 1
	ms = (Time.get_ticks_usec() - t0) / 1000.0
	ms_parts = [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0]
	return true


## P2 (27 Dec 2026): how far each gozzo of the fishing families backs off its beach, and the rocks that are not drawn because it turns there, or a boat ramp's boat does.
func put_aside(list: Array) -> void:
	var turns := []
	if BeachHaul.on():
		for b in list:
			var sp: Dictionary = spots.get(b.key, {})
			if str(sp.get("how", "")) == "beach" and str(b.key).begins_with("fish"):
				var o := HarbourMaster.backs_off(b, sp.beach, world())
				sp["astern"] = o.astern
				turns.append_array(o.turns)
		for s in f.services:
			if str(s.kind) == "slipway" and not Founding.is_site(s):
				turns.append_array(SeaRocks.ramp_water(s).map(func(q): return [q, false]))
	SeaRocks.set_aside(turns)


func world() -> Dictionary:
	return {"hosts": hosts(), "ramps": f.services.filter(func(s): return str(s.kind) == "slipway" and not s.has("site")).map(func(s): return {"id": str(s.at), "town": int(s.get("town", 0)), "at": s.at}),
		"solids": _solids, "depth": func(p: Vector2) -> float: return -PlotField.height(p.x, p.y), "beach": beach, "buoys": buoys}


## For the Pier tool: how many gozzi, or how many tartane, would find room at a dock or pier not yet built.
var _room := ["", ""]
func room_words(hs) -> String:                                # one line, or each run of a quay
	var all: Array = hs if hs is Array else [hs]
	var key := str(version)
	for h in all:
		key += str([(h.line.at as Vector2).snapped(Vector2(0.5, 0.5)), (h.line.dir as Vector2).snapped(Vector2(0.02, 0.02)), snappedf(h.line.len, 0.5)])
		if h.line.has("bend"):
			key += str((h.line["out"] as Vector2).snapped(Vector2(0.05, 0.05)))   # (which way and how far it bends)
	if _room[0] != key:
		var W := {"solids": _solid_things(), "depth": func(p: Vector2) -> float: return -PlotField.height(p.x, p.y)}
		var n := [0, 0]
		for h in all:
			var r := HarbourMaster.room(h, W, _boat("g", "gozzo", 0, h.line.at, h.line.at), _boat("t", "tartana", 0, h.line.at, h.line.at))
			n = [n[0] + r[0], n[1] + r[1]]
		var w: Dictionary = HarbourMaster.cfg.words
		var none := str(w.room_dry if not all.is_empty() and all.all(_on_land) else w.room_none)
		_room = [key, none if n[0] + n[1] == 0 else (str(w.room_small) % n[0] if n[1] == 0 else str(w.room_one if n[1] == 1 else w.room) % n)]   # (D3: "or 0 tartane" says little)
	return _room[1]


## G7: is the middle of this edge on the land?
static func _on_land(h: Dictionary) -> bool:
	var q: Vector2 = (h.line.at as Vector2) + (h.line.dir as Vector2) * float(h.line.len) * 0.5
	return PlotField.height(q.x, q.y) >= 0.0


## Everything boats may tie up to.
func hosts() -> Array:
	var out := []
	for s in f.services:
		if str(s.kind) == "quay" and s.has("poly") and not s.has("site") and not HarbourSite.still_laid(s) and StoneRun.on("quay"):   # Q3: each straight run of its sea edge (K-quay: no boat ties up to a wall whose stones are still going in)
			out.append_array(f.quays().hosts(s))
		if str(s.kind) in ["dock", "pier"] and not s.has("site"):
			if s.has("lip") and not f.boats_get_in(f.pier_berth(s), s.dir):   # BW1: a pier in a pocket behind a breakwall that no boat gets into
				continue
			out.append({"id": "%s@%s" % [s.kind, str(s.at)], "town": int(s.get("town", 0)), "line": Piers.line_of(s, PlotField.dock_length() - Piers.head()), "sides": [1.0, -1.0]})
	return out


func _harbour_sig(tid: int) -> String:
	var t := ""
	for s in f.services:
		if str(s.kind) in ["dock", "pier", "slipway", "breakwall", "dockhouse", "quay"] and not s.has("site") and not HarbourSite.still_laid(s) and int(s.get("town", 0)) == int(tid):
			t += "%s%s%s%s%s;" % [s.kind, str(s.at), str(s.get("n", "")), str(s.get("pts", "")), str(s.get("level", ""))]
	return t.md5_text()


## What the beaches and the water depend on: placed things, lanes, and plots that are approved or built.
func _ground() -> String:
	var t := ""
	for s in f.services:
		t += "%s%s%s%s%s%s;" % [s.kind, str(s.at), str(s.get("n", "")), str(s.get("pts", "")), str(s.get("level", "")), str(s.has("site") or HarbourSite.still_laid(s))]
	var n := 0
	for h in f.plots.houses:
		if _stands(h):
			n = hash([n, h.m])
	return "%s|%d|%s|%s" % [t.md5_text(), n, str(hash(f.plots.paths)), SeaRocks.sig()]


func _stands(h: Dictionary) -> bool:
	return h.kind != "annex" and not bool(h.get("bare", false)) and (Play.is_approved(h) or int(Play.homes.get(f.house_id(h), 0)) > 0)


func _solid_things() -> Array:
	var out := []
	Breakwall.ready()
	for s in f.services:
		if Founding.is_site(s):                                   # (W1: no boat lies where a quay, pier or breakwall is being built)
			continue
		match str(s.kind):
			"dock", "pier":
				var L := Piers.line_of(s, PlotField.dock_length() - Piers.head())
				for q in Piers.shapes(L, 0.05):
					out.append(HarbourMaster.solid(q))
				if not L.has("lip"):                                  # (BW1: behind one from a breakwall is the wall, and boats may lie on its other side)
					out.append(HarbourMaster.solid(HarbourMaster.strip((L.at as Vector2) - (L.dir as Vector2) * 7.0, L.at, 5.0, 0.0)))   # the way to it
			"dockhouse":
				out.append(HarbourMaster.solid(PlotField.dockhouse_rect(s, 0.4)))
			"quay":
				if s.has("poly"):
					for q in Quay.parts(s.poly):
						out.append(HarbourMaster.solid(q))
			"breakwall":
				if s.has("pts"):
					for q in Breakwall.shapes(s.pts, 0.6):
						out.append(HarbourMaster.solid(q))
			"slipway":                                         # the ramp, the way to it and the water its boat floats off into
				var d: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
				out.append(HarbourMaster.solid(HarbourMaster.strip((s.at as Vector2) - d * 7.0, (s.at as Vector2) + d * (float((PlotField.harbour_cfg().slipway.launch as Array)[-1]) + 5.0), 5.0, 0.0)))
			_:
				if (s.at as Vector2).length() > 0.0 and PlotField.height(s.at.x, s.at.y) < 4.0 and not Towns.is_well(str(s.kind)):
					out.append(HarbourMaster.solid(PlotField.service_shape(s, 0.5)))
	for r in SeaRocks.standing():
		if float(r.top) > -1.4 and float(r.s) > 0.6:
			var c := []
			for k in 8:
				c.append((r.p as Vector2) + Vector2.from_angle(k * TAU / 8.0) * (float(r.s) * 0.5 + 0.4))
			out.append(HarbourMaster.solid(c))
			out[-1]["top"] = float(r.top)                         # P2: a gozzo may turn over one that lies deep enough
	return out


## Where a town's harbour is: its docks, piers and fishing houses.
func _centres(tid: int) -> Array:
	var out := []
	for h in hosts():
		if int(h.town) == tid and not (h.line.has("quay") and not str(h.id).ends_with(":0")):
			out.append(h.line.at)
	for s in f.services:
		if str(s.kind) in ["slipway", "boatyard"] and int(s.get("town", 0)) == tid and not s.has("site"):
			out.append(s.at)
	if out.is_empty():
		var bs: Dictionary = f.trade.get("boats", {})
		for h in f.plots.houses:
			if int(h.get("town", 0)) == tid and bs.has(f.house_id(h)):
				var sp = f.shore_point(h.m)
				if sp != null:
					out.append(sp)
					break
	if out.is_empty() and _visited.has(tid):                  # N37: nothing of a harbour yet: the shore nearest to its well
		var sp = f.shore_point(Towns.book(tid).at)
		if sp != null:
			out.append(sp)
	return out


## N37: towns with no dock that boats come to all the same: their beach is looked for near the well.
var _visited := {}
func visited(tid: int) -> void:
	if not _visited.has(tid):
		_visited[tid] = true
		if (_beach.get(tid, []) as Array).is_empty():
			_beach.erase(tid)


## The empty, gentle beach near a town's harbour, as places for a gozzo drawn up with its bow to the sea.
func beach(tid: int) -> Array:
	if not _beach.has(tid):
		_find_beach.call(tid, Callable())                       # (nothing to wait for: found at once)
	return _beach[tid]


## V3: the same a row at a time. `breathe` waits for the next picture when this one's time is up, and says true when the work is not wanted any more.
func _find_beach(tid: int, breathe: Callable) -> void:
	var g0 := _ground_sig
	var B: Dictionary = HarbourMaster.cfg.beach
	var out := []
	var seen := {}
	var step := 2.0
	var far := float(B.search)
	var want := float(B.height)
	for c: Vector2 in _centres(tid):
		var n := int(far / step)
		for iz in range(-n, n + 1):
			if breathe.is_valid() and await breathe.call():
				return
			for ix in range(-n, n + 1):
				var q := (c / step).round() * step + Vector2(ix, iz) * step
				if seen.has(q) or q.distance_to(c) > far:
					continue
				seen[q] = true
				var y := PlotField.height(q.x, q.y)
				if y < want - 0.5 or y > want + 0.5:
					continue
				var g := Vector2(PlotField.height(q.x + 3.0, q.y) - PlotField.height(q.x - 3.0, q.y), PlotField.height(q.x, q.y + 3.0) - PlotField.height(q.x, q.y - 3.0)) / 6.0
				var sl := g.length()
				if sl < float(B.slope[0]) or sl > float(B.slope[1]):
					continue
				var d := -g / sl
				var at := q + d * clampf((y - want) / sl, -4.0, 4.0)                # onto the line of that height
				if absf(PlotField.height(at.x, at.y) - want) > 0.2:
					continue
				var wet := 0.0                                      # how far down to water that floats it
				var m := 2.0
				while m <= float(B.front):
					if PlotField.height(at.x + d.x * m, at.y + d.y * m) < -0.45:
						wet = m
						break
					m += 1.0
				if wet == 0.0 or not _free_beach(at, d):
					continue
				out.append({"at": at, "dir": d, "y": want, "launch": wet, "slope": (want + 0.45) / wet})
	if g0 == _ground_sig:                                     # (else the ground has changed while it waited)
		_beach[tid] = out


## No lane, plot, house, piazza, yard or terrace under it or close to it.
func _free_beach(at: Vector2, d: Vector2) -> bool:
	var k := float(HarbourMaster.cfg.beach.keep_off)
	for q in HarbourMaster.hull(at, d, 7.1, 2.2, k, k) + [at, at + d * 2.0, at - d * 2.0]:
		if f.plots.lane_at(q) != 0 or f.plots.enclosed_at(q) or f.cut_at(q) or PlotField.valley_parts(q.x, q.y).y > 0.5:
			return false
	for tid in Towns.ids():
		if Towns.on_piazza(Towns.book(tid).at, at, 4.5):
			return false
	for h in f.plots.houses:
		if (h.m as Vector2).distance_to(at) < 22.0 and _stands(h) and Plots._overlap(HarbourMaster.hull(at, d, 7.1, 2.2, k, k), h.poly):
			return false
	return true


## Places for buoys near a town's harbour, the best first: rows set square to the wind, calm water and near before far.
func buoys(tid: int, big: bool) -> Array:
	if not _buoys.has([tid, big]):
		_find_buoys.call(tid, big, Callable())
	return _buoys[[tid, big]]


## V3: the same a place at a time (how calm it is there takes looking far out in every direction).
func _find_buoys(tid: int, big: bool, breathe: Callable) -> void:
	var g0 := _ground_sig
	var key := [tid, big]
	var Y: Dictionary = HarbourMaster.cfg.buoy
	var i := 1 if big else 0
	var h := HarbourMaster.swing()
	var s := Vector2(-h.y, h.x)
	var out := []
	var cs := _centres(tid)
	if not cs.is_empty():
		var c: Vector2 = cs[0]
		var far := float(Y.search)
		var need := (Routes.depth_need("tartana") if big else float(HarbourMaster.cfg.gozzo.least_depth)) + float(Y.extra_depth)
		var keep := []                                        # kept clear: ahead of each head, and the courses boats sail
		for o in hosts():
			var L: Dictionary = o.line
			if L.has("quay"):                                     # the water in front of a quay, all along it
				var few: PackedVector2Array = L.get("few", PackedVector2Array([L.at, (L.at as Vector2) + (L.dir as Vector2) * float(L.len)]))
				for j in few.size() - 1:
					var m := (few[j] + few[j + 1]) * 0.5
					keep.append(HarbourMaster.solid(HarbourMaster.strip(m, m + few[j].direction_to(few[j + 1]).orthogonal() * -float(L.side) * float(Quay.cfg.berths.front_clear), few[j].distance_to(few[j + 1]) + 4.0, 0.0)))
				continue
			keep.append(HarbourMaster.solid(HarbourMaster.strip((L.at as Vector2) + (L.dir as Vector2) * float(L.len), (L.at as Vector2) + (L.dir as Vector2) * (float(L.len) + float(Y.clear_head)), float(Y.head_half) * 2.0, 0.0)))
		for path in _lanes:
			var P := PackedVector2Array(path)
			for j in mini(P.size() - 1, 400):
				if P[j].distance_to(c) < far * 2.0 or P[j + 1].distance_to(c) < far * 2.0:
					keep.append(HarbourMaster.solid(HarbourMaster.strip(P[j], P[j + 1], float(Y.lane_keep) * 2.0, 0.0)))
		var a := float(Y.across[i])
		var l := float(Y.along[i])
		var o0 := Vector2(roundf(c.dot(s) / a), roundf(c.dot(h) / l))
		var na := int(far / a)
		var nl := int(far / l)
		var z := size_of("tartana" if big else "gozzo")
		for il in range(-nl, nl + 1):
			for ia in range(-na, na + 1):
				var at := s * (o0.x + ia) * a + h * (o0.y + il) * l
				var d := at.distance_to(c)
				if d > far or -PlotField.height(at.x, at.y) < need:
					continue
				if HarbourMaster._hits(HarbourMaster.hull(at, h, z.x, z.y, 1.0, 1.0), keep):
					continue
				if breathe.is_valid() and await breathe.call():
					return
				var calm := {"calm": 0.0, "half": 1.0, "open": 2.0}.get(f.calm_at((at / 14.0).round() * 14.0), 2.0) as float   # (asked every 14 m: it looks far in every direction)
				out.append({"at": at, "cost": d + calm * float(Y.calm_worth)})
		out.sort_custom(func(x, y): return float(x.cost) < float(y.cost))
		var rowed := []                                       # BUOY1: the rows come first, then one by one
		var W := world()
		var known_calm := {}
		var calm_of := func(p: Vector2) -> String:
			var q := (p / 14.0).round() * 14.0
			if not known_calm.has(q):
				known_calm[q] = str(f.calm_at(q))
			return known_calm[q]
		var tried := []
		for n in Towns.ids():                                 # the rows boats lie in already stay where they are
			for d in Towns.book(n).get("berths", {}).values():
				if int(n) == tid and str(d.get("how", "")) == "buoy" and bool(d.get("big", false)) == big and d.get("head", Vector2.ZERO) != Vector2.ZERO and not tried.any(func(x): return x.at == d.row):
					tried.append({"at": d.row, "head": d.head})
		var old := tried.size()
		for e in out:
			if tried.size() >= old + int(Y.rows.tries):
				break
			if not tried.any(func(x): return (x.at as Vector2).distance_to(e.at) < float(Y.rows.apart)):
				tried.append(e)
		var blocks := 0
		var best := []
		for j in tried.size():
			if blocks >= maxi(int(Y.rows.blocks), old) and j >= old:
				break
			if breathe.is_valid() and await breathe.call():
				return
			var o: Vector2 = tried[j].at
			var off := _off_quay(o)
			if off == Vector2.ZERO:
				off = HarbourMaster.off_shore(o, W)
			if off == Vector2.ZERO:
				continue
			var as_calm: String = calm_of.call(o)
			var free := func(p: Vector2, poly: Array) -> bool:
				return p.distance_to(c) <= far and calm_of.call(p) == as_calm and not HarbourMaster._hits(poly, keep) and not HarbourMaster._hits(poly, rowed.map(func(x): return x.hull))
			var heads := [off, -off] if off.dot(h) >= 0.0 else [-off, off]   # as near to the wind as the shore lets them
			if tried[j].has("head"):
				heads = [tried[j].head]
				off = heads[0] if off.dot(heads[0]) >= 0.0 else -(heads[0] as Vector2)
			for head in heads:
				var got := HarbourMaster.rows(o, off, head, z.x, z.y, need, big, W, free)
				if got.size() >= int(Y.rows.good) or (j < old and not got.is_empty()):
					blocks += 1
					for x in got:
						x["hull"] = HarbourMaster.solid(HarbourMaster.hull(x.at, head, z.x, z.y, 1.0, 1.0))
					rowed.append_array(got)
					break
				if got.size() > best.size():
					best = got
		if rowed.is_empty() and best.size() >= 2:             # little room anywhere: the longest row there is
			rowed = best
		out = rowed + out
	if g0 == _ground_sig:                                     # (else the ground has changed while it waited)
		_buoys[key] = out


## BUOY1: away from the quay near this place, square to it. ZERO: no quay near.
func _off_quay(at: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var bd := float(HarbourMaster.cfg.buoy.rows.quay_near)
	for o in hosts():
		var L: Dictionary = o.line
		if not L.has("quay"):
			continue
		var few: PackedVector2Array = L.get("few", PackedVector2Array([L.at, (L.at as Vector2) + (L.dir as Vector2) * float(L.len)]))
		for j in few.size() - 1:
			var d := Geometry2D.get_closest_point_to_segment(at, few[j], few[j + 1]).distance_to(at)
			if d < bd:
				bd = d
				best = few[j].direction_to(few[j + 1]).orthogonal() * -signf(float(L.side))
	return best


## V3: the days of the boats that are about to be drawn, found out ahead (Field._harbour_ahead): "key pick" -> what day_of says. For one set of places.
var days := {}
var days_v := -1


## V3 (25 Dec 2026): an outline with the box round it, and whether a spot is within any of a list of them: most are ruled out by their boxes.
static func boxed(poly: PackedVector2Array) -> Array:
	var box := Rect2(poly[0], Vector2.ZERO) if poly.size() > 0 else Rect2()
	for q in poly:
		box = box.expand(q)
	return [box.grow(0.01), poly]


static func within(list: Array, p: Vector2) -> bool:
	for o in list:
		if (o[0] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, o[1]):
			return true
	return false


## A boat's day from this place: {"home", "yaw", "way": from its place to the fishing spot, "first": metres it goes before it turns,
## "spot", "ok"}. Its way keeps clear of decks, walls, rocks and the other boats' places.
func day_of(key: String, pick: int) -> Dictionary:
	if days_v == version and days.has([key, pick]):
		return days[[key, pick]]
	return day_slowly.call(key, pick, Callable())


## V3: what a boat's day hangs on, and the day itself, for when it is asked for again: a new building on the land changes no boat's day.
var _known := {}

## V3: the same a little at a time ({}: not wanted any more).
func day_slowly(key: String, pick: int, breathe: Callable) -> Dictionary:
	var sp := spot(key)
	if _grounds_v != version:
		_grounds = {}
		_grounds_v = version
	var S: Dictionary = Trades.cfg.boats.sail
	var at: Vector2 = sp.at
	var out: Vector2
	var lead := PackedVector2Array([at])
	if sp.how == "beach":
		out = sp.beach.dir
		lead[0] = at + out * float(sp.beach.launch)
	else:
		for q in sp.way:
			lead.append(q)
		out = _seaward(lead[lead.size() - 1])
	var from := lead[lead.size() - 1]
	var others := []
	for k in spots:
		if k != key and not spots[k].poly.is_empty() and (spots[k].at as Vector2).distance_to(from) < 130.0:
			var o: Dictionary = spots[k]
			others.append(HarbourMaster.solid(HarbourMaster.hull(o.at, Vector2(sin(o.yaw), cos(o.yaw)), size_of(o.kind).x, size_of(o.kind).y, 1.3, 1.3)))
	var docks := hosts().map(func(h): return h.line)
	var houses := []
	for s in f.services:
		if str(s.kind) == "dockhouse" and s.has("dir") and not s.has("site"):
			houses.append(boxed(PackedVector2Array(PlotField.dockhouse_rect(s, 3.9))))
	var blocks := f.sea_blocks()
	var goods := []                                            # the ways of the boats that carry goods
	for r in Routes.list:
		var pa := spot("route:%d" % int(r.id))
		var pb := spot("visit:%d" % int(r.id))
		if not pa.is_empty() and not pb.is_empty():
			goods.append(course(int(r.id), pa, pb))
	var hangs_on := hash([pick, sp, lead, S, others, docks, houses, blocks, goods, _grounds, Levelling.pads, FishingDay.on(), SeaRocks.sig(), SeaRocks.aside.keys(), BeachHaul.on()])
	if _known.has(key) and _known[key][0] == hangs_on and not Pace.old:
		if _known[key][2] != null:
			_grounds[key] = _known[key][2]
		return _known[key][1]
	var shallow := -float(S.clear_depth)
	var deep := func(p: Vector2, among: bool) -> bool:
		if PlotField.height(p.x, p.y) > shallow or within(blocks, p):
			return false
		for L in docks:
			if Piers.dist(L, p) < 3.9:                              # half a boat's length off the deck, whichever way it points
				return false
		if within(houses, p):
			return false
		if among:
			for o in others:
				if (o.c as Vector2).distance_to(p) < float(o.r) and Geometry2D.is_point_in_polygon(p, PackedVector2Array(o.p)):
					return false
		return true
	var first_ok := {}
	var plan := {}
	for go in [[true, 0.0], [true, 0.4], [true, -0.4], [true, 0.8], [true, -0.8], [true, 1.2], [true, -1.2], [true, 1.6], [true, -1.6], [false, 0.0]]:   # a way that also keeps off the others' places, if there is one
		var dp := func(p: Vector2) -> bool: return p.distance_to(from) < 3.0 or deep.call(p, go[0])
		plan = await BoatRoutes.plan_slowly(from, out.rotated(go[1]), dp, S, pick, f.sea_route, breathe, SeaLanes.ahead)
		if plan.is_empty():
			return {}
		if plan.ok and not _fished(key, from, plan) and not (FishingDay.on() and _in_way(key, from, plan, goods)):
			break
		var berth := goods.any(func(w): return (w as PackedVector2Array).size() > 0 and w[0].distance_to(plan.spot) < BERTH_CLEAR)
		if plan.ok and (first_ok.is_empty() or (FishingDay.on() and not first_ok.has("clear") and (not _in_way(key, from, plan, goods) or first_ok.has("berth") and not berth))):
			first_ok = plan                                          # H1: none is free of all: one that only crosses another's way, rather than one that lies in it
			if FishingDay.on() and not _in_way(key, from, plan, goods):
				first_ok["clear"] = true
			elif berth:                                             # LH1: least of all on the berth of a boat that carries goods: that lies there for part of the morning now
				first_ok["berth"] = true
		plan = {"ok": false}
	if not plan.ok:
		plan = first_ok if not first_ok.is_empty() else {"ok": false, "spot": at}
	if plan.ok:
		_grounds[key] = plan.get("way", PackedVector2Array([from, plan.spot]))
	var way := lead
	if plan.ok:
		var more: PackedVector2Array = plan.get("way", PackedVector2Array([from, plan.spot]))
		for i in range(1, more.size()):
			way.append(more[i])
	if sp.how == "beach" and BeachHaul.on() and key.begins_with("fish"):   # P2: found as before, so that nothing else in the harbour changes; but it backs off straight, and only then turns
		var first := at + out * BeachHaul.launch(sp.beach)
		way = backs_off_first(way, first, first + out * BeachHaul.backs(sp), func(p: Vector2) -> bool: return deep.call(p, true))
	var day := {"home": way[0], "yaw": float(sp.yaw), "way": way, "first": lead[0].distance_to(way[1]) if sp.how != "beach" and way.size() > 1 else 0.0, "spot": plan.spot if plan.ok else at, "ok": bool(plan.ok)}
	_known[key] = [hangs_on, day, _grounds.get(key)]
	return day


## P2 (27 Dec 2026): the course `way` of a boat that lives on land, with other first metres: from `first`, where it floats free, straight back to `turn`, and
## from there to a point of the course that it can steer for in clear water (deep), its hull over no rock while it turns.
static func backs_off_first(way: PackedVector2Array, first: Vector2, turn: Vector2, deep: Callable) -> PackedVector2Array:
	if way.size() < 2:
		return PackedVector2Array([first, turn])
	var long := BoatRoutes.length(way)
	var least := minf(way[0].distance_to(turn) + float(BeachHaul.cfg.glide.joins), long)
	var tries := []                                           # metres along the course: first the ones that lie before it, then the nearer ones
	var s := least
	while s < long:
		tries.append(s)
		s += 2.0
	tries.append(long)
	s = least - 1.0
	while s > 0.0:
		tries.append(s)
		s -= 1.0
	var ok := func(p: Vector2) -> bool: return (p.distance_to(turn) < 3.0 or deep.call(p)) and not rock_in_turn(p, turn)
	var pick := least
	for m: float in tries:
		var q: Vector2 = BoatRoutes.along(way, m / long).at
		if q.distance_to(turn) > 3.0 and BoatRoutes.clear(turn, q, ok, 1.0):
			pick = m
			break
	var out := PackedVector2Array([first, turn, BoatRoutes.along(way, pick / long).at])
	var run := 0.0
	for i in way.size() - 1:
		run += way[i].distance_to(way[i + 1])
		if run > pick + 0.5:
			out.append(way[i + 1])
	return out


## P2 (26 Dec 2026): would a gozzo that turns round after backing off its beach or ramp (at `from`) swing some part of its hull over a rock, with its middle at p?
static func rock_in_turn(p: Vector2, from: Vector2) -> bool:
	if not BeachHaul.on() or p.distance_to(from) > float(BeachHaul.cfg.glide.turns):
		return false
	for r in SeaRocks.seen():
		if float(r.top) > -float(BeachHaul.cfg.glide.under) and (r.p as Vector2).distance_to(p) < float(r.s) * 0.5 + float(BeachHaul.cfg.glide.swings):
			return true
	return false


var _grounds := {}                                            # each boat's course to its fishing, and for which set of places
var _grounds_v := -1


func _fished(key: String, from: Vector2, plan: Dictionary) -> bool:
	var w: PackedVector2Array = plan.get("way", PackedVector2Array([from, plan.spot]))
	for k in _grounds:
		if k == key:
			continue
		var o: PackedVector2Array = _grounds[k]
		if o[o.size() - 1].distance_to(plan.spot) < float(HarbourMaster.cfg.sailing.grounds_apart):
			return true
		for i in w.size() - 1:                                  # and no two courses cross
			for j in o.size() - 1:
				if Geometry2D.segment_intersects_segment(w[i], w[i + 1], o[j], o[j + 1]) != null:
					return true
	return false


const BERTH_CLEAR := 11.0                 # metres from a berth to a fishing place: two hulls and some water

## H1: each boat has hours of its own, so none may lie fishing in another's way: does this ground, or would this way pass by another's?
func _in_way(key: String, from: Vector2, plan: Dictionary, goods: Array) -> bool:
	var w: PackedVector2Array = plan.get("way", PackedVector2Array([from, plan.spot]))
	for k in _grounds:
		if k != key and (_beside(_grounds[k], plan.spot) or _beside(w, _grounds[k][-1])):
			return true
	for way in goods:                                          # nor in that of a boat that carries goods
		if _beside(way, plan.spot):
			return true
	return false


static func _beside(way: PackedVector2Array, p: Vector2) -> bool:
	for i in way.size() - 1:
		if Geometry2D.get_closest_point_to_segment(p, way[i], way[i + 1]).distance_to(p) < float(FishTrips.cfg().ground_clear):
			return true
	return false


## A route boat's course from its berth to its berth at the other end: out of the one as a boat leaves it, by sea, into the other.
var _courses := {}
func course(id: int, a: Dictionary, b: Dictionary) -> PackedVector2Array:
	var key := "r%d" % id
	var sig := hash([a.at, b.at, version])
	if _courses.has(key) and _courses[key][0] == sig:
		return _courses[key][1]
	var c := _leg(a, _off(b))
	var back := _lead(b)
	back.reverse()
	for q in back:
		if q.distance_to(c[c.size() - 1]) > 0.5:
			c.append(q)
	c = round_boats(c, [a.key, b.key])
	_courses[key] = [sig, c]
	return c


func course_to(key: String, a: Dictionary, b: Vector2) -> PackedVector2Array:
	var sig := hash([a.at, b, version])
	if not _courses.has(key) or _courses[key][0] != sig:
		_courses[key] = [sig, round_boats(_leg(a, b), [a.key])]
	return _courses[key][1]


## N35: the course of a boat that leaves this place for b and does not come to a berth there.
func from_berth(sp: Dictionary, b: Vector2) -> PackedVector2Array:
	return round_boats(_leg(sp, b), [str(sp.get("key", ""))])


func _lead(sp: Dictionary) -> PackedVector2Array:
	var c := PackedVector2Array([sp.at])
	if sp.how == "beach":
		c.append((sp.at as Vector2) + (sp.beach.dir as Vector2) * (BeachHaul.launch(sp.beach) + (BeachHaul.backs(sp) if BeachHaul.on() else 4.0)))
	for q in sp.way:
		c.append(q)
	return c


func _off(sp: Dictionary) -> Vector2:
	var l := _lead(sp)
	return l[l.size() - 1]


func _leg(a: Dictionary, b: Vector2) -> PackedVector2Array:
	var c := _lead(a)
	var from := c[c.size() - 1]
	var p := f.sea_path(from, b)
	for i in range(1, p.size()):
		c.append(p[i])
	if c[c.size() - 1].distance_to(b) > 0.5:
		c.append(b)
	return _round_docks(c, 1 if c.size() > 2 else 0)


## The sea lanes know piers and breakwalls but not the fixed docks and dockhouses: where a course would cut one, go round its end.
func _round_docks(c: PackedVector2Array, start: int) -> PackedVector2Array:
	for L in hosts().map(func(h): return h.line):
		var decks := Piers.shapes(L, 0.3)
		for s in f.services:
			if str(s.kind) == "dockhouse" and s.has("dir") and not s.has("site") and Piers.dist(L, s.at) < 1.0:
				decks.append(PlotField.dockhouse_rect(s, 0.3))
		var i := start
		while i < c.size() - 1 and c.size() < 60:
			var cut := c[i].distance_to(c[i + 1]) > 0.5 and decks.any(func(q): return Plots._overlap(HarbourMaster.strip(c[i], c[i + 1], 3.0, 0.0), q))
			if cut:
				var k := 8.0
				while k < 45.0:                                 # out past the head, until both halves are clear
					var w: Vector2 = (L.at as Vector2) + (L.dir as Vector2) * (float(L.len) + k)
					if L.has("quay"):                             # out from whichever end of the run is nearer
						var e := Quay.spot(L, 0.0)
						var e2 := Quay.spot(L, float(L.len))
						if c[i].distance_to(e[0]) + c[i + 1].distance_to(e[0]) > c[i].distance_to(e2[0]) + c[i + 1].distance_to(e2[0]):
							e = e2
						w = (e[0] as Vector2) + (e[2] as Vector2) * k
					if PlotField.height(w.x, w.y) < -0.6 and not decks.any(func(q): return Plots._overlap(HarbourMaster.strip(c[i], w, 3.0, 0.0), q) or Plots._overlap(HarbourMaster.strip(w, c[i + 1], 3.0, 0.0), q)):
						c.insert(i + 1, w)
						i += 1
						break
					k += 4.0
			i += 1
	return c


## Which way a boat on such a course points: as it lies while it backs off its berth or comes in to the other.
## Where a course would run over another boat's place, go round it on the nearer side that has water.
func round_boats(c: PackedVector2Array, own: Array) -> PackedVector2Array:
	var decks := []
	for h in hosts():
		decks.append_array(Piers.shapes(h.line, 1.6))
	for s in f.services:
		if str(s.kind) == "dockhouse" and s.has("dir") and not s.has("site"):
			decks.append(PlotField.dockhouse_rect(s, 1.6))
	c = c.duplicate()
	var mine := []
	for k in own:
		if spots.has(k):
			mine.append(spots[k].at)
	for k in spots:
		var o: Dictionary = spots[k]
		if k in own or o.poly.is_empty() or o.how == "beach":
			continue
		var i := 0
		while i < c.size() - 1 and c.size() < 60:
			var p := c[i]
			var q := c[i + 1]
			if mine.any(func(e): return (e as Vector2).distance_to(p) < 0.5 or (e as Vector2).distance_to(q) < 0.5):
				i += 1                                             # N35: straight out of its own berth and into it, as the harbour master laid it out: round the next boat, 3 m off, it went right through it
				continue
			if p.distance_to(q) > 1.0 and Plots._overlap(HarbourMaster.strip(p, q, 3.4, 0.0), o.poly):
				var side := (q - p).orthogonal().normalized()
				if side.dot((o.at as Vector2) - p) > 0.0:
					side = -side
				var best := Vector2.INF
				for go in [side, -side]:
					for r in [0.5, 0.75, 1.0]:
						var w: Vector2 = (o.at as Vector2) + go * (size_of(o.kind).x * r + 3.0)
						if PlotField.height(w.x, w.y) > -0.8 or f.in_sea_block(w):
							continue
						var legs := [HarbourMaster.strip(p, w, 3.0, 0.0), HarbourMaster.strip(w, q, 3.0, 0.0)]
						if legs.any(func(l): return Plots._overlap(l, o.poly) or decks.any(func(d): return Plots._overlap(l, d))):
							continue
						best = w
						break
					if best != Vector2.INF:
						break
				if best != Vector2.INF:
					c.insert(i + 1, best)
					i += 1
			i += 1
	return c


func heading(c: PackedVector2Array, at: Vector2, head: Vector2, st: String, a: Dictionary, b: Dictionary) -> Vector2:
	if st == "moored":
		return Vector2(sin(a.yaw), cos(a.yaw))
	if st == "fishing" and not b.is_empty():
		return Vector2(sin(b.yaw), cos(b.yaw))
	var yaw := atan2(head.x, head.y)
	for e in [[a, c[0], c[1]], [b, c[c.size() - 1], c[c.size() - 2]]]:
		if (e[0] as Dictionary).is_empty():
			continue
		var first := (e[1] as Vector2).distance_to(e[2])
		var d := at.distance_to(e[1])
		if d < first + 9.0:
			yaw = lerp_angle(float(e[0].yaw), yaw, smoothstep(first, first + 9.0, d))
	return Vector2(sin(yaw), cos(yaw))


## The way to deeper, more open water from a spot.
func _seaward(p: Vector2) -> Vector2:
	var best := Vector2(1, 0)
	var bd := INF
	for k in 16:
		var d := Vector2.from_angle(k * TAU / 16.0)
		var v := 0.0
		for m in [12.0, 30.0, 55.0]:
			var h := PlotField.height(p.x + d.x * m, p.y + d.y * m)
			v += h if h < 0.0 else h + 40.0
		if v < bd:
			bd = v
			best = d
	return best


# ------------------------------------------------------------------ drawing: ropes and buoys

var _rope_mat: ShaderMaterial
var _buoy_ropes := {}                  # a buoy's place -> the rope that is tied to it
var _float_mat: StandardMaterial3D
var buoy_node: Node3D


func _mats() -> void:
	var LC: Dictionary = HarbourMaster.cfg.line
	if _rope_mat == null:
		_rope_mat = ShaderMaterial.new()
		_rope_mat.shader = load("res://shaders/rope.gdshader")
		_rope_mat.set_shader_parameter("colour", Color(LC.colour[0], LC.colour[1], LC.colour[2]))
		_rope_mat.set_shader_parameter("thick", float(LC.thick))
		_rope_mat.set_shader_parameter("twist", load("res://kit/props/bigboats/sail_c.webp"))
		_rope_mat.set_shader_parameter("gone", Vector2(float(LC.fades[0]), float(LC.fades[1])))
		_float_mat = StandardMaterial3D.new()
		_float_mat.albedo_color = Color(LC.float_colour[0], LC.float_colour[1], LC.float_colour[2])
		_float_mat.roughness = 0.7


## The toss of a tartana or a leudo at this berth of hers (scripts/big_toss.gd): made as she comes to it, and kept until she goes to another. null: no quay, no bollard in reach.
func big_toss(boat: Node3D, sp: Dictionary) -> BigToss:
	if sp.get("how", "") != "deck" or not str((sp.get("id", {}) as Dictionary).get("host", "")).begins_with("quay") or not sp.has("tie") or not boat.has_meta(&"big_boat"):
		return null
	var ahead := Vector2(sin(float(sp.yaw)), cos(float(sp.yaw)))
	var from := (sp.foot as Vector2) + (sp.tie[0][1] as Vector2)      # (the bow rope's place on the edge; a big boat's bowsprit reaches far beyond her bitt: straight across from that)
	from -= ahead * ((from - (sp.at as Vector2)).dot(ahead) - BigBoats.bitt(boat, true, 0.0).z)
	var bo: Vector2 = f.quays().bollard_near(from, float(Quay.cfg.berths.rope))
	var key := [sp.at, sp.yaw, bo, RopeToss.on()]
	var was: BigToss = boat.get_meta(&"big_toss") if boat.has_meta(&"big_toss") else null
	if boat.has_meta(&"big_toss_at") and boat.get_meta(&"big_toss_at") == key:
		return was
	if was != null:
		was.free_nodes()
	_mats()
	was = BigToss.fit(boat, sp, bo, float(PlotField.harbour_cfg().deck_above_water), _rope_mat) if bo != Vector2.INF else null
	boat.set_meta(&"big_toss_at", key)
	boat.set_meta(&"big_toss", was)
	return was


## Tie a boat to its place: ropes to the deck, or one to its buoy. They hang on the boat and are hidden while it is out.
func tie(boat: Node3D, sp: Dictionary) -> void:
	if sp.is_empty() or not (sp.how in ["deck", "buoy"]):
		return
	var LC: Dictionary = HarbourMaster.cfg.line
	_mats()
	var k := 1.0 / boat.scale.x                                 # a shrunk model's children are shrunk with it
	var inv := Transform3D(Basis(Vector3.UP, float(sp.yaw)), Vector3(sp.at.x, 0.0, sp.at.y)).affine_inverse()
	var toss: TossShow = null                                   # T5: a fishing gozzo with a bollard in reach: its rope is tossed on to it
	var big := big_toss(boat, sp)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGB_FLOAT)
	if sp.how == "deck":
		var y := float(PlotField.harbour_cfg().deck_above_water)
		for e in sp.tie:
			var q: Vector2 = (sp.foot as Vector2) + (e[1] as Vector2)
			var up := 0.12
			if str(sp.id.host).begins_with("quay"):                # to the nearest bollard, or a ring in the edge
				var bo: Vector2 = f.quays().bollard_near(q, float(Quay.cfg.berths.rope))
				if bo != Vector2.INF:
					q = bo
					up = float(Quay.cfg.berths.rope_up)
					if sp.tie.size() == 1:
						toss = TossShow.make(boat, sp, bo, y, _rope_mat)
						if toss != null:
							break
			var a: Vector3 = e[0]
			a.y = 0.95 if HarbourMaster.is_big(sp) == false else 1.7
			if big != null and e[0].z > 0.0:                       # (this rope is the one that was tossed)
				continue
			if BigBoats.is_new(boat):                              # T1: from one of its own bitts, on the side it is tied to
				var side := (inv * Vector3(q.x, 0.0, q.y)).x
				var bow := a.z > 0.0
				a = BigBoats.bitt(boat, bow, side)
				if bow:                                            # (not through the planks: round the stem)
					var stem := BigBoats.round_stem(boat, side)
					_rope(st, a * k, inv, stem, k, true)
					a = stem
			_rope(st, a * k, inv, Vector3(q.x, y + up, q.y), k)
	else:
		var a := Vector3(0, 0.9 if sp.kind == "gozzo" else 1.6, size_of(sp.kind).x * 0.46)
		if BigBoats.is_new(boat):
			var stem := BigBoats.round_stem(boat, 0.0)
			_rope(st, BigBoats.bitt(boat, true, 0.0) * k, inv, stem, k, true)
			a = stem
		_rope(st, a * k, inv, Vector3(sp.float.x, float(sp.get("under", 0.1)), sp.float.y), k)   # (LH1: at anchor: down into the water)
	var mi := MeshInstance3D.new()
	mi.name = "MooringLine"
	mi.mesh = st.commit() if toss == null else toss.at_rest(Transform3D(Basis(Vector3.UP, float(sp.yaw)) * Basis.from_scale(boat.scale), Vector3(sp.at.x, 0.0, sp.at.y)))
	mi.material_override = _rope_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = float(LC.fades[1]) + 2.0
	mi.extra_cull_margin = 1.0
	boat.add_child(mi)
	if big != null:
		big.rest_on(mi, Transform3D(Basis(Vector3.UP, float(sp.yaw)), Vector3(sp.at.x, 0.0, sp.at.y)))
	if sp.how == "buoy" and not sp.has("under"):
		_buoy_ropes[sp.float] = mi


## One rope from a on the boat to `tied` in the world. It hangs on the boat, but its far end stays where it is tied while the boat rides
## the swell (H1): each corner knows how far along the rope it is, and shaders/rope.gdshader does the rest.
## aboard: both ends are on the boat, and `tied` is a place on it.
func _rope(st: SurfaceTool, a: Vector3, inv: Transform3D, tied: Vector3, k: float, aboard := false) -> void:
	var b := (tied if aboard else inv * tied) * k
	var LC: Dictionary = HarbourMaster.cfg.line
	var sag := 0.0 if aboard else float(LC.sag)
	var n := 1 if aboard else 6
	var row := []                                               # the middle of the rope and the way it runs there; the shader makes a strip of it that turns to the eye
	for i in n + 1:
		var u := float(i) / n
		row.append([a.lerp(b, u) - Vector3.UP * sag * k * 4.0 * u * (1.0 - u), (b - a - Vector3.UP * sag * k * 4.0 * (1.0 - 2.0 * u)).normalized(), u])
	for i in n:
		for e in [[0, -1.0], [1, -1.0], [0, 1.0], [1, -1.0], [1, 1.0], [0, 1.0]]:
			var v: Array = row[i + int(e[0])]
			st.set_normal(v[1])
			st.set_uv(Vector2(float(e[1]), float(v[2]) * a.distance_to(b) / k))
			st.set_custom(0, Color(b.x, b.y, b.z, 0.0 if aboard else float(v[2])))
			st.set_custom(1, Color(tied.x, tied.y, tied.z))
			st.add_vertex(v[0])


## The buoys themselves: one small float for each boat that lies on one, all in one draw.
func draw_buoys(parent: Node3D) -> void:
	if buoy_node != null and is_instance_valid(buoy_node):
		buoy_node.queue_free()
	buoy_node = null
	for p in _buoy_ropes.keys():
		if not is_instance_valid(_buoy_ropes[p]) or (_buoy_ropes[p] as Node).is_queued_for_deletion():
			_buoy_ropes.erase(p)
	var at := []
	for k in spots:
		if spots[k].how == "buoy":
			at.append(spots[k].float)
	if at.is_empty():
		return
	if _float_mat == null:
		_float_mat = StandardMaterial3D.new()
		var FC: Array = HarbourMaster.cfg.line.float_colour
		_float_mat.albedo_color = Color(FC[0], FC[1], FC[2])
	var sm := SphereMesh.new()
	var r := float(HarbourMaster.cfg.line.float_size)
	sm.radius = r * 0.5
	sm.height = r * 1.15
	sm.radial_segments = 10
	sm.rings = 5
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sm
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at[i].x, r * 0.12, at[i].y)))
	var mi := MultiMeshInstance3D.new()
	mi.name = "MooringBuoys"
	mi.multimesh = mm
	mi.extra_cull_margin = 1.0
	mi.set_meta("at", at)
	mi.material_override = _float_mat
	parent.add_child(mi)
	buoy_node = mi


## H1: what lies between a boat and the water, each frame after the sea has lifted the boats: every buoy near the eye rides the swell, with
## the end of its rope, and the blades of the men rowing meet the water that is there. With the old gozzo all of it stays as it was.
func ride(sea: Sea) -> void:
	var eye := f.get_viewport().get_camera_3d()
	if eye == null or not GozzoNew.on():
		return
	var at3 := eye.global_position
	var planes := eye.get_frustum()
	var out := func(p: Vector3) -> bool:                       # well outside the picture
		for pl: Plane in planes:
			if pl.distance_to(p) > 6.0:
				return true
		return false
	if buoy_node != null and is_instance_valid(buoy_node):
		var seen := float(HarbourMaster.cfg.buoy.rides)
		var mm := (buoy_node as MultiMeshInstance3D).multimesh
		var at: Array = buoy_node.get_meta("at")
		for i in at.size():
			var p: Vector2 = at[i]
			var p3 := Vector3(p.x, 0.0, p.y)
			if at3.distance_squared_to(p3) > seen * seen or out.call(p3):
				continue
			var y := sea.height_at(p) - sea.rest_y
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, y + float(HarbourMaster.cfg.line.float_size) * 0.12, p.y)))
			var rope = _buoy_ropes.get(p)
			if rope != null and is_instance_valid(rope):
				(rope as MeshInstance3D).set_instance_shader_parameter("lift", y)
	for boat in f.boats_node.get_children():
		if boat.has_meta("crew") and (boat.get_meta("crew") as GozzoNew).rowing.aboard and not out.call(boat.position):
			(boat.get_meta("crew") as GozzoNew).dip(sea, at3)
	for boat in f.boats_node.get_children():                   # T3-net: the water round a tartana's net
		if boat.has_meta("sailing") and not out.call(boat.position):
			(boat.get_meta("sailing") as SailingBoat).ride(sea)
	NetShow.feed(sea, at3)                                     # H2: the rings where the nets fall
