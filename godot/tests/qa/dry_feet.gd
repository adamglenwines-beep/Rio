extends RefCounted
## P1: does anybody walk through the sea, through a pier's rail or through a dockhouse? A whole day of a saved town, dawn to dawn, in small steps, read
## from the places the figures are drawn at: everybody on foot, and the mules and carts, on every island. With no window:
##   godot --headless --fixed-fps 5 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/dry_feet.gd
## --qaspeed=fast: a faster game speed (then --fixed-fps 60). --worst=20: how many places are written out. --qaramp: a boat ramp for one house (--rampisle=capraia: on that island; --rampat=x,z: near this spot).
## --lines=<file>: every way that was walked, for a picture (tools/run/foot_map.py).
## What is dry is worked out here, from the things that stand, and not asked of the game: a deck, a quay, a breakwall, a ramp as far as it is out of
## the water. "Through a rail": a step that crosses the side or the end of a deck where no other deck joins it.
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var limit := 0.4
var decks := []                          # [[its line, [its sides: [a, b], ...]], ...]
var houses := []                         # the dockhouses' outlines
var ramps := []
var seen := {}                           # who -> {"at", "why"}
var by := {}                             # island -> counts
var spots := {}                          # rough place and what -> [how bad, words]
var ways := {}


func run(m_) -> void:
	BoatRamp.done_at_once()                                    # N11: a ramp takes a day to build: not here
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	Growth.speed = QA.arg("qaspeed", "slow")
	f.movers.on = true
	f.movers.dirty = true
	if QA.has("qaramp"):
		await _ramp()
	Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.985
	var was_day := Records.today
	var start := -1
	var frames := 0
	var T0 := {}
	while frames < 60000:
		await m.get_tree().process_frame
		frames += 1
		if Records.today != was_day:
			if start >= 0:
				break
			was_day = Records.today
			start = was_day
			T0 = _sum()
		if start >= 0:
			if frames % 40 == 1:
				_harbours()
			_look()
	print("Dry feet: %d looks at a day of %d s" % [frames, int(Coin.cfg.rent.every_seconds)])
	for isle in by:
		var b: Dictionary = by[isle]
		print("Dry feet: %-10s %4d walkers seen; %d of them in water deeper than %.1f m (deepest %.2f m, %d looks of %d); %d through a rail; %d through a dockhouse" % [isle, b.who.size(), b.wet.size(), limit, b.deep, b.wet_looks, b.looks, b.rail.size(), b.house.size()])
	for I in Island.isles:
		if not by.has(str(I.name)):
			print("Dry feet: %-10s    0 walkers seen (nobody lives there)" % str(I.name))
	var list := spots.values()
	list.sort_custom(func(x, y): return x[0] > y[0])
	for e in list.slice(0, int(QA.arg("worst", "24"))):
		print("Dry feet:   ", e[1])
	print("Dry feet: %d places in all" % list.size())
	var T1 := _sum()
	print("Dry feet: the day's fish: ", ", ".join(T1.keys().filter(func(k): return not str(k).begins_with("spoiled at")).map(func(k): return "%s %d" % [k, int(T1[k]) - int(T0.get(k, 0))])))
	for tid in LiveFish.towns:
		for L in LiveFish.towns[tid].get("plan", {}).get("landings", []):
			print("Dry feet: landing %s: %s at %s, %d fish to %s, effort %.1f, rowing %.2f h, lands %.2f" % [L.house, L.park, str((L.at as Vector2).snapped(Vector2(0.1, 0.1))), int(L.n), L.to, float(L.eff), float(L.row), float(L.hour)])
		var sh: Array = LiveFish.towns[tid].get("plan", {}).get("shoppers", [])
		var links: Array = LiveFish.towns[tid].get("plan", {}).get("links", [])
		print("Dry feet: town %d: %d shoppers, %.1f of effort in all; %d store ways, %.1f" % [int(tid), sh.size(), sh.reduce(func(a, x): return a + minf(float(x.eff), 999.0), 0.0), links.size(), links.reduce(func(a, x): return a + minf(float(x.eff), 999.0), 0.0)])
	print("Dry feet: trips of the day: ", _kinds())
	if f.has_method("feet"):
		for e in f.call("feet").no_way.values():
			print("Dry feet: no dry way: ", e)
	if QA.arg("lines") != "":
		var fa := FileAccess.open(QA.arg("lines"), FileAccess.WRITE)
		fa.store_string(JSON.stringify(ways.values()))
		fa.close()
	var bad := 0
	for isle in by:
		bad += by[isle].wet.size() + by[isle].rail.size() + by[isle].house.size()
	print("Dry feet: %s" % ("PASS" if bad == 0 else "FAIL, %d walkers" % bad))
	m.get_tree().quit()


func _kinds() -> Dictionary:
	var out := {}
	for t in f.movers.trips:
		var k := "%s %s" % [t.kind, t.get("why", "seller")]
		var e: Array = out.get_or_add(k, [0, 0.0])
		e[0] += 1
		e[1] = snappedf(e[1] + float(t.len), 0.1)
	return out


func _sum() -> Dictionary:
	var out := {}
	for tid in LiveFish.towns:
		for k in LiveFish.towns[tid].count:
			out[k] = int(out.get(k, 0)) + int(LiveFish.towns[tid].count[k])
	return out


func _ramp() -> void:
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
		for g in ["stone", "wood", "lime"]:
			Towns.book(tid).stock[g] = 999
	if QA.arg("rampat") != "":                                   # the first place on the shore round this spot where one may stand
		var c := QA.arg("rampat").split_floats(",")
		var why := "?"
		for k in 90:
			var sp = f.shore_point(Vector2(c[0], c[1]) + Vector2.from_angle(k * 2.4) * sqrt(k) * 2.2)
			why = f.place_service("slipway", sp, true) if sp != null else "no shore"
			if why == "":
				print("Dry feet: a ramp at %s" % str(sp))
				break
		if why != "":
			print("Dry feet: no ramp there: ", why)
	for h in f.plots.houses if QA.arg("rampat") == "" else []:
		if h.kind == "annex" or not f.trade.get("boats", {}).has(f.house_id(h)) or not PlotField.isle_name(h.m).contains(QA.arg("rampisle")):
			continue
		var sp = f.shore_point(h.m)
		var why: String = f.place_service("slipway", sp, true) if sp != null else "no shore"
		print("Dry feet: a ramp for the house at %s: %s" % [h.m, "yes" if why == "" else why])
		if why == "":
			break
	f._boats_sig = ""
	f.refresh(false)
	for i in 40:
		await m.get_tree().process_frame
	LiveFish.towns.clear()
	f._live_sig = ""


func _harbours() -> void:
	decks = []
	houses = []
	ramps = []
	var lines := []
	for s in f.services:
		if s.has("site"):
			continue
		if str(s.kind) in ["dock", "pier"]:
			lines.append(Piers.line_of(s, PlotField.dock_length() - Piers.head()))
		elif str(s.kind) == "dockhouse":
			houses.append(PackedVector2Array(PlotField.dockhouse_rect(s, -0.15, 0.4)))
		elif str(s.kind) == "slipway":
			ramps.append([s.at, (s.dir as Vector2).normalized()])
	for L in lines:
		var S := Piers.shapes(L)
		var w: Array = S[0]
		var h: Array = S[1]
		decks.append([L, [[w[0], w[3]], [w[1], w[2]], [h[0], w[3]], [w[2], h[1]], [h[0], h[3]], [h[1], h[2]], [h[2], h[3]]]])


## How much water somebody at a spot stands in.
func _depth(p: Vector2) -> float:
	var d := -PlotField.height_raw(p.x, p.y)
	if d <= 0.0:
		return 0.0
	for D in decks:
		if Piers.dist(D[0], p) < 0.2:
			return 0.0
	for h in houses:
		if Geometry2D.is_point_in_polygon(p, h):
			return 0.0
	for s in f.quays().standing():
		if (s.at as Vector2).distance_to(p) < float(s.far) + 2.0 and Quay.away(s.poly, p) < 0.3:
			return 0.0
	if is_finite(f.breakwalls().y_at(p)):
		return 0.0
	for r in ramps:
		var o: Vector2 = p - r[0]
		var out := o.dot(r[1])
		if out > -9.0 and out < 7.0 and absf(o.dot((r[1] as Vector2).orthogonal())) < (1.9 if out > 0.3 else 2.7):
			d = minf(d, maxf(0.0, maxf(0.0, out) * tan(deg_to_rad(16.7)) - 1.17))
	return d


func _look() -> void:
	var now := Coin.clock
	for i in f.movers.trips.size():
		var t: Dictionary = f.movers.trips[i]
		if now < float(t.start) or now > float(t.end):
			continue
		var w := Movers.where(t, now)
		if bool(w.seen):
			_one("t%d %s" % [i, str(t.path[0])], w, float(t.aside), t.room, "%s, %s from %s to %s" % [t.kind, t.get("why", "seller"), _named(t.path[0]), _named(t.path[-1])], t.path)
	for tid in LiveFish.towns:
		for list in ["loads", "returns"]:
			for ld in LiveFish.towns[tid].get(list, []):
				if list == "returns" and (float(ld.left) > f.live_hour() or float(ld.arrive) <= f.live_hour()):
					continue
				var w: Dictionary = f.live_view.where_load(ld, LiveFish.towns[tid], f.live_hour()) if "live_view" in f else {}
				if w.has("w"):
					var a = f.live_view.spot_of(str(ld.from), LiveFish.towns[tid])
					var b = f.live_view.spot_of(str(ld.to), LiveFish.towns[tid])
					_one("l%s %s" % [str(tid), str(ld.get("carrier", ld.get("id")))], w.w, 0.0 if str(ld.who) == "cart" else 0.45, w.w.get("room", []), "%s, %s%s from %s to %s" % [ld.who, "fish" if list == "loads" else "back", "", _named(a), _named(b)], f.track_way(a, b))


func _named(p: Vector2) -> String:
	for s in f.services:
		if (s.at as Vector2).distance_to(p) < 0.6:
			return "%s %s" % [s.kind, str(p.round())]
	return str(p.round())


func _one(id: String, w: Dictionary, aside: float, room: Array, words: String, path: PackedVector2Array) -> void:
	var at: Vector2 = w.at
	var d: Vector2 = w.dir
	if not room.is_empty():
		var r: PackedFloat32Array = room[1 if bool(w.back) else 0]
		aside = minf(aside, lerpf(r[int(w.i) - 1], r[int(w.i)], float(w.u)))
	at += Vector2(-d.y, d.x) * aside
	var isle := PlotField.isle_name(at)
	var b: Dictionary = by.get_or_add(isle, {"who": {}, "wet": {}, "rail": {}, "house": {}, "deep": 0.0, "looks": 0, "wet_looks": 0})
	b.who[id] = true
	b.looks += 1
	var wk := hash(path)
	if not ways.has(wk):
		ways[wk] = {"isle": isle, "why": words, "path": Array(path).map(func(q): return [snappedf(q.x, 0.01), snappedf(q.y, 0.01)])}
	var deep := _depth(at)
	if deep > limit:
		b.wet[id] = true
		b.wet_looks += 1
		b.deep = maxf(b.deep, deep)
		_bad(deep, "wet", at, isle, "%.2f m deep: %s" % [deep, words])
	var was = seen.get(id)
	seen[id] = [at, now_f()]
	for h in houses:
		if Geometry2D.is_point_in_polygon(at, h):
			b.house[id] = true
			_bad(1.0, "house", at, isle, "through a dockhouse: " + words)
	if was == null or was[1] < now_f() - 1 or (was[0] as Vector2).distance_to(at) > 4.0 or (was[0] as Vector2).distance_to(at) < 0.01:
		return
	for D in decks:
		if (D[0].at as Vector2).distance_to(at) > float(D[0].len) + 6.0:
			continue
		for sd in D[1]:
			var x = Geometry2D.segment_intersects_segment(was[0], at, sd[0], sd[1])
			if x == null or decks.any(func(o): return o != D and Piers.dist(o[0], x) < 0.7) or f.quays().standing().any(func(q): return Quay.away(q.poly, x) < 0.3):
				continue
			if ((x as Vector2) - (D[0].at as Vector2)).dot(D[0].dir) < 0.3:
				continue
			b.rail[id] = true
			_bad(0.9, "rail", x, isle, "through a rail: " + words)


func now_f() -> int:
	return Engine.get_process_frames()


func _bad(how: float, what: String, at: Vector2, isle: String, words: String) -> void:
	var k := "%s %s" % [what, str((at / 12.0).round())]
	if not spots.has(k) or float(spots[k][0]) < how:
		spots[k] = [how, "%s %s: %s" % [isle, str(at.snapped(Vector2(0.1, 0.1))), words]]
