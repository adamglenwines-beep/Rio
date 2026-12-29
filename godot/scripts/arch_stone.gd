extends RefCounted
## ST4 (29 Dec 2026): the arch over the player's stairs in stone. Drawing only; where it stands and how large it is: scripts/stair_arch.gd. After the archway in Alassio (Adam's picture): rough
## brown stone in rows, larger below, patches of brick, a ring of narrow stones on edge, dark and deep inside. Numbers: data/stairs_dress.json `arch_look`.
## The stones are those of all walls (scripts/stone_wall.gd), so they come one by one while it is built, and far off the plain mass behind them stands in.

const StepLaying := preload("res://scripts/step_laying.gd")
const Arch := preload("res://scripts/stair_arch.gd")


static func look() -> Dictionary:
	Arch.C()
	return load("res://scripts/stair_extras.gd").cfg.arch_look


static func _c(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


static func draw(root: Node3D, A: Dictionary, tint: Color, works: StepLaying = null) -> void:
	var L := look()
	var D := Arch.C()
	var stone := tint * _c(L.brown)
	stone.a = 1.0
	var sw := StoneWall.new(hash([(A.c as Vector2).snapped(Vector2(0.02, 0.02)), "arch"]))
	sw.few = 5
	sw.what = StepLaying.ARCH
	var low := minf(float(A.ends[0].bot), float(A.ends[1].bot))
	if works != null:
		sw.lay = works
		works.arch = [maxf(low, float(A.ys) - 3.0), float(A.yt), float(L.begin), float(L.end)]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([(A.c as Vector2).snapped(Vector2(0.02, 0.02)), "rows"])
	var W := {"A": A, "L": L, "sw": sw, "rng": rng, "stone": stone, "grey": tint * _c(L.grey), "x": Vector3(A.x.x, 0, A.x.y), "z": Vector3(A.way.x, 0, A.way.y), "o": Vector3(A.c.x, 0, A.c.y), "ring": float(D.ring.deep), "patches": []}
	for i in int(L.brick.patches):                                 # (where it was mended)
		W.patches.append([rng.randf_range(-float(A.ends[0].x1), float(A.ends[1].x1)), rng.randf_range(float(A.y0) + 0.4, float(A.yt)), rng.randf_range(0.7, 1.3) * float(L.brick.size[0]), rng.randf_range(0.7, 1.3) * float(L.brick.size[1])])
	_rows(W, low)
	_ring(W, D)
	_cap(W, D)
	sw.commit(root)
	_mass(root, W, works)
	if works != null:
		_timber(root, W, works)


## One stone: x across, y up, z = -1 / +1 which face, with its size.
static func _one(W: Dictionary, x: float, y: float, face: float, l: float, h: float, col: Color, proud := 0.0) -> void:
	var rng: RandomNumberGenerator = W.rng
	var deep := float(W.A.t) * 0.5 + rng.randf_range(-0.01, 0.02) + proud
	var up := Vector3.UP.rotated(W.z, rng.randf_range(-0.02, 0.02))
	var along := (W.x as Vector3).rotated(Vector3.UP, rng.randf_range(-0.025, 0.025))
	(W.sw as StoneWall)._put(rng, (W.o as Vector3) + (W.x as Vector3) * x + Vector3.UP * y + (W.z as Vector3) * face * deep * 0.5, along, up, W.z, Vector3(maxf(0.05, l - 0.008), h - 0.006, deep), col, 0.35)


static func _vary(W: Dictionary, col: Color, by := 1.0) -> Color:
	var rng: RandomNumberGenerator = W.rng
	var v := 1.0 + rng.randf_range(-1.0, 1.0) * float(W.L.vary) * by
	var w := rng.randf_range(-0.05, 0.05)
	return Color(col.r * v * (1.0 + w), col.g * v, col.b * v * (1.0 - w))


static func _rows(W: Dictionary, low: float) -> void:
	var A: Dictionary = W.A
	var L: Dictionary = W.L
	var rng: RandomNumberGenerator = W.rng
	var Ro := float(A.R) + float(W.ring) * 0.96
	var y := low
	while y < float(A.yt) - 0.02:
		var is_low := y < float(A.y0) + float(L.low)
		var H: Array = L.low_row if is_low else L.row
		var h := rng.randf_range(H[0], H[1])
		if float(A.yt) - y - h < float(L.row[0]):
			h = float(A.yt) - y
		var at := y + h * 0.4
		var spans := []
		var inner := float(A.R)
		if at > float(A.ys):
			var v := (at - float(A.ys)) / (float(A.k) * Ro)
			inner = Ro * sqrt(maxf(0.0, 1.0 - v * v)) if v < 1.0 else 0.0
		if inner < 0.12:
			spans = [[-float(A.ends[0].x1), float(A.ends[1].x1)]]
		else:
			for e in A.ends:
				if y + h > float(e.bot):
					spans.append([-float(e.x1), -inner] if e.sd < 0.0 else [inner, float(e.x1)])
		for s: Array in spans:
			for face: float in [-1.0, 1.0]:
				_row(W, s[0], s[1], y, h, face, L.low_long if is_low else L.long)
		y += h


static func _row(W: Dictionary, x0: float, x1: float, y: float, h: float, face: float, long: Array) -> void:
	var L: Dictionary = W.L
	var rng: RandomNumberGenerator = W.rng
	var x := x0
	while x < x1 - 0.01:
		var l := rng.randf_range(long[0], long[1])
		if x + l > x1 - float(long[0]) * 0.75:
			l = x1 - x
		var m := x + l * 0.5
		if W.patches.any(func(p): return pow((m - p[0]) / p[2], 2.0) + pow((y + h * 0.5 - p[1]) / p[3], 2.0) < 1.0):
			var nh := maxi(1, roundi(h / float(L.brick.high)))
			for j in nh:
				var nl := maxi(1, roundi(l / float(L.brick.long)))
				for i in nl:
					_one(W, x + l * (i + 0.5) / nl, y + h * (j + 0.5) / nh, face, l / nl, h / nh, _vary(W, _c(L.brick.colour), 0.8), -0.015)
		else:
			_one(W, m, y + h * 0.5, face, l, h * rng.randf_range(0.93, 1.0), _vary(W, W.stone if rng.randf() > float(L.greys) else W.grey))
		x += l


## The stones on edge round the opening.
static func _ring(W: Dictionary, D: Dictionary) -> void:
	var A: Dictionary = W.A
	var rng: RandomNumberGenerator = W.rng
	var deep := float(W.ring)
	var R := float(A.R)
	var n := maxi(7, roundi(PI * (R + deep * 0.3) * (1.0 + float(A.k)) * 0.5 / float(D.ring.thick))) | 1
	for i in n:
		for face: float in [-1.0, 1.0]:
			var a := PI * (i + 0.5) / n
			var out := Vector2(cos(a), sin(a) / float(A.k)).normalized()
			var d := deep * rng.randf_range(0.88, 1.08)
			var p := Vector2(cos(a) * R, sin(a) * R * float(A.k)) + out * (d * 0.5 - 0.005)
			var thick := PI * (R + deep * 0.5) / n * rng.randf_range(0.9, 0.99)
			var pick := rng.randf()
			var col := _c(W.L.ring[-1][0])
			for e in W.L.ring:
				if pick < float(e[1]):
					col = _c(e[0])
					break
				pick -= float(e[1])
			var z := float(A.t) * 0.5 + float(D.ring.proud) + rng.randf_range(-0.012, 0.012)
			var o3 := (W.x as Vector3) * out.x + Vector3.UP * out.y
			var along := o3.cross(W.z).normalized()
			(W.sw as StoneWall)._put(rng, (W.o as Vector3) + (W.x as Vector3) * p.x + Vector3.UP * (float(A.ys) + p.y) + (W.z as Vector3) * face * z * 0.5, along, o3, W.z, Vector3(thick, d, z), _vary(W, col, 0.8), 0.6)


## Flat stones along its top.
static func _cap(W: Dictionary, D: Dictionary) -> void:
	var A: Dictionary = W.A
	var rng: RandomNumberGenerator = W.rng
	var x := -float(A.ends[0].x1) - float(D.cap.out) * (1.0 if A.ends[0].kind != "house" else 0.0)
	var to := float(A.ends[1].x1) + float(D.cap.out) * (1.0 if A.ends[1].kind != "house" else 0.0)
	var h := float(D.cap.high)
	while x < to - 0.01:
		var l := rng.randf_range(0.36, 0.68)
		if x + l > to - 0.26:
			l = to - x
		var hh := h * rng.randf_range(0.85, 1.1)
		(W.sw as StoneWall)._put(rng, (W.o as Vector3) + (W.x as Vector3) * (x + l * 0.5) + Vector3.UP * (float(A.yt) - 0.02 + hh * 0.5) + (W.z as Vector3) * rng.randf_range(-0.015, 0.015), (W.x as Vector3).rotated(Vector3.UP, rng.randf_range(-0.03, 0.03)), Vector3.UP.rotated(W.x, rng.randf_range(-0.03, 0.03)), W.z,
			Vector3(l - 0.012, hh, float(A.t) + float(D.cap.out) * 2.0 * rng.randf_range(0.8, 1.2)), _vary(W, (W.stone as Color) * 1.08), 0.6)
		x += l


## What is solid behind the stones, and what is seen of it far away.
static func _mass(root: Node3D, W: Dictionary, works: StepLaying) -> void:
	var A: Dictionary = W.A
	var mb := MeshBuilder.new()
	var m: Array = W.L.mortar
	var s: Color = W.stone
	var col := Color(s.r * float(m[0]), s.g * float(m[1]), s.b * float(m[2]))
	var z := float(A.t) * 0.5 - 0.035
	var at := func(x: float, y: float, f: float) -> Vector3: return (W.o as Vector3) + (W.x as Vector3) * x + Vector3.UP * y + (W.z as Vector3) * f * z
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
		if works != null:
			mb.num = works.key((a + b + c + d) * 0.25, StepLaying.ARCH)
		mb.quad("core", a, b, c, d, n, col)
	var top := float(A.yt)
	var R := float(A.R) + 0.035
	for e in A.ends:                                              # the two sides, up to where the round begins
		var x0 := R * float(e.sd)
		var x1 := (float(e.x1) - 0.035) * float(e.sd)
		var y := float(e.bot)
		while y < top - 0.01:
			var y2 := minf(top, y + (0.4 if works != null else 99.0))
			var foot := minf(y2, float(A.ys))
			for f: float in [-1.0, 1.0]:
				quad.call(at.call(x0, y, f), at.call(x1, y, f), at.call(x1, y2, f), at.call(x0, y2, f), (W.z as Vector3) * f)
			if y < foot:
				quad.call(at.call(x0, y, -1.0), at.call(x0, y, 1.0), at.call(x0, foot, 1.0), at.call(x0, foot, -1.0), (W.x as Vector3) * -float(e.sd))
			quad.call(at.call(x1, y, -1.0), at.call(x1, y, 1.0), at.call(x1, y2, 1.0), at.call(x1, y2, -1.0), (W.x as Vector3) * float(e.sd))
			y = y2
		quad.call(at.call(x0, top, -1.0), at.call(x1, top, -1.0), at.call(x1, top, 1.0), at.call(x0, top, 1.0), Vector3.UP)
	var n := maxi(8, roundi(R * 10.0))
	for i in n:                                                   # and what lies over the opening
		var xa := -R * cos(PI * i / n)
		var xb := -R * cos(PI * (i + 1) / n)
		var ya := Arch.round_y(A, xa, 0.035)
		var yb := Arch.round_y(A, xb, 0.035)
		for f: float in [-1.0, 1.0]:
			quad.call(at.call(xa, ya, f), at.call(xb, yb, f), at.call(xb, top, f), at.call(xa, top, f), (W.z as Vector3) * f)
		quad.call(at.call(xa, ya, -1.0), at.call(xb, yb, -1.0), at.call(xb, yb, 1.0), at.call(xa, ya, 1.0), ((W.x as Vector3) * -(xa + xb) + Vector3.DOWN * 0.5).normalized())
		quad.call(at.call(xa, top, -1.0), at.call(xb, top, -1.0), at.call(xb, top, 1.0), at.call(xa, top, 1.0), Vector3.UP)
	var core := StandardMaterial3D.new()
	core.vertex_color_use_as_albedo = true
	core.roughness = 1.0
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "ArchMass"
	mi.mesh = mb.commit({"core": core if works == null else works.material(core)})
	root.add_child(mi)


## The timber that holds the round until it is closed: two bowed frames with boards across, on four props.
static func _timber(root: Node3D, W: Dictionary, works: StepLaying) -> void:
	var A: Dictionary = W.A
	var mb := MeshBuilder.new()
	var col := _c(W.L.wood)
	var R := float(A.R) - 0.05
	var at := func(x: float, y: float, z: float) -> Vector3: return (W.o as Vector3) + (W.x as Vector3) * x + Vector3.UP * y + (W.z as Vector3) * z
	var bar := func(a: Vector3, b: Vector3, thick: Vector2) -> void:
		var y := (b - a).normalized()
		var x := y.cross(W.z).normalized() if absf(y.dot(W.z)) < 0.9 else y.cross(Vector3.UP).normalized()
		mb.box("wood", (a + b) * 0.5, Vector3(thick.x, a.distance_to(b), thick.y), Basis(x, y, x.cross(y)), col)
	var z := float(A.t) * 0.33
	var n := maxi(6, roundi(R * 8.0))
	for f: float in [-z, z]:
		for i in n:
			var a := PI * i / n
			var b := PI * (i + 1) / n
			bar.call(at.call(cos(a) * R, float(A.ys) + sin(a) * R * float(A.k), f), at.call(cos(b) * R, float(A.ys) + sin(b) * R * float(A.k), f), Vector2(0.07, 0.05))
		bar.call(at.call(-R, float(A.ys), f), at.call(R, float(A.ys), f), Vector2(0.09, 0.06))
		for sd: float in [-1.0, 1.0]:
			bar.call(at.call(sd * (R - 0.05), float(A.y0) - 0.5, f), at.call(sd * (R - 0.05), float(A.ys), f), Vector2(0.09, 0.09))
	for i in n + 1:
		var a := PI * i / n
		bar.call(at.call(cos(a) * (R + 0.03), float(A.ys) + sin(a) * (R + 0.03) * float(A.k), -float(A.t) * 0.45), at.call(cos(a) * (R + 0.03), float(A.ys) + sin(a) * (R + 0.03) * float(A.k), float(A.t) * 0.45), Vector2(0.09, 0.025))
	var wood := StandardMaterial3D.new()
	wood.vertex_color_use_as_albedo = true
	wood.roughness = 0.95
	var from := Node3D.new()
	from.name = "ArchTimber"
	root.add_child(from)
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit({"wood": wood})
	from.add_child(mi)
	QuayLaying.at_turn(from, works.turn(Vector3(A.c.x, float(A.ys) - 0.3, A.c.y), StepLaying.ARCH))
	QuayLaying.at_turn(mi, minf(0.99, float(W.L.end) + 0.015), true)


## A piece of wall by itself, for a shrine to hang on, or a post: its middle c, across `x`, so wide, so deep, from one height to another, with a flat stone on top.
static func block(sw: StoneWall, c: Vector2, x: Vector2, wide: float, deep: float, y0: float, y1: float, tint: Color, key: int, sloped := false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([c.snapped(Vector2(0.02, 0.02)), "back", key])
	var x3 := Vector3(x.x, 0, x.y)
	var z3 := x3.cross(Vector3.UP)
	var o := Vector3(c.x, 0, c.y)
	var y := y0
	var n := 0
	while y < y1 - 0.02:
		var h := rng.randf_range(0.17, 0.27)
		if y1 - y - h < 0.14:
			h = y1 - y
		var cut := wide * (rng.randf_range(0.35, 0.65) if wide > 0.5 else 1.0)
		var in_ := 0.0
		if sloped and y + h > y1 - 0.3:                                # (drawn in a little at the top)
			in_ = 0.05
		for q: Array in ([[-wide * 0.5 + in_, -wide * 0.5 + cut], [-wide * 0.5 + cut, wide * 0.5 - in_]] if wide > 0.5 else [[-wide * 0.5, wide * 0.5]]):
			var v := 1.0 + rng.randf_range(-0.14, 0.14)
			sw._put(rng, o + x3 * (float(q[0]) + float(q[1])) * 0.5 + Vector3.UP * (y + h * 0.5), x3.rotated(Vector3.UP, rng.randf_range(-0.02, 0.02)), Vector3.UP, z3, Vector3(float(q[1]) - float(q[0]) - 0.012, h - 0.01, deep * rng.randf_range(0.95, 1.05)), Color(tint.r * v, tint.g * v, tint.b * v), 0.5)
		y += h
		n += 1
	sw._put(rng, o + Vector3.UP * (y0 + y1 - 0.1) * 0.5, x3, Vector3.UP, z3, Vector3(wide - (0.16 if sloped else 0.06), y1 - y0 - 0.1, deep - 0.05), Color(tint.r * 0.6, tint.g * 0.57, tint.b * 0.52), 0.2)      # (behind the joints)
	sw._put(rng, o + Vector3.UP * (y1 + 0.035), x3, Vector3.UP, z3, Vector3(wide + 0.1, 0.09, deep + 0.1), Color(tint.r * 1.1, tint.g * 1.1, tint.b * 1.1), 0.9)


## As the green (or red) plan of it.
static func ghost(mb: MeshBuilder, A: Dictionary, c: Color, dark: Color) -> void:
	var at := func(x: float, y: float, f: float) -> Vector3:
		var p := (A.c as Vector2) + (A.x as Vector2) * x + (A.way as Vector2) * f * float(A.t) * 0.5
		return Vector3(p.x, y, p.y)
	var x3 := Vector3(A.x.x, 0, A.x.y)
	var z3 := Vector3(A.way.x, 0, A.way.y)
	var R := float(A.R)
	var top := float(A.yt)
	for e in A.ends:
		var a := R * float(e.sd)
		var b := float(e.x1) * float(e.sd)
		var y := float(e.bot) + 0.4
		for f: float in [-1.0, 1.0]:
			mb.quad("preview", at.call(a, y, f), at.call(b, y, f), at.call(b, top, f), at.call(a, top, f), z3 * f, c if f > 0.0 else dark)
		mb.quad("preview", at.call(b, y, -1.0), at.call(b, y, 1.0), at.call(b, top, 1.0), at.call(b, top, -1.0), x3 * float(e.sd), dark)
		mb.quad("preview", at.call(a, y, -1.0), at.call(a, y, 1.0), at.call(a, float(A.ys), 1.0), at.call(a, float(A.ys), -1.0), x3 * -float(e.sd), dark)
		mb.quad("preview", at.call(a, top, -1.0), at.call(b, top, -1.0), at.call(b, top, 1.0), at.call(a, top, 1.0), Vector3.UP, c)
	for i in 10:
		var a := -R * cos(PI * i / 10)
		var b := -R * cos(PI * (i + 1) / 10)
		for f: float in [-1.0, 1.0]:
			mb.quad("preview", at.call(a, Arch.round_y(A, a), f), at.call(b, Arch.round_y(A, b), f), at.call(b, top, f), at.call(a, top, f), z3 * f, c if f > 0.0 else dark)
		mb.quad("preview", at.call(a, top, -1.0), at.call(b, top, -1.0), at.call(b, top, 1.0), at.call(a, top, 1.0), Vector3.UP, c)
