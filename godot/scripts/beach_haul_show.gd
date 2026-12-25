class_name BeachHaulShow
extends RefCounted
## P2 (26 Dec 2026): draws the man and the child who pull their gozzo up the beach, or up a boat ramp, and push it down again in the morning; the rope at its bow and
## the logs it goes up on (kit/props/gozzo/haul.res, made by godot/tools/bake_haul.gd). One of these for each gozzo that lives on land (make()); it also says where the boat is
## while it is on land (go()). What happens when: scripts/beach_haul.gd. Numbers: data/beach_haul.json. Everything follows from the clock of the day, so a
## town looks the same after a load, and all of it stands still while the game is paused.

static var parts := {}                 # haul.res: "man", "boy" (each "mesh", "places", "turns", "points", "clips"), "slope", "ring"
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
var walks := false                     # its two people are on their way through the town already (LiveView): not drawn here too
var goes := -1                         # the frame in which LiveView took them over: the walkers are drawn one frame later (MoversView), so until then they stay here
var walking := {}                      # "man", "boy" -> true while MoversView has him drawn here on his way through the town (walk())
var _d := INF                          # where its middle is now, metres out from where it rests
var _who := {}                         # "man", "boy" -> MeshInstance3D
var _log: MultiMeshInstance3D
var _ropes: Array = []
var _log_d := INF


static func ready() -> void:
	if not parts.is_empty():
		return
	BeachHaul.ready()
	GozzoNew.ready()
	parts = (load("res://kit/props/gozzo/haul.res") as Resource).get_meta("haul")
	for who in ["man", "boy"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/haul_man.gdshader")
		var sheet := "res://kit/people/man" if who == "man" else "res://kit/props/gozzo/child"
		m.set_shader_parameter("colour", load(sheet + "_c.webp"))
		m.set_shader_parameter("bumps", load(sheet + "_n.webp"))
		m.set_shader_parameter("places", parts[who].places)
		m.set_shader_parameter("turns", parts[who].turns)
		m.set_shader_parameter("points", int(parts[who].points))
		m.set_shader_parameter("slope", float(parts.slope))
		(parts[who].mesh as ArrayMesh).surface_set_material(0, m)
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
static func make(to: Node3D, rests: Vector2, out: Vector2, high: Callable, land: Vector2, logs := true) -> BeachHaulShow:
	ready()
	var s := BeachHaulShow.new()
	s.boat = to
	s.at = rests
	s.dir = out
	s.yaw = atan2(-out.x, -out.y)
	s.side = 1 if (land - rests).dot(Vector2(cos(s.yaw), -sin(s.yaw))) >= 0.0 else -1
	s.G = BeachHaul.ground(rests, out, high)
	s.P = BeachHaul.plan(s.G)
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
	var span := float(S.out_to) - o0
	var have := clampf(float(S.get("ramp_share", 0.0)), 0.0, 0.9) * span * day_s
	var g := float(S.get("gather", 0.0)) * (1.0 - float(S.get("ramp_share", 0.0))) * span * day_s
	var t0 := (ph - o0) * day_s
	var t1 := have - (b1 - ph) * day_s                         # seconds since it was back at its place on the water
	if ph < o0 or ph >= b1 or have <= 0.0:
		if late and _d < INF and _d > 0.0:
			there = false
			return _pull(maxf(0.0, _d - real * float(BeachHaul.cfg.simple.catches_up)), crew, real, move)
		var after := (ph - b1) * day_s
		_put(0.0, move)
		if crew != null:
			crew.sail("moored", afloat(), yaw, afloat(), real)
		if have > 0.0 and after >= 0.0 and after < float(BeachHaul.cfg.times.lingers) and not (walks and Engine.get_process_frames() > goes):
			_draw({"part": "end", "t": BeachHaul.cfg.times.end, "heave": P.heaves, "d": 0.0, "moves": false, "tau": 99.0}, false, crew)   # the walkers of the town (P1) set off when their fish has landed, a blink later
		else:
			_stop(crew)
		return true
	walks = false
	var morning := ph < float(S.back_from)
	var t := t0 if morning else t1
	if t < -g or morning and t > have + g:
		_stop(crew)
		_d = INF
		return false
	var a := BeachHaul.whole_at(P, t, have, g, morning)
	if morning and t > have or not morning and t < 0.0:
		ahead = float(a.d) - BeachHaul.afloat(P)
		_stop(crew)
		_d = float(a.d)
		return false
	if late and _d < INF and float(a.d) < _d - real * float(BeachHaul.cfg.simple.catches_up):
		there = false
		return _pull(maxf(float(a.d), _d - real * float(BeachHaul.cfg.simple.catches_up)), crew, real, move)
	if fast > float(BeachHaul.cfg.simple.speed) and str(a.part) == "heave":     # too quick to see the heaves: one long pull
		var u := (float(a.heave) + float(a.t) / BeachHaul._one(P)) * float(BeachHaul.cfg.heave.metres)
		return _pull(u if morning else float(P.touch) - u, crew, real, move, morning)
	_put(float(a.d), move)
	_seat(crew, real)
	_draw(a, morning, crew)
	return true


## The boat in one long pull: they lean back in one pose and go along with it.
func _pull(d: float, crew: GozzoNew, real: float, move: Callable, morning := false) -> bool:
	_put(d, move)
	_seat(crew, real)
	var u := float(BeachHaul.cfg.simple.pose)
	var went := BeachHaul.gone(u) * float(BeachHaul.cfg.heave.metres)
	var one := BeachHaul._one(P)
	for who in ["man", "boy"]:
		_figure(who, {"clip": "push" if morning else "loop", "t": u * one, "d": d + (-went if morning else went), "back": 0.0, "aboard": 0.0}, crew)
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
		_figure(who, c, crew)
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
	mi.set_instance_shader_parameter("rows", m[0])
	mi.set_instance_shader_parameter("part", m[1])
	var aboard := float(c.aboard)
	var still := float(c.d) + float(c.back)                     # the ground under him stays; the boat may be somewhere else by now
	var d := lerpf(still, _d + float(c.back), aboard if c.clip in ["in", "out"] else 0.0)
	if str(c.clip) in ["loop", "astern", "push"]:               # a heave is so long along the slope, and that much shorter over the map: made up for bit by bit
		d += (1.0 if c.clip == "push" else -1.0) * float(c.t) / BeachHaul._one(P) * float(BeachHaul.cfg.heave.metres) * (1.0 - cos(atan(float(parts.slope))))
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
	if who == "boy" and aboard < 1.0 and str(c.clip) in ["in", "loop", "astern", "push", "dawnR", "dawnL"]:
		sa = sin(atan(tan_))
		var ca := cos(atan(tan_))
		var q := clampf(z, -2.4, 2.4) - float(c.back)
		var rail := 0.58
		var gone := float(c.d) - _d                                 # how far the boat has gone since the piece began, inland
		var w := q + float(c.back)
		var was := Vector2(sa * w + ca * (rail + keel) + gone * tan_, ca * w - sa * (rail + keel) + gone)     # up, and along
		var real := lies(_d) * Vector3(0.0, rail, q)
		hold = Vector2(real.y - was.x, (d - _along(real)) - was.y)
		hold = Vector2(clampf(hold.x, feet - 0.3, feet + 0.3), clampf(hold.y, -0.15, 0.15))
	mi.set_instance_shader_parameter("ground", Vector4(base, tilt, hold.x, hold.y))
	mi.set_instance_shader_parameter("boat", in_boat)
	if who == "man":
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
		var from := leaves_from(boy)
		var stood: Vector3 = _who[who].transform.affine_inverse() * Vector3(from.x, 0.0, from.y)
		var f := leaves_facing(boy)
		var turned := atan2(f.x, f.y) - yaw
		_who[who].set_instance_shader_parameter("stood", Vector4(cos(turned), sin(turned), stood.x, stood.z))
	var mi: MeshInstance3D = _who[who]
	var W: Dictionary = parts[who].clips[("carry" if not still else "stand") if load_ or not boy else ("stroll" if not still else "rest")]
	var m := moment(W, fposmod(steps, 1.0) * float(W.seconds))
	mi.set_instance_shader_parameter("rows2", m[0])
	mi.set_instance_shader_parameter("part2", m[1])
	mi.set_instance_shader_parameter("goes", Vector2(maxf(k, 0.001), where.origin.y))
	mi.set_instance_shader_parameter("pick", Vector3(clothes.r, clothes.g, clothes.b))
	mi.transform = where
	mi.visible = true
	return fists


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
	if _ropes.is_empty():
		for i in 3:
			var mi := GozzoNew._mesh(boat, "Rope%d" % i, _cord, 1.0)
			mi.top_level = true
			mi.set_meta("not_hull", true)
			mi.visibility_range_end = 120.0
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
