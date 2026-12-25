class_name Cliffs
extends Node3D
## C2 (stone and quay run): one island's skin of rock, with fallen stones at its foot and shrubs on its ledges. Drawing only.
## D1 (plots, checks and cliffs run): the skin is solid rock in slanting slabs, made beforehand by tools/cliffs/bake.sh into
## kit/cliffs/<island>.res; the numbers are in data/cliff_look.json solid. The blocks of v1.339 are still there behind the start flag
## --blockcliffs (kit/cliffs/<island>_blocks.res, tools/bake_cliffs.gd, cliff_look.json rock).

const CliffBush := preload("res://scripts/cliff_bush.gd")
const CliffStone := preload("res://scripts/cliff_stone.gd")

static var mat: ShaderMaterial          # of the blocks; of the solid rock each island has its own, for its own pictures: mats
static var mats := {}
var cover: GroundCover
var _in := Node3D.new()                # everything drawn: shown or not by the switch (the node itself is hidden while an island is uncharted)
var _many := []                        # [MultiMesh, its transforms, their places]


static func on() -> bool:
	return TerraceLook.on()


static func R() -> Dictionary:
	TerraceLook.ready()
	return TerraceLook.cfg.rock


## D1: solid rock, or the blocks of v1.339.
static var _solid := -1
static func solid() -> bool:
	if _solid < 0:
		_solid = 0 if OS.get_cmdline_user_args().has("--blockcliffs") else 1
	return _solid == 1


static func S() -> Dictionary:
	TerraceLook.ready()
	return TerraceLook.cfg.solid


static func _file(isle: String) -> String:
	return "res://kit/cliffs/%s%s.res" % [isle, "" if solid() else "_blocks"]


## How much of each metre of an island's ground is covered by solid rock (0 to 255; empty: none, or the old blocks). The ground
## draws grass, soil and stones everywhere else, however steep it is (shaders/field.gdshader). After those n x n, as many again: how far the
## ground gives way under the rock (255 = 24 m), so that flat faces and clefts may be cut into it. Drawing only: the height map stays.
static func rock_map(isle: String, n: int) -> PackedByteArray:
	if not solid() or PlotField.land != "island" or not ResourceLoader.exists(_file(isle)):
		return PackedByteArray()
	var skin: Dictionary = (load(_file(isle)) as Resource).get_meta("skin")
	return skin.cover if int(skin.n) == n and (skin.cover as PackedByteArray).size() == 2 * n * n else PackedByteArray()


static var _hangs := {}                                     # island -> [half its width in metres, points to a side, rock_map]


## Does the drawn ground give way so far here that a tree at the ground's true height would hang in the air? (Drawing only.)
static func hangs(p: Vector2) -> bool:
	if not on() or not solid() or PlotField.land != "island":
		return false
	var k := Island.which_at(p)
	if k < 0:
		return false
	var s: Dictionary = Island.isles[k]
	var nm := str(s.name)
	if not _hangs.has(nm):
		var n := 0
		if ResourceLoader.exists(_file(nm)):
			n = int(((load(_file(nm)) as Resource).get_meta("skin") as Dictionary).n)
		_hangs[nm] = [Island.half if k == 0 else float(s.half), n, rock_map(nm, n)]
	var m: PackedByteArray = _hangs[nm][2]
	if m.is_empty():
		return false
	var n1: int = _hangs[nm][1]
	var q := ((p - (s.at as Vector2)) / float(_hangs[nm][0]) * 0.5 + Vector2(0.5, 0.5)) * float(n1 - 1)
	var i := clampi(roundi(q.x), 0, n1 - 1) + clampi(roundi(q.y), 0, n1 - 1) * n1
	return m[i + n1 * n1] / 255.0 * 24.0 > float(S().plants.tree_sink)


## Load the skin of an island (nothing if there is none for it).
func build(isle: String, cover_: GroundCover, ground: ShaderMaterial) -> void:
	cover = cover_
	name = "Cliffs_" + isle
	add_child(_in)
	var file := _file(isle)
	if not ResourceLoader.exists(file):
		return
	var skin: Dictionary = (load(file) as Resource).get_meta("skin")
	var rock := _rock(isle)
	for m in skin.tiles:
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = rock
		mi.visibility_range_end = float(S().range_m if solid() else R().range_m)
		if solid():
			mi.lod_bias = float(S().far_copies)
		_in.add_child(mi)
	if solid():
		var bushes := {}
		var stones := {}
		for what in ["brow", "ledge"]:
			_grow(skin[what], what, bushes)
		for what in ["stone", "shore"]:
			_grow(skin[what], what, stones)
		_draw_many(bushes, _bushes(), S().bushes, _bmat)
		_draw_many(stones, _blocks(), S().stones, _kmat)
	else:
		_scatter(skin.ledge, "shrub")
		_scatter(skin.foot, "stone")
	follow(ground)


static func _rock(isle: String) -> ShaderMaterial:
	var m: ShaderMaterial = mats.get(isle) if solid() else mat
	if m == null:
		m = ShaderMaterial.new()
		m.shader = load("res://shaders/cliff_solid.gdshader" if solid() else "res://shaders/cliff_skin.gdshader")
		m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		if solid():
			mats[isle] = m
			look_solid(m, isle)
			if _works_map != null:
				m.set_shader_parameter("works_tex", _works_map)
		else:
			mat = m
			look(m)
	return m


## D1: bushes along the rock's top edge, on its ledges and in its cracks, leaning out the way the face looks; broken blocks where it ends in
## the grass and on the low rock at the water. at = a place, then the way the face looks there, and so on. Added to lists: by which of the
## models it is and by square of 64 m. The bushes of one square share a model, and so do its stones: each square costs one drawing order.
func _grow(at: PackedVector3Array, what: String, lists: Dictionary) -> void:
	var C: Dictionary = S()[what]
	var bush := what == "brow" or what == "ledge"
	var square := float((S().bushes if bush else S().stones).square)
	for i in at.size() / 2:
		var p := at[i * 2]
		var n := at[i * 2 + 1].normalized()
		var room := at[i * 2 + 1].length() if what == "shore" else 99.0       # the longest block that keeps clear of a passing hull
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([int(roundf(p.x * 10.0)), int(roundf(p.z * 10.0)), what])
		var up := Vector3.UP.lerp(n, float(C.lean)).normalized()
		for k in rng.randi_range(int(C.each[0]), int(C.each[1])):
			var s := lerpf(float(C.size[0]), float(C.size[1]), pow(rng.randf(), 1.6))
			var q := p
			if k > 0:                                         # its neighbours keep to the face
				var o := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.6, 0.6), rng.randf_range(-1.0, 1.0)) * float(C.spread)
				q += o - n * o.dot(n)
			var left := room - 2.0 * p.distance_to(q)
			if left < 0.4:                                    # no room for one here: it would lie in a boat's way
				continue
			s = minf(s, left)
			var cell := Vector3i(0, floori(q.x / square), floori(q.z / square))
			cell.x = posmod(cell.y * 3 + cell.z * 5, _bushes().size() if bush else _blocks().size())
			var t: Transform3D
			if bush:                                          # its hanging side out of the face, turned a little this way or that
				var out := (Vector3(n.x, 0.0, n.z) + Vector3(0.001, 0.0, 0.0)).normalized().rotated(Vector3.UP, rng.randf_range(-0.7, 0.7))
				var side := up.cross(out).normalized()
				var big := Vector3(rng.randf_range(0.85, 1.25), rng.randf_range(0.8, 1.2), 1.0) * s
				t = Transform3D(Basis(side * big.x, up * big.y, side.cross(up) * big.z), q - n * s * float(C.sink))
			else:                                             # a block may lie on any of its sides
				var turn := Basis.from_euler(Vector3(rng.randf_range(-PI, PI), rng.randf_range(-PI, PI), rng.randf_range(-PI, PI)))
				t = Transform3D(turn.scaled(Vector3.ONE * s), q - up * s * float(C.sink))
			if not lists.has(cell):
				lists[cell] = []
			lists[cell].append(t)


func _scatter(at: PackedVector3Array, what: String) -> void:
	if at.is_empty() or cover == null:
		return
	var C: Dictionary = R()[what]
	var meshes: Array = cover._meshes["bush_new" if what == "shrub" else "stone"]
	var lists := {}
	for p in at:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([int(roundf(p.x * 10.0)), int(roundf(p.z * 10.0)), what])
		for k in rng.randi_range(int(C.each[0]), int(C.each[1])):
			var s := lerpf(float(C.size[0]), float(C.size[1]), pow(rng.randf(), 1.8))
			var q := p
			if k > 0:
				q += Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * float(C.spread)
				q.y = PlotField.height_raw(q.x, q.z)
			var cell := Vector3i(0, floori(q.x / 64.0), floori(q.z / 64.0))
			if not lists.has(cell):
				lists[cell] = []
			lists[cell].append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3.ONE * s), q - Vector3(0, s * float(C.sink), 0)))
	_draw_many(lists, meshes, C, cover._mat if what == "shrub" else _stone())


func _draw_many(lists: Dictionary, meshes: Array, C: Dictionary, m: Material) -> void:
	for cell in lists:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[cell.x]
		mm.instance_count = lists[cell].size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.visibility_range_end = float(C.range_m)
		if solid():
			mi.lod_bias = float(C.far_copies)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(C.shadow) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_in.add_child(mi)
		_many.append([mm, lists[cell]])


## D1: the cliffs' own bushes (scripts/cliff_bush.gd), a few shapes used again and again on every island.
static var _bmat: ShaderMaterial
static var _bush := []
static func _bushes() -> Array:
	if _bush.is_empty():
		_bush = CliffBush.shapes(S().bush)
		_bmat = ShaderMaterial.new()
		_bmat.shader = load("res://shaders/cliff_bush.gdshader")
		_light(_bmat)
	return _bush


## D1: broken blocks of the same rock (scripts/cliff_stone.gd), in its colours and its light.
static var _kmat: ShaderMaterial
static var _block := []
static func _blocks() -> Array:
	if _block.is_empty():
		_block = CliffStone.shapes(S().block)
		_kmat = ShaderMaterial.new()
		_kmat.shader = load("res://shaders/cliff_stone.gdshader")
		_kmat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		_kmat.set_shader_parameter("rock_tex", load("res://textures/cliff_smooth_c.webp"))
		_kmat.set_shader_parameter("rock_nrm", load("res://textures/cliff_smooth_n.webp"))
		_kmat.set_shader_parameter("greys", Vector2(S().block.greys[0], S().block.greys[1]))
		_kmat.set_shader_parameter("faces", float(S().block.faces))
		_kmat.set_shader_parameter("tint", Vector3(S().block.tint[0], S().block.tint[1], S().block.tint[2]))
		_kmat.set_shader_parameter("picture_m", float(S().block.picture))
		_kmat.set_shader_parameter("foot_dark", float(S().block.foot_dark))
		var L: Dictionary = S().look
		for k in ["pale", "dark", "band", "band_at"]:
			_kmat.set_shader_parameter(k, Vector3(L[k][0], L[k][1], L[k][2]))
		for k in ["soft", "sky_less"]:
			_kmat.set_shader_parameter(k, float(L[k]))
		_light(_kmat)
	return _block


static var _smat: ShaderMaterial
func _stone() -> ShaderMaterial:
	if _smat == null:
		_smat = cover._stone_mat.duplicate()
		var c: Array = R().stone.colour
		_smat.set_shader_parameter("colour", Color(c[0], c[1], c[2]))
	return _smat


## The rock's colours, for the skin and for the ground (shaders/cliff_rock.gdshaderinc).
static func look(m: ShaderMaterial) -> void:
	var L: Dictionary = R().look
	m.set_shader_parameter("cliff_tex", load("res://textures/rock_face_03_c.jpg"))
	m.set_shader_parameter("cliff_nrm", load("res://textures/rock_face_03_n.jpg"))
	for k in ["pale", "dark", "warm", "grass"]:
		m.set_shader_parameter("cliff_" + k, Vector3(L[k][0], L[k][1], L[k][2]))
	for k in ["warm_by", "crack", "detail", "bump"]:
		m.set_shader_parameter("cliff_" + k, float(L[k]))
	for k in ["grass_from", "facet"]:
		m.set_shader_parameter(k, float(L[k]))


## D1: the solid rock's pictures and colours (shaders/cliff_solid.gdshader).
static func look_solid(m: ShaderMaterial, isle: String) -> void:
	var C := S()
	for k in ["n", "m"]:
		var file := "res://kit/cliffs/%s_%s.webp" % [isle, k]
		if ResourceLoader.exists(file):
			m.set_shader_parameter("face_" + k, load(file))
	for what in ["smooth", "beds", "broken"]:
		for k in ["c", "n"]:
			m.set_shader_parameter("%s_%s" % [what, k], load("res://textures/cliff_%s_%s.webp" % [what, k]))
	var at: Vector2 = Island.isles[Island.index_of(isle)].at
	m.set_shader_parameter("at", at)
	for k in C.look:
		var v = C.look[k]
		if k in ["sky_share", "own_light", "evening", "sunny", "low_less", "building_clear"]:
			continue
		if v is Array:
			match v.size():
				2: m.set_shader_parameter(k, Vector2(v[0], v[1]))
				3: m.set_shader_parameter(k, Vector3(v[0], v[1], v[2]))
				4: m.set_shader_parameter(k, Vector4(v[0], v[1], v[2], v[3]))
		elif not v is String:
			m.set_shader_parameter(k, float(v))
	_light(m)                                              # those three, by the hour


## D1: by day the sky's light is blue, so the rock takes only a share of it and has a little warm light of its own instead; at night
## it is lit as everything else is (day: 0 at night, 1 in full daylight). The sun's own light on it is a little cooler, most of all when it is low (low:
## up to 1), or grey stone would look like sand and like brick.
static var _day := 1.0
static var _low := 0.0
static func daylight(day: float, low: float) -> void:
	if absf(day - _day) + absf(low - _low) < 0.001:
		return
	_day = day
	_low = low
	if solid():
		for m in mats.values() + [_bmat, _kmat]:
			if m != null:
				_light(m)


static func _light(m: ShaderMaterial) -> void:
	var L: Dictionary = S().look
	m.set_shader_parameter("own_light", Vector3(L.own_light[0], L.own_light[1], L.own_light[2]) * _day * (1.0 - float(L.low_less) * _low))
	m.set_shader_parameter("sky_share", lerpf(L.sky_share[0], L.sky_share[1], _day) * (1.0 - float(L.low_less) * _low))
	var sunny := Vector3(L.sunny[0], L.sunny[1], L.sunny[2])
	m.set_shader_parameter("evening", Vector3.ONE.lerp(sunny.lerp(Vector3(L.evening[0], L.evening[1], L.evening[2]), _low), _day))


## D1: the low rock at the water makes room for what stands in the sea or beside it: piers and docks, breakwalls, quays, boat ramps and the
## water where boats lie (SeaRocks.in_the_way); and all rock makes room for the buildings he placed (mill, kiln, store house): only houses, lanes
## and piazzas are in the map of trodden ground. One small map for all islands, a metre to a square, painted again only when one of them changes.
static var _works := PackedByteArray()                # two numbers to a square: something in or beside the sea, a building on land
static var _grounds: Array = []                       # the ground's materials: under the rock it gives way, and has to know the same
static var _works_map: ImageTexture
static var _works_key := 0
static func keep_clear(services: Array) -> void:
	if mats.is_empty() or not solid():
		return
	SeaRocks.ready()
	PropKit.ready()
	var dock_walk := PlotField.dock_length() - Piers.head()
	var shapes := []                                          # [outline, 0 in the sea or 1 on land]
	for s in services:
		var w := SeaRocks.in_the_way(s, dock_walk)
		for q in w[0] + w[1]:
			shapes.append([q, 0])
		if not str(s.kind) in ["dock", "pier", "quay", "breakwall", "slipway", "dockhouse"] and not Towns.has_piazza(str(s.kind)):
			shapes.append([PlotField.service_shape(s, float(S().look.building_clear)), 1])
	var r := PlotField.maps_rect()
	var key := hash([shapes, r])
	if key == _works_key:
		return
	_works_key = key
	var wide := int(r.size.x)
	var high := int(r.size.y)
	_works = PackedByteArray()
	_works.resize(wide * high * 2)
	for shape in shapes:
		var poly := PackedVector2Array(shape[0])
		var lo := poly[0]
		var hi := poly[0]
		for q in poly:
			lo = lo.min(q)
			hi = hi.max(q)
		for z in range(floori(lo.y), ceili(hi.y) + 1):
			for x in range(floori(lo.x), ceili(hi.x) + 1):
				var q := PlotField.map_spot(Vector2(x, z)) - r.position
				if q.x >= 0.0 and q.y >= 0.0 and q.x < wide and q.y < high and Geometry2D.is_point_in_polygon(Vector2(x, z), poly):
					_works[(int(q.y) * wide + int(q.x)) * 2 + int(shape[1])] = 255
	_works_map = ImageTexture.create_from_image(Image.create_from_data(wide, high, false, Image.FORMAT_RG8, _works))
	for m in mats.values() + _grounds:
		m.set_shader_parameter("works_tex", _works_map)


## Is something built there, or within `far` metres? `low`: also what stands in or beside the sea, which only the low rock makes room for.
static func _in_works(p: Vector2, far: float, low: bool) -> bool:
	if _works.is_empty():
		return false
	var r := PlotField.maps_rect()
	for o: Vector2 in [Vector2.ZERO, Vector2(far, 0), Vector2(-far, 0), Vector2(0, far), Vector2(0, -far)]:
		var q := PlotField.map_spot(p + o) - r.position
		if q.x >= 0.0 and q.y >= 0.0 and q.x < r.size.x and q.y < r.size.y:
			var k := (int(q.y) * int(r.size.x) + int(q.x)) * 2
			if _works[k + 1] > 0 or (low and _works[k] > 0):
				return true
	return false


## Take over what the ground knows (trodden places, dug-out yards), and hide what stands where the town now is.
func follow(ground: ShaderMaterial) -> void:
	_in.visible = on()
	if ground != null:
		ground.set_shader_parameter("gives", 1.0 if on() else 0.0)      # without the rock (--oldcliffs, or its button) the ground stands where it is
	var rocks: Array = mats.values() if solid() else [mat]
	if rocks.is_empty() or rocks[0] == null or ground == null:
		return
	if solid():
		if not _grounds.has(ground):
			_grounds.append(ground)
		ground.set_shader_parameter("clear", float(S().look.clear))
		if _works_map != null:
			ground.set_shader_parameter("works_tex", _works_map)
	for k in ["wear_tex", "wear_rect", "cut_tex", "cut_rect", "isle_n", "isle_home", "isle_box", "isle_shift", "wet_height", "wet_dark", "far_from", "far_to", "rock_fill_other", "dry_tex", "tile_near"]:
		var v = ground.get_shader_parameter(k)
		if v != null:
			for m in rocks:
				m.set_shader_parameter(k, v)
			if k.begins_with("wet_") and _kmat != null:
				_kmat.set_shader_parameter(k, v)
	var works := _works_key if solid() else 0
	var trodden := 0 if cover == null else hash([cover._lo, cover._cells, cover._wear])
	if works == _seen[0] and trodden == _seen[1]:            # nothing was built or trodden since: most calls end here
		return
	var lie := 0 if cover == null else hash([cover._lo, cover._cells, cover._cells_z, cover._cell])
	for b in _many:
		if b.size() == 2 or lie != _seen[2]:
			b.resize(5)
			b[2] = _squares(b[1], b[0].mesh)
			b[3] = PackedByteArray()                             # what stands in the way in the sea
			if b[4] == null:
				b[4] = PackedByteArray()                         # which are hidden now
				b[4].resize(b[1].size())
				b[4].fill(2)
		var at: PackedInt32Array = b[2]
		var hidden: PackedByteArray = b[4]
		if b[3].size() != b[1].size() or works != _seen[0]:
			b[3] = _wet(b[1])
		var wet: PackedByteArray = b[3]
		for i in hidden.size():
			var built := wet[i]
			for k in range(i * 5, i * 5 + 5):
				if at[k] >= 0 and cover._wear[at[k]] > 30:           # more than 0.12 trodden
					built = 1
					break
			if built != hidden[i]:
				hidden[i] = built
				(b[0] as MultiMesh).set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)) if built else b[1][i])
		b[4] = hidden
	_seen = [works, trodden, lie]


var _seen := [-1, -1, -1]                 # what stood in the sea, what was trodden and how that map lay when follow() last looked


## The five squares of the trodden ground's map that each of these lies on (-1: none): its middle and, so that no bush reaches out over a lane or
## a wall, four spots near its edge. The old blocks ask at the middle only, as they did.
func _squares(all: Array, mesh: Mesh) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(all.size() * 5)
	out.fill(-1)
	if cover == null:
		return out
	var box := mesh.get_aabb()
	var across := maxf(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)) * 0.9
	for i in all.size():
		var t: Transform3D = all[i]
		var far := across * t.basis.x.length()
		for k in 5 if solid() else 1:
			var m := PlotField.map_spot(Vector2(t.origin.x, t.origin.z) + _ROUND[k] * far)
			if not is_inf(m.x) and m.x >= cover._lo.x and m.y >= cover._lo.y:
				var ix := int((m.x - cover._lo.x) / cover._cell)
				var iz := int((m.y - cover._lo.y) / cover._cell)
				if ix < cover._cells and iz < cover._cells_z:
					out[i * 5 + k] = iz * cover._cells + ix
	return out


const _ROUND := [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]


## Which of these stand where a building is, or low down where something is built in the sea (1), and which do not (0).
func _wet(all: Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(all.size())
	if solid() and not _works.is_empty():
		for i in all.size():
			var t: Transform3D = all[i]
			if _in_works(Vector2(t.origin.x, t.origin.z), t.basis.x.length() * 0.5 + 0.4, t.origin.y < 8.0):
				out[i] = 1
	return out
