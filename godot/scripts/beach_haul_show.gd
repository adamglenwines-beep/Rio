class_name BeachHaulShow
extends RefCounted
## P2 (26 Dec 2026): draws the man and the child who pull their gozzo up the beach, or up a boat ramp, and push it down again in the morning; the rope at its bow and
## the logs it goes up on (kit/props/gozzo/haul.res, made by godot/tools/bake_haul.gd). One of these for each gozzo that lives on land (make()); it also says where the boat is
## while it is on land (go()). What happens when: scripts/beach_haul.gd. Numbers: data/beach_haul.json. Everything follows from the clock of the day, so a
## town looks the same after a load, and all of it stands still while the game is paused.

static var parts := {}                 # haul.res: "boy" ("mesh", "places", "turns", "points", "clips"), "man" ("mesh", "clips": his shape is in `him`), "slope", "ring"
static var him := {}                   # O3: haul_bones.res: the man, bent by bones, in the clothes of the man with the rope
static var _logs: Mesh
static var _cord: Mesh

var boat: Node3D
var at: Vector2                        # where the boat's middle rests
var dir: Vector2                       # out to sea
var yaw := 0.0                         # its bow to the land
var side := 1                          # +1: they walk off over its +x side
var G: Dictionary                      # the ground along its way (BeachHaul.ground)
var P: Dictionary                      # BeachHaul.plan
var ahead := 0.0                       # how much farther out than its course has it the boat is drawn, just before and after its time on land
var there := true                       # is the boat where the day has it (or still on its way up, because it came late)
var land: Vector2                      # where its crew steps out, by the rules
var way_to := Callable()               # (boy: bool) -> his way from the door of his house down to where he takes hold of the boat, as Movers.where reads it; {} = none (LiveView.to_the_boat)
var walks := false                     # its two people are on their way through the town already (LiveView): not drawn here too
var goes := -1                         # the frame in which LiveView took them over: the walkers are drawn one frame later (MoversView), so until then they stay here
var walking := {}                      # "man", "boy" -> true while MoversView has him drawn here on his way through the town (walk())
var _d := INF                          # where its middle is now, metres out from where it rests
var _who := {}                         # "man", "boy" -> MeshInstance3D
var _log: MultiMeshInstance3D
var _ropes: Array = []
var _log_d := INF
var rest := 0.0                        # on a boat ramp: how far below its top the boat rests; the winch stands there (RampWinch)
var _line: MultiMeshInstance3D         # the winch's rope
var _line_as := Vector4(INF, 0, 0, 0)


static func ready() -> void:
	if not parts.is_empty():
		return
	BeachHaul.ready()
	GozzoNew.ready()
	parts = (load("res://kit/props/gozzo/haul.res") as Resource).get_meta("haul")
	him = RopeMan.read("haul_bones", "haul", "bones_haul")
	parts.man.mesh = him.mesh
	for i in 2:
		((him.mesh as ArrayMesh).surface_get_material(i) as ShaderMaterial).set_shader_parameter("slope", float(parts.slope))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/haul_man.gdshader")
	m.set_shader_parameter("colour", load("res://kit/props/gozzo/child_c.webp"))
	m.set_shader_parameter("bumps", load("res://kit/props/gozzo/child_n.webp"))
	m.set_shader_parameter("places", parts.boy.places)
	m.set_shader_parameter("turns", parts.boy.turns)
	m.set_shader_parameter("points", int(parts.boy.points))
	m.set_shader_parameter("slope", float(parts.slope))
	(parts.boy.mesh as ArrayMesh).surface_set_material(0, m)
	var R: Dictionary = BeachHaul.cfg.rollers
	var c := CylinderMesh.new()
	c.top_radius = float(R.thick)
	c.bottom_radius = float(R.thick) * 0.88
	c.height = float(R.long)
	c.radial_segments = 9
	c.rings = 1
	var wood := StandardMaterial3D.new()
	wood.albedo_texture = load("res://textures/Planks012_c.jpg")
	wood.albedo_color = Color(R.colour[0], R.colour[1], R.colour[2])
	wood.uv1_scale = Vector3(0.4, 1.2, 1.0)
	wood.roughness = 0.95
	wood.vertex_color_use_as_albedo = true
	c.material = wood
	_logs = c
	var K: Dictionary = BeachHaul.cfg.rope
	var r := CylinderMesh.new()
	r.top_radius = float(K.thick)
	r.bottom_radius = float(K.thick)
	r.height = 1.0
	r.radial_segments = 6
	r.rings = 1
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color(K.colour[0], K.colour[1], K.colour[2])
	hemp.roughness = 1.0
	r.material = hemp
	_cord = r


## to: the boat (GozzoNew). rests: where its middle rests; out: to sea; high: (Vector2) -> metres of the ground there over the sea; land: where its crew walks off.
static func make(to: Node3D, rests: Vector2, out: Vector2, high: Callable, land: Vector2, logs := true, rest_ := 0.0) -> BeachHaulShow:
	ready()
	var s := BeachHaulShow.new()
	s.boat = to
	s.at = rests
	s.dir = out
	s.yaw = atan2(-out.x, -out.y)
	s.side = 1 if (land - rests).dot(Vector2(cos(s.yaw), -sin(s.yaw))) >= 0.0 else -1
	s.G = BeachHaul.ground(rests, out, high)
	s.rest = rest_
	if rest_ > 0.0:
		s.side = -int(RampWinch.side())                            # (over the side of the winch where he works)
	s.P = BeachHaul.plan(s.G, rest_)
	if logs:
		s._log = MultiMeshInstance3D.new()
		s._log.name = "Logs"
		s._log.top_level = true                                  # (they lie on the beach: not lifted by the swell with the boat)
		s._log.set_meta("not_hull", true)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _logs
		mm.instance_count = int(BeachHaul.cfg.rollers.count)
		s._log.multimesh = mm
		s._log.visibility_range_end = float(BeachHaul.cfg.simple.seen)
		to.add_child(s._log)
	return s


## Where its course on the water begins and ends.
func afloat() -> Vector2:
	return at + dir * BeachHaul.afloat(P)


## How the boat lies when its middle is `d` metres out.
func lies(d: float) -> Transform3D:
	var q := BeachHaul.pose(G, d)
	var p := at + dir * d
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -float(q.pitch)), Vector3(p.x, float(q.y), p.y))


## Once a frame. ph, S: the part of the day, and this boat's hours (BoatRoutes); day_s: seconds of a day; real: real seconds since the last frame (0 while the
## game is paused); fast: how many times the normal speed the day runs; late: it had to wait for its net and comes up quicker.
## True while the boat is on land or in its last metres: then `lies(_d)` is its place, and it has been told to `move` (boat, transform, dry).
func go(S: Dictionary, ph: float, day_s: float, crew: GozzoNew, real: float, fast: float, late: bool, move: Callable) -> bool:
	ahead = 0.0
	there = true
	var o0 := float(S.out_from)
	var b1 := float(S.back_to)
	var morning := ph < float(S.back_from)
	var span := float(S.out_to) - o0 if morning else b1 - float(S.back_from)
	var share := clampf(float(S.get("ramp_share" if morning else "up_share", S.get("ramp_share", 0.0))), 0.0, 0.9)   # (Y2: each way has its own time on land)
	var have := share * span * day_s
	var g := float(S.get("gather", 0.0)) * (1.0 - share) * span * day_s
	var t0 := (ph - o0) * day_s
	var t1 := have - (b1 - ph) * day_s                         # seconds since it was back at its place on the water
	if ph < o0 or ph >= b1 or have <= 0.0:
		if late and _d < INF and _d > 0.0:
			there = false
			return _pull(maxf(0.0, _d - real * float(BeachHaul.cfg.simple.catches_up)), crew, real, move)
		var after := (ph - b1) * day_s
		_put(0.0, move)
		_winch(1.0, 1.0)                                         # (the rope is slack while it lies there: they walk over it)
		if crew != null:
			crew.sail("moored", afloat(), yaw, afloat(), real)
		if have > 0.0 and after >= 0.0 and after < float(BeachHaul.cfg.times.lingers) and not (walks and Engine.get_process_frames() > goes):
			_draw({"part": "end", "t": BeachHaul.cfg.times.end, "heave": P.heaves, "d": 0.0, "moves": false, "tau": 99.0}, false, crew)   # the walkers of the town (P1) set off when their fish has landed, a blink later
		else:
			var before := (ph - o0) * day_s - (day_s if ph >= b1 else 0.0)   # less than 0: seconds until its time on land begins
			if have <= 0.0 or not _comes(before, crew):
				_stop(crew)
		return true
	walks = false
	var t := t0 if morning else t1
	if t < -g or morning and t > have + g:
		_winch(0.0, 1.0)
		_stop(crew)
		_d = INF
		return false
	var a := BeachHaul.whole_at(P, t, have, g, morning)
	if morning and t > have or not morning and t < 0.0:
		ahead = float(a.d) - BeachHaul.afloat(P)
		_winch(0.0, 1.0)
		_stop(crew)
		_d = float(a.d)
		return false
	if late and _d < INF and float(a.d) < _d - real * float(BeachHaul.cfg.simple.catches_up):
		there = false
		return _pull(maxf(float(a.d), _d - real * float(BeachHaul.cfg.simple.catches_up)), crew, real, move)
	if fast > float(BeachHaul.cfg.simple.speed) and str(a.part) == "heave":     # too quick to see the heaves: one long pull
		var u := float(a.get("even", float(a.heave) + float(a.t) / BeachHaul._one(P))) * float(BeachHaul.cfg.heave.metres)
		return _pull(u if morning else float(P.touch) - u, crew, real, move, morning)
	_put(float(a.d), move)
	_seat(crew, real)
	_draw(a, morning, crew)
	return true


## The boat in one long pull: they lean back in one pose and go along with it.
func _pull(d: float, crew: GozzoNew, real: float, move: Callable, morning := false) -> bool:
	_put(d, move)
	_winch(1.0, 0.0)
	_seat(crew, real)
	var u := float(BeachHaul.cfg.simple.pose)
	var went := BeachHaul.gone(u) * float(BeachHaul.cfg.heave.metres)
	var one := float(BeachHaul.cfg.heave.beach)
	for who in ["man", "boy"]:
		if who == "man" and rest > 0.0 and not morning:
			_at_crank(crew)
			continue
		_figure(who, {"clip": "push" if morning else "loop", "t": u * one, "d": d + (-went if morning else went), "back": BeachHaul.goes_astern(P, d) if who == "boy" and not morning else 0.0, "aboard": 0.0}, crew)
	_rope(0.0 if morning else 1.0)
	return true


func _put(d: float, move: Callable) -> void:
	if d != _d:
		_d = d
		move.call(boat, lies(d), float(BeachHaul.pose(G, d).dry))
	if d != _log_d and _log != null:
		_log_d = d
		var mm := _log.multimesh
		var side_ := Basis(Vector3.UP, yaw)
		var i := 0
		for r in BeachHaul.rollers(G, d):
			var p := at + dir * float(r.at)
			var skew := 0.10 * sin(at.x * 1.7 + i * 2.6)               # nobody lays them quite straight; the same ones every time
			mm.set_instance_transform(i, Transform3D(side_ * Basis(Vector3.UP, skew) * Basis(Vector3.RIGHT, -float(r.turned)) * Basis(Vector3.BACK, PI * 0.5), Vector3(p.x, BeachHaul.high(G, r.at) + 0.01, p.y)))
			mm.set_instance_color(i, Color.WHITE * (0.85 + 0.15 * sin(at.y * 2.3 + i * 1.9)))
			i += 1


## The two have got up, or are not aboard at all: the crew that rows is not drawn, but its oars lie in the boat.
func _seat(crew: GozzoNew, real: float) -> void:
	if crew != null:
		crew.sail("slide", at + dir * _d, yaw, afloat(), real)


func _stop(crew: GozzoNew) -> void:
	for who in _who:
		if not walking.has(who):
			_who[who].visible = false
	for r: MeshInstance3D in _ropes:
		r.visible = false
	if crew != null:
		crew.up(false, false)


func _draw(a: Dictionary, morning: bool, crew: GozzoNew) -> void:
	var up := {}
	for who in ["man", "boy"]:
		var C: Dictionary = parts[who].clips
		var starts: float = C["in"].starts
		var c := BeachHaul.piece(P, a, who == "boy", side, starts, morning)
		if not c.is_empty() and c.clip == "out" and float(c.t) >= float(C.out.seconds):
			c = {}                                                 # he sits
		if who == "man" and rest > 0.0 and not morning and _to_the_winch(a, c, crew):
			continue
		if not (morning and str(a.part) == "hold" and _came(who, float(a.t), crew)):
			_figure(who, c, crew)
	if rest > 0.0:
		var takes: Array = BeachHaul.cfg.rope.takes
		var on_ := 1.0
		if morning and str(a.part) == "aboard":
			on_ = 1.0 - smoothstep(0.0, 0.5, float(a.t))
		elif str(a.part) in ["come", "over"]:
			on_ = smoothstep(float(takes[0]), float(takes[1]), float(a.tau))
		var loose := 1.0 - on_
		match str(a.part):
			"over":                                                # home: it comes up off the stones as he walks to the winch
				loose = 1.0 - 0.75 * smoothstep(float(takes[1]), float(BeachHaul.cfg.times.over) + float(P.there), float(a.tau))
			"end":                                                 # the boat lies: he lets it go slack
				loose = smoothstep(0.1, 0.9, float(a.t) + float(P.after))
			"hold":                                                # morning: and tight again before they push
				loose = 1.0 - smoothstep(0.3, float(BeachHaul.cfg.times.hold) - 0.3, float(a.t))
		_winch(on_, loose)
		return
	var K: Dictionary = BeachHaul.cfg.rope
	var held := 0.0
	if not morning:
		match str(a.part):
			"over":
				held = smoothstep(float(K.takes[0]), float(K.takes[1]), float(a.tau))
			"heave":
				held = 1.0
			"end":
				held = 1.0 - smoothstep(float(K.leaves[0]), float(K.leaves[1]), float(a.t))
	_rope(held)


## In the morning they walk down to the boat from their house (t: seconds until its time on land begins, less than 0). True: at least one of them is on his way.
func _comes(t: float, crew: GozzoNew) -> bool:
	if t < -float(BeachHaul.cfg.times.farthest) or t > 0.0 or not way_to.is_valid():
		return false
	var any := false
	for who in ["man", "boy"]:
		if _came(who, t, crew):
			any = true
		elif _who.has(who) and not walking.has(who):
			_who[who].visible = false
	if any:
		_rope(0.0)
	return any


## The same for one of them, also while he is already at the boat and waits for the other. False: he has not set out, or there is no way.
func _came(who: String, t: float, crew: GozzoNew) -> bool:
	if not way_to.is_valid() or walking.has(who):
		return false
	var W: Dictionary = way_to.call(who == "boy")
	if W.is_empty():
		return false
	var far := float(W.get("far", W.len))
	var left := BeachHaul.comes(t, float(BeachHaul.cfg.times.hold), far, pace(), who == "boy")
	if left == INF:
		return false
	var w := Movers.where(W, 1.0 - left / far)
	var p: Vector2 = w.at
	if left > float(BeachHaul.cfg.morning.parts[0]):          # PAIR1: side by side with the other, as far as the way is one
		var Q: Dictionary = way_to.call(who != "boy")
		var other := 0.0
		if not Q.is_empty():
			other = minf(BeachHaul.comes(t, float(BeachHaul.cfg.times.hold), float(Q.get("far", Q.len)), pace(), who != "boy"), float(Q.get("far", Q.len)))
			other = (1.0 - other / float(Q.get("far", Q.len))) * float(Q.len)
		var sd := 1.0 if who == "man" else -1.0
		var room := [INF, INF]
		if W.has("room"):
			for i in 2:
				room[i] = lerpf(W.room[i][int(w.i) - 1], W.room[i][int(w.i)], float(w.u))
		var b := BeachHaul.beside(sd, left, float(w.walked), other, room[0 if sd > 0.0 else 1], room[1 if sd > 0.0 else 0])
		if b[1] != 0.0:
			w = Movers.where(W, clampf((float(w.walked) + b[1]) / float(W.len), 0.0, 1.0))
		p = (w.at as Vector2) + Vector2(-w.dir.y, w.dir.x) * b[0]
	var turns := float(BeachHaul.cfg.times.turns)
	var near := 1.0 - smoothstep(0.0, turns, left)              # from his walk into how he stands with his hands on the boat
	_figure(who, {"clip": "push", "t": 0.0, "d": 0.0, "back": 0.0, "aboard": 0.0}, crew)
	_stood(_who[who], holds(who == "boy"), dir)
	var on_beach := 1.0 - smoothstep(6.0, 9.0, p.distance_to(at))
	_walks(who, p, (w.dir as Vector2).rotated((w.dir as Vector2).angle_to(dir) * near), float(w.walked) / float(parts[who].stride), 0.0, near, lerpf(float(w.y), high(p), on_beach))
	return true


## Seconds before its time on land begins at which they set out from their house in the morning.
func sets_out() -> float:
	var s := 0.0
	for boy in [false, true] if way_to.is_valid() else []:
		var W: Dictionary = way_to.call(boy)
		if not W.is_empty():
			s = maxf(s, BeachHaul.sets_out(float(W.get("far", W.len)), pace()))
	return s


## Metres a second at which they walk, as everybody on foot (day's seconds).
static func pace() -> float:
	return Movers.speed_of("people")


## Where one of the two stands when they begin to push.
func holds(boy: bool) -> Vector2:
	var p: Vector2 = parts["boy" if boy else "man"].clips.push.where[0]
	return on_map(p)


## A point in the boat's own directions (metres to its +x side, metres inland of its middle) on the map, and the other way round.
func on_map(p: Vector2) -> Vector2:
	return at + p.x * Vector2(cos(yaw), -sin(yaw)) - dir * p.y


func own(p: Vector2) -> Vector2:
	return Vector2((p - at).dot(Vector2(cos(yaw), -sin(yaw))), (at - p).dot(dir))


## O3: which row of the man's bones that is, `t` seconds into a piece of his movement.
static func row_of(clip: String, t: float) -> float:
	var C: Array = him.clips[clip]
	return RopeMan.row_at(him.times, t, int(C[0]), int(C[1]))


## One of the two at a moment of a piece of the movement. c: BeachHaul.piece.
func _figure(who: String, c: Dictionary, crew: GozzoNew) -> void:
	var mi: MeshInstance3D = _who.get(who)
	if crew != null:
		crew.up(not c.is_empty() if who == "man" else crew.man_up, not c.is_empty() if who == "boy" else crew.child_up)
	if c.is_empty():
		if mi != null:
			mi.visible = false
		return
	if mi == null:
		mi = GozzoNew._mesh(boat, "Haul_" + who, parts[who].mesh, float(Rowing.cfg.look.lighter.crew))
		mi.top_level = true                                      # (his feet are on the ground: the swell must not lift him with the boat)
		mi.set_meta("not_hull", true)
		mi.visibility_range_end = float(BeachHaul.cfg.simple.seen)
		var place := crew.place if crew != null else 0
		mi.set_instance_shader_parameter("pick", GozzoNew.clothes(place if who == "man" else place + 1))
		_who[who] = mi
	mi.visible = true
	mi.set_instance_shader_parameter("goes", Vector2.ZERO)
	var C: Dictionary = parts[who].clips[c.clip]
	if str(c.clip).begins_with("end") and who == "man":         # he stays bent over the fish, his hands in the boat, until he goes: then he straightens up with it
		c.t = minf(float(c.t), float(C.seconds) - float(BeachHaul.cfg.times.dips))
	var m := moment(C, float(c.t))
	if who == "man":
		mi.set_instance_shader_parameter("row", row_of(c.clip, float(c.t)))
	else:
		mi.set_instance_shader_parameter("rows", m[0])
		mi.set_instance_shader_parameter("part", m[1])
	var aboard := float(c.aboard)
	var still := float(c.d) + float(c.back)                     # the ground under him stays; the boat may be somewhere else by now
	var d := lerpf(still, _d + float(c.back), aboard if c.clip in ["in", "out"] else 0.0)
	if str(c.clip) in ["loop", "astern", "push"]:               # a heave is so long along the slope, and that much shorter over the map: made up for bit by bit
		d += (1.0 if c.clip == "push" else -1.0) * float(c.t) / float(BeachHaul.cfg.heave.beach) * float(BeachHaul.cfg.heave.metres) * (1.0 - cos(atan(float(parts.slope))))
	var p := at + dir * d
	mi.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, 0.0, p.y))
	# the real ground under him less the one he was made on, near where he stands
	var W: PackedVector2Array = C.where
	var x := clampf(float(c.t) / float(C.seconds), 0.0, 1.0) * (W.size() - 1.001)
	var z := W[int(x)].lerp(W[mini(int(x) + 1, W.size() - 1)], x - int(x)).y
	var tan_ := float(parts.slope)
	var hi := BeachHaul.high(G, d - z - 0.35)
	var lo := BeachHaul.high(G, d - z + 0.35)
	var tilt := (hi - lo) / 0.7 - tan_
	var base := (hi + lo) * 0.5 - z * tan_ - tilt * z
	# the real boat less the one he was made with. Until the bow touches that one floats level, .653 m over the ground; on land it lies on the slope
	var now := boat.transform
	var pitch := asin(clampf(now.basis.z.y, -0.5, 0.5))
	var level: bool = c.clip == "in"
	var sa := 0.0 if level else sin(atan(tan_))
	var keel := float(BeachHaul.cfg.boat.keel)
	var in_boat := Vector4(now.origin.y - (float(parts.get("float", 0.653)) if level else keel), tan(pitch) - (0.0 if level else tan_), 0.0, aboard)
	# what his hands hold: the rail (the man on his rope: nothing, he stays as tall as he is)
	var feet := base + tilt * z
	var hold := Vector2(feet, 0.0)
	if who == "boy" and aboard < 1.0 and str(c.clip) in ["in", "loop", "astern", "push"]:
		sa = sin(atan(tan_))
		var ca := cos(atan(tan_))
		var q := clampf(z, -2.4, 2.4) - float(c.back)
		var rail := 0.58
		var gone := float(c.get("went", float(c.d) - _d))           # how far the boat of his movement has gone since the piece began, inland (Y13: at the winch the real one goes evenly)
		var w := q + float(c.back)
		var was := Vector2(sa * w + ca * (rail + keel) + gone * tan_, ca * w - sa * (rail + keel) + gone)     # up, and along
		var real := lies(_d) * Vector3(0.0, rail, q)
		hold = Vector2(real.y - was.x, (d - _along(real)) - was.y)
		hold = Vector2(clampf(hold.x, feet - 0.3, feet + 0.3), clampf(hold.y, -0.15, 0.15))
	mi.set_instance_shader_parameter("ground", Vector4(base, tilt, hold.x, hold.y))
	mi.set_instance_shader_parameter("boat", in_boat)
	if who == "man" and rest == 0.0:
		_fists(C, m, mi.transform, base, tilt)


## Where one of the two stands when he has the fish and turns to go: the walker of the town begins there (LiveView), so that nobody jumps.
func leaves_from(boy: bool) -> Vector2:
	var k := int(P.astern)
	var clip := ("leaves" if boy and int(P.heaves) - k >= int(BeachHaul.cfg.child.least) else "end") + ("R" if side > 0 else "L")
	var W: PackedVector2Array = parts["boy" if boy else "man"].clips[clip].where
	var p := W[W.size() - 1]
	return at + p.x * Vector2(cos(yaw), -sin(yaw)) - dir * p.y


## One of the two on his way through the town, at `where` (standing upright, looking along his way), `steps` rounds of his walk on: from how he stood at the boat (k = 0)
## into the walk (k = 1). load: has he a crate in his arms. Gives the place between his two fists at the boat, for the crate that he lifts out of it (only while k < 1).
func walk(who: String, where: Transform3D, steps: float, still: bool, load_: bool, k: float, clothes: Color) -> Vector3:
	walking[who] = true
	var boy := who == "boy"
	var fists := Vector3.ZERO
	var c := {"clip": "stand" if load_ or not boy else "rest", "t": 0.0, "d": 0.0, "back": 0.0, "aboard": 0.0}
	if k < 1.0 or _who.get(who) == null:
		c = BeachHaul.piece(P, {"part": "end", "t": BeachHaul.cfg.times.end, "heave": P.heaves, "d": 0.0, "moves": false, "tau": 99.0}, boy, side, float(parts[who].clips["in"].starts), false)
		_figure(who, c, null)
		var E: Dictionary = parts[who].clips[c.clip]
		var H: PackedVector3Array = E.hands
		var i := clampi(roundi(float(c.t) / float(E.seconds) * (int(E.count) - 1)), 0, int(E.count) - 1) * 2
		fists = _who[who].transform * ((H[i] + H[i + 1]) * 0.5)
		fists.y += high(Vector2(fists.x, fists.z)) - float(parts.slope) * ((H[i] + H[i + 1]) * 0.5).z
		_stood(_who[who], leaves_from(boy), leaves_facing(boy))
	var mi: MeshInstance3D = _who[who]
	var clip := ("carry" if not still else "stand") if load_ or not boy else ("stroll" if not still else "rest")
	var W: Dictionary = parts[who].clips[clip]
	if boy:
		var m := moment(W, fposmod(steps, 1.0) * float(W.seconds))
		mi.set_instance_shader_parameter("rows2", m[0])
		mi.set_instance_shader_parameter("part2", m[1])
	else:
		mi.set_instance_shader_parameter("walk", Vector3(row_of(clip, fposmod(steps, 1.0) * float(W.seconds)), 0.0, 0.0))
	mi.set_instance_shader_parameter("goes", Vector2(maxf(k, 0.001), where.origin.y))
	mi.set_instance_shader_parameter("pick", Vector3(clothes.r, clothes.g, clothes.b))
	mi.transform = where
	mi.visible = true
	return fists


## From where, and looking which way, one of the two goes over from how he stood at the boat into a walk (or back).
func _stood(mi: MeshInstance3D, from: Vector2, f: Vector2) -> void:
	var stood: Vector3 = mi.transform.affine_inverse() * Vector3(from.x, 0.0, from.y)
	var turned := atan2(f.x, f.y) - yaw
	mi.set_instance_shader_parameter("stood", Vector4(cos(turned), sin(turned), stood.x, stood.z))


# ------------------------------------------------------------------ the winch at the top of a boat ramp

## A place in the ramp's own directions (RampWinch) on the map.
func _on_ramp(p: Vector3) -> Vector2:
	return at - dir * rest + Vector2(dir.y, -dir.x) * p.x + dir * p.z


func _winch_looks() -> Vector2:
	var f := RampWinch.lies().basis.z
	return Vector2(dir.y, -dir.x) * f.x + dir * f.z


## The man on a boat ramp, coming home: from the bow to the winch, at the crank, and back to the boat for the fish. False: he is at the boat, as on a beach (c).
func _to_the_winch(a: Dictionary, c: Dictionary, crew: GozzoNew) -> bool:
	var T: Dictionary = BeachHaul.cfg.times
	var W: Dictionary = BeachHaul.cfg.winch
	var over := float(T.over)
	var mix := float(W.mixes)
	var stands := _on_ramp(RampWinch.stands())
	var looks := _winch_looks()
	match str(a.part):
		"over":
			if float(a.t) <= over:
				return false
			c = {"clip": "in", "t": parts.man.clips["in"].seconds, "d": float(P.touch), "back": 0.0, "aboard": 0.0}
			var p: PackedVector2Array = parts.man.clips["in"].where
			var q := p[p.size() - 1]
			_goes(c, at + dir * float(P.touch) + q.x * Vector2(cos(yaw), -sin(yaw)) - dir * q.y, dir, stands, looks, float(a.t) - over, float(P.there), mix, 0.0, crew)
			return true
		"heave":
			_at_crank(crew)
			return true
		"end":
			var goes_ := float(P.back)
			var t := float(a.t) + float(P.after)                  # seconds since the last heave
			var there_ := maxf(goes_, float(T.end) + float(P.after) - float(W.last))
			if t >= there_:
				return false
			_goes(c, leaves_from(false), leaves_facing(false), stands, looks, t, there_, 0.0, mix, crew)
			return true
	return false


## He walks between the boat (b, looking fb; how he stands there: c) and the winch (w, looking fw) in T seconds: to the winch when out_ > 0 (= seconds in which he goes over from c into his walk), else back to the boat (in_ = seconds in which he goes over into c).
func _goes(c: Dictionary, b: Vector2, fb: Vector2, w: Vector2, fw: Vector2, t: float, T: float, out_: float, in_: float, crew: GozzoNew) -> void:
	var there_ := out_ > 0.0
	var top := at - dir * rest
	var side_ := Vector2(dir.y, -dir.x)
	var line := BeachHaul.winch_way(Vector2((b - top).dot(side_), (b - top).dot(dir)), there_)   # (in the ramp's own directions)
	var far := BeachHaul._long(line)
	var B: Dictionary = BeachHaul.cfg.winch
	var e := minf(float(B.gets_going), T * 0.4)                 # gets going and slows down over so long
	var v := far / (T - e)
	var s := v * t * t / (2.0 * e) if t < e else (v * (t - e * 0.5) if t < T - e else far - v * (T - t) * (T - t) / (2.0 * e))
	var p := Vector2.ZERO
	var way := Vector2.ZERO
	var left := s
	for i in line.size() - 1:
		var part := line[i].distance_to(line[i + 1])
		if left <= part or i == line.size() - 2:
			p = line[i].lerp(line[i + 1], clampf(left / maxf(part, 0.001), 0.0, 1.0))
			way = line[mini(i + 2, line.size() - 1)] - line[maxi(i - 1, 0)]      # (over three steps, so that he does not turn in jerks)
			break
		left -= part
	p = top + side_ * p.x + dir * p.y
	way = (side_ * way.x + dir * way.y).normalized()
	var f0 := fb if there_ else fw
	var f1 := fw if there_ else fb
	var turns := float(B.turns_in)
	var f := f0.rotated(f0.angle_to(way) * smoothstep(0.0, turns, t))
	if t > T - turns:
		f = way.rotated(way.angle_to(f1) * smoothstep(T - turns, T, t))
	_figure("man", c, crew)
	var mi: MeshInstance3D = _who.man
	_stood(mi, b, fb)
	var at_boat := 1.0 - smoothstep(0.0, out_, t) if there_ else smoothstep(T - in_, T, t)
	var mix := float(B.mixes)
	var crank := smoothstep(T - mix, T, t) if there_ else 1.0 - smoothstep(0.0, mix, t)
	var up := 0.0
	if BoatRamp.on():                                           # Y6: he steps on to the kerb and the landing where his way goes over them
		up = BoatRamp.step_up((p - top).dot(side_), (p - top).dot(dir), 0.3)
	_walks("man", p, f, s / float(parts.man.stride), crank, at_boat, high(p) + up)


## The walk of one of the two (y: the ground under him; steps = rounds of it) and his work at the crank, mixed: crank = 0 walks .. 1 turns; at_boat = 1 stands at the boat (as _figure left him) .. 0.
func _walks(who: String, p: Vector2, looks: Vector2, steps: float, crank: float, at_boat: float, y: float) -> void:
	var mi: MeshInstance3D = _who[who]
	if who == "boy":                                           # PAIR1: the child has no bones (O3): without this he came down half in the ground, in a pose of the boat's, a metre from his place
		var W: Dictionary = parts.boy.clips.stroll
		var m := moment(W, fposmod(steps, 1.0) * float(W.seconds))
		mi.set_instance_shader_parameter("rows2", m[0])
		mi.set_instance_shader_parameter("part2", m[1])
	else:                                                      # (the child does not turn the crank)
		mi.set_instance_shader_parameter("walk", Vector3(row_of("stroll", fposmod(steps, 1.0)), row_of("crank", fposmod(turned_so_far(), 1.0)), crank))
	mi.set_instance_shader_parameter("goes", Vector2(maxf(1.0 - at_boat, 0.001), y))
	mi.transform = Transform3D(Basis(Vector3.UP, atan2(looks.x, looks.y)), Vector3(p.x, y, p.y))
	mi.visible = true


func _at_crank(crew: GozzoNew) -> void:
	_figure("man", {"clip": "loop", "t": 0.0, "d": _d, "back": 0.0, "aboard": 0.0}, crew)
	var at_ := _on_ramp(RampWinch.stands())
	_walks("man", at_, _winch_looks(), 0.0, 1.0, 0.0, high(at_))


## Turns of the crank since the boat touched: one for each 0.9 m (a heave).
func turned_so_far() -> float:
	return clampf((float(P.touch) - _d) / float(BeachHaul.cfg.heave.metres), 0.0, float(P.heaves)) if _d < INF else 0.0


## The winch's drum, and its rope: on_ = 0 its end lies on the ramp .. 1 on the ring at the bow; loose = 1 it lies on the stones .. 0 it is tight.
func _winch(on_: float, loose: float) -> void:
	if rest <= 0.0:
		return
	var as_ := Vector4(_d, on_, loose, 0.0)
	var drum := RampWinch.drum(at - dir * rest)
	if as_ == _line_as and _line != null and drum != null and drum.has_meta("turned"):
		return
	_line_as = as_
	var n := 10
	if _line == null:
		_line = MultiMeshInstance3D.new()
		_line.name = "WinchRope"
		_line.top_level = true
		_line.set_meta("not_hull", true)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _cord
		mm.instance_count = n
		_line.multimesh = mm
		_line.visibility_range_end = float(BeachHaul.cfg.rope.seen)
		boat.add_child(_line)
	if drum != null:
		drum.rotation.x = turned_so_far() * TAU
		drum.set_meta("turned", true)
	var W: Dictionary = BeachHaul.cfg.winch
	var place := RampWinch.lies() * Vector3(0.0, 0.0, 0.04)
	var a2 := _on_ramp(place)
	var a := Vector3(a2.x, high(a2) + float(W.axle) - float(W.drum), a2.y)
	var end := at + dir * (float(P.touch) - (parts.ring as Vector3).z + 0.3)
	var lying := Vector3(end.x, high(end) + float(W.hangs), end.y)
	var b := lying.lerp(boat.transform * (parts.ring as Vector3), on_)
	var sag := float(W.sags) * (float(W.tight) if loose == 0.0 else 1.0) + loose * float(W.slack)
	var was := a
	for i in n:
		var u := float(i + 1) / n
		var q := a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
		if i < n - 1:
			q.y = maxf(q.y, high(Vector2(q.x, q.z)) + float(W.hangs))
		var y := q - was
		var x := y.cross(Vector3.FORWARD if absf(y.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
		_line.multimesh.set_instance_transform(i, Transform3D(Basis(x, y, x.cross(y.normalized())), (was + q) * 0.5))
		was = q


## He is drawn with everybody else again, or has arrived.
func walked(who: String) -> void:
	walking.erase(who)
	if is_instance_valid(_who.get(who)):
		_who[who].visible = false


## Which way he faces there (data/beach_haul.json faces).
func leaves_facing(boy: bool) -> Vector2:
	var astern := boy and int(P.heaves) - int(P.astern) >= int(BeachHaul.cfg.child.least)
	var F: Array = BeachHaul.cfg.faces["child_astern" if astern else ("child" if boy else "man")][0 if side > 0 else 1]
	return (float(F[0]) * Vector2(cos(yaw), -sin(yaw)) - float(F[1]) * dir).normalized()


## The ground (or the ramp) there, as the boat's way has it.
func high(p: Vector2) -> float:
	return BeachHaul.high(G, (p - at).dot(dir))


## Metres out from where the boat rests.
func _along(p: Vector3) -> float:
	return (Vector2(p.x, p.z) - at).dot(dir)


var _near := Vector3.ZERO              # his two fists on the rope: the one nearer the boat, and the other
var _far := Vector3.ZERO


func _fists(C: Dictionary, m: Array, t: Transform3D, base: float, tilt: float) -> void:
	var H: PackedVector3Array = C.hands
	var two := [Vector3.ZERO, Vector3.ZERO]
	for i in 4:
		var row := int((m[0] as Vector4)[i]) - int(C.row)
		for h in 2:
			two[h] += H[row * 2 + h] * (m[1] as Vector4)[i]
	for h in 2:
		two[h].y += base + tilt * two[h].z
		two[h] = t * two[h]
	var ring := boat.transform * (parts.ring as Vector3)
	var first := 0 if ring.distance_squared_to(two[0]) < ring.distance_squared_to(two[1]) else 1
	_near = two[first]
	_far = two[1 - first]


## The rope: from the ring to his hands, its end hanging; or all of it hanging from the ring (held = 0), as long as the boat is on land.
func _rope(held: float) -> void:
	if rest > 0.0:
		return
	if _ropes.is_empty():
		for i in 3:
			var mi := GozzoNew._mesh(boat, "Rope%d" % i, _cord, 1.0)
			mi.top_level = true
			mi.set_meta("not_hull", true)
			mi.visibility_range_end = float(BeachHaul.cfg.rope.seen)
			_ropes.append(mi)
	var ring := boat.transform * (parts.ring as Vector3)
	var hangs := float(BeachHaul.cfg.rope.hangs)
	var a := (ring + Vector3(0, -hangs * 0.5, 0)).lerp(_near, held)
	var b := (ring + Vector3(0.03, -hangs, 0.02)).lerp(_far, held)
	var c := b + Vector3(0, -0.02 - hangs * 0.8 * held, 0)
	var line := [ring, a, b, c]
	for i in 3:
		var from: Vector3 = line[i]
		var to: Vector3 = line[i + 1]
		var y := to - from
		var x := y.cross(Vector3.FORWARD if absf(y.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
		_ropes[i].visible = true
		_ropes[i].transform = Transform3D(Basis(x, y, x.cross(y.normalized())), (from + to) * 0.5)


## The four moments round second t of a piece, evenly spaced, and how much each counts: a smooth curve through them (as NetShow.moment).
static func moment(C: Dictionary, t: float) -> Array:
	var n := int(C.count)
	var x := clampf(t / float(C.seconds), 0.0, 1.0) * (n - 1)
	var i := mini(int(x), n - 2)
	var u := x - i
	var row := int(C.row)
	var k := Vector4(maxi(i - 1, 0), i, i + 1, mini(i + 2, n - 1)) + Vector4(row, row, row, row)
	var w := Vector4(-u + 2.0 * u * u - u * u * u, 2.0 - 5.0 * u * u + 3.0 * u * u * u, u + 4.0 * u * u - 3.0 * u * u * u, u * u * u - u * u) * 0.5
	return [k, w]
