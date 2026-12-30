class_name FootWays
extends RefCounted
## P1 (24 Dec 2026): on foot from the boat. Piers and docks as ways of the walking map (plot_field.gd, _hh_lanes), and the one rule that nobody
## wades: dry() says whether somebody can go straight from one spot to another, round() finds the way round the water where not.
## Also where a crew steps out of its boat, for every kind of place a boat can lie (step_out). Rules only, no drawing. Numbers: data/foot_ways.json.
## dry(), round(), clear(), beside() and steepest() are asked by many threads at once (Households._ask_ahead), so they write nothing: what stands is gathered before, by look().

static var cfg := {}
var f: PlotField
var no_way := {}                            # "from>to" -> words: trips with no dry way at all; they go on as before, through the water
var _decks := []                            # dry places over the water: [[a box round it, its outline], ...]
var _sides := []                            # what nobody steps over: [[a box round it, [[a, b], ...], its line or {}], ...]: decks' sides, dockhouses
var _lines := []                            # every dock and pier as a line (Piers.line_of)
var _rounds := {}                           # ways round found already (round), for what stands now; many threads write here, hence the lock
var _lock := Mutex.new()
var _joints := PackedVector2Array()         # where dockhouses stand against a deck
var _seen := 0                              # what those were gathered for
var _boxes := []                            # those lines, and ramps, for narrow(), and what they were made for
var _boxes_for := 0
var _kept := {}                             # a pier's foot -> [what its way was worked out for, its way]
var _for := 0                               # what lanes() was last worked out for, and what it gave
var _lanes := []
var _gaps := []
var _solid := []                            # houses and buildings near the sea: [[a box round it, its outline], ...] (walls)
var solid_key := 0                          # what those are known by: part of what the walking map is known by (PlotField.walk_facts)
var _shore := {}                            # where a crew comes ashore from a buoy, for what stands now


func _init(field: PlotField) -> void:
	f = field
	ready()


## A new game: nothing of the old town's harbour is kept (new_game.gd). The object stays: Households and Movers ask it.
func forget() -> void:
	no_way = {}
	_decks = []
	_sides = []
	_lines = []
	_boxes = []
	_boxes_for = 0
	_rounds = {}
	_led = {}
	led = Rect2()
	_arounds = {}
	_done = [{}, {}]
	_bits = {}
	_heights = {}
	_heights_for = 0
	_hit_bits = PackedInt32Array()
	_stand_ys = {}
	_places = {}
	_places_for = 0
	_climbed = false
	_squares = {}
	_blocks = []
	_bins = {}
	_bins_no = {}
	_blocks_key = 0
	_around_for = 0
	_joints = PackedVector2Array()
	_seen = 0
	_kept = {}
	_for = 0
	_lanes = []
	_gaps = []
	_shore = {}
	_solid = []
	solid_key = 0


## LD1: what the houses and buildings that stand are known by (KeptWays).
func blocks_key() -> int:
	return _blocks_key


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/foot_ways.json"))


# ------------------------------------------------------------------ what stands

func _docks() -> Array:
	return f.services.filter(func(s): return str(s.kind) in ["dock", "pier"] and not s.has("site"))


static func _box(poly: PackedVector2Array, by := 0.0) -> Rect2:
	var b := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		b = b.expand(q)
	return b.grow(by)


## Gather the decks, quays, breakwalls, ramps and dockhouses. Called before the walking map is made or asked anything.
func look() -> void:
	var sig := []
	for s in f.services:
		if str(s.kind) in ["dock", "pier", "quay", "breakwall", "slipway", "dockhouse"]:
			sig.append([s.kind, s.at, s.get("dir", 0), s.get("n", 0), s.get("level", 0), s.has("site"), s.get("poly", 0), s.get("pts", 0)])
	var key := hash(sig)
	if key == _seen:
		return
	_seen = key
	_shore = {}
	_rounds = {}
	_decks = []
	_sides = []
	_lines = []
	_joints = PackedVector2Array()
	_look_up()
	for s in _docks():
		_lines.append(Piers.line_of(s, PlotField.dock_length() - Piers.head()))
	var add := func(q: Array, by: float) -> void:
		_decks.append([_box(PackedVector2Array(q), 0.1), PackedVector2Array(q), by])
	for L in _lines:
		for q in Piers.shapes(L, 0.1):
			add.call(q, 0.0)
		var w: Array = Piers.shapes(L)[0]
		if L.has("lip"):                                         # BW1: one from a breakwall has no sides where it still lies on the wall
			w[0] += (L.dir as Vector2) * float(L.lip)
			w[1] += (L.dir as Vector2) * float(L.lip)
		var h: Array = Piers.shapes(L)[1]
		_sides.append([_box(PackedVector2Array(w + h), 0.1), [[w[0], w[3]], [w[1], w[2]], [h[0], w[3]], [w[2], h[1]], [h[0], h[3]], [h[1], h[2]], [h[2], h[3]]], L])
	for s in f.services:
		if s.has("site"):
			continue
		match str(s.kind):
			"quay":
				if s.has("poly"):
					for q in Quay.parts(s.poly, 0.15):
						add.call(q, 0.0)
			"breakwall":
				if s.has("pts"):
					for q in Breakwall.shapes(s.pts, 0.1):
						add.call(q, 0.0)
			"slipway":                                         # a ramp, as far as it is out of the water (or a little under it)
				var d: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
				var long := (float(PlotField.harbour_cfg().deck_above_water) + float(cfg.deepest)) / tan(deg_to_rad(16.7)) - 0.1
				var p := d.orthogonal() * 1.75
				var back := maxf(3.0, f.ramp_out(s.at, d) + 0.5)       # (KA5: its flat part stands over the water)
				add.call([(s.at as Vector2) - d * back - p, (s.at as Vector2) - d * back + p, (s.at as Vector2) + d * long + p, (s.at as Vector2) + d * long - p], 0.0)
			"dockhouse":
				_joints.append(s.at)
				var r := PackedVector2Array(PlotField.dockhouse_rect(s, 0.0, 0.1))
				_sides.append([_box(r, 0.1), [[r[0], r[1]], [r[1], r[2]], [r[2], r[3]], [r[3], r[0]]], {}])


## Gather the houses and buildings near the sea: where the straight way is not dry, the way that takes its place goes through none of them.
func look_walls() -> void:
	if PlotField.land != "island":
		return
	var near := float(cfg.walls.coast)
	var list := []
	for s in f.services:                                       # (a dockhouse is one of _sides already)
		if str(s.kind) == "dockhouse" and not s.has("site"):
			list.append(PackedVector2Array(PlotField.service_shape(s)))
	var skip := list.size()
	for b in f.ground_blocks(Vector2.ZERO, INF):
		var p := PackedVector2Array(b)
		if Island.coast(p[0].x, p[0].y) < near and list.find(p) < 0:
			list.append(p)
	for p in f.gaps().solid():                                  # N14, N15: what stands on a filled gap
		if Island.coast(p[0].x, p[0].y) < near:
			list.append(p)
	list = list.slice(skip)
	for h in f.plots.houses:
		if Island.coast(h.poly[0].x, h.poly[0].y) < near and _stands(h):
			list.append(PackedVector2Array(h.poly))
	var key := hash(list)
	if key == solid_key:
		return
	solid_key = key
	_solid = list.map(func(p): return [_box(p, float(cfg.walls.keep)), p])
	_rounds = {}
	_shore = {}


func _stands(h: Dictionary) -> bool:
	return h.has("pid") or h.has("of_pid") or Play.is_approved(h) or int(Play.homes.get(f.house_id(h), 0)) > 0


## The houses and buildings in a box, without the ones somebody stands in at either end (they come out of their own door).
func _walls_in(box: Rect2, a: Vector2, b: Vector2) -> Array:
	return _solid.filter(func(S): return (S[0] as Rect2).intersects(box) and not Geometry2D.is_point_in_polygon(a, S[1]) and not Geometry2D.is_point_in_polygon(b, S[1]))


## Is a spot in one of these, or as near to its wall as nobody walks?
static func _in_walls(p: Vector2, walls: Array, keep: float) -> bool:
	for S in walls:
		if (S[0] as Rect2).has_point(p):
			if Geometry2D.is_point_in_polygon(p, S[1]):
				return true
			for i in S[1].size():
				if Geometry2D.get_closest_point_to_segment(p, S[1][i - 1], S[1][i]).distance_squared_to(p) < keep * keep:
					return true
	return false


## Can somebody go straight from a to b without going through a house or a building?
func clear(a: Vector2, b: Vector2) -> bool:
	var box := Rect2(a, Vector2.ZERO).expand(b)
	for S in _solid:
		if (S[0] as Rect2).intersects(box) and not Geometry2D.is_point_in_polygon(a, S[1]) and not Geometry2D.is_point_in_polygon(b, S[1]) \
				and not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), S[1]).is_empty():
			return false
	return true


# ------------------------------------------------------------------ dry feet (read only: many threads ask at once)

## For somebody who stands in the water itself (a store house built in it): the nearest spot that is dry enough to walk on from; else the spot itself.
func beside(p: Vector2) -> Vector2:
	if PlotField.land != "island" or depth(p) <= float(cfg.deepest):
		return p
	var r := 0.5
	while r <= float(cfg.round.wade):
		var n := ceili(TAU * r / 0.8)
		for k in n:
			var q := p + Vector2.from_angle(TAU * k / n) * r
			if depth(q) <= float(cfg.deepest) - 0.05 and not _in_walls(q, _walls_in(Rect2(q, Vector2.ZERO).grow(0.1), p, p), float(cfg.walls.keep)):
				return q
		r += 0.5
	return p


## The steepest a way over open ground gets, over as much of it as a cart's length feels (households.json cart_span), for what a cart can climb.
## (Asked by many threads at once too: height_afresh, never height.)
func steepest(way: PackedVector2Array) -> float:
	var ys := PackedFloat32Array()
	for i in way.size():
		if i > 0:
			var n := maxi(1, ceili(way[i].distance_to(way[i - 1])))
			for k in range(1, n):
				var q := way[i - 1].lerp(way[i], float(k) / n)
				ys.append(maxf(maxf(0.0, PlotField.height_afresh(q.x, q.y)), deck_at(q)))
		ys.append(maxf(maxf(0.0, PlotField.height_afresh(way[i].x, way[i].y)), deck_at(way[i])))
	var most := 0.0
	var span := int(Households.cfg.effort.get("cart_span", 4.0))
	for i in ys.size():
		var j := mini(i + span, ys.size() - 1)
		if j > i:
			most = maxf(most, absf(ys[j] - ys[i]) / span)
	return most


## How deep the water is under somebody at a spot (0 on land, on a deck, a quay, a breakwall or a ramp).
func depth(p: Vector2) -> float:
	var d := -PlotField.valley_height(p.x, p.y)
	if d <= 0.0 or _on_deck(p):
		return 0.0
	return d


func _on_deck(p: Vector2) -> bool:
	for D in _decks:
		if (D[0] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, D[1]):
			return true
	return false


## Can somebody go straight from a to b without wading, stepping over a deck's side or through a dockhouse? (They keep to one side of their way,
## so a deck's corner is passed with a little room.)
func dry(a: Vector2, b: Vector2) -> bool:
	if PlotField.land != "island":
		return true
	var mid := (a + b) * 0.5
	var half := a.distance_to(b) * 0.5
	if Island.coast(mid.x, mid.y) > half + 6.0:                # (the islands' own map of how far the coast is: nothing of this can be near)
		return true
	if _near_side(Rect2(a, Vector2.ZERO).expand(b).grow(float(cfg.beside) + 0.05)):
		var side := a.direction_to(b).orthogonal() * float(cfg.beside)
		if _over_side(a, b) or _over_side(a + side, b + side) or _over_side(a - side, b - side):
			return false
	var n := maxi(1, ceili(half * 2.0 / 0.8))
	var deepest := float(cfg.deepest)
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		if PlotField.valley_height(p.x, p.y) < -deepest and not _on_deck(p):
			return false
	return true


## The same for two squares side by side, told quickly where both lie on land.
func _next_dry(a: Vector2, ya: float, b: Vector2, yb: float) -> bool:
	if ya > 0.0 and yb > 0.0 and not _near_side(Rect2(a, Vector2.ZERO).expand(b).grow(float(cfg.beside) + 0.05)):
		return true
	return dry(a, b)


func _near_side(box: Rect2) -> bool:
	for S in _sides:
		if (S[0] as Rect2).intersects(box):
			return true
	return false


func _over_side(a: Vector2, b: Vector2) -> bool:
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(0.05)
	for S in _sides:
		if not (S[0] as Rect2).intersects(box):
			continue
		var L: Dictionary = S[2]
		for e in S[1]:
			var x = Geometry2D.segment_intersects_segment(a, b, e[0], e[1])
			if x == null:
				continue
			if not L.is_empty():
				if ((x as Vector2) - (L.at as Vector2)).dot(L.dir) < 0.3:   # on to it over its foot
					continue
				if _lines.any(func(o): return o != L and Piers.dist(o, x) < 0.3):   # from one deck to the next
					continue
				if _on_paving(x) or _at_joint(x):   # (or to where a dockhouse stands against it: goods go in and out there)
					continue
			return true
	return false


## The way over open ground between two places by the sea, where that is easier than by the lanes: a crew on the beach and a store house
## beside it, straight or round what stands between; so a crew goes up the ramp its boat lies on and not across the boat to some lane's end.
## way = the way by the lanes.
func shorter(a: Vector2, b: Vector2, way: PackedVector2Array) -> PackedVector2Array:
	var S: Dictionary = cfg.short
	var d := a.distance_to(b)
	if PlotField.land != "island" or d > float(S.most) or Island.coast(a.x, a.y) > float(S.coast) or Island.coast(b.x, b.y) > float(S.coast):
		return way
	var hh := f.households
	if not hh._banks.is_empty() and hh.up_bank(a, f.walk_y(a), b, f.walk_y(b)):      # (ST2: not up the bank beside the player's stairs)
		return way
	var by_lanes := maxf(Track.effort_of(way, heights(way)), Households.over(hh.tree_from(a, hh.y_of(a))[0], hh.own_hooks(hh.hooks(b, hh.y_of(b)), b)))   # (as they chose it: every metre off the lanes counts double there too)
	if d * float(cfg.round.metre) >= by_lanes or _on_deck(a) and not _on_ramp(a):
		return way
	var walls := _walls_in(Rect2(a, Vector2.ZERO).expand(b).grow(float(cfg.round.beyond)), a, b)
	for G: OpenGround in hh._grounds:                             # (a raised piazza has a wall: they go round it)
		if G.outline.size() > 2:
			walls.append([_box(G.outline, float(cfg.walls.keep)), G.outline])
	var keep := float(cfg.walls.keep)
	var blocked := func(p: Vector2) -> bool: return _in_walls(p, walls, keep) or f.plots.enclosed_at(p) or (_on_deck(p) and not _on_ramp(p))
	if blocked.call(a) or blocked.call(b):
		return way
	var r := over_ground(a, [[b, _ground(b), 0.0]], d + float(cfg.round.beyond), blocked)
	return r.pts if not r.is_empty() and float(r.effort) < by_lanes and _hit(r.pts).is_empty() else way


func _on_ramp(p: Vector2) -> bool:
	for s in f.services:
		if str(s.kind) == "slipway" and (s.at as Vector2).distance_to(p) < 7.0:
			return true
	return false


func _at_joint(x: Vector2) -> bool:
	for j in _joints:
		if j.distance_to(x) < 0.6:
			return true
	return false


func _on_paving(x: Vector2) -> bool:
	return f.quays().standing().any(func(q): return Quay.away(q.poly, x) < 0.3)


## K7 (26 Dec 2026): a way that leaves the lanes and goes straight up or down a wall of one of the player's terraces is led round it: from its far end over open
## ground to the place on the rest of the way that is least effort to get to. The flat is level with the hill at its two ends and at its back, so there is a way.
## (27 Dec: with a search of its own, _round_walls. The one for the shore looks at too little ground for a long wall, and in steps too long for a wall's low end.)
func round_terraces(way: PackedVector2Array) -> PackedVector2Array:
	return _round_them.call(way, Callable())                  # (nothing to wait for: found at once)


## A way as the lanes give it (`cart`: a cart's), led round terraces, salt pans and houses. It is kept by what the lanes gave, until a lane, a building or the ground near it changes: after every change
## all ways were looked at again, and more than half of that went into those where nothing had changed (28 Dec 2026: 0.7 of 1.3 s in the test town). `led` as after round_houses.
func led_round(way: PackedVector2Array, cart := false) -> PackedVector2Array:
	var had: Dictionary = _done[int(cart)]
	if not had.has(way):
		_climbed = false
		var w := way if cart else round_terraces(way)
		var wide := _climbed
		var p := round_pans(w)
		_keep_done(way, cart, round_houses(p), wide or p != w)
	led = had[way][1]
	return had[way][0]


## `wide`: it was led round a terrace or a salt pan, for which far more ground was looked at than it goes over: any change anywhere drops it.
func _keep_done(way: PackedVector2Array, cart: bool, w: PackedVector2Array, wide: bool) -> void:
	var had: Dictionary = _done[int(cart)]
	if had.size() > 4000:
		had.clear()
	had[way] = [w, led, wide]


var _climbed := false                                          # the last _round_them found a terrace's wall in its way
var _done := [{}, {}]                                           # on foot, and for a cart: the way as the lanes gave it -> [as it is gone, `led`, wide]. New ones whenever some are dropped (led_ahead)
var _places := {}                                               # what those ways hang on: the hash of a lane, a building, levelled ground -> the box round it
var _places_for := 0                                            # and what all of them hang on together

## What has come, gone or changed since the last time: the ways near it are not known any more.
func _look_done() -> void:
	var all := hash([Terraces.mark(), f.plots.half_w, f.stairs().gaps() if Terraces.some else [], _seen, SaltPans.list.map(func(s) -> Vector2: return s.at), cfg])
	var now := {}
	for i in f.plots.lines.size():
		var pts := PackedVector2Array(f.plots.lines[i].pts)
		if not pts.is_empty():
			now[hash([pts, f.plots.paths[i].closed, f.lane_ys[i] if i < f.lane_ys.size() else null])] = _box(pts, 3.0)
	for P in f.pads_still() + Levelling.stands:
		now[hash(P)] = Rect2(P.at, Vector2.ZERO).grow(float(P.r) + 1.5)
	for S in _blocks + _solid:
		now[hash(S)] = (S[0] as Rect2).grow(1.5)
	if all != _places_for:
		_done = [{}, {}]
		_bits = {}
		_stand_ys = {}
	else:
		var other := []
		for k in now:
			if not _places.has(k):
				other.append(now[k])
		for k in _places:
			if not now.has(k):
				other.append(_places[k])
		if not other.is_empty():
			_bits = {}
			_stand_ys = {}
			_done = [_done[0].duplicate(), _done[1].duplicate()]
			for had: Dictionary in _done:
				for way in had.keys():
					if had[way][2]:
						had.erase(way)
						continue
					var box := _box(way).merge(_box(had[way][0]))
					if (had[way][1] as Rect2).has_area():
						box = box.merge(had[way][1])
					if other.any(func(b: Rect2) -> bool: return b.intersects(box)):
						had.erase(way)
	_places = now
	_places_for = all


## The same search a little at a time, for who has the time: afterwards led_round has it at once. `breathe` is asked now and then: it waits for the next picture
## when this one's time is up, and says true when the work is not wanted any more. (One long way round a grown town's terraces took 0.3 to 0.4 s in the cloud.)
func led_ahead(way: PackedVector2Array, cart: bool, breathe: Callable) -> void:
	if (_done[int(cart)] as Dictionary).has(way):
		return
	var known: Dictionary = _done[int(cart)]
	var over := [false]
	var wait := func() -> bool:
		over[0] = over[0] or await breathe.call()
		return over[0]
	_climbed = false
	var w: PackedVector2Array = way if cart else await _round_them(way, wait)
	if over[0]:
		return
	var wide := _climbed
	var p := round_pans(w)
	wide = wide or p != w
	w = await _round_houses(p, wait)
	if not over[0] and is_same(known, _done[int(cart)]):   # (nothing has changed meanwhile that a way hangs on)
		_keep_done(way, cart, w, wide)


## Is that search done?
func is_led(way: PackedVector2Array, cart: bool) -> bool:
	return (_done[int(cart)] as Dictionary).has(way)


func _round_them(way: PackedVector2Array, breathe: Callable) -> PackedVector2Array:
	if not Terraces.some or way.size() < 2:
		return way
	var from := -1                                             # the last point before the first wall, the first after the last one
	var to := -1
	for i in way.size() - 1:
		if _bit(way[i], way[i + 1])[0]:
			from = i if from < 0 else from
			to = i + 1
	if from < 0:
		_climbed = false
		return way
	_climbed = true
	if from == 0 and to < way.size() - 1:                      # it begins on the terrace: the same the other way round
		var back := way.duplicate()
		back.reverse()
		back = await _round_them(back, breathe)
		_climbed = true
		back.reverse()
		return back
	var ends := []                                             # where the way may be left: [spot, height, metres gone so far, the last point of the way before it]
	var gone := 0.0
	for i in from + 1:
		var n := maxi(1, ceili(way[i - 1].distance_to(way[i]) / 2.0)) if i > 0 else 1
		for k in range(1, n + 1):
			var p := way[i - 1].lerp(way[i], float(k) / n) if i > 0 else way[0]
			ends.append([p, maxf(f.lane_y_at(p), _ground(p)) if f.plots.lane_dist(p) < 1.0 else _ground(p), gone + (way[i - 1].distance_to(p) if i > 0 else 0.0), i - 1])
		gone += way[i - 1].distance_to(way[i]) if i > 0 else 0.0
		if breathe.is_valid() and await breathe.call():         # (tool stops: getting ready takes a while too)
			return way
	_climbed = true
	var T: Dictionary = cfg.terraces
	var box := _walls_round(Rect2(way[to], Vector2.ZERO).expand(way[from])).grow(float(T.beyond))
	ends = ends.filter(func(e): return box.has_point(e[0]))
	var solid := _walls_in(box, way[0], way[to])
	for h in f.plots.houses:                                    # (those by the sea are in the list already)
		var poly := PackedVector2Array(h.poly)
		if box.has_point(poly[0]) and _stands(h) and not solid.any(func(S): return S[1] == poly) and not Geometry2D.is_point_in_polygon(way[to], poly) and not Geometry2D.is_point_in_polygon(way[0], poly):
			solid.append([_box(poly, float(cfg.walls.keep)), poly])
	var key := hash([way, Terraces.mark(), solid, f.plots.half_w])
	if not _led.has(key):                                      # (a search takes a while: the same one again only when something in its way has changed)
		var found: Dictionary = await _round_walls(way[to], ends, box, solid, breathe)
		_climbed = true                                          # (another way may have been asked for while this one waited)
		if found.has("given_up"):
			return way
		if _led.size() > 200:
			_led = {}
		_led[key] = found
	var r: Dictionary = _led[key]
	if r.is_empty():
		return way
	var on: PackedVector2Array = r.pts.duplicate()
	on.reverse()
	return way.slice(0, int(ends[int(r.goal)][3]) + 1) + on + way.slice(to + 1)


## O14: nobody walks through the pools of the salt pans: the part of a way that would is led round them, from the last point before to the first one after.
func round_pans(way: PackedVector2Array) -> PackedVector2Array:
	if SaltPans.list.is_empty() or way.size() < 2:
		return way
	var from := -1
	var to := -1
	for i in way.size() - 1:
		if SaltPans.list.any(func(s) -> bool: return SaltPans.crosses(s, way[i], way[i + 1])):
			from = i if from < 0 else from
			to = i + 1
	if from < 0:
		return way
	var key := hash([way, SaltPans.list.map(func(s) -> Vector2: return s.at), solid_key])
	if not _led.has(key):
		if _led.size() > 200:
			_led = {}
		_led[key] = _by_ground(way[from], way[to], _ground(way[to]), way[from].distance_to(way[to]) * 2.0 + 60.0, int(cfg.round.most) * 4)
	var r: Dictionary = _led[key]
	return way if r.is_empty() else way.slice(0, from) + (r.pts as PackedVector2Array) + way.slice(to + 1)


## O11 (29 Dec 2026): nobody walks through a house or a building: where a way leaves the lanes straight through one (a store house behind a row of houses: the nearest place on a lane is in front of the
## row), it is led round, over open ground from its end to the place on the rest of the way that is least effort to get to. Where there is no such way it stays as it is: they get there all the same.
func round_houses(way: PackedVector2Array) -> PackedVector2Array:
	return _round_houses.call(way, Callable())


func _round_houses(way: PackedVector2Array, breathe: Callable) -> PackedVector2Array:
	led = Rect2()
	var looked := Rect2()
	if way.size() < 2:
		return way
	var H: Dictionary = cfg.houses
	if _hit(way).is_empty():
		return way
	var was := way
	way = way.duplicate()                                      # (it is turned round in here)
	for turned in 2:                                           # first where it comes to its end; then, the other way round, where it begins
		var at := way.size() - 1
		var hit := _hit(way)
		var bits := _hit_bits
		for again in int(H.times):
			var to := -1                                         # the last piece that goes through one, and the last point before that and those next to it
			var from := -1
			for n in range(bits.size() - 1, -1, -1) if not hit.is_empty() else []:
				var i := bits[n]                                     # (FPS2: only the bits that come near one; those between count for how far apart two are)
				if i >= at:
					continue
				var over := false
				for k in range(from - 1, i, -1) if to >= 0 else []:
					if way[k].distance_to(way[from]) > float(H.next):
						over = true
						break
				if over:
					break
				if _goes_through(hit, way[i], way[i + 1]):
					to = i + 1 if to < 0 else to
					from = i
				elif to >= 0 and way[i].distance_to(way[from]) > float(H.next):
					break
			if to < 0 or from == 0 and to < way.size() - 1 and turned == 0:
				break
			var ends := []                                       # as in _round_them, but only the last metres before it: so all who come this way ask the same
			var back := 0.0
			for i in range(from, -1, -1):
				ends.append([way[i], _stand_y(way[i]), back, i - 1])
				if i == 0 or back > float(H.back):
					break
				var d := way[i - 1].distance_to(way[i])
				for k in range(1, ceili(d / 2.0)):
					var p := way[i].lerp(way[i - 1], float(k) / ceili(d / 2.0))
					ends.append([p, _stand_y(p), back + way[i].distance_to(p), i - 1])
				back += d
			for e in ends:                                       # (metres gone on the way before it is left)
				e[2] = back - float(e[2])
			var r: Dictionary = await _round_from(way[to], ends, breathe)
			if r.has("given_up"):
				return was
			looked = r.seen if looked.size == Vector2.ZERO else looked.merge(r.seen)
			if not r.has("pts"):
				at = from                                          # (no way round: look further back)
			else:
				var on: PackedVector2Array = r.pts.duplicate()
				on.reverse()
				var before := way.slice(0, int(ends[int(r.goal)][3]) + 1)
				at = before.size()
				way = before + on + way.slice(to + 1)
				hit = _hit(way)
				bits = _hit_bits
			if at < 1:
				break
		way.reverse()
	led = looked                                               # (at the very end: another way may have been asked for while this one waited)
	return way


var led := Rect2()                                             # the ground the last round_houses looked at (empty: its way went through nothing)


## The least effort from a spot over open ground, round all houses and buildings, to where somebody may leave the lanes: one field of efforts for each such spot, kept while nothing changes there.
## So the way round is looked for once for each building and not for each trip to it, and a longer trip only makes the field larger. The squares are 1 m, as in _round_walls, and so are the rules.
class Around:
	var a: Vector2
	var at: Rect2                                               # the ground it may look at
	var wide := 0                                               # squares along each side of it
	var dist := PackedFloat32Array()                            # square -> effort from `a`
	var ys := PackedFloat32Array()
	var on := PackedByteArray()                                 # 0 = not looked at yet, 1 = free, 2 = a rise of a terrace, 3 = at the edge of one, 4 = nobody walks there
	var from := PackedInt32Array()
	var rows := {}                                              # effort in halves of a metre -> the squares to go on from
	var row := 0                                                # all that is less than this is known
	var last := 0
	var looked := 0
	var sides := false                                          # are there docks, piers or the like near it?
	var own := []                                               # the houses and buildings that `a` comes out of
	var low: Vector2i                                           # the squares looked at so far lie between these
	var high: Vector2i
	var seen: Rect2                                             # the same as ground
	var busy := false                                           # somebody is at work on it and waits for the next picture


var _arounds := {}                                             # spot -> Around
var _around_for := 0                                            # the ground they were found on


func _around(a: Vector2) -> Around:
	var A: Around = _arounds.get(a)
	if A != null and not A.busy:
		return A
	A = Around.new()
	var far := int(float(cfg.houses.back) + float(cfg.houses.beyond))
	A.a = a
	A.wide = far * 2 + 1
	A.at = Rect2(a.floor() - Vector2(far, far), Vector2.ONE * far * 2)    # (whole metres of the map: what lies there is looked up once for all these fields)
	A.sides = _sides.any(func(S): return (S[0] as Rect2).grow(float(cfg.beside) + 1.5).intersects(A.at))
	A.dist.resize(A.wide * A.wide)
	A.dist.fill(INF)
	A.ys.resize(A.wide * A.wide)
	A.on.resize(A.wide * A.wide)
	A.from.resize(A.wide * A.wide)
	A.own = _bin(a).filter(func(S): return _comes_out(S[1], a))
	A.seen = Rect2(a, Vector2.ZERO)
	A.low = Vector2i(far, far)
	A.high = A.low
	for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var i := (far + o.y) * A.wide + far + o.x
		var p := A.at.position + Vector2(far + o.x, far + o.y)
		if _look_at(A, i) < 4 or p.distance_to(a) < 0.1:
			A.dist[i] = p.distance_to(a) * float(cfg.round.metre) + absf(A.ys[i] - _ground(a)) * float(Households.cfg.effort.climb)
			A.on[i] = maxi(1, A.on[i] % 4)
			A.from[i] = -1
			(A.rows.get_or_add(int(A.dist[i] * 2.0), []) as Array).append(i)
			A.last = maxi(A.last, int(A.dist[i] * 2.0))
	if not _arounds.has(a):
		if _arounds.size() > 150:
			_arounds = {}
		_arounds[a] = A
	return A


## The houses and buildings near a spot (squares of 8 m, for look_blocks' list).
var _bins := {}
var _bins_no := {}                                              # FPS2: the same with their places in the list
func _bin(p: Vector2) -> Array:
	return _bins.get(Vector2i((p / 8.0).floor()), [])


func _look_at(A: Around, i: int) -> int:
	var p := A.at.position + Vector2(i % A.wide, i / A.wide)
	var key := int(p.x) * 65536 + int(p.y)
	var had = _squares.get(key)
	if had == null:
		had = Vector2(_ground(p), 1.0)
		for S in _bin(p):
			if (S[0] as Rect2).has_point(p) and _in_walls(p, [S], float(cfg.walls.keep)):
				had.y = 4.0
				break
		if had.y == 1.0 and Terraces.some:
			for o: Vector2 in [Vector2(0.5, 0.5), Vector2(-0.5, 0.5), Vector2(0.5, -0.5), Vector2(-0.5, -0.5)]:
				if not Terraces.walls_at(p + o).is_empty():
					var most := 0.0
					for q: Vector2 in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
						most = maxf(most, absf(_ground(p + q) - had.x))
					had.y = 3.0 if most > 0.6 else (2.0 if most > 0.2 else 1.0)
					break
		if _squares.size() > 60000:
			_squares = {}
		_squares[key] = had
	A.ys[i] = had.x
	A.on[i] = int(had.y)
	if had.y == 4.0 and not A.own.is_empty() and _in_walls(p, A.own, float(cfg.walls.keep)) and not _bin(p).any(func(S): return not A.own.has(S) and _in_walls(p, [S], float(cfg.walls.keep))):
		A.on[i] = 1
	return A.on[i]


var _squares := {}                                             # a metre of the map -> (its height, what is there: Around.on), for all of them


## The field made larger until every effort less than `enough` is known. false = given up (`breathe`).
func _grow(A: Around, enough: float, breathe: Callable) -> bool:
	var T: Dictionary = cfg.terraces
	var metre := float(cfg.round.metre)
	var climb := float(Households.cfg.effort.climb)
	var rise := float(T.rise[1])
	var wide := A.wide
	var most := int(cfg.houses.most)
	var pause := breathe.is_valid()
	var dist := A.dist                                           # (the same fields, not copies: quicker to read so)
	var ys := A.ys
	var on := A.on
	var hilly := Terraces.some
	var slant := metre * 1.41421
	var round_ := PackedInt32Array([-wide - 1, -wide, -wide + 1, -1, 1, wide - 1, wide, wide + 1])
	while A.row * 0.5 < enough and A.row <= A.last and A.looked < most:
		var list: Array = A.rows.get(A.row, [])
		A.rows.erase(A.row)
		for i: int in list:
			if on[i] >= 16 or int(dist[i] * 2.0) != A.row:         # (it was here already, or a shorter way to it was found since)
				continue
			on[i] += 16
			A.looked += 1
			if pause and A.looked & 31 == 0:
				A.busy = true
				var over: bool = await breathe.call()
				A.busy = false
				if over:
					_arounds.erase(A.a)                            # (half done: not kept)
					return false
			var d := dist[i]
			var x := i % wide
			var z := i / wide
			A.low = A.low.min(Vector2i(x, z))
			A.high = A.high.max(Vector2i(x, z))
			if x == 0 or z == 0 or x == wide - 1 or z == wide - 1:
				continue
			var y := ys[i]
			for k in 8:
				var n := i + round_[k]
				var step := slant if k == 0 or k == 2 or k == 5 or k == 7 else metre
				if d + step >= dist[n]:
					continue
				var is_ := on[n]
				if is_ == 0:
					is_ = _look_at(A, n)
				if is_ >= 4:
					continue
				var up := absf(ys[n] - y)
				var e := d + step * (float(T.edge) if is_ == 3 else 1.0) + up * climb
				var metres := step / metre
				if e >= dist[n] or up > rise * metres:
					continue
				if A.sides or y <= 0.0 or ys[n] <= 0.0 or hilly and (is_ > 1 or on[i] > 17 or up > 0.4):
					var p := A.at.position + Vector2(x, z)
					var q := A.at.position + Vector2(n % wide, n / wide)
					if not _next_dry(p, y, q, ys[n]):
						continue
					if hilly and (is_ > 1 or on[i] > 17 or up > 0.4):
						up = maxf(up / metres, rise_of(p, q, rise))
						if up > rise:
							continue
						e += maxf(0.0, up - float(T.rise[0])) * float(T.steep)
						if e >= dist[n]:
							continue
				dist[n] = e
				A.from[n] = i
				var to := int(dist[n] * 2.0)
				if A.rows.has(to):
					A.rows[to].append(n)
				else:
					A.rows[to] = [n]
				if to > A.last:
					A.last = to
		A.row += 1
	A.seen = Rect2(A.at.position + Vector2(A.low), Vector2(A.high - A.low))
	return true


static func _squares_of(p: Vector2, q: Vector2, wide: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for z in range(int(p.y), int(q.y)):
		for x in range(int(p.x), int(q.x)):
			out.append(z * wide + x)
	return out


## The way from `a` to the one of `goals` ([spot, height, metres gone before it, ...]) that is least effort to get to: {seen = the ground looked at} and, where there is one, {goal, pts};
## {given_up} = `breathe` said so.
func _round_from(a: Vector2, goals: Array, breathe: Callable) -> Dictionary:
	var A := _around(a)
	var metre := float(cfg.round.metre)
	var climb := float(Households.cfg.effort.climb)
	var rise := float(cfg.terraces.rise[1])
	var most := int(cfg.houses.most)
	var best := INF
	var goal := -1
	var by := -1
	var enough := INF
	for g in goals:
		enough = minf(enough, a.distance_to(g[0]) * metre + float(g[2]))
	var homes := goals.map(func(g) -> Array:
		for S in _bin(g[0]):
			if not A.own.has(S) and _comes_out(S[1], g[0]):
				return S
		return [])
	var beside := {}                                            # goal -> the squares next to it
	var sure := {}                                              # goal and square -> can one step from the one to the other?
	while true:
		if not await _grow(A, enough, breathe):
			return {"given_up": true}
		var known := A.row * 0.5
		for g in goals.size():
			if breathe.is_valid() and await breathe.call():
				return {"given_up": true}
			var q: Vector2 = goals[g][0]
			var gone := float(goals[g][2])
			if not homes[g].is_empty() and int(goals[g][3]) >= 0:    # (a lane leads through a building there: nobody steps on to it inside)
				continue
			if gone >= best or gone + maxf(0.0, a.distance_to(q) - 1.5) * metre >= minf(best, known + 4.0) or not A.at.grow(-2.0).has_point(q):
				continue
			var home: Array = homes[g]                             # (the end of it is a building: from any side of that)
			if not beside.has(g):
				var near: Array = [q.round(), q.round() + Vector2.ONE] if home.is_empty() else [home[0].position.floor(), home[0].end.ceil() + Vector2.ONE]
				beside[g] = _squares_of((near[0] - A.at.position - Vector2.ONE).max(Vector2.ZERO), (near[1] - A.at.position + Vector2.ONE).min(Vector2.ONE * A.wide), A.wide)
			for i: int in beside[g]:
				if A.on[i] < 16 or A.dist[i] + gone >= best:
					continue
				var p := A.at.position + Vector2(i % A.wide, i / A.wide)
				var up := absf(float(goals[g][1]) - A.ys[i])
				var e := A.dist[i] + p.distance_to(q) * metre + up * climb + gone
				if e >= best or up > maxf(float(cfg.round.step), rise * p.distance_to(q)):
					continue
				var key := g * 100000 + i
				if not sure.has(key):
					sure[key] = dry(p, q) and not climbs(p, q, rise) and (home.is_empty() or not _blocks.any(func(S): return (S[0] as Rect2).intersects(Rect2(p, Vector2.ZERO).expand(q)) and S[1] != home[1] and not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([p, q]), S[1]).is_empty()))
				if sure[key]:
					best = e
					goal = g
					by = i
		if best <= known or A.looked >= most or A.row > A.last:
			break
		enough = minf(best, known + 4.0)
	if goal < 0:
		return {"seen": A.seen}
	var back := [goals[goal][0]]
	while A.from[by] >= 0:
		back.append(A.at.position + Vector2(by % A.wide, by / A.wide))
		by = A.from[by]
	back.append(a)
	back.reverse()
	var stride := float(cfg.terraces.rise[0])
	for i in back.size() - 1:
		stride = maxf(stride, rise_of(back[i], back[i + 1]))
	var box := _box(PackedVector2Array(back)).grow(1.0)
	var pulled: PackedVector2Array = await _pulled_round(PackedVector2Array(back), _blocks.filter(func(S): return (S[0] as Rect2).intersects(box) and not A.own.has(S)), stride, breathe)
	return {"seen": A.seen, "goal": goal, "pts": pulled} if not pulled.is_empty() else {"given_up": true}


## The houses and buildings a way goes through, but for those it comes out of or ends at.
func _hit(way: PackedVector2Array) -> Array:
	var near := {}                                               # (FPS2: only those that a bit of it comes near; before, all that lie somewhere in the box round the whole way)
	_hit_bits = PackedInt32Array()
	for i in way.size() - 1:
		var by: PackedInt32Array = _bit(way[i], way[i + 1])[1]
		if not by.is_empty():
			_hit_bits.append(i)
			for k in by:
				near[k] = true
	var ks := near.keys()
	ks.sort()
	return ks.map(func(k: int) -> Array: return _blocks[k]).filter(func(S): return not Geometry2D.intersect_polyline_with_polygon(way, S[1]).is_empty() and not _comes_out(S[1], way[0]) and not _comes_out(S[1], way[-1]))


## Does this bit of a way lead through one of `hit`? (_through, asked once for each bit and each building near it.)
func _goes_through(hit: Array, p: Vector2, q: Vector2) -> bool:
	var B := _bit(p, q)
	if B.size() < 3:
		B.append(Array(B[1]).map(func(k: int) -> Array: return _blocks[k]).filter(func(S: Array) -> bool: return _through([S], p, q)))
	return not (B[2] as Array).is_empty() and hit.any(func(S: Array) -> bool: return (B[2] as Array).any(func(o: Array) -> bool: return is_same(o, S)))


var _hit_bits := PackedInt32Array()                             # FPS2: which bits of that way come near a house or building at all


## FPS2 (29 Dec 2026): what is asked about each bit of a way, from one of its points to the next: [does it climb a wall of his terraces, which houses and buildings (places in _blocks) are near it].
## The ways of a town run over the same lanes: 1,426 of them on foot in a town of 270 families are 101,603 bits, but only 7,185 different ones, and each was looked at 14 times. Kept as long
## as the ways themselves (_done): forgotten as soon as anything they hang on has changed (_look_done).
var _bits := {}

func _bit(p: Vector2, q: Vector2) -> Array:
	var key := Vector4(p.x, p.y, q.x, q.y)
	var had = _bits.get(key)
	if had == null:
		var box := Rect2(p, Vector2.ZERO).expand(q)
		var near := PackedInt32Array()
		var c0 := Vector2i((box.position / 8.0).floor())
		var c1 := Vector2i((box.end / 8.0).floor())
		for x in range(c0.x, c1.x + 1):
			for z in range(c0.y, c1.y + 1):
				for k: int in _bins_no.get(Vector2i(x, z), []):
					if (_blocks[k][0] as Rect2).intersects(box) and not near.has(k):
						near.append(k)
		had = [Terraces.some and climbs(p, q), near]
		if _bits.size() > 60000:
			_bits = {}
		_bits[key] = had
	return had


## How high somebody stands on a way: on the lane, or on the ground beside it.
func _stand_y(p: Vector2) -> float:
	var y = _stand_ys.get(p)
	if y == null:
		y = maxf(f.lane_y_at(p), _ground(p)) if f.plots.lane_dist(p) < 1.0 else _ground(p)
		if _stand_ys.size() > 60000:
			_stand_ys = {}
		_stand_ys[p] = y
	return y


var _stand_ys := {}                                             # (FPS2: kept as long as _bits)


## Every house and building that stands, near the sea or not: [[its box, its outline], ...] (_solid has only those by the sea). A stall is none: one walks up to it.
var _blocks := []
var _blocks_key := 0
func look_blocks() -> Array:
	var other := _look_blocks()
	_look_done()
	return other


func _look_blocks() -> Array:                                    # (called with the walking map; what has come and what has gone since: [[box, outline], ...])
	var list := []
	for s in f.services:
		if s.has("site") or s.has("pools") or Towns.is_stall(str(s.kind)) or Towns.has_piazza(str(s.kind)) or (cfg.houses.free as Array).has(str(s.kind)):
			continue
		list.append(PackedVector2Array(PlotField.service_shape(s)))
	list.append_array(f.gaps().fences())                       # YARD1: the low wall round a building's plot: in at the gate
	for h in f.plots.houses:
		if _stands(h):
			list.append(PackedVector2Array(h.poly))
	var ground := hash([Terraces.mark(), f.plots.half_w, f.pads_still(), f.stairs().gaps() if Terraces.some else []])
	if ground != _around_for:                                  # (the ground itself is another: no way round is known any more)
		_around_for = ground
		_arounds = {}
		_squares = {}
	var key := hash(list)
	if key == _blocks_key:
		return []
	_blocks_key = key
	_bits = {}                                                   # (they hold places in this list)
	var was := {}
	for S in _blocks:
		was[S[1]] = S
	_blocks = list.filter(func(p): return p.size() > 2).map(func(p): return [_box(p, float(cfg.walls.keep)), p])
	var other := []
	for S in _blocks:
		if not was.erase(S[1]):
			other.append(S)
	_bins = {}
	_bins_no = {}
	for k in _blocks.size():
		var S: Array = _blocks[k]
		var r0 := Vector2i(((S[0] as Rect2).position / 8.0).floor())
		var r1 := Vector2i(((S[0] as Rect2).end / 8.0).floor())
		for x in range(r0.x, r1.x + 1):
			for z in range(r0.y, r1.y + 1):
				(_bins.get_or_add(Vector2i(x, z), []) as Array).append(S)
				(_bins_no.get_or_add(Vector2i(x, z), []) as Array).append(k)
	other += was.values()
	for S in other:
		for x in range(floori(S[0].position.x), ceili(S[0].end.x) + 1):
			for z in range(floori(S[0].position.y), ceili(S[0].end.y) + 1):
				_squares.erase(x * 65536 + z)
	for a in _arounds.keys():
		if other.any(func(S): return (S[0] as Rect2).grow(1.5).intersects(_arounds[a].seen)):
			_arounds.erase(a)
	return other


## Does somebody at this spot come out of this house or building (inside it, or at its wall: the door)?
static func _comes_out(poly: PackedVector2Array, p: Vector2) -> bool:
	if Geometry2D.is_point_in_polygon(p, poly):
		return true
	for i in poly.size():
		if Geometry2D.get_closest_point_to_segment(p, poly[i - 1], poly[i]).distance_squared_to(p) < 0.09:
			return true
	return false


## Does the straight way from p to q lead through one of these houses or buildings? Not where a lane leads through it.
func _through(blocks: Array, p: Vector2, q: Vector2) -> bool:
	var least := float(cfg.houses.least)
	var box := Rect2(p, Vector2.ZERO).expand(q)
	for S in blocks:
		if not (S[0] as Rect2).intersects(box):
			continue
		var inside := 0.0
		for piece in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([p, q]), S[1]):
			var mid: Vector2 = (piece[0] + piece[-1]) * 0.5
			if f.plots.lane_dist(mid) > f.plots.half_w:
				inside += (piece[0] as Vector2).distance_to(piece[-1])
		if inside > least:
			return true
	return false


var _led := {}                                                 # what _round_walls and round_pans found


## A box made as large as it must be to hold every wall it touches, from end to end, and those that touch then.
static func _walls_round(box: Rect2) -> Rect2:
	for again in 2:
		var was := box
		for w in Terraces.walls:
			var at: Rect2 = Rect2(w.line[0], Vector2.ZERO)
			for p in w.line:
				at = at.expand(p)
			if at.grow(3.0).intersects(was):
				box = box.merge(at)
	return box


## Does the straight way between two spots climb a wall of his terraces, beside the lanes (a lane has steps there)? That is: does it rise or fall by more in one
## metre than the bare hill there, and by more than anybody takes in his stride?
func climbs(a: Vector2, b: Vector2, most := -1.0) -> bool:
	most = float(cfg.terraces.rise[0]) if most < 0.0 else most
	return rise_of(a, b, most) > most and not f.stairs().over(a, b)      # (N5: up his own steps)


## The most it rises or falls there within a metre, where that is more than the bare hill does (0: it nowhere is; 9: up a wall's face). It stops looking once it is over `enough`.
func rise_of(a: Vector2, b: Vector2, enough := INF) -> float:
	var worst := 0.0
	if not Terraces.some:
		return worst
	var n := maxi(1, ceili(a.distance_to(b) / 0.2))
	var ys := PackedFloat32Array()
	var hs := PackedFloat32Array()
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		if Terraces.walls_at(p).is_empty() or f.plots.lane_dist(p) < f.plots.half_w + 0.3:
			ys.append(NAN)
			hs.append(0.0)
			continue
		var here := Terraces.spot(p)
		if here.y > float(cfg.terraces.face[0]) and here.x > float(cfg.terraces.face[1]):      # (on the wall's own leaning face: nobody goes up it slantwise either)
			return 9.0
		ys.append(_ground(p))
		hs.append(Terraces.hill(Island.which(p.x, p.y), p))
		for j in range(maxi(0, k - 5), k):
			var up := absf(ys[k] - ys[j])
			if up > worst and up > absf(hs[k] - hs[j]) * 1.25:                      # (NAN is never more)
				worst = up
				if worst > enough:
					return worst
	return worst


## The least effort from `a` to one of `goals` ([spot, height, metres gone before it, ...]) over open ground inside `box`, through no house (`walls`), up nothing that
## rises more than rise[1] metres in a metre, and what rises more than rise[0] only where every gentler way is much longer; not along the very edge of a terrace where
## there is room. {goal, pts} or {}. Squares of 1 m; at his terraces every step is looked at closely.
## `breathe`: as in led_ahead; {given_up} = it said so.
func _round_walls(a: Vector2, goals: Array, box: Rect2, walls: Array, breathe: Callable) -> Dictionary:
	if goals.is_empty():
		return {}
	var T: Dictionary = cfg.terraces
	var cell := float(T.cell)
	var metre := float(cfg.round.metre)
	var climb := float(Households.cfg.effort.climb)
	var keep := float(cfg.walls.keep)
	var first: Vector2 = goals[0][0]
	var rise := float(T.rise[1])
	var stride := float(T.rise[0])
	var steep := float(T.steep)
	var by_cell := {}
	var to := Rect2(first, Vector2.ZERO)
	for g in goals.size():
		(by_cell.get_or_add(Vector2i(((goals[g][0] - a) / cell).round()), []) as Array).append(g)
		to = to.expand(goals[g][0])
	var ys := {Vector2i.ZERO: _ground(a)}
	var on := {}                                                # square -> 0 = nothing steep of a terrace there, 1 = a rise, 2 = at the edge of one, 3 = nobody walks there
	for S in walls:                                              # (the squares in a house, once for each house)
		var r0 := Vector2i((((S[0] as Rect2).position.max(box.position) - a) / cell).floor())
		var r1 := Vector2i((((S[0] as Rect2).end.min(box.end) - a) / cell).ceil())
		for x in range(r0.x, r1.x + 1):
			for y in range(r0.y, r1.y + 1):
				if not on.has(Vector2i(x, y)) and _in_walls(a + Vector2(x, y) * cell, [S], keep):
					on[Vector2i(x, y)] = 3
		if breathe.is_valid() and await breathe.call():
			return {"given_up": true}
	var hilly := Terraces.some
	var look := func(c: Vector2i) -> int:
		if not on.has(c):
			var p := a + Vector2(c) * cell
			ys[c] = _ground(p)
			on[c] = 0
			if hilly:
				for o: Vector2 in [Vector2(cell, cell), Vector2(-cell, cell), Vector2(cell, -cell), Vector2(-cell, -cell)]:
					if not Terraces.walls_at(p + o * 0.5).is_empty():
						on[c] = 1
						break
				if on[c] == 1:
					var most := 0.0
					for o: Vector2 in [Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5)]:
						most = maxf(most, absf(_ground(p + o) - float(ys[c])))
					on[c] = 2 if most > 0.6 else (1 if most > 0.2 else 0)
		return on[c]
	var dist := {Vector2i.ZERO: 0.0}
	var from := {}
	var done := {}
	var came := {}
	var heap := [[0.0, 0, Vector2i.ZERO]]
	look.call(Vector2i.ZERO)
	var looked := 0
	while not heap.is_empty() and looked < int(T.most):
		if breathe.is_valid() and looked & 15 == 0 and await breathe.call():
			return {"given_up": true}
		var top: Array = Households._pop(heap)
		if int(top[1]) == 1:
			var g := int(top[2])
			var back := [goals[g][0]]
			var c: Vector2i = came[g]
			while c != Vector2i.ZERO:
				back.append(a + Vector2(c) * cell)
				c = from[c]
			back.append(a)
			back.reverse()
			var most := stride
			for i in back.size() - 1:
				most = maxf(most, rise_of(back[i], back[i + 1]))
			var pulled: PackedVector2Array = await _pulled_round(PackedVector2Array(back), walls, most, breathe)
			return {"goal": g, "pts": pulled} if not pulled.is_empty() else {"given_up": true}
		var c: Vector2i = top[2]
		if done.has(c):
			continue
		done[c] = true
		looked += 1
		var d := float(dist[c])
		var p := a + Vector2(c) * cell
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				var n := c + Vector2i(dx, dz)
				for g in by_cell.get(n, []):
					var q: Vector2 = goals[g][0]
					var e := d + p.distance_to(q) * metre + absf(float(goals[g][1]) - float(ys[c])) * climb + float(goals[g][2])
					if (not came.has(g) or e < float(came[[g]])) and absf(float(goals[g][1]) - float(ys[c])) <= maxf(float(cfg.round.step), rise * p.distance_to(q)) and dry(p, q) and not climbs(p, q, rise):
						came[g] = c
						came[[g]] = e
						Households._push(heap, [e, 1, g])
				if (dx == 0 and dz == 0) or done.has(n):
					continue
				var q := a + Vector2(n) * cell
				if not box.has_point(q):
					continue
				var is_ := int(look.call(n))
				if is_ == 3:
					continue
				var step := cell * (1.0 if dx == 0 or dz == 0 else 1.41421)
				var up := absf(float(ys[n]) - float(ys[c]))
				var e := d + step * metre * (float(T.edge) if is_ == 2 else 1.0) + up * climb
				if up > rise * step or e >= float(dist.get(n, INF)) or not _next_dry(p, float(ys[c]), q, float(ys[n])):
					continue
				if is_ > 0 or int(on[c]) > 0 or up > 0.4:
					up = maxf(up / step, rise_of(p, q, rise))
					if up > rise:
						continue
					e += maxf(0.0, up - stride) * steep
					if e >= float(dist.get(n, INF)):
						continue
				dist[n] = e
				from[n] = c
				Households._push(heap, [e + q.distance_to(q.clamp(to.position, to.end)) * metre, 0, n])
	return {}


## Such a way pulled straight where the ground lets it, with a little room to both sides (people keep to one side of their way).
## (`breathe`: as above; empty = given up)
func _pulled_round(p: PackedVector2Array, walls: Array, rise: float, breathe: Callable) -> PackedVector2Array:
	var out := PackedVector2Array([p[0]])
	var i := 0
	while i < p.size() - 1:
		if breathe.is_valid() and await breathe.call():
			return PackedVector2Array()
		var to := i + 1
		for j in range(mini(p.size() - 1, i + 14), i + 1, -1):
			var side := (p[j] - p[i]).normalized().orthogonal() * 0.4
			var free := true
			var n := ceili(p[i].distance_to(p[j]))
			var was := _ground(p[i])
			for k in range(1, n + 1):
				var q := p[i].lerp(p[j], float(k) / n)
				var y := _ground(q)
				free = free and absf(y - was) <= rise * maxf(1.0, p[i].distance_to(p[j]) / n) and not _in_walls(q, walls, float(cfg.walls.keep))
				was = y
				if not free:
					break
			# (FPS2: this last: it takes longest, and mostly a wall is in the way already)
			if free and dry(p[i], p[j]) and not climbs(p[i], p[j], rise) and not climbs(p[i] + side, p[j] + side, rise) and not climbs(p[i] - side, p[j] - side, rise):
				to = j
				break
		out.append(p[to])
		i = to
	return out


## Is the ground between two near spots too steep to climb?
static func _steep(ya: float, yb: float, d: float) -> bool:
	return absf(ya - yb) > float(cfg.round.steep) * maxf(d, 0.4) + 0.15


static func _ground(p: Vector2) -> float:
	return maxf(0.0, PlotField.valley_height(p.x, p.y))


## Y10 (26 Dec 2026): is this square on a rock wall, steeper than a lane may cross (plots.json lane.round.max_grade)? Then nobody goes on from it. Before, only the
## rise of each single step was looked at, so somebody could have climbed a wall slantwise, in a zigzag. (The ground a square to each side is looked up in `ys`,
## which the search fills anyway, so this costs next to nothing.)
func _is_wall(ys: Dictionary, c: Vector2i, a: Vector2, cell: float) -> bool:
	for n: Vector2i in [c + Vector2i.LEFT, c + Vector2i.RIGHT, c + Vector2i.UP, c + Vector2i.DOWN]:
		if not ys.has(n):
			ys[n] = _ground(a + Vector2(n) * cell)
	var dx: float = float(ys[c + Vector2i.RIGHT]) - float(ys[c + Vector2i.LEFT])
	var dz: float = float(ys[c + Vector2i.DOWN]) - float(ys[c + Vector2i.UP])
	return Vector2(dx, dz).length() > float(f.plots.cfg.lane.round.max_grade) * 2.0 * cell


## The least-effort way over open ground from a to one of some goals ([[spot, height, extra effort], ...]) that keeps dry, off the sides of decks, off what is
## `blocked` (Vector2 -> bool) and off what is too steep: {"goal": which, "pts": from a to that goal, "effort"}, or {}.
func over_ground(a: Vector2, goals: Array, far: float, blocked := Callable(), most := -1, step_up := -1.0) -> Dictionary:
	var R: Dictionary = cfg.round
	if depth(a) > float(cfg.deepest):                            # (it stands in the water itself)
		return {}
	var cell := float(R.cell)
	var metre := float(R.metre)
	var climb := float(Households.cfg.effort.climb)
	most = int(R.most) if most < 0 else most
	step_up = float(R.step) if step_up < 0.0 else step_up
	var by_cell := {}
	var box := Rect2(a, Vector2.ZERO)
	for g in goals.size():
		if depth(goals[g][0]) > float(cfg.deepest):
			continue
		var c := Vector2i((((goals[g][0] as Vector2) - a) / cell).round())
		(by_cell.get_or_add(c, []) as Array).append(g)
		box = box.expand(goals[g][0])
	if by_cell.is_empty():
		return {}
	var to := box                                                # what is left to walk is at least as far as the box round the goals (looking that way first)
	var first := true
	for c in by_cell:
		for g in by_cell[c]:
			to = Rect2(goals[g][0], Vector2.ZERO) if first else to.expand(goals[g][0])
			first = false
	box = box.grow(float(R.beyond))
	var ys := {Vector2i.ZERO: _ground(a)}
	var done := {}
	var dist := {Vector2i.ZERO: 0.0}
	var from := {}
	var heap := [[0.0, 0, Vector2i.ZERO]]                       # [effort, 0 = a square or 1 = a goal, which]
	var came := {}                                              # goal -> the square it was reached from
	var looked := 0
	while not heap.is_empty() and looked < most:
		var top: Array = Households._pop(heap)
		if int(top[1]) == 1:
			var g := int(top[2])
			var back := [goals[g][0]]
			var c: Vector2i = came[g]
			while c != Vector2i.ZERO:
				back.append(a + Vector2(c) * cell)
				c = from[c]
			back.append(a)
			back.reverse()
			return {"goal": g, "pts": _pulled(PackedVector2Array(back), blocked), "effort": float(top[0])}
		var c: Vector2i = top[2]
		if done.has(c):
			continue
		done[c] = true
		var d := float(dist[c])
		looked += 1
		var p := a + Vector2(c) * cell
		var wall := c != Vector2i.ZERO and _is_wall(ys, c, a, cell)
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				for g in by_cell.get(c + Vector2i(dx, dz), []):
					var q: Vector2 = goals[g][0]
					var e := d + p.distance_to(q) * metre + absf(float(goals[g][1]) - float(ys[c])) * climb + float(goals[g][2])
					if (not came.has(g) or e < float(came[[g]])) and absf(float(goals[g][1]) - float(ys[c])) <= step_up and dry(p, q):
						came[g] = c
						came[[g]] = e
						Households._push(heap, [e, 1, g])
				if wall or (dx == 0 and dz == 0):
					continue
				var n := c + Vector2i(dx, dz)
				var q := a + Vector2(n) * cell
				if not box.has_point(q) or q.distance_to(a) > far:
					continue
				if not ys.has(n):
					ys[n] = _ground(q)
				var step := cell * (1.0 if dx == 0 or dz == 0 else 1.41421)
				if _steep(ys[c], ys[n], step):
					continue
				var e := d + step * metre + absf(float(ys[n]) - float(ys[c])) * climb
				if e < float(dist.get(n, INF)) and not (blocked.is_valid() and blocked.call(q)) and _next_dry(p, float(ys[c]), q, float(ys[n])):
					dist[n] = e
					from[n] = c
					Households._push(heap, [e + q.distance_to(q.clamp(to.position, to.end)) * metre, 0, n])
	return {}


## A way over the squares pulled straight, where the ground lets it.
func _pulled(p: PackedVector2Array, blocked: Callable) -> PackedVector2Array:
	var out := PackedVector2Array([p[0]])
	var i := 0
	while i < p.size() - 1:
		var to := i + 1
		for j in range(mini(p.size() - 1, i + 14), i + 1, -1):
			if _straight(p[i], p[j], blocked):
				to = j
				break
		out.append(p[to])
		i = to
	return out


func _straight(a: Vector2, b: Vector2, blocked: Callable) -> bool:
	if not dry(a, b):
		return false
	var n := maxi(1, ceili(a.distance_to(b)))
	var was := _ground(a)
	for k in range(1, n + 1):
		var p := a.lerp(b, float(k) / n)
		var y := _ground(p)
		if _steep(was, y, a.distance_to(b) / n) or (blocked.is_valid() and blocked.call(p)):
			return false
		was = y
	return true


## For Households: the way from a door to a place on a lane that cannot be walked straight: the spots between them, and what it costs beside the
## straight one: [PackedVector2Array, effort], or [] where there is no dry way.
func round(a: Vector2, ya: float, b: Vector2, yb: float) -> Array:
	var key := [a, b, yb]
	_lock.lock()
	var known: Array = _rounds.get(key, [null])
	_lock.unlock()
	if known[0] == null:                                        # (nobody climbs straight up on to a pier's landing: its way is joined further back)
		var by := _ground(b)
		for k in 8:
			by = maxf(by, _ground(b + Vector2.from_angle(TAU * k / 8.0) * float(cfg.round.cell)))
		if yb - by > float(cfg.round.step):
			return []
	var r: Dictionary = known[0] if known[0] != null else _by_ground(a, b, yb, a.distance_to(b) + float(cfg.round.beyond))
	if known[0] == null:
		_lock.lock()
		_rounds[key] = [r]
		_lock.unlock()
	if r.is_empty():
		return []
	return [(r.pts as PackedVector2Array), float(r.effort) + absf(ya - _ground(a)) * float(Households.cfg.effort.climb)]


## over_ground() between two spots, round the houses and buildings between them.
func _by_ground(a: Vector2, b: Vector2, yb: float, far: float, most := -1) -> Dictionary:
	var walls := _walls_in(Rect2(a, Vector2.ZERO).expand(b).grow(float(cfg.round.beyond)), a, b)
	var keep := float(cfg.walls.keep)
	return over_ground(a, [[b, yb, 0.0]], far, func(p: Vector2) -> bool: return _in_walls(p, walls, keep), most)


## The way where no lane joins two places: over open ground if that is dry, else over open ground to the nearest lane and on along that; and only
## where there is no such way straight as before; then it is noted. Somebody who stands in the water wades to the dry spot beside it, no further.
func across(a: Vector2, b: Vector2) -> PackedVector2Array:
	if dry(a, b):
		return PackedVector2Array([a, b])
	var a2 := beside(a)
	var b2 := beside(b)
	if a2 != a or b2 != b:
		note(a, b)
		var w := PackedVector2Array([a2, b2]) if dry(a2, b2) else _across(a2, b2)
		if a2 != a:
			w.insert(0, a)
		if b2 != b:
			w.append(b)
		return w
	return _across(a, b)


func _across(a: Vector2, b: Vector2) -> PackedVector2Array:
	var d := a.distance_to(b)
	if d > float(cfg.short.most):                                # a long one: by the lanes, if they can be got to
		var w := _by_lanes(a, b)
		if w.size() >= 2:
			return w
	if d <= float(cfg.round.far):
		var r := _by_ground(a, b, _ground(b), d * 1.5 + float(cfg.round.beyond), int(cfg.round.most) * 4)
		if not r.is_empty():
			return r.pts
	note(a, b)
	return PackedVector2Array([a, b])


## From a place no lane reaches (a boat far along the beach) over open ground to the nearest lane there is, and on along the lanes; [] = no such way.
func _by_lanes(a: Vector2, b: Vector2) -> PackedVector2Array:
	var hh := f.walk_map()
	var on_a := _to_a_lane(hh, a)
	var on_b := _to_a_lane(hh, b)
	if on_a.is_empty() or on_b.is_empty():
		return PackedVector2Array()
	var w := Movers.route(hh, on_a[-1], on_b[-1])
	if w.size() < 2:
		return w
	on_b.reverse()
	return on_a.slice(0, on_a.size() - 1) + w + on_b.slice(1)


func _to_a_lane(hh: Households, a: Vector2) -> PackedVector2Array:
	if not hh.hooks(a, hh.y_of(a)).is_empty():
		return PackedVector2Array([a])
	var far := float(cfg.round.lane)
	var goals := []
	for i in hh._p.size():
		if hh._p[i].distance_to(a) <= far:
			goals.append([hh._p[i], hh._y[i], 0.0])
	if goals.is_empty():
		return PackedVector2Array()
	var walls := _walls_in(Rect2(a, Vector2.ZERO).grow(far), a, a)
	var keep := float(cfg.walls.keep)
	var r := over_ground(a, goals, far, func(p: Vector2) -> bool: return _in_walls(p, walls, keep), int(cfg.round.most) * 4)
	return r.pts if not r.is_empty() else PackedVector2Array()


func note(a: Vector2, b: Vector2) -> void:
	no_way["%s>%s" % [str(a.round()), str(b.round())]] = "from %s to %s (%s)" % [_name(a), _name(b), PlotField.isle_name(a)]


func _name(p: Vector2) -> String:
	for s in f.services:
		if (s.at as Vector2).distance_to(p) < 0.6:
			return "%s at %s" % [s.kind, str(p.round())]
	for h in f.plots.houses:
		if (h.m as Vector2).distance_to(p) < 0.6:
			return "the house at %s" % str(p.round())
	return str(p.snapped(Vector2(0.1, 0.1)))


# ------------------------------------------------------------------ piers and docks as ways

## The ways over every dock and pier for the walking map, as PlotField._hh_lanes wants them: along each deck ("apart": joined to others only where they
## share a spot, so nobody steps over a side), and from each foot to the lane, piazza or quay. others = the lanes known already.
func lanes(others: Array) -> Array:
	look()
	var mine := _docks()
	if mine.is_empty() or not PlotField.hill:
		_for = 0
		_lanes = []
		_gaps = []
		return []
	var key := hash([_seen, f._walk_marks(), Play.approved.size(), hash(cfg)])   # (the marks: all that the map's other lanes are made of)
	if key == _for:
		return _lanes
	_for = key
	_lanes = []
	_gaps = []
	no_way = {}
	_shore = {}
	_look_up()
	var deck := float(PlotField.harbour_cfg().deck_above_water) + 0.05
	var joins := []                                             # for each: the places along it where others leave it
	for i in _lines.size():
		joins.append([])
	var ends := []                                              # for each: [where its way goes on, on another deck] or []
	for i in _lines.size():
		var on := []
		if str(mine[i].get("from", "shore")) != "shore" or _on_other(i) >= 0:
			var j := _on_other(i)
			if j >= 0:
				var L: Dictionary = _lines[j]
				var t := clampf(((_lines[i].at as Vector2) - (L.at as Vector2)).dot(L.dir), 0.0, float(L.len) - float(cfg.deck.end))
				joins[j].append(t)
				on = [(L.at as Vector2) + (L.dir as Vector2) * t]
		ends.append(on)
	var decks := []
	for i in _lines.size():
		var L: Dictionary = _lines[i]
		var last := float(L.len) - float(cfg.deck.end)
		var ts := [0.0]
		var t := float(cfg.deck.every)
		while t < last - 0.3:
			ts.append(t)
			t += float(cfg.deck.every)
		ts.append(last)
		ts.append_array(joins[i])
		if L.has("lip"):                                         # BW1: down the sloping boards from a breakwall
			ts.append_array([float(L.lip), float(L.lip) + float(Breakwall.cfg.piers.gangway)])
		ts.sort()
		var pts := []
		var ys := []
		for u in ts:
			var p: Vector2 = (L.at as Vector2) + (L.dir as Vector2) * float(u)
			if pts.is_empty() or (pts[-1] as Vector2).distance_to(p) > 0.02:
				pts.append(p)
				ys.append(deck if not L.has("lip") else deck_y(L, p))
		if not ends[i].is_empty():
			pts.push_front(ends[i][0])
			ys.push_front(deck)
		decks.append({"pts": pts, "ys": ys, "closed": false, "cart": true, "apart": true, "pier": true})
	var known := {}
	var steps := f.walk_steps                                   # (stand_height says there whether the last spot it was asked about is on steps)
	for i in _lines.size():
		if str(mine[i].get("from", "")) == "wall":                 # BW1: over the breakwall it starts from
			var o := f.breakwalls().to_pier(_lines[i])
			if not o.is_empty():
				_lanes.append({"pts": o.pts, "ys": o.ys, "closed": false, "cart": true, "pier": true})
		elif ends[i].is_empty() and not _from_quay(_lines[i]):     # (a pier from a quay: the quay's own way there, QuayTool)
			var w := _foot(_lines[i], others, deck)
			known[_lines[i].at] = _kept.get(_lines[i].at)
			if not w.is_empty():
				_lanes.append({"pts": w.pts, "ys": w.ys, "closed": false, "cart": false, "pier": true})   # (a cart comes over the beach only where that is flat enough)
				_gaps.append(PackedVector2Array(w.pts))
		elif ends[i].is_empty():
			_lanes.append({"pts": [_lines[i].at, (_lines[i].at as Vector2) - (_lines[i].dir as Vector2) * 1.0], "ys": [deck, deck], "closed": false, "cart": true, "pier": true})
	f.walk_steps = steps
	_kept = known
	_lanes.append_array(decks)
	return _lanes


## N5c: the ways from the piers' feet looked for one by one, with a pause between: lanes() finds them ready. (Where one's surroundings are as they were it is known already.)
func lanes_ahead(others: Array, breathe: Callable) -> void:
	look()
	if _docks().is_empty() or not PlotField.hill:
		return
	_shore = {}
	var deck := float(PlotField.harbour_cfg().deck_above_water) + 0.05
	for i in _lines.size():
		if i < _lines.size() and str(_docks()[i].get("from", "shore")) == "shore" and _on_other(i) < 0 and not _from_quay(_lines[i]):
			var steps := f.walk_steps
			_foot(_lines[i], others, deck)
			f.walk_steps = steps
			if await breathe.call():
				return


## The dock or pier that pier i leaves from, or -1.
func _on_other(i: int) -> int:
	var best := -1
	var bd := float(Piers.cfg.joined_within)
	for j in _lines.size():
		if j == i:
			continue
		var d := Piers.dist(_lines[j], _lines[i].at)
		var back := Piers.dist(_lines[i], _lines[j].at) <= float(Piers.cfg.joined_within) and j > i   # (two that begin at one spot: the later leaves the earlier)
		if d <= bd and not back:
			bd = d
			best = j
	return best


func _from_quay(L: Dictionary) -> bool:
	return f.quays().standing().any(func(q): return Quay.away(q.poly, L.at) <= 0.8)


## From a pier's foot over the beach to the lane, piazza or quay that is least effort to get to: {"pts", "ys"} or {} where there is none.
func _foot(L: Dictionary, others: Array, deck: float) -> Dictionary:
	var F: Dictionary = cfg.foot
	var reach := float(F.reach)
	var at: Vector2 = L.at
	var goals := []
	for o in others:
		var P: Array = Array(o.pts)
		var was := Vector2(INF, INF)
		for k in P.size():
			if o.has("ground") and k < P.size() - 1 or o.has("cut") and o.cut[k] == 1:   # R2: a ramp down to open ground is come on to at its foot only
				continue
			if (P[k] as Vector2).distance_to(at) <= reach and (was.distance_to(P[k]) >= 1.0 or k == P.size() - 1):
				was = P[k]
				goals.append([P[k], float(o.ys[k]) if k < (o.ys as Array).size() else 0.0, 0.0])
	for s in f.services:
		if not Towns.has_piazza(str(s.kind)) or s.has("site") or (s.at as Vector2).distance_to(at) > reach + 40.0:
			continue
		if s.has("pad_y"):                                       # a raised one: up its own steps, not over its wall
			for st in f.pad_stairs(s):
				if (st[0] as Vector2).distance_to(at) <= reach:
					goals.append([st[0], float(st[1]), 0.0])
		for k in 24:
			var ang := TAU * k / 24.0
			var q: Vector2 = (s.at as Vector2) + Vector2.from_angle(ang) * (Towns.rim(s.at, ang) - float(F.paving))
			if q.distance_to(at) <= reach:
				goals.append([q, float(s.pad_y) + 0.05 if s.has("pad_y") else f.stand_height(q), 0.0])
	var his := []                                               # ST3: nor through the player's stairs, but to their foot
	for S in f.stairs().on_ground():
		if S.has("parts") and (S.top as Vector2).distance_to(at) < reach + 20.0:
			var on: Array = f.stairs().shapes(S, -0.1)
			on.remove_at((S.parts as Array).size() - 1)            # (one steps onto the last flight; what comes after it in the list are the sides of an arch, ST4)
			his.append_array(on)
	var key := hash([L.at, L.dir, goals, f.houses_near(at, reach + 20.0), _seen, f.ramps().drawn_key(), his])
	if _kept.has(at) and int(_kept[at][0]) == key:
		return _kept[at][1]
	var solid := []
	for b in f.ground_blocks(at, reach):
		solid.append([_box(PackedVector2Array(b), float(F.keep)), PackedVector2Array(b)])
	for h in f.plots.houses:
		if (h.poly[0] as Vector2).distance_to(at) < reach + 20.0 and _stands(h):
			solid.append([_box(PackedVector2Array(h.poly), float(F.keep)), PackedVector2Array(h.poly)])
	for r in f.ramps().on_ground():                            # R2: and round a ramp, not through it
		if (r.top as Vector2).distance_to(at) < reach + 20.0:
			solid.append([_box(Ramps.shape(r), float(F.keep) - 0.2), Ramps.shape(r)])
	for q: PackedVector2Array in his:
		solid.append([_box(q, float(F.keep)), q])
	var pads := []                                              # (and where his stairs stand close to a raised piazza, not over the piazza and down its wall to their foot: it is the bare hill that is looked at here)
	for s in f.services if not his.is_empty() else []:
		if s.has("pad_y") and (s.at as Vector2).distance_to(at) < reach + 40.0:
			var poly: PackedVector2Array = f.pad_of(s.at, float(s.pad_y)).get("poly", PackedVector2Array())
			if poly.size() > 2:
				pads.append([_box(poly, 0.3), poly, float(s.pad_y) - float(cfg.round.step)])
	var keep := float(F.keep)
	var blocked := func(p: Vector2) -> bool: return _in_walls(p, solid, keep) or pads.any(func(D): return (D[0] as Rect2).has_point(p) and _ground(p) < float(D[2]) and Geometry2D.is_point_in_polygon(p, D[1]))
	var foot := at - (L.dir as Vector2) * float(cfg.deck.shoulder)
	var out := {}
	var r := over_ground(foot, goals, reach, blocked, -1, float(F.low)) if not goals.is_empty() else {}
	if r.is_empty() and not goals.is_empty():                    # no place where the lane lies level with the ground: a higher step
		r = over_ground(foot, goals, reach, blocked)
	if not r.is_empty():
		var pts := [at]
		var ys := [deck]
		var line: PackedVector2Array = r.pts
		for i in line.size():
			var n := 1 if i == 0 else maxi(1, ceili(line[i].distance_to(line[i - 1]) / 1.5))
			for k in range(1, n + 1):
				var p := line[i] if i == 0 else line[i - 1].lerp(line[i], float(k) / n)
				pts.append(p)
				ys.append(deck if i == 0 else f.stand_height(p))
		ys[-1] = float(goals[int(r.goal)][1])
		out = {"pts": pts, "ys": ys}
	_kept[at] = [key, out]
	return out


## Where the ways from piers' feet cross the edge of a lane: no low wall there. One strip for each stretch, as PlotField._note_beside takes them.
## but = the ways (their numbers in ways_up) that come up by steps before the lane's wall (O1).
func gaps(but := []) -> Array:
	var out := []
	var half := float(cfg.foot.gap)
	for w in _gaps.size():
		if but.has(w):
			continue
		var P: PackedVector2Array = _gaps[w]
		for i in range(maxi(1, P.size() - 6), P.size()):
			var d := P[i - 1].direction_to(P[i])
			var n := d.orthogonal() * half
			out.append(PackedVector2Array([P[i - 1] - n, P[i - 1] + n, P[i] + d * 0.3 + n, P[i] + d * 0.3 - n]))
	return out + f.stairs().gaps() + f.gaps().gates()           # N5: nor where the player's own steps leave a road; YARD1: nor before the gate of a building's plot


## O1: the ways from piers' feet up to a lane or a paving.
func ways_up() -> Array:
	return _gaps


## The height of the planks at a spot (and of the stone landing at the shore end), or -INF beside them.
static func deck_y(L: Dictionary, p: Vector2) -> float:
	var o := p - (L.at as Vector2)
	var out := o.dot(L.dir)
	var side := absf(o.dot((L.dir as Vector2).orthogonal()))
	var on := side <= float(Piers.cfg.walk_width) * 0.5 + 0.1 if out < float(L.walk) else side <= float(Piers.cfg.head_width) * 0.5 + 0.1
	if out < 0.0:
		on = out > -1.5 and side < 1.7 if not L.has("lip") else out > -0.3 and side < 1.2   # (BW1: behind that the breakwall's own paving)
	if not on or out > float(L.len) + 0.1:
		return -INF
	var y := float(PlotField.harbour_cfg().deck_above_water) + 0.05
	if L.has("lip"):                                            # BW1: the sloping boards from a breakwall's top
		y = maxf(y, lerpf(float(Breakwall.cfg.above_water) - 0.03, y, clampf((out - float(L.lip)) / float(Breakwall.cfg.piers.gangway), 0.0, 1.0)))
	return y


## The height somebody stands at, on a deck too.
func stand(p: Vector2) -> float:
	return maxf(f.stand_y(p), deck_at(p))


## The height of the planks somebody stands on, or -INF. (BW1: or of a breakwall's paving: loads go over it to a pier.)
func deck_at(p: Vector2) -> float:
	var y := _on_wall(p)
	for L in _lines:
		if (L.at as Vector2).distance_squared_to(p) < pow(float(L.len) + 4.0, 2.0):
			y = maxf(y, deck_y(L, p))
	return y


## BW1: the ways on to the breakwalls that piers start from, as they were when all this was gathered (read only: many threads ask).
var _walls_up := []
func _look_up() -> void:
	_walls_up = []
	for e in f.breakwalls().all():
		if not e[1].is_empty() and not f.breakwalls().piers_on(e[0]).is_empty():
			_walls_up.append([_box(e[1].line, float(Breakwall.cfg.width) * 0.5 + 1.0), e[1]])


func _on_wall(p: Vector2) -> float:
	var y := -INF
	for W in _walls_up:
		if (W[0] as Rect2).has_point(p):
			y = maxf(y, BreakwallWay.y_on(W[1], p))
	return y


## The heights a way goes at for what a load costs: over a deck its planks, elsewhere the ground (the sea counts as 0, as before).
func heights(p: PackedVector2Array) -> PackedFloat32Array:
	if f._walk_held == 0:                                      # (held: looked at once for a whole list of ways)
		look()
	var ys := PackedFloat32Array()
	var ground := hash([Levelling.turn, Levelling.pads.size(), Terraces.turn, Terraces.some, _seen])
	if ground != _heights_for or _heights.size() > 60000:
		_heights_for = ground
		_heights = {}
	for q in p:
		var y = _heights.get(q)                                  # (FPS2: asked once for each spot: the ways of a town run over the same lanes)
		if y == null:
			y = maxf(maxf(0.0, PlotField.height(q.x, q.y)), deck_at(q))
			_heights[q] = y
		ys.append(y)
	return ys


var _heights := {}                                              # spot -> the height a way goes at there, for this ground and what was gathered last (look)
var _heights_for := 0


## Nobody walks beside the planks, nor in deeper water beside a way along the shore: how far to each side of a way somebody may keep, from
## MoversView._room, held within a deck's edges and where the water is no deeper than the limit.
func narrow(path: PackedVector2Array, room: Array) -> void:
	_narrow_sea(path, room)
	var edge := float(cfg.deck.edge)
	for D in _narrow_boxes():
		var L: Dictionary = D[1]
		for i in path.size():
			if not (D[0] as Rect2).has_point(path[i]):
				continue
			var o := path[i] - (L.at as Vector2)
			var out := o.dot(L.dir)
			if out < -0.2 or out > float(L.len):
				continue
			var across_ := (L.dir as Vector2).orthogonal()
			var half := float(L.half) if L.has("half") else (float(Piers.cfg.walk_width) * 0.5 if out < float(L.walk) + 0.4 else float(Piers.cfg.head_width) * 0.5)
			var side := o.dot(across_)
			if absf(side) > half:
				continue
			var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
			for k in 2:                                              # (as _room: on one side of the way, on the other)
				var to := Vector2(-d.y, d.x) * (1.0 if k == 0 else -1.0)
				var s := to.dot(across_)
				var free := INF
				if absf(s) > 0.05:
					free = (half - edge - side * signf(s)) / absf(s)
				var along := to.dot(L.dir)
				if along > 0.05:
					free = minf(free, (float(L.len) - 0.3 - out) / along)
				if free < float(room[k][i]):
					room[k][i] = maxf(free, 0.0)


func _narrow_sea(path: PackedVector2Array, room: Array) -> void:
	if PlotField.land != "island":
		return
	var deepest := float(cfg.deepest)
	for i in path.size():
		if Island.coast(path[i].x, path[i].y) > 3.0:
			continue
		var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		for k in 2:
			var to := Vector2(-d.y, d.x) * (1.0 if k == 0 else -1.0)
			var s := 0.1
			while s <= float(room[k][i]) + 0.05:
				if depth(path[i] + to * s) > deepest:
					room[k][i] = maxf(0.0, s - 0.15)
					break
				s += 0.1


func _narrow_boxes() -> Array:
	if _boxes_for == _seen:
		return _boxes
	_boxes_for = _seen
	var out := []
	for L in _lines:
		out.append([_box(PackedVector2Array(Piers.shapes(L)[0] + Piers.shapes(L)[1]), 0.1), L])
	for s in f.services:
		if str(s.kind) == "slipway" and not s.has("site"):
			var d: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
			var L := {"at": s.at, "dir": d, "walk": 7.0, "len": 7.0, "half": 1.75}
			out.append([Rect2(s.at, Vector2.ZERO).expand((s.at as Vector2) + d * 7.0).grow(1.9), L])
	_boxes = out
	return out


# ------------------------------------------------------------------ where a crew steps out

## Where the people of a boat step out and get back in: beside their own boat, on the deck, quay or ramp it is tied up at, or on the beach it is
## drawn up on; from a buoy, on the beach nearest to it that leads anywhere dry. sp = its place (HarbourMaster), b = the boat (Mooring.boats).
func step_out(sp: Dictionary, b: Dictionary) -> Vector2:
	var A: Dictionary = cfg.ashore
	var drop: Vector2 = b.get("drop", sp.at)
	match str(sp.how):
		"ramp":
			for s in f.services:
				if str(s.kind) == "slipway" and (s.at as Vector2).distance_to(sp.at) < 0.1:
					var d: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
					var n := d.orthogonal() * float(A.ramp[1])
					if n.dot(drop - (s.at as Vector2)) < 0.0:
						n = -n
					return (s.at as Vector2) + d * float(A.ramp[0]) + n
		"beach":
			var n2 := Vector2(sin(float(sp.yaw)), cos(float(sp.yaw))).orthogonal() * (float(b.get("bm", 2.2)) * 0.5 + float(A.beside))
			return (sp.at as Vector2) + (n2 if n2.dot(drop - (sp.at as Vector2)) >= 0.0 else -n2)
		"buoy":
			var key := [sp.at, b.get("from", sp.at), drop]
			if not _shore.has(key):
				_shore[key] = _ashore.call(sp.at, b.get("from", sp.at), drop, Callable())
			return _shore[key]
		"deck":                                                 # HarbourMaster._land: a step in from the edge; but a long boat at the wide head may have its middle beside the narrow walkway
			for L in _lines:
				var o := (sp.land as Vector2) - (L.at as Vector2)
				var u := o.dot(L.dir)
				if absf((sp.foot as Vector2).distance_to((L.at as Vector2) + (L.dir as Vector2) * u)) < 0.05 and u < float(L.walk) + 0.6:
					var out := (L.dir as Vector2).orthogonal() * signf(o.dot((L.dir as Vector2).orthogonal()))
					if o.dot(out) > float(Piers.cfg.walk_width) * 0.5:
						return (L.at as Vector2) + (L.dir as Vector2) * (float(L.walk) + 0.7) + out * (float(Piers.cfg.head_width) * 0.5 - 0.6)
	return sp.land


## P2 (27 Dec 2026): where they are seen to step out, when the rules have them step out at `p`: from a boat on a ramp, over the side of the winch where its man works. (The rules
## reckon the way of the catch from `p`, as they did before there was a winch: a matter of looks must not change how long the fish is under way.)
func seen_to_land(p: Vector2) -> Vector2:
	if not BeachHaul.on():
		return p
	var A: Dictionary = cfg.ashore
	for s in f.services:
		if str(s.kind) == "slipway" and (s.at as Vector2).distance_to(p) < 2.5:
			var d: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
			var n := d.orthogonal() * float(A.ramp[1])
			var foot := (s.at as Vector2) + d * float(A.ramp[0])
			if minf(p.distance_to(foot + n), p.distance_to(foot - n)) < 0.1:
				return foot + n * RampWinch.side()
	return p


## P2 (26 Dec 2026): `p` is where the crew of a ramp's boat steps out: the points by which they get past its bow and the winch, and only then
## take the way through the town. Empty for every other place.
func past_bow(p: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	if not BeachHaul.on():
		return out
	var A: Dictionary = cfg.ashore
	for s in f.services:
		if str(s.kind) != "slipway" or (s.at as Vector2).distance_to(p) > 2.5:
			continue
		var d: Vector2 = (s.get("dir", Vector2(1, 0)) as Vector2).normalized()
		var n := d.orthogonal() * RampWinch.side()
		if p.distance_to((s.at as Vector2) + d * float(A.ramp[0]) + n * float(A.ramp[1])) < 0.1:
			for q in A.past_bow:
				out.append((s.at as Vector2) + d * float(q[0]) + n * float(q[1]))
			return out
	return out


## step_out() for a boat at a buoy found ahead, a little at a time (`breathe`: true = nobody wants it any more). False: broken off. If the ways or the beach change meanwhile nothing is kept.
func ashore_ahead(sp: Dictionary, b: Dictionary, breathe: Callable) -> bool:
	if str(sp.how) != "buoy":
		return true
	var home: Vector2 = b.get("from", sp.at)
	var drop: Vector2 = b.get("drop", sp.at)
	var key := [sp.at, home, drop]
	if _shore.has(key):
		return true
	var seen := [_seen, solid_key, f._walk_marks()]
	var at = await _ashore(sp.at, home, drop, breathe)
	if at == null:
		return false
	if seen == [_seen, solid_key, f._walk_marks()]:
		_shore[key] = at
	return true


## The place on the beach for a boat at `at`: near where they go, and not too far to row; `home` if there is no such place near.
## `breathe`: asked now and then; true = broken off (null).
func _ashore(at: Vector2, home: Vector2, drop: Vector2, breathe: Callable):
	var A: Dictionary = cfg.ashore
	var step := float(A.every)
	var n := int(float(A.buoy) / step)
	var found := []
	for iz in range(-n, n + 1):
		if breathe.is_valid() and await breathe.call():
			return null
		for ix in range(-n, n + 1):
			var p := (at / step).round() * step + Vector2(ix, iz) * step
			if p.distance_to(at) > float(A.buoy) or Island.coast(p.x, p.y) < -1.0 or Island.coast(p.x, p.y) > float(A.shore):
				continue
			var y := PlotField.valley_height(p.x, p.y)
			if y < float(A.low) or y > float(A.high):
				continue
			var g := Vector2(PlotField.valley_height(p.x + 2.0, p.y) - PlotField.valley_height(p.x - 2.0, p.y), PlotField.valley_height(p.x, p.y + 2.0) - PlotField.valley_height(p.x, p.y - 2.0)) / 4.0
			if g.length() <= float(A.steep) and not _in_walls(p, _solid, float(cfg.walls.keep)):   # (not in the store house either)
				found.append([p.distance_to(at) * float(A.row) + p.distance_to(drop), p])
	found.sort_custom(func(x, y): return x[0] < y[0])
	var tried := 0
	for e in found:
		if tried > 24:
			break
		tried += 1
		if breathe.is_valid() and await breathe.call():
			return null
		if Movers.route(f.walk_map(), e[1], drop).size() >= 2 and f.households.hooks(e[1], f.households.y_of(e[1])).any(func(h): return dry(e[1], f.households._p[int(h[0])])):
			return e[1]
	return home
