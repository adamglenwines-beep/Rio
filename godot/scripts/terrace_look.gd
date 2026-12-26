class_name TerraceLook
extends RefCounted
## C1 (stone and quay run): what the farm terraces are drawn with: top stones, the shade at a wall's foot, vines on stakes.
## Drawing only; made here by code from data/cliff_look.json. scripts/terrace_walls.gd lays them out.

const SHAPES := 2                      # how many different top-stone rows and vines: each is a drawing call in every square of ground

static var cfg := {}
static var _tops: Array[ArrayMesh] = []
static var _vines: Array[ArrayMesh] = []
static var _shade: ArrayMesh
static var _leaf_mat: ShaderMaterial
static var _shade_mat: ShaderMaterial


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/cliff_look.json"))


static func on() -> bool:
	ready()
	return StoneRun.on("cliffs") and PlotField.land == "island"


## The wall colour of an island: grey, leaning a little to its own stone.
static func wall_colour(isle: String) -> Color:
	ready()
	return Origins.tint(Origins.of_island(isle), float(cfg.wall.own_stone)) if isle != "" else Color.WHITE


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, u: PackedVector2Array, u2: PackedVector2Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_TEX_UV2] = u2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Two metres of top stones: x along the wall, z out from it, y = 0 at the wall's top edge.
static func tops() -> Array[ArrayMesh]:
	ready()
	if _tops.is_empty():
		var T: Dictionary = cfg.top
		var rng := RandomNumberGenerator.new()
		rng.seed = 611
		for i in SHAPES:
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var c := PackedColorArray()
			var x := -1.0
			while x < 0.999:
				var l := rng.randf_range(T.length[0], T.length[1])
				if 1.0 - (x + l) < float(T.length[0]) * 0.6:
					l = 1.0 - x
				if rng.randf() >= float(T.missing):
					var h := lerpf(T.height[0], T.height[1], pow(rng.randf(), 1.6))
					var f := rng.randf_range(T.out[0], T.out[1])
					var d := rng.randf_range(T.deep[0], T.deep[1])
					var s := float(T.light) * rng.randf_range(0.86, 1.08)
					var u := float(T.under)
					var j := func(a: float) -> float: return rng.randf_range(-a, a)
					# the eight corners: b = below, t = above; 0 left front, 1 right front, 2 right back, 3 left back
					var b := [Vector3(x + 0.008, -0.06, f), Vector3(x + l - 0.008, -0.06, f), Vector3(x + l - 0.008, -u, f - d), Vector3(x + 0.008, -u, f - d)]
					var t := [Vector3(x + 0.035 + j.call(0.02), h + j.call(0.03), f - 0.03 + j.call(0.02)), Vector3(x + l - 0.035 + j.call(0.02), h + j.call(0.03), f - 0.03 + j.call(0.02)),
						Vector3(x + l - 0.04 + j.call(0.03), h * 0.92 + j.call(0.03), f - d + 0.04), Vector3(x + 0.04 + j.call(0.03), h * 0.92 + j.call(0.03), f - d + 0.04)]
					for q in [[t[0], t[1], t[2], t[3], 1.0], [b[0], b[1], t[1], t[0], 0.86], [b[1], b[2], t[2], t[1], 0.7], [b[2], b[3], t[3], t[2], 0.8], [b[3], b[0], t[0], t[3], 0.7]]:
						_quad(v, n, c, q[0], q[1], q[2], q[3], Vector3(x + l * 0.5, 0.0, f - d * 0.5), s * float(q[4]))
				x += l
			var none := PackedVector2Array()
			none.resize(v.size())
			_tops.append(_mesh(v, n, c, none, none))
	return _tops


static func _quad(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, mid: Vector3, s: float) -> void:
	var nr := (p1 - p0).cross(p2 - p0).normalized()
	if nr.dot((p0 + p2) * 0.5 - mid) < 0.0:
		nr = -nr
		var k := p1
		p1 = p3
		p3 = k
	for p in [p0, p2, p1, p0, p3, p2]:                       # Godot's front faces wind clockwise
		v.append(p)
		n.append(nr)
		c.append(Color(s, s, s))


## The strip of shade, two metres long and fading out at its ends (UV2.x): on the ground (z out) and up the wall (y).
static func shade() -> ArrayMesh:
	ready()
	if _shade == null:
		var S: Dictionary = cfg.shade
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var u := PackedVector2Array()
		var u2 := PackedVector2Array()
		for part in 2:
			var e := Vector3(0, 0.02, float(S.out) + 0.12) if part == 0 else Vector3(0, float(S.up), 0.1)
			var o := Vector3(0, 0.03, 0.1)
			var p := [Vector3(-1, 0, 0) + o, Vector3(1, 0, 0) + o, Vector3(1, 0, 0) + e, Vector3(-1, 0, 0) + e]
			var w := [Vector2(part, 0), Vector2(part, 0), Vector2(part, 1), Vector2(part, 1)]
			for i in [0, 1, 2, 0, 2, 3]:
				v.append(p[i])
				n.append(Vector3.UP)
				c.append(Color.WHITE)
				u.append(w[i])
				u2.append(Vector2(1, 0))
		_shade = _mesh(v, n, c, u, u2)
	return _shade


static func shade_material() -> ShaderMaterial:
	ready()
	if _shade_mat == null:
		_shade_mat = ShaderMaterial.new()
		_shade_mat.shader = load("res://shaders/foot_shade.gdshader")
		var S: Dictionary = cfg.shade
		_shade_mat.set_shader_parameter("colour", Vector3(S.colour[0], S.colour[1], S.colour[2]))
		for k in ["dark", "far_wide", "far_m"]:
			_shade_mat.set_shader_parameter(k, float(S[k]))
	return _shade_mat


## One vine: a stake, and sprays of leaves round it. Its foot is at 0.
static func vines() -> Array[ArrayMesh]:
	ready()
	if _vines.is_empty():
		var V: Dictionary = cfg.vines
		var rng := RandomNumberGenerator.new()
		rng.seed = 733
		var stake := Color(V.stake[0], V.stake[1], V.stake[2])
		for i in SHAPES:
			var v := PackedVector3Array()
			var n := PackedVector3Array()
			var c := PackedColorArray()
			var u := PackedVector2Array()
			var u2 := PackedVector2Array()
			var h := rng.randf_range(0.95, 1.2)
			var lean := Vector3(rng.randf_range(-0.07, 0.07), 0, rng.randf_range(-0.05, 0.05))
			for side in [Vector3(0.028, 0, 0), Vector3(0, 0, 0.028)]:
				var p := [-side, side, side + lean + Vector3(0, h, 0), -side + lean + Vector3(0, h, 0)]
				for k in [0, 1, 2, 0, 2, 3]:
					v.append(p[k])
					n.append(Vector3(0.3, 0.6, 0.7).normalized())
					c.append(stake)
					u.append(Vector2.ZERO)
					u2.append(Vector2(1, 0))
			var tall := float(V.tall)
			var wide := float(V.wide)
			var mid := Vector3(0, 0.3 + tall * 0.5, 0)
			var many := int(V.cards)
			for k in many:
				var a := TAU * (k + rng.randf_range(-0.25, 0.25)) / many * 2.0
				var up := lerpf(-0.75, 0.95, (k + 0.5) / many)
				var r := sqrt(maxf(0.0, 1.0 - up * up)) * 0.5
				var out := Vector3(cos(a) * r * wide, up * tall * 0.42 + rng.randf_range(-0.07, 0.07), sin(a) * r * wide * 0.55)
				var face := (out.normalized() + Vector3(rng.randf_range(-0.5, 0.5), 0.35, rng.randf_range(-0.5, 0.5))).normalized()
				var x := face.cross(Vector3.UP).normalized().rotated(face, rng.randf() * TAU)
				var y := face.cross(x)
				var s := float(V.card) * rng.randf_range(0.8, 1.15) * 0.5
				var at := mid + out
				var tone := clampf(0.62 + 0.42 * (up * 0.5 + 0.5), 0.0, 1.1) * rng.randf_range(0.88, 1.1)
				var p := [at - x * s - y * s, at + x * s - y * s, at + x * s + y * s, at - x * s + y * s]
				var w := [Vector2(0.015, 0.485), Vector2(0.485, 0.485), Vector2(0.485, 0.015), Vector2(0.015, 0.015)]
				for q in [0, 1, 2, 0, 2, 3]:
					v.append(p[q])
					n.append(((p[q] - mid).normalized() + Vector3(0, 0.45, 0)).normalized())
					c.append(Color(tone, tone, tone))
					u.append(w[q])
					u2.append(Vector2.ZERO)
			_vines.append(_mesh(v, n, c, u, u2))
	return _vines


static func leaf_material() -> ShaderMaterial:
	ready()
	if _leaf_mat == null:
		_leaf_mat = ShaderMaterial.new()
		_leaf_mat.shader = load("res://shaders/vine_leaves.gdshader")
		_leaf_mat.set_shader_parameter("tex", load("res://kit/props/buildings/tex/VineCards.png"))
		var t: Array = cfg.vines.tint
		_leaf_mat.set_shader_parameter("tint", Vector3(t[0], t[1], t[2]))
	return _leaf_mat


## The ground's share (shaders/field.gdshader): dry soil with grass in patches on the level strips.
static func ground_look(m: ShaderMaterial) -> void:
	ready()
	var S: Dictionary = cfg.soil
	Cliffs.look(m)
	m.set_shader_parameter("cliff_on", (2.0 if Cliffs.solid() else 1.0) if on() else 0.0)     # D1: 2 = rock only where the solid cliffs are
	var earth: Array = Cliffs.S().look.earth
	m.set_shader_parameter("bare_earth", Vector3(earth[0], earth[1], earth[2]))
	m.set_shader_parameter("terr_on", 1.0 if on() else 0.0)
	m.set_shader_parameter("terr_dry", Vector3(S.dry[0], S.dry[1], S.dry[2]))
	m.set_shader_parameter("terr_grass", Vector3(S.grass[0], S.grass[1], S.grass[2]))
	m.set_shader_parameter("terr_share", float(S.grass_share))
