class_name BigToss
extends TossShow
## 26 Dec 2026 (Adam: "Yes, give it to the bigger boats"): a tartana or a leudo that comes alongside a quay with a bollard in reach of her bow: one of her own crew tosses the rope over it. The man, his
## movement, the rope and the loop are the fishing gozzo's (toss_show.gd, rope_toss.gd); new is only where he stands (a small frame of his own on the deck, turned to the bollard), that the rope is
## made fast to the boat's own bitt and goes over her rail, and that he comes and goes by fading, for he has work elsewhere on board. Nothing in the rules knows of it: when a boat is home, and when her goods
## are ashore, is as ever. One of these for each berth, kept on the boat as the meta "big_toss" (Mooring.big_toss). Numbers: data/toss.json "big".

var kind := ""
var stand: Node3D                      # his frame on the deck: in it all is as it is in a gozzo
var lies: MeshInstance3D               # the rope at rest, a part of the boat's MooringLine
var away := 1.0                        # how much of him is at his post on board (HoistShow, SailingBoat)
var _post := Vector3.ZERO
var _coil_lies := Vector3.ZERO
var _lead := Vector3.ZERO
var _slants := 1.0


static func numbers() -> Dictionary:
	RopeToss.ready()
	return RopeToss.cfg.big


## Where he stands for a bollard at `stone` (the boat's own frame, on the ground): {"side", "at": his place, "turn": radians}. Empty: he cannot reach it.
static func place(kind_: String, stone_: Vector2) -> Dictionary:
	var B := numbers()
	var P: Array = B[kind_].stands
	var sd := 1.0 if stone_.x > 0.0 else -1.0
	var at := Vector3(sd * float(P[0]), P[1], P[2])
	var to := stone_ - Vector2(at.x, at.z)
	if to.length() > float(B.far) or to.x * sd <= 0.0 or absf(rad_to_deg(atan2(to.y, to.x * sd))) > float(B.aside):
		return {}
	return {"side": sd, "at": at, "turn": atan2(to.x, to.y)}


## The rail's top where a straight line on the plan from a to b (the boat's own frame) goes over it.
static func rail(kind_: String, sd: float, a: Vector2, b: Vector2) -> Vector3:
	var R: Array = numbers()[kind_].rail
	for i in R.size() - 1:
		var p := Vector2(sd * float(R[i][1]), R[i][0])
		var q := Vector2(sd * float(R[i + 1][1]), R[i + 1][0])
		var hit = Geometry2D.segment_intersects_segment(a, b, p, q)
		if hit != null:
			var u := p.distance_to(hit) / p.distance_to(q)
			return Vector3(hit.x, lerpf(R[i][2], R[i + 1][2], u), hit.y)
	return Vector3.INF


## sp: the boat's berth, at_: the bollard, deck: how high its foot stands, look: the ropes' material. null: this boat is tied up as ever.
static func fit(boat_: Node3D, sp: Dictionary, at_: Vector2, deck: float, look: Material) -> BigToss:
	if not RopeToss.on() or not boat_.has_meta(&"big_boat") or not numbers().has(str(boat_.get_meta(&"big_boat"))):
		return null
	var kind_ := str(boat_.get_meta(&"big_boat"))
	var home := Transform3D(Basis(Vector3.UP, float(sp.yaw)), Vector3(sp.at.x, 0.0, sp.at.y))
	var from_boat := home.affine_inverse() * Vector3(at_.x, 0.0, at_.y)
	var there := place(kind_, Vector2(from_boat.x, from_boat.z))
	if there.is_empty():
		return null
	var bitt := BigBoats.bitt(boat_, true, from_boat.x)
	var over := rail(kind_, there.side, Vector2(bitt.x, bitt.z), Vector2(from_boat.x, from_boat.z))
	if over == Vector3.INF:
		return null
	ready()
	var s := BigToss.new()
	s.boat = boat_
	s.kind = kind_
	s._look = look
	s.bent = bones()
	s.rests = RopeToss.rests_at(0.0)
	s.stone = Vector3(at_.x, deck + s.rests, at_.y)
	s.side = there.side
	s.stand = Node3D.new()
	s.stand.name = "TossStand"
	s.stand.set_meta(&"not_hull", true)
	var turn := Basis(Vector3.UP, there.turn)
	s.stand.transform = Transform3D(turn, (there.at as Vector3) - turn * Vector3(0.0, float(parts.floor), float(RopeToss.cfg.reach.stands)))
	boat_.add_child(s.stand)
	var inv := s.stand.transform.affine_inverse()
	var C: Array = numbers()[kind_].coil
	s._post = inv * bitt
	s._coil_lies = inv * Vector3(there.side * float(C[0]), C[1], C[2])
	s._lead = inv * (over + Vector3.UP * 0.035)
	s._slants = minf(2.5, 1.0 / maxf(0.2, absf(cos(there.turn - PI * 0.5 * there.side))))
	s.coil = _strip(s.stand, "RopeCoil", look)
	var m := ArrayMesh.new()
	_draw(m, s._lying(float(RopeToss.cfg.coil.turns), true), Vector3.ZERO, Vector3.ZERO)
	s.coil.mesh = m
	s.coil.visibility_range_end = float(RopeToss.cfg.seen.loop)
	return s


func free_nodes() -> void:
	if is_instance_valid(stand):
		stand.queue_free()


## The rope as she lies tied, as a part of `line` (the boat's MooringLine): seen as long as that is, but for the time he works with it.
func rest_on(line: Node3D, home: Transform3D) -> void:
	lies = _strip(line, "BowRope", _look)
	lies.transform = stand.transform
	lies.mesh = at_rest(home * stand.transform)
	lies.visibility_range_end = float(HarbourMaster.cfg.line.fades[1]) + 2.0
	lies.extra_cull_margin = 1.0


## Once a frame, when the boat is where the rules have her and before the sea lifts her. left: seconds of the game's day until she lies at the berth (below 0: since then; INF: she is not on her way to it);
## fast: how many times the normal speed the day runs; t: the boat, eye: the camera.
func go(left: float, fast: float, t: Transform3D, eye: Vector3) -> void:
	var B := numbers()
	c = float(B.home[kind]) - left if left < INF else -INF
	var end := float(RopeToss.cfg.clip.end)
	if c < float(B.leaves) - 0.5 or c >= end:
		_does = 0
	elif _does == 0:
		_does = 1 if fast <= float(RopeToss.cfg.clip.fastest) else -1      # (once begun he goes on)
	var works := _does == 1
	var F: Dictionary = Berthing.cfg.fade
	away = 1.0
	if works:
		away = maxf(1.0 - clampf((c - float(B.leaves)) / float(F.out), 0.0, 1.0), clampf((c - float(B.back)) / float(F["in"]), 0.0, 1.0))
	var much := minf(clampf((c - float(B.comes)) / float(F["in"]), 0.0, 1.0), 1.0 - clampf((c - float(B.goes)) / float(F.out), 0.0, 1.0)) if works else 0.0
	var has := works and c >= _has_it()                        # (the rope is in his hands from the middle of his coming on)
	var tied := lies != null and is_instance_valid(lies) and (lies.get_parent() as Node3D).visible
	if lies != null and is_instance_valid(lies):
		lies.visible = not works
	coil.visible = not has and (works or not tied)
	if much <= 0.0:
		if man != null:
			man.visible = false
	else:
		if man == null:
			Rowing.ready()
			man = GozzoNew._mesh(stand, "TossMan", way(bent).mesh, float(Rowing.cfg.look.lighter.crew))
			man.set_meta("not_hull", true)
			man.visibility_range_end = float(Rowing.cfg.look.crew_seen)
			man.set_instance_shader_parameter("pick", SailingBoat._clothes(_who()))
		man.visible = true
		man.set_instance_shader_parameter("seen", much)
	if not has and rope != null:
		rope.visible = false
	if has or much > 0.0:
		_work(t * stand.transform, eye)
		if tied and has and (rope == null or not rope.visible):                  # (too far off to draw the toss: she just lies tied)
			lies.visible = true


## The second at which coil and loop are in his hands.
static func _has_it() -> float:
	return float(numbers().comes) + 0.5 * float(Berthing.cfg.fade["in"])


## Which of the crew it is, by his clothes: the third man of a leudo, the second of a tartana.
func _who() -> int:
	var k := 2 if kind == "leudo" else 1
	if boat.has_meta(&"hoist"):
		return (boat.get_meta(&"hoist") as HoistShow).who + k
	return ((boat.get_meta(&"sailing") as SailingBoat)._who if boat.has_meta(&"sailing") else 0) + k


## ---- where it is another way than in a gozzo

func _holder() -> Node3D:
	return stand


func _has_rope() -> bool:
	return c >= _has_it()


func _coil_at() -> Vector3:
	return _coil_lies


func _post_at() -> Vector3:
	return _post


func _lead_at() -> Vector3:
	return _lead


func _past(bow: Vector3, lead: Vector3) -> Vector3:
	return Vector3(bow.x, maxf(bow.y, lead.y), bow.z)


func _has_stem() -> bool:
	return false


func _slant() -> float:
	return _slants


func _held(c_: float) -> float:
	var D: Array = numbers().drops
	var u := clampf((c_ - float(D[0])) / (float(D[1]) - float(D[0])), 0.0, 1.0)
	return 1.0 - u * u if c_ >= _has_it() else 0.0


func _taken(c_: float) -> float:
	return 1.0 if c_ >= _has_it() else 0.0


func _holds(c_: float) -> float:
	var L: Array = numbers().lets_go
	return 1.0 - smoothstep(float(L[0]), float(L[1]), c_)


func _lies_down(a: Vector3, rear: Vector3, front: Vector3, tie: float) -> Array:
	return [rear.lerp(a.lerp(_post, 0.35) + Vector3.DOWN * 0.02, tie), front.lerp(a.lerp(_post, 0.8), tie)]


## Nothing of the rope aboard lies lower than the deck he stands on.
func strands(c_: float, to_boat: Transform3D, fine: bool) -> Array:
	var out := super(c_, to_boat, fine)
	var least := float(parts.floor) + 0.02
	for s in out:
		var p: PackedVector3Array = s[0]
		var g: PackedFloat32Array = s[1]
		for i in p.size():
			if g[i] == 0.0 and p[i].y < least:
				p[i].y = least
		s[0] = p
	return out
