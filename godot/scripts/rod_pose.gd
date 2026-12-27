class_name RodPose
extends RefCounted
## N1 (28 Dec 2026): how the man with the rod stands and moves. He is the man of the rope toss (kit/props/gozzo/toss_bones.res, drawn from bones since Y9); his new poses are not kept in
## a file but worked out once, when the first man with a rod is drawn, from the few poses in data/rod.json: his arms reach for the rod, his fists are those of the rope toss. Rules only:
## nothing here draws. A pose is a row of the picture `bones` that shaders/bones.gdshaderinc reads.

static var cfg := {}
static var clips := {}                 # "stand", "idle", "cast", "catch" -> {"row": its first row, "count", "seconds"}
static var bones: ImageTexture
static var rows := []                  # for each row: {"butt", "dir" (the rod), "left" (his left fist), "holds" (has it the end of the line), "line", "fish", "bend"}
static var _rest: Array[Vector3] = []
static var _fist := {}                 # finger bone -> how it lies in its shut hand; "axis20", "mid20" (and 21): the way through that fist, and its middle from the wrist


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/rod.json"))


## Everything above, once. P: toss_bones.res.
static func make(P: Dictionary) -> void:
	ready()
	if bones != null:
		return
	var from: Image = (P.bones as Texture2D).get_image()
	from.convert(Image.FORMAT_RGBAF)
	var n := int(P.bone_count)
	for b in n:
		var c := from.get_pixel(b * 2 + 1, 0)
		_rest.append(Vector3(c.r, c.g, c.b))
	_shut(P, from)
	var S: Dictionary = cfg.poses
	var all := []
	clips = {"stand": {"row": 0, "count": 1, "seconds": 1.0}}
	all.append({})
	for id in ["idle", "cast", "catch"]:
		var K: Array = S[id]
		var secs := float(K[-1].t)
		var many := int(round(secs / float(S.every))) + 1
		clips[id] = {"row": all.size(), "count": many, "seconds": secs}
		for i in many:
			all.append(_between(K, secs * i / (many - 1)))
	var im := Image.create_empty(from.get_width(), all.size() + 1, false, Image.FORMAT_RGBAF)
	im.fill(Color(0, 0, 0, 0))
	for x in n * 2:
		im.set_pixel(x, 0, from.get_pixel(x, 0))
	rows = []
	var about: Vector3 = P.about
	var last := []
	for r in all.size():
		var M := _pose(all[r])
		for b in n:
			var t: Transform3D = M.bones[b]
			var q := t.basis.get_rotation_quaternion()
			if r > 0 and q.dot(last[b]) < 0.0:                # (the short way from row to row)
				q = -q
			if r == 0:
				last.append(q)
			last[b] = q
			var at := t * _rest[b] - about
			im.set_pixel(b * 2, r + 1, Color(q.x, q.y, q.z, q.w))
			im.set_pixel(b * 2 + 1, r + 1, Color(at.x, at.y, at.z, 0.0))
		rows.append(M.has)
	im.convert(Image.FORMAT_RGBAH)
	bones = ImageTexture.create_from_image(im)


## Which row a movement is at after `t` seconds, for the shader.
static func row_at(id: String, t: float) -> float:
	var C: Dictionary = clips[id]
	var u := t / float(C.seconds)
	u = fposmod(u, 1.0) if id == "idle" else clampf(u, 0.0, 1.0)
	return float(C.row) + u * (int(C.count) - 1)


## What goes with that row: the rod's butt and its way, his left fist, the line and the fish.
static func at_row(row: float) -> Dictionary:
	var i := clampi(int(row), 0, rows.size() - 1)
	var j := mini(i + 1, rows.size() - 1)
	var u := row - i
	var a: Dictionary = rows[i]
	var b: Dictionary = rows[j]
	return {"butt": (a.butt as Vector3).lerp(b.butt, u), "dir": (a.dir as Vector3).lerp(b.dir, u).normalized(), "left": (a.left as Vector3).lerp(b.left, u),
		"line": (a.line as Vector3).lerp(b.line, u), "fish": a.fish, "bend": lerpf(a.bend, b.bend, u), "holds": lerpf(a.holds, b.holds, u)}


# ------------------------------------------------------------------ between two of the poses of the file

static func _between(K: Array, t: float) -> Dictionary:
	var i := 0
	while i < K.size() - 2 and float(K[i + 1].t) <= t:
		i += 1
	var a: Dictionary = K[i]
	var b: Dictionary = K[i + 1]
	var before: Dictionary = K[maxi(i - 1, 0)]
	var after: Dictionary = K[mini(i + 2, K.size() - 1)]
	var span := maxf(0.001, float(b.t) - float(a.t))
	var u := clampf((t - float(a.t)) / span, 0.0, 1.0)
	var read := func(P: Dictionary, k: String, c: int, d: float) -> float:
		var v = P.get(k, d)
		return float(v[c]) if v is Array else float(v)
	var mix := func(k: String, c: int, d: float) -> float:
		var va: float = read.call(a, k, c, d)
		var vb: float = read.call(b, k, c, d)
		# as quick on one side of a pose as on the other; at rest where it turns back
		var sa: float = (vb - read.call(before, k, c, d)) / maxf(0.001, float(b.t) - float(before.t)) * span
		var sb: float = (read.call(after, k, c, d) - va) / maxf(0.001, float(after.t) - float(a.t)) * span
		if i == 0 or (vb - va) * (va - read.call(before, k, c, d)) <= 0.0:
			sa = 0.0
		if i == K.size() - 2 or (read.call(after, k, c, d) - vb) * (vb - va) <= 0.0:
			sb = 0.0
		var u2 := u * u
		var u3 := u2 * u
		return va * (2.0 * u3 - 3.0 * u2 + 1.0) + sa * (u3 - 2.0 * u2 + u) + vb * (3.0 * u2 - 2.0 * u3) + sb * (u3 - u2)
	var out := {"pitch": mix.call("pitch", 0, 24.0), "grip": Vector3(mix.call("grip", 0, 0.0), mix.call("grip", 1, 0.0), mix.call("grip", 2, 0.0)), "lean": mix.call("lean", 0, 0.0),
		"twist": mix.call("twist", 0, 0.0), "head": Vector2(mix.call("head", 0, 0.0), mix.call("head", 1, 0.0)), "left": mix.call("left", 0, 1.0), "bend": mix.call("bend", 0, 0.0), "fish": int(a.get("fish", 0))}
	var ga = a.get("at", b.get("at", [0.1, 1.2, 0.4]))
	var gb = b.get("at", a.get("at", [0.1, 1.2, 0.4]))
	out["at"] = Vector3(ga[0], ga[1], ga[2]).lerp(Vector3(gb[0], gb[1], gb[2]), smoothstep(0.0, 1.0, u))
	var la = a.get("line", 0)                                    # (x: how much it is out of the water, y: how much of it is out, z: its angle)
	var lb = b.get("line", 0)
	var ra := Vector3(1.0, la[0], la[1]) if la is Array else Vector3(0.0, float(lb[0]) if lb is Array else 1.0, float(lb[1]) if lb is Array else 0.0)
	var rb := Vector3(1.0, lb[0], lb[1]) if lb is Array else Vector3(0.0, float(la[0]) if la is Array else 1.0, float(la[1]) if la is Array else 0.0)
	out["line"] = ra.lerp(rb, smoothstep(0.0, 1.0, u))
	return out


# ------------------------------------------------------------------ the figure

## How the fingers lie in his two shut fists (at a moment of the rope toss), seen from the hand.
static func _shut(P: Dictionary, from: Image) -> void:
	var t := float(cfg.figure.fist)
	var times: PackedFloat32Array = P.times
	var row := clampi(times.bsearch(t), 0, times.size() - 1)
	var turn := func(b: int) -> Quaternion:
		var c := from.get_pixel(b * 2, row + 1)
		return Quaternion(c.r, c.g, c.b, c.a).normalized()
	var joints: Dictionary = cfg.figure.joints
	var m := clampi(roundi(times[row] / float(P.seconds) * (int(P.count) - 1)), 0, int(P.count) - 1)
	for side in 2:
		var h := 20 + side
		var q: Quaternion = turn.call(h)
		for b in range(22 + side, 52, 2):
			_fist[b] = Basis(q.inverse() * (turn.call(b) as Quaternion))
		var c := from.get_pixel(h * 2 + 1, row + 1)
		var wrist := _joint(joints, h)
		var where := Vector3(c.r, c.g, c.b) + (P.about as Vector3) + q * (wrist - _rest[h])       # the wrist at that moment
		var ax: Vector3 = (q.inverse() * (P.axes[m * 2 + side] as Vector3)).normalized()
		if ax.dot(_joint(joints, 22 + side) - _joint(joints, 40 + side)) < 0.0:                    # along it to the side of his thumb
			ax = -ax
		_fist["axis%d" % h] = ax
		_fist["mid%d" % h] = q.inverse() * ((P.hands[m * 2 + side] as Vector3) - where)


static func _joint(joints: Dictionary, b: int) -> Vector3:
	var j: Array = joints[str(b)]
	return Vector3(j[1], j[2], j[3])


## A bone turned by B about its joint, which stays on the bone it hangs on.
static func _hang(M: Array, joints: Dictionary, b: int, B: Basis) -> void:
	var j := _joint(joints, b)
	var p: Transform3D = M[int(joints[str(b)][0])]
	M[b] = Transform3D(B, p * j - B * j)


static func _frame(d: Vector3, side: Vector3) -> Basis:
	var x := d.normalized()
	var y := (side - x * side.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## He himself: one Transform3D a bone, from the figure at rest to this pose. p = {}: he stands with his arms hanging.
static func _pose(p: Dictionary) -> Dictionary:
	var J: Dictionary = cfg.figure.joints
	var R: Dictionary = cfg.rod
	var M := []
	M.resize(_rest.size())
	M.fill(Transform3D())
	var lean := deg_to_rad(float(p.get("lean", 0.0)))
	var twist := deg_to_rad(float(p.get("twist", 0.0)))
	var head: Vector2 = p.get("head", Vector2.ZERO)
	for k in [[1, 0.45], [2, 0.75], [3, 1.0]]:
		_hang(M, J, k[0], Basis(Vector3.UP, twist * float(k[1])) * Basis(Vector3.RIGHT, lean * float(k[1])))
	_hang(M, J, 12, Basis(Vector3.UP, twist) * Basis(Vector3.RIGHT, lean * 0.7))
	_hang(M, J, 17, Basis(Vector3.UP, twist * 0.8 + deg_to_rad(head.y)) * Basis(Vector3.RIGHT, lean * 0.45 + deg_to_rad(head.x)))
	for b in [8, 9]:
		_hang(M, J, b, (M[3] as Transform3D).basis)
	var out := {"butt": Vector3.ZERO, "dir": Vector3(0, 0, 1), "left": Vector3.ZERO, "line": p.get("line", Vector3.ZERO), "fish": int(p.get("fish", 0)), "bend": float(p.get("bend", 0.0)), "holds": 0.0}
	if p.is_empty():
		for side in 2:
			var s := 1.0 if side == 0 else -1.0
			_hang(M, J, 13 + side, Basis(Vector3(0, 0, 1), -s * 0.30))
			_hang(M, J, 18 + side, Basis(Vector3(0, 0, 1), -s * 0.38) * Basis(Vector3.RIGHT, 0.45))
			_hang(M, J, 20 + side, Basis(Vector3(0, 0, 1), -s * 0.38) * Basis(Vector3.RIGHT, 0.40))
			for b in range(22 + side, 52, 2):
				_hang(M, J, b, (M[20 + side] as Transform3D).basis)
	else:
		var pitch := deg_to_rad(float(p.pitch))
		var yaw := twist * 0.6 + 0.05
		var d := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		var g: Vector3 = p.grip
		out.dir = d
		out.butt = g - d * float(R.held)
		_reach(M, J, 1, g, d)
		var on_rod := g + d * float(cfg.figure.apart)
		var much := clampf(float(p.left), 0.0, 1.0)
		var free := Vector3(-0.35, 0.90, 0.25).normalized()       # (how his fist lies when he holds the line)
		out.left = (p.at as Vector3).lerp(on_rod, much)
		_reach(M, J, 0, out.left, free.lerp(d, much).normalized())
		out.left = (M[20] as Transform3D) * (_joint(J, 20) + (_fist["mid20"] as Vector3))      # (where it really is: his arm may be too short)
		out.holds = 1.0 - much
	for k in cfg.figure.like:
		M[int(k)] = M[int(cfg.figure.like[k])]
	return {"bones": M, "has": out}


## One arm: the middle of its fist comes to `to`, with `along` running through the fist to the thumb's side; the wrist as straight as that allows. side 0 = his left.
static func _reach(M: Array, J: Dictionary, side: int, to: Vector3, along: Vector3) -> void:
	var sh := _joint(J, 13 + side)
	var el := _joint(J, 18 + side)
	var wr := _joint(J, 20 + side)
	var kn := (_joint(J, 28 + side) + _joint(J, 34 + side)) * 0.5
	var ax: Vector3 = _fist["axis%d" % (20 + side)]
	var mid: Vector3 = _fist["mid%d" % (20 + side)]
	var l1 := sh.distance_to(el)
	var l2 := el.distance_to(wr)
	var from: Vector3 = (M[8 + side] as Transform3D) * sh
	var pole0 := (el - sh) - (wr - sh).normalized() * (el - sh).dot((wr - sh).normalized())     # which way his elbow points at rest, and now
	var pole := Vector3(0.55 if side == 0 else -0.55, -1.0, -0.25)
	var fore := (to - from).normalized()
	var H := Basis()
	var B1 := Basis()
	var B2 := Basis()
	for i in 8:
		H = _frame(along, fore) * _frame(ax, kn - wr).transposed()
		var w := to - H * mid
		var v := w - from
		var L := minf(v.length(), (l1 + l2) * 0.995)
		v = v.normalized()
		var ca := (l1 * l1 + L * L - l2 * l2) / (2.0 * l1 * L)
		var up := (pole - v * pole.dot(v)).normalized()
		var k := from + v * l1 * ca + up * l1 * sqrt(maxf(0.0, 1.0 - ca * ca))
		var e := from + v * L
		B1 = _frame(k - from, up) * _frame(el - sh, pole0).transposed()
		B2 = _frame(e - k, up) * _frame(wr - el, pole0).transposed()
		fore = (e - k).normalized()
	var q := Quaternion((H * B2.transposed()).orthonormalized())                                 # half of the hand's turn is in the forearm already
	var tw := 2.0 * atan2(Vector3(q.x, q.y, q.z).dot(fore), q.w)
	B2 = Basis(fore, wrapf(tw, -PI, PI) * 0.5) * B2
	_hang(M, J, 13 + side, B1.orthonormalized())
	_hang(M, J, 18 + side, B2.orthonormalized())
	_hang(M, J, 20 + side, H.orthonormalized())
	for b in range(22 + side, 52, 2):
		var h: Basis = (M[20 + side] as Transform3D).basis
		_hang(M, J, b, (h * (_fist[b] as Basis)).orthonormalized())
