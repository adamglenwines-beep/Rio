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


# ------------------------------------------------------------------ what they are made of

static func mat(which: String) -> Material:
	if _mats.has(which):
		return _mats[which]
	Decor.ready()
	var L: Dictionary = Decor.cfg.light
	var G: Dictionary = Decor.cfg.glass
	var flame := Color(L.flame[0], L.flame[1], L.flame[2])
	var m := ShaderMaterial.new()
	var iron := G.has(which) and G[which] is Dictionary or which in ["Pole", "iron"]
	m.shader = load("res://shaders/decor_%s.gdshader" % ("iron" if iron else which))
	if iron:                                                  # (DECO2: a lamp, the post or the hook: one surface, one material of its own)
		m.set_shader_parameter("iron_c", load("res://kit/props/surfaces/iron_c.jpg"))
		m.set_shader_parameter("iron_n", load("res://kit/props/surfaces/iron_n.jpg"))
		var wood := which == "Pole"
		m.set_shader_parameter("other_c", load("res://kit/props/surfaces/wood_c.jpg" if wood else "res://kit/props/harbour_tex/QuayStone_color.jpg"))
		m.set_shader_parameter("other_n", load("res://kit/props/surfaces/wood_n.jpg" if wood else "res://kit/props/harbour_tex/QuayStone_normal.jpg"))
		m.set_shader_parameter("other_tint", Vector3(0.92, 0.88, 0.84) if wood else Vector3(0.80, 0.80, 0.74))
		m.set_shader_parameter("other_scale", Vector2(0.55, 1.0) if wood else Vector2(1, 1))
		m.set_shader_parameter("rust", float(G.rust))
		if G.has(which):
			var g: Dictionary = G[which]
			m.set_shader_parameter("mid", Vector3(g.at[0], g.at[1], g.at[2]))
			m.set_shader_parameter("pane", Vector3(g.low, g.high, g.tall))
			m.set_shader_parameter("flame", flame)
			m.set_shader_parameter("amber", Color(G.amber[0], G.amber[1], G.amber[2]))
			m.set_shader_parameter("strength", float(G.burn))
			_lamps_of.append(m)
	match which:
		"bulb", "glass":
			m.set_shader_parameter("flame", flame)
			m.set_shader_parameter("strength", float(L.bulb))
			_lamps_of.append(m)
		"glow":
			m.set_shader_parameter("flame", flame)
			m.set_shader_parameter("far", float(L.glow_far))
			_lamps_of.append(m)
		"pool":
			m.set_shader_parameter("flame", flame)
			m.set_shader_parameter("strength", float(L.pool_strength))
			_lamps_of.append(m)
		"flag":
			m.set_shader_parameter("weave", load("res://kit/props/textured/garments_tex_linen_weave.jpg"))
			m.set_shader_parameter("weave_n", load("res://kit/props/textured/garments_tex_linen_normal.jpg"))
			m.set_shader_parameter("dye", dyes())
	_mats[which] = m
	return m


static var _lamps_of: Array[ShaderMaterial] = []   # all that burns at night: told in one go how far the lamps are lit
static var _lit_now := 0.0

static func burn(how: float) -> void:
	_lit_now = how
	for m in _lamps_of:
		m.set_shader_parameter("lit", how)


## All colours of cloth and yarn, one after the other: a flag says by number which it has. The last is white yarn.
static func dyes() -> PackedVector3Array:
	var out := PackedVector3Array()
	for k: String in Decor.cfg.order:
		for c: Array in Decor.kind(k).get("cloth", []):
			var q := Color(c[0], c[1], c[2]).srgb_to_linear()
			out.append(Vector3(q.r, q.g, q.b))
	assert(out.size() < 32, "decor_flag.gdshader: more colours than it has room for")
	out.resize(32)
	var w := Color(0.86, 0.82, 0.72).srgb_to_linear()
	out[31] = Vector3(w.r, w.g, w.b)
	return out


## Where a kind's own colours begin in that list.
static func dye_of(kind: String) -> int:
	var n := 0
	for k: String in Decor.cfg.order:
		if k == kind:
			return n
		n += (Decor.kind(k).get("cloth", []) as Array).size()
	return 0


## DECO2: a model of the decorations' own (tools/kit/props/decor.py), as Godot took it in, with its simpler copies for far away.
static var _own := {}
static func own(which: String) -> Mesh:
	if _own.is_empty():
		var root: Node = (load("res://kit/props/decor/decor.glb") as PackedScene).instantiate()
		for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
			_own[str(mi.name)] = mi.mesh
		root.free()
		for k: String in _own:
			(_own[k] as Mesh).surface_set_material(0, mat({"BulbIn": "bulb", "BulbGlass": "glass", "Flag": "flag", "FlagLace": "flag", "TiePole": "rope", "TiePost": "rope", "TieHook": "rope", "WirePole": "rope", "WirePost": "rope"}.get(k, k)))
	return _own[which]


## The parts of a kind that stands or hangs by itself.
static func parts(k: String) -> Array:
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
	elif K.has("piece"):
		out.append({"mesh": own(str(K.piece)), "at": Transform3D.IDENTITY})
	elif K.has("model"):
		var root := Node3D.new()
		var n := PropKit.add(root, str(K.model), Vector3.ZERO, 0.0, str(K.get("var", "")))
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if (K.get("without", []) as Array).has(str(mi.name)):
				continue
			var m: Mesh = mi.mesh.duplicate()
			for i in m.get_surface_count():
				if mi.get_surface_override_material(i) != null:
					m.surface_set_material(i, mi.get_surface_override_material(i))
			out.append({"mesh": m, "at": mi.transform, "layers": mi.layers, "cast": mi.cast_shadow, "plant": str(K.model) == "pot_tree"})
		root.free()
	_parts[k] = out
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


## A piece of washing, its top on the line: a flat cloth, a little bent, with two pegs; the flags' own cloth and wind (decor_flag.gdshader says what the colours and UVs mean).
static func linen(which: String) -> Mesh:
	var size: Array = Decor.kind("washing").hang[which]
	var w := float(size[0]) * 0.5
	var h := float(size[1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var patches := [[Vector2(-w, 0), Vector2(w, 0), Vector2(-w * 0.98, -h), Vector2(w * 0.98, -h)]]          # each: left and right above, left and right below
	var peg := w * 0.8
	var shirt := which == "linen_shirt"
	if shirt:
		var t := w * 0.60
		patches = [[Vector2(-t, 0), Vector2(t, 0), Vector2(-t * 1.06, -h), Vector2(t * 1.06, -h)]]
		for s in [-1.0, 1.0]:
			patches.append([Vector2(t * s, 0), Vector2(w * s, -h * 0.50), Vector2(t * s, -h * 0.30), Vector2(w * 0.74 * s, -h * 0.60)])
		peg = t * 0.8
	for P: Array in patches:
		var nx := 10
		var ny := 7
		var wide := (P[0] as Vector2).distance_to(P[1])
		var tall := (P[0] as Vector2).distance_to(P[2])
		var put := func(i: int, j: int) -> void:
			var u := 0.0 if i == 0 else 1.0 if i == nx else lerpf(0.03 / wide, 1.0 - 0.03 / wide, float(i - 1) / (nx - 2))      # (a narrow strip along the edges, for the hem)
			var v := 1.0 if j == ny else (1.0 - 0.03 / tall) * j / (ny - 1)
			var p := (P[0] as Vector2).lerp(P[1], u).lerp((P[2] as Vector2).lerp(P[3], u), v)
			var body: bool = is_same(P, patches[0])
			if shirt and body:                                     # the neck
				p.y -= 0.075 * maxf(0.0, 1.0 - pow(p.x / 0.10, 2.0)) * (1.0 - v)
			elif body:                                             # between its pegs the edge hangs a little
				p.y -= 0.018 * maxf(0.0, 1.0 - pow(p.x / peg, 2.0)) * (1.0 - v)
			var down := clampf(-p.y / h, 0.0, 1.0)
			var fold := sin(p.x * 15.0 + h * 9.0) * 0.6 + sin(p.x * 31.0 + down * 2.0) * 0.25
			st.set_color(Color(0.0, 0.0, 0.95 + 0.05 * fold, 0.5 * down))
			st.set_uv(p)
			st.set_uv2(Vector2(minf(minf(u, 1.0 - u) * wide, (1.0 - v) * tall), down))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(p.x, p.y, fold * 0.022 * (0.25 + 0.75 * down)))
		for i in nx:
			for j in ny:
				for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					put.call(i + (q.x if P[1].x > P[0].x else 1 - q.x), j + q.y)
	for x: float in [-peg, peg]:
		for ax in 3:
			for side: float in [-1.0, 1.0]:
				var half := Vector3(0.008, 0.032, 0.013)
				var n := Vector3.ZERO
				n[ax] = side
				var a := Vector3.ZERO
				a[(ax + 1) % 3] = half[(ax + 1) % 3]
				var b := Vector3.ZERO
				b[(ax + 2) % 3] = half[(ax + 2) % 3] * side
				var o := Vector3(x, -0.012, 0) + n * half[ax]
				for q: Vector3 in [o - a - b, o + a + b, o + a - b, o - a - b, o - a + b, o + a + b]:
					st.set_color(Color(1.0, 1.0, 0.62, 0.0))
					st.set_uv(Vector2(q.x + q.z, q.y))
					st.set_uv2(Vector2.ONE)
					st.set_smooth_group(-1)
					st.add_vertex(q)
	st.generate_normals()
	st.generate_tangents()
	st.index()
	var made := st.commit()
	made.surface_set_material(0, mat("flag"))
	return made


## Small things: the hook in the wall, a square for the shine; flags, bulbs and the wooden post are models.
static func small(which: String) -> Mesh:
	if OWN.has(which):
		return own(OWN[which])
	if _parts.has("small " + which):
		return _parts["small " + which]
	if which.begins_with("linen_"):
		_parts["small " + which] = linen(which)
		return _parts["small " + which]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made: Mesh
	match which:
		"hook":                                                  # +Z out of the wall
			var c := Color(0.9, 0.5, 0.0, 0.0)
			_block(st, Vector3(0, 0, 0.006), Vector3(0.05, 0.05, 0.012), c)
			_block(st, Vector3(0, 0.0, 0.045), Vector3(0.014, 0.014, 0.08), c)
			_block(st, Vector3(0, 0.02, 0.082), Vector3(0.014, 0.05, 0.014), c)
			st.generate_normals()
			st.generate_tangents()
			made = st.commit()
			made.surface_set_material(0, mat("iron"))
		"square":
			for u: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				st.set_uv(u)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(u.x - 0.5, 0.0, u.y - 0.5))
			made = st.commit()
			made.surface_set_material(0, mat("glow"))
	_parts["small " + which] = made
	return made


const OWN := {"flag": "Flag", "flaglace": "FlagLace", "bulb": "BulbIn", "bulbglass": "BulbGlass", "pole": "Pole", "TiePole": "TiePole", "TiePost": "TiePost", "TieHook": "TieHook", "WirePole": "WirePole", "WirePost": "WirePost"}


## DECO2: when the tool is opened, every kind is fetched and shown to the card once, deep under the ground, one each picture: so the first of a kind does not stop the game when it is put.
var _to_fetch := []
var _fetched := Node3D.new()

func get_ready() -> void:
	if _fetched.get_parent() == null and not _fetched.is_queued_for_deletion():
		add_child(_fetched)
		_to_fetch = (Decor.cfg.order as Array) + ["flag", "flaglace", "bulb", "bulbglass", "pole", "hook", "linen_sheet", "linen_shirt", "linen_towel", "TiePole", "TieHook", "rope", "pool", "glow"]


func _fetch_one() -> void:
	var what := str(_to_fetch.pop_front())
	if what == "end":
		_fetched.visible = false
		return
	var cam := get_viewport().get_camera_3d()
	_fetched.position = (cam.global_position if cam != null else Vector3.ZERO) + Vector3(0, -400, 0)
	if what in ["rope", "pool"]:
		mat(what)
	elif str(Decor.kind(what).get("how", "")) != "line":
		_many(what + "|0|0", [[Transform3D.IDENTITY, Color.WHITE, Color(0, 0, 0, 0)]], _fetched)
	if _to_fetch.is_empty():
		_to_fetch = ["end"]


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
	var stuff := rope_colour(K)
	ropes.append([a, b, lights, stuff])
	for e in [m.a, m.b]:
		if e.on == "pole":
			put.call("pole|0", e.p, Transform3D(Basis(Vector3.UP, _chance(e.p) * TAU), Vector3(e.p.x, f.walk_y(Vector2(e.p.x, e.p.z)) if f != null else e.p.y - float(Decor.cfg.line.pole.high), e.p.z)))
		elif e.on == "wall":
			var o: Vector2 = e.o
			put.call("hook|0", e.p, Transform3D(Basis(Vector3.UP, atan2(o.x, o.y)), e.p))
		var tied := ("Wire" if lights else "Tie") + str({"pole": "Pole", "post": "Post"}.get(str(e.on), "Hook"))      # (how it is made fast: wound round, a knot, two loose ends)
		if tied != "WireHook":
			var p := a if is_same(e, m.a) else b
			var to := ((b - a) if is_same(e, m.a) else (a - b)) * Vector3(1, 0, 1)
			if to.length() > 0.01:
				to = to.normalized()
				put.call(tied + "|0", p, Transform3D(Basis(to, Vector3.UP, to.cross(Vector3.UP)), p), stuff)
	var i := 0
	var S := Decor.hung(a, b, K, int(m.id)) if K.has("hang") else Decor.along(a, b, float(K.every))
	var mid := (a + b) * 0.5
	for q in S:
		var way: Vector3 = q[1]
		var c := _chance([m.id, i])
		if lights:
			var up := Basis(Vector3.UP, c * TAU).rotated(Vector3(way.x, 0, way.z).normalized(), (c - 0.5) * 0.3)
			for part in ["bulb|0", "bulbglass|0"]:
				put.call(part, mid, Transform3D(up, (q[0] as Vector3) - Vector3(0, 0.012, 0)), Color.WHITE, Color(0, c, 0, 0))
			glows.append([(q[0] as Vector3) - Vector3(0, 0.12, 0), float(L.bulb_glow), float(L.bulb_glow_strength), c])
		elif K.has("hang"):                                       # (straight down from the line, however it runs; its upper edge along it)
			var out := way.cross(Vector3.UP).normalized() * (1.0 if c < 0.5 else -1.0)
			var from := dye_of(m.k)
			var which := from + (int(_chance([m.id, i, "dye"]) * 97.0) + int(m.get("look", 0))) % (K.cloth as Array).size()
			put.call(str(q[2]) + "|0", mid, Transform3D(Basis(way * (1.0 if c < 0.5 else -1.0), Vector3.UP, out), q[0]), Color.WHITE, Color(c, _chance([m.id, i, "b"]), which, 31))
		else:
			var side := Vector3(way.x, 0, way.z).normalized()
			var lean := (_chance([m.id, i, "lean"]) - 0.5) * 0.35
			var B := Basis(way, way.cross(Vector3.UP).normalized().cross(way) * 1.0, way.cross(Vector3.UP).normalized()).rotated(side, lean)
			var which := (i + int(m.get("look", 0))) % (K.cloth as Array).size()
			var from := dye_of(m.k)
			var tuft := int(K.tassel[which])
			put.call(str(K.flag).to_lower() + "|0", mid, Transform3D(B.scaled_local(Vector3.ONE * float(K.size) * (0.94 + 0.12 * c)), q[0]), Color.WHITE, Color(c, _chance([m.id, i, "b"]), from + which, from + tuft if tuft >= 0 else 31))
		i += 1
	if lights:
		var n := maxi(1, roundi(a.distance_to(b) / 4.5))
		var cu := Decor.curve(a, b, n * 2)
		for j in n:
			flames.append([cu[j * 2 + 1] - Vector3(0, 0.15, 0), float(K.light)])


## The colour of a line (linear light); a = 1: laid rope, 0: smooth wire.
static func rope_colour(K: Dictionary) -> Color:
	var r: Array = K.get("rope", [0.10, 0.09, 0.08])
	var c := Color(r[0], r[1], r[2]).srgb_to_linear()
	c.a = 1.0 if K.has("rope") else 0.0
	return c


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

var _of := {}                                # what each piece adds, by its number: [the piece's hash, "what|look|cell" -> its places there, its flames, a number of its own]
var _stamp := 0

func _one(m: Dictionary) -> Array:
	var G := {}
	var ropes := []
	var flames := []
	var glows := []
	_gather(m, G, ropes, flames, glows)
	# DECO2: the ropes, the pools of light and the shines of one part of the town are one mesh each as well: a new piece makes only those near it anew
	for r in ropes:
		_into(G, "rope|0", ((r[0] as Vector3) + r[1]) * 0.5, r)
	for q in flames:
		_into(G, "pool|0", q[0], q)
	for g in glows:
		_into(G, "glow|0", g[0], [Transform3D(Basis.IDENTITY, g[0]), Color.WHITE, Color(g[2], g[3], g[1], 0)])
	_stamp += 1
	return [hash(m), G, flames, _stamp]


## The ground under this piece, or what is round it, may be another now: its places and its pools of light are worked out again. (Shown with the next draw.)
func again(m: Dictionary) -> void:
	_of[m.id] = _one(m)
	for q in _of[m.id][2]:
		_pool_of[_pool_key(q)] = _pool(q)


func draw(afresh := false) -> void:
	if _seen == Decor.version and not afresh:
		return
	_seen = Decor.version
	lamps = []
	var of := {}
	var as_ := {}                                             # "what|look|cell" -> which pieces have something there (their own numbers)
	for m in Decor.made:
		var one: Array = _of.get(m.id, [])
		if one.is_empty() or int(one[0]) != hash(m):
			one = _one(m)
		of[m.id] = one
		for key in one[1]:
			if as_.has(key):
				(as_[key] as Array).append(one[3])
			else:
				as_[key] = [one[3]]
		lamps.append_array(one[2])
	_of = of
	for key in _groups.keys():
		if not as_.has(key):
			for n in _groups[key][0]:
				(n as Node).queue_free()
			_groups.erase(key)
	var anew := {}
	for key: String in as_:
		if not _groups.has(key) or _groups[key][1] != as_[key]:
			anew[key] = []
	if not anew.is_empty():
		for m in Decor.made:
			var G: Dictionary = of[m.id][1]
			for key in G:
				if anew.has(key):
					(anew[key] as Array).append_array(G[key])
	for key: String in anew:
		for n in _groups.get(key, [[]])[0]:
			(n as Node).queue_free()
		var mesh := key.begins_with("rope|") or key.begins_with("pool|")
		_groups[key] = [_one_mesh(key.get_slice("|", 0), anew[key]) if mesh else _many(key, anew[key]), as_[key]]
	if _pool_of.size() > 2 * lamps.size() + 50:
		_pool_of = {}
	_held = {}
	_t = 0.0


static func _into(G: Dictionary, what: String, mid: Vector3, q: Variant) -> void:
	var cell := float(Decor.cfg.draw.cell_line)
	var key := "%s|%d|%d" % [what, floori(mid.x / cell), floori(mid.z / cell)]
	if not G.has(key):
		G[key] = []
	G[key].append(q)


func _one_mesh(what: String, list: Array) -> Array:
	var n := MeshInstance3D.new()
	n.name = what
	n.mesh = rope_mesh(list) if what == "rope" else _pool_mesh(list)
	n.material_override = mat(what)
	if what == "pool":
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = _now() > 0.01
	add_child(n)
	return [n]


## The nodes of one group.
func _many(key: String, list: Array, under: Node3D = self) -> Array:
	var what := key.get_slice("|", 0)
	var look := int(key.get_slice("|", 1))
	var K := Decor.kind(what)
	var R: Dictionary = Decor.cfg.draw.range
	var P: Array = parts(what) if not K.is_empty() else [{"mesh": small("square" if what == "glow" else what), "at": Transform3D.IDENTITY}]
	var out := []
	var mid := Vector3.ZERO
	for q in list:
		mid += (q[0] as Transform3D).origin / list.size()
	for p in P:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = what in ["flag", "flaglace", "bulb", "bulbglass", "glow"] or what.begins_with("linen_")
		mm.use_colors = p.has("tree") or what.begins_with("Tie") or what.begins_with("Wire") or mm.use_custom_data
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
		elif K.has("model"):
			n.visibility_range_end = float(R.pot)
		elif what in ["flag", "flaglace", "hook", "bulbglass"]:
			n.visibility_range_end = float(R[what.trim_suffix("lace")])
		elif what.begins_with("linen_"):
			n.visibility_range_end = float(R.flag)
		elif what in ["lamp_post", "lamp_arm", "pole"]:
			n.visibility_range_end = float(R.post)
		elif what.begins_with("Tie") or what.begins_with("Wire"):
			n.visibility_range_end = float(R.tie)
		if what in ["bulb", "bulbglass", "glow", "hook"] or what.begins_with("Wire") or str(K.get("how", "")) == "wall":
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if what == "glow":
			n.visible = _now() > 0.01
			n.extra_cull_margin = 2.0
		under.add_child(n)
		out.append(n)
	return out


## The ropes and wires, all in one mesh: hemp for flags, a thin dark wire for lights.
static func rope_mesh(ropes: Array) -> ArrayMesh:
	if ropes.is_empty():
		return null
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	A[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	A[Mesh.ARRAY_COLOR] = PackedColorArray()
	A[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	A[Mesh.ARRAY_INDEX] = PackedInt32Array()
	for R in ropes:
		var lights: bool = R[2]
		var c: Color = R[3]
		var w := 0.0055 if lights else 0.0085
		var long := (R[0] as Vector3).distance_to(R[1])
		_tube(A, Decor.curve(R[0], R[1], maxi(6, ceili(long / 0.3))), w, 4 if lights else 5, c)
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	return out


## A round line through these points.
static func _tube(A: Array, pts: PackedVector3Array, w: float, n: int, c: Color) -> void:
	var gone := 0.0
	for i in pts.size():
		var way := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var x := way.cross(Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT).normalized()
		var y := x.cross(way)
		var o := (A[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if i > 0:
			gone += pts[i].distance_to(pts[i - 1])
		for k in n + 1:
			var a := TAU * k / n
			var u := x * cos(a) + y * sin(a)
			A[Mesh.ARRAY_VERTEX].append(pts[i] + u * w)
			A[Mesh.ARRAY_NORMAL].append(u)
			A[Mesh.ARRAY_COLOR].append(c)
			A[Mesh.ARRAY_TEX_UV].append(Vector2(float(k) / n, gone))
		if i > 0:
			for k in n:
				var q := o - n - 1 + k
				A[Mesh.ARRAY_INDEX].append_array([q, q + n + 1, q + n + 2, q, q + n + 2, q + 1])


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


## The soft pools on the ground under these lamps, in one mesh.
func _pool_mesh(list: Array) -> ArrayMesh:
	var V := PackedVector3Array()
	var C := PackedColorArray()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	for q in list:
		var key := _pool_key(q)
		var pts: PackedVector3Array = _pool_of.get(key, PackedVector3Array())
		if pts.is_empty():
			pts = _pool(q)
			_pool_of[key] = pts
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
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = V
	A[Mesh.ARRAY_COLOR] = C
	A[Mesh.ARRAY_TEX_UV] = U
	A[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	return m


func _now() -> float:
	return DoorLamps.lit


func _process(delta: float) -> void:
	if f != null and not _to_fetch.is_empty():
		_fetch_one()
	if f == null or Decor.made.is_empty() and ghost.get_child_count() == 0:
		return
	f.decor().look_again(float(Decor.cfg.draw.again_ms))
	(mat("flag") as ShaderMaterial).set_shader_parameter("now", Sea.now())
	var lit := _now()
	if lit != _lit:
		_lit = lit
		burn(lit)
		for key: String in _groups:
			if key.begins_with("glow") or key.begins_with("pool"):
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
	for key in _groups:
		for n in _groups[key][0]:
			(n as Node).queue_free()
	_groups = {}
	_stamp = 0
	draw(true)
