class_name TossShow
extends RefCounted
## T5 (29 Dec 2026): draws the man of a fishing gozzo who tosses his rope on to a bollard as he comes home to a quay, the coil, the rope, the loop that flies and the loop round the
## stone at rest. One of these for each fishing gozzo that has its berth at a quay with a bollard in reach (make(), called by Mooring.tie). When and how fast: scripts/rope_toss.gd.
## His movement was made beforehand (kit/props/gozzo/toss_bones.res, tools/bake_bones.gd; his clothes: tools/kit/people/legs); the rope is worked out here from where his two hands are at that moment. It is one flat strip that
## turns to the eye, with the look of every other mooring rope (shaders/rope.gdshader), and the rope that is thrown ends in the very shape in which the boat then lies tied (strands()).
## Everything follows from the clock of the day: a load, a pause or another speed in the middle always end with one rope and one man.

static var parts := {}                 # toss_bones.res, or toss.res (the man before his new clothes) with the start word --pointtoss (Y9)
static var _ways := {}                 # Y9: false = him as finished points, true = him as bones; what has been read of the two
static var _coil: ArrayMesh            # the coil as it lies on the little foredeck while the boat is out: the same for every boat
static var _clip := {}
static var _sizes := PackedInt32Array()  # _draw: how long the strands were last time, and the triangles that go with them
static var _corners := PackedInt32Array()

var boat: Node3D
var crew: GozzoNew
var stone := Vector3.ZERO              # in the world: the middle of the loop once it lies round the bollard
var rests := 0.33                      # how high over the paving that is
var side := -1.0                       # past which side of the stem the rope goes (+1: his left)
var man: MeshInstance3D
var rope: MeshInstance3D               # while he works with it
var coil: MeshInstance3D               # while the boat is out
var _does := 0                         # this trip home: 0 not known yet, 1 he tosses, -1 he does not
var c := -INF                          # which second of his movement it is
var bent := false                      # Y9: he is drawn from bones
var _look: Material


static func ready() -> void:
	RopeToss.ready()
	if not parts.is_empty():
		return
	GozzoNew.ready()
	parts = way(bones())
	_clip = {"count": parts.count, "seconds": parts.seconds, "row": 0}


## Y9 (26 Dec 2026, on since v1.441): is he bent by bones, or read from finished points as before?
static func bones() -> bool:
	var B: Dictionary = RopeToss.cfg.bones
	return bool(B.on) and not OS.get_cmdline_user_args().has(str(B.word))


## Y9: which row of the bones it is at a second of the movement, with the part of the way to the next one (the rows lie close together where he is swift).
static func row_at(times: PackedFloat32Array, c_: float) -> float:
	var i := clampi(times.bsearch(c_, false) - 1, 0, times.size() - 2)
	return i + clampf((c_ - times[i]) / (times[i + 1] - times[i]), 0.0, 1.0)


## Y9: his mesh with its material, and all that goes with the movement, one way or the other. Only what is asked for is read.
static func way(bent_: bool) -> Dictionary:
	if _ways.has(bent_):
		return _ways[bent_]
	var P: Dictionary = (load("res://kit/props/gozzo/toss_bones.res" if bent_ else "res://kit/props/gozzo/toss.res") as Resource).get_meta("toss")
	for i in (P.mesh as ArrayMesh).get_surface_count():                       # 0: his head, arms and hands; 1: his clothes and boots, with a picture of their own (tools/kit/people/legs)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/bones_man.gdshader" if bent_ else "res://shaders/toss_man.gdshader")
		m.set_shader_parameter("colour", load("res://kit/people/man_c.webp" if i == 0 else "res://kit/people/legs_c.webp"))
		m.set_shader_parameter("bumps", load("res://kit/people/man_n.webp" if i == 0 else "res://kit/people/legs_n.webp"))
		if bent_:
			for k in ["bones", "bone_count", "about"]:
				m.set_shader_parameter(k, P[k])
			for k in ["folds", "fold_count", "fold_first"]:
				m.set_shader_parameter(k, P.folds[i][k])
			m.set_shader_parameter("dir_part", float(P.dir))
		else:
			m.set_shader_parameter("places", P.places)
			m.set_shader_parameter("turns", P.turns)
			m.set_shader_parameter("points", int(P.points))
		(P.mesh as ArrayMesh).surface_set_material(i, m)
	_ways[bent_] = P
	return P


## sp: the boat's berth (HarbourMaster), at: the bollard, deck: how high its foot stands, look: the ropes' material. null: this boat is tied up as ever.
static func make(boat_: Node3D, sp: Dictionary, at: Vector2, deck: float, look: Material) -> TossShow:
	if not RopeToss.on() or not boat_.has_meta("crew"):
		return null
	ready()
	var home := Transform3D(Basis(Vector3.UP, float(sp.yaw)) * Basis.from_scale(boat_.scale), Vector3(sp.at.x, 0.0, sp.at.y))
	var from_boat := home.affine_inverse() * Vector3(at.x, 0.0, at.y)
	if not RopeToss.in_reach(Vector2(from_boat.x, from_boat.z + RopeToss.way_left(float(RopeToss.cfg.clip.go)) - float(RopeToss.cfg.reach.stands))):
		return null
	var s := TossShow.new()
	s.boat = boat_
	s.crew = boat_.get_meta("crew")
	s._look = look
	s.bent = bones()
	s.rests = RopeToss.rests_at(from_boat.x)
	s.stone = Vector3(at.x, deck + s.rests, at.y)
	s.side = 1.0 if from_boat.x > float(RopeToss.cfg.reach.other_side) else -1.0
	s.coil = _strip(boat_, "RopeCoil", look)
	if _coil == null:
		_coil = ArrayMesh.new()
		_draw(_coil, s._lying(float(RopeToss.cfg.coil.turns), true), Vector3.ZERO, Vector3.ZERO)
	s.coil.mesh = _coil
	s.coil.visibility_range_end = float(RopeToss.cfg.seen.loop)
	s.coil.visible = false
	boat_.set_meta("toss", s)
	return s


static func _strip(to: Node3D, name: String, look: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.material_override = look
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("not_hull", true)
	to.add_child(mi)
	return mi


## The rope as the boat lies tied with it: from the bitt on the foredeck, past the stem, to the loop round the stone.
func at_rest(home: Transform3D) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var inv := home.affine_inverse()
	_draw(mesh, strands(float(RopeToss.cfg.clip.end), inv, true), inv * stone, stone)
	return mesh


## Once a frame, before the crew is told what to do. ph, S: the part of the day and the boat's hours; day_s: seconds of a day; course: its way home; fast: how many times the normal speed the day runs.
## held: for so long (a part of the day) after it is home he stands as he ended (Y8: until the fish is sent off).
## Gives back the moment of the day at which the boat's course has it where it is now (it glides in slower than its course says).
func when(S: Dictionary, ph: float, day_s: float, course: PackedVector2Array, fast: float, held := 0.0) -> float:
	c = -INF
	if ph <= float(S.back_from) or ph >= float(S.back_to) + held:       # (not on its way home: nothing to work out)
		_does = 0
		return ph
	var metres := BoatRoutes.length(course)
	var at := RopeToss.slowed(ph, S, day_s, metres)
	if RopeToss.pace(metres, (float(S.back_to) - float(S.back_from)) * day_s, float(S.get("gather", 0.0))) > 0.0:
		c = float(RopeToss.cfg.clip.end) - maxf(0.0, float(S.back_to) - ph) * day_s
	if c < 0.0:
		_does = 0
	elif _does == 0 and fast < float(RopeToss.cfg.clip.jump):   # (once begun he goes on, whatever the speed does; right after a load the clock has jumped, which is no speed: the next frame tells)
		_does = 1 if fast <= float(RopeToss.cfg.clip.fastest) else -1
	if crew.behind():                                          # it still waits for its net, or is behind its course because of it
		_does = -1
	return at


## Y8: is the rope in his hands, or lying where he tossed it (so that it is drawn here)?
func busy() -> bool:
	return _does == 1 and c >= 0.0


## The same frame: what his crew does. moored: the boat is at its place.
func tell(moored: bool) -> void:
	var R := crew.rowing
	crew.lay_by = not moored and c > -(R.oars_seconds + float(Rowing.cfg.stroke.settle) + 0.15)
	var on_ := not moored and _does == 1 and c >= 0.0
	if on_:
		R.settled()
	if on_ and man == null:
		man = GozzoNew._mesh(boat, "TossMan", way(bent).mesh, float(Rowing.cfg.look.lighter.crew))
		man.set_meta("not_hull", true)
		man.visibility_range_end = float(Rowing.cfg.look.crew_seen)
		man.set_instance_shader_parameter("pick", GozzoNew.clothes(crew.place))
		crew.tosser = man
	if man != null:
		man.visible = on_
	crew.up(on_, false)
	coil.visible = not moored and not (on_ and c >= float(parts.marks.take))
	if rope != null and not (on_ and c >= float(parts.marks.take)):
		rope.visible = false


## The same frame, once it is known where the boat is drawn: his pose, and the rope. eye: where the camera is; beyond seen.toss nothing is worked out.
func show(t: Transform3D, eye: Vector3) -> void:
	if man == null or not man.visible:
		return
	_work(t, eye)


## He and the rope at the second c. t: the frame they are in, as it lies in the world.
func _work(t: Transform3D, eye: Vector3) -> void:
	var far := t.origin.distance_to(eye)
	if far > float(RopeToss.cfg.seen.toss):
		if rope != null:
			rope.visible = false
		return
	var inv := t.affine_inverse()
	var m := BeachHaulShow.moment(_clip, c)
	var mid := _middle(m)
	if man == null:
		pass
	elif bent:
		man.set_instance_shader_parameter("row", row_at(way(true).times, c))
	else:
		man.set_instance_shader_parameter("rows", m[0])
		man.set_instance_shader_parameter("part", m[1])
	if man != null:
		man.set_instance_shader_parameter("aim", Vector3(_aim(c, mid, inv * stone), mid.x, mid.y))
	if not _has_rope():
		return
	if rope == null:
		rope = _strip(_holder(), "TossRope", _look)
		rope.mesh = ArrayMesh.new()
		rope.custom_aabb = AABB(Vector3(-6, -1, -1), Vector3(12, 6, 12))
	rope.visible = true
	rope.set_instance_shader_parameter("bold", float(RopeToss.cfg.seen.bold) * (1.0 - smoothstep(float(parts.marks.fast), float(RopeToss.cfg.clip.end) - 0.2, c)))
	_draw(rope.mesh, strands(c, inv, far < float(RopeToss.cfg.seen.loop)), inv * stone, stone)


static func _middle(m: Array) -> Vector2:
	var o := Vector2.ZERO
	for i in 4:
		o += (parts.middle[int(m[0][i])] as Vector2) * float(m[1][i])
	return o


## How far he is turned to the bollard, radians to his left.
static func _aim(c_: float, mid: Vector2, to: Vector3) -> float:
	var K: Dictionary = parts.marks
	var most := deg_to_rad(float(RopeToss.cfg.reach.turns))
	return clampf(atan2(to.x - mid.x, to.z - mid.y), -most, most) * smoothstep(float(K.ready), float(K.back2), c_) * (1.0 - smoothstep(float(K.fast) - 0.5, float(K.fast), c_))


## Both his hands at a second of the movement: [left, right] as [where, the way a rope runs through it, how much it holds (0 open to 1)], turned as the shader turns him.
static func hands(c_: float, to: Vector3) -> Array:
	var m := BeachHaulShow.moment(_clip, c_)
	var mid := _middle(m)
	var a := _aim(c_, mid, to)
	var out := []
	for h in 2:
		var p := Vector3.ZERO
		var x := Vector3.ZERO
		var open := 0.0
		for i in 4:
			var k := int(m[0][i]) * 2 + h
			p += (parts.hands[k] as Vector3) * float(m[1][i])
			x += (parts.axes[k] as Vector3) * float(m[1][i])
			open += float(parts.opens[k]) * float(m[1][i])
		var turn := Basis(Vector3.UP, a * smoothstep(-0.02, 0.68, p.y))      # (toss_man.gdshader: twist_from)
		var o := turn * (p - Vector3(mid.x, 0.0, mid.y)) + Vector3(mid.x, 0.0, mid.y)
		out.append([o, (turn * x).normalized(), 1.0 - smoothstep(0.03, 0.48, open)])
	return out


## How much a hand still has to say in where the rope runs: what it holds, or, once it has let go, less and less for a quarter of a second (the rope sinks out of it, it does not snap down).
static func _let_go(c_: float, h: int, holds: float) -> float:
	var x := 0.0
	for i in 5:
		var at := clampf((c_ - 0.05 * (i + 1)) / float(_clip.seconds), 0.0, 1.0) * (int(_clip.count) - 1)
		var k := mini(int(at), int(_clip.count) - 2)
		x += 0.2 * (1.0 - smoothstep(0.03, 0.48, lerpf(parts.opens[k * 2 + h], parts.opens[k * 2 + 2 + h], at - k)))
	return maxf(holds, x)


## ---- what differs from boat to boat (scripts/big_toss.gd: a tartana, a leudo): where the coil lies, the bitt it is made fast to, where the rope goes over the rail, when he has it in his hands.
func _holder() -> Node3D:
	return boat


func _has_rope() -> bool:
	return c >= float(parts.marks.take)


func _coil_at() -> Vector3:
	return parts.coil


func _post_at() -> Vector3:
	return parts.post


func _lead_at() -> Vector3:
	return Vector3(side * absf(parts.lead.x), parts.lead.y, parts.lead.z)


## The rope where it leaves the boat: clear of the wood.
func _past(bow: Vector3, lead: Vector3) -> Vector3:
	return Vector3(side * maxf(absf(lead.x), side * bow.x), maxf(bow.y, lead.y), bow.z)


func _has_stem() -> bool:
	return true


## How much longer the way over the quay's edge is than straight across it.
func _slant() -> float:
	return 1.0


## How much his left hand has the coil, and how much his right has the loop.
func _held(c_: float) -> float:
	var K: Dictionary = parts.marks
	return smoothstep(float(K.take) + 0.06, float(K.ready) - 0.05, c_) * (1.0 - smoothstep(float(K.grip) - 0.12, float(K.grip) + 0.04, c_))


func _taken(c_: float) -> float:
	return smoothstep(float(parts.marks.take) + 0.08, float(parts.marks.ready), c_)


## How much his hands have a say in where the rope runs at all.
func _holds(_c: float) -> float:
	return 1.0


## Where the rope runs between coil and bitt, once it is made fast.
func _lies_down(_a: Vector3, rear: Vector3, front: Vector3, _tie: float) -> Array:
	return [rear, front]


## ---- the rope's shape, in the boat's own space. A strand = [its points, how much each goes with the bollard instead of the boat (0 to 1)].

## A ring or part of a coil: middle, which way its beginning lies, which way it faces, its half widths along and across, and how many times round.
static func ring(mid: Vector3, to: Vector3, up: Vector3, along: float, across: float, turns: float, w: float, rise := 0.0) -> Array:
	var e := up.cross(to).normalized()
	var n := maxi(3, int(ceilf(turns * float(RopeToss.cfg.loop.corners))))
	var p := PackedVector3Array()
	var g := PackedFloat32Array()
	for i in n + 1:
		var u := turns * i / n
		var r := 1.0 + (0.12 * sin(u * 2.4 + 1.0) if turns > 1.5 else 0.0)      # (no two turns of a coil are alike)
		p.append(mid + to * cos(u * TAU) * along * r + e * sin(u * TAU) * across * r + up * rise * (u if rise > 0.0 else 0.0) + e * (0.02 * sin(u * 5.1) if turns > 1.5 else 0.0))
		g.append(w)
	return [p, g]


## What lies on the foredeck: the coil, its inner end round the bitt, and (whole) the loop of the other end on top of it.
func _lying(turns: float, whole: bool) -> Array:
	var C: Dictionary = RopeToss.cfg.coil
	var r := float(C.across) * 0.5
	var out := [ring(_coil_at(), Vector3.LEFT, Vector3.UP, r, r, turns, 0.0, float(C.lies))]
	out.append(_inner(out[0][0]))
	if whole:
		out.append(ring(_coil_at() + Vector3(0.0, float(C.lies) * (turns + 1.0), 0.03), Vector3.LEFT, Vector3.UP, r * 0.8, r * 0.75, 1.0, 0.0))
	return out


## From the bitt to the last turn of the coil.
func _inner(of: PackedVector3Array) -> Array:
	var end := of[-1]
	var s := ring(_post_at() - Vector3(0.0, 0.03, 0.0), Vector3.BACK, Vector3.UP, 0.05, 0.05, 1.5, 0.0, 0.012)
	var p: PackedVector3Array = s[0]
	var g: PackedFloat32Array = s[1]
	var from := p[-1]
	for i in range(1, 7):
		var u := i / 6.0
		p.append(from.lerp(end, u) - Vector3.UP * 0.25 * from.distance_to(end) * u * (1.0 - u))
		g.append(0.0)
	return [p, g]


## The whole rope at a second of his movement, from the taking up of the coil until it is fast: where he holds it, where it flies, where it lies.
func strands(c_: float, to_boat: Transform3D, fine: bool) -> Array:
	var K: Dictionary = parts.marks
	var L: Dictionary = RopeToss.loop()
	var C: Dictionary = RopeToss.cfg.coil
	var low := to_boat * stone
	var H := hands(c_, low)
	var hl: Vector3 = H[0][0]
	var hr: Vector3 = H[1][0]
	var out := []
	# the coil: on the foredeck, up with his left hand, and laid down again
	var held := _held(c_)
	var r := float(C.across) * 0.5
	var turns := RopeToss.curve(C.turns_left, c_)
	var axis: Vector3 = H[0][1]
	var hang := _hangs(axis)
	var lies := Basis(Vector3.LEFT, Vector3.UP, Vector3.LEFT.cross(Vector3.UP))
	var bc := Basis(lies.get_rotation_quaternion().slerp(hang.get_rotation_quaternion(), held))
	var mid := _coil_at().lerp(hl - hang.x * r, held)
	var heap := ring(mid, bc.x, bc.y, r, r * lerpf(1.0, 0.8, held), turns, 0.0, float(C.lies))
	if fine:
		out.append(heap)
		out.append(_inner(heap[0]))
	var a: Vector3 = heap[0][0]                                  # where the rope leaves it
	# the loop: on the coil, in his right hand, in the air, over the stone, round it
	var go := float(K.go)
	var up := _taken(c_)
	var u := clampf((c_ - go) / (float(K.lands) - go), 0.0, 1.0)
	var fell := clampf((c_ - float(K.lands)) / float(L.falls), 0.0, 1.0)
	fell *= fell
	var tight := smoothstep(float(K.grip) - 0.1, float(K.grip) + 0.5, c_)
	var top := low + Vector3.UP * float(L.over)
	var hold := _swung(minf(c_, go), low)                        # how it hangs from his hand (or did as he let go)
	var from: Vector3 = hold[1]
	var ra := float(L.across) * 0.5
	var back := Vector3(-low.x, 0.0, float(RopeToss.cfg.reach.stands) + 1.1 - low.z).normalized()       # from the stone to the boat
	var flat := Basis(back, Vector3.UP, back.cross(Vector3.UP))
	flat.x = (flat.x - Vector3.UP * float(L.dips) * tight).normalized()
	flat = flat.orthonormalized()
	var b: Basis
	var centre: Vector3
	if c_ < go:
		b = Basis(lies.get_rotation_quaternion().slerp((hold[0] as Basis).get_rotation_quaternion(), up))
		centre = (_coil_at() + Vector3(0.0, float(C.lies) * (turns + 1.0), 0.03)).lerp(from, up)
	else:
		b = Basis((hold[0] as Basis).get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), smoothstep(0.0, 0.85, u)))
		centre = RopeToss.flight(from, top, u) if u < 1.0 else top.lerp(low, fell)
	var open := smoothstep(0.0, 0.5, u)
	var along := lerpf(lerpf(r * 0.8, float(L.hangs) * 0.5, up), ra, open)
	var across := lerpf(lerpf(r * 0.75, float(L.hangs) * 0.28, up), ra, open)
	along = lerpf(along, float(L.round_stone), tight)
	across = lerpf(across, float(L.round_stone), tight)
	var far_ := smoothstep(0.0, 1.0, u)
	if fine or u > 0.0:
		out.append(ring(centre, b.x, b.y, along, across, 1.0, far_))
	var knot := centre + b.x * along
	out.append(_line(c_, a, knot, H, low, far_, u))
	if fine:                                                     # the end of the rope, tucked back into it: a hand's breadth of double rope behind the loop
		var main: PackedVector3Array = out[-1][0]
		var before := knot + (main[-3] - knot).normalized() * minf(0.2, main[-3].distance_to(knot))
		var off := b.y * 0.012
		out.append([PackedVector3Array([knot + b.z * 0.02, knot.lerp(before, 0.5) + off + b.z * 0.014, before + off * 0.3]), PackedFloat32Array([far_, far_, far_])])
	return out


## The coil in a fist: a ring that hangs down from it. x: up to the fist, y: the way the ring faces.
static func _hangs(axis: Vector3) -> Basis:
	var y := Vector3(axis.z, 0.0, -axis.x)
	y = y.normalized() if y.length() > 0.05 else Vector3.RIGHT
	return Basis(Vector3.UP, y, Vector3.UP.cross(y))


## The loop in his right hand: [how it hangs, where its middle is]. It lags behind while he swings it.
static func _swung(c_: float, low: Vector3) -> Array:
	var L: Dictionary = RopeToss.loop()
	var now: Array = hands(c_, low)[1]
	var way: Vector3 = (now[0] as Vector3) - (hands(maxf(0.0, c_ - 0.08), low)[1][0] as Vector3)
	var x := (Vector3.UP + way / 0.08 * float(L.lags)).normalized()
	var side_ := Vector3(low.x, 0.0, low.z).normalized().cross(Vector3.UP)   # it swings in the plane of the throw
	var y := (side_ - x * side_.dot(x)).normalized()
	return [Basis(x, y, x.cross(y)), (now[0] as Vector3) - x * float(L.hangs) * 0.5]


## The rope between the coil and the loop.
func _line(c_: float, a: Vector3, knot: Vector3, H: Array, low: Vector3, far_: float, u: float) -> Array:
	var K: Dictionary = parts.marks
	var L: Dictionary = RopeToss.loop()
	var p := PackedVector3Array()
	var g := PackedFloat32Array()
	var grips := float(K.grip)
	var d := a.distance_to(knot)
	var hangs := 0.5 * sqrt(maxf(0.0, pow(float(L.between), 2.0) - d * d)) * smoothstep(float(K.take) + 0.1, float(K.ready), c_)
	if c_ < float(K.go):                                         # from his left hand to his right: what hangs between them
		for i in 13:
			var s := i / 12.0
			p.append(a.lerp(knot, s) - Vector3.UP * hangs * 4.0 * s * (1.0 - s))
			g.append(0.0)
		return [p, g]
	# his hands on it: the one behind, and the one in front
	var on_ := smoothstep(float(K.lands), grips - 0.02, c_)
	var pulls := smoothstep(grips + 0.12, grips + 0.3, c_)
	var has := _holds(c_)
	var two := [[H[0][0], _let_go(c_, 0, float(H[0][2])) * pulls * has], [H[1][0], _let_go(c_, 1, float(H[1][2])) * on_ * has]]
	if (two[0][0] as Vector3).z > (two[1][0] as Vector3).z:
		two.reverse()
	var front := _natural(a, knot, two[1][0])
	var rear := _natural(a, front, two[0][0]).lerp(two[0][0], two[0][1])
	front = _natural(rear, knot, two[1][0]).lerp(two[1][0], two[1][1])       # (an open hand has no say in where the rope runs)
	rear = _natural(a, front, two[0][0]).lerp(two[0][0], two[0][1])
	rear = a.lerp(rear, on_)                                     # (while the loop flies the rope runs from the coil in his left hand)
	front = a.lerp(front, on_)
	var tie := smoothstep(float(K.fast), float(K.fast) + 0.3, c_)
	var lies := _lies_down(a, rear, front, tie)
	rear = lies[0]
	front = lies[1]
	var s1 := (rear - a).length()
	for i in 6:
		var s := i / 6.0
		p.append(a.lerp(rear, s) - Vector3.UP * 0.35 * s1 * s * (1.0 - s) * on_)
	p.append(rear)
	p.append(rear.lerp(front, 0.5))
	p.append(front)
	# past the stem, on its own side of it: never through the wood
	var lead := _lead_at()
	var over := smoothstep(lead.z + 0.15, lead.z + 1.1, knot.z)
	var bow := _natural(front, knot, lead)
	bow = bow.lerp(_past(bow, lead), over)
	bow = bow.lerp(lead, tie)
	# and round the bitt when he makes it fast
	if tie > 0.0:
		var post := _post_at()
		var way := Vector3(front.x - post.x, 0.0, front.z - post.z).normalized() if c_ < float(K.turn2) else Vector3.LEFT
		way = way.lerp(Vector3.FORWARD, smoothstep(float(K.turn1), float(K.turn2), c_)).normalized()
		var round_: PackedVector3Array = ring(post, way, Vector3.UP, 0.055, 0.055, 2.0 * clampf((c_ - float(K.fast)) / (float(K.turn2) - float(K.fast)), 0.02, 1.0), 0.0, 0.018)[0]
		for q in round_:
			p.append(front.lerp(q, tie))
	for i in p.size():
		g.append(0.0)
	# the free length: it flies after the loop, falls slack, comes tight
	var sag := RopeToss.curve(L.sags, c_) + hangs * (1.0 - u)
	var n := 16
	var last: Vector3 = p[-1]
	bow = last.lerp(bow, over)
	p.append(last.lerp(bow, 0.5))
	g.append(0.0)
	var edge := low.z - float(L.edge) * _slant() - (knot - bow).length() / n
	for i in n + 1:
		var s := float(i) / n
		var q := bow.lerp(knot, s) - Vector3.UP * sag * 4.0 * s * (1.0 - s)
		var stem := smoothstep(3.0, 3.2, q.z) * (1.0 - smoothstep(3.5, 3.7, q.z)) * (1.0 - smoothstep(1.42, 1.55, q.y)) * (1.0 - smoothstep(0.8, 1.0, s))
		if _has_stem():
			q.x = lerpf(q.x, side * maxf(side * q.x, 0.11), stem)
		if q.z > edge and u > 0.8:                                # (it lies on the edge of the quay, not in it)
			q.y = maxf(q.y, low.y - rests + 0.03)
		p.append(q)
		g.append(s * far_)
	return [p, g]


## The point of the line a..b that is as far forward as h.
static func _natural(a: Vector3, b: Vector3, h: Vector3) -> Vector3:
	return a.lerp(b, clampf((h.z - a.z) / (b.z - a.z), 0.0, 1.0)) if absf(b.z - a.z) > 0.05 else a


## Puts strands into a mesh as shaders/rope.gdshader wants them (Mooring._rope). tied: the stone in the boat's space, and in the world. (Written for speed: it is done every frame while he works.)
static func _draw(mesh: ArrayMesh, S: Array, tied: Vector3, world: Vector3) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var c0 := PackedVector4Array()
	var c1 := PackedVector3Array()
	var sizes := PackedInt32Array()
	for s in S:
		var p: PackedVector3Array = s[0]
		var g: PackedFloat32Array = s[1]
		var long := 0.0
		var k := p.size()
		sizes.append(k)
		var way := Vector3.FORWARD
		for i in k:
			var q := p[i]
			var before := p[i - 1] if i > 0 else q
			var d := (p[i + 1] if i < k - 1 else q) - before
			if d.length_squared() > 0.0000001:
				way = d.normalized()
			long += q.distance_to(before)
			v.append(q)
			v.append(q)
			n.append(way)
			n.append(way)
			uv.append(Vector2(-1.0, long))
			uv.append(Vector2(1.0, long))
			var t := Vector4(tied.x, tied.y, tied.z, g[i])
			c0.append(t)
			c0.append(t)
	c1.resize(v.size())
	c1.fill(world)
	if sizes != _sizes:                                          # (which corners make the triangles: the same from frame to frame most of the time)
		_sizes = sizes
		_corners = PackedInt32Array()
		var j := 0
		for k in sizes:
			for i in range(1, k):
				_corners.append_array([j + i * 2 - 2, j + i * 2, j + i * 2 - 1, j + i * 2, j + i * 2 + 1, j + i * 2 - 1])
			j += k * 2
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = n
	A[Mesh.ARRAY_TEX_UV] = uv
	A[Mesh.ARRAY_CUSTOM0] = c0.to_byte_array().to_float32_array()
	A[Mesh.ARRAY_CUSTOM1] = c1.to_byte_array().to_float32_array()
	A[Mesh.ARRAY_INDEX] = _corners
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
