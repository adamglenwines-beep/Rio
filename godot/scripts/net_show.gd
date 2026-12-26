class_name NetShow
extends RefCounted
## H2: draws the man of a fishing gozzo while he throws his round net and hauls it in, the net itself, the drops, the rings on the water, the fish
## in the crate and the child who watches (kit/props/gozzo/net.res, made by tools/bake_net.gd). One of these for each fishing boat (rig()). When he
## throws is decided in scripts/net_throw.gd; numbers: data/net.json. The movement was made beforehand: textures say where every point of him and of
## the net is at some 300 moments, and the graphics card runs a smooth curve through the four round now. Both use the same numbers, so his hands
## stay on the net. Off (--nonet): he sits with his oars laid in, as in H1.

static var parts := {}
static var _man_look: ShaderMaterial
static var _net_look: ShaderMaterial
static var _net_dry: ShaderMaterial    # the same without its picture under water, while none of it is in the water
static var _drop_look: ShaderMaterial
static var _fish_look: ShaderMaterial
static var _child_look: ShaderMaterial
static var _oar_look: ShaderMaterial
static var _rings: Array = []          # [where in the world, when, metres wide, how strong, where it began, its shape, how long it lasts]
static var _clock := 0.0               # real seconds, standing still while the game is paused
static var _ticked := -1
static var _fed := -1
static var open := Callable()          # is there open, deep water at this place (Vector2 -> bool); PlotField says

var throw: NetThrow
var man: MeshInstance3D
var net: MeshInstance3D
var drops: MeshInstance3D
var fish: MeshInstance3D
var child: MeshInstance3D
var oars: MeshInstance3D               # his two oars while they are on their way in or out
var _out := -1.0                       # how far they are out (0 to 1); -1: they are not on their way
var _boat: Node3D
var _full := -1.0
var _was_out := -1.0
var _up := false                       # is he on his feet with the net
var _pose := -2.0                      # the moment drawn
var _rest := Transform3D()             # where the boat lies while it fishes
var _off := Vector2.ZERO               # how far it is drawn from where the day's clock has it, and how much turned
var _turn := 0.0
var _drawn := Vector3.INF              # where it was drawn last (x, z, yaw)
var _at := Vector2.INF                 # where the day's clock had it last
var _fishing := false
var may := true                        # there is room for his net at one side of the boat or another
var _aim := 0.0                        # how far the boat turns so that he throws over open water, and how far it has
var _aimed := 0.0
var _held := false                     # it waited for the net and is behind its course
var _since := 0.0
var _water := Vector3.ZERO
var _rocks := false


static func ready() -> void:
	if not parts.is_empty():
		return
	NetThrow.ready()
	GozzoNew.ready()
	parts = (load("res://kit/props/gozzo/net.res") as Resource).get_meta("net")
	var L: Dictionary = NetThrow.cfg.look
	_man_look = ShaderMaterial.new()
	_man_look.shader = load("res://shaders/net_man.gdshader")
	_man_look.set_shader_parameter("colour", load("res://kit/people/man_c.webp"))
	_man_look.set_shader_parameter("bumps", load("res://kit/people/man_n.webp"))
	_man_look.set_shader_parameter("places", parts.places)
	_man_look.set_shader_parameter("turns", parts.turns)
	_man_look.set_shader_parameter("points", int(parts.man_points))
	_net_look = ShaderMaterial.new()
	_net_look.shader = load("res://shaders/net_cord.gdshader")
	var under := ShaderMaterial.new()
	under.shader = load("res://shaders/net_under.gdshader")
	for m: ShaderMaterial in [_net_look, under]:
		m.set_shader_parameter("places", parts.net_places)
		m.set_shader_parameter("points", int(parts.net_points))
		m.set_shader_parameter("net_rows", float(parts.NR))
		m.set_shader_parameter("net_round", float(parts.NS))
		m.set_shader_parameter("reach", float(parts.reach))
		m.set_shader_parameter("tan_", _colour(L.cord))
		m.set_shader_parameter("far_cover", float(L.far_cover))
	_net_look.set_shader_parameter("line_colour", _colour(L.line))
	_net_look.set_shader_parameter("lead_colour", _colour(L.lead))
	under.set_shader_parameter("murk", float(L.depth))
	under.set_shader_parameter("seen", float(L.near))
	_net_dry = _net_look.duplicate()
	_net_look.next_pass = under
	_drop_look = ShaderMaterial.new()
	_drop_look.shader = load("res://shaders/net_drops.gdshader")
	_fish_look = ShaderMaterial.new()
	_fish_look.shader = load("res://shaders/net_fish.gdshader")
	_fish_look.set_shader_parameter("colour", load("res://kit/props/gozzo/gozzo_c.webp"))
	_fish_look.set_shader_parameter("bumps", load("res://kit/props/gozzo/gozzo_n.webp"))
	_child_look = ShaderMaterial.new()
	_child_look.shader = load("res://shaders/net_child.gdshader")
	_child_look.set_shader_parameter("colour", load("res://kit/props/gozzo/child_c.webp"))
	_child_look.set_shader_parameter("bumps", load("res://kit/props/gozzo/child_n.webp"))
	_child_look.set_shader_parameter("neck", parts.neck)
	_oar_look = ShaderMaterial.new()
	_oar_look.shader = load("res://shaders/oar_go.gdshader")
	_oar_look.set_shader_parameter("colour", load("res://kit/props/gozzo/gozzo_c.webp"))
	_oar_look.set_shader_parameter("bumps", load("res://kit/props/gozzo/gozzo_n.webp"))
	_oar_look.set_shader_parameter("wood", float(Rowing.cfg.look.wood))
	(parts.oar as ArrayMesh).surface_set_material(0, _oar_look)
	(parts.boat as ArrayMesh).surface_set_material(0, GozzoNew.paint())
	(parts.boat as ArrayMesh).set_meta("hull_skin", GozzoNew.parts.skin)   # the sea is kept out of it as out of the other
	(parts.man as ArrayMesh).surface_set_material(0, _man_look)
	(parts.net as ArrayMesh).surface_set_material(0, _net_look)
	(parts.drops as ArrayMesh).surface_set_material(0, _drop_look)
	(parts.fish as ArrayMesh).surface_set_material(0, _fish_look)
	(parts.child as ArrayMesh).surface_set_material(0, _child_look)


## A new game, or a load: no ring of the old town's nets stays on the water.
static func reset() -> void:
	_rings = []
	NetThrow.all = []


static func _colour(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


## A fishing boat gets its net: the hull without the painted heap, the crate on the side away from the child, and the net itself.
static func rig(boat: Node3D, crew: GozzoNew, place: int) -> NetShow:
	ready()
	var s := NetShow.new()
	var L: Dictionary = NetThrow.cfg.look
	var sooner := float(Rowing.cfg.look.lighter.crew)
	s._boat = boat
	s.throw = NetThrow.new(place, parts.times)
	crew.rowing.oars_seconds = float(NetThrow.cfg.trip.oars_seconds)
	crew.rowing.oars_within = float(NetThrow.cfg.trip.oars_within)
	(boat.get_node("Hull") as MeshInstance3D).mesh = parts.boat
	s.man = GozzoNew._mesh(boat, "NetMan", parts.man, sooner)
	s.net = GozzoNew._mesh(boat, "Net", parts.net, 1.0)
	s.drops = GozzoNew._mesh(boat, "Drops", parts.drops, 1.0)
	s.fish = GozzoNew._mesh(boat, "Fish", parts.fish, sooner)
	s.oars = GozzoNew._mesh(boat, "OarsGo", parts.oar, sooner)
	s.child = crew.child
	s.child.mesh = parts.child
	for mi: MeshInstance3D in [s.man, s.net, s.drops, s.fish, s.oars]:
		mi.set_meta("not_hull", true)
	for mi: MeshInstance3D in [s.net, s.drops]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.man.visible = false
	s.drops.visible = false
	s.oars.visible = false
	s.oars.visibility_range_end = float(Rowing.cfg.look.crew_seen)
	s.fish.visible = false
	s.man.visibility_range_end = float(Rowing.cfg.look.crew_seen)
	s.drops.visibility_range_end = float(L.drops)
	s.fish.visibility_range_end = float(L.near)
	s.man.set_instance_shader_parameter("pick", GozzoNew.clothes(place))
	s._draw()
	return s


## The boat is at its mooring, nobody aboard.
func ashore() -> void:
	throw.ashore()
	_fishing = false
	_off = Vector2.ZERO
	_turn = 0.0
	_drawn = Vector3.INF
	_draw()


## The boat was drawn again while it was out: he goes on where he was in his throw.
func take_over(was: NetShow) -> void:
	throw = was.throw
	for k in ["_rest", "_off", "_turn", "_drawn", "_at", "_fishing", "may", "_aim", "_aimed", "_held", "_since"]:
		set(k, was.get(k))
	_draw()


## The rings' clock: once a frame, whichever boat comes first (T3-net: a tartana's net makes rings as well).
static func tick(seconds: float) -> void:
	if _ticked != Engine.get_process_frames():
		_ticked = Engine.get_process_frames()
		_clock += seconds


## T3-net: a round ring on the water at `where` of any boat (its own metres), so wide and so strong.
static func ring_at(boat: Node3D, where: Vector2, wide: float, strong: float) -> void:
	NetThrow.ready()
	var p := boat.transform * Vector3(where.x, 0.0, where.y)
	_rings.append([Vector2(p.x, p.z), _clock, wide, strong, Vector2.ZERO, Vector4.ZERO, float(NetThrow.cfg.water.lasts if wide > 1.0 else NetThrow.cfg.water.pull_lasts)])


## Every frame the boat is out. left: real seconds until it has to leave its fishing place. True while he is on his feet with the net (or getting up).
func go(state: String, left: float, settled: bool, seconds: float) -> bool:
	tick(seconds)
	throw.at = Vector2(_boat.position.x, _boat.position.z)
	var was := throw.t
	throw.go(state == "fishing" and may, left, settled and absf(_aim - _aimed) < deg_to_rad(float(NetThrow.cfg.boat.aim)) * 2.0, seconds)   # (the boat may still swing a little while he gets up)
	if throw.t != was:
		if throw.t > was and was >= 0.0:
			_splash(was, throw.t)
		_draw()
	return throw.busy()


func _splash(from: float, to: float) -> void:
	var W: Dictionary = NetThrow.cfg.water
	var land := float(parts.times.land)
	if from < land and to >= land:
		_ring(parts.middle, float(parts.wide), float(W.strong), parts.first, parts.shape)
	for p in parts.pulls:
		if from < float(p[0]) and to >= float(p[0]):
			_ring(Vector2(p[1], p[2]), 0.05, float(W.pull))


## first: which way the net's edge touched the water first (the boat's metres), as long as the seconds until it was in all round.
## shape: how much wider or narrower than round it is (water.gdshader ring_shape), in the boat's frame.
func _ring(where: Vector2, wide: float, strong: float, first := Vector2.ZERO, shape := Vector4.ZERO) -> void:
	var p := _boat.transform * Vector3(where.x, 0.0, where.y)
	var way := _boat.transform.basis * Vector3(first.x, 0.0, first.y)
	var a := atan2(-_boat.transform.basis.x.z, _boat.transform.basis.x.x)
	var two := Vector2(shape.x, shape.y).rotated(-2.0 * a)
	var three := Vector2(shape.z, shape.w).rotated(-3.0 * a)
	_rings.append([Vector2(p.x, p.z), _clock, wide, strong, Vector2(way.x, way.z), Vector4(two.x, two.y, three.x, three.y), float(NetThrow.cfg.water.lasts if wide > 1.0 else NetThrow.cfg.water.pull_lasts)])


## The rings, handed to the sea once a frame: the nearest to the eye if there are more than it can hold.
static func feed(sea: Sea, eye: Vector3) -> void:
	if _fed == Engine.get_process_frames() or sea.mat == null:
		return
	if not NetThrow.on():                                      # the switch was turned off: no ring stays behind on the water
		_rings.clear()
	_fed = Engine.get_process_frames()
	var e := Vector2(eye.x, eye.z)
	var list := _rings
	if not _rings.is_empty():                                  # the small ones, where he pulls, only from close by and not so long: every ring is asked for by every bit of sea in the box
		var W: Dictionary = NetThrow.cfg.water
		_rings = _rings.filter(func(r): return _clock - r[1] < float(r[6]))
		list = _rings.filter(func(r): return Vector3(r[0].x, 0.0, r[0].y).distance_squared_to(eye) < (pow(float(W.pull_seen), 2.0) if float(r[2]) < 1.0 else pow(float(NetThrow.cfg.look.seen), 2.0)))
	if list.size() > 24:
		list = list.duplicate()
		list.sort_custom(func(a, b): return e.distance_squared_to(a[0]) < e.distance_squared_to(b[0]))
		list = list.slice(0, 24)
	var n := list.size()
	if n == 0 and sea.mat.get_meta("rings", 0) == 0:
		return
	sea.mat.set_meta("rings", n)
	var at := PackedVector4Array()
	var wide := PackedVector2Array()
	var first := PackedVector2Array()
	var shape := PackedVector4Array()
	at.resize(24)
	wide.resize(24)
	first.resize(24)
	shape.resize(24)
	var low := Vector2.INF
	var high := -Vector2.INF
	for i in n:
		var r: Array = list[i]
		var reach := Vector2.ONE * (float(r[2]) * 1.5 + 1.0 + 0.92 * (_clock - float(r[1])))   # (as ring_size below)
		low = low.min((r[0] as Vector2) - reach)
		high = high.max((r[0] as Vector2) + reach)
		at[i] = Vector4(r[0].x, r[0].y, _clock - r[1], r[3] * (1.0 - smoothstep(r[6] * 0.7, r[6], _clock - r[1])))
		wide[i] = Vector2(r[2], pow(float(r[2]) + 1.0 + 0.92 * (_clock - float(r[1])), 2.0))   # (0.92: ring_speed and how it spreads)
		first[i] = r[4]
		shape[i] = r[5]
	sea.mat.set_shader_parameter("ring_count", n)
	sea.mat.set_shader_parameter("ring_box", Vector4(low.x, low.y, high.x, high.y) if n > 0 else Vector4.ZERO)
	sea.mat.set_shader_parameter("rings", at)
	sea.mat.set_shader_parameter("ring_size", wide)
	sea.mat.set_shader_parameter("ring_first", first)
	sea.mat.set_shader_parameter("ring_shape", shape)


## The four moments round t and how much each counts: a smooth curve through them that never leaves its own part of the movement.
static func moment(t: float) -> Array:
	var at: PackedFloat32Array = parts.at
	var P: PackedInt32Array = parts.parts
	var a := 0
	var z := P[1]
	if t >= float(parts.times.end):
		a = P[3]
		z = P[4] - 1
	elif t >= float(parts.times.lay):
		a = P[2]
		z = P[3] - 1
	elif t >= float(parts.times.up):
		a = P[1]
		z = P[2] - 1
	t = clampf(t, at[a], at[z])
	var i := a
	var hi := z
	while hi - i > 1:
		var mid := (i + hi) / 2
		if at[mid] <= t:
			i = mid
		else:
			hi = mid
	var k := Vector4i(maxi(i - 1, a), i, i + 1, mini(i + 2, z))
	var h := at[i + 1] - at[i]
	var u := (t - at[i]) / h
	var h0 := at[i] - at[k.x]
	var h2 := at[k.w] - at[i + 1]
	var w := Vector4(0.0, 2.0 * u * u * u - 3.0 * u * u + 1.0, 3.0 * u * u - 2.0 * u * u * u, 0.0)
	var s := (u * u * u - 2.0 * u * u + u) * h              # the slope at the moment before
	if h0 <= 0.0:
		w.z += s / h
		w.y -= s / h
	else:
		w.z += s / h * h0 / (h0 + h)
		w.y += s * (-1.0 / h * h0 / (h0 + h) + 1.0 / h0 * h / (h0 + h))
		w.x -= s / h0 * h / (h0 + h)
	s = (u * u * u - u * u) * h                              # and at the one after
	if h2 <= 0.0:
		w.z += s / h
		w.y -= s / h
	else:
		w.w += s / h2 * h / (h + h2)
		w.z += s * (-1.0 / h2 * h / (h + h2) + 1.0 / h * h2 / (h + h2))
		w.y -= s / h * h2 / (h + h2)
	return [Vector4(k), w]


static func _curve(a: PackedFloat32Array, t: float) -> float:
	var x := clampf(t * float(parts.fps), 0.0, a.size() - 1.001)
	return lerpf(a[int(x)], a[int(x) + 1], x - int(x))


## The oars are on their way: 0 = laid in, 1 = out and he is ready to row; -1 = they are not. dip: GozzoNew.dip.
func put(out: float, dip := Vector2.ZERO) -> void:
	if out != _out:
		_out = out
		_draw()
	if _out >= 0.0:
		oars.set_instance_shader_parameter("dip", dip)


## He lays the oars in or puts them out: he and they as they are at that moment (the net lies where it is).
func _handle() -> void:
	oars.visible = _out >= 0.0
	if _out < 0.0:
		return
	var W: Dictionary = parts.times
	var m := moment(lerpf(float(W.end), float(W.out), _out))
	man.set_instance_shader_parameter("rows", m[0])
	man.set_instance_shader_parameter("part", m[1])
	var O: Array = parts.oars
	var x := _out * (O.size() - 1)
	var i := mini(int(x), O.size() - 2)
	for s in 2:
		for k in 3:
			var v: Vector3 = (O[i][s][k] as Vector3).lerp(O[i + 1][s][k], x - i)
			oars.set_instance_shader_parameter(["from_", "way_", "broad_"][k] + ("a" if s == 0 else "b"), v if k == 0 else v.normalized())


func _draw() -> void:
	var t := throw.t
	var up := t >= 0.0
	_handle()
	if man.visible != (up or _out >= 0.0):
		man.visible = up or _out >= 0.0
	if _up != up:
		_up = up
		net.visibility_range_end = float(NetThrow.cfg.look.seen) if up else float(NetThrow.cfg.look.rests)
	if maxf(t, 0.0) != _pose or _was_out != _out:
		_was_out = _out
		_pose = maxf(t, 0.0)
		var m := moment(_pose)
		for mi: MeshInstance3D in ([man, net] if up else [net] if _out >= 0.0 else [man, net]):
			mi.set_instance_shader_parameter("rows", m[0])
			mi.set_instance_shader_parameter("part", m[1])
		var T: Dictionary = parts.times
		var follow := smoothstep(float(T.release) + 0.35, float(T.land) - 0.05, t) * (1.0 - smoothstep(float(T.lift) + 1.0, float(T.lift) + 2.5, t))
		var soaked := 0.45 if throw.thrown > 0 else 0.0
		if t > float(T.land):
			soaked = lerpf(1.0, 0.45, smoothstep(float(T.lift) + 3.0, float(T.end), t))
		var sea := up and t > float(T.release) and t < float(T.shake)
		if sea == (net.material_override != null):
			net.material_override = null if sea else _net_dry
		net.set_instance_shader_parameter("wet", Vector2(follow, soaked))
		var splash := up and (t > float(T.release) and t < float(T.land) + 1.6 or t > float(T.lift) - 1.5 and t < float(T.lay))
		drops.visible = splash
		if splash:
			drops.set_instance_shader_parameter("now", t)
		var c: PackedVector2Array = parts.look
		var x := clampf(_pose * float(parts.fps), 0.0, c.size() - 1.001)
		child.set_instance_shader_parameter("look", c[int(x)].lerp(c[int(x) + 1], x - int(x)) * float(NetThrow.cfg.look.child) * (1.0 if up else 0.0))
		var over: PackedVector2Array = parts.lean                # and how he leans: back from the net and the oars, over to the crate when the fish fall
		x = clampf((lerpf(float(T.end), float(T.out), _out) if _out >= 0.0 and not up else _pose) * float(parts.fps), 0.0, over.size() - 1.001)
		child.set_instance_shader_parameter("lean", over[int(x)].lerp(over[int(x) + 1], x - int(x)) * float(NetThrow.cfg.look.lean) * (1.0 if up or _out >= 0.0 else 0.0))
	var F: Array = NetThrow.cfg.boat.fill
	var full := float(F[mini(throw.thrown, F.size() - 1)])
	if up and t < float(parts.times.lay):
		full = lerpf(full, float(F[mini(throw.thrown + 1, F.size() - 1)]), _landed(t))
	if full != _full:
		_full = full
		fish.visible = full > 0.0
		fish.set_instance_shader_parameter("full", full)


## How many of the fish he shakes out have fallen into the crate by now (0 to 1).
static func _landed(t: float) -> float:
	var L: PackedFloat32Array = parts.landed
	return float(L.bsearch(t, false)) / L.size()


## Is it still waiting for its net, or behind its course because it did: the day was made faster in the middle of a throw.
func behind() -> bool:
	return _held or throw.wet()


## He looks where there is room for his net: the water beside the boat open and deep, no other boat in it. The boat turns that way, as little as it can.
func _look_round() -> void:
	var wide := float(parts.wide) + 0.6
	var near := []
	for w in NetThrow.all:
		var o: NetThrow = w.get_ref()
		if o != null and o != throw and o.at.distance_to(throw.at) < 20.0:
			near.append(o.at)
	may = false
	for k in 16:
		var turn := deg_to_rad(22.5) * ((k + 1) / 2) * (1 if k % 2 == 1 else -1)
		var t := Transform3D(Basis(Vector3.UP, turn) * _rest.basis, _rest.origin)
		var c := t * Vector3(parts.middle.x, 0.0, parts.middle.y)
		var mid := Vector2(c.x, c.z)
		if near.any(func(q): return mid.distance_to(q) < wide + 3.6):
			continue
		if not open.is_valid() or bool(open.call(mid, wide)):
			may = true
			_aim = turn
			return


## Where the boat is drawn. t: where the day's clock has it. While it fishes it lies nearly still, so that the net stays where it fell; it does not
## leave before the net is in; then it comes round to its course by degrees.
func place(t: Transform3D, state: String, seconds: float) -> Transform3D:
	var B: Dictionary = NetThrow.cfg.boat
	var at := Vector2(t.origin.x, t.origin.z)
	var yaw := atan2(t.basis.z.x, t.basis.z.z)
	var fresh := _drawn == Vector3.INF or _at.distance_to(at) > 25.0      # (seen for the first time, or the day was set to another hour)
	_at = at
	if fresh:
		if throw.busy():
			throw.ashore()
			_draw()
		_off = Vector2.ZERO
		_turn = 0.0
	if state == "fishing" or throw.busy() and not fresh:
		if not _fishing:
			_fishing = true
			_since = 0.0
			_aimed = 0.0
			_rest = t if fresh else Transform3D(Basis(Vector3.UP, wrapf(_drawn.z - yaw, -PI, PI)) * t.basis, Vector3(_drawn.x, t.origin.y, _drawn.y))
			_look_round()
		if state == "fishing":
			_since += seconds
			_aimed = move_toward(_aimed, _aim, deg_to_rad(float(B.aim)) * seconds)
		_held = state != "fishing"
		var a := TAU * _since / float(B.sway_seconds)
		var out := _rest
		out.origin += _rest.basis.z * float(B.sway) * sin(a)
		out.basis = Basis(Vector3.UP, _aimed + deg_to_rad(float(B.sway_turn)) * sin(a * 0.7)) * _rest.basis
		var oy := atan2(out.basis.z.x, out.basis.z.z)
		_off = Vector2(out.origin.x, out.origin.z) - at
		_turn = wrapf(oy - yaw, -PI, PI)
		_drawn = Vector3(out.origin.x, out.origin.z, oy)
		return out
	_fishing = false
	if _off != Vector2.ZERO or _turn != 0.0:
		_off = _off.move_toward(Vector2.ZERO, maxf(float(B.catch_up), _off.length() / 6.0) * seconds)
		if fresh or _drawn == Vector3.INF:
			_turn = 0.0
		else:                                                 # his bow comes round at its own speed, whatever the course does
			var now := wrapf(_drawn.z - yaw, -PI, PI)
			_turn = move_toward(now, 0.0, deg_to_rad(float(B.turn)) * seconds)
		t.basis = Basis(Vector3.UP, _turn) * t.basis
		t.origin += Vector3(_off.x, 0.0, _off.y)
	_held = _held and (_off.length() > 0.15 or absf(_turn) > 0.1)          # (so that it comes to its mooring, however fast the day runs, and is not put there)
	_drawn = Vector3(at.x + _off.x, at.y + _off.y, yaw + _turn)
	return t


## Once the sea has lifted the boats: how the water lies where the net is, and how the boat rocks with him.
func ride(sea: Sea) -> void:
	if not throw.busy():
		if _rocks:
			_rocks = false
			sea.set_float_sway(_boat, Vector2.ZERO)
		return
	_rocks = true
	var k := float(NetThrow.cfg.boat.rock)
	sea.set_float_sway(_boat, Vector2(-_curve(parts.roll, throw.t), _curve(parts.pitch, throw.t)) * deg_to_rad(k))
	if throw.t < float(parts.times.release) or throw.t > float(parts.times.lift) + 4.0:
		return
	var t := _boat.transform
	var back := t.affine_inverse()
	var mid: Vector2 = parts.middle
	# where the net is: out where it fell, and later beside the boat, where it comes up; half: how far round that place the water is asked for
	var u := smoothstep(float(parts.times.sunk), float(parts.times.haul), throw.t)
	var c := Vector2(mid.x, mid.y).lerp(Vector2(2.0, mid.y), u)
	var half := lerpf(2.1, 0.8, u)
	var h := PackedFloat32Array()
	for d: Vector2 in [Vector2.ZERO, Vector2(half, 0), Vector2(-half, 0), Vector2(0, half), Vector2(0, -half)]:
		var g := t * Vector3(c.x + d.x, 0, c.y + d.y)
		h.append((back * Vector3(g.x, sea.height_at(Vector2(g.x, g.z)), g.z)).y)
	# height = x + y * across + z * along, and the swell's own bend round that place
	var w := Vector3(0.0, (h[1] - h[2]) / (2.0 * half), (h[3] - h[4]) / (2.0 * half))
	w.x = h[0] - w.y * c.x - w.z * c.y
	var bend := Vector4(c.x, c.y, (h[1] + h[2] - 2.0 * h[0]) / (2.0 * half * half), (h[3] + h[4] - 2.0 * h[0]) / (2.0 * half * half))
	for mi: MeshInstance3D in [net, drops]:
		mi.set_instance_shader_parameter("water", w)
		mi.set_instance_shader_parameter("bend", bend)
