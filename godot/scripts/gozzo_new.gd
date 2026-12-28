class_name GozzoNew
extends RefCounted
## H1: draws the new gozzo and its crew (kit/props/gozzo/gozzo.res, made by tools/bake_gozzo.gd). make() gives the boat for PropKit; one
## GozzoNew for each fishing boat (board()) shows the man and the child while it is out and moves him with the stroke. The rules of the
## rowing are in scripts/rowing.gd, the numbers in data/gozzo.json. Off (--oldgozzo): the boat of v1.354, with nobody in it.

static var parts := {}                 # gozzo.res: "boat", "oars_in", "child", "rower" (a mesh for each moment), "sit", "at", "rest", "skin"
static var _tips := PackedVector3Array()   # where the tip of the blade on his left is at each moment of the stroke, in the boat
static var _him := {}                  # O3: row_bones.res: the man at his oars, bent by bones, in the clothes of the man with the rope; "rower" and "sit" are only his oars
static var _paint: ShaderMaterial      # one material for every boat and oar; the hull's colours are each boat's own (instance uniforms)

var rowing: Rowing
var place := 0                         # whose boat it is, as a number (board())
var boat: Node3D
var man: MeshInstance3D
var him: MeshInstance3D                # O3: the man himself; `man` is his two oars, and he goes with them
var child: MeshInstance3D
var laid: MeshInstance3D               # the oars in the boat, while nobody is aboard
var _shown := -2                       # the moment drawn (-1 = sitting)
var _on := -1.0
var _row := -1.0
var _last := Vector2.INF
var _yaw := 0.0
var _dip := Vector2.ZERO
var man_up := false                     # P2: he is on his feet beside the boat, or climbs in or out: drawn by BeachHaulShow
var child_up := false
var lay_by := false                    # T5: the oars are to be laid in: he is about to toss his rope on to a bollard
var tosser: MeshInstance3D             # T5: he, while he does (TossShow draws him)
var net: NetShow                       # H2: his round net (null: none, --nonet)
var _day := -1.0                        # H2: where in the day the boat was last, and how fast the day runs (its parts a real second)
var _runs := 0.0
var _clock := -1.0                      # the same for the day itself: on its way down a ramp and out, the boat's own day runs faster than that
var _ticks := 0.0
var _seen := 1.0                        # Y8: how much of the crew is there (StepAshore.aboard)
var _stay := INF                        # real seconds it will be at its fishing place


static func on() -> bool:
	return StoneRun.on("gozzo")


static func ready() -> void:
	if not parts.is_empty():
		return
	Rowing.ready()
	var L: Dictionary = Rowing.cfg.look
	parts = (load("res://kit/props/gozzo/gozzo.res") as Resource).get_meta("gozzo")
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://shaders/gozzo.gdshader")
	for e in [["colour", "gozzo_c"], ["bumps", "gozzo_n"], ["paint_map", "gozzo_m"]]:
		_paint.set_shader_parameter(e[0], load("res://kit/props/gozzo/%s.webp" % e[1]))
	_paint.set_shader_parameter("wood", float(L.wood))
	_paint.set_shader_parameter("paint", float(L.paint))
	_him = RopeMan.read("row_bones", "row", "bones_rower")
	(parts.child as ArrayMesh).surface_set_material(0, _figure("res://kit/props/gozzo/child"))
	for m: ArrayMesh in [parts.boat, parts.oars_in]:
		m.surface_set_material(0, _paint)
	var oars: ShaderMaterial = _paint.duplicate()           # in his hands: the same paint, and the blade seen through the water
	var under := ShaderMaterial.new()
	under.shader = load("res://shaders/oar_under.gdshader")
	under.set_shader_parameter("colour", load("res://kit/props/gozzo/gozzo_c.webp"))
	under.set_shader_parameter("through", float(Rowing.cfg.oars.through))
	under.set_shader_parameter("seen", float(Rowing.cfg.oars.through_seen))
	oars.next_pass = under
	for m: ArrayMesh in (parts.rower as Array) + [parts.sit]:
		m.surface_set_material(0, oars)
	_tips.clear()
	for m: ArrayMesh in parts.rower:
		var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var far := 0.0
		for q in v:
			far = maxf(far, q.x)
		var mid := Vector3.ZERO
		var n := 0
		for q in v:
			if q.x > far - 0.35:
				mid += q
				n += 1
		_tips.append(mid / n)
	(parts.boat as ArrayMesh).set_meta("hull_skin", parts.skin)   # what keeps the sea out (Sea.hull_shape)


static func _figure(sheet: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/crew.gdshader")
	m.set_shader_parameter("colour", load(sheet + "_c.webp"))
	m.set_shader_parameter("bumps", load(sheet + "_n.webp"))
	return m


static func _mesh(to: Node, name: String, mesh: Mesh, sooner: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.lod_bias = sooner
	to.add_child(mi)
	return mi


## The boat in place of kit/props/boat/gozzo.glb, its oars laid in: "Afloat", or "Beached" on two rollers. For PropKit.add.
static func make(variant: String, colours: Dictionary) -> Node3D:
	ready()
	var L: Dictionary = Rowing.cfg.look
	var root := Node3D.new()
	root.set_meta("hull_key", "gozzo_new")
	root.set_meta("gozzo_new", true)
	var hull := _mesh(root, "Hull", parts.boat, float(L.lighter.boat))
	var c := {"hull": colours.get("HullPaint", Color(L.hull[0], L.hull[1], L.hull[2])), "trim": colours.get("HullTrim", Color(L.trim[0], L.trim[1], L.trim[2]))}
	for k in c:
		var lin: Color = (c[k] as Color).srgb_to_linear()
		hull.set_instance_shader_parameter(k, Vector3(lin.r, lin.g, lin.b))
	_mesh(hull, "OarsIn", parts.oars_in, float(L.lighter.crew)).set_meta("not_hull", true)
	if variant == "Beached":                                 # as the old one lay: heeled a little, on the same rollers
		ashore(root, hull)
	return root


## Hauled out: `boat` (a child of root) heeled a little, and the two rollers under it. (T4: the sailing gozzo lies the same way.)
static func ashore(root: Node3D, boat_: Node3D) -> void:
	var was: Node3D = (load("res://kit/props/boat/gozzo.glb") as PackedScene).instantiate()
	boat_.transform = (was.get_node("Beached/Beached_boat") as Node3D).transform
	var rollers := was.get_node("Beached/Beached_rollers")
	rollers.owner = null
	rollers.reparent(root, false)
	was.free()


## The one material of every new gozzo's hull (H2: a fishing boat's hull is a mesh of its own, NetShow; T4: the sailing ones wear it too).
static func paint() -> ShaderMaterial:
	return _paint


## The crew of a fishing boat: not aboard yet. place: whose boat it is, as a number; it picks their clothes and his way of rowing.
static func board(to: Node3D, place: int) -> GozzoNew:
	if not to.has_meta("gozzo_new"):
		return null
	var g := GozzoNew.new()
	g.boat = to
	g.place = place
	g.rowing = Rowing.new(place, float(parts.rest))
	g.laid = to.get_node("Hull/OarsIn")
	var L: Dictionary = Rowing.cfg.look
	g.man = _mesh(to, "Man", parts.sit, float(L.lighter.crew))
	g.him = _mesh(g.man, "Him", _him.mesh, float(L.lighter.crew))
	g.child = _mesh(to, "Child", parts.child, float(L.lighter.crew))
	g.man.visible = false
	g.child.visible = false
	for mi: MeshInstance3D in [g.man, g.him, g.child]:
		mi.set_meta("not_hull", true)
		mi.extra_cull_margin = 0.5
		Quality.reach(mi, &"people", float(L.crew_seen))      # GS1
	g.him.set_instance_shader_parameter("pick", clothes(place))
	g.child.set_instance_shader_parameter("pick", clothes(place + 1))
	if NetThrow.on():
		g.net = NetShow.rig(to, g, place)
	to.set_meta("crew", g)
	return g


## Whose clothes: red picks the shirt, green the trousers, blue the cap, as people.gdshader and the movers do ("look").
static func clothes(place: int) -> Vector3:
	if not bool(Rowing.cfg.look.clothes):
		return Vector3.ZERO
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([place, "clothes"])
	return Vector3(rng.randf(), rng.randf(), rng.randf())


## N35: how sharply the boat turns on its way in (degrees each metre, + = to port), told every frame: beyond a certain bend the oar on the inner side holds water.
var turns := 0.0
var _holds := Vector2.ZERO
var _held := Vector2.ZERO
var _middle := 0.0

func _hold(seconds: float) -> void:
	if turns == 0.0 and _holds == Vector2.ZERO:
		return
	var O: Dictionary = ComesIn.cfg.oars
	var much := smoothstep(float(O.from), float(O.full), absf(turns)) if rowing.rows else 0.0
	if _middle == 0.0:
		for q in _tips:
			_middle += q.z / _tips.size()
	var step := seconds / float(O.eases)
	_holds = Vector2(move_toward(_holds.x, much if turns > 0.0 else 0.0, step), move_toward(_holds.y, much if turns < 0.0 else 0.0, step))


## Where the boat is and what it does now (BoatRoutes' state; "slide" on a ramp or beach; "turn" = it swings round at its fishing ground), every frame it is out. seconds: real ones, 0 while
## the game is paused. Gives back how far ahead of its place it is drawn (Rowing.surge).
func sail(state: String, at: Vector2, yaw: float, home: Vector2, seconds: float, left := INF) -> float:
	if state == "moored":
		if rowing.aboard or manned():                          # (drawn again in the very frame in which it came home: the one before has sent him ashore)
			rowing.ashore()
			_last = Vector2.INF
			if net != null:
				net.ashore()
			_show()
		return 0.0
	if behind():                          # H2: it is drawn behind its place in the day: he rows from where he is
		at = Vector2(boat.position.x, boat.position.z)
	var went := 0.0
	if _last != Vector2.INF:
		var d := at - _last
		went = d.length()
		if d.dot(Vector2(sin(yaw), cos(yaw))) < -float(Rowing.cfg.stroke.astern) * went:
			went = -went
	_last = at
	if state == "turn":                                       # pulling it round: as if it went so far for each half turn
		went = absf(angle_difference(_yaw, yaw)) / PI * float(Rowing.cfg.trip.turn_metres)
	_yaw = yaw
	if seconds <= 0.0 and rowing.aboard:
		return rowing.surge()
	if net != null:                                           # H2: he throws his net; the oars lie in the boat meanwhile
		if net.go(state, left, rowing.aboard and rowing.out <= 0.0, seconds):
			rowing.lay = true
			_show()
			return rowing.surge()
		rowing.lay = net.throw.comes(left, _stay) if state == "out" else net.throw.lay
	else:
		rowing.lay = false                                      # (the switch was turned off in the middle of a throw)
	if lay_by and state == "back":
		rowing.lay = true
	rowing.go(state, went, at.distance_to(home), seconds)
	_hold(seconds)
	_show()
	return rowing.surge()


## P2: who of the two is drawn by BeachHaulShow now, at the boat on the beach.
func up(him: bool, the_child: bool) -> void:
	if him != man_up or the_child != child_up:
		man_up = him
		child_up = the_child
		_show()


## The same crew in a boat that was drawn again while it was out.
func take_over(was: GozzoNew) -> void:
	var mine := rowing
	rowing = was.rowing
	rowing.oars_seconds = mine.oars_seconds                   # (H2: the net may have been switched on or off)
	rowing.oars_within = mine.oars_within
	_last = was._last
	_yaw = was._yaw
	_day = was._day
	_runs = was._runs
	_clock = was._clock
	_ticks = was._ticks
	_stay = was._stay
	if net != null and was.net != null:
		net.take_over(was.net)
	_show()


## Y8: how much of the two is to be seen: they fade out as they step ashore and in as they come aboard. The oars stay as they are.
func fade(much: float) -> void:
	if much == _seen:
		return
	_seen = much
	for mi: MeshInstance3D in [him, child, tosser, net.man if net != null else null]:
		if mi != null:
			mi.set_instance_shader_parameter(&"seen", much)


## The man's mesh for the moment he is in, and how far on he is to the next.
func _show() -> void:
	var throws := net != null and net.throw.busy()            # H2: then he is drawn by NetShow, and the oars lie in the boat
	var going := net != null and rowing.aboard and not throws and rowing.out > 0.0 and rowing.out < 1.0     # the oars on their way in or out: his own movement, made beforehand
	var sits := rowing.aboard and not throws and not going
	man.visible = sits
	child.visible = rowing.aboard and not child_up
	if man_up:                                                 # P2: the oars stay behind in the boat
		sits = false
		going = false
	man.visible = sits
	laid.visible = not sits and not going
	if net != null:
		net.put(rowing.out if going else -1.0, _dip)
	if not man.visible:
		return
	var i := -1
	var part := smoothstep(0.0, 1.0, rowing.out)
	if rowing.out >= 1.0:
		var m := Rowing.moment(parts.at, rowing.phase)
		i = int(m.x)
		part = m.y
	if i != _shown:
		_shown = i
		man.mesh = parts.sit if i < 0 else parts.rower[i]
	if part != _on:
		_on = part
		man.set_instance_shader_parameter("onward", part)
	var row := float(_him.clips.laid[0]) + part if i < 0 else rowing.phase * (int(_him.clips.stroke[1]) - 1)
	if row != _row:
		_row = row
		him.set_instance_shader_parameter("row", row)


## H2: did it have to wait for its net, and is not where the day's clock has it?
func behind() -> bool:
	return net != null and net.behind()


## H2: is a man drawn in the boat, at the oars or on his feet with the net?
func manned() -> bool:
	return man.visible or net != null and net.man.visible or tosser != null and tosser.visible


## H2: is he at his net, or was the boat kept by it?
func behind_or_busy() -> bool:
	return net != null and (net.behind() or net.throw.busy())


## H2: real seconds until the boat is at its fishing place (out) or leaves it, as fast as the day runs now. day: where it is in its own day;
## until: when it is there, or leaves; stays: how much of the day it is there; clock: the day itself (the two run alike once it is there).
func time_left(day: float, until: float, seconds: float, clock: float, out := false, stays := 1.0) -> float:
	if seconds > 0.0:
		_runs = _speed(_runs, _day, day, seconds)
		_ticks = _speed(_ticks, _clock, clock, seconds)
		_day = day
		_clock = clock
	_stay = stays / _ticks if _ticks > 0.0 else INF
	var r := _runs if out else _ticks
	return maxf(0.0, until - day) / r if r > 0.0 else INF


static func _speed(old: float, was: float, now: float, seconds: float) -> float:
	if was < 0.0 or now <= was:
		return old
	var r := (now - was) / seconds
	return r if old <= 0.0 or r > old * 1.7 or r < old * 0.6 else lerpf(old, r, 0.1)


## The blades follow the water: the boat rides the middle of the swell under its hull, so 3.7 m out the water is higher or lower than that.
## The oar outside the rail goes up or down by the difference (shaders/oar.gdshaderinc); his hands and the oar in the boat stay as they are.
## sea: after it has lifted the boats. eye: where the camera is.
func dip(sea: Sea, eye: Vector3) -> void:
	if net != null:
		net.ride(sea)
	var O: Dictionary = Rowing.cfg.oars
	var d := Vector2.ZERO
	var hold := Vector2.ZERO
	if manned() and rowing.out > 0.0 and boat.position.distance_to(eye) < float(O.dip_seen):
		var tip := _tips[0]
		if _shown >= 0 and man.visible:
			tip = _tips[_shown].lerp(_tips[(_shown + 1) % _tips.size()], _on)
		else:                                                 # on their way out or in: towards the moment he rests at
			var m := Rowing.moment(parts.at, rowing.rest)
			tip = _tips[int(m.x)].lerp(_tips[(int(m.x) + 1) % _tips.size()], m.y)
		var t := boat.transform
		var most := float(O.dip)
		for side in 2:
			var p := t * Vector3(tip.x if side == 0 else -tip.x, tip.y, tip.z)
			d[side] = clampf(sea.height_at(Vector2(p.x, p.z)) + tip.y - p.y, -most, most) * (1.0 if _shown >= 0 and man.visible else smoothstep(0.75, 1.0, rowing.out) if net != null else _on)
			if _shown >= 0 and man.visible and _holds[side] > 0.0:   # N35: this oar holds water: its blade stays under, in the middle of its way, while the other pulls
				hold[side] = (_middle - tip.z) * _holds[side]
				d[side] += (-float(ComesIn.cfg.oars.drop) - tip.y) * _holds[side]
	if hold != _held:
		_held = hold
		man.set_instance_shader_parameter(&"held", hold)
	if d != _dip:
		_dip = d
		man.set_instance_shader_parameter("dip", d)
		if net != null and rowing.out < 1.0:
			net.put(rowing.out if net.oars.visible else -1.0, d)
