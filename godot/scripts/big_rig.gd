class_name BigRig
extends RefCounted
## T1: makes the one mesh and the one material of a tartana's or leudo's yard, sails and ropes, from the places in data/big_boats.json
## (`rig`: where everything stands, the shipwright's; `sail`: the sail and the ropes). Every corner only knows what it is a corner of:
## shaders/big_rig.gdshader works out where that is from a few numbers for each boat, so the same mesh is rolled up, set, full or on its
## way over. Lighter versions for far off are other triangles over the same corners (fewer rows of cloth, no reef points), and Godot
## swaps them in by distance as it does for every model.

const BANDS := Vector4(0.80, 0.90, 0.96, 1.0)               # how tools/kit/props/big_boats/rig/canvas.py divides the picture
const COLUMNS := [0.0, 0.12, 0.34, 0.63, 0.88]                    # where the cloth's corners are between two ties: close to them, where it is pulled in
const FAR := [0.05, 0.17]                                   # metres a lighter version is off by: how soon Godot takes it

var A := []                                                 # the mesh's arrays
var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var c0 := PackedFloat32Array()
var c1 := PackedFloat32Array()
var c2 := PackedFloat32Array()
var idx := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]   # near, further, far
var count := {}                                             # what the triangles are spent on (near)


static func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## rope ends as shaders/big_rig.gdshader `place` reads them
static func at(p: Vector3, how := 0) -> Vector4:
	return Vector4(p.x, p.y, p.z, how)


static func make(D: Dictionary) -> ArrayMesh:
	var g := BigRig.new()
	return g._make(D.rig, D.sail)


func _corner(what: int, p: Vector3, norm: Vector3, t: Vector2, x2 := 0.0, a := Vector4.ZERO, b := Vector4.ZERO, c := Vector4.ZERO) -> int:
	v.append(p)
	n.append(norm)
	uv.append(t)
	uv2.append(Vector2(x2, what))
	for k in 4:
		c0.append(a[k])
		c1.append(b[k])
		c2.append(c[k])
	return v.size() - 1


func _tri(a: int, b: int, c: int, from := 0, to := 2) -> void:
	for k in range(from, to + 1):
		idx[k].append_array(PackedInt32Array([a, b, c]))


## a triangle whose outside is the way its corners' normals point
func _face(a: int, b: int, c: int, out: Vector3, from := 0, to := 2) -> void:
	if (v[c] - v[a]).cross(v[b] - v[a]).dot(out) >= 0.0:
		_tri(a, b, c, from, to)
	else:
		_tri(a, c, b, from, to)


func _made(what: String, before: int) -> int:
	var now := (idx[0] as PackedInt32Array).size() / 3
	count[what] = int(count.get(what, 0)) + now - before
	return now


## Of every `each` columns only these; the last one of all stays.
static func _some(n: int, each: int, keep: Array) -> Array:
	return range(n).filter(func(i): return i == 0 or i == n - 1 or (i % each) in keep)


## The cloth of a sail as a grid; `kind` 2 the big one, 3 the jib. rest: a rough place for corner (s, t), for anyone who asks the mesh itself.
func _cloth(kind: int, ties: int, rows: int, rest: Callable) -> void:
	var cols := PackedFloat32Array()
	for i in ties:
		for c in COLUMNS:
			cols.append((i + c) / ties)
	cols.append(1.0)
	var grid := []
	for i in cols.size():
		var row := PackedInt32Array()
		for j in rows:
			var s := cols[i]
			var t := float(j) / (rows - 1)
			var w := Vector2(s, t * s * BANDS.x) if kind == 2 else Vector2((1.0 - s) * (1.0 - t) * 0.96, BANDS.x * (0.04 + 0.96 * (1.0 - s)))
			row.append(_corner(kind, rest.call(s, t), Vector3.RIGHT, w, 0.0, Vector4(s, t, 0, 0)))
		grid.append(row)
	for level in 3:
		var ci := range(cols.size()) if level == 0 else (_some(cols.size(), 5, [0, 2, 3]) if level == 1 else _some(cols.size(), 5, [2]))
		var ri := range(rows) if level == 0 else range(0, rows, 2 if level == 1 else 4)
		if ri[-1] != rows - 1:
			ri.append(rows - 1)
		for i in ci.size() - 1:
			for j in ri.size() - 1:
				var p00: int = grid[ci[i]][ri[j]]
				var p10: int = grid[ci[i + 1]][ri[j]]
				var p01: int = grid[ci[i]][ri[j + 1]]
				var p11: int = grid[ci[i + 1]][ri[j + 1]]
				_tri(p00, p10, p01, level, level)
				_tri(p10, p11, p01, level, level)


## A rope from a to b. runs: 1 = its picture moves along it (T2: `pulled`). seen: 0 always, 1 only with the sail set, 2 only with the jib set, 3 only with the sail rolled up.
func _rope(a: Vector4, b: Vector4, thick: float, sag := 0.0, pieces := 4, seen := 0, last := 2, runs := 0) -> void:
	var row := []
	for i in pieces + 1:
		var u := float(i) / pieces
		var p := Vector3(a.x, a.y, a.z).lerp(Vector3(b.x, b.y, b.z), u)
		row.append([_corner(1, p, Vector3.UP, Vector2(-1, 0), u, a, b, Vector4(thick, sag, seen, runs)), _corner(1, p, Vector3.UP, Vector2(1, 0), u, a, b, Vector4(thick, sag, seen, runs))])
	for i in pieces:
		_tri(row[i][0], row[i + 1][0], row[i][1], 0, last)
		_tri(row[i + 1][0], row[i + 1][1], row[i][1], 0, last)


## A piece of the yard: a round stick from `from` to `to` (shares of its length), its thickness and how far off the middle line at each ring.
func _stick(rings: Array, frame: Array, long: float, rope := false, last := 2, sides := 8) -> void:
	var grid := []
	for r in rings:                                          # [how far along, radius, down, to port]
		var row := []
		for k in sides + 1:
			var a := TAU * k / sides
			var way := Vector3(0, cos(a), sin(a))
			var off := Vector2(r[2] + cos(a) * r[1], r[3] + sin(a) * r[1])
			var p: Vector3 = frame[0] + frame[1] * float(r[0]) * long + frame[2] * off.x + frame[3] * off.y
			var t := Vector2(float(r[0]) * long * 0.22, lerpf(BANDS.y + 0.004, BANDS.z - 0.004, float(k) / sides))
			if rope:
				t = Vector2(float(k) / sides * TAU * float(r[1]) * 1.2, lerpf(BANDS.z + 0.003, 0.997, float(grid.size()) / (rings.size() - 1)))
			row.append(_corner(4, p, way, t, 1.0 if rope else 0.0, Vector4(r[0], off.x, off.y, r[1])))
		grid.append(row)
	for i in rings.size() - 1:
		for k in sides:
			var out: Vector3 = frame[2] * cos(TAU * (k + 0.5) / sides) + frame[3] * sin(TAU * (k + 0.5) / sides)
			_face(grid[i][k], grid[i + 1][k], grid[i][k + 1], out, 0, mini(1, last))
			_face(grid[i + 1][k], grid[i + 1][k + 1], grid[i][k + 1], out, 0, mini(1, last))
		if last == 2:
			for k in range(0, sides, 2):
				var out: Vector3 = frame[2] * cos(TAU * (k + 1.0) / sides) + frame[3] * sin(TAU * (k + 1.0) / sides)
				_face(grid[i][k], grid[i + 1][k], grid[i][k + 2], out, 2, 2)
				_face(grid[i + 1][k], grid[i + 1][k + 2], grid[i][k + 2], out, 2, 2)
	if rope:
		return
	for e in [[0, -1.0], [rings.size() - 1, 1.0]]:          # its two ends
		var r: Array = rings[e[0]]
		var row := []
		for k in sides:
			var g: int = grid[e[0]][k]
			row.append(_corner(4, v[g], Vector3(e[1], 0, 0), Vector2(0.3 + 0.01 * cos(TAU * k / sides), 0.93 + 0.01 * sin(TAU * k / sides)), 0.0, Vector4(r[0], c0[g * 4 + 1], c0[g * 4 + 2], r[1])))
		for k in range(1, sides - 1):
			_face(row[0], row[k], row[k + 1], frame[1] * e[1], 0, 0)


## A wooden block or deadeye, standing still: a six-sided lump round p, `up` its long way.
func _block(p: Vector3, up: Vector3, r: float, high: float) -> void:
	var x := up.cross(Vector3(0.1, 0.0, 1.0)).normalized()
	var z := x.cross(up).normalized()
	var rows := []
	for q in [[-0.5, 0.45], [-0.18, 1.0], [0.18, 1.0], [0.5, 0.45]]:
		var row := []
		for k in 7:
			var a := TAU * k / 6
			var out := x * cos(a) * 0.62 + z * sin(a)
			row.append(_corner(0, p + up * high * q[0] + out * r * q[1], (out + up * q[0] * 1.2).normalized(), Vector2(k * 0.04 + p.z * 0.1, 0.91 + 0.04 * (float(q[0]) + 0.5))))
		rows.append(row)
	for i in 3:
		for k in 6:
			var m := (n[rows[i][k]] + n[rows[i + 1][k + 1]]) * 0.5
			_face(rows[i][k], rows[i + 1][k], rows[i][k + 1], m, 0, 0)
			_face(rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1], m, 0, 0)


## A cleat on the rail: a foot and a bar along the rail, for a rope to be made fast to.
func _cleat(p: Vector3, way: Vector3, k: float) -> void:
	_block(p + Vector3(0, k * 0.28, 0), Vector3.UP, k * 0.26, k * 0.75)
	_block(p + Vector3(0, k * 0.66, 0), way, k * 0.17, k * 2.6)


## Turns of rope round something that stands still, `a` and `b` its half sizes across the turn: what a rope's end is made fast with.
func _turns(p: Vector3, a: Vector3, b: Vector3, thick: float, rounds := 1, sides := 6) -> void:
	var axis := a.cross(b).normalized()
	for i in rounds:
		var rows := []
		for k in sides + 1:
			var w := Vector2.from_angle(TAU * (k + 0.5) / sides)
			var on := a * clampf(w.x * 1.3, -1.0, 1.0) + b * clampf(w.y * 1.3, -1.0, 1.0)   # a square with its corners off
			var out := (a.normalized() * w.x + b.normalized() * w.y).normalized()
			var row := []
			for q in [[-0.5, 0.0], [0.0, 1.0], [0.5, 0.0]]:
				var at_: Vector3 = p + on + axis * ((i - (rounds - 1) * 0.5 + q[0] * 1.1) * thick) + out * float(q[1]) * thick * 0.85
				row.append(_corner(0, at_, (out + axis * float(q[0]) * 1.6).normalized(), Vector2(k * thick * 0.9, lerpf(BANDS.z + 0.004, 0.996, float(q[0]) + 0.5)), 1.0))
			rows.append(row)
		for k in sides:
			for j in 2:
				var m: Vector3 = n[rows[k][j]] + n[rows[k + 1][j + 1]]
				_face(rows[k][j], rows[k + 1][j], rows[k][j + 1], m, 0, 0)
				_face(rows[k + 1][j], rows[k + 1][j + 1], rows[k][j + 1], m, 0, 0)


func _make(R: Dictionary, S: Dictionary) -> ArrayMesh:
	var fore := v3(R.yard_fore_end)
	var peak := v3(R.yard_peak)
	var hangs := v3(R.yard_hangs)
	var long := float(R.yard_length)
	var along := (peak - fore).normalized()
	var down := (along * along.y - Vector3.UP).normalized()
	var frame := [fore, along, down, Vector3.RIGHT]
	var clew := Vector3(0, S.clew[0], S.clew[1])
	var top := v3(R.mast_head)
	var foot := v3(R.mast_foot)
	var done := 0
	# the big sail and the jib
	_cloth(2, int(S.ties), int(S.rows), func(s: float, t: float) -> Vector3: return fore + along * long * lerpf(S.laced[0], S.laced[1], s) + (clew - peak) * t * s)
	done = _made("sail", done)
	var jib := R.has("bowsprit")                               # T4: the sailing gozzo has neither bowsprit nor jib nor side ropes
	var tack := v3(R.bowsprit[1]) if jib else fore
	if jib:
		var head := tack.lerp(top, float(S.jib.head))
		_cloth(3, int(S.jib.ties), 9, func(s: float, t: float) -> Vector3: return tack.lerp(head, s) + (v3(S.jib.clew) - tack) * t * (1.0 - s))
	done = _made("jib", done)
	# the yard: two spars, the upper one lying on the lower, lashed together where they pass
	var r := float(R.yard_thick)
	_stick([[0.0, r * 0.62, 0, 0], [0.12, r * 0.85, 0, 0], [0.34, r, 0, 0], [0.50, r * 0.92, 0, 0], [0.63, r * 0.66, 0, 0]], frame, long)
	_stick([[0.33, r * 0.72, -r * 1.55, 0], [0.45, r * 0.88, -r * 1.65, 0], [0.62, r * 0.85, -r * 1.35, 0], [0.82, r * 0.62, -r * 0.6, 0], [1.0, r * 0.36, -r * 0.1, 0]], frame, long)
	for y in [0.355, 0.42, 0.485, 0.55, 0.605]:
		var w := r * 0.55 / long
		_stick([[y - w, r * 1.5, -r * 0.75, 0], [y - w * 0.5, r * 1.83, -r * 0.75, 0], [y + w * 0.5, r * 1.83, -r * 0.75, 0], [y + w, r * 1.5, -r * 0.75, 0]], frame, long, true, 1)
	done = _made("yard", done)
	# standing ropes
	var T: Array = S.ropes
	for side in ["port", "starboard"] if R.has("shrouds") else []:
		for p in R.shrouds[side]:
			var q := v3(p)
			var up := (v3(R.shrouds.head) - q).normalized()
			_rope(at(v3(R.shrouds.head)), at(q + up * 0.30, 7), T[0], 0.0, 4)
			_block(q + up * 0.22, up, T[0] * 1.9, T[0] * 5.5)
			_block(q + up * 0.02, up, T[0] * 1.7, T[0] * 4.5)
			_rope(at(q), at(q + up * 0.22), T[2] * 1.6, 0.0, 1, 0, 0)
	if jib:
		_rope(at(tack), at(top - (top - foot).normalized() * 0.1), T[0] * 0.85, 0.05, 4)
	# the halyard: two parts from the yard to the masthead, and its fall down to the pin
	for x in [-1.0, 1.0]:
		_rope(at(Vector3(0.0, -r * 1.2, 0), 8), at(v3(R.rope_man.rope_from) * Vector3(x, 1, 1)), T[1], 0.0, 1)
	_rope(at(v3(R.rope_man.rope_from)), at(v3(R.rope_man.rope_to)), T[1], 0.0, 4, 0, 2, 1)   # (T2: it runs through his hands)
	_block(v3(R.rope_man.rope_from) - Vector3(0, 0.05, 0), Vector3.UP, T[1] * 2.6, T[1] * 7.0)
	# the yard's fore end, held down to the stem on both sides, and out to the bowsprit: each ends in turns of rope
	var stem := Vector3(0, S.fast.stem[0], S.fast.stem[1])
	for x in [-1.0, 1.0]:
		_rope(at(Vector3(0.012, 0, 0), 1), at(stem + Vector3(x * (float(S.fast.stem[2]) + T[1] * 0.5), 0, 0)), T[1], 0.03, 2)
	_turns(stem, Vector3(S.fast.stem[2], 0, 0), Vector3(0, 0, S.fast.stem[3]), T[1], 2, 8)
	if jib:
		var spar := (v3(R.bowsprit[0]) - tack).normalized()
		var spar_up := spar.cross(Vector3.RIGHT).normalized()
		spar_up *= signf(spar_up.y)
		var on := 0.62 * 2.0 / float(S.jib.ties)                  # under a tie of the rolled-up jib (jib_down in `paint`), on the spar's flank: on top the rope would end in the canvas
		var spar_r := lerpf(R.bowsprit_thick[1], R.bowsprit_thick[0], on)
		var on_spar := tack.lerp(v3(R.bowsprit[0]), on)
		_rope(at(Vector3(0.012, 0, 0), 1), at(on_spar + Vector3(spar_r + T[1] * 0.4, 0, 0)), T[1], 0.05, 2)
		_turns(on_spar, Vector3(spar_r, 0, 0), spar_up * spar_r, T[1])
	# the ropes that hold the yard back from the stern (the lee one is in the way of a set sail: only when it is rolled up)
	var quarter := v3(R.bitts.stern)                          # the hull's own cleat on the quarter, with a turn round its foot
	for x in [-1.0, 1.0]:
		_turns(quarter * Vector3(x, 1, 1), Vector3(T[1] * 1.6, 0, 0), Vector3(0, 0, T[1] * 2.4), T[1])
	var held := float(S.get("braced", 0.80))                   # how far along the yard they hold it
	_rope(at(Vector3(held, 0, 0), 1), at(quarter, 9), T[1], 0.22, 6)
	_rope(at(Vector3(held, 0, 0), 1), at(quarter, 3), T[1], 0.30, 6, 3)
	# the sheets
	_rope(at(Vector3.ZERO, 2), at(v3(R.sheet.port), 3), T[1], 0.06, 4, 1)
	if R.has("cleat"):                                          # T4: a small boat's sheet has no blocks: one part, made fast to a cleat on the rail, and so is the halyard to the one on the mast
		for x in [-1.0, 1.0]:
			_turns(v3(R.sheet.port) * Vector3(x, 1, 1), Vector3(T[1] * 1.5, 0, 0), Vector3(0, 0, T[1] * 2.2), T[1])
		var way := (top - foot).normalized()
		_turns(v3(R.rope_man.rope_to), Vector3(T[1] * 1.6, 0, 0), way * T[1] * 2.6, T[1], 2)
	else:
		_rope(at(Vector3.ZERO, 2), at(v3(R.sheet.port) + Vector3(0.0, 0.0, 0.12), 3), T[1], 0.10, 4, 1)
		for x in [-1.0, 1.0]:
			_block(v3(R.sheet.port) * Vector3(x, 1, 1) + Vector3(0, 0.04, 0.06), Vector3.UP, T[1] * 2.6, T[1] * 6.0)
	if jib:
		var jib_rail := v3(S.fast.jib)                             # a cleat of its own on the rail, one on each side
		var rail_way := Vector3(S.fast.jib_rail[0], S.fast.jib_rail[1], S.fast.jib_rail[2]).normalized()
		_rope(at(Vector3.ZERO, 4), at(jib_rail + Vector3(0, T[1] * 1.6, 0), 3), T[1] * 0.9, 0.05, 3, 2)
		for x in [-1.0, 1.0]:
			var side_ := Vector3(x, 1, 1)
			_cleat(jib_rail * side_, rail_way * side_, T[1] * 3.4)
			_turns((jib_rail + Vector3(0, T[1] * 1.3, 0)) * side_, Vector3(T[1] * 1.0, 0, 0), Vector3(0, 0, T[1] * 1.2), T[1] * 0.9)
	done = _made("ropes", done)
	# the reef points, on both faces of the canvas
	for a in S.reefs.at if S.has("reefs") else []:
		for i in int(S.reefs.points):
			var s := lerpf(float(a) + 0.10, 0.975, float(i) / (int(S.reefs.points) - 1))
			for x in [-1.0, 1.0]:
				_rope(at(Vector3(s, float(a) / s, x * 0.015), 5), at(Vector3(s, float(a) / s, x * float(S.reefs.long)), 6), T[2], 0.0, 1, 1, 0)
	done = _made("reefs", done)
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_NORMAL] = n
	var tan := PackedFloat32Array()
	tan.resize(v.size() * 4)
	for i in v.size():
		tan[i * 4] = 1.0
		tan[i * 4 + 3] = 1.0
	A[Mesh.ARRAY_TANGENT] = tan
	A[Mesh.ARRAY_TEX_UV] = uv
	A[Mesh.ARRAY_TEX_UV2] = uv2
	A[Mesh.ARRAY_CUSTOM0] = c0
	A[Mesh.ARRAY_CUSTOM1] = c1
	A[Mesh.ARRAY_CUSTOM2] = c2
	A[Mesh.ARRAY_INDEX] = idx[0]
	var m := ArrayMesh.new()
	var f4 := Mesh.ARRAY_CUSTOM_RGBA_FLOAT
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {FAR[0]: idx[1], FAR[1]: idx[2]},
		(f4 << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (f4 << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (f4 << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT))
	m.custom_aabb = AABB(Vector3(-long * 0.42, -0.5, peak.z - long * 0.22), Vector3(long * 0.84, peak.y + long * 0.05 + 0.5, tack.z - peak.z + long * 0.25))
	m.set_meta("count", count)
	m.set_meta("lighter", [idx[0].size() / 3, idx[1].size() / 3, idx[2].size() / 3])
	return m


## The material that goes with it: the numbers of data/big_boats.json put as the shader wants them.
static func paint(D: Dictionary, L: Dictionary) -> ShaderMaterial:
	var R: Dictionary = D.rig
	var S: Dictionary = D.sail
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/big_rig.gdshader")
	m.render_priority = 1                                    # after everything solid: the ropes are partly see-through
	var fore := v3(R.yard_fore_end)
	var peak := v3(R.yard_peak)
	var along := (peak - fore).normalized()
	var clew := Vector3(0, S.clew[0], S.clew[1])
	var q := (clew - fore).dot(along)
	var col := func(a: Array) -> Color: return Color(a[0], a[1], a[2])
	var v4 := func(a: Array) -> Vector4: return Vector4(a[0], a[1], a[2], a[3])
	var set := {
		"colour": load("res://kit/props/bigboats/sail_c.webp"), "bumps": load("res://kit/props/bigboats/sail_n.webp"), "bands": BANDS,
		"dye": col.call(S.dye), "faded": col.call(S.faded), "rope_colour": col.call(L.rope), "wood_colour": col.call(L.yard), "through": float(L.through),
		"least": float(L.rope_dots), "rope_power": float(L.rope_power), "rope_far": Vector2(L.rope_far[0], L.rope_far[1]), "rope_plain": Vector2(L.rope_plain[0], L.rope_plain[1]),
		"fore_end": fore, "hangs": v3(R.yard_hangs), "yard_length": float(R.yard_length), "hang_at": v3(R.yard_hangs).distance_to(fore) / float(R.yard_length),
		"yard_bend": float(S.bend), "yard_round": float(R.mast_thick[1]) + float(R.yard_thick), "mast_way": (v3(R.mast_head) - v3(R.mast_foot)).normalized(),
		"drop": float(S.drop), "laced": Vector2(S.laced[0], S.laced[1]), "clew_at": Vector2(q / float(R.yard_length), (fore + along * q).distance_to(clew)),
		"swing": v4.call(S.swing), "belly": v4.call(S.belly), "roll": v4.call(S.roll + [S.ties]), "shake": Vector2(S.shake[0], S.shake[1])}
	if S.has("roll_shape"):                                   # T4, 25 Dec: the sailing gozzo's roll is a full and pale one, thickest in its middle
		set.roll_shape = v4.call(S.roll_shape)
		set.roll_pale = v3(S.roll_pale)
	if R.has("bowsprit"):
		set.merge({
			"jib_tack": v3(R.bowsprit[1]) + Vector3(0, float(R.bowsprit_thick[1]), 0), "jib_head": v3(R.bowsprit[1]).lerp(v3(R.mast_head), float(S.jib.head)),
			"jib_clew": v3(S.jib.clew), "jib_down": v3(R.bowsprit[1]).lerp(v3(R.bowsprit[0]), 0.62) + Vector3(0, float(R.bowsprit_thick[0]), 0),
			"jib_roll": v4.call(S.jib.roll + [S.jib.ties]), "jib_belly": float(S.jib.belly)})
	var W: Dictionary = BigBoats.numbers().sailing            # T2, 25 Dec: how a slack sail flaps, and the way of the side ropes that are cast off for the sail
	var F: Dictionary = W.flap
	var O: Dictionary = W.side_ropes
	set.merge({"flog": Vector3(F.beats[0], F.beats[1], F.jib), "flog_wild": float(F.wild), "cast_off": Vector2(O.when[0], O.when[1]), "brought": Vector3(O.fast, O.round, O.bow),
		"mast_foot": v3(R.mast_foot), "mast_round": float(R.mast_thick[0])})
	for k in set:
		m.set_shader_parameter(k, set[k])
	return m
