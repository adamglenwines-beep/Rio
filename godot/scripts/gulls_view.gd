class_name GullsView
extends Node3D
## GULL1 (30 Dec 2026): draws the gulls (scripts/gulls.gd says how they fly and where they sit) and tells them what is there: which boats have fish aboard, where one can sit, what stands in the way.
## All of them are one MultiMesh, their wings are moved on the card (shaders/gull.gdshader); only the boats nearest to the view have them, and where the camera is far off nothing is worked out at all.
## Off: "on" in data/gulls.json, or --nogulls. Numbers: data/gulls.json.

const ROOM := 64                          # how many can be drawn
const GullMesh := preload("res://scripts/gull_mesh.gd")

static var _mesh: ArrayMesh
static var _mat: ShaderMaterial

var f                                     # the town (PlotField)
var sea: Sea
var rules := Gulls.new()
var mm: MultiMesh
var mi: MultiMeshInstance3D
var us := 0.0                             # microseconds a picture, over the last ones (for the timing)
var _own := {}                            # what is known of a boat: node id -> {"at", "vel"}
var _flock := {}                          # which boats have gulls: key -> {"node" or "at", "n", ..}
var _look := 0.0
var _seen := false                        # there were gulls to be seen in the last picture
var _eye := Vector3.INF
var _houses := {}                         # square -> how high the houses and buildings in it are
var _houses_were := {}
var _ground_of := -1
var _todo := []                           # buildings whose height is still to be asked
var _near_boats := []                     # what floats near a flock
var _asked := {}                          # a dock, wall or house -> the perches found on it
var _perches_t := 0.0
var _seats := []                          # which places are to be looked at next: [key, Callable]
var _watch := 0
var _pic := 0
var _solid := 0
var _sit_t := 0.0
static var _tips := {}                    # a mesh -> its highest spots


func _init(of, on_sea: Sea) -> void:
	name = "Gulls"
	sea = on_sea
	_of = of
	process_priority = 6                                        # after the boats have moved


var _of                                   # the land they are over (main_land.gd): it knows its field only later


static func on() -> bool:
	Gulls.ready()
	return bool(Gulls.cfg.on) and not "--nogulls" in OS.get_cmdline_user_args()


static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/gull.gdshader")
		var L: Dictionary = Gulls.cfg.look
		for k in ["white", "grey", "black", "beak", "spot", "legs", "eye"]:
			_mat.set_shader_parameter(k, Color(L[k][0], L[k][1], L[k][2]))
		_mat.set_shader_parameter("glide", Vector2(deg_to_rad(L.glide[0]), deg_to_rad(L.glide[1])))
		_mat.set_shader_parameter("beat", Vector2(deg_to_rad(L.beat[0]), deg_to_rad(L.beat[1])))
		_mat.set_shader_parameter("late", float(L.late))
		_mat.set_shader_parameter("through", float(L.through))
	return _mat


func _ready() -> void:
	if _mesh == null:
		_mesh = GullMesh.make()
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _mesh
	mm.instance_count = ROOM
	mm.visible_instance_count = 0
	mi = MultiMeshInstance3D.new()
	mi.name = "All"
	mi.multimesh = mm
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	mi.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)      # (else Godot would work it out again in every picture)
	add_child(mi)
	rules.top = _top
	rules.water = func(p: Vector2) -> float: return sea.height_at(p)
	rules.wind = Wind.way()


## A new game or another one loaded.
func clear() -> void:
	rules.forget()
	_own = {}
	_flock = {}
	_asked = {}
	_seats = []
	_houses = {}
	_todo = []
	_ground_of = -1
	_near_boats = []
	_seen = false
	_look = 0.0
	_show(0.0)


func _process(delta: float) -> void:
	var t := Time.get_ticks_usec()
	_all(delta)
	us = lerpf(us, Time.get_ticks_usec() - t, 0.03)
	FreezeLog.part("gulls", t)


func _all(delta: float) -> void:
	if f == null:
		f = _of.field
	var cam := get_viewport().get_camera_3d()
	if f == null or cam == null or not on():
		return
	var mid: Vector3 = cam.cur_target if "cur_target" in cam else cam.global_position - cam.global_basis.z * 40.0
	var eye := cam.global_position
	if eye.distance_to(mid) > float(Gulls.cfg.far[1]) + 40.0:     # high above it all: there are none, and nothing is asked
		if _seen or not rules.birds.is_empty():
			clear()
		return
	if rules.birds.is_empty() and not Gulls.by_day(DayLength.light(f.live_hour())):
		return
	var jumped := _eye.distance_to(eye) > 60.0
	_eye = eye
	if jumped:
		_seen = false
		_look = 0.0
	var dt := minf(delta, 0.1) * Sea.going()                    # they stand still in a pause, with the water
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_boats(mid)
		_heights()
	elif not _todo.is_empty():
		_buildings()
	_perches(mid, delta)
	_tell(dt, delta)
	rules.times = GameClock.times()
	var ready := _todo.is_empty()
	for k in rules.flocks.keys():                              # (nobody comes to a boat before it is known what stands round it)
		if not rules.has(k) and not (ready and rules.knows(rules.flocks[k].at, 700)):
			rules.flocks.erase(k)
			ready = false
	rules.step(dt, not _seen or jumped)
	if not rules.birds.is_empty():
		_seen = _seen or _look < 0.2
	_show(dt)


# ---------------------------------------------------------------- the boats

## Which boats have fish aboard just now, and which of them are nearest to the middle of the view; and where somebody lands fish from the shore. The same numbers as the badge over the boat.
func _boats(mid: Vector3) -> void:
	var by := {}
	var hour: float = f.live_hour()
	var C: Dictionary = Gulls.cfg
	var m := Vector2(mid.x, mid.z)
	var all := []
	if LiveFish.on() and Gulls.by_day(DayLength.light(hour)):
		var near_ := pow(float(C.far[1]), 2.0)
		for b in f.boats_node.get_children():
			if b.has_meta("house") and b.has_meta("home") and not b.is_queued_for_deletion():
				(by.get_or_add(str(b.get_meta("house")), []) as Array).append(b)
		var S: Dictionary = PlaceSound.gulls()
		for tid in LiveFish.towns:
			for L in LiveFish.towns[tid].get("plan", {}).get("landings", []):
				if not Gulls.fishy(L):
					continue
				if str(L.get("park", "")) == "shore":                    # a man with a rod: for as long as they are heard before his fish is ashore
					var at: Vector2 = L.at
					var t := float(L.get("ashore", L.hour))
					if at.distance_squared_to(m) < near_ and hour >= t - float(S.before) and hour <= t and not bool(L.get("landed", false)):
						all.append({"key": "line:" + str(L.house), "d": at.distance_to(m), "at": at, "n": int(C.line), "kind": "gozzo", "shore": true})
					continue
				var bs: Array = by.get(str(L.house).get_slice("#", 0), [])
				var whole := LiveFish.shown(L)
				for i in bs.size():
					var p: Vector3 = bs[i].position
					if Vector2(p.x, p.z).distance_squared_to(m) > near_:
						continue
					var n := LiveFish.aboard(L, hour, f.fishing_day().catch_hours_lately(bs[i]), whole / bs.size() + (1 if i < whole % bs.size() else 0))
					if n <= 0:
						continue
					var key := BoatWays.key_of(bs[i])
					var E = null
					for e in all:
						if e.key == key:
							E = e
					if E == null:
						all.append({"key": key, "d": Vector2(p.x, p.z).distance_to(m) * (0.75 if _flock.has(key) else 1.0), "node": bs[i], "fish": n, "kind": BigBoats.kind_of(bs[i])})
					else:
						E.fish += n                                        # (fish and tuna in one boat)
	all.sort_custom(func(a, b): return a.d < b.d)
	_flock = {}
	for e in all.slice(0, int(C.boats)):
		if e.has("fish"):
			e["n"] = Gulls.many(e.fish, e.key)
		_flock[e.key] = e
	# what else floats near by
	var were := {}
	for q in _near_boats:
		if is_instance_valid(q[0].node):
			were[q[0].node] = q[1]
	_near_boats = []
	if sea != null and not (_flock.is_empty() and rules.birds.is_empty()):
		var few: Array = rules.perches.values().map(func(P): return Vector2(P.at.x, P.at.z))
		var mids: Array = _flock.values().map(func(e): return e.at if e.has("at") else Vector2(e.node.position.x, e.node.position.z))
		for q in sea.floats:
			if not is_instance_valid(q.node) or float(q.half_len) < 1.5 or not q.node.is_visible_in_tree():
				continue
			var at := Vector2(q.base.origin.x, q.base.origin.z)
			if mids.any(func(w): return at.distance_squared_to(w) < 2000.0) or few.any(func(w): return at.distance_squared_to(w) < 260.0):
				var kind := BigBoats.kind_of(q.node)
				if kind.contains("gozzo"):
					kind = "gozzo" if f.boats_node.is_ancestor_of(q.node) else "gozzo_sail"
				var S: Dictionary = were.get(q.node, {"kind": kind if Gulls.cfg.keep.has(kind) else "other", "free": 2.0})      # (the same dictionary as long as the boat is near: the gulls keep it)
				S.merge({"at": at, "was": at, "bow": Vector2(q.base.basis.z.x, q.base.basis.z.z).normalized(), "moved": false}, true)
				_near_boats.append([q, S])
	rules.solids = _near_boats.map(func(q): return q[1])
	_solid = 0


## Every picture: where those boats are now, and how fast they go.
func _tell(dt: float, _delta: float) -> void:
	rules.flocks = {}
	for key in _flock:
		var e: Dictionary = _flock[key]
		if e.has("at"):
			rules.flocks[key] = {"at": e.at, "vel": Vector2.ZERO, "bow": Vector2(0, 1), "kind": "gozzo", "n": e.n, "shore": true}
			continue
		if not is_instance_valid(e.node) or e.node.is_queued_for_deletion():
			_look = 0.0
			var K: Dictionary = _own.get(key, {})                  # (drawn again just now: it stays where it was until the next look)
			if K.has("F"):
				rules.flocks[key] = K.F
			continue
		var t: Transform3D = e.node.transform
		var at := Vector2(t.origin.x, t.origin.z)
		var O: Dictionary = _own.get_or_add(key, {"at": at, "vel": Vector2.ZERO})
		if dt > 0.0001:
			var step: Vector2 = at - O.at
			if step.length() > 12.0:
				O.vel = Vector2.ZERO
				for b in rules.birds:                                  # put down somewhere else: they are there too
					if b.home == key:
						b.pos += Vector3(step.x, 0, step.y)
			elif step.length() / dt < 2.0 + 5.0 * GameClock.times():      # (quicker than any boat: it was only put right)
				O.vel = (O.vel as Vector2).lerp(step / dt, 1.0 - exp(-dt * 5.0))
			O.at = at
		O["F"] = {"at": at, "vel": O.vel, "bow": Vector2(t.basis.z.x, t.basis.z.z).normalized(), "kind": e.kind, "n": e.n, "side": _free_side(e.node)}
		rules.flocks[key] = O.F
	# the boats near by: a third of them each picture (none goes more than a hand's breadth meanwhile)
	_solid = (_solid + 1) % 3
	for i in range(_solid, _near_boats.size(), 3):
		var q: Array = _near_boats[i]
		if is_instance_valid(q[0].node):
			var t: Transform3D = q[0].base
			var S: Dictionary = q[1]
			S.at = Vector2(t.origin.x, t.origin.z)
			S.bow = Vector2(t.basis.z.x, t.basis.z.z).normalized()
			S.moved = S.at.distance_squared_to(S.was) > 0.05
			var side := _free_side(q[0].node)
			S.free = side if side != 0.0 else 2.0
	if _own.size() > 60:
		_own = {}


## The side of the mast where the sail is not: 1 port, -1 starboard, 0 = no sail is set.
static func _free_side(boat: Node3D) -> float:
	if not boat.has_meta(&"sailing"):
		return 0.0
	var s: Sailing = (boat.get_meta(&"sailing") as SailingBoat).rule
	return 0.0 if s.open < 0.05 else (-1.0 if s.side > 0.0 else 1.0)


# ---------------------------------------------------------------- what stands in the way

## How high the houses and buildings are, square by square. Looked at again when something was built or pulled down; the buildings a few a picture.
func _heights() -> void:
	var now := hash([f.plots.houses.size(), f.services.size(), f.plots.houses.map(func(h): return h.get("floors", 2)), f.services.map(func(s): return [s.at, s.has("site"), s.get("level", 1)])])
	if now != _ground_of and _todo.is_empty():
		_ground_of = now
		_houses_were = _houses
		_houses = {}
		for h in f.plots.houses:
			var box := Rect2(h.poly[0], Vector2.ZERO)
			for p in h.poly:
				box = box.expand(p)
			_stands(box.grow(0.8), float(h.get("floor_y", 0.0)) + float(h.get("floors", 2)) * 3.1 + 3.2)      # (the ridge, and its chimney)
		for n in f.services_node.get_children():
			if n is Node3D and n.has_meta("svc_at"):
				_todo.append(n)
		_todo.push_front(null)
	_buildings()


## The buildings, a few a picture. (The room that was known counts until all of them are done.)
func _buildings() -> void:
	var since := Time.get_ticks_usec()
	while not _todo.is_empty():
		var n = _todo.pop_back()
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			for c in n.find_children("*", "GeometryInstance3D", true, false):
				var box: AABB = c.global_transform * (c as GeometryInstance3D).get_aabb()
				if box.size.x < 60.0 and box.size.z < 60.0 and box.end.y > 1.6:
					_stands(Rect2(box.position.x, box.position.z, box.size.x, box.size.z), box.end.y)
		if _todo.is_empty() and _houses != _houses_were:
			rules.new_ground()
		if Time.get_ticks_usec() - since > 500:
			break


func _stands(box: Rect2, high: float) -> void:
	for x in range(floori(box.position.x / Gulls.CELL), floori(box.end.x / Gulls.CELL) + 1):
		for y in range(floori(box.position.y / Gulls.CELL), floori(box.end.y / Gulls.CELL) + 1):
			var k := Vector2i(x, y)
			_houses[k] = maxf(high, float(_houses.get(k, -INF)))


func _top(c: Vector2i) -> float:
	var h := -INF
	for x in 2:
		for y in 2:
			h = maxf(h, PlotField.height((c.x + x) * Gulls.CELL, (c.y + y) * Gulls.CELL))
	if h < -0.4:
		h = -INF
	elif h > 1.2:
		h += float(Gulls.cfg.fly.trees)
	return maxf(h, float(_houses.get(c, -INF)))


# ---------------------------------------------------------------- where one can sit

## Places near the view: looked for every two seconds, one dock, wall or roof a picture. A place that has changed (its house was made higher, its pier is gone) is no place any more, and whoever sat there flies up.
func _perches(mid: Vector3, delta: float) -> void:
	_perches_t -= delta
	if _perches_t <= 0.0:
		_perches_t = 2.0
		_seats = _places(Vector2(mid.x, mid.z))
		var keep := {}
		for s in _seats:
			keep[s[0]] = true
		for k in _asked.keys():
			if not keep.has(k):
				_asked.erase(k)
		_seats = _seats.filter(func(s): return not _asked.has(s[0]))
	if _todo.is_empty() and not _seats.is_empty():
		var s: Array = _seats.pop_front()
		_asked[s[0]] = (s[1] as Callable).call()
	_sit_t -= delta
	if _sit_t <= 0.0:
		_sit_t = 0.5
		var hour := DayLength.light(f.live_hour())            # (WINTER1: gulls go by the sun)
		rules.perches = {}
		for k in _asked:
			for P in _asked[k]:
				if rules.perches.size() < int(Gulls.cfg.sit.most) and Gulls.about(hour, float(P.own)):
					rules.perches[P.key] = P
					if P.has("roof") and _stands_yet(P):
						_on_tiles(P)
	for k in rules.perches.keys():
		if rules.perches[k].has("house") and not _stands_yet(rules.perches[k]):
			rules.perches.erase(k)
	# somebody comes by, or a boat: one of those that sit is asked, every fourth picture
	_pic = (_pic + 1) % 4
	if rules.birds.size() > 0 and _pic == 0:
		_watch = (_watch + 1) % rules.birds.size()
		var b: Gulls.Bird = rules.birds[_watch]
		if b.sits and b.mode in ["sit", "land"] and rules.perches.has(b.home) and _shy(rules.perches[b.home].at):
			rules.scare(b)


## Is the house it sits on still the one it came to?
func _stands_yet(P: Dictionary) -> bool:
	return is_instance_valid(P.house) and not P.house.is_queued_for_deletion() and P.house.is_visible_in_tree()


func _shy(at: Vector3) -> bool:
	var p := Vector2(at.x, at.z)
	var C: Dictionary = Gulls.cfg.sit
	for s in rules.solids:
		if s.moved and p.distance_to(s.at) < float(Gulls.cfg.keep[s.kind].hull[0]) + float(C.boat):
			return true
	if f.movers == null:
		return false
	var r := pow(float(C.shy), 2.0)
	for L in [f.movers._on_trips, f.movers.guests_quick]:
		for w: Walker in L:
			if w.at.distance_squared_to(p) < r and absf(w.y - at.y) < 3.0 and not w.still:
				return true
	for g in f.movers.guests:
		var w: Dictionary = g.get("w", {})
		if w.has("at") and (w.at as Vector2).distance_squared_to(p) < r and absf(float(w.get("y", at.y)) - at.y) < 3.0:
			return true
	return false


## [[key, what finds the perches on it], ..] for the docks, piers, breakwalls and the houses by the fish stall that are near enough.
func _places(mid: Vector2) -> Array:
	var out := []
	var C: Dictionary = Gulls.cfg.sit
	var far := float(C.near)
	var houses := {}
	for s in f.services:
		if s.has("site") or (s.at as Vector2).distance_to(mid) > far:
			continue
		var kind := str(s.kind)
		if kind in ["dock", "pier"]:
			out.append(["%s %s %s %s" % [kind, s.at, s.get("dir"), s.get("n")], _on_pier.bind(s)])
		elif kind == "breakwall" and s.has("pts"):
			out.append(["wall %s" % hash([s.pts, s.get("side")]), _on_wall.bind(s)])
		elif kind in C.stalls:
			var near := []
			for h in f.plots.houses:
				var d := (h.m as Vector2).distance_to(s.at)
				if d < float(C.round) and str(h.get("kind", "")) != "annex" and f.house_nodes.has(h.key):
					near.append([d + absi(hash([h.m, "gull"])) % 9, h])
			near.sort_custom(func(a, b): return a[0] < b[0])
			for e in near.slice(0, _between(C.ridge, s.at)):
				houses[e[1].key] = e[1]
	for k in houses:
		var n: Node3D = f.house_nodes[k]
		out.append(["roof %d" % n.get_instance_id(), _on_roof.bind(houses[k], n)])
	return out


static func _between(two: Array, at: Vector2) -> int:
	return int(two[0]) + absi(hash([at, "how many gulls"])) % (int(two[1]) - int(two[0]) + 1)


## Rail posts: the highest spots of the rails as they are drawn.
func _on_pier(s: Dictionary) -> Array:
	var spots := []
	for n in f.services_node.get_children():
		if n is Node3D and n.has_meta("svc_at") and n.get_meta("svc_at") == s.at and not n.is_queued_for_deletion():
			for c in n.find_children("Rail*", "MeshInstance3D", true, false):
				if c.mesh != null and c.is_visible_in_tree():
					for p: Vector3 in tips(c.mesh):
						spots.append(c.global_transform * p)
	for n in f.services_node.get_children():                    # not under the eaves or against the wall of a house on the pier
		if spots.is_empty() or not (n is Node3D and n.has_meta("svc_at")) or n.get_meta("svc_at") == s.at or n.is_queued_for_deletion() or (n.get_meta("svc_at") as Vector2).distance_to(Vector2(spots[0].x, spots[0].z)) > 60.0:
			continue
		for c in n.find_children("*", "GeometryInstance3D", true, false):
			var box: AABB = (c.global_transform * (c as GeometryInstance3D).get_aabb()).grow(0.3)
			if box.size.x < 40.0 and box.size.z < 40.0:
				spots = spots.filter(func(p): return p.y + 0.8 > box.end.y or not box.has_point(p))
	return _pick(spots, _between(Gulls.cfg.sit.pier, s.at), s.at + (s.get("dir", Vector2.ZERO) as Vector2) * 60.0, s.at)


## The outer edge of a breakwall's top, most of them near its end.
func _on_wall(s: Dictionary) -> Array:
	var pts := PackedVector2Array(s.pts)
	var W: BreakwallWay = f.breakwalls()
	var side := 0.0
	for e in W.all():
		if e[0] == s:
			side = float(e[1].get("side", 0.0))
	if side == 0.0:
		side = BreakwallStone.harbour_side(pts, func(_p: Vector2) -> float: return 0.5)
	var spots := []
	var long := BreakwallWay._length(pts)
	BreakwallStone.ready()
	var half := float(BreakwallStone.cfg.top_out)
	StoneWall.ready()
	var up := 0.03 + float(StoneWall.w().cap.lift)              # on the flat stones along the edge
	var m := long - 0.6
	while m > maxf(2.0, long - 26.0):
		var p := BreakwallWay.at(pts, m)
		var d := (BreakwallWay.at(pts, m + 0.3) - BreakwallWay.at(pts, m - 0.3)).normalized()
		var q := p + Vector2(-d.y, d.x) * side * (half - 0.2)      # (the harbour is at Vector2(y, -x) * side: BreakwallStone.harbour_side)
		var y := maxf(W.y_at(q), W.y_at(p))                      # (its very edge may lie beside what counts as its paving)
		if y > -INF:
			spots.append(Vector3(q.x, y + up, q.y))
		m -= 1.1
	return _pick(spots, _between(Gulls.cfg.sit.wall, s.at), pts[-1], s.at)


## The ridge of a house, away from its chimney.
func _on_roof(h: Dictionary, n: Node3D) -> Array:
	if not is_instance_valid(n):
		return []
	var far: MeshInstance3D = n.find_child("RoofTilesFar", true, false)
	if far == null or far.mesh == null:
		return []
	var ends := tips(far.mesh)
	if ends.is_empty():
		return []
	var a: Vector3 = ends[0]
	var b: Vector3 = ends[0]
	for p: Vector3 in ends:
		for q: Vector3 in ends:
			if p.distance_to(q) > a.distance_to(b):
				a = p
				b = q
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([h.m, "ridge"])
	var u := rng.randf_range(0.1, 0.28)
	var at := a.lerp(b, u if rng.randf() < 0.5 else 1.0 - u)
	if a.distance_to(b) < 2.0:
		at = a
	var pot: MeshInstance3D = n.find_child("Chimney", true, false)
	if pot != null and Vector2(pot.position.x, pot.position.z).distance_to(Vector2(at.x, at.z)) < 0.9:
		at = a if a.distance_to(pot.position) > b.distance_to(pot.position) else b
	var P := _pick([far.global_transform * (at + Vector3(0, 0.13, 0))], 1, h.m, h.m)
	for e in P:
		e["house"] = n
		e["roof"] = far.global_transform * at
	return P


## On the ridge tiles as they are drawn: those are made only when the camera comes near (roof_tiles.gd), so this is asked again until they are there.
func _on_tiles(P: Dictionary) -> void:
	var tiles: MeshInstance3D = P.house.find_child("RoofTilesNear", true, false)
	if tiles == null or tiles.mesh == null:
		return
	var at: Vector3 = tiles.global_transform.affine_inverse() * (P.roof as Vector3)
	P.erase("roof")
	var T := tiles.mesh.generate_triangle_mesh()
	if T == null:
		return
	var best := -INF
	for d in [Vector3.ZERO, Vector3(0.05, 0, 0), Vector3(-0.05, 0, 0), Vector3(0, 0, 0.05), Vector3(0, 0, -0.05)]:      # (as wide as its feet: one spot alone can fall between two tiles)
		var hit: Dictionary = T.intersect_ray(at + d + Vector3(0, 3, 0), Vector3.DOWN)
		if not hit.is_empty() and absf(hit.position.y - at.y) < 0.5:
			best = maxf(best, hit.position.y)
	if best > -INF:
		P.at.y = (tiles.global_transform * Vector3(at.x, best, at.z)).y


## The highest spots of a mesh (its corners within 2 cm of the top, those within 30 cm of each other as one).
static func tips(mesh: Mesh) -> Array:
	if not _tips.has(mesh):
		var top := -INF
		var v := mesh.get_faces()
		for p in v:
			top = maxf(top, p.y)
		var L := []                                                # [sum, how many]
		for p in v:
			if p.y > top - 0.02:
				var hit := false
				for e in L:
					if (e[0] / e[1] as Vector3).distance_to(p) < 0.3:
						e[0] += p
						e[1] += 1.0
						hit = true
						break
				if not hit and L.size() < 24:
					L.append([p, 1.0])
		_tips[mesh] = L.map(func(e): return Vector3(e[0].x / e[1], top, e[0].z / e[1]))
	return _tips[mesh]


## n of these spots, not beside each other, sooner those near `to`; and for each a free way down to it through the air.
func _pick(spots: Array, n: int, to: Vector2, seed_at: Vector2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_at, "perch"])
	var by := spots.map(func(p): return [Vector2(p.x, p.z).distance_to(to) + rng.randf() * 14.0, p])
	by.sort_custom(func(a, b): return a[0] < b[0])
	var out := []
	for e in by:
		if out.size() >= n:
			break
		var p: Vector3 = e[1]
		if out.any(func(o): return (o.at as Vector3).distance_to(p) < 1.6):
			continue
		var from := _air(p, rng)
		if from == Vector3.INF:
			continue
		var w := Wind.way()
		out.append({"key": "sit %.1f %.1f" % [p.x, p.z], "at": p, "from": from, "yaw": atan2(-w.x, -w.y) + rng.randf_range(-0.9, 0.9), "own": rng.randf()})
	return out


## A spot in the open, some metres off and higher, from which nothing is in the way down to p.
func _air(p: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var best := Vector3.INF
	var least := INF
	var a0 := rng.randf() * TAU
	for i in 8:
		var d := Vector2.from_angle(a0 + TAU * i / 8.0) * 7.0
		var q := Vector2(p.x, p.z) + d
		var y := maxf(p.y + 4.5, rules.low(q) + 0.4)
		if y > p.y + 11.0 or y >= least:
			continue
		var free := true
		for k in range(2, 5):                                       # (the last metres are over what it sits on)
			var w := Vector2(p.x, p.z) + d * k / 5.0
			free = free and lerpf(p.y, y, k / 5.0) > _top(Vector2i(floori(w.x / Gulls.CELL), floori(w.y / Gulls.CELL))) - 2.0
		if free:
			least = y
			best = Vector3(q.x, y, q.y)
	return best


# ---------------------------------------------------------------- the drawing

func _show(_dt: float) -> void:
	var n := 0
	var F: Array = Gulls.cfg.far
	for b in rules.birds:
		if n >= ROOM or b.fade <= 0.0:
			continue
		var there: float = b.fade * (1.0 - smoothstep(float(F[0]), float(F[1]), _eye.distance_to(b.pos)))
		if there <= 0.01:
			continue
		mm.set_instance_transform(n, rules.stands(b))
		mm.set_instance_custom_data(n, Color(b.phase, b.amp, b.fold, there))
		mm.set_instance_color(n, Color(0.5 + b.head / 3.6, b.legs, clampf(absf(b.bank) * 0.5, 0.0, 1.0), b.shade))
		n += 1
	mm.visible_instance_count = n
	mi.visible = n > 0
