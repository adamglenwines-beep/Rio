class_name CartLoads
extends Node3D
## v1.339: the load in each mule cart, as the props the boats and stalls use: what it is, and roughly how much (empty,
## small, medium, full). Drawing only; numbers in data/cart_loads.json. One MultiMesh for each kind of prop part, made the
## first time it is wanted; MoversView says where each cart is (clear, add, done, every frame).

static var cfg := {}

var _of := {}                          # prop, variant, part, colours -> [{"mm": MultiMesh, "mi", "sit": Transform3D}]
var _want := {}                        # MultiMesh -> [Transform3D, ...] this frame
var _plans := {}                       # good, level -> [[key of _of, Transform3D in the cart], ...]
var seen := {}                         # good -> carts carrying it now (for the tests)


static func ready_() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/cart_loads.json"))


## 0 empty, 1 small, 2 medium, 3 full: `n` of a good in a cart that holds `room` (stone takes 2 places).
static func level(n: int, room: int, good := "") -> int:
	ready_()
	if n <= 0:
		return 0
	LiveFish.ready()
	var space := float(LiveFish.cfg.space.get(good, LiveFish.cfg.space.get("default", 1)))
	var part := float(n) * space / maxf(1.0, float(room))
	return 1 if part <= float(cfg.levels[0]) else (2 if part <= float(cfg.levels[1]) else 3)


## Where the pieces of a load stand in the cart: [[part, Transform3D], ...]. The same every time.
## O6: a mixed load: each good has its own stretch of the bed, one behind the other: this is stretch `part` of `parts`.
static func plan(good: String, lev: int, part := 0, parts := 1) -> Array:
	ready_()
	var out := []
	if lev <= 0:
		return out
	var G: Dictionary = cfg.goods.get(good, cfg.default)
	var B: Dictionary = cfg.bed
	var long := (float(B.front) - float(B.back)) / parts
	var mid := float(B.front) - long * (part + 0.5)
	if G.has("heap"):                                        # loose in the cart: one heap, longer and higher
		var s: Array = G.heap[lev - 1]
		out.append([G.parts[0], Transform3D(Basis.from_scale(Vector3(float(s[0]), float(s[1]), float(s[2]) / parts)), Vector3(0, float(B.floor), mid))])
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(good)
	var wide := int(G.grid[0])
	var along := float(G.grid[2])
	var rows := maxi(1, int((long + 0.06) / along))
	var layer := wide * rows
	var n := ceili(float(G.n[lev - 1]) / parts)
	for i in n:
		var up := i / layer
		var k := i % layer
		var here := mini(layer, n - up * layer)               # how many stand in this layer
		var row := k / wide
		var used := ceili(float(here) / wide)
		var in_row := mini(wide, here - row * wide)
		var x := (k % wide - (in_row - 1) * 0.5) * float(G.grid[1])
		var z := mid - (row - (used - 1) * 0.5) * along * -1.0
		if in_row < wide:                                     # one alone stands a little off the middle
			x += rng.randf_range(-0.08, 0.08)
		var b := Basis(Vector3.UP, deg_to_rad(float(G.turn) + rng.randf_range(-1.0, 1.0) * float(G.lean)))
		var at := Transform3D(b, Vector3(x, float(B.floor) + up * float(G.grid[3]), z))
		for p in G.parts:
			var s = p.get("scale", 1.0)
			var sv := Vector3(float(s[0]), float(s[1]), float(s[2])) if s is Array else Vector3.ONE * float(s)
			var off: Array = p.get("across", [0, 0])
			out.append([p, at * Transform3D(Basis.from_scale(sv), Vector3(float(off[0]), float(p.get("up", 0.0)), float(off[1])))])
	return out


func clear() -> void:
	seen = {}
	for mm in _want:
		_want[mm].clear()


## O6: a cart with several goods: `mix` = their names, the most first. (What is longer than its stretch of the bed, long timber, is not mixed: then only the first is drawn.)
func add_mix(where: Transform3D, mix: Array, lev: int) -> void:
	var long := (float(cfg.bed.front) - float(cfg.bed.back)) / mix.size() + 0.2
	if mix.any(func(g): return float((cfg.goods.get(g, cfg.default) as Dictionary).get("grid", [1, 1.0, 0.1])[2]) > long):
		add(where, str(mix[0]), lev)
		return
	for i in mix.size():
		add(where, str(mix[i]), lev, i, mix.size())


## A cart standing at `where` carries this.
func add(where: Transform3D, good: String, lev: int, part := 0, parts := 1) -> void:
	if lev <= 0 or not bool(cfg.on):
		return
	seen[good] = int(seen.get(good, 0)) + 1
	var key := "%s %d %d %d" % [good, lev, part, parts]
	if not _plans.has(key):
		var P := []
		for q in plan(good, lev, part, parts):
			var k := str(q[0].get("prop")) + str(q[0].get("variant", "")) + str(q[0].get("mesh", "")) + str(q[0].get("colours", {}))
			if not _of.has(k):
				_of[k] = _made(q[0])
			for one in _of[k]:
				P.append([one.mm, (q[1] as Transform3D) * (one.sit as Transform3D)])
		_plans[key] = P
	for q in _plans[key]:
		if not _want.has(q[0]):
			_want[q[0]] = []
		_want[q[0]].append(where * (q[1] as Transform3D))


func done() -> void:
	for mm: MultiMesh in _want:
		var L: Array = _want[mm]
		if L.is_empty() and mm.visible_instance_count == 0:
			continue
		if mm.instance_count < L.size():
			mm.instance_count = L.size() + 8
		for i in L.size():
			mm.set_instance_transform(i, L[i])
		mm.visible_instance_count = L.size()
	for k in _of:
		for one in _of[k]:
			(one.mi as Node3D).visible = (one.mm as MultiMesh).visible_instance_count > 0


## The meshes of one prop part, painted as PropKit paints them.
func _made(p: Dictionary) -> Array:
	var out := []
	var cols := {}
	for slot in p.get("colours", {}):
		var c: Array = p.colours[slot]
		cols[slot] = Color(float(c[0]), float(c[1]), float(c[2]))
	if str(p.prop) == "open_sack":
		return [_drawn(open_sack(cols.get("Fill", Color(0.8, 0.6, 0.3))), Transform3D.IDENTITY)]
	var hold := Node3D.new()
	add_child(hold)
	PropKit.add(hold, str(p.prop), Vector3.ZERO, 0.0, str(p.get("variant", "")), cols)
	for mi: MeshInstance3D in hold.find_children("*", "MeshInstance3D", true, false):
		if mi.layers == SunReach.SHEET or p.has("mesh") and not str(mi.name).ends_with(str(p.mesh)):
			continue
		var mesh: Mesh = mi.mesh.duplicate()                   # (a MultiMesh takes its materials from the mesh; its reduced versions come along)
		for s in mesh.get_surface_count():
			mesh.surface_set_material(s, mi.get_active_material(s))
		out.append(_drawn(mesh, hold.global_transform.affine_inverse() * mi.global_transform))
	remove_child(hold)
	hold.free()
	return out


func _drawn(mesh: Mesh, sit: Transform3D) -> Dictionary:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	add_child(mi)
	return {"mm": mm, "mi": mi, "sit": sit}


## A sack standing open with its top rolled down, and what is in it heaped up: 0.46 m wide, 0.5 m high.
static func open_sack(fill: Color) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 1.6
	var mesh := ArrayMesh.new()
	var around := 28
	# [radius, height, v in the picture, how much it creases]
	var side := [[0.12, 0.0, 0.90, 0.0], [0.185, 0.012, 0.86, 0.3], [0.222, 0.06, 0.80, 0.7], [0.232, 0.15, 0.70, 1.0], [0.226, 0.25, 0.60, 1.0], [0.212, 0.33, 0.52, 1.0],
		[0.205, 0.365, 0.48, 0.8], [0.232, 0.362, 0.46, 0.9], [0.248, 0.385, 0.44, 0.9], [0.244, 0.415, 0.42, 0.9], [0.218, 0.430, 0.40, 0.8], [0.192, 0.418, 0.38, 0.6], [0.180, 0.38, 0.36, 0.5]]
	var heap := [[0.196, 0.385], [0.160, 0.418], [0.110, 0.446], [0.055, 0.462], [0.0, 0.468]]
	for part in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prof: Array = side if part == 0 else heap
		for r in prof.size():
			for a in around + 1:
				var t := TAU * float(a % around) / around
				var d := Vector3(cos(t), 0, sin(t))
				var R := float(prof[r][0])
				var y := float(prof[r][1])
				var dark := 1.0
				if part == 0:
					var crease := float(prof[r][3])
					var w := sin(t * 5.0 + noise.get_noise_2d(cos(t) * 1.5, sin(t) * 1.5) * 5.0) * 0.5 + noise.get_noise_3d(d.x * 1.4, y * 3.0, d.z * 1.4)
					R += crease * 0.013 * w
					y += crease * 0.012 * noise.get_noise_2d(d.x * 1.1 + 7.0, d.z * 1.1) * (1.0 if y > 0.3 else 0.0)
					dark = clampf(0.82 + 0.20 * w * crease, 0.55, 1.0) * lerpf(0.6, 1.0, smoothstep(0.0, 0.12, y)) * (0.55 if r in [6, 12] else 1.0)
				else:
					y += 0.02 * noise.get_noise_2d(d.x * R * 14.0, d.z * R * 14.0)
					dark = (0.62 if r == 0 else 0.86) + 0.35 * noise.get_noise_2d(d.x * R * 60.0, d.z * R * 60.0)
				st.set_color(Color(dark, dark, dark) if part == 0 else Color(fill.r * dark, fill.g * dark, fill.b * dark))
				var u := absf(fposmod(float(a) / around * 2.0, 2.0) - 1.0)
				st.set_uv(Vector2(lerpf(0.03, 0.47, u), float(prof[r][2])) if part == 0 else Vector2(d.x, d.z) * R * 4.0)
				st.add_vertex(d * R + Vector3(0, y, 0))
		for r in prof.size() - 1:
			for a in around:
				var i := r * (around + 1) + a
				var j := i + around + 1
				for q in [i, i + 1, j, i + 1, j + 1, j]:
					st.add_index(q)
		st.generate_normals()
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.92
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if part == 0:
			st.generate_tangents()
			m.resource_name = "SackOpen"
			m.albedo_texture = load("res://kit/props/resources/sack_pile_SackPlain_c.jpg")
			m.normal_enabled = true
			m.normal_texture = load("res://kit/props/resources/sack_pile_SackPlain_n.jpg")
			m.albedo_color = Color(1.2, 1.16, 1.1)
		else:
			m.resource_name = "Fill"
			var nt := NoiseTexture2D.new()                       # grains, up close
			nt.width = 128
			nt.height = 128
			nt.seamless = true
			var fn := FastNoiseLite.new()
			fn.noise_type = FastNoiseLite.TYPE_CELLULAR
			fn.frequency = 0.16
			nt.noise = fn
			nt.as_normal_map = true
			nt.bump_strength = 5.0
			m.normal_enabled = true
			m.normal_texture = nt
			m.uv1_scale = Vector3(1.6, 1.6, 1.6)
			st.generate_tangents()
		mesh = st.commit(mesh)
		mesh.surface_set_material(part, m)
	return mesh
