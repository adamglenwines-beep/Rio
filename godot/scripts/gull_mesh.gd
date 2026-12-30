extends RefCounted
## GULL1 (30 Dec 2026): the one model of a gull, made here from a few numbers: some 400 triangles, bow at +z as with the boats, left wing at +x, life size (1.4 m from tip to tip), its middle at the origin.
## The open wings lie flat; shaders/gull.gdshader beats and folds them. What UV and UV2 mean stands there too. (Used by preload.)

## The open wing, station by station: [x from the middle, front edge z, back edge z].
const WING := [[0.045, 0.105, -0.115], [0.13, 0.135, -0.105], [0.22, 0.165, -0.085], [0.32, 0.18, -0.075], [0.42, 0.145, -0.08], [0.53, 0.075, -0.095], [0.63, -0.015, -0.125], [0.70, -0.115, -0.155]]
const ACROSS := [0.0, 0.3, 0.72, 1.0]
const CAMBER := [0.0, 0.017, 0.012, 0.0]
## The body: [z, half its width, half its height, how high its middle is, colour] from the tail to the neck, then the head.
const BODY := [[-0.225, 0.034, 0.012, 0.012, 0], [-0.17, 0.044, 0.028, 0.008, 0], [-0.09, 0.062, 0.055, 0.0, 0], [0.0, 0.074, 0.071, -0.004, 0], [0.07, 0.071, 0.07, -0.003, 0], [0.13, 0.055, 0.056, 0.004, 0], [0.18, 0.043, 0.045, 0.012, 0], [0.215, 0.036, 0.038, 0.016, 0]]
const HEAD := [[0.165, 0.030, 0.031, 0.010, 0], [0.20, 0.043, 0.044, 0.018, 0], [0.235, 0.046, 0.047, 0.021, 0], [0.268, 0.036, 0.038, 0.018, 0], [0.285, 0.020, 0.022, 0.012, 0]]
const BEAK := [[0.28, 0.0125, 0.017, 0.010, 2], [0.315, 0.009, 0.013, 0.008, 2], [0.328, 0.008, 0.013, 0.006, 3], [0.337, 0.005, 0.008, 0.002, 2]]


static func make() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tube(st, 1, BODY, 0.0, 10, true)
	_tube(st, 2, HEAD, 4.0, 10, true)
	_tube(st, 3, BEAK, 4.0, 6, true)
	_tail(st)
	for s: float in [1.0, -1.0]:
		_wing(st, s)
		_folded(st, s)
		_leg(st, s)
		_eye(st, s)
	st.generate_normals()
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-0.8, -0.5, -0.5), Vector3(1.6, 1.0, 1.0))
	return m


static func _v(st: SurfaceTool, p: Vector3, uv: Vector2, part: float, side := 0.0) -> void:
	st.set_uv(uv)
	st.set_uv2(Vector2(part, side))
	st.add_vertex(p)


## Rings along z, closed at both ends.
static func _tube(st: SurfaceTool, group: int, rings: Array, part: float, n: int, shut: bool) -> void:
	st.set_smooth_group(group)
	var at := func(r: Array, i: int) -> Vector3:
		var a := TAU * i / n
		return Vector3(cos(a) * r[1], sin(a) * r[2] + r[3], r[0])
	for k in rings.size() - 1:
		var A: Array = rings[k]
		var B: Array = rings[k + 1]
		for i in n:
			# the back between the wings is grey, as far as the neck
			var up := sin(TAU * (i + 0.5) / n)
			var col := 1.0 if part == 0.0 and up > 0.45 and A[0] > -0.14 and B[0] < 0.14 else float(maxi(A[4], B[4]) if A[4] == 3 or B[4] == 3 else B[4])
			for q: Array in [[A, i], [B, i + 1], [B, i], [A, i], [A, i + 1], [B, i + 1]]:
				_v(st, at.call(q[0], q[1]), Vector2(col, 0), part)
	if shut:
		for e in 2:
			var R: Array = rings[0 if e == 0 else -1]
			var mid := Vector3(0, R[3], R[0] + (-0.004 if e == 0 else 0.004))
			for i in n:
				var a: Vector3 = at.call(R, i)
				var b: Vector3 = at.call(R, i + 1)
				for p: Vector3 in ([mid, b, a] if e == 0 else [mid, a, b]):
					_v(st, p, Vector2(float(R[4]), 0), part)


## A fan of white feathers.
static func _tail(st: SurfaceTool) -> void:
	st.set_smooth_group(4)
	var rows := [[-0.17, 0.036, 0.016], [-0.27, 0.062, 0.010], [-0.355, 0.082, 0.004]]
	for up: float in [1.0, -1.0]:
		for k in 2:
			for s in 4:
				var q := func(r: Array, i: int) -> Vector3:
					var u := i / 2.0 - 1.0
					return Vector3(u * r[1], r[2] - u * u * 0.008 + 0.003 * up, r[0] + (u * u * 0.022 if r == rows[2] else 0.0))
				var a: Vector3 = q.call(rows[k], s)
				var b: Vector3 = q.call(rows[k], s + 1)
				var c: Vector3 = q.call(rows[k + 1], s)
				var d: Vector3 = q.call(rows[k + 1], s + 1)
				for p: Vector3 in ([a, b, d, a, d, c] if up > 0.0 else [a, d, b, a, c, d]):
					_v(st, p, Vector2.ZERO, 0.0)


static func _wing(st: SurfaceTool, side: float) -> void:
	st.set_smooth_group(5 if side > 0.0 else 6)
	var at := func(i: int, j: int) -> Vector3:
		var W: Array = WING[i]
		var t: float = ACROSS[j]
		return Vector3(W[0] * side, 0.035 + CAMBER[j] * (1.0 - 0.5 * i / 7.0), lerpf(W[1], W[2], t))
	for i in WING.size() - 1:
		for j in ACROSS.size() - 1:
			var q := [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]
			for k: int in ([0, 2, 3, 0, 1, 2] if side > 0.0 else [0, 3, 2, 0, 2, 1]):
				var e: Array = q[k]
				_v(st, at.call(e[0], e[1]), Vector2((float(WING[e[0]][0]) - 0.05) / 0.65, ACROSS[e[1]]), 1.0, side)


## The wing laid against the body: a long drop from the shoulder to beyond the tail, its end black.
static func _folded(st: SurfaceTool, side: float) -> void:
	st.set_smooth_group(7 if side > 0.0 else 8)
	# along: [z, its upper edge y, its lower edge y, how far out its middle and its edges]
	var R := [[0.105, 0.030, 0.000, 0.066, 0.050], [0.06, 0.060, -0.040, 0.087, 0.045], [-0.04, 0.074, -0.044, 0.092, 0.024], [-0.14, 0.066, -0.026, 0.079, 0.012], [-0.24, 0.050, 0.004, 0.052, 0.008], [-0.33, 0.041, 0.018, 0.031, 0.006], [-0.42, 0.036, 0.030, 0.010, 0.004]]
	var at := func(i: int, j: int) -> Vector3:
		var r: Array = R[i]
		var x: float = [r[4], lerpf(r[3], r[4], 0.25), r[3], lerpf(r[3], 0.066, 0.4) if i < 4 else r[3] * 0.8][j]
		return Vector3(x * side, [r[1], lerpf(r[1], r[2], 0.2), lerpf(r[1], r[2], 0.6), r[2]][j], r[0])
	for i in R.size() - 1:
		for j in 3:
			var q := [[i, j], [i, j + 1], [i + 1, j + 1], [i + 1, j]]
			for k: int in ([0, 2, 1, 0, 3, 2] if side < 0.0 else [0, 1, 2, 0, 2, 3]):
				var e: Array = q[k]
				_v(st, at.call(e[0], e[1]), Vector2([0.0, 0.1, 0.3, 0.55, 0.74, 0.88, 1.0][e[0]], [0.1, 0.3, 0.6, 0.9][e[1]]), 2.0, side)


static func _leg(st: SurfaceTool, side: float) -> void:
	st.set_smooth_group(-1)
	var top := Vector3(0.026 * side, -0.055, -0.01)
	var foot := Vector3(0.030 * side, -0.200, 0.004)
	for w: Vector3 in [Vector3(0.0065, 0, 0), Vector3(0, 0, 0.0065)]:
		for p: Vector3 in [top - w, foot - w, foot + w, top - w, foot + w, top + w]:
			_v(st, p, Vector2(4, 0), 3.0, side)
	for p: Vector3 in [foot + Vector3(0, 0, -0.012), foot + Vector3(0.026, -0.005, 0.055), foot + Vector3(-0.026, -0.005, 0.055)]:
		_v(st, p, Vector2(4, 0), 3.0, side)


static func _eye(st: SurfaceTool, side: float) -> void:
	st.set_smooth_group(-1)
	var c := Vector3(0.0425 * side, 0.031, 0.253)
	var out := Vector3(0.93 * side, 0.12, 0.35).normalized()
	var a := out.cross(Vector3.UP).normalized() * 0.0085
	var b := out.cross(a).normalized() * 0.0085
	c += out * 0.004
	for i in 6:
		var p := c + a * cos(TAU * i / 6) + b * sin(TAU * i / 6)
		var q := c + a * cos(TAU * (i + 1) / 6) + b * sin(TAU * (i + 1) / 6)
		for v: Vector3 in [c, p, q]:
			_v(st, v, Vector2(5, 0), 4.0, side)
