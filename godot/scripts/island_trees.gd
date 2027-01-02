class_name IslandTrees
extends Node3D
## The trees of the islands (v1.230, drawing only; no rule reads them): olives on the olive
## terraces, pines with a few carobs and cypresses in the marked woods, and single trees on the
## open slopes. Every spot is worked out once; after each change to the town the trees that would
## stand on a lane, a house, a yard or a placed building are left out (rehide), and they come back
## if it is taken away. Numbers: data/trees.json. Models: tools/kit/props/TREES.md.

static var on := true                  # the panel's button; kept while the scene is reloaded
static var new_pine := true            # TREE1: the stone pine with Adam's needles (Test tools, "Stone pines"); false: the one of v1.230
static var _meshes := {}               # kind -> {trunk, leaves, far}
static var _cfg := {}

const MARGIN := 4.0
const LEAVES_BIAS := 128.0             # lod_bias of the leaves

var cover: GroundCover
var field: PlotField
var count := 0                         # trees worked out
var shown := 0                         # trees standing after the last rehide
var by_kind := {}
var holders := {}                      # island name -> Node3D (hidden while the island is uncharted)
var _batches := []                     # {mms, at, xf, size}
var btn: Button
var pine_btn: Button


static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/trees.json"))
	return _cfg


static func _lemon_leaves(m: BaseMaterial3D, cut: float) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = load("res://kit/props/trees_lemon2/lemon_leaves.gdshader")
	out.set_shader_parameter("tex", m.albedo_texture)
	out.set_shader_parameter("cut", cut)
	return out


## LEAF1 (28 Dec 2026): leaf cards that are stored once (tools/kit/props/leaf_once.py) and drawn from both sides. The simpler copies that Godot made when it read the
## file threw whole cards away, so from high up the trees went bare: they are left behind here. The far leaves get one of our own instead, for very far off: every other
## card, and each of them larger, so that the crown covers as much as before.
static func _cards(from: Mesh, far: bool, kind: String) -> ArrayMesh:
	var A := from.surface_get_arrays(0)
	A[Mesh.ARRAY_TANGENT] = null
	var was := from.surface_get_material(0) as BaseMaterial3D
	var T: Dictionary = cfg().thin
	var copies := {}
	if far and not kind in T.whole:
		copies[float(T.copy) / LEAVES_BIAS] = _thinned(A, float(T.bigger))
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], copies)
	m.resource_name = from.resource_name
	var mat := ShaderMaterial.new()
	mat.shader = load("res://kit/props/trees/leaf_cards.gdshader")
	mat.set_shader_parameter("tex", was.albedo_texture)
	mat.set_shader_parameter("cut", 0.22 if far else was.alpha_scissor_threshold)     # (far: small on screen the cut-out leaves thin out to nothing: keep more of each)
	m.surface_set_material(0, mat)
	return m


## Every other card, `bigger` times as large about its own middle. Their corners are added to the lists in A; what comes back are the triangles.
static func _thinned(A: Array, bigger: float) -> PackedInt32Array:
	var P: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	var first := {}                                            # place -> the first corner there (the two halves of a card may have corners of their own)
	var up := PackedInt32Array()
	up.resize(P.size())
	for i in P.size():
		up[i] = first.get_or_add(P[i], i)
	var top := func(i: int) -> int:
		while up[i] != i:
			i = up[i]
		return i
	for k in range(0, I.size(), 3):
		var a: int = top.call(I[k])
		up[top.call(I[k + 1])] = a
		up[top.call(I[k + 2])] = top.call(a)
	var cards := {}                                            # card -> its places in I
	for k in I.size():
		cards.get_or_add(top.call(I[k]), PackedInt32Array()).append(k)
	var order := []
	for c in cards:
		var mid := Vector3.ZERO
		for k in cards[c]:
			mid += P[I[k]]
		mid /= cards[c].size()
		order.append([roundf(mid.y), atan2(mid.z, mid.x), mid, cards[c]])
	order.sort()                                               # round the crown, layer by layer, so that no side goes bare
	var N: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
	var U: PackedVector2Array = A[Mesh.ARRAY_TEX_UV]
	var C: PackedColorArray = A[Mesh.ARRAY_COLOR]
	var out := PackedInt32Array()
	for c in range(0, order.size(), 2):
		for k: int in order[c][3]:
			out.append(P.size())
			P.append(order[c][2] + (P[I[k]] - order[c][2]) * bigger)
			N.append(N[I[k]])
			U.append(U[I[k]])
			C.append(C[I[k]])
	A[Mesh.ARRAY_VERTEX] = P
	A[Mesh.ARRAY_NORMAL] = N
	A[Mesh.ARRAY_TEX_UV] = U
	A[Mesh.ARRAY_COLOR] = C
	return out


## TREE1 (28 Dec 2026): the needles of the stone pine, cut out of Adam's own sheet of sprigs. The trunk is the old one. There are three crowns, but only one mesh: the shader
## puts the 67 clumps where the crown of this tree has them (data/pine_crowns.json), so that a wood costs no more draw calls than before.
static func _pine() -> Dictionary:
	var F: Dictionary = cfg().pine
	var C: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/pine_crowns.json"))
	var home := PackedVector4Array()
	var place := PackedVector4Array()
	var more := PackedVector4Array()
	for h in C.home:
		home.append(Vector4(h[0], h[1], h[2], 0))
	for crown in C.crowns:
		for q in crown:
			place.append(Vector4(q[0], q[1], q[2], q[3]))
			more.append(Vector4(q[4], q[5], q[6], 0))
	var root: Node = (load("res://kit/props/trees_pine2/pine2.glb") as PackedScene).instantiate()
	var out := {"trunk": _part("stone_pine", "trunk")}
	for part in [["Leaves", "leaves"], ["LeavesFar", "far"]]:
		var m: ArrayMesh = (root.find_child(part[0], true, false) as MeshInstance3D).mesh.duplicate()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://kit/props/trees_pine2/pine_needles.gdshader")
		mat.set_shader_parameter("tex", load("res://kit/props/trees_pine2/pine_needles.png"))
		mat.set_shader_parameter("home", home)
		mat.set_shader_parameter("place", place)
		mat.set_shader_parameter("more", more)
		mat.set_shader_parameter("cut", float(F.cut_far if part[1] == "far" else F.cut))
		mat.set_shader_parameter("bright", float(F.bright))
		mat.set_shader_parameter("tone", Vector3(F.tone[0], F.tone[1], F.tone[2]))
		mat.set_shader_parameter("through", Vector3(F.through[0], F.through[1], F.through[2]))
		m.surface_set_material(0, mat)
		m.custom_aabb = m.get_aabb().grow(float(F.room))     # (a clump may stand a little outside the place it has in the model)
		out[part[1]] = m
	root.free()
	return out


static func _part(kind: String, part: String) -> Mesh:
	var was := new_pine
	new_pine = false
	var m: Mesh = meshes(kind)[part]
	new_pine = was
	return m


## The switch: the same trees in the same places with the other needles.
func set_pine(to: bool) -> void:
	new_pine = to
	var M := meshes("stone_pine")
	for b in _all():
		if b.kind == "stone_pine":
			for i in 3:
				(b.mms[i] as MultiMesh).mesh = M[["trunk", "leaves", "far"][i]]


static func meshes(kind: String) -> Dictionary:
	if kind == "stone_pine" and new_pine:
		if not _meshes.has("stone_pine new"):
			_meshes["stone_pine new"] = _pine()
		return _meshes["stone_pine new"]
	if not _meshes.has(kind):
		var file := str(cfg().get("files", {}).get(kind, "kit/props/trees/%s.gltf" % kind))   # T2: the new trees have their own folder
		var root: Node = (load("res://" + file) as PackedScene).instantiate()
		var out := {}
		for part in [["Trunk", "trunk"], ["Leaves", "leaves"], ["LeavesFar", "far"]]:
			var m: Mesh = (root.find_child(part[0], true, false) as MeshInstance3D).mesh
			if kind == "lemon" and part[0] != "Trunk":            # T1 (v1.332): its leaf cards are stored once and drawn from both sides by their own shader
				m = m.duplicate()
				m.surface_set_material(0, _lemon_leaves(m.surface_get_material(0) as BaseMaterial3D, 0.45 if part[1] == "leaves" else 0.3))
				out[part[1]] = m
				continue
			if part[0] != "Trunk" and (m.surface_get_material(0) as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_DISABLED:
				out[part[1]] = _cards(m, part[1] == "far", kind)  # LEAF1: these are stored once, too
				continue
			(m.surface_get_material(0) as BaseMaterial3D).vertex_color_use_as_albedo = true     # the baked shading
			if part[0] != "Trunk":
				(m.surface_get_material(0) as BaseMaterial3D).metallic_specular = 0.0     # no shine: lit from behind the camera, the leaves went white
				(m.surface_get_material(0) as BaseMaterial3D).roughness = 1.0
				(m.surface_get_material(0) as BaseMaterial3D).backlight_enabled = true   # a little sun comes through
				(m.surface_get_material(0) as BaseMaterial3D).backlight = Color(0.16, 0.19, 0.08)
			if part[1] == "far":                                  # small on screen the cut-out leaves thin out to nothing: keep more of each
				m = m.duplicate()
				var fm := (m.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
				fm.alpha_scissor_threshold = 0.22
				m.surface_set_material(0, fm)
			out[part[1]] = m
		root.free()
		_meshes[kind] = out
	return _meshes[kind]


func build() -> void:
	var t0 := Time.get_ticks_msec()
	var C := cfg()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(C.seed)
	var list := []                                            # [kind, spot, size, turn, shade]
	for r in Island.resources("olives"):
		_fill(list, rng, r, C.olives, {"olive": 1.0})
	for r in Island.resources("woods"):
		_fill(list, rng, r, C.woods, C.woods.mix)
	_wild(list, rng)
	var rng2 := RandomNumberGenerator.new()               # their own stream, so the five stand exactly where they did
	rng2.seed = int(C.seed) + 7
	for r in Island.resources("lemons"):
		_fill(list, rng2, r, C.lemons, {"lemon": 1.0})
	_oleanders(list, rng2)
	_batches = _add(list)
	planted()
	count = list.size()
	visible = on
	rehide()
	print("Trees: %d (%s) in %d groups, %d ms" % [count, by_kind, _batches.size(), Time.get_ticks_msec() - t0])


var _palms_done := false


## T2: the palms go by piazzas and docks, which are only there once the town is: added the first time the trees are
## checked against a town that has them.
func _late_palms() -> void:
	if _palms_done or field == null or field.services.is_empty() or field.plots.fronts.is_empty():
		return
	_palms_done = true
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg().seed) + 11
	var list := []
	_palms(list, rng)
	if list.is_empty():
		return
	_palms_from = _batches.size()
	_batches.append_array(_add(list))
	count += list.size()
	print("Trees: %d date palms by the piazzas and docks" % list.size())


var _palms_from := -1                  # the palms are the batches from here on (-1: none yet)

## A3 (v1.342): a new game: the palms by the old town's piazzas and docks go; the new town gets its own.
func new_town() -> void:
	_palms_done = false
	if _palms_from < 0:
		return
	for b in _batches.slice(_palms_from):
		count -= b.at.size()
		for n in b.nodes:
			(n as Node).queue_free()
	_batches.resize(_palms_from)
	_palms_from = -1
	by_kind.erase("palm")


# ---- K7, step 3 (26 Dec 2026): the lemon and olive trees on the terraces the player planted. Where they stand is Terraces.rows. They are drawn in
# batches of their own, one for each kind and square of ground, shared by all his terraces there.

var _own := {}                         # wall -> {mark, list, keys}
var _fresh := []                       # K7: nodes just made: near or far is chosen without a margin first (_process)
var _new_for := 0                      # frames until they get it
var _own_batches := {}                 # [island, kind, square] -> batch, as in _batches

## The terraces may have changed: trees come, go or are other ones now.
func planted() -> void:
	var dirty := {}
	var there := {}
	for w in Terraces.walls:
		if not Terraces.crop_of(str(w.crop)).has("tree"):
			continue
		there[w.id] = true
		var mark := hash([w.isle, w.K, w.line, w.built, w.crop, Terraces.high_of(w), Terraces.look_of(w)])
		var rows := Terraces.rows(w)
		if _own.has(w.id) and _own[w.id].mark == mark and is_same(_own[w.id].rows, rows):
			continue
		if _own.has(w.id):
			dirty.merge(_own[w.id].keys)
		var kind := str(Terraces.crop_of(str(w.crop)).tree)
		var list := []
		var keys := {}
		for t in rows:
			var one := [kind, t.at, float(t.size) * Terraces.size_at(w, t.at), float(t.turn) * TAU, 1.0 - float(t.shade) * float(cfg().shade_vary), t]
			list.append(one)
			keys[_key(one)] = true
		_own[w.id] = {"mark": mark, "rows": rows, "list": list, "keys": keys}
		dirty.merge(keys)
	for F in FlatFields.list:                                  # DEMO-TERR3: and the trees of his flat fields (their key: "f" and the field's number)
		if not Terraces.crop_of(str(F.crop)).has("tree"):
			continue
		var fid := "f%d" % int(F.id)
		there[fid] = true
		var grow := FlatFields.size_of(F)
		var fmark := hash([F.isle, F.at, F.crop, grow])
		if _own.has(fid) and _own[fid].mark == fmark:
			continue
		if _own.has(fid):
			dirty.merge(_own[fid].keys)
		var fkind := str(Terraces.crop_of(str(F.crop)).tree)
		var flist := []
		var fkeys := {}
		for t in FlatFields.rows(F):
			var one := [fkind, t.at, float(t.size) * grow, float(t.turn) * TAU, 1.0 - float(t.shade) * float(cfg().shade_vary), t]
			flist.append(one)
			fkeys[_key(one)] = true
		_own[fid] = {"mark": fmark, "rows": [], "list": flist, "keys": fkeys}
		dirty.merge(fkeys)
	for id in _own.keys():
		if not there.has(id):
			dirty.merge(_own[id].keys)
			_own.erase(id)
	for key in dirty:
		if _own_batches.has(key):
			for n in _own_batches[key].nodes:
				(n as Node3D).visible = false
				(n as Node).queue_free()
			_own_batches.erase(key)
		var trees := []
		for id in _own:
			if _own[id].keys.has(key):
				trees.append_array((_own[id].list as Array).filter(func(t): return _key(t) == key))
		if trees.is_empty():
			continue
		var b := _batch(key, trees)
		b["own"] = trees.map(func(t): return t[5])
		_own_batches[key] = b
		for i in b.at.size():
			_place(b, i)


func _all() -> Array:
	return _batches + _own_batches.values()


func _key(t: Array) -> Array:
	var g := float(cfg().group)
	return [maxi(Island.which_at(t[1]), 0), t[0], int(floor(t[1].x / g)), int(floor(t[1].y / g))]


## Group trees into batches and make their MultiMeshes.
func _add(list: Array) -> Array:
	var groups := {}
	for t in list:
		var key := _key(t)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(t)
		by_kind[t[0]] = int(by_kind.get(t[0], 0)) + 1
	return groups.keys().map(func(key): return _batch(key, groups[key]))


## K7: a tree changes from its near to its far picture a little later than it changes back (4 m), so that it does not flicker. But Godot shows neither to trees
## that are made while the camera is just inside those 4 m: they stood without leaves until the camera moved. So they get the margin a few frames later.
func _process(_dt: float) -> void:
	if get_viewport().disable_3d:                             # (nothing is drawn, so nothing is chosen yet: the menu, the checks)
		return
	_new_for -= 1
	if _new_for > 0:
		return
	for mi in _fresh:
		if is_instance_valid(mi):
			if mi.visibility_range_begin > 0.0:
				mi.visibility_range_begin_margin = MARGIN
			else:
				mi.visibility_range_end_margin = MARGIN
	_fresh = []
	set_process(false)


func _batch(key: Array, trees: Array) -> Dictionary:
	_new_for = 4
	set_process(true)
	var C := cfg()
	var g := float(C.group)
	var near := float(C.near_web) if OS.has_feature("web") else float(C.near)
	var nm := str(Island.isles[key[0]].name)
	if not holders.has(nm):
		holders[nm] = Node3D.new()
		holders[nm].name = "Trees_" + nm
		add_child(holders[nm])
	var mid := Vector3((key[2] + 0.5) * g, 0, (key[3] + 0.5) * g)
	var b := {"kind": key[1], "mms": [], "nodes": [], "at": [], "size": [], "turn": [], "mid": mid, "slope": [], "cliff": [], "y": []}
	for t in trees:
		b.at.append(t[1])
		b.size.append(t[2])
		b.turn.append(t[3])
		b.slope.append(_slope(t[1]))
		b.cliff.append(DrawnGround.near_cliff(t[1], 1.2))      # D4: only there the height of the drawn ground depends on the town
		b.y.append(DrawnGround.at_bare(t[1]).x)
	var M := meshes(key[1])
	for part in ["trunk", "leaves", "far"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = M[part]
		mm.instance_count = trees.size()
		for i in mm.instance_count:
			var s: float = trees[i][4]
			mm.set_instance_color(i, Color(s, s, s))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = mid
		mi.name = "%s_%s_%d_%d" % [key[1], part, key[2], key[3]]
		var is_new: bool = (C.get("files", {}) as Dictionary).has(key[1])   # T2: one of the three new trees
		var ND: Dictionary = C.get("new_draw", {})
		var near_k := near
		if is_new and not ND.is_empty():
			near_k = float(ND.near_web) if OS.has_feature("web") else float(ND.near)
		if part == "trunk":
			mi.lod_bias = 0.35                             # the bark may thin out early
		elif is_new and not ND.is_empty():
			mi.lod_bias = float(ND.leaves_lod_bias)        # T2: Godot's own reduced versions (Adam, 17 Dec)
		else:
			mi.lod_bias = LEAVES_BIAS                      # Godot's own reduced versions would delete the leaves (engine-facts.md)
		if part == "leaves":
			mi.visibility_range_end = near_k
			_fresh.append(mi)
		elif part == "far":
			mi.visibility_range_begin = near_k
			_fresh.append(mi)
		if part != "leaves":
			Quality.reach(mi, &"trees", float(C.range))      # GS1
		(holders[nm] as Node3D).add_child(mi)
		b.mms.append(mm)
		b.nodes.append(mi)
	return b


func _slope(p: Vector2) -> float:
	return Vector2(PlotField.bare_height(p.x + 1.2, p.y) - PlotField.bare_height(p.x - 1.2, p.y), PlotField.bare_height(p.x, p.y + 1.2) - PlotField.bare_height(p.x, p.y - 1.2)).length() / 2.4


func _one(rng: RandomNumberGenerator, kind: String, p: Vector2, sz: Array) -> Array:
	return [kind, p, rng.randf_range(sz[0], sz[1]), rng.randf() * TAU, 1.0 - rng.randf() * float(cfg().shade_vary)]


## A loose grid of trees over a round place.
func _fill(list: Array, rng: RandomNumberGenerator, r: Dictionary, F: Dictionary, mix: Dictionary) -> void:
	var C := cfg()
	var rad := float(r.radius)
	var sp := float(F.spacing)
	var n := int(ceil(rad / sp))
	for iz in range(-n, n + 1):
		for ix in range(-n, n + 1):
			var p: Vector2 = r.at + Vector2(ix + (0.5 if iz % 2 != 0 else 0.0), iz) * sp + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(F.jitter)
			var k := rng.randf()
			var kind := ""
			for m in mix:
				kind = m
				k -= float(mix[m])
				if k <= 0.0:
					break
			var t := _one(rng, kind, p, F.get("size", C.size.get(kind, [1, 1])))
			if p.distance_to(r.at) > rad or PlotField.bare_height(p.x, p.y) < float(C.min_height) or (kind != "olive" and _slope(p) > float(C.max_slope) * 1.3):
				continue
			list.append(t)


## Single trees on the open slopes of each island.
func _wild(list: Array, rng: RandomNumberGenerator) -> void:
	var C := cfg()
	var W: Dictionary = C.wild
	var res := Island.resources()
	var springs := Island.springs()
	Households.ready()
	for q in Households.cfg.springs.get("island", []):
		springs.append(Vector2(q[0], q[1]))
	for isle in Island.isles.size():
		var s: Dictionary = Island.isles[isle]
		var share := pow(float(s.half) / 192.0, 2.0)
		var done := []
		for kind in W.count:
			var want := int(round(float(W.count[kind]) * share))
			var tries := want * 60
			while want > 0 and tries > 0:
				tries -= 1
				var p: Vector2 = s.at + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(s.half)
				if PlotField.bare_height(p.x, p.y) < float(C.min_height) or PlotField.valley_parts(p.x, p.y).y > 0.4 or _slope(p) > float(C.max_slope):
					continue
				var ok := true
				for r in res:
					if p.distance_to(r.at) < float(r.radius) + float(C.resource_clear):
						ok = false
						break
				for q in springs:
					ok = ok and p.distance_to(q) > float(C.spring_clear)
				for q in done:
					ok = ok and p.distance_to(q) > float(W.apart)
				if not ok:
					continue
				done.append(p)
				list.append(_one(rng, kind, p, C.size[kind]))
				want -= 1


## U2 (25 Dec 2026): the ground a boat drawn up on the beach needs: where she lies, and her way down to the water. Adam saw a palm growing up
## through one. No tree stands there, whatever its kind, and no palm is planted where a boat could be given a place.
static func boat_ground(at: Vector2, dir: Vector2, launch: float, ln: float, bm: float) -> PackedVector2Array:
	return PackedVector2Array(HarbourMaster.strip(at - dir * ln * 0.5, at + dir * maxf(launch, ln * 0.5), bm, 0.0))


## How far from a trunk to such a piece of ground (0: it stands on it).
static func off_ground(p: Vector2, poly: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 0.0
	var d := INF
	for i in poly.size():
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return d


var _boats: Array[PackedVector2Array] = []
var _boats_v := -1                     # the harbour master's version these were read at

func _read_boats() -> void:
	_boats = []
	if field == null or PlotField.land != "island":
		return
	_boats_v = field.moorings().version
	for sp in field.moorings().spots.values():
		if str(sp.how) == "beach":
			_boats.append(boat_ground(sp.at, sp.beach.dir, float(sp.beach.launch), Mooring.size_of(str(sp.kind)).x, float(sp.bm)))


## The boats have other places now: do other trees have to give way (or come back)?
func boats_moved() -> void:
	if field == null or _boats_v == field.moorings().version:
		return
	var was := str(_boats)
	_read_boats()
	if str(_boats) != was:
		rehide()


## Every place on the beaches where a boat could be drawn up: palms are not planted there.
func _boat_places() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if field == null or PlotField.land != "island":
		return out
	var z := Mooring.size_of("gozzo")
	for tid in Towns.ids():
		for s in field.moorings().beach(tid):
			out.append(boat_ground(s.at, s.dir, float(s.launch), z.x, z.y))
	return out


## Is the ground round this trunk taken by the town?
func taken(p: Vector2) -> bool:
	var C := cfg()
	var lim := float(C.hide_wear)
	var r := float(C.clear)
	for b in _boats:
		if off_ground(p, b) < r:
			return true
	if field != null:
		for q: Array in field.stairs().no_trees:                   # ST2: a bush stood in the middle of the player's stairs
			if (q[0] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, q[1]):
				return true
		for s in field.services:
			if s.has("pools"):                                     # O14: salt pans, all of them
				if SaltPans.covers(s, p, r):
					return true
				continue
			if str(s.kind) == Goats.KIND and s.has("own_plot"):    # GOAT1: a pen, and a tree's crown off its wall
				if PiazzaShape.edge_dist(PackedVector2Array(s.own_plot.poly), p) < r * 0.5:
					return true
				continue
			var h: Array = PlotField.svc_half(str(s.kind))
			if p.distance_to(s.at) < Vector2(float(h[0]), float(h[1])).length() + r:
				return true
	if cover == null:
		return false
	if cover.wear_at(p) > lim or (field != null and field.cut_at(p)):
		return true
	for i in 8:
		if cover.wear_at(p + Vector2.from_angle(TAU * i / 8.0) * r) > 0.75:
			return true
	return false


## Beside the cliffs the ground gives way under the rock (DrawnGround): is it gone too deep here (D1: solid rock takes the place of a needle of
## ground), or too steep, or under the rock?
func _hangs(p: Vector2, here: Vector4) -> bool:
	return here.z > float(Cliffs.S().plants.tree_sink) or not DrawnGround.holds(p, here, DrawnGround.steep(float(cfg().max_slope) * 1.3), 1.2)


## After a change to the town: which trees still stand, and how high the ground is under them.
func rehide(pace = null) -> void:                            # (`pace`: V3, some trees in each picture)
	var me: int = pace.begin("trees") if pace != null else 0
	_late_palms()
	var t0 := Time.get_ticks_msec()
	_read_boats()
	var n := 0
	for b in _all():
		for i in b.at.size():
			if pace != null and pace.over() and await pace.gone("trees", me):
				return
			if _place(b, i) and not b.has("own"):              # (`count` and `shown`: the island's own trees)
				n += 1
	shown = n
	if OS.get_cmdline_user_args().has("--timing"):
		print("Trees standing: %d of %d, %d ms" % [shown, count, Time.get_ticks_msec() - t0])


## One tree where it belongs now, or out of sight. True: it stands.
func _place(b: Dictionary, i: int) -> bool:
	var p: Vector2 = b.at[i]
	var xf := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0))
	var y: float = b.y[i]                                  # D4: on the ground as it is drawn
	var slope: float = b.slope[i]
	var no := taken(p)
	if not no and b.cliff[i]:
		var here := DrawnGround.at(p)
		y = here.x
		no = _hangs(p, here)
	if b.has("own"):                                       # K7: one that the rules have given up is not drawn, and nobody picks there (Terraces.measure)
		no = no or not Terraces.stands(b.own[i])
	if not no and b.has("own"):                            # he planted it: on the flat ground of his terrace
		y = DrawnGround.at(p).x
		b.y[i] = y
		slope = 0.0
	elif not no and Terraces.some:                         # a terrace of the player's under a tree that grew there before
		var t := Terraces.spot(p)
		var L: Dictionary = Terraces.cfg.look
		no = (t.x > float(L.trees_off) or Terraces.on_works(p, float(L.trees_off))) and not _crop(p)     # (his to plant: wild trees give way, those of an olive grove stay)
		for o: Vector2 in [Vector2.ZERO, Vector2(0.7, 0), Vector2(-0.7, 0), Vector2(0, 0.7), Vector2(0, -0.7)]:
			no = no or Terraces.spot(p + o).y > float(L.plants_steep)
		if not no and t.x > 0.0:
			y = DrawnGround.at(p).x
			slope = t.y
	if not no:
		y -= minf(slope, 0.8) * 0.35 * float(b.size[i])
		xf = Transform3D(Basis(Vector3.UP, b.turn[i]).scaled(Vector3.ONE * float(b.size[i])), Vector3(p.x, y, p.y) - (b.mid as Vector3))
	for mm in b.mms:
		(mm as MultiMesh).set_instance_transform(i, xf)
	return not no


static func _crop(p: Vector2) -> bool:
	for kind in ["olives", "lemons"]:
		for r in Island.resources(kind):
			if p.distance_to(r.at) <= float(r.radius):
				return true
	return false


## K7: the ground inside `r` has another height now.
func on_new_ground(r: Rect2) -> void:
	r = r.grow(1.0)
	for b in _all():
		for i in b.at.size():
			if r.has_point(b.at[i]):
				_place(b, i)


## V3 (25 Dec 2026): the trees that stand where a lane, a house, a quay or a piazza has just come go at once; rehide() looks at all of them later.
## `new`: [[the box round it, its outline (none: a stretch of lane), its two ends, how far from the middle of the lane its edge is], ...]
## (GroundCover.give_way). True: some went.
func give_way(new: Array) -> bool:
	var r := float(cfg().clear_at_once)
	var all: Rect2 = new[0][0]
	for w in new:
		all = all.merge(w[0])
	all = all.grow(r)
	var any := false
	for b in _all():
		for i in b.at.size():
			var p: Vector2 = b.at[i]
			if not all.has_point(p):
				continue
			for w in new:
				var hit: bool
				if w[1].is_empty():
					hit = w.size() > 2 and Geometry2D.get_closest_point_to_segment(p, w[2], w[3]).distance_to(p) < float(w[4]) + r
				else:
					hit = (w[0] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, w[1])
				if hit:
					for mm in b.mms:
						(mm as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
					any = true
					break
	return any


## The panel's on/off button.
func add_button(box: Control) -> void:
	btn = field._button(box, " Trees: on " if on else " Trees: off ", "Pines, olives, cypresses, figs and carobs. Turn off if the game runs slowly.", func():
		on = not on
		visible = on
		btn.text = " Trees: on " if on else " Trees: off ")
	pine_btn = field._button(box, " Stone pines: new " if new_pine else " Stone pines: old ", "TREE1: the pine trees with Adam's needles in three crowns, or the old ones. The same trees in the same places.", func():
		set_pine(not new_pine)
		pine_btn.text = " Stone pines: new " if new_pine else " Stone pines: old ")



## T2: a few date palms round each piazza and fixed dock (the harbour fronts). Never on a lane: ground the town
## takes hides a tree (rehide), and a spot within 3 m of a lane is not tried.
func _palms(list: Array, rng: RandomNumberGenerator) -> void:
	var P: Dictionary = cfg().get("palms", {})
	if P.is_empty() or field == null:
		return
	var hw: float = field.plots.half_w
	var boats := []                                            # U2: worked out when the first low spot comes up
	HarbourMaster.ready()
	var low := float(HarbourMaster.cfg.beach.height) + 1.5
	var ok_at := func(p: Vector2, done: Array) -> bool:
		if PlotField.bare_height(p.x, p.y) < 0.8 or _slope(p) > float(cfg().max_slope) or field.plots.lane_dist(p) < hw + 1.2:
			return false
		if PlotField.bare_height(p.x, p.y) < low:
			if boats.is_empty():
				boats.append(_boat_places())
			for b: PackedVector2Array in boats[0]:
				if off_ground(p, b) < float(cfg().clear):
					return false
		for q in done:
			if (q as Vector2).distance_to(p) < 8.0:
				return false
		return true
	var done := []
	if OS.get_cmdline_user_args().has("--palmdbg"):
		print("Palms: %d piazza fronts, %d services" % [field.plots.fronts.size(), field.services.size()])
	for fr in field.plots.fronts:                             # just outside each piazza's edge
		var g := Geometry2D.offset_polygon(PackedVector2Array(fr.poly), field.plots.front_gap + float(P.out[0]))
		if g.is_empty():
			continue
		var ring: PackedVector2Array = g[0]
		var cands := []
		for k in ring.size():
			cands.append(ring[k])
			cands.append((ring[k] + ring[(k + 1) % ring.size()]) * 0.5)
		var n := 0
		for i in cands.size():
			var p: Vector2 = cands[(i * 7 + rng.randi() % 3) % cands.size()]
			if n < int(P.per_piazza) and ok_at.call(p, done):
				done.append(p)
				list.append(_one(rng, "palm", p, P.size))
				n += 1
	for s in field.services:                                  # by the fixed docks: the harbour fronts
		if str(s.kind) != "dock":
			continue
		var n := 0
		for t in 30:
			var p: Vector2 = (s.at as Vector2) + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(float(P.out[0]), float(P.out[1]))
			if n < int(P.per_dock) and ok_at.call(p, done):
				done.append(p)
				list.append(_one(rng, "palm", p, P.size))
				n += 1


## T2: oleander bushes on sunny (south-facing) open slopes, as wild single bushes.
func _oleanders(list: Array, rng: RandomNumberGenerator) -> void:
	var O: Dictionary = cfg().get("oleanders", {})
	if O.is_empty():
		return
	var C := cfg()
	var res := Island.resources()
	for isle in Island.isles.size():
		var s: Dictionary = Island.isles[isle]
		var want := int(round(float(O.count) * pow(float(s.half) / 192.0, 2.0)))
		var tries := want * 60
		var done := []
		while want > 0 and tries > 0:
			tries -= 1
			var p: Vector2 = s.at + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * float(s.half)
			if PlotField.bare_height(p.x, p.y) < float(C.min_height) or PlotField.valley_parts(p.x, p.y).y > 0.4 or _slope(p) > float(C.max_slope):
				continue
			var south := (PlotField.bare_height(p.x, p.y - 1.5) - PlotField.bare_height(p.x, p.y + 1.5)) / 3.0   # ground falling towards the south
			if south < float(O.sunny):
				continue
			var ok := true
			for r in res:
				if p.distance_to(r.at) < float(r.radius) + float(C.resource_clear):
					ok = false
					break
			for q in done:
				ok = ok and p.distance_to(q) > float(O.apart)
			if not ok:
				continue
			done.append(p)
			list.append(_one(rng, "oleander", p, O.size))
			want -= 1
