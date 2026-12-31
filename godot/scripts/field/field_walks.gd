@abstract
extends "res://scripts/field/field_drawing.gd"
## The field: walking (S2, out of plot_field.gd). The one walking map and what stands in the way on it, the height of whatever somebody stands on, the heights of lanes and floors,
## what joins what, and the water line.
## Part of PlotField: see field_base.gd.

const LaneHeights := preload("res://scripts/lane_heights.gd")


## Is a spot on ground the maps cover?
static func on_maps(p: Vector2) -> bool:
	if land == "island" and Island.isles.size() > 1:
		return not is_inf(Island.to_map(p, 0).x)
	return absf(p.x) < CUT_HALF and absf(p.y) < CUT_HALF


var _own_maps := {}                          # F1: town id -> walking effort from its well to every lane point




# ---------------------------------------------------------------- F1: one walking map

## The walking map: every lane with its heights, the ways of ramps and quays, every piazza and quay as open ground round what stands on it, and
## their flights of steps. Whoever asks how far something is on foot, what is in reach, which way a load goes or which town a spot belongs to
## asks this one map: walk_facts() is what it is made of, walk_map() the map itself (on `households`, or on an object of the asker's own).
## _walk_marks() is the one list of what makes it out of date. It is looked at before every answer, so nobody has to say that something changed.
var _walk := {}                             # {"lanes", "piazzas", "services" (as _hh_services gives them), "walk_key"}
var _standing := []                         # the houses that stand (plots nobody has built on yet are in nobody's way)
var _standing_no := 0                       # goes up whenever they are not the same ones


func _walk_marks() -> int:
	return hash([plots.lines, plots.paths, plots.half_w, services_still(), pads_still(), hill, well_looks, _standing_no,
		StoneRun.on("walk"), StoneRun.on("stone"), Quay.on(), Ramps.version, Households.cfg.get("effort", {}), walls_walk])


## The placed things as they matter for the walking map and the drawing: what comes to a quay, pier or breakwall still being built changes
## neither (W1), only how much of it stands does.
func services_still() -> Array:
	if not services.any(HarbourSite.is_one):
		return services
	return services.map(func(s): return s if not HarbourSite.is_one(s) else [s.kind, s.at, s.get("land")])


## The levelled ground without what is laid of a quay still being built (W1), which changes with every step of it.
func pads_still() -> Array:
	return Levelling.pads if not services.any(HarbourSite.is_one) else Levelling.pads.filter(func(P): return not P.has("begun"))


var _harbour_sites: HarbourSiteView


func harbour_sites() -> HarbourSiteView:
	if _harbour_sites == null:
		_harbour_sites = HarbourSiteView.new(self)
	return _harbour_sites


func _stand(list: Array) -> void:
	_standing = list
	_standing_no += 1


func walk_facts() -> Dictionary:
	if (_walk_held > 0 or old_town()) and not _walk.is_empty():
		return _walk
	var marks := _walk_marks()
	if marks != _walk_seen or _walk.is_empty():
		var _fn := FreezeLog.now()
		_walk_seen = marks
		_point_uses_here()
		feet().look()                                          # P1: what is dry, before anybody asks
		_lane_heights()
		_fn = FreezeLog.fine("map: dry, lane heights", _fn)
		var lanes := _hh_lanes()
		_fn = FreezeLog.fine("map: lanes", _fn)
		var svs := _hh_services()
		_fn = FreezeLog.fine("map: piazzas and quays", _fn)
		var pz := Households.piazzas_of(svs)
		feet().look_walls()                                    # P1: and which houses by the sea it goes round
		_fn = FreezeLog.fine("map: walls", _fn)
		var key := hash([Households.map_key(lanes, pz), feet().solid_key] + ([walls_walk] if walls_walk > 0 else []))
		FreezeLog.fine("map: key", _fn)
		if _walk.is_empty() or key != int(_walk.walk_key):     # another map: what was worked out on the last one goes
			_own_maps = {}
			_land_ways = {}
			_cart_ways = {}
			_way_cache = {}
			_led_near = {}
			_way_ends = {}
			_way_unsure = {}
		_forget_ways(feet().look_blocks())
		var another: bool = _walk.is_empty() or key != int(_walk.walk_key)
		_walk = {"lanes": lanes, "piazzas": pz, "services": svs, "walk_key": key}
		if another or not KeptWays.land.is_empty():
			KeptWays.give_land(self)                            # LD1: just loaded: the ways the save brought along
	return _walk


## O11: these houses and buildings have come or gone: the ways that led round there, or go through one now, are looked for afresh.
func _forget_ways(blocks: Array) -> void:
	if blocks.is_empty() or _land_ways.is_empty():
		return
	for key in _land_ways.keys():
		var near = _led_near.get(key)
		var box := FootWays._box(_land_ways[key])
		if blocks.any(func(S): return near != null and (near as Rect2).intersects(S[0]) or box.intersects(S[0]) and not Geometry2D.intersect_polyline_with_polygon(_land_ways[key], S[1]).is_empty()):
			_land_ways.erase(key)
			_led_near.erase(key)
			_way_cache = {}


func walk_map(on: Households = null) -> Households:
	var W := walk_facts()
	var hh_: Households = on if on != null else households
	hh_.set_lanes(W.lanes, W.piazzas, int(W.walk_key))
	return hh_


## The lanes with their heights, as the household rules want them.
func _hh_lanes(piers := true) -> Array:
	var lanes := []
	var _fn := FreezeLog.now()
	for li in plots.lines.size():
		var ys := []
		if hill and li < lane_ys.size():
			ys = Array(lane_ys[li])
		lanes.append({"pts": Array(plots.lines[li].pts), "ys": ys, "closed": plots.paths[li].closed, "cart": bool(plots.paths[li].get("cart", false))})
		var made := ramps().lane_ramp(li)                        # R1: the pieces of it that are a ramp: a cart takes them however steep they are
		if not made.is_empty():
			lanes[-1]["ramp"] = made
		var cut := ramps().under_ramps(li)                       # R2: what of it lies under a ramp to open ground
		if not cut.is_empty():
			lanes[-1]["cut"] = cut
		var led := ramps().led_by(li)                            # R2 (try 3): this near the ramp's foot people take the ramp
		if not led.is_empty():
			lanes[-1]["led"] = led
	_fn = FreezeLog.fine("L: plain", _fn)
	for r in ramps().on_ground():                             # R2: a ramp from a piazza down to the ground: entered at its head or its foot only
		lanes.append({"pts": r.pts, "ys": r.ys, "closed": false, "cart": false, "ramp": _all_ramp((r.pts as Array).size()), "only_ends": true, "ground": true, "both_ends": bool(r.get("both_ends", false)), "shape": Ramps.walled(r)})
	if StoneRun.on("walk"):                                   # W2: a ramp's way to its piazza or lane is walked as a short lane
		_fn = FreezeLog.fine("L: ramps on ground", _fn)
		var J := ramp_joins()
		_fn = FreezeLog.fine("L: joins", _fn)
		for at in J:
			if J[at].is_empty():
				continue
			var pts := Array(J[at].line)
			var ys := Array(J[at].ys)
			var e: Dictionary = J[at].end
			pts.append((e.at as Vector2) + (e["in"] as Vector2) * (1.0 if str(e.kind) == "piazza" else plots.half_w))
			ys.append(float(e.y))
			lanes.append({"pts": pts, "ys": ys, "closed": false, "cart": false})
			if J[at].has("was"):                                    # R1
				lanes[-1]["ramp"] = _all_ramp(pts.size())
			elif int(J[at].steps) > 0:
				lanes[-1]["steps"] = true
		lanes.append_array(stairs().lanes())                    # N5: the player's own steps from a road or a terrace
		_fn = FreezeLog.fine("L: stairs", _fn)
		if Quay.on():                                         # Q2: where a quay meets lanes, piazzas, piers and ramps
			for q in quays().standing():
				for w in quays().ways(q):
					lanes.append({"pts": w.pts, "ys": w.ys, "closed": false, "cart": false})
					if str(w.kind) == "slope":                         # R1: ... and it is entered at its head or its foot only
						lanes[-1]["ramp"] = _all_ramp((w.pts as Array).size())
						lanes[-1]["only_ends"] = true
					elif str(w.kind) in ["steps", "stairs"]:
						lanes[-1]["steps"] = true
						if w.has("own"):                                    # N5: down to open ground, from which people come on to it
							lanes[-1].merge({"only_ends": true, "ground": true})
		_fn = FreezeLog.fine("L: quays", _fn)
		lanes.append_array(breakwalls().lanes())                # G5: the way out along each breakwall
		_fn = FreezeLog.fine("L: breakwalls", _fn)
		if piers:
			lanes.append_array(feet().lanes(lanes))                 # P1: along every pier and dock, and from its foot over the beach
	_fn = FreezeLog.fine("L: feet", _fn)
	return lanes


static func _all_ramp(n: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(maxi(0, n - 1))
	out.fill(1)
	return out


## What opens a lane's edge: the stone ways of ramps and quays, (G5) the slopes of breakwalls and (P1) the ways from piers' feet.
func _lanes_open() -> int:
	walk_facts()                                              # (P1: those ways are worked out with the walking map)
	return hash([ramps().drawn_key(), ramp_joins(), breakwalls().all().map(func(e): return e[0].get("land", [])), feet().gaps()])


var _feet: FootWays = null


func feet() -> FootWays:
	if _feet == null:
		_feet = FootWays.new(self)
	return _feet


## W2: do ramps join what is behind them? With the new stonework or open ground walking on.
static func ramp_joins_on() -> bool:
	return StoneRun.on("stone") or StoneRun.on("walk")


## W2: the stone way behind each boat ramp: ramp's spot -> as RampJoin.find gives ({} = it stands on its own). Found again when
## a piazza, lane, house or building changes.
var _joins := {}
var _joins_for := 0
var _joins_quick := 0                       # D3: the same in short, looked at first
var _joins_asked := false                   # O15: just looked at, and nothing changes meanwhile (_walk_look)
var _joins_kept := {}                       # ... and the last few answers: key -> [joins, runs]


func ramp_joins() -> Dictionary:
	if not ramp_joins_on() or not hill:
		return {}
	if old_town() or _joins_asked:
		return _joins
	var sig := [StoneRun.on("walk")]
	var any := false
	for s in services:
		any = any or str(s.kind) == "slipway" or str(s.kind) == "quay"
		sig.append([s.at, s.kind, s.get("pad_y", 0.0), s.get("dir", 0), s.has("site"), Towns.shape_of(s.at) if Towns.has_piazza(str(s.kind)) else 0])
	if not any:
		_joins = {}
		_joins_for = 0
		_joins_quick = 0
		_joins_kept = {}
		return {}
	sig.append([plots.lines.size(), plots.lane_length(), hash(lane_ys), hash([Ramps.made, stairs().Own.made.filter(func(m): return m.has("ramp"))])])   # (N5c: not Ramps.version: his stairs change none of these ways, only his ramps)
	var quick := hash([sig, _standing_no])
	if quick == _joins_quick:
		return _joins
	_joins_quick = quick
	for s in services:
		if str(s.kind) in ["slipway", "quay"]:
			sig.append(houses_near(s.at, float(s.get("far", 0.0)) + float(RampJoin.cfg().within) + 30.0))
	var key := hash(sig)
	if _joins_kept.has(key):                                  # D3: every look at the plan puts plots nobody asked for beside the houses and takes them away again: both answers are kept
		_joins_for = key
		_joins = _joins_kept[key][0]
		_runs = _joins_kept[key][1]
	elif key != _joins_for:
		_joins_for = key
		_joins = {}
		_runs = {}
		if _joins_kept.size() > 3:
			_joins_kept = {}
		_joins_kept[key] = [_joins, _runs]
		for s in services:
			if str(s.kind) == "slipway" and not s.has("site"):
				_joins[s.at] = ramps().boat_way(s.at, ramp_join_at(s.at, s.dir))   # (R1: as the player made it)
			if str(s.kind) == "quay" and s.has("poly") and Quay.on() and not s.has("site"):   # Q2: and a quay's way to a lane that runs close by
				var qw := ramps().quay_way(s, quays().lane_way(s))      # R1
				if not qw.is_empty():
					_joins[qw.at] = qw.r
	return _joins


## D3: a number that stands for the houses that stand (F1) within `far` metres of a spot, whatever their order.
func houses_near(at: Vector2, far: float) -> int:
	var n := 0
	for h in _standing:
		if (h.poly[0] as Vector2).distance_squared_to(at) < far * far:
			n = n ^ hash(h.poly)
	return n


## W2: what a ramp at this spot would join (own = that ramp, if it stands somewhere else now; only_flat = only with room for its winch) (a quay's own way to a lane: QuayTool.lane_way).
func ramp_join_at(at: Vector2, dir: Vector2, own := {}, only_flat := false) -> Dictionary:
	if not quays().at(at - dir * 0.9, 0.3).is_empty():         # Q1: it starts from a quay: nothing to join
		return {}
	var C := RampJoin.cfg()
	var out := ramp_out(at, dir)                               # KA5: what it stands out from the shore does not count
	var within := float(C.within) + out
	var targets := []
	for s in services:
		if not s.has("pad_y") or s.has("site") or (s.at as Vector2).distance_to(at) > within + 30.0:
			continue
		var m := float(Levelling.cfg.margin)
		for k in 48:
			var a := TAU * k / 48.0
			var q: Vector2 = (s.at as Vector2) + Vector2.from_angle(a) * (Towns.rim(s.at, a) + m)
			if q.distance_to(at) <= within:
				var q0: Vector2 = (s.at as Vector2) + Vector2.from_angle(a - TAU / 48.0) * (Towns.rim(s.at, a - TAU / 48.0) + m)
				var q1: Vector2 = (s.at as Vector2) + Vector2.from_angle(a + TAU / 48.0) * (Towns.rim(s.at, a + TAU / 48.0) + m)
				var into := (q1 - q0).normalized().orthogonal()
				if into.dot((s.at as Vector2) - q) < 0.0:
					into = -into
				targets.append({"kind": "piazza", "at": q, "in": into, "y": float(s.pad_y), "of": s.at})
	for li in plots.lines.size():
		var pts: PackedVector2Array = plots.lines[li].pts
		if li >= lane_ys.size():
			continue
		for i in pts.size():
			if pts[i].distance_to(at) > within + plots.half_w or _on_pad(pts[i]):
				continue
			var n: Vector2 = plots.lines[li].nrm[i]
			if n.dot(at - pts[i]) < 0.0:
				n = -n
			var stepped := i > 0 and absf(lane_ys[li][i] - lane_ys[li][i - 1]) > 0.12
			if not stepped:
				targets.append({"kind": "lane", "at": pts[i] + n * plots.half_w, "in": -n, "y": float(lane_ys[li][i]), "of": pts[i]})
	var stand := ramp_stand(at, within, own)
	return RampJoin.find(at, dir, float(harbour_cfg().deck_above_water) - 0.05, targets,
		func(p: Vector2) -> float: return height_raw(p.x, p.y),
		func(p: Vector2) -> bool: return stand.any(func(b: Array) -> bool: return Geometry2D.is_point_in_polygon(p, b[2])), -1.0, out, float(harbour_cfg().slipway.out.flat), only_flat)


## The houses and buildings a stone way within so many metres of a spot has to keep clear of: [[middle, half its size, outline], ...]
func ramp_stand(at: Vector2, within: float, own := {}) -> Array:
	var shapes := []
	for h in _standing:
		if (h.poly[0] as Vector2).distance_to(at) < within + 25.0:
			shapes.append(PackedVector2Array(h.poly))
	for s in services:
		if (s.at as Vector2).distance_to(at) < within + 12.0 and (s.at as Vector2).distance_to(at) > 0.6 and not is_same(s, own) and not Towns.has_piazza(str(s.kind)) and not (str(s.kind) in ["dock", "pier", "breakwall", "quay"]):
			shapes.append(PackedVector2Array(service_shape(s)))
	var out := []
	for w: PackedVector2Array in shapes:
		var mid := Vector2.ZERO
		for q in w:
			mid += q / w.size()
		var far := 0.0
		for q in w:
			far = maxf(far, q.distance_to(mid))
		out.append([mid, far, w])
	return out


## The placed buildings as the household rules want them (a site serves nobody; each marked with its town).
func _hh_services() -> Array:
	_point_uses_here()
	var svs := []                                            # T2: a site serves nobody; everything is marked with its town
	for s in services:
		var c: Dictionary = s
		if s.has("site") or (not s.has("town")):
			c = s.duplicate()
		if s.has("site"):
			c.kind = "site"
		if not s.has("town"):
			c["town"] = 0
		if Towns.has_piazza(str(s.kind)) and not s.has("site"):    # issue 20: the well stands on its levelled piazza, and its edge can be walked to (B1: a piazzetta too)
			c = c.duplicate() if c == s else c
			if s.has("pad_y") and hill:
				c["y"] = float(s.pad_y)
			c["edge_r"] = Towns.radius_at(s.at)
			var rims := PackedFloat32Array()                       # follow-on B: the edge in 48 directions
			for k in 48:
				rims.append(Towns.rim(s.at, TAU * k / 48.0))
			c["rim"] = rims
			if StoneRun.on("walk"):
				c["blocks"] = ground_blocks(s.at, Towns.radius_at(s.at) + 8.0)
				c["stairs"] = pad_stairs(s)
		if str(s.kind) == "quay" and s.has("poly") and not s.has("site") and StoneRun.on("walk") and Quay.on():   # Q2: open ground
			c = c.duplicate() if c == s else c
			c["ground"] = quays().ground(s)
		svs.append(c)
	return svs


## Q2: the height somebody at a spot stands at: on a quay's edge, where a ramp or a pier begins, that is its deck.
func stand_y(p: Vector2) -> float:
	if not hill:
		return 0.0
	var q := quays().at(p, 0.8)
	return maxf(height(p.x, p.y), float(q.y_deck) if not q.is_empty() else -INF)


## W1: the flights of steps a levelled piazza has (_draw_pad draws them, walk_y walks on them): [[the foot, its height, the top, the way
## down, how many steps], ...]. R1: those the player made into ramps are not among them.
func pad_stairs(s: Dictionary) -> Array:
	return ramps().stairs_left(s, pad_flights_all(s))


## The same with every flight it would have.
var _stairs_kept := {}


func pad_flights_all(s: Dictionary) -> Array:
	if not (s.has("pad_y") and hill):
		return []
	var lines: Array = ramps().ramp_lines()
	var pins: Array = ramps().pins(s)                          # R2: flights the player made into ramps stay in their place, whatever lanes come beside them
	var key := hash([s.at, s.pad_y, s.get("lane_entries", []), Towns.shape_of(s.at), ramp_joins(), quays().standing().map(func(q): return q.at), pins, lines, stairs().tops(s), stairs().shaped_tops(s)])
	if _stairs_kept.has(key):
		return _stairs_kept[key]
	var at: Vector2 = s.at
	var y := float(s.pad_y)
	var tops := _flight_tops(s, pins)
	tops = tops.filter(func(t): return not _ramp_takes(at, t[0], t[1]) and not pins.any(func(p): return (p[0] as Vector2).distance_to(t[0]) < float(Ramps.cfg.open.pin)))
	var out := []
	for t in tops + pins:
		var st := flight_down(y, t[0], t[1])
		if not pins.has(t) and lines.any(func(L): return Geometry2D.get_closest_points_between_segments(t[0], st[0], L[0], L[1])[0].distance_to(Geometry2D.get_closest_points_between_segments(t[0], st[0], L[0], L[1])[1]) < float(Ramps.cfg.open.off_steps)):
			continue                                               # R2 (try 2): not down on to a ramp
		out.append(st)
	if _stairs_kept.size() > 60:
		_stairs_kept.clear()
	_stairs_kept[key] = out
	return out


## KA3: where a piazza's flights of steps have their heads and which way they go down, whatever comes in there besides (a ramp's way takes the place of one:
## to know that, the lanes' heights are needed, and they need this): [[head, way], ...].
func pad_flight_places(s: Dictionary, rim := PackedVector2Array()) -> Array:
	if not (s.has("pad_y") and hill):
		return []
	var pins: Array = ramps().pins(s)
	return _flight_tops(s, pins, rim).filter(func(t): return not pins.any(func(p): return (p[0] as Vector2).distance_to(t[0]) < float(Ramps.cfg.open.pin))) + pins


func _flight_tops(s: Dictionary, pins: Array, edge := PackedVector2Array()) -> Array:
	var C: Dictionary = Levelling.cfg
	var at: Vector2 = s.at
	var y := float(s.pad_y)
	var margin := float(C.margin)
	var tops := []
	if edge.is_empty():
		edge = pad_of(at, y).get("poly", PackedVector2Array())
	for e in s.get("lane_entries", []):
		var ep := Vector2(float(e[0]), float(e[1]))
		var eo := Vector2(float(e[2]), float(e[3]))
		var q := ep + eo * (margin + 1.0)
		if Levelling.wants_steps(y - quays().land_y(q)):
			var top := ep + eo * margin
			for i in edge.size():                                  # G1: right at the paving's edge: the first step stood up to a metre out from it, with a gap to drop into
				var x = Geometry2D.segment_intersects_segment(ep - eo * 1.5, top + eo * 0.5, edge[i], edge[(i + 1) % edge.size()])
				if x != null and (top.is_equal_approx(ep + eo * margin) or (x - ep).dot(eo) > (top - ep).dot(eo)):
					top = x
			tops.append([top, eo])
	var his: Array = stairs().tops(s)                           # N5: those the player placed; the game makes none beside them
	if tops.is_empty() and pins.is_empty():
		var worst := -1
		var least := 0.0
		for k in 48:
			var g := INF
			var up := -INF
			for a in [TAU * k / 48.0, TAU * (k + 1) / 48.0]:
				var q := at + Vector2.from_angle(a) * (Towns.rim(at, a) + margin + 0.3)
				g = minf(g, height_raw(q.x, q.y))
				up = maxf(up, height_raw(q.x, q.y))
			if y - g > up - y and Levelling.wants_wall(y - g) and y - g > least:
				least = y - g
				worst = k
		if worst >= 0 and Levelling.wants_steps(least):
			var am := TAU * (worst + 0.5) / 48.0
			tops.append([at + Vector2.from_angle(am) * (Towns.rim(at, am) + margin), Vector2.from_angle(am)])
	return stairs().without(tops, his + stairs().shaped_tops(s)) + his


## A flight of steps from a piazza's edge at `top` down to the land, as pad_stairs gives them.
func flight_down(y: float, top: Vector2, way: Vector2) -> Array:
	var C: Dictionary = Levelling.cfg
	var q := top
	var n := 0
	for i in range(1, 80):
		n = i
		q = top + way * (i * float(C.step_tread))
		if y + 0.05 - i * float(C.step_rise) <= quays().land_y(q) + 0.02:
			break
	q += way * 0.4
	return [q, quays().land_y(q), top, way, n]


## W2: does a ramp's way come in where this piazza (at `at`) would have a flight of steps down to the shore?
func _ramp_takes(at: Vector2, top: Vector2, out: Vector2) -> bool:
	if not StoneRun.on("stone"):
		return false
	var J := ramp_joins()
	for k in J:
		if J[k].is_empty() or str(J[k].kind) != "piazza" or (J[k].end.of as Vector2).distance_to(at) > 0.5:
			continue
		for d: float in [0.0, 1.0, 2.0]:
			if RampJoin.beside(J[k], top + out * d)[1] < float(RampJoin.cfg().half) + float(Levelling.cfg.step_width) * 0.5:
				return true
	return false


## W1: what a new thing standing on a piazza would shut in ("" = nothing). Kept for the last spot asked about.
var _shut_for := 0
var _shut_word := ""


func shut_in_by(new: Dictionary, shape: Array) -> String:
	OpenGround.ready()
	var key := hash([shape, services.size(), plots.houses.size()])
	if key == _shut_for:
		return _shut_word
	_shut_for = key
	_shut_word = ""
	for s in services:
		if not Towns.has_piazza(str(s.kind)) or s.has("site") or (s.at as Vector2).distance_to(new.at) > Towns.radius_at(s.at) + 6.0:
			continue
		var rims := PackedFloat32Array()
		for k in 48:
			rims.append(Towns.rim(s.at, TAU * k / 48.0))
		var y := float(s.get("pad_y", s.get("y", 0.0)))
		var ground := {"at": s.at, "y": y, "rim": rims, "blocks": ground_blocks(s.at, Towns.radius_at(s.at) + 8.0)}
		var G := OpenGround.of(ground)
		var places := []
		var edge := float(OpenGround.cfg.reach)
		for o in services:
			if G.away(o.at) <= 1.0 and not Towns.is_piazzetta(str(o.kind)):
				places.append([o.at, str(Households.cfg.services[str(o.kind)].name)])
		for h in plots.houses:
			if str(h.get("kind", "")) != "annex" and G.away(h.m) <= edge and absf(float(h.get("floor_y", y)) - y) <= float(OpenGround.cfg.level):
				places.append([h.m, "door of a house"])
		for li in plots.lines.size():
			var pts: PackedVector2Array = plots.lines[li].pts
			for i in pts.size():
				if pts[i].distance_to(s.at) < 40.0 and G.away(pts[i]) <= float(OpenGround.cfg.touch) and (not hill or li >= lane_ys.size() or absf(float(lane_ys[li][i]) - y) <= float(OpenGround.cfg.level)):
					places.append([pts[i], "lane"])
					break
		for st in pad_stairs(s):
			places.append([st[2], "steps"])
		for r in ramps().on_ground(s):                            # R2
			places.append([r.was.head, "steps"])
		var J := ramp_joins()
		for k in J:
			if not J[k].is_empty() and str(J[k].kind) == "piazza" and (J[k].end.of as Vector2).distance_to(s.at) < 0.5:
				places.append([J[k].end.at, "steps"])
		places.append([new.at, "new one"])
		_shut_word = OpenGround.shut_by(ground, PackedVector2Array(shape), places)
		if _shut_word != "":
			break
	return _shut_word


## W1: everything that stands in a walker's way within `far` metres of a spot: wells, stalls, buildings (with the props beside them) and houses.
func ground_blocks(at: Vector2, far: float) -> Array:
	OpenGround.ready()
	var O := OpenGround.cfg
	var out := []
	for i in services.size():
		var s: Dictionary = services[i]
		var kind := str(s.kind)
		if s.has("site") or kind in ["dock", "pier", "breakwall", "slipway", "quay"] or (s.at as Vector2).distance_to(at) > far + maxf(4.0, float(s.get("far", 0.0)) if s.has("pools") else 0.0):
			continue
		if Towns.has_piazza(kind):
			if Towns.is_piazzetta(kind):
				continue
			var look := int(well_looks.get(Towns.well_of(int(s.get("town", 0)), services) if Towns.is_second(kind) else i, 1))
			var r := float(O.wells[clampi(look, 1, 5) - 1])
			var ring := []
			for k in 8:
				ring.append((s.at as Vector2) + Vector2.from_angle(TAU * k / 8.0) * r)
			out.append(ring)
			continue
		var yaw := svc_yaw(s)
		if is_nan(yaw):
			yaw = int(s.get("turn", 0)) * PI * 0.5
		if Towns.is_stall(kind) and not s.has("house"):
			out.append(turned_rect(s.at, float(O.stall[0]), float(O.stall[1]), yaw))
			continue
		if s.has("pools"):                                      # O14: nobody walks through a pool
			out.append_array(service_shapes(s))
			continue
		out.append(service_solid(s) if Stands.has(s) else service_shape(s))
		var S: Dictionary = Households.cfg.services.get(kind, {})
		var hf := svc_half(kind)
		for p in S.get("props", []):
			var off := Vector2(float(p.at[0]), float(p.at[2]))
			if absf(off.x) > float(hf[0]) or absf(off.y) > float(hf[1]):
				out.append(turned_rect((s.at as Vector2) + Vector2(cos(yaw), -sin(yaw)) * off.x + Vector2(sin(yaw), cos(yaw)) * off.y, float(O.prop), float(O.prop), yaw))
	for h in _standing:
		for v in h.poly:
			if (v as Vector2).distance_to(at) < far:
				var thin := Geometry2D.offset_polygon(PackedVector2Array(h.poly), -0.15)   # (a door stands just outside its wall)
				out.append(thin[0] if not thin.is_empty() else PackedVector2Array(h.poly))
				break
	return out


## ---- plan W1: the water line

var water_hh: Households = null          # its own lane graph, so the town's is not disturbed
var water_stopped := 0                   # plots the water line took away in the last plan
var water_gone := []                     # those plots: [{"at", "effort", "town"}]
var water_marks := []                    # the marking along the lanes: [{"a", "b", "ya", "yb", "band", "effort"}]
var water_marks_for := ""                # what the marking was worked out for
var water_ms := 0                        # what the last working-out of the rule cost
var water_marks_ms := 0

## The effort from each spot to the nearest water of its town: the water need's own measure (households.gd
## house_efforts), asked for water alone. spots: [{"at": Vector2, "y": float, "town": int}]. Returns floats.
## W2: `held` = the houses that stand or are approved ([{at, y, town}]): they draw from a cistern
## before any suggested plot does. `free`: the spots only ask (lane marks): they take no place at a
## cistern. water_by = where each spot's water comes from ("well", "cistern", "full" or "").
var water_by := []


func water_efforts(spots: Array, held: Array = [], free := false) -> Array:
	if water_hh == null:
		water_hh = Households.new()
	var houses := []
	for i in held.size():
		houses.append({"id": "h%d" % i, "at": held[i].at, "y": float(held[i].get("y", 0.0)), "town": int(held[i].get("town", 0))})
	for i in spots.size():
		houses.append({"id": str(i), "at": spots[i].at, "y": float(spots[i].get("y", 0.0)), "town": int(spots[i].get("town", 0)), "spot": true, "free": free})
	var eff: Dictionary = water_hh.house_efforts(walk_facts().merged({"houses": houses}), ["water"])
	var out := []
	water_by = []
	for i in spots.size():
		out.append(float(eff.get("water", {}).get(str(i), INF)))
		water_by.append(str(water_hh.water_from.get(str(i), {}).get("by", "")))
	return out


## W2: the houses that stand or are approved in this list, as spots for water_efforts().
func _water_held(list: Array) -> Array:
	var held := []
	if not Cisterns.on() or not services.any(func(s): return str(s.kind) == Cisterns.KIND and not s.has("site")):
		return held
	walk_map()
	for h in list:
		if str(h.kind) != "annex" and not bool(h.get("bare", false)) and (Play.is_approved(h) or int(Play.homes.get(house_id(h), 0)) > 0):
			held.append({"at": h.m, "y": lane_y_at(h.m) if hill else 0.0, "town": int(h.town) if h.has("town") else town_on_map(h.m, true)})
	return held


## W1: the plan without the suggested plots that are beyond the water line. Built and approved plots stay.
var _watered_key := 0
var _watered_eff := []
var _watered_by := []


func _keep_watered(list: Array) -> Array:
	water_stopped = 0
	water_gone = []
	water_marks_for = ""
	_marks_hang = 0
	if not WaterLine.on() or not Towns.on:
		return list
	var t0 := Time.get_ticks_msec()
	var watered := WaterLine.towns_with_water(services)
	if watered.is_empty():
		return list
	var cand := []
	for i in list.size():
		var h: Dictionary = list[i]
		if str(h.kind) == "annex" or bool(h.get("bare", false)) or Play.is_approved(h) or int(Play.homes.get(house_id(h), 0)) > 0:
			continue
		cand.append(i)
	if cand.is_empty():
		return list
	var spots := []
	walk_map()
	for i in cand:
		var h: Dictionary = list[i]
		spots.append({"at": h.m, "y": lane_y_at(h.m) if hill else 0.0, "town": town_on_map(h.m, true)})
	# v1.273: the walk to water is only worked out again when a lane, a house, a plot or a water place is not as it was
	var held := _water_held(list)
	var svk := []
	var W := walk_facts()
	for s in W.services:
		svk.append([str(s.kind), s.at, s.get("y", 0.0), s.get("town", 0)])
	var wkey := hash([spots, held, W.walk_key, svk, Cisterns.cfg, WaterLine.cfg])
	if wkey != _watered_key or _watered_eff.size() != spots.size() or _f2_whole():
		var fresh := water_efforts(spots, held)
		if wkey == _watered_key and str(fresh) + str(water_by) != str(_watered_eff) + str(_watered_by):
			f2_faults.append("water line differs")
			print("Redraw check: the water line DIFFERS")
		_watered_key = wkey
		_watered_eff = fresh
		_watered_by = water_by
	water_by = _watered_by
	var eff := _watered_eff
	for k in spots.size():
		spots[k]["effort"] = eff[k]
	var gone := {}
	if Cottages.on() and Cisterns.on():                       # v1.217: round a cistern stand cottages, not plots along the lane
		for k in spots.size():
			if str(water_by[k]) == Cisterns.KIND and float(eff[k]) <= Cisterns.reach():
				gone[cand[k]] = true
	for k in WaterLine.beyond(spots, watered):
		gone[cand[k]] = true
		water_gone.append({"at": spots[k].at, "effort": float(spots[k].effort), "town": int(spots[k].town)})
	water_stopped = gone.size()
	water_ms = Time.get_ticks_msec() - t0
	if gone.is_empty():
		return list
	return _drop_plots(list, gone, false)


## The marking along the lanes (worked out when asked for, and only again after the plan changed).
var _marks_late := false


func _marks_key() -> String:
	return "%d|%d|%d|%s|%s|%d" % [plots.lines.size(), services.size(), track_tick, str(WaterLine.on()), str(Cisterns.on()), Play.homes.size() + Play.approved.size()]


func water_marks_now() -> Array:
	var key := _marks_key()
	if key == water_marks_for:
		return water_marks
	if soon() and not _tick_whole:                            # v1.278: the marks come last, when the town is drawn; 28 Dec 2026: and a little in each picture (0.8 s in a town of 271 families). Until then the old ones
		_marks_late = true
		return water_marks
	_marks_find(Callable())
	return water_marks


var _marks_hang := 0                       # what the marks were worked out from: the lanes, the wells and cisterns, who draws from them
var _marks_pace := Pace.new()
var _marks_on := false                     # they are being worked out now


## The marks, worked out. `breathe`: asked now and then, true = not wanted any more (nothing has changed then).
func _marks_find(breathe: Callable) -> void:
	var key := _marks_key()
	if not WaterLine.on() or not Towns.on:
		water_marks_for = key
		water_marks = []
		_marks_hang = 0
		return
	var t0 := Time.get_ticks_msec()
	var W := walk_facts()
	var held := _water_held(plots.houses)
	var hang := hash([W.walk_key, lane_ys, plots.half_w, W.services.map(func(s): return [str(s.kind), s.at, s.get("y", 0.0), s.get("town", 0)]),
		services.map(func(s): return s.has("site")), held, Cisterns.cfg, WaterLine.cfg])
	if hang == _marks_hang and not _f2_whole():
		water_marks_for = key
		return
	var watered := WaterLine.towns_with_water(services)
	var step := float(WaterLine.cfg.step)
	var spots := []
	var segs := []
	walk_map()
	for li in plots.lines.size():
		var pts: PackedVector2Array = plots.lines[li].pts
		var nrm: PackedVector2Array = plots.lines[li].nrm
		var last := -1
		var run := step
		for i in pts.size():
			if i > 0:
				run += pts[i].distance_to(pts[i - 1])
			if run < step and i < pts.size() - 1:
				continue
			run = 0.0
			for side in [-1.0, 1.0]:
				var at: Vector2 = pts[i] + nrm[i] * side * plots.half_w
				spots.append({"at": at, "y": float(lane_ys[li][i]) if hill and li < lane_ys.size() and i < lane_ys[li].size() else 0.0, "out": nrm[i] * side})
			if last >= 0:
				segs.append([spots.size() - 4, spots.size() - 2])
				segs.append([spots.size() - 3, spots.size() - 1])
			last = i
	for s in spots:
		s["town"] = town_on_map(s.at, true)
		if breathe.is_valid():
			households.hooks(s.at, s.y)                             # (kept: water_efforts asks for it)
			if await breathe.call():
				return
	var eff := []
	var by := []
	var most := 200 if breathe.is_valid() else maxi(1, spots.size())
	for from in range(0, spots.size(), most):                 # (each of them only asks and takes nobody's water, so it does not matter how many are asked for together)
		eff.append_array(water_efforts(spots.slice(from, from + most), held, true))
		by.append_array(water_by)
		if breathe.is_valid() and await breathe.call():
			return
	var found := []
	for sg in segs:
		var a: Dictionary = spots[sg[0]]
		var b: Dictionary = spots[sg[1]]
		if not watered.has(int(a.town)) or not watered.has(int(b.town)):
			continue
		var e := maxf(float(eff[sg[0]]), float(eff[sg[1]]))
		found.append({"a": a.at, "b": b.at, "ya": float(a.y), "yb": float(b.y), "out": a.out, "band": WaterLine.band(e), "effort": e,
			"by": Cisterns.KIND if WaterLine.in_reach(e) and (by[sg[0]] == Cisterns.KIND or by[sg[1]] == Cisterns.KIND) else "well"})
	water_marks = found
	water_marks_for = key
	_marks_hang = hang
	water_marks_ms = Time.get_ticks_msec() - t0


## The marks a little in each picture, when nothing else is waiting (_some_steps).
func _marks_ahead() -> void:
	_marks_on = true
	var me := _marks_pace.begin("marks")
	var key := _marks_key()
	await _marks_find(func() -> bool:
		return _marks_pace.over() and (await _marks_pace.gone("marks", me) or _marks_key() != key))
	if _marks_pace._turn["marks"] != me:
		return
	_marks_on = false
	if water_marks_for != _marks_key():                       # (the town has changed meanwhile: once more)
		_marks_late = water_shown()
		return
	_draw_water()
	if game_ui:
		game_ui.strip_hint.text = tool_hint()


## G5: the ways on to the breakwalls that stand (scripts/breakwall_way.gd).
var _breakwalls: BreakwallWay = null


func breakwalls() -> BreakwallWay:
	if _breakwalls == null:
		_breakwalls = BreakwallWay.new(self)
	return _breakwalls


## Which side of a wall along these corners its harbour is on (BreakwallStone.harbour_side).
func wall_side(pts: PackedVector2Array) -> float:
	var walls := _calm_walls()                                  # (V3: asked once, not for every spot looked at)
	return BreakwallStone.harbour_side(pts, func(q: Vector2) -> float:
		if not quays().at(q).is_empty():                         # G5: boats lie at a quay, so that is the harbour (its paving is no shore)
			return 0.0
		return Calm.open_share(q, func(p: Vector2) -> bool: return height(p.x, p.y) > 0.0 or Mooring.within(walls, p)) + (0.0 if height(q.x, q.y) < 0.0 else 1.0))


var _stands_at := {}                        # N26: the middle of each building on a terrace -> it, for who walks there
var track_tick := 0                         # goes up when the town's day was worked out again


# ---------------------------------------------------------------- the hillside (v1.22)
#
# The plots are still worked out on the map (plots.gd knows nothing about height). Here the
# result is set on the ground: lanes follow it, each house gets a level floor at the height of
# the lane at its door, and a rubble base carries it down to the ground on the downhill side.


static func forget_heights() -> void:
	keep_heights = false
	_heights = {}


## K7: the player has built a wall or taken one away, and the ground inside `r` has another height. A wall keeps off everything that stands, so nothing is
## worked out anew; only where it is right beside a lane, a house or something placed, what is drawn at the edge of those is drawn again (over the next
## pictures). Who is walking there gets his heights again.
func on_new_ground(r: Rect2) -> void:
	if cart_shade != null and cart_shade.visible:             # N20: the shading follows while the Cart road tool is in hand
		_cart_shade_show()
	var walk := r.grow(float(Households.cfg.effort.max_off_lane) + 1.0)
	var by := r.grow(2.0)
	var placed: bool = services.any(func(s): return by.grow(8.0).has_point(s.at)) or Levelling.stands.any(func(q): return by.grow(float(q.r) + 2.0).has_point(q.at))   # (N26: its terrace)
	placed = placed or gaps().round.pads().any(func(q): return by.grow(float(q.r) + 2.0).has_point(q.at))      # (FS1: the ground round it)
	var near: bool = placed or plots.houses.any(func(h): return by.grow(6.0).has_point(h.m))
	var way := false
	for L in plots.lines:
		for p in L.pts:
			if walk.has_point(p):
				way = true
				near = near or by.has_point(p)
		if near and way:
			break
	if way:                                                   # over open ground beside a lane a cart may meet the wall now: the walking map asks how steep it is again. Working that out
		_walk_due = true                                      # takes 0.4 s in a late town: it is done with the next change of the town, which has to work out as much anyway, not at the click
		if movers:                                            # who is on his way gets the heights of his steps again
			movers.dirty = true
		if live_view != null:
			live_view._sig_ways = ""
	if near:
		walls_near += 1
		# Behind what is still waiting to be drawn, if anything is. The houses themselves are not among it: a wall never touches one.
		_steps.append([func():
			_lane_heights()
			_f2_begin()                                       # (what each step below is drawn from, asked again)
			var since := pace.drops()
			await _cut_out()                                  # KA3: the earth beside a lane goes up to the ground as it is now
			if since != pace.drops():                         # O4: the town has changed meanwhile: that change draws it all
				return
			if banks.made > 0 and not after_parts.is_empty():
				(after_parts[0] as Callable).call()            # (and the gravel there: the trodden ground)
			var todo := [
				[func(): _draw_empty(), "houses", "empty plots"],     # (a plot he has not approved may be built over: its outline lies on the new ground)
				[func():
					if not _f2_skip("lanes", _f2_key_lanes()):
						await _draw_lanes(), "lanes"],
				[func():
					if not _f2_skip("yards", _f2_key_yards()):
						await _draw_yards(), "yards"],
				[func(): await _draw_house_feet(), "houses", "grass at the walls"],
				[func(): await _life_step(), "town life", "yard things"]]
			if placed:
				todo.append([func():
					if not _f2_skip("buildings", _f2_key_buildings()):
						await services_changed(), "buildings"])
			for i in todo.size():
				_steps.insert(1 + i, todo[i]), "lanes", "a wall beside the town"])
		if not (spread and _frames_up > 5):
			finish_steps()


## The height of every lane's surface along its length. A lane is level from side to side, at the height of the highest ground under it (so it never
## sinks into the hill; on the low side a retaining wall is drawn), and comes level to what it joins: scripts/lane_heights.gd (KA3).
var _lane_ys_key := 0
var lane_ys_own := []                       # R2: the same as they would be without the ramps they come up to
var lane_ys_floor := []                     # KA3: the lanes' heights as they were before KA3 (_lane_heights_floor): _floor_today() alone reads them


func _lane_heights() -> void:
	if old_town() and lane_ys.size() == plots.lines.size():
		return
	var feet_ := ramps().lane_feet()                          # R2
	var A := outlines()
	var key := hash([plots.lines, Levelling.pads, hill, plots.half_w, feet_, walls_near, _outlines_key, Ramps.version])      # v1.274: only again when a lane or a levelled piazza changes
	if key == _lane_ys_key and lane_ys.size() == plots.lines.size() and not _f2_checking:
		return
	_lane_ys_key = key
	lane_tilt = {}
	lane_slid = {}
	lane_ys_floor = _lane_heights_floor(feet_)
	if not hill:
		lane_ys = lane_ys_floor
		lane_ys_own = lane_ys
		return
	var H := LaneHeights.find(self, A, feet_)
	lane_ys_own = H.ys
	lane_tilt = H.tilt
	lane_slid = H.slid
	lane_ys = _led_to_ramps(H.ys, feet_, lane_tilt)


## REV1 (28 Dec 2026): a lane was taken away or put in, and the town follows a little later (refresh_soon): until the heights are found anew every lane keeps its own. They go by number, so after a lane
## that was deleted each had the next one's: for some pictures people on it stood too high or too low, or (where the next one is shorter) at the level of the sea.
## were: the lanes that lane_ys was found for. A new lane at the end has none yet, as before: who walks there goes by the ground.
func lanes_moved_up(were: Array) -> void:
	if not hill or were.size() != lane_ys.size():
		return
	var no := {}
	for i in were.size():
		no[hash(were[i].pts)] = i
	var ys := []
	var own := []
	var tilt := {}
	var slid := {}
	for L in plots.lines:
		var i: int = no.get(hash(L.pts), -1)
		if i < 0:                                              # (bent anew: the ground)
			var g := PackedFloat32Array()
			for p: Vector2 in L.pts:
				g.append(height(p.x, p.y))
			ys.append(g)
			own.append(g)
			continue
		if lane_tilt.has(i):
			tilt[ys.size()] = lane_tilt[i]
		if lane_slid.has(i):
			slid[ys.size()] = lane_slid[i]
		ys.append(lane_ys[i])
		own.append(lane_ys_own[i] if i < lane_ys_own.size() else lane_ys[i])
	while not ys.is_empty() and not no.has(hash(plots.lines[ys.size() - 1].pts)):
		ys.pop_back()
		own.pop_back()
	lane_ys = ys
	lane_ys_own = own
	lane_tilt = tilt
	lane_slid = slid


## KA3: what lies where, for the lanes' heights: the first half of meets(), which needs none.
var _outlines: Meets = null
var _outlines_key := 0


func outlines() -> Meets:
	var key := Meets.key_of(self)
	if _outlines == null or key != _outlines_key:
		_outlines_key = key
		var _fn := FreezeLog.now()
		_outlines = Meets.new(self)
		FreezeLog.fine("record of outlines", _fn)
	return _outlines


## KA3: the record of every place where two things people walk on meet (scripts/meets.gd), as the town is now. A drawing step that waits between frames
## holds on to the one it began with. From the main thread only.
var _meets: Meets = null
var _meets_key := 0


func meets() -> Meets:
	assert(OS.get_thread_caller_id() == OS.get_main_thread_id(), "the record of meetings is asked from the main thread only")
	if old_town() and _meets != null:
		return _meets
	_lane_heights()
	outlines()
	var key := hash([_outlines_key, _lane_ys_key, hash(lane_ys), Ramps.version, _lanes_open(), _standing_no])
	if _meets == null or key != _meets_key:
		_meets_key = key
		var _fn := FreezeLog.now()
		_meets = Meets.new(self)
		FreezeLog.fine("record of meetings", _fn)
		if edge_memo[0].size() > _meets.surf.size():                # (not at every record: a redraw makes two or three before all edges are asked for, and forgot them each time)
			edge_memo = [{}, edge_memo[0]]
	return _meets


## KA3: the same sum as before KA3, word for word, for the floors of the houses alone (_floors): a floor is worked out anew from the lanes at every
## rebuild, and a house that stands never moves, whatever the lanes in front of it do.
func _lane_heights_floor(feet_: Array) -> Array:
	var ys_all := []
	var hw := plots.half_w
	for ln in plots.lines:
		var pts: PackedVector2Array = ln.pts
		var nrm: PackedVector2Array = ln.nrm
		var raw := PackedFloat32Array()
		var led := false                                          # R2 (try 2): one that is led to a ramp's foot runs beside the piazza at the ground's height, and does not climb to its paving where only its edge touches it
		for F in feet_:
			led = led or not ln.closed and pts.size() > 2 and minf(pts[0].distance_to(F[0]), pts[pts.size() - 1].distance_to(F[0])) < float(Ramps.cfg.open.led)
		var is_cart := bool(ln.get("cart", false))               # carts plan D1: a cart road rides the ground along its middle, smoothed over about 5 m
		for i in pts.size():
			var a := pts[i] - nrm[i] * hw
			var b := pts[i] + nrm[i] * hw
			if led and not is_cart and not _on_pad(pts[i]) and (_on_pad(a) or _on_pad(b)):
				raw.append(maxf(height(pts[i].x, pts[i].y), maxf(height_raw(a.x, a.y), height_raw(b.x, b.y))))
				continue
			raw.append(height(pts[i].x, pts[i].y) if is_cart else maxf(height(pts[i].x, pts[i].y), maxf(height(a.x, a.y), height(b.x, b.y))))
		var ys := PackedFloat32Array()
		var n := raw.size()
		var reach := 5 if is_cart else 3
		for i in n:
			var sum := 0.0
			var cnt := 0
			for j in range(i - reach, i + reach + 1):
				var jj := posmod(j, n - 1) if ln.closed else j
				if jj >= 0 and jj < n:
					sum += raw[jj]
					cnt += 1
			ys.append(sum / cnt if hill else 0.0)
		ys_all.append(ys)
	# where lanes meet, the joining lane takes the height of the lane it joins
	if hill:
		for li in plots.lines.size():
			var pts: PackedVector2Array = plots.lines[li].pts
			if plots.lines[li].closed or pts.size() < 8:
				continue
			for at_end in [false, true]:
				var e := pts[pts.size() - 1] if at_end else pts[0]
				var best := -1
				var bi := 0
				var bd := 1.6
				for lj in plots.lines.size():
					if lj == li:
						continue
					var q: PackedVector2Array = plots.lines[lj].pts
					for k in q.size():
						if q[k].distance_to(e) < bd:
							bd = q[k].distance_to(e)
							best = lj
							bi = k
				if best < 0:
					continue
				var want: float = ys_all[best][bi]
				var ys: PackedFloat32Array = ys_all[li]
				var n := ys.size()
				var blend := mini(12, n - 1)                 # eased in over 6 m
				for k in blend + 1:
					var idx := (n - 1 - k) if at_end else k
					var f := 1.0 - float(k) / blend
					f = f * f * (3.0 - 2.0 * f)
					ys[idx] = lerpf(ys[idx], want, f)
				ys_all[li] = ys
	return _led_to_ramps(ys_all, feet_, {})


## R2 (try 2): a lane that ends at a ramp's foot comes up to it, not the ramp to the lane. The heights with that; `tilts` gets how such a lane lies aslant.
func _led_to_ramps(ys_all: Array, feet_: Array, tilts: Dictionary, lines := plots.lines) -> Array:
	if not hill or feet_.is_empty():
		return ys_all
	var hw := plots.half_w
	ys_all = ys_all.duplicate()
	for li in lines.size():
		var pts: PackedVector2Array = lines[li].pts
		if lines[li].closed or pts.size() < 3:
			continue
		for at_end in [false, true]:
			var e := pts[pts.size() - 1] if at_end else pts[0]
			for F in feet_:
				if e.distance_to(F[0]) > float(Ramps.cfg.open.led):
					continue
				var ys: PackedFloat32Array = (ys_all[li] as PackedFloat32Array).duplicate()
				var n := ys.size()
				var own := ys.duplicate()
				var y := float(F[2])
				var most := float(Ramps.cfg.open.led_grade)
				for k in n:                                            # from the foot on no steeper than a cart takes (or than it is by itself), until it is back at its own height
					var idx := (n - 1 - k) if at_end else k
					if k > 0:
						var was := idx + 1 if at_end else idx - 1
						var d := pts[idx].distance_to(pts[was])
						var by := absf(own[idx] - own[was])
						by = most * d if by <= most * d else by + float(Ramps.cfg.open.led_more) * d
						y = clampf(own[idx], y - by, y + by)
					ys[idx] = y
					if k > 0 and is_equal_approx(y, own[idx]):
						break
				for turn in 2:                                         # (rounded off where it comes back to it)
					var sharp := ys.duplicate()
					for i in range(1, n - 1):
						ys[i] = sharp[i - 1] * 0.25 + sharp[i] * 0.5 + sharp[i + 1] * 0.25 if absf(sharp[i] - own[i]) + absf(sharp[i - 1] - own[i - 1]) + absf(sharp[i + 1] - own[i + 1]) > 0.001 else sharp[i]
				ys_all[li] = ys
				var tilt: PackedFloat32Array = tilts.get(li, PackedFloat32Array())
				tilt.resize(n)
				for i in n:                                            # lower than its uphill edge wants it, it lies aslant with the ground, as the ramp's foot does; else the ground covers half of it
					var a := height_raw(pts[i].x + lines[li].nrm[i].x * hw, pts[i].y + lines[li].nrm[i].y * hw)
					var b := height_raw(pts[i].x - lines[li].nrm[i].x * hw, pts[i].y - lines[li].nrm[i].y * hw)
					var down := own[i] - ys[i]
					if down > 0.01 and not _on_pad(pts[i]):
						var slant := float(Ramps.cfg.open.tilt)
						tilt[i] = clampf((a - b) / (2.0 * hw), -slant, slant) * clampf(down / maxf(0.05, absf(a - b) * 0.5), 0.0, 1.0)
				tilts[li] = tilt
	return ys_all


## The lane surface height near a spot (the ground height if no lane is near).
func lane_y_at(p: Vector2) -> float:
	if not hill:
		return 0.0
	var ns := plots.nearest_sample(p)
	if ns[0] < 0 or ns[0] >= lane_ys.size():
		return height(p.x, p.y)
	return lane_ys[ns[0]][ns[1]]


## N9 (27 Dec 2026): the height at one end of a house's front. li = its own lane, or -1; p = before its wall there, out = the way its front looks.
## old = by the lanes' heights from before KA3 (_floor_today says for which houses).
func _door_y(li: int, p: Vector2, out: Vector2, old := false) -> float:
	var all := lane_ys_floor if old else lane_ys
	var own := []
	if li >= 0 and li < all.size():
		var pts: PackedVector2Array = plots.lines[li].pts
		var best := -1
		for k in pts.size():
			if best < 0 or pts[k].distance_squared_to(p) < pts[best].distance_squared_to(p):
				best = k
		if best >= 0 and not Terraces.wall_between(p, pts[best]):  # (LEVELS: a road beyond a terrace's wall is not before the door)
			own = [pts[best], all[li][best]]
	var near := []
	var ns := plots.nearest_sample(p)
	if ns[0] >= 0 and ns[0] < all.size() and not Terraces.wall_between(p, plots.lines[ns[0]].pts[ns[1]]):
		near = [plots.lines[ns[0]].pts[ns[1]], all[ns[0]][ns[1]]]
	return HouseFloor.at_door(p, out, own, near, height(p.x, p.y))


func walk_y(p: Vector2) -> float:
	return maxf(stand_height(p), breakwalls().y_at(p)) if hill else 0.0


## The height of what lies there without the quays' ways and the harbour: the ground, a piazza's paving, a lane.
func paved_y(p: Vector2, lanes := true) -> float:
	var y := _ground_y(p)
	var ap := apron_y(p)                                       # KA7: the piazza's paving goes on up to the house
	if is_finite(ap):
		return ap + 0.05
	for P in Levelling.pads:                                   # (a piazza's paving is drawn 5 cm over its level, as the lanes' is)
		if y == float(P.y) and not P.has("cut") and (P.at as Vector2).distance_squared_to(p) <= float(P.r) * float(P.r):
			y += 0.05
			break
	if not lanes:                                              # (R2: where the caller has looked at them already)
		return y
	var ns := plots.nearest_sample(p)
	if ns[0] >= 0 and ns[0] < lane_ys.size() and ns[2] < plots.half_w + 0.2:
		y = maxf(y, _on_lane_y(ns[0], ns[1], p))
	return y


## The same without the breakwalls, whose slopes are worked out from it.
func stand_height(p: Vector2) -> float:
	walk_steps = false
	if not hill:
		return 0.0
	var y := quays().steps_y(p, paved_y(p))
	if Engine.get_process_frames() != _walk_frame or services.size() != _walk_n:
		_walk_look()
	for W in _walk_ramps:                                      # R2: on one its own height (a lane may lie under it), behind its head no lower than that
		if (W[0] as Rect2).has_point(p):                           # (try 3: a plain box first, so that everybody else is asked one short question)
			var r: Dictionary = W[1]
			var up := Ramps.y_at(r, p)
			y = up if up > y or up > -INF and Ramps.on(r, p) else y
	for F in _walk_flights:
		var on := p - (F[0] as Vector2)
		var d := on.dot(F[1])
		if d > -0.1 and d < float(F[2]) and absf(on.dot((F[1] as Vector2).orthogonal())) < float(F[3]):
			walk_steps = true
			y = maxf(y, float(F[4]) - (floorf(maxf(0.0, d) / float(F[5])) + 1.0) * float(F[6]))
	for R in _walk_rounds:                                     # ST3: on a spiral the highest step there; who walks on it keeps to his turn (walk_heights)
		if (R[0] as Rect2).has_point(p):
			var up := StairRound.height(R[1], p, NAN, func(_q): return y)
			if not is_nan(up):
				walk_steps = true
				y = maxf(y, up)
	for s in _walk_docks:
		if (s.at as Vector2).distance_squared_to(p) > (1600.0 if str(s.kind) == "slipway" else pow(float(s._line.len) + 4.0, 2.0)):
			continue
		var d: Vector2 = s.get("dir", Vector2(1, 0))
		var out := (p - (s.at as Vector2)).dot(d)
		var side := absf((p - (s.at as Vector2)).dot(Vector2(-d.y, d.x)))
		var deck := float(harbour_cfg().deck_above_water)
		if str(s.kind) == "slipway":
			var SL: Dictionary = harbour_cfg().slipway
			if ramp_joins_on():                                    # W2: on its landing and the way behind it, which may bend
				if not (BoatRamp.on() and out > 0.0 and side < BoatRamp.half()):   # (Y6: the slope begins right at the ramp's top)
					y = maxf(y, _ramp_way_y(s, p))
				if out < 0.0:
					continue
			if out > -float(SL.get("landing_max", 8.0)) - 3.0 and out < 7.0 and side < float(SL.get("landing_half", 2.5)):
				var back := -out - float(SL.get("landing_max", 8.0))
				y = maxf(y, deck - 0.03 - maxf(0.0, out) * tan(deg_to_rad(16.7)) - maxf(0.0, back) * float(SL.get("step_rise", 0.2)) / float(SL.get("step_tread", 0.35)))
		else:                                                  # P1: on its planks, and not beside or beyond them
			y = maxf(y, FootWays.deck_y(s._line, p))
	return y


## G1: the height of a lane's paving at a spot beside its point i, as _draw_lanes lays it: sloping, or in level treads where it is steps.
func _on_lane_y(li: int, i: int, p: Vector2) -> float:
	var L: Dictionary = plots.lines[li]
	var ys: PackedFloat32Array = lane_ys[li]
	var pts: PackedVector2Array = L.pts
	if i > 0 and (i + 1 >= pts.size() or (p - pts[i]).dot(pts[i + 1] - pts[i]) < 0.0):
		i -= 1
	if i + 1 >= pts.size():
		return ys[i] + 0.05
	var aside := 0.0
	if not lane_tilt.is_empty() and lane_tilt.has(li):        # R2: aslant, where it comes up to a ramp's foot
		aside = clampf((p - pts[i]).dot(L.nrm[i]), -plots.half_w, plots.half_w) * float(lane_tilt[li][i])
	var way := pts[i + 1] - pts[i]
	var long := maxf(way.length(), 0.01)
	var t := clampf((p - pts[i]).dot(way) / (long * long), 0.0, 1.0)
	var up := ys[i + 1] - ys[i]
	if absf(up) / long > STEP_GRADE and not bool(L.get("cart", false)) and not ramps().is_ramp(li, i):
		walk_steps = true
		var n := maxi(1, ceili(absf(up) / float(LaneStone.cfg.stairs.rise))) if StoneRun.on("stone") else 1
		t = (minf(floorf(t * n), n - 1) + 0.5) / n
	return ys[i] + up * t + aside + 0.05


## G1: what walk_y looks through, gathered once a frame (it is asked for thousands of spots at a time): the piazzas' flights of steps
## [[the top, the way down, how long, half its width, the paving's height, a tread, a rise], ...], and the docks, piers and boat ramps.
var _walk_flights := []
var _walk_docks := []
var _walk_rounds := []                      # ST3: [[the box round it, a spiral of his ("round")], ...]
const StairRound := preload("res://scripts/stair_round.gd")
var _walk_ramps := []                       # R2: the ramps from piazzas to open ground: [[the box round all it says a height for, the ramp], ...]
var _walk_frame := -1                       # the frame they were gathered in, and how many things stood then
var _walk_n := -1


func _walk_look() -> void:
	_walk_frame = Engine.get_process_frames()
	if old_town() and _walk_n == services.size():
		return
	_walk_n = services.size()
	_walk_flights = []
	_walk_docks = services.filter(func(s): return str(s.kind) in ["dock", "pier", "slipway"]).map(func(s):
		return s if str(s.kind) == "slipway" else {"kind": s.kind, "at": s.at, "dir": s.get("dir", Vector2(1, 0)), "_line": Piers.line_of(s, dock_length() - Piers.head())})
	_walk_ramps = ramps().on_ground().map(func(r): return [Ramps.box(r), r])
	var C: Dictionary = Levelling.cfg
	ramp_joins()                                               # O15: once for all piazzas
	_joins_asked = ramp_joins_on() and hill
	for s in services:
		if s.has("pad_y"):
			for st in pad_stairs(s):
				_walk_flights.append([st[2], st[3], int(st[4]) * float(C.step_tread), float(C.step_width) * 0.5, float(s.pad_y) + 0.05, float(C.step_tread), float(C.step_rise)])
	_joins_asked = false
	_walk_flights.append_array(stairs().walked())               # N5
	_walk_rounds = stairs().rounds()                            # ST3
	_walk_flights.append_array(gaps().walked())                 # N14, N15
	for at in _stands_at:                                      # N26
		var fl := Stands.flight(_stands_at[at])
		if not fl.is_empty():
			_walk_flights.append(fl)


## G1: the heights along somebody's way (`cum` = how far along each point is), for Movers.where: {"ys": one for each point, "treads":
## [how far along, height], with more points where there are steps, or []}. A curb is taken over a stride, not in a jump.
func walk_heights(path: PackedVector2Array, cum: PackedFloat32Array) -> Dictionary:
	Movers.ready()
	var every := float(Movers.cfg.tread_every)               # on steps: about half a tread
	var ys := PackedFloat32Array()
	var on := PackedByteArray()
	var any := false
	var held := quays().hold()                                # (V3)
	var ground_round = gaps().round
	var last := [NAN]                                         # (ST3: on a spiral he stays on his turn, though another lies over or under it)
	var step := func(q: Vector2) -> float:                     # X2: with the steps at the houses' doors
		var y: float = ground_round.y_at(q, walk_y(q))                  # (FS1)
		for R in _walk_rounds:
			if (R[0] as Rect2).has_point(q):
				var on_it := StairRound.height(R[1], q, last[0], func(p): return _pave_y(p) + 0.05)
				if not is_nan(on_it):
					y = on_it
		last[0] = y
		var up := door_steps.height(q)
		if up > y:
			walk_steps = true
			return up
		return y
	if hill and (Engine.get_process_frames() != _walk_frame or services.size() != _walk_n):
		_walk_look()
	# FPS2: most ways share their lanes with others, and most of the time went into asking the same spots again: what a spot answered is kept for as long as nothing there has changed (_spots_now)
	var keep: bool = Movers.cfg.get("keep_spots", true) and not (not _walk_rounds.is_empty() and _walk_rounds.any(func(R): return path_box(path).intersects(R[0])))      # (on a spiral it hangs on where he comes from)
	var kept := _spots_now() if keep else {}
	var ask := func(q: Vector2) -> float:
		var was = kept.get(q)
		if was != null:
			walk_steps = (was as Vector2).y > 0.0
			return (was as Vector2).x
		var y: float = step.call(q)
		kept[q] = Vector2(y, 1.0 if walk_steps else 0.0)
		return y
	if not keep:
		ask = step
	for q in path:
		ys.append(ask.call(q))
		on.append(1 if walk_steps else 0)
		any = any or walk_steps
	var out := {"ys": _strides(ys), "treads": []}
	if not any:
		quays().hold(held)
		return out
	var at := PackedFloat32Array()
	var hs := PackedFloat32Array()
	for i in path.size():
		last[0] = ys[i]
		at.append(cum[i])
		hs.append(ys[i])
		if i + 1 < path.size() and (on[i] == 1 or on[i + 1] == 1):
			var n := ceili((cum[i + 1] - cum[i]) / every)
			for k in range(1, n):
				at.append(lerpf(cum[i], cum[i + 1], float(k) / n))
				hs.append(ask.call(path[i].lerp(path[i + 1], float(k) / n)))
	out.treads = [at, _strides(hs)]
	quays().hold(held)
	return out


var _spots := {}                           # FPS2: a spot on somebody's way -> (its height with the steps there, is he on steps there?)
var _spots_for := 0
var _spots_frame := -1
var _spots_no := -1
var _spots_n := -1
var _spots_lanes := []


## The spots asked for already, or none, when the lanes, the ground, the steps at the doors or anything else he can stand on is another one than it was. Looked at once in a picture, and again when the town is worked out anew in the middle of one.
func _spots_now() -> Dictionary:
	if _spots_frame != Engine.get_process_frames() or _spots_no != _f2_no or not is_same(_spots_lanes, lane_ys) or _spots_n != services.size():
		_spots_frame = Engine.get_process_frames()
		_spots_no = _f2_no
		_spots_lanes = lane_ys
		_spots_n = services.size()
		var now := hash([_walk_marks(), lane_ys, lane_tilt, _walk_flights, _walk_docks.size(), _walk_ramps, door_steps.list, gaps().round.stands(), quays().standing().size()])
		if now != _spots_for or _spots.size() > 60000:
			_spots_for = now
			_spots = {}
	return _spots


## For the picture check (_f2_check): is a spot kept from before the last change that would be answered otherwise now? Then new ways are asked, so that there is something to look at after the next change.
func spots_stale() -> Array:
	var out := []
	_spots_frame = -1
	var had := _spots
	if is_same(_spots_now(), had):
		var held := quays().hold()
		Movers.cfg["keep_spots"] = false
		for q: Vector2 in had:
			var now: float = walk_heights(PackedVector2Array([q]), PackedFloat32Array([0.0])).ys[0]
			if absf(now - had[q].x) > 0.0001:
				out.append("the height of a way at %d, %d is kept, but was %.3f and is %.3f" % [roundi(q.x), roundi(q.y), had[q].x, now])
		Movers.cfg.erase("keep_spots")
		quays().hold(held)
	spots_looked += had.size()
	for li in plots.lines.size():
		var pts: PackedVector2Array = plots.lines[li].pts
		var cum := PackedFloat32Array([0.0])
		for i in range(1, pts.size()):
			cum.append(cum[i - 1] + pts[i].distance_to(pts[i - 1]))
		walk_heights(pts, cum)
	return out


var spots_looked := 0


static func path_box(path: PackedVector2Array) -> Rect2:
	var r := Rect2(path[0], Vector2.ZERO) if not path.is_empty() else Rect2()
	for q in path:
		r = r.expand(q)
	return r


static func _strides(ys: PackedFloat32Array) -> PackedFloat32Array:
	var even := ys.duplicate()
	for i in range(1, ys.size() - 1):
		even[i] = (ys[i - 1] + 2.0 * ys[i] + ys[i + 1]) * 0.25
	return even


## The paving height at a spot: lane level beside a lane, the ground elsewhere.
func _pave_y(p: Vector2) -> float:
	if not hill:
		return 0.0
	var ap := apron_y(p)                                       # (KA7)
	if is_finite(ap):
		return ap
	var ns := plots.nearest_sample(p)
	if ns[0] >= 0 and ns[0] < lane_ys.size() and ns[2] < 4.5:
		return maxf(lane_ys[ns[0]][ns[1]], height(p.x, p.y))
	return height(p.x, p.y)


## What lies before a house's front today, at the two ends of it: [the spot at its a end, the height there, the spot at its b end, the height there].
func _front_ends(h: Dictionary, old := false) -> Array:
	var a: Vector2 = h.a
	var b: Vector2 = h.b
	var w := a.distance_to(b)
	var d_in := minf(1.45, w * 0.5)
	var dir := (b - a) / maxf(w, 0.01)
	var li: int = h.get("path", -1)
	var pa := a + dir * d_in - (h.back as Vector2) * 0.5
	var pb := b - dir * d_in - (h.back as Vector2) * 0.5
	return [pa, _door_y(li, pa, -(h.back as Vector2), old), pb, _door_y(li, pb, -(h.back as Vector2), old)]   # N9: never a lane behind it


## The floor a house would be given today (what HouseFloor.GIVES names).
## KA3: a house approved before the lanes got their new heights, whose floor was never written down, gets it by the old sum, once: so nothing that stands moves.
func _floor_today(h: Dictionary) -> Dictionary:
	var F: Dictionary = Play.fixed.get(str(h.get("pid", h.get("of_pid", ""))), {})
	var e := _front_ends(h, not F.is_empty() and not F.has("floor") and not F.has("by_lane"))
	var ya: float = e[1]
	var yb: float = e[3]
	var out := {"floor_y": maxf(ya, yb), "front_rise": absf(ya - yb), "door_at": ""}
	if absf(ya - yb) > 0.15 and h.kind != "wedge":
		# which end is "first" for the kit: the left end as seen from the lane
		var ax := Vector2(cos(h.yaw), -sin(h.yaw))
		var a_is_left: bool = ((h.a as Vector2) - (h.m as Vector2)).dot(ax) < 0.0
		var a_up := ya > yb
		out.door_at = "first" if a_up == a_is_left else "last"
	return out


## N9: just before the piazza s goes up by `by` metres (or down): what each approved house's floor is worked out from today, so that _floors() can tell what went up or down
## with the piazza from what stayed. "step" = how far the paving before its door goes, for a house whose whole front stands on it. A plot with no house on it has no floor to keep.
var _floors_were := {}                     # a stored plot's name -> {"floor_y", "front_rise", "door_at", "step"}


func _floors_before(s: Dictionary, by: float) -> Dictionary:
	var out := {}
	var on := func(p: Vector2) -> bool: return Towns.on_piazza(s.at, p, float(Levelling.cfg.margin) + 0.05) and absf(height(p.x, p.y) - float(s.pad_y)) < 0.001
	for h in plots.houses:
		if h.kind == "annex" or not h.has("pid") or not Play.fixed.has(str(h.pid)):
			continue
		var e := _front_ends(h)
		var t := _floor_today(h)
		t["step"] = by if on.call(e[0]) and on.call(e[2]) else 0.0
		out[str(h.pid)] = t
	for pid in Play.fixed:
		if not out.has(str(pid)):
			Play.fixed[pid].erase("floor")
	return out


## Each house's floor height, and which end of its front the door goes (the uphill end).
func _floors() -> void:
	fronts_changed()                                          # (KA7)
	for h in plots.houses:
		h["floor_y"] = 0.0
		h["door_at"] = ""
		h["low_y"] = 0.0
	if not hill:
		return
	for h in plots.houses:
		h.merge(_floor_today(h), true)
		if h.has("pid") and Play.fixed.has(str(h.pid)):          # N9: an approved house keeps the floor it was given
			var own: Dictionary = Play.fixed[str(h.pid)]
			if _floors_were.has(str(h.pid)) and own.has("floor"):   # (but goes up or down with its piazza)
				own["floor"] = HouseFloor.follow(own.floor, _floors_were[str(h.pid)], h)
				_floors_were.erase(str(h.pid))
			own["floor"] = HouseFloor.settle(own.get("floor", {}), h, int(Play.homes.get(house_id(h), 0)) > 0)
			if Terraces.some and not own.floor.has("seen"):         # LEVELS: once, for one that sank into a terrace in an older version
				var e := _front_ends(h)
				if HouseFloor.sunk(own.floor, float(h.floor_y), Terraces.ground(e[0].x, e[0].y), float(Terraces.cfg.levels.step)):
					own["floor"] = HouseFloor.settle({}, h)
				own.floor["seen"] = 1
			h.merge(own.floor.gives, true)
	for h in plots.houses:
		if h.has("cottage"):                                    # v1.217: its yard is level, at a height of its own
			h.floor_y = float(h.cot_y)
			h.door_at = ""
			h["front_rise"] = 0.0
		if h.kind == "annex" and h.has("owner"):
			h.floor_y = plots.houses[h.owner].floor_y           # an added piece shares its house's floor
			h.door_at = ""
		var low := 1e9
		for q in h.poly:
			low = minf(low, height(q.x, q.y))
		h.low_y = minf(low, height(h.c.x, h.c.y))


## The height of the ground at a spot.
func _ground_y(p: Vector2) -> float:
	return height(p.x, p.y)


## S2: is this spot on a levelled piazza?
func _on_pad(p: Vector2) -> bool:
	return is_finite(_pad_at(p))


## S2: the height of the levelled piazza this spot is on, or INF.
func _pad_at(p: Vector2) -> float:
	for s in services:
		if s.has("pad_y") and (s.at as Vector2).distance_squared_to(p) < 1600.0 and Towns.on_piazza(s.at, p):
			return float(s.pad_y)
	return INF
