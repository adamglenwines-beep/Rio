extends Node3D
## DECO1 (30 Dec 2026): the decorations as they are seen (scripts/decor.gd says which there are, scripts/decor_tool.gd where they may go). Drawing only.
## Everything of one kind in one part of the town is one MultiMesh. A lamp has no light of its own: its glass glows with the houses' lamps, a soft pool lies on the ground under it (one mesh
## for all of them), and a handful of real lights without shadows go to the lamps nearest to the eye (data/decorations.json, light).

const Decor := preload("res://scripts/decor.gd")
static var _parts := {}                      # what a kind is made of: [{"mesh", "at", "from": the node its looks are taken from, "cells"}, ...]
static var _mats := {}

var f: PlotField
var ghost := Node3D.new()                    # the piece in the hand
var lamps := []                              # every flame: [where, how strong]
var _groups := {}                            # "kind|part|cell" -> [its node, what it was made from]
var _ropes := MeshInstance3D.new()
var _pools := MeshInstance3D.new()
var _pool_of := {}                           # a flame's spot -> its pool's points
var _reals: Array[OmniLight3D] = []
var _held := {}                              # which lamp each real light stands at
var _t := 0.0
var _seen := -1
var _lit := -1.0


func _init(field: PlotField) -> void:
	f = field
	name = "Decorations"
	Decor.ready()
	add_child(ghost)
	add_child(_ropes)
	add_child(_pools)
	_ropes.material_override = mat("rope")
	_pools.material_override = mat("pool")
	_pools.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------------ what they are made of

static func mat(which: String) -> Material:
	if _mats.has(which):
		return _mats[which]
	Decor.ready()
	var L: Dictionary = Decor.cfg.light
	var flame := Color(L.flame[0], L.flame[1], L.flame[2])
	var out: Material
	match which:
		"rope":
			var m := StandardMaterial3D.new()
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.95
			out = m
		"iron":
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.10, 0.10, 0.11)
			m.roughness = 0.55
			out = m
		_:
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/decor_%s.gdshader" % which)
			if which != "flag":
				m.set_shader_parameter("flame", flame)
			if which == "bulb":
				m.set_shader_parameter("strength", float(L.bulb))
			if which == "glow":
				m.set_shader_parameter("far", float(L.glow_far))
			if which == "pool":
				m.set_shader_parameter("strength", float(L.pool_strength))
			if which == "flag":
				m.set_shader_parameter("weave", load("res://kit/props/textured/garments_tex_linen_weave.jpg"))
				m.set_shader_parameter("weave_n", load("res://kit/props/textured/garments_tex_linen_normal.jpg"))
			out = m
	_mats[which] = out
	return out


## The parts of a kind that stands or hangs by itself. mats: the town's materials (a wall lamp's iron and glass are those of the houses' lamps, so that it glows with them).
static func parts(k: String, mats := {}) -> Array:
	if _parts.has(k):
		return _parts[k]
	var K := Decor.kind(k)
	var out := []
	if K.has("tree"):
		var M := IslandTrees.meshes(str(K.tree))
		var T := IslandTrees.cfg()
		var near := float(T.near)
		if (T.get("files", {}) as Dictionary).has(str(K.tree)) and T.has("new_draw"):
			near = float(T.new_draw.near)
		for part in ["trunk", "leaves", "far"]:
			out.append({"mesh": M[part], "at": Transform3D.IDENTITY, "tree": part, "near": near, "bias": 0.35 if part == "trunk" else IslandTrees.LEAVES_BIAS})
	elif K.has("model") or K.has("part"):
		var root := Node3D.new()
		var n := PropKit.add(root, str(K.get("model", "lamp_post_arm")), Vector3.ZERO, 0.0, str(K.get("var", "")))
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if K.has("part"):
				if mi.layers != SunReach.SHEET:
					out.append({"mesh": _arm(mi), "at": Transform3D.IDENTITY})
				continue
			var m: Mesh = mi.mesh.duplicate()
			for i in m.get_surface_count():
				if mi.get_surface_override_material(i) != null:
					m.surface_set_material(i, mi.get_surface_override_material(i))
			out.append({"mesh": m, "at": mi.transform, "layers": mi.layers, "cast": mi.cast_shadow, "plant": str(K.model) == "pot_tree"})
		root.free()
		if str(K.get("model", "")) == "lamp_post":                # (the model's lantern stood 4 cm over its post: the neck between them)
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var c := Color(0.95, 0.95, 0.95)
			_turned(st, [[3.13, 0.062], [3.165, 0.058], [3.18, 0.036], [3.22, 0.034]], 12, [c, c, c, c])
			var neck := st.commit()
			neck.surface_set_material(0, mat("iron"))
			out.append({"mesh": neck, "at": Transform3D.IDENTITY})
	elif K.has("kit"):
		var m: Mesh = Kit.mesh(str(K.kit), str(K.node)).duplicate()
		for i in m.get_surface_count():
			var slot := m.surface_get_material(i).resource_name
			if slot == "Lamp":
				m.surface_set_material(i, mats.get("lamp", glass()))
			elif slot == "Iron":
				m.surface_set_material(i, mats.get("kit_iron", mat("iron")))
		out.append({"mesh": m, "at": Transform3D(Basis.from_scale(Vector3.ONE * float(K.get("scale", 1.0))), Vector3.ZERO)})
	if not K.has("kit") or not mats.is_empty():
		_parts[k] = out
	return out


## The glass of a wall lamp where there is no town whose lamps it burns with (the pictures of the menu).
static func glass() -> StandardMaterial3D:
	if _mats.has("glass"):
		return _mats.glass
	var m := StandardMaterial3D.new()
	_mats["glass"] = m
	m.albedo_color = Color(1.0, 0.86, 0.6)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.75, 0.4)
	m.emission_energy_multiplier = 1.5
	return m


## The arm and the lantern of the street lamp without its post, on an iron strip of its own: for a wall.
static func _arm(mi: MeshInstance3D) -> ArrayMesh:
	const BACK := 0.05                        # how far from the post's middle the arm is cut off: that comes to lie on the wall
	const UP := 3.115                         # the height on the post that becomes the middle of the strip
	var out := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var A := mi.mesh.surface_get_arrays(s)
		var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
		var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
		var P := PackedVector3Array()
		var N := PackedVector3Array()
		var C := PackedColorArray()
		var U := PackedVector2Array()
		for t in range(0, I.size(), 3):
			var box := AABB(V[I[t]], Vector3.ZERO).expand(V[I[t + 1]]).expand(V[I[t + 2]])
			if box.position.y < 2.6 or not (box.position.z > 0.4 or maxf(absf(box.position.x), absf(box.end.x)) < 0.03 and (box.end.z > 0.075 or box.end.y < 3.3)):
				continue
			for k in 3:
				var i := I[t + k]
				P.append(V[i] - Vector3(0, UP, BACK))
				N.append(A[Mesh.ARRAY_NORMAL][i])
				C.append(A[Mesh.ARRAY_COLOR][i] if A[Mesh.ARRAY_COLOR] != null else Color.WHITE)
				U.append(A[Mesh.ARRAY_TEX_UV][i] if A[Mesh.ARRAY_TEX_UV] != null else Vector2.ZERO)
		if P.is_empty():
			continue
		var B := []
		B.resize(Mesh.ARRAY_MAX)
		B[Mesh.ARRAY_VERTEX] = P
		B[Mesh.ARRAY_NORMAL] = N
		B[Mesh.ARRAY_COLOR] = C
		B[Mesh.ARRAY_TEX_UV] = U
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, B)
		out.surface_set_material(out.get_surface_count() - 1, mi.get_surface_override_material(s))
	# the strip it is forged to, with its rivets
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_block(st, Vector3(0, 0, 0.009), Vector3(0.06, 0.80, 0.018), Color(0.9, 0.9, 0.9))
	for y in [-0.33, 0.0, 0.33]:
		_block(st, Vector3(0, y, 0.021), Vector3(0.026, 0.026, 0.012), Color(0.7, 0.7, 0.7))
	st.generate_normals()
	st.commit(out)
	out.surface_set_material(out.get_surface_count() - 1, out.surface_get_material(0))
	return out


static func _block(st: SurfaceTool, at: Vector3, size: Vector3, c: Color) -> void:
	var h := size * 0.5
	for ax in 3:
		for side in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[ax] = side
			var u := Vector3.ZERO
			u[(ax + 1) % 3] = h[(ax + 1) % 3]
			var w := n.cross(u.normalized()) * h[(ax + 2) % 3]
			var o := at + n * h[ax]
			for q: Vector3 in [o - u - w, o + u + w, o + u - w, o - u - w, o - u + w, o + u + w]:
				st.set_color(c)
				st.set_uv(Vector2(q.x + q.z, q.y))
				st.add_vertex(q)


## Something turned: rows = [height, how wide], colour by row.
static func _turned(st: SurfaceTool, rows: Array, n: int, cols: Array, lean := 0.0) -> void:
	for r in rows.size() - 1:
		for i in n:
			var q := []
			for c in [[r, i], [r + 1, i], [r + 1, i + 1], [r, i + 1]]:
				var a := TAU * float(c[1]) / n
				var R: Array = rows[c[0]]
				var flat := Vector2(rows[mini(c[0] + 1, rows.size() - 1)][0] - rows[maxi(c[0] - 1, 0)][0], rows[maxi(c[0] - 1, 0)][1] - rows[mini(c[0] + 1, rows.size() - 1)][1]).normalized()
				q.append([Vector3(cos(a) * R[1] + sin(R[0] * 1.3) * lean, R[0], sin(a) * R[1]), Vector3(cos(a) * absf(flat.x), flat.y * signf(flat.x if flat.x != 0.0 else 1.0), sin(a) * absf(flat.x)).normalized(), cols[c[0]], Vector2(float(c[1]) / n, R[0])])
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(q[k][1])
				st.set_color(q[k][2])
				st.set_uv(q[k][3])
				st.add_vertex(q[k][0])


## Small things made here, once: a flag, a bulb in its socket, the hook in the wall, the wooden post, a square for the shine.
static func small(which: String) -> Mesh:
	if _parts.has("small " + which):
		return _parts["small " + which]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made: Mesh
	match which:
		"flag":                                                  # a pennant folded over the rope: 27 cm wide, 36 long; COLOR.a = how freely it swings
			var rows := 5
			for r in rows:
				var a := float(r) / rows
				var b := float(r + 1) / rows
				var wa := 0.135 * (1.0 - a)
				var wb := 0.135 * (1.0 - b)
				var ya := 0.012 - a * 0.37
				var yb := 0.012 - b * 0.37
				var cells := 3 if r < rows - 1 else 1
				for i in cells:
					var u0 := -1.0 + 2.0 * i / cells
					var u1 := -1.0 + 2.0 * (i + 1) / cells
					var Q := [[u0 * wa, ya, a], [u1 * wa, ya, a], [u1 * wb, yb, b], [u0 * wb, yb, b]]
					for k in ([0, 1, 2, 0, 2, 3] if r < rows - 1 else [0, 1, 2]):
						st.set_normal(Vector3(0, 0, 1))
						st.set_uv(Vector2(Q[k][0] * 3.0 + 0.5, Q[k][2]))
						st.set_color(Color(1, 1, 1, Q[k][2]))
						st.add_vertex(Vector3(Q[k][0], Q[k][1], 0.012 * sin(Q[k][2] * 3.0)))
			st.generate_tangents()
			made = st.commit()
			made.surface_set_material(0, mat("flag"))
		"bulb":                                                  # COLOR.a = 1: glass
			var dark := Color(0.09, 0.075, 0.06, 0.0)
			var brass := Color(0.36, 0.27, 0.13, 0.0)
			var glass := Color(1, 1, 1, 1)
			_turned(st, [[0.018, 0.001], [0.018, 0.016], [-0.012, 0.021], [-0.038, 0.021]], 8, [dark, dark, dark, dark])
			_turned(st, [[-0.036, 0.018], [-0.054, 0.018]], 8, [brass, brass])
			_turned(st, [[-0.052, 0.016], [-0.075, 0.030], [-0.102, 0.045], [-0.128, 0.046], [-0.150, 0.032], [-0.160, 0.001]], 10, [glass, glass, glass, glass, glass, glass])
			made = st.commit()
			made.surface_set_material(0, mat("bulb"))
		"hook":                                                  # +Z out of the wall
			var c := Color(0.8, 0.8, 0.8)
			_block(st, Vector3(0, 0, 0.006), Vector3(0.05, 0.05, 0.012), c)
			_block(st, Vector3(0, 0.0, 0.045), Vector3(0.014, 0.014, 0.08), c)
			_block(st, Vector3(0, 0.02, 0.082), Vector3(0.014, 0.05, 0.014), c)
			st.generate_normals()
			made = st.commit()
			made.surface_set_material(0, mat("iron"))
		"pole":                                                  # a peeled chestnut post, a little bent, an iron band and a hook at the top
			var H: float = Decor.cfg.line.pole.high
			var w := Color(0.95, 0.93, 0.9)
			var foot := Color(0.55, 0.5, 0.46)
			_turned(st, [[-0.5, 0.075], [0.0, 0.074], [0.12, 0.070], [H * 0.35, 0.064], [H * 0.7, 0.056], [H - 0.03, 0.048], [H, 0.040], [H + 0.012, 0.001]], 9, [foot, foot, Color(0.8, 0.77, 0.73), w, w, w, w, foot], 0.022)
			st.generate_tangents()
			made = st.commit()
			PropKit.ready()
			var S := StandardMaterial3D.new()
			S.resource_name = "Wood"
			S.albedo_color = Color(0.5, 0.37, 0.25)
			var wood := PropKit._surface("Wood", S, {}).duplicate() as StandardMaterial3D
			wood.uv1_scale = Vector3(1.0, 0.5, 1.0)
			made.surface_set_material(0, wood)
			var it := SurfaceTool.new()
			it.begin(Mesh.PRIMITIVE_TRIANGLES)
			var b := Color(0.8, 0.8, 0.8)
			var x := sin((H - 0.2) * 1.3) * 0.022
			_turned(it, [[H - 0.225, 0.0525], [H - 0.215, 0.056], [H - 0.18, 0.056], [H - 0.17, 0.0525]], 9, [b, b, b, b], 0.022)
			it.commit(made)
			made.surface_set_material(1, mat("iron"))
			assert(absf(x) < 1.0)
		"square":
			for u: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_uv(u)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(u.x - 0.5, 0.0, u.y - 0.5))
			made = st.commit()
			made.surface_set_material(0, mat("glow"))
	_parts["small " + which] = made
	return made


# ------------------------------------------------------------------ one piece

## Its place in the world.
func place(m: Dictionary) -> Transform3D:
	var K := Decor.kind(m.k)
	if m.has("p"):
		var o: Vector2 = m.o
		return Transform3D(Basis(Vector3.UP, atan2(o.x, o.y)), m.p)
	var s := float(m.get("size", 1.0))
	var y := f.walk_y(m.at) if f != null else 0.0
	if K.has("tree"):                                              # (as the island's own trees: a little into the slope)
		y -= minf(slope(m.at) if f != null else 0.0, 0.8) * 0.35 * s
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(m.get("yaw", 0.0)))).scaled(Vector3.ONE * s), Vector3(m.at.x, y, m.at.y))


func slope(p: Vector2) -> float:
	return Vector2(f.walk_y(p + Vector2(0.6, 0)) - f.walk_y(p - Vector2(0.6, 0)), f.walk_y(p + Vector2(0, 0.6)) - f.walk_y(p - Vector2(0, 0.6))).length() / 1.2


## Everything one piece adds to the lists: "what|look" -> [its places, colours, more]; ropes, flames and shines beside them.
func _gather(m: Dictionary, G: Dictionary, ropes: Array, flames: Array, glows: Array) -> void:
	var K := Decor.kind(m.k)
	var L: Dictionary = Decor.cfg.light
	var put := func(what: String, mid: Vector3, xf: Transform3D, c := Color.WHITE, more := Color(0, 0, 0, 0)) -> void:
		var cell := float(Decor.cfg.draw.cell)
		var key := "%s|%d|%d" % [what, floori(mid.x / cell), floori(mid.z / cell)]
		if not G.has(key):
			G[key] = []
		G[key].append([xf, c, more])
	if not m.has("a"):
		var at := place(m)
		var r := _chance([m.id, "shade"])
		put.call("%s|%d" % [m.k, int(m.get("look", 0))], at.origin, at, Color.WHITE.darkened(r * 0.12) if K.has("tree") else Color.WHITE)
		if K.has("lamp"):
			var fl: Vector3 = at * Vector3(K.lamp[0], K.lamp[1], K.lamp[2])
			flames.append([fl, float(K.light)])
			glows.append([fl, float(L.glow), float(L.glow_strength) * float(K.light), r])
		return
	var a: Vector3 = tie(m.a, m.b)
	var b: Vector3 = tie(m.b, m.a)
	var lights: bool = K.has("light")
	ropes.append([a, b, lights])
	for e in [m.a, m.b]:
		if e.on == "pole":
			put.call("pole|0", e.p, Transform3D(Basis(Vector3.UP, _chance(e.p) * TAU), Vector3(e.p.x, f.walk_y(Vector2(e.p.x, e.p.z)) if f != null else e.p.y - float(Decor.cfg.line.pole.high), e.p.z)))
		elif e.on == "wall":
			var o: Vector2 = e.o
			put.call("hook|0", e.p, Transform3D(Basis(Vector3.UP, atan2(o.x, o.y)), e.p))
	var i := 0
	var S := Decor.along(a, b, float(K.every))
	var mid := (a + b) * 0.5
	for q in S:
		var way: Vector3 = q[1]
		var c := _chance([m.id, i])
		if lights:
			var up := Basis(Vector3.UP, c * TAU).rotated(Vector3(way.x, 0, way.z).normalized(), (c - 0.5) * 0.3)
			put.call("bulb|0", mid, Transform3D(up, (q[0] as Vector3) - Vector3(0, 0.012, 0)), Color.WHITE, Color(0, c, 0, 0))
			glows.append([(q[0] as Vector3) - Vector3(0, 0.12, 0), float(L.bulb_glow), float(L.bulb_glow_strength), c])
		else:
			var side := Vector3(way.x, 0, way.z).normalized()
			var lean := (_chance([m.id, i, "lean"]) - 0.5) * 0.35
			var B := Basis(way, way.cross(Vector3.UP).normalized().cross(way) * 1.0, way.cross(Vector3.UP).normalized()).rotated(side, lean)
			var cols: Array = K.cloth
			var cc: Array = cols[(i + int(m.get("look", 0))) % cols.size()]
			var fade := 0.86 + 0.2 * c
			put.call("flag|0", mid, Transform3D(B.scaled_local(Vector3.ONE * float(K.size) * (0.94 + 0.12 * c)), q[0]), Color(cc[0] * fade, cc[1] * fade, cc[2] * fade).srgb_to_linear(), Color(c, _chance([m.id, i, "b"]), 0, 0))
		i += 1
	if lights:
		var n := maxi(1, roundi(a.distance_to(b) / 4.5))
		var cu := Decor.curve(a, b, n * 2)
		for j in n:
			flames.append([cu[j * 2 + 1] - Vector3(0, 0.15, 0), float(K.light)])


## Where the rope of a line is tied at this end.
func tie(e: Dictionary, other: Dictionary) -> Vector3:
	var p: Vector3 = e.p
	if e.on == "wall":
		return p + Vector3(e.o.x, 0.012, e.o.y) * 0.082
	var to := Vector3(other.p.x - p.x, 0, other.p.z - p.z).normalized()
	return p + to * (0.05 if e.on == "pole" else 0.045)


static func _chance(of: Variant) -> float:
	return absf(float(hash(of) % 100003)) / 100003.0


# ------------------------------------------------------------------ all of them

var _of := {}                                # what each piece adds, by its number: [the piece's hash, groups, ropes, flames, shines]

func _one(m: Dictionary) -> Array:
	var one := [hash(m), {}, [], [], []]
	_gather(m, one[1], one[2], one[3], one[4])
	return one


## The ground under this piece, or what is round it, may be another now: its places and its pools of light are worked out again. (Shown with the next draw.)
func again(m: Dictionary) -> void:
	_of[m.id] = _one(m)
	for q in _of[m.id][3]:
		_pool_of[_pool_key(q)] = _pool(q)


func draw(afresh := false) -> void:
	if _seen == Decor.version and not afresh:
		return
	_seen = Decor.version
	var G := {}
	var ropes := []
	lamps = []
	var glows := []
	var of := {}
	for m in Decor.made:
		var one: Array = _of.get(m.id, [])
		if one.is_empty() or int(one[0]) != hash(m):
			one = _one(m)
		of[m.id] = one
		for key in one[1]:
			if G.has(key):
				(G[key] as Array).append_array(one[1][key])
			else:
				G[key] = (one[1][key] as Array).duplicate()
		ropes.append_array(one[2])
		lamps.append_array(one[3])
		glows.append_array(one[4])
	_of = of
	for key in _groups.keys():
		if not G.has(key):
			for n in _groups[key][0]:
				(n as Node).queue_free()
			_groups.erase(key)
	if not glows.is_empty():
		G["glow|0|all"] = glows.map(func(g): return [Transform3D(Basis.IDENTITY, g[0]), Color.WHITE, Color(g[2], g[3], g[1], 0)])
	for key: String in G:
		var is_as := hash(G[key])
		if _groups.has(key) and int(_groups[key][1]) == is_as:
			continue
		for n in _groups.get(key, [[]])[0]:
			(n as Node).queue_free()
		_groups[key] = [_many(key, G[key]), is_as]
	_ropes.mesh = rope_mesh(ropes)
	_draw_pools()
	_held = {}
	_t = 0.0


## The nodes of one group.
func _many(key: String, list: Array, under: Node3D = self) -> Array:
	var what := key.get_slice("|", 0)
	var look := int(key.get_slice("|", 1))
	var K := Decor.kind(what)
	var R: Dictionary = Decor.cfg.draw.range
	var P: Array = parts(what, f.mats if f != null else {}) if not K.is_empty() else [{"mesh": small("square" if what == "glow" else what), "at": Transform3D.IDENTITY}]
	var out := []
	var mid := Vector3.ZERO
	for q in list:
		mid += (q[0] as Transform3D).origin / list.size()
	for p in P:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = what == "flag" or p.has("tree")
		mm.use_custom_data = what in ["flag", "bulb", "glow"]
		mm.mesh = p.mesh
		mm.instance_count = list.size()
		for i in list.size():
			var xf: Transform3D = list[i][0]
			xf.origin -= mid
			mm.set_instance_transform(i, xf * (p.at as Transform3D))
			if mm.use_colors:
				mm.set_instance_color(i, list[i][1])
			if mm.use_custom_data:
				mm.set_instance_custom_data(i, list[i][2])
		var n := MultiMeshInstance3D.new()
		n.name = "%s %s" % [what, key.get_slice("|", 2)]
		n.multimesh = mm
		n.position = mid
		if p.has("layers"):
			n.layers = int(p.layers)
			n.cast_shadow = int(p.cast)
		if bool(p.get("plant", false)):
			var C: Dictionary = Decor.cfg.pots[look % (Decor.cfg.pots as Array).size()]
			var cols := {}
			for slot in C:
				cols[slot] = Color(C[slot][0], C[slot][1], C[slot][2])
			PropKit.plant_colours(n, cols)
		if p.has("tree"):
			n.lod_bias = float(p.bias)
			if p.tree == "leaves":
				n.visibility_range_end = float(p.near)
			elif p.tree == "far":
				n.visibility_range_begin = float(p.near)
			if p.tree != "leaves":
				Quality.reach(n, &"trees", float(IslandTrees.cfg().range))
		elif what in ["pot_lemon", "pot_bay"]:
			n.visibility_range_end = float(R.pot)
		elif what in ["flag", "hook"]:
			n.visibility_range_end = float(R[what])
		elif what in ["lamp_post", "lamp_arm", "pole"]:
			n.visibility_range_end = float(R.post)
		if what in ["bulb", "glow", "hook"] or K.has("part") or K.has("kit"):
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if what == "glow":
			n.visible = _now() > 0.01
			n.extra_cull_margin = 2.0
		under.add_child(n)
		out.append(n)
	return out


## The ropes and wires, all in one mesh: four-sided, a hemp line for flags, a dark wire for lights.
static func rope_mesh(ropes: Array) -> ArrayMesh:
	if ropes.is_empty():
		return null
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	for R in ropes:
		var c := Color(0.09, 0.08, 0.07) if R[2] else Color(0.46, 0.38, 0.26)
		var w := 0.007 if R[2] else 0.0085
		var pts := Decor.curve(R[0], R[1])
		var side := Vector3(R[1].x - R[0].x, 0, R[1].z - R[0].z).normalized().cross(Vector3.UP)
		for i in pts.size():
			var o := V.size()
			for u: Vector3 in [side, Vector3.UP, -side, Vector3.DOWN]:
				V.append(pts[i] + u * w)
				N.append(u)
				C.append(c)
			if i > 0:
				for k in 4:
					var n := (k + 1) % 4
					I.append_array([o - 4 + k, o + k, o + n, o - 4 + k, o + n, o - 4 + n])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = V
	A[Mesh.ARRAY_NORMAL] = N
	A[Mesh.ARRAY_COLOR] = C
	A[Mesh.ARRAY_INDEX] = I
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	return out


# ------------------------------------------------------------------ the light

const RINGS := 4
const TURNS := 14

static func _pool_key(q: Array) -> String:
	return str((q[0] as Vector3).snapped(Vector3.ONE * 0.02))


## The ground under one lamp, as it is, over steps and slopes.
func _pool(q: Array) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var at := Vector2(q[0].x, q[0].z)
	var y0 := f.walk_y(at)
	pts.append(Vector3(at.x, y0, at.y))
	for r in RINGS:
		for k in TURNS:
			var p := at + Vector2.from_angle(TAU * k / TURNS) * float(Decor.cfg.light.pool) * (r + 1) / RINGS
			var y := f.walk_y(p)
			pts.append(Vector3(p.x, y if absf(y - y0) < 1.3 else NAN, p.y))
	return pts


## The soft pools on the ground under the lamps; one mesh for all.
func _draw_pools() -> void:
	var kept := {}
	var V := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	for q in lamps:
		var key := _pool_key(q)
		var pts: PackedVector3Array = _pool_of.get(key, PackedVector3Array())
		if pts.is_empty():
			pts = _pool(q)
		kept[key] = pts
		var from := V.size()
		var high := clampf((q[0].y - pts[0].y) / 3.0, 0.6, 2.0)
		for i in pts.size():
			var p := pts[i]
			var there := 1.0
			if is_nan(p.y):
				p.y = pts[0].y
				there = 0.0
			V.append(p + Vector3.UP * 0.05)
			C.append(Color(1, 1, 1, float(q[1]) * there / high))
			var ring := 0 if i == 0 else (i - 1) / TURNS + 1
			U.append(Vector2(float(ring) / RINGS, 0))
		for k in TURNS:
			var n := (k + 1) % TURNS
			I.append_array([from, from + 1 + k, from + 1 + n])
			for r in RINGS - 1:
				var a := from + 1 + r * TURNS
				I.append_array([a + k, a + TURNS + k, a + TURNS + n, a + k, a + TURNS + n, a + n])
	_pool_of = kept
	if V.is_empty():
		_pools.mesh = null
		return
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = V
	A[Mesh.ARRAY_COLOR] = C
	A[Mesh.ARRAY_TEX_UV] = U
	A[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	_pools.mesh = m


func _now() -> float:
	return DoorLamps.lit


func _process(delta: float) -> void:
	if f == null or Decor.made.is_empty() and ghost.get_child_count() == 0:
		return
	f.decor().look_again(float(Decor.cfg.draw.again_ms))
	(mat("flag") as ShaderMaterial).set_shader_parameter("now", Sea.now())
	var lit := _now()
	if lit != _lit:
		_lit = lit
		for w in ["bulb", "glow", "pool"]:
			(mat(w) as ShaderMaterial).set_shader_parameter("lit", lit)
		_pools.visible = lit > 0.01
		for key: String in _groups:
			if key.begins_with("glow"):
				for n in _groups[key][0]:
					(n as Node3D).visible = lit > 0.01
		_t = 0.0
	_t -= delta
	if _t <= 0.0:
		_t = 0.2
		_real_lights(lit)


## The few real lights: at the lamps nearest to the eye, weaker towards the end of the row, so that a lamp comes up while one draws near and none jumps on.
func _real_lights(lit: float) -> void:
	var L: Dictionary = Decor.cfg.light
	var n := int(L.real)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if lit <= 0.01 or lamps.is_empty() or cam == null:
		for l in _reals:
			l.visible = false
		return
	while _reals.size() < n:
		var l := OmniLight3D.new()
		l.name = "DecorLight%d" % _reals.size()
		l.light_color = Color(L.flame[0], L.flame[1], L.flame[2])
		l.omni_range = float(L.reach)
		l.omni_attenuation = float(L.attenuation)
		l.light_specular = 0.2
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_reals.append(l)
	var eye := cam.global_position - cam.global_basis.z * minf(12.0, cam.global_position.y)      # (a little before the eye: what one looks at, not what lies behind)
	var near := []
	for i in lamps.size():
		var d := eye.distance_to(lamps[i][0])
		if d < float(L.far_m):
			near.append([d, i])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var end := float(L.far_m)
	if near.size() > n:
		end = near[n][0]
		near.resize(n)
	var free := _reals.filter(func(l): return true)
	var of := {}
	for q in near:
		if _held.has(q[1]) and free.has(_held[q[1]]):           # (a lamp keeps the light it has)
			of[q[1]] = _held[q[1]]
			free.erase(_held[q[1]])
	for q in near:
		if not of.has(q[1]):
			of[q[1]] = free.pop_back()
		var l: OmniLight3D = of[q[1]]
		l.position = lamps[q[1]][0]
		l.light_energy = float(L.energy) * lit * float(lamps[q[1]][1]) * clampf((end - q[0]) / maxf(0.5, end * float(L.soft)), 0.0, 1.0)
		l.visible = l.light_energy > 0.001
	for l: OmniLight3D in free:
		l.visible = false
	_held = of


# ------------------------------------------------------------------ in the hand

var _ghost_of := 0
static var _red: StandardMaterial3D = null

## The piece as it would stand, reddish where it cannot.
func show_ghost(m: Dictionary, ok: bool) -> void:
	var key := hash([m, ok])
	if key == _ghost_of:
		return
	_ghost_of = key
	for c in ghost.get_children():
		c.queue_free()
	if m.is_empty():
		return
	var G := {}
	var ropes := []
	var skip := []
	_gather(m.merged({"id": 0}), G, ropes, skip, skip)
	for k in G:
		for n: MultiMeshInstance3D in _many(k, G[k], ghost):
			n.material_overlay = null if ok else red()
	if not ropes.is_empty():
		var r := MeshInstance3D.new()
		r.mesh = rope_mesh(ropes)
		r.material_override = mat("rope") if ok else red()
		ghost.add_child(r)


static func red() -> Material:
	if _red == null:
		_red = StandardMaterial3D.new()
		_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_red.albedo_color = Color(0.95, 0.15, 0.1, 0.6)
		_red.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _red


func forget() -> void:
	show_ghost({}, true)
	_pool_of = {}
	_of = {}
	_held = {}
	for l in _reals:
		l.queue_free()
	_reals = []
	_lit = -1.0
	draw(true)
