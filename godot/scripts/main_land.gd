@abstract
extends Node3D
## The scene of the game, its lower part (S2, out of main.gd): the ground of the island and of the other islands (or the valley, the test ground), the water's look and its numbers,
## the rocks, terraces and crags, and the signs and icons on the map. main.gd is built on it; what this part asks of main.gd stands in the list below.

@abstract func _tex(name: String) -> Texture2D
@abstract func _rock_fill(day: float) -> void
@abstract func _apply_time() -> void
@abstract func _palette_env() -> void

const BoatShade := preload("res://scripts/boat_shade.gd")      # SHADOW1

var field: PlotField
var views := []                  # the list in use

var mats := {}
var sun: DirectionalLight3D
var base := {}
var valley_water: ShaderMaterial          # the sea (recoloured by the palette)
static var wcfg := {}                    # data/water.json
static var sea2_floor := false            # SEA2: the modelled sea floor at Cala (data/water.json sea2; --nosea2)
static var sea1_look := false             # SEA1: clear water at Cala (data/water.json sea1; Test tools; --nosea1)
var depth_ready := false                 # W1: a depth map was made for this scene's sea (the island map only)
var valley_sea: Sea                      # its moving surface
var rock_cfg: Dictionary = {}            # data/ground.json -> rock (v1.47)
var terrace_grid := []                   # [valley_parts on the 1 m grid, n, half] for the terrace wall pieces (v1.48)
var terrace_walls: TerraceWalls
var terraces: TerraceView                # K7: the terraces the player builds
var terrace_walls_more := []             # V3: the same for each other island
var chart_hide := {}                     # X3: island name -> [nodes hidden while it is uncharted]
var chart_mat: ShaderMaterial = null
var chart_labels := {}                   # X3: island name -> its "not yet charted" sign
var map_buttons := {}
var sea_map_panel: Panel = null           # X5: moved left of the Test tools panel while that is open
var _chart_v := -1
var _crag_args := []
var other_grids := []                    # V3: [parts, n, half, at, near node] of each other island
var terrace_piece_mat: ShaderMaterial    # the material of the wall pieces
var crag_mat: ShaderMaterial             # cliff rock pieces (v1.50)
var crag_holder: Node3D
var cliffs: Array[Cliffs] = []           # C2: the skin of broken rock, one for each island
static var crags_on := true
var crag_xf := []                        # [MultiMesh, transforms, places] per shape, for hiding built-on ones
var terrace_mat: ShaderMaterial
var boulder_mat: StandardMaterial3D
var field_mat: ShaderMaterial            # the open ground
var bed_mat: ShaderMaterial              # V2: a copy of it for the flat sea bed far out, only while the painting order is on (data/less_painting.json); else null
var sea3_look := true                        # sea round one (22 Dec 2026): new foam and open sea; flag --nosea3
var shore_rect_now := Vector4.ZERO           # the island's shore map's place, for the foam map (scripts/sea_wash.gd)
var cam: Camera3D
var other_islands := []          # J1: the sea's other islands as drawn: {near, far, at, half, is_near}
var other_tris := 0
var other_far_tris := 0
var start_isle := 0               # J1: the island the game opens on (--isle=name)
var sea_map: CanvasLayer         # J1: the small map of the sea


## The ground of the fixed valley (v1.30) and its sea. A grid of one-metre squares where the
## town can be and eight-metre squares beyond. Built straight into arrays: 80,000 points are
## too many for MeshBuilder. Where the slopes are terraced (v1.31) each square is cut along
## the terrace lines, so every strip is truly level and every wall is a clean stone face.
func _valley_ground(mat: Material) -> void:
	var am := ArrayMesh.new()
	PlotField.valley_parts(0.0, 0.0)
	var sea_depth: float = PlotField.V.sea_depth
	var tst: float = PlotField.V.terrace_step
	var out := {"tv": PackedVector3Array(), "tn": PackedVector3Array(), "tc": PackedColorArray(), "wv": PackedVector3Array(), "wn": PackedVector3Array()}
	for grid in [[140.0, 1.0, 0.0], [400.0, 8.0, -0.3]]:
		var half: float = grid[0]
		var st: float = grid[1]
		var n := int(round(half * 2.0 / st)) + 1
		var verts := PackedVector3Array()
		var norms := PackedVector3Array()
		var parts := PackedVector3Array()
		var idx := PackedInt32Array()
		if st == 1.0:
			terrace_grid = [parts, n, half]
		verts.resize(n * n)
		norms.resize(n * n)
		parts.resize(n * n)
		for iz in n:
			for ix in n:
				var x := -half + ix * st
				var z := -half + iz * st
				var p := PlotField.valley_parts(x, z)
				parts[iz * n + ix] = p
				verts[iz * n + ix] = Vector3(x, PlotField.terraced(p.x, p.y) * p.z - (1.0 - p.z) * sea_depth + float(grid[2]), z)
				var e := 0.5
				norms[iz * n + ix] = Vector3(PlotField.height(x - e, z) - PlotField.height(x + e, z), 2.0 * e, PlotField.height(x, z - e) - PlotField.height(x, z + e)).normalized()
		for iz in n - 1:
			for ix in n - 1:
				if st > 1.0 and absf(-half + (ix + 0.5) * st) < 136.0 and absf(-half + (iz + 0.5) * st) < 136.0:
					continue                                 # the fine grid covers the middle
				var k := iz * n + ix
				if st == 1.0 and (parts[k].y > 0.0 or parts[k + 1].y > 0.0 or parts[k + n].y > 0.0 or parts[k + n + 1].y > 0.0):
					var c := []
					for kk in [k, k + 1, k + n + 1, k + n]:
						c.append(Vector4(verts[kk].x, verts[kk].z, parts[kk].x / tst, parts[kk].y))
					_terrace_tri([c[0], c[1], c[2]], tst, out)
					_terrace_tri([c[0], c[2], c[3]], tst, out)
					continue
				idx.append_array([k, k + 1, k + n + 1, k, k + n + 1, k + n])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_INDEX] = idx
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	var wall_mat: ShaderMaterial = mats["rubble"].duplicate()       # dry-stone terrace walls: darker and warmer than house bases
	wall_mat.shader = load("res://shaders/terrace_face.gdshader")   # KA7: gone where the hill is cut away
	mats["terrace_face"] = wall_mat
	terrace_mat = wall_mat
	_rock_look()
	for surf in [["tv", "tn", "tc", mat], ["wv", "wn", "", wall_mat]]:
		if out[surf[0]].size() == 0:
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = out[surf[0]]
		arr[Mesh.ARRAY_NORMAL] = out[surf[1]]
		if surf[2] != "":
			arr[Mesh.ARRAY_COLOR] = out[surf[2]]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, surf[3])
	var g := MeshInstance3D.new()
	g.mesh = am
	g.name = "ValleyGround"
	add_child(g)
	_valley_boulders()
	# the sea, at height 0
	var water := ShaderMaterial.new()
	water.shader = SeaMend.shader()                        # V12
	water.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	valley_water = water
	_water_numbers(water)
	var sea := Sea.new()
	sea.name = "Sea"
	sea.setup(water, 0.0)
	valley_sea = sea
	sea.process_priority = 1 if GozzoNew.on() else 0          # H1: after the boats have moved, else they are drawn flat at sea level and the swell goes over them (--oldgozzo: as it was)
	add_child(sea)


## The ground of the pre-made island (I1, scripts/island.gd) and its sea. Drawn in square tiles
## so only the ones in view are drawn; each tile has a coarse copy for far away, swapped by
## Godot's visibility range (data/islands/*.json -> ground). Terraces are cut as in the valley.
## J1: the sea's other islands (data/sea.json) follow, each at its own place (_other_island).
func _island_ground(mat: Material) -> void:
	var t0 := Time.get_ticks_msec()
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	var G: Dictionary = Island.cfg.ground
	var n := Island.n
	var half := Island.half
	var depth := float(Island.cfg.sea_depth)
	var bed_depth := depth                                  # W1: the flat sea bed far out; the tiles stop at mesh_floor (the solid water hides the rest)
	depth = minf(depth, float(Island.cfg.get("mesh_floor", depth)))
	var parts := PackedVector3Array()
	var hf := PackedFloat32Array()                          # the finished height at every point
	parts.resize(n * n)
	hf.resize(n * n)
	for k in n * n:
		var p := Vector3(Island.h[k], Island.tw[k], 1.0)
		parts[k] = p
		hf[k] = PlotField.terraced(p.x, p.y)
	terrace_grid = [parts, n, half]
	var rock := Cliffs.rock_map(str(Island.isles[0].name), n)    # D1
	terraces = TerraceView.new()                                 # K7: the walls the player builds, and this ground whenever they change it
	terraces.main = self
	terraces.name = "PlayerTerraces"
	add_child(terraces)
	var own: Dictionary = Terraces.cells.get(0, {})
	var hf2 := terraces.know(0, {"hf": hf, "parts": parts, "n": n, "half": half, "at": Vector2.ZERO, "depth": depth, "rock": rock, "tiles": {}})
	DrawnGround.know(0, hf2, rock, hf)                            # D4: what stands on the ground asks there how high it is drawn
	var wall_mat: ShaderMaterial = mats["rubble"].duplicate()
	wall_mat.shader = load("res://shaders/terrace_face.gdshader")   # KA7: gone where the hill is cut away
	mats["terrace_face"] = wall_mat
	terrace_mat = wall_mat
	_rock_look()
	var near := Node3D.new()
	near.name = "IslandGround"
	add_child(near)
	var far := Node3D.new()
	far.name = "IslandFar"
	add_child(far)
	var tile := int(G.tile)
	var cc := int(G.coarse_cell)
	var beyond := float(G.coarse_beyond)
	for a in OS.get_cmdline_user_args():                    # --coarse=N: swap to the far copies from N metres (for checking them)
		if a.begins_with("--coarse="):
			beyond = float(a.trim_prefix("--coarse="))
	var tris := 0
	var tz := 0
	while tz < n - 1:
		var tx := 0
		while tx < n - 1:
			var x1 := mini(tx + tile, n - 1)
			var z1 := mini(tz + tile, n - 1)
			var am := _island_tile(hf, parts, n, half, Vector2.ZERO, tx, tz, x1, z1, depth, mat, wall_mat, rock, own)
			if am == null:                                   # open sea: the one big sea bed below covers it
				tx += tile
				continue
			for si in am.get_surface_count():
				tris += am.surface_get_array_len(si) / 3 if am.surface_get_array_index_len(si) == 0 else am.surface_get_array_index_len(si) / 3
			if am.get_surface_count() > 0:
				var g := MeshInstance3D.new()
				g.mesh = am
				g.visibility_range_end = beyond + 1.0              # v1.278: (no waiting margins: a piece first seen from about this far showed neither copy)
				near.add_child(g)
				# the far copy: big squares, set a little lower so no gap shows beside a near tile
				var f := MeshInstance3D.new()
				f.mesh = _island_coarse(hf2, n, half, Vector2.ZERO, tx, tz, x1, z1, cc, float(G.coarse_drop), mat, rock)
				f.visibility_range_begin = beyond
				far.add_child(f)
				terraces.grounds[0].tiles[Vector2i(tx, tz)] = [g, f]      # K7
			tx += tile
		tz += tile
	var t1 := Time.get_ticks_msec()
	terraces.grounds[0]["walled"] = TerraceWalls.walled(parts, n, half, Vector2.ZERO) if TerraceLook.on() else {}
	terraces.mats = [mat, wall_mat]
	for i in range(1, Island.isles.size()):
		_other_island(i, mat, wall_mat)
	# one flat sea bed under everything, out to the horizon
	var bed := MeshBuilder.new()
	var s := 1400.0 if Island.isles.size() <= 1 else float(Island.sea.get("sea_bed_half", 2200.0))
	if LessPainting.order("sea_bed") > 0:                       # V2: painted last, so that hardly any of it is. Off in the data: then it is the ground's own material
		bed_mat = mat.duplicate()
		bed_mat.render_priority = LessPainting.order("sea_bed")
	bed.quad("field", Vector3(-s, -bed_depth - 0.05, s), Vector3(s, -bed_depth - 0.05, s), Vector3(s, -bed_depth - 0.05, -s), Vector3(-s, -bed_depth - 0.05, -s), Vector3.UP)
	var bi := MeshInstance3D.new()
	bi.mesh = bed.commit({"field": bed_mat if bed_mat != null else mat})
	bi.name = "IslandSeaBed"
	add_child(bi)
	_island_boulders()
	_sea_rocks_draw()                                     # K1
	_island_marks()
	var water := ShaderMaterial.new()
	water.shader = SeaMend.shader()                        # V12
	water.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	water.render_priority = LessPainting.order("sea")           # V2: painted after the land that hides it, if the painting order is on (it is off in the data)
	valley_water = water
	_water_numbers(water)
	var sea := Sea.new()
	sea.name = "Sea"
	sea.setup(water, 0.0)
	valley_sea = sea
	sea.after = func() -> void: field.moorings().ride(sea)    # H1: buoys, ropes and oar blades
	sea.process_priority = 1 if GozzoNew.on() else 0          # H1: after the boats have moved, else they are drawn flat at sea level and the swell goes over them (--oldgozzo: as it was)
	add_child(sea)
	add_child(Wakes.new(sea))                                 # T2: foam behind a moving tartana or leudo
	add_child(GullsView.new(self, sea))                       # GULL1: gulls behind the boats that have fish aboard
	add_child(GoatsView.new(self))                            # GOAT1
	HiddenThings.hills(far)                                   # HI1: what stands behind a hill need not be drawn
	for o in other_islands:
		HiddenThings.hills(o.far)
	if OS.get_cmdline_user_args().has("--timing"):
		print("Island ground: ", near.get_child_count(), " tiles, ", tris, " triangles, ", t1 - t0, " ms")
		if Island.isles.size() > 1:
			print("Other islands: ", Island.isles.size() - 1, " islands, ", other_tris, " triangles in full detail, ", other_far_tris, " from far off, ", Time.get_ticks_msec() - t1, " ms")


## One square tile of an island's ground in full detail: the open ground as a grid, and the
## terraced ground cut into level strips and walls. `at` is the island's middle in the sea.
## Returns null where the whole tile is open sea.
## K7: in two halves: what the tile is made of (this may be worked out on another thread) and the mesh made of it. `own` = the squares that the player's
## terraces change (Terraces.cells of this island); `hf` is the ground before those, `walled` where the island's own terraces have walls.
func _island_tile(hf: PackedFloat32Array, parts: PackedVector3Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, depth: float, mat: Material, wall_mat: Material, rock := PackedByteArray(), own := {}) -> ArrayMesh:
	var walled := TerraceWalls.walled(parts, n, half, at) if TerraceLook.on() else {}      # D2: where a wall will stand
	return island_tile_mesh(island_tile_parts(hf, parts, n, half, at, tx, tz, x1, z1, depth, rock, walled, own), mat, wall_mat)


## [] where the whole tile is open sea.
func island_tile_parts(hf: PackedFloat32Array, parts: PackedVector3Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, depth: float, rock: PackedByteArray, walled: Dictionary, own: Dictionary) -> Array:
	var tst: float = PlotField.V.terrace_step
	var w := x1 - tx + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()                          # D1: 1 less blue = how much of this spot is under the cliffs' rock, 1 less alpha = how far the ground gives way to it (Cliffs.rock_map)
	var round_it := PackedByteArray()                       # D4: how far it gives way a metre to the left, right, up and down, so that the shader can work out which way the ground faces there
	var idx := PackedInt32Array()
	var out := {"tv": PackedVector3Array(), "tn": PackedVector3Array(), "tc": PackedColorArray(), "wv": PackedVector3Array(), "wn": PackedVector3Array()}
	var land := false
	for iz in range(tz, z1 + 1):
		for ix in range(tx, x1 + 1):
			var k := iz * n + ix
			verts.append(Vector3(-half + ix + at.x, hf[k], -half + iz + at.y))
			var xl := hf[k - 1] if ix > 0 else hf[k]
			var xr := hf[k + 1] if ix < n - 1 else hf[k]
			var zu := hf[k - n] if iz > 0 else hf[k]
			var zd := hf[k + n] if iz < n - 1 else hf[k]
			norms.append(Vector3(xl - xr, 2.0, zu - zd).normalized())
			if not rock.is_empty():
				cols.append(Color(1.0, 1.0, 1.0 - rock[k] / 255.0, 1.0 - rock[n * n + k] / 255.0))
				var g := n * n + k
				for by in [rock[g - 1] if ix > 0 else 0, rock[g + 1] if ix < n - 1 else 0, rock[g - n] if iz > 0 else 0, rock[g + n] if iz < n - 1 else 0]:
					round_it.append(by)
			if hf[k] > -depth + 0.02:
				land = true
	if not land:
		return []
	if TerraceLook.on():
		out["walled"] = walled
	out["hill"] = [parts, n, half, at]                       # D2: for the look of the ground where the terraces fade out
	for iz in range(tz, z1):
		for ix in range(tx, x1):
			var k := iz * n + ix
			if hf[k] <= -depth + 0.02 and hf[k + 1] <= -depth + 0.02 and hf[k + n] <= -depth + 0.02 and hf[k + n + 1] <= -depth + 0.02:
				continue
			if own.has(k):
				_own_terrace(k, own[k], parts, rock, n, half, at, out)
				continue
			if parts[k].y > 0.0 or parts[k + 1].y > 0.0 or parts[k + n].y > 0.0 or parts[k + n + 1].y > 0.0:
				var c := []
				for kk in [k, k + 1, k + n + 1, k + n]:
					c.append(Vector4(-half + (kk % n) + at.x, -half + (kk / n) + at.y, parts[kk].x / tst, parts[kk].y))
				out["cell"] = k
				_terrace_tri([c[0], c[1], c[2]], tst, out)
				_terrace_tri([c[0], c[2], c[3]], tst, out)
				continue
			var v := (iz - tz) * w + (ix - tx)
			idx.append_array([v, v + 1, v + w + 1, v, v + w + 1, v + w])
	return [verts, norms, cols, round_it, idx, out]


func island_tile_mesh(made: Array, mat: Material, wall_mat: Material) -> ArrayMesh:
	if made.is_empty():
		return null
	var verts: PackedVector3Array = made[0]
	var norms: PackedVector3Array = made[1]
	var cols: PackedColorArray = made[2]
	var round_it: PackedByteArray = made[3]
	var idx: PackedInt32Array = made[4]
	var out: Dictionary = made[5]
	var am := ArrayMesh.new()
	if idx.size() > 0:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		if not cols.is_empty():
			arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_INDEX] = idx
		var with := 0
		if round_it.count(0) < round_it.size():
			arr[Mesh.ARRAY_CUSTOM0] = round_it
			with = Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, with)
		am.surface_set_material(am.get_surface_count() - 1, mat)
	for surf in [["tv", "tn", "tc", mat], ["wv", "wn", "", wall_mat]]:
		if out[surf[0]].size() == 0:
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = out[surf[0]]
		arr[Mesh.ARRAY_NORMAL] = out[surf[1]]
		if surf[2] != "":
			arr[Mesh.ARRAY_COLOR] = out[surf[2]]
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(am.get_surface_count() - 1, surf[3])
	return am


## The same stretch of ground from far off: a point every `cc` grid squares, set `drop` lower.
func _island_coarse(hf: PackedFloat32Array, n: int, half: float, at: Vector2, tx: int, tz: int, x1: int, z1: int, cc: int, drop: float, mat: Material, rock := PackedByteArray()) -> ArrayMesh:
	var cv := PackedVector3Array()
	var cn := PackedVector3Array()
	var cl := PackedColorArray()                              # D1: as in _island_tile
	var ci := PackedInt32Array()
	var cw := (x1 - tx) / cc + 1
	var ch := (z1 - tz) / cc + 1
	for jz in ch:
		for jx in cw:
			var k := mini(tz + jz * cc, n - 1) * n + mini(tx + jx * cc, n - 1)
			cv.append(Vector3(-half + (k % n) + at.x, hf[k] - drop, -half + (k / n) + at.y))
			if not rock.is_empty():
				cl.append(Color(1.0, 1.0, 1.0 - rock[k] / 255.0, 1.0 - rock[n * n + k] / 255.0))
			var a := hf[maxi(k - cc, 0)]
			var b := hf[mini(k + cc, n * n - 1)]
			var u := hf[maxi(k - cc * n, 0)]
			var d := hf[mini(k + cc * n, n * n - 1)]
			cn.append(Vector3(a - b, 2.0 * cc, u - d).normalized())
	for jz in ch - 1:
		for jx in cw - 1:
			var v := jz * cw + jx
			ci.append_array([v, v + 1, v + cw + 1, v, v + cw + 1, v + cw])
	var arr2 := []
	arr2.resize(Mesh.ARRAY_MAX)
	arr2[Mesh.ARRAY_VERTEX] = cv
	arr2[Mesh.ARRAY_NORMAL] = cn
	if not cl.is_empty():
		arr2[Mesh.ARRAY_COLOR] = cl
	arr2[Mesh.ARRAY_INDEX] = ci
	var cm := ArrayMesh.new()
	cm.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr2)
	cm.surface_set_material(0, mat)
	return cm


## One of the sea's other islands (J1, data/sea.json): its ground in full-detail tiles for when
## the camera is there, and the whole island as one coarse piece for when it is far off
## (sea.json -> far). _far_islands swaps them. No cliff rocks, wall pieces or vines here.
func _other_island(i: int, mat: Material, wall_mat: Material) -> void:
	var s: Dictionary = Island.isles[i]
	var F: Dictionary = Island.sea.far
	var n: int = s.n
	var half: float = s.half
	var depth := minf(float(s.cfg.sea_depth), float(s.cfg.get("mesh_floor", s.cfg.sea_depth)))     # W1: tiles stop at mesh_floor
	var parts := PackedVector3Array()
	var hf := PackedFloat32Array()
	parts.resize(n * n)
	hf.resize(n * n)
	var sh: PackedFloat32Array = s.h
	var stw: PackedFloat32Array = s.tw
	for k in n * n:
		parts[k] = Vector3(sh[k], stw[k], 1.0)
		hf[k] = PlotField.terraced(sh[k], stw[k])
	var near := Node3D.new()
	near.name = "IslandGround_" + str(s.name)
	add_child(near)
	var rock := Cliffs.rock_map(str(s.name), n)                  # D1
	var own: Dictionary = Terraces.cells.get(i, {})              # K7
	var hf2 := terraces.know(i, {"hf": hf, "parts": parts, "n": n, "half": half, "at": s.at, "depth": depth, "rock": rock, "tiles": {}, "near": near})
	DrawnGround.know(i, hf2, rock, hf)                           # D4
	var tile := int(Island.cfg.ground.tile)
	var tz := 0
	while tz < n - 1:
		var tx := 0
		while tx < n - 1:
			var am := _island_tile(hf, parts, n, half, s.at, tx, tz, mini(tx + tile, n - 1), mini(tz + tile, n - 1), depth, mat, wall_mat, rock, own)
			if am != null and am.get_surface_count() > 0:
				var g := MeshInstance3D.new()
				g.mesh = am
				near.add_child(g)
				terraces.grounds[i].tiles[Vector2i(tx, tz)] = [g, null]
				for si in am.get_surface_count():
					other_tris += am.surface_get_array_len(si) / 3 if am.surface_get_array_index_len(si) == 0 else am.surface_get_array_index_len(si) / 3
			tx += tile
		tz += tile
	var f := MeshInstance3D.new()
	f.mesh = _island_coarse(hf2, n, half, s.at, 0, 0, n - 1, n - 1, int(F.cell), float(F.drop), mat, rock)
	terraces.grounds[i]["far"] = f
	terraces.grounds[i]["walled"] = TerraceWalls.walled(parts, n, half, s.at) if TerraceLook.on() else {}
	f.name = "IslandFar_" + str(s.name)
	f.visible = false
	add_child(f)
	other_far_tris += f.mesh.surface_get_array_index_len(0) / 3
	other_islands.append({"near": near, "far": f, "at": s.at, "half": half, "is_near": true, "name": str(s.name)})
	if not bool(s.get("stand_in", false)):
		other_grids.append([parts, n, half, s.at, near])


## J1: a fixed view of the whole sea ("sea") and one of each island ("isle-<name>"), for
## pictures (--views=) and for moving between islands: Tab / Shift+Tab, the sea key, and the
## small map (sea.json -> jump). --isle=name opens on that island.
func _island_views() -> void:
	if not (PlotField.hill and PlotField.land == "island") or Island.isles.size() <= 1:
		return
	var as_view := func(nm: String, v: Array, isle := -1) -> Dictionary:
		return {"name": nm, "isle": isle, "target": Vector3(v[0], v[1], v[2]), "yaw": float(v[3]), "pitch": float(v[4]), "dist": float(v[5]), "fov": float(v[6])}
	var isle_views := []
	for i in Island.isles.size():
		isle_views.append(as_view.call("isle-" + str(Island.isles[i].name), Island.start_view(i), i))
	var sea_view: Dictionary = as_view.call("sea", Island.sea.overview)
	views = views.duplicate()
	views.append(sea_view)
	views.append_array(isle_views)
	cam.presets = views
	cam.isle_views = isle_views
	cam.isle_open = func(i: int) -> bool: return Chart.known(str(Island.isles[i].name)) or (i == start_isle and i > 0)      # N33
	cam.sea_view = sea_view
	var J: Dictionary = Island.sea.get("jump", {})
	cam.sea_key = OS.find_keycode_from_string(str(J.get("overview_key", "M")))
	for a in OS.get_cmdline_user_args():
		for pre in ["--isle=", "--playisland="]:
			if a.begins_with(pre):
				start_isle = maxi(Island.index_of(a.trim_prefix(pre)), 0)
				cam.isle_now = start_isle
	if not bool(J.get("map_on", true)):
		return
	# the small map: the islands where they lie in the sea; a click goes there
	var layer := CanvasLayer.new()
	layer.name = "SeaMap"
	add_child(layer)
	var px := float(J.get("map_px", 150))
	var panel := Panel.new()
	panel.name = "Map"
	panel.custom_minimum_size = Vector2(px, px)
	panel.size = Vector2(px, px)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.position = Vector2(-px - float(J.map_margin[0]), -px - float(J.map_margin[1]))
	sea_map_panel = panel
	panel.self_modulate = Color(0.55, 0.75, 0.9, 0.85)
	panel.tooltip_text = "The sea. Click an island to go there (Tab: next island you have charted; %s: the whole sea)." % str(J.get("overview_key", "M"))
	layer.add_child(panel)
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for s in Island.isles:
		lo = lo.min(s.at - Vector2(s.half, s.half))
		hi = hi.max(s.at + Vector2(s.half, s.half))
	lo -= Vector2.ONE * float(J.get("map_sea", 100.0))       # (EXPLORE1: water on every side of each island, for the points of a boat)
	hi += Vector2.ONE * float(J.get("map_sea", 100.0))
	var k := (px - 8.0) / maxf(hi.x - lo.x, hi.y - lo.y)
	var off := (Vector2(px, px) - (hi - lo) * k) * 0.5
	panel.set_meta(&"to_map", [lo, k, off])                   # EXPLORE1: where a spot of the sea lies on it (helm.gd)
	for i in Island.isles.size():
		var s: Dictionary = Island.isles[i]
		var b := Button.new()
		b.text = str(s.cfg.get("name", s.name)).left(3)
		b.tooltip_text = "Go to %s" % str(s.cfg.get("name", s.name))
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 11)
		var land_half: float = s.half * 0.6
		b.position = off + (s.at - Vector2(land_half, land_half) - lo) * k
		b.size = Vector2(land_half, land_half) * 2.0 * k
		b.pressed.connect(func():
			cam.isle_now = i
			cam.set_view(isle_views[i]))
		panel.add_child(b)
		map_buttons[str(s.name)] = b
	var all := Button.new()
	all.text = "Sea"
	all.tooltip_text = "Show the whole sea"
	all.focus_mode = Control.FOCUS_NONE
	all.add_theme_font_size_override("font_size", 11)
	all.position = Vector2(4, px - 26)
	all.pressed.connect(func(): cam.set_view(sea_view))
	panel.add_child(all)
	sea_map = layer


## X3: draw every uncharted island as plain far-off land (its ground in the chart shader; its rocks,
## wall stones, vines and marks hidden; a sign over it; "?" on the small map), the rest as usual.
func _chart_look() -> void:
	if chart_mat == null:
		Chart.ready()
		chart_mat = ShaderMaterial.new()
		chart_mat.shader = load("res://shaders/chart.gdshader")
		chart_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		var FL: Dictionary = Chart.cfg.look.far_land               # v1.282: plain far-off land
		chart_mat.set_shader_parameter("haze", float(FL.haze))
		for key in ["land_grass", "land_dry", "land_rock", "land_sand", "haze_col"]:
			chart_mat.set_shader_parameter(key, Vector3(FL[key][0], FL[key][1], FL[key][2]))
	for o in other_islands:
		var nm := str(o.get("name", ""))
		var known := Chart.known(nm)
		if UnknownSea.on():                                       # FOG1: under the fog it is not there at all; once a boat has sighted it, it is drawn as it is
			known = UnknownSea.shows(nm)
			o.near.visible = known and o.is_near
			o.far.visible = known and not o.is_near
		var ov: Material = null if known or UnknownSea.on() else chart_mat
		for c in (o.near as Node3D).get_children():
			if c is MeshInstance3D:
				(c as MeshInstance3D).material_override = ov
		(o.far as MeshInstance3D).material_override = ov
		for n in chart_hide.get(nm, []):
			if is_instance_valid(n):
				(n as Node3D).visible = known
		if not known and not UnknownSea.on() and not chart_labels.has(nm):
			var S: Dictionary = Island.isles[Island.index_of(nm)]
			var lb := Label3D.new()
			lb.text = "%s\nnot yet charted" % str(S.cfg.get("name", nm)).get_slice(" (", 0)
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.fixed_size = true
			lb.pixel_size = 0.0012
			lb.font_size = int(Chart.cfg.look.get("sign_font", 26))
			lb.outline_size = 8
			lb.modulate = Color(0.95, 0.88, 0.70)
			lb.outline_modulate = Color(0.30, 0.20, 0.12)
			lb.no_depth_test = true
			lb.position = Vector3(S.at.x, 40.0, S.at.y)
			add_child(lb)
			chart_labels[nm] = lb
		if chart_labels.has(nm):
			chart_labels[nm].visible = not known and not UnknownSea.on()
		if map_buttons.has(nm):
			var mb2: Button = map_buttons[nm]
			mb2.visible = Chart.known(nm) or not UnknownSea.on()      # FOG1: the small map does not tell where it lies
			var S3: Dictionary = Island.isles[Island.index_of(nm)]
			mb2.text = str(S3.cfg.get("name", nm)).left(3) if known else "?"
			mb2.tooltip_text = ("Go to %s" if known else "%s: not yet charted (send a boat from a dock to explore it). Click to look at the old chart.") % str(S3.cfg.get("name", nm))
			mb2.modulate = Color(1, 1, 1) if known else Color(0.95, 0.85, 0.6)
	if not _crag_args.is_empty():
		_crags_rehide(_crag_args[0], _crag_args[1])


## Which of the other islands are drawn in full detail: the ones the camera is at (sea.json ->
## far). Checked every frame; a swap happens only when the camera crosses the line.
func _far_islands() -> void:
	if other_islands.is_empty() or cam == null:
		return
	var F: Dictionary = Island.sea.far
	var spots := [Vector2(cam.global_position.x, cam.global_position.z)]
	if "cur_target" in cam:
		spots.append(Vector2(cam.cur_target.x, cam.cur_target.z))
	for o in other_islands:
		if o.has("window"):                                    # WINDOW1: seen from a town's window just now
			continue
		var d := INF
		for p in spots:
			var q: Vector2 = (p - o.at).abs() - Vector2(o.half, o.half)
			d = minf(d, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length())
		var want: bool = o.is_near
		if d < float(F.near_within):
			want = true
		elif d > float(F.near_within) + float(F.margin):
			want = false
		var there := UnknownSea.shows(str(o.name))              # FOG1: not drawn at all while nobody has seen it
		if want != o.is_near or o.near.visible != (want and there) or o.far.visible != (there and not want):
			o.is_near = want
			o.near.visible = want and there
			o.far.visible = there and not want


## Fallen rocks in the water at the foot of the island's cliffs (as the valley's, v1.31).
var sea_rocks_node: Node3D = null


## K1: the sea rocks at Cala (scripts/sea_rocks.gd), one MultiMesh per model, drawn again when some are cleared.
func _sea_rocks_draw() -> void:
	SeaRocks.ready()
	if sea_rocks_node != null:
		remove_child(sea_rocks_node)                           # (out at once, so the new one gets its name)
		sea_rocks_node.queue_free()
		sea_rocks_node = null
	SeaRocks.redraw_due = false
	if not SeaRocks.on or not (PlotField.hill and PlotField.land == "island"):
		return
	SeaRocks.place()
	sea_rocks_node = Node3D.new()
	sea_rocks_node.name = "SeaRocks"
	add_child(sea_rocks_node)
	var by := {}
	for r in SeaRocks.seen():
		var k := int(r.k)
		if not by.has(k):
			by[k] = []
		by[k].append(r)
	for k in by:
		var ps = load("res://kit/props/rocks/sea_rock_%d.glb" % (k + 1))
		if ps == null:
			continue
		var inst: Node = ps.instantiate()
		var mesh: Mesh = null
		for c in inst.find_children("*", "MeshInstance3D", true, false):
			mesh = (c as MeshInstance3D).mesh
			break
		inst.free()
		if mesh == null:
			continue
		var bb := mesh.get_aabb()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = (by[k] as Array).size()
		var i := 0
		for r in by[k]:
			var wide := maxf(bb.size.x, bb.size.z)
			var b := Basis(Vector3.UP, float(r.yaw)).scaled(Vector3(float(r.s) / wide, float(r.h) / maxf(bb.size.y, 0.01), float(r.s) / wide))
			mm.set_instance_transform(i, Transform3D(b, Vector3((r.p as Vector2).x, float(r.y) - bb.position.y * float(r.h) / maxf(bb.size.y, 0.01), (r.p as Vector2).y)))
			i += 1
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _sea_rock_mat()
		sea_rocks_node.add_child(mi)
	if OS.get_cmdline_user_args().has("--timing"):
		print("Sea rocks: %d placed, %d standing, %d cleared %s" % [SeaRocks.all.size(), SeaRocks.standing().size(), SeaRocks.cleared.size(), str(SeaRocks.cleared.values())])


var _srm: StandardMaterial3D = null


func _sea_rock_mat() -> StandardMaterial3D:
	if _srm == null:
		_srm = StandardMaterial3D.new()
		_srm.vertex_color_use_as_albedo = true
		var c: Array = Cliffs.S().stones.sea if Cliffs.solid() and TerraceLook.on() else SeaRocks.cfg.get("colour", [0.58, 0.53, 0.47])   # D1: of the cliffs' stone
		_srm.albedo_color = Color(c[0], c[1], c[2])
		_srm.roughness = 0.92
		if boulder_mat and boulder_mat.albedo_texture:          # the boulders' own rock picture, if they have one
			_srm.albedo_texture = boulder_mat.albedo_texture
			_srm.uv1_triplanar = boulder_mat.uv1_triplanar
			_srm.uv1_scale = boulder_mat.uv1_scale
	return _srm


func _island_boulders() -> void:
	var B: Dictionary = PlotField.V.boulders
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	SeaWash.boulders.clear()
	var mbs := {}                                            # X3: one mesh per island, so an uncharted one can hide its rocks
	var aside := MeshBuilder.new()                           # D1: never shown (the other rocks stay as they were)
	for S in Island.isles:                                   # V3: every island, the home island first (its rocks are unchanged)
		if not (S.cfg as Dictionary).has("boulders"):
			continue
		var I: Dictionary = S.cfg.boulders
		var mb := MeshBuilder.new()
		mbs[str(S.name)] = mb
		for i in int(I.tries):
			var p := (S.at as Vector2) + Vector2(rng.randf_range(-float(S.half), float(S.half)), rng.randf_range(-float(S.half), float(S.half)))
			var c := Island.coast(p.x, p.y)
			if c > 0.5 or c < -5.0:
				continue                                         # only in the water's edge
			if SeaRocks.covers(p, float(SeaRocks.cfg.get("boulder_margin", 15.0))):
				continue                                         # K1: the new sea rocks take their place here
			var inl := p - Island.seaward(p.x, p.y) * 12.0
			if PlotField.height(inl.x, inl.y) < float(I.above_height):
				continue                                         # beaches and the low shore stay clear
			var r := lerpf(float(B.size_from), float(B.size_to), pow(rng.randf(), 2.0))
			var y := maxf(PlotField.height(p.x, p.y), -0.6)
			var g := rng.randf_range(0.30, 0.46)
			if y < 0.1:
				SeaWash.boulders.append([p, r])
			var hangs := Cliffs.solid() and y > 2.0          # D1: it would stick to a sheer wall of rock
			(aside if hangs else mb).rock("boulder", Vector3(p.x, y + r * 0.2, p.y), Vector3(r, r * rng.randf_range(0.5, 0.8), r * rng.randf_range(0.7, 1.1)),
				Color(g * 1.08, g, g * 0.9), rng, 0.0, Basis(Vector3.UP, rng.randf() * TAU))
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.roughness = 0.95
	boulder_mat = bm
	_rock_look()
	for nm in mbs:
		var mi := MeshInstance3D.new()
		mi.mesh = (mbs[nm] as MeshBuilder).commit({"boulder": bm})
		mi.name = "Boulders" if nm == str(Island.isles[0].name) else "Boulders_" + str(nm)
		add_child(mi)
		chart_hide[str(nm)] = (chart_hide.get(str(nm), []) as Array) + [mi]
		_chart_v = -1


## K7: the player has built a terrace wall, or taken one away: the rings and tints that cross that ground lie on it again.
var _mark_rings := {}                     # island -> [[the drawn rings of one kind, what they were made of, their colours, the places], ...]


func marks_on_new_ground(i: int, r: Rect2) -> void:
	for M in _mark_rings.get(i, []):
		if (M[3] as Array).any(func(q): return r.grow(float(q.radius) + 1.0).has_point(q.at)):
			_mark_on_new_ground(M, r)


func _mark_on_new_ground(M: Array, r: Rect2) -> void:
	var changed := false
	var mb: MeshBuilder = M[1]
	for sort in mb.surf:
		var v: PackedVector3Array = mb.surf[sort].v
		for k in v.size():
			if r.has_point(Vector2(v[k].x, v[k].z)):
				var y := PlotField.height(v[k].x, v[k].z) + 0.12 if sort == "tint" else maxf(PlotField.height(v[k].x, v[k].z), 0.0) + 0.25
				changed = changed or absf(y - v[k].y) > 1e-3
				v[k].y = y
		mb.surf[sort].v = v
	if changed:
		(M[0] as MeshInstance3D).mesh = mb.commit(M[2])


## Signs over the island's resources and springs (I1): a word on a coloured disc that always
## faces the camera, and a tint on the ground for woods (trees are parked).
func _island_marks() -> void:
	var M: Dictionary = Island.cfg.marks
	var root := Node3D.new()
	root.name = "IslandMarks"
	add_child(root)
	var list := Island.resources().filter(func(r) -> bool: return MapLayers.marked(str(r.kind)))      # RINGS1: fish is never marked
	Households.ready()
	for q in Households.cfg.springs.get("island", []):
		list.append({"kind": "spring", "at": Vector2(q[0], q[1]), "radius": 0.0})
	for q in Island.springs():                              # the other islands' own springs (J1)
		list.append({"kind": "spring", "at": q, "radius": 0.0})
	var mbs := {}                                            # X3: one mesh of rings and tints per island (RINGS1: and per kind: [island, kind])
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color(M.woods_tint[0], M.woods_tint[1], M.woods_tint[2], M.woods_tint[3])
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var ring_mats := {"tint": tint}
	for r in list:
		var at: Vector2 = r.at
		var r_isle := maxi(Island.which_at(at), 0)
		if not mbs.has([r_isle, str(r.kind)]):
			mbs[[r_isle, str(r.kind)]] = MeshBuilder.new()
		var mb: MeshBuilder = mbs[[r_isle, str(r.kind)]]
		var y := maxf(PlotField.height(at.x, at.y), 0.0)
		var col := Color(M.colours[r.kind][0], M.colours[r.kind][1], M.colours[r.kind][2])
		var lbl := Label3D.new()
		lbl.text = str(M.letters[r.kind])
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.fixed_size = true
		lbl.pixel_size = 0.0011
		lbl.font_size = int(M.get("font", 20))
		lbl.outline_size = 7
		lbl.modulate = Color(1, 1, 1)
		lbl.no_depth_test = true                            # with the depth test on, the ground cut letters in half
		lbl.outline_modulate = col.darkened(0.45)
		lbl.position = Vector3(at.x, y + float(M.height), at.y)
		lbl.visibility_range_end = float(M.show_within)
		lbl.set_meta("isle", str(Island.isles[r_isle].name))
		lbl.set_meta("layer", "springs" if r.kind == "spring" else "resources")   # overnight 5: Map layers
		lbl.set_meta("kind", str(r.kind))
		root.add_child(lbl)
		map_signs.append(lbl)
		_map_icon(root, r, Vector3(at.x, y + float(M.height), at.y), col, str(Island.isles[r_isle].name))
		if float(r.radius) > 0.0 and r.kind != "woods" and r.kind != "vines":      # a thin ring on the ground (or the water) round the place
			var segs2 := 48
			for isg in segs2:
				var q2 := []
				for c in [[0.0, isg], [0.7, isg], [0.7, isg + 1], [0.0, isg + 1]]:
					var a2: float = TAU * float(c[1]) / segs2
					var p2: Vector2 = at + Vector2(cos(a2), sin(a2)) * (float(r.radius) - float(c[0]))
					q2.append(Vector3(p2.x, maxf(PlotField.height(p2.x, p2.y), 0.0) + 0.25, p2.y))
				mb.quad(r.kind, q2[0], q2[1], q2[2], q2[3], Vector3.UP)
			if not ring_mats.has(r.kind):
				var rm := StandardMaterial3D.new()
				rm.albedo_color = Color(col.r, col.g, col.b, 0.7)
				rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				ring_mats[r.kind] = rm
		if r.kind == "woods":                                # the wooded ground: a tint draped over the slope
			var rad := float(r.radius)
			var rings := 6
			var segs := 28
			for ir in rings:
				for isg in segs:
					var q := []
					for c in [[ir, isg], [ir + 1, isg], [ir + 1, isg + 1], [ir, isg + 1]]:
						var rr: float = rad * c[0] / rings
						var a: float = TAU * c[1] / segs
						var p := at + Vector2(cos(a), sin(a)) * rr * (0.85 + 0.15 * sin(a * 3.0 + at.x))
						q.append(Vector3(p.x, PlotField.height(p.x, p.y) + 0.12, p.y))
					mb.quad("tint", q[0], q[1], q[2], q[3], Vector3.UP)
	for ik in mbs:
		var k := int(ik[0])
		if (mbs[ik] as MeshBuilder).surf.is_empty():           # (vines and springs have a sign only)
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = (mbs[ik] as MeshBuilder).commit(ring_mats)
		_mark_rings.get_or_add(k, []).append([mi, mbs[ik], ring_mats, list.filter(func(r): return float(r.radius) > 0.0 and str(r.kind) == ik[1] and maxi(Island.which_at(r.at), 0) == k)])
		mi.name = "Marks_%s_%d" % [ik[1], k]
		root.add_child(mi)
		var kn := str(Island.isles[k].name)
		chart_hide[kn] = (chart_hide.get(kn, []) as Array) + [mi]
		_chart_v = -1
		mi.set_meta("layer", "resources")                     # overnight 5: the rings and woods tint
		mi.set_meta("kind", ik[1])
		mi.set_meta("isle", kn)
	terrace_icons()                                          # K7, step 4: (a loaded game has some already)
	# a sign hides when the ground stands between it and the camera (checked four times a second)
	var tick := Timer.new()
	tick.wait_time = 0.25
	tick.autostart = true
	root.add_child(tick)
	var look := func() -> void:
		if cam == null:
			return
		var from := cam.global_position
		var signs := MapLayers.signs_at(float(cam.cur_dist)) > 0.01   # v1.404: gone when the round icons are well in (_map_fade)
		for cn in chart_labels:                                 # v1.282: the "not yet charted" signs follow the clean view
			if is_instance_valid(chart_labels[cn]):
				(chart_labels[cn] as Node3D).visible = not Chart.known(str(cn)) and MapLayers.shown("resources") and not UnknownSea.on()
		for c in root.get_children():
			if c is MeshInstance3D and c.has_meta("layer"):
				(c as Node3D).visible = MapLayers.near(str(c.get_meta("layer")), str(c.get_meta("kind"))) and Chart.known(str(c.get_meta("isle")))
			var l := c as Label3D
			if l == null:
				continue
			if not signs or not MapLayers.near(str(l.get_meta("layer", "resources")), str(l.get_meta("kind"))):
				l.visible = false
				continue
			var seen := true
			for i in range(1, 12):
				var p := from.lerp(l.position, i / 12.0)
				if PlotField.height(p.x, p.z) > p.y + 0.5:
					seen = false
					break
			l.visible = seen and UnknownSea.open_at(str(l.get_meta("isle", "")), Vector2(l.position.x, l.position.z))   # X3: nothing marked on an uncharted island (EXPLORE1: but what a boat has seen of it)
	tick.timeout.connect(look)
	look.call_deferred()


## v1.404: the round icons come in and the word signs go as the camera draws back, frame by frame and so without steps (data/map_layers.json).
## The icons go by the ticks in the Map layers panel alone, not by the tool in hand (Adam, 26 Dec 2026).
var map_signs: Array = []
var _faded := []                     # all that decides it, as it was when they were last set


func _map_fade() -> void:
	if cam == null or map_icons.is_empty():
		return
	var far := MapLayers.icons_at(float(cam.cur_dist))
	var signs := MapLayers.signs_at(float(cam.cur_dist))
	var size := MapLayers.icon_size(float(cam.cur_dist))
	var now := [far, signs, size, MapLayers.version, Chart.version, UnknownSea.version if not UnknownSea.all_known() else 0]
	if now == _faded:
		return
	_faded = now
	for sp: Sprite3D in map_icons:
		sp.visible = far > 0.004 and MapLayers.ticked(str(sp.get_meta("layer"))) and UnknownSea.open_at(str(sp.get_meta("isle", "")), Vector2(sp.position.x, sp.position.z))
		if sp.visible:
			sp.modulate.a = far
			sp.scale = Vector3.ONE * size
	for l: Label3D in map_signs:
		l.transparency = 1.0 - signs


## The picture of a kind of spot as a round icon with a rim in the spot's colour; made once for each kind.
static var _discs := {}


static func map_disc(kind: String, col: Color) -> Texture2D:
	if _discs.has(kind):
		return _discs[kind]
	MapLayers.ready()
	var n := int(MapLayers.cfg.disc_px)
	var file := str((MapLayers.cfg.icon_files as Dictionary).get(kind, ""))
	var src: Image = null
	if file != "" and ResourceLoader.exists(file):
		src = (load(file) as Texture2D).get_image()
		if src.is_compressed():
			src.decompress()
		src.clear_mipmaps()
		src.convert(Image.FORMAT_RGBA8)
		src.resize(n, n, Image.INTERPOLATE_CUBIC)
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var ground := Color(0.93, 0.89, 0.8).lerp(Color(col.r, col.g, col.b), 0.35)
	var rim := col.darkened(0.45)
	var half := (n - 1) * 0.5
	for yy in n:
		for xx in n:
			var d := Vector2(xx - half, yy - half).length() * 64.0 / n            # as on a disc 64 across
			if d > 32.0:
				continue
			var c := rim
			if d < 28.5:
				c = ground
				if src != null:
					var ic := src.get_pixel(clampi(roundi(half + (xx - half) * 1.25), 0, n - 1), clampi(roundi(half + (yy - half) * 1.25), 0, n - 1))
					c = c.lerp(Color(ic.r, ic.g, ic.b), ic.a)
				c = c.lerp(rim, smoothstep(27.5, 28.5, d))
			c.a = 1.0 - smoothstep(31.0, 32.0, d)
			img.set_pixel(xx, yy, c)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	_discs[kind] = ImageTexture.create_from_image(img)
	return _discs[kind]


## Overnight 5: a resource spot's round map icon, seen when zoomed out (Map layers).
var map_icons: Array = []


func _map_icon(root: Node3D, r: Dictionary, at: Vector3, col: Color, isle: String) -> void:
	var sp := Sprite3D.new()
	sp.texture = map_disc(str(r.kind), col)
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.pixel_size = float(MapLayers.cfg.icon_px) * 64.0 / float(MapLayers.cfg.disc_px)
	sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.fixed_size = true
	sp.no_depth_test = true
	sp.render_priority = 5
	sp.position = at + Vector3(0, 4.0, 0)
	var nm := str((Island.cfg.marks.get("letters", {}) as Dictionary).get(r.kind, str(r.kind).capitalize()))
	if r.has("origin") and str(r.get("origin", "")) != "":
		nm += " (%s)" % str(r.origin)
	var rich := bool(r.get("rich", false)) or str(r.get("origin", "")).to_lower().contains("portoro")
	sp.set_meta("label", ("♛ " if rich else "") + nm + ((" — " + str(MapLayers.cfg.rich)) if rich else ""))
	sp.set_meta("layer", "springs" if r.kind == "spring" else "resources")
	sp.set_meta("isle", isle)
	sp.visible = false
	root.add_child(sp)
	map_icons.append(sp)


## K7, step 4: the player's planted terraces have an icon on the map as the island's own spots have. Walls planted alike that stand close to one
## another (rows up a hill) share one, over the longest of them. Set again when a wall comes, goes or is replanted (scripts/terrace_view.gd).
var _own_icons: Array = []


func terrace_icons() -> void:
	var root := get_node_or_null("IslandMarks") as Node3D
	if root == null:
		return
	for sp in _own_icons:
		map_icons.erase(sp)
		(sp as Node).queue_free()
	_own_icons = []
	_faded = []
	var left := Terraces.walls.filter(func(w) -> bool: return Terraces.is_crop(str(w.crop)))
	left.sort_custom(func(a, b) -> bool: return float(a.len) > float(b.len) or (float(a.len) == float(b.len) and int(a.id) < int(b.id)))
	var done := []                                            # [middle, crop]
	for w in left:
		var mid: Vector2 = w.line[w.line.size() / 2]
		if done.any(func(d) -> bool: return d[1] == w.crop and mid.distance_to(d[0]) < float(Terraces.cfg.crops.one_icon)):
			continue
		done.append([mid, w.crop])
		var c: Array = Island.cfg.marks.colours[w.crop]
		_map_icon(root, {"kind": w.crop}, Vector3(mid.x, PlotField.height(mid.x, mid.y) + float(Island.cfg.marks.height), mid.y), Color(c[0], c[1], c[2]), str(Island.isles[w.isle].name))
		_own_icons.append(map_icons[-1])
	for s in SaltPans.list:                                    # O14: and his salt pans
		_map_icon(root, {"kind": "salt"}, Vector3(s.at.x, float(s.y) + float(Island.cfg.marks.height), s.at.y), Color(0.86, 0.9, 0.92), str(Island.isles[s.isle].name))
		_own_icons.append(map_icons[-1])


## Overnight 5: the name of the map icon under the mouse, or "".
func map_icon_under(pos: Vector2) -> String:
	if cam == null:
		return ""
	var best := ""
	var bd := float(MapLayers.cfg.get("hover_px", 26)) * MapLayers.icon_size(float(cam.cur_dist))
	for sp in map_icons:
		if not is_instance_valid(sp) or not (sp as Sprite3D).visible or (sp as Sprite3D).modulate.a < 0.3:
			continue
		var p3: Vector3 = (sp as Sprite3D).global_position
		if (cam as Camera3D).is_position_behind(p3):
			continue
		var d := (cam as Camera3D).unproject_position(p3).distance_to(pos)
		if d < bd:
			bd = d
			best = str(sp.get_meta("label", ""))
	return best


## The numbers of data/water.json, onto a water material (v1.39).
func _water_numbers(m: ShaderMaterial) -> void:
	if wcfg.is_empty():
		wcfg = JSON.parse_string(FileAccess.open("res://data/water.json", FileAccess.READ).get_as_text())
	if OS.get_cmdline_user_args().has("--nosea3") or not bool(wcfg.get("sea3", {}).get("on", true)):
		sea3_look = false
		Sea.bend_on = false
	for key in ["deep_at", "lagoon_mix", "foam_width"]:
		m.set_shader_parameter(key, float(wcfg[key]))
	for key in ["lagoon_colour", "foam_colour"]:
		m.set_shader_parameter(key, Color(wcfg[key][0], wcfg[key][1], wcfg[key][2]))
	m.set_shader_parameter("bed_tex", load("res://textures/pebbles_c.jpg"))
	var FL: Dictionary = wcfg.get("floor", {}).duplicate()   # W2: the painted floor
	for key in wcfg.get("soft", {}):                         # soft shore: its numbers go to the water shader the same way
		if key.begins_with("soft_"):
			FL[key] = wcfg.soft[key]
	for key in wcfg.get("close", {}):                        # close-up water likewise
		if not key.begins_with("_") and key != "pebble_mix":
			FL[key] = wcfg.close[key]
	for key in FL:
		var fv = FL[key]
		if key.begins_with("_"):
			continue
		if fv is String:
			m.set_shader_parameter(key, load("res://textures/" + fv))
		elif fv is Array and fv.size() == 2:
			m.set_shader_parameter(key, Vector2(fv[0], fv[1]))
		elif key == "boat_cloud":                            # SHADOW1: numbers too, no colour
			m.set_shader_parameter(key, Vector3(fv[0], fv[1], fv[2]))
		elif fv is Array and fv.size() == 3:                 # (V1: bed_mean is a number to divide by, no colour: as a Color it would arrive as 0)
			m.set_shader_parameter(key, Vector3(fv[0], fv[1], fv[2]) if key == "bed_mean" else Color(fv[0], fv[1], fv[2]))
		elif key == "floor_steps":
			m.set_shader_parameter(key, int(fv))
		else:
			m.set_shader_parameter(key, float(fv))
	if "--twoshadows" in OS.get_cmdline_user_args():          # SHADOW1: as before it
		m.set_shader_parameter("boat_one", 0.0)
	for key in ["rough", "gloss"]:                           # (soft: the rolling sea is steep, and a sharp mirror shows the painted sky as hard-edged blots)
		m.set_shader_parameter(key, float(wcfg.rolling[key]))
	SeaMend.numbers(m, wcfg)                                 # V12
	SeaBeds.numbers(m, wcfg)                                 # SEA2, V12b: the floor at Cala and the net of light
	m.set_shader_parameter("foam_age_tex", load("res://textures/foam_age.png"))
	m.set_shader_parameter("ripple_short_tex", load("res://textures/ripple_short_n.png"))
	var S3: Dictionary = wcfg.get("sea3", {})                # sea round one: its numbers, all as sea3_<key>
	for key in S3:
		var v3 = S3[key]
		if key.begins_with("_") or key == "on":
			continue
		if v3 is Array and v3.size() == 3:
			m.set_shader_parameter("sea3_" + key, Vector3(v3[0], v3[1], v3[2]) if key == "absorb" else Color(v3[0], v3[1], v3[2]))
		elif v3 is Array:
			m.set_shader_parameter("sea3_" + key, Vector2(v3[0], v3[1]))
		else:
			m.set_shader_parameter("sea3_" + key, float(v3))
	var S1: Dictionary = wcfg.get("sea1", {})                # SEA1: its numbers, all as sea1_<key>
	for key in S1:
		var sv = S1[key]
		if key.begins_with("_") or key == "on":
			continue
		if sv is Array and sv.size() == 3:
			m.set_shader_parameter("sea1_" + key, Vector3(sv[0], sv[1], sv[2]) if key == "absorb" else Color(sv[0], sv[1], sv[2]))
		elif sv is Array and sv.size() == 2:
			m.set_shader_parameter("sea1_" + key, Vector2(sv[0], sv[1]))
		else:
			m.set_shader_parameter("sea1_" + key, float(sv))
	var D: Dictionary = wcfg.get("depth", {})                # W1: the sea by depth
	for key in D:
		var v = D[key]
		if key.begins_with("_"):
			continue
		var sk: String = "depth_" + key if key in ["far", "absorb", "path"] else key
		if v is Array and v.size() == 3:
			m.set_shader_parameter(sk, Vector3(v[0], v[1], v[2]) if key == "absorb" else Color(v[0], v[1], v[2]))
		elif v is Array and v.size() == 2:
			m.set_shader_parameter(sk, Vector2(v[0], v[1]))
		else:
			m.set_shader_parameter(sk, float(v))
	for key in wcfg.waves:
		if key != "_about":
			m.set_shader_parameter(key, float(wcfg.waves[key]))


## Work out where the water meets the land (scripts/shore_map.gd) and hand the map to the sea's
## material. Run once the scene is built.
func _shore_bake() -> void:
	var sea := get_node_or_null("Sea")
	if valley_water and sea:
		var cell := float(wcfg.cell_valley)
		var sz := float(PlotField.V.get("shore_z", 58.0))
		var r: Dictionary
		if PlotField.land == "island":                      # the whole island, with a margin of sea
			var side := Island.half * 2.0 + 64.0
			var skip := [sea, field, get_node_or_null("IslandFar")]
			for o in other_islands:
				skip.append(o.far)
			r = ShoreMap.build(self, 0.0, Vector2(-side * 0.5, -side * 0.5), Vector2i(int(side / cell), int(side / cell)), cell, skip)
			if Island.isles.size() > 1:
				# several islands (J1): each one's shore is worked out on its own square and the
				# squares are put side by side in one map (Island.pack), the home island's first
				var pk := Island.pack(1)
				var mg := float(Island.sea.get("shore_margin", 32.0))
				var whole := Image.create(int(pk.size.x / cell), int(pk.size.y / cell), false, Image.FORMAT_RF)
				whole.fill(Color(1000.0, 0, 0))
				whole.convert(Image.FORMAT_RH)
				whole.blit_rect(r.img, Rect2i(0, 0, r.img.get_width(), r.img.get_height()), Vector2i.ZERO)
				var lines: int = r.lines
				var ms: int = r.ms
				for i in range(1, Island.isles.size()):
					var isl: Dictionary = Island.isles[i]
					var sd2: float = 2.0 * (float(isl.half) + mg)
					var lo: Vector2 = isl.at - Vector2(sd2, sd2) * 0.5
					var ri := ShoreMap.build(self, 0.0, lo, Vector2i(int(sd2 / cell), int(sd2 / cell)), cell, skip)
					var to: Vector2 = (lo + isl.shift[1] - pk.lo) / cell
					whole.blit_rect(ri.img, Rect2i(0, 0, ri.img.get_width(), ri.img.get_height()), Vector2i(int(round(to.x)), int(round(to.y))))
					lines += int(ri.lines)
					ms += int(ri.ms)
				r = {"tex": ImageTexture.create_from_image(whole), "img": whole, "lines": lines, "ms": ms,
					"rect": Vector4(pk.lo.x, pk.lo.y, 1.0 / pk.size.x, 1.0 / pk.size.y)}
				PlotField.maps_to_shader(valley_water, 1)
				if valley_sea:
					valley_sea.map_spot = func(p: Vector2) -> Vector2: return Island.to_map(p, 1)
		else:
			r = ShoreMap.build(self, 0.0, Vector2(-512.0, sz - 40.0), Vector2i(int(1024.0 / cell), int(128.0 / cell)), cell, [sea, field])
		valley_water.set_shader_parameter("shore_tex", r.tex)
		valley_water.set_shader_parameter("shore_rect", r.rect)
		if PlotField.land == "island":                      # W1: the sea floor's height, laid out as the shore map
			var t0 := Time.get_ticks_msec()
			var dtex := _depth_bake((r.img as Image).get_width(), (r.img as Image).get_height())
			valley_water.set_shader_parameter("depth_tex", dtex)
			valley_water.set_shader_parameter("isle_plan", SeaBeds.plans(dtex.get_width(), dtex.get_height()))      # V13: beds and lanes along every shore
			valley_water.set_shader_parameter("net_ways", SeaBeds.ways(dtex.get_width(), dtex.get_height()))       # KA10: which way the net of light runs
			valley_water.set_shader_parameter("soft_depth_tex", SeaWash.soft_depth(dtex.get_image(), float(wcfg.get("sea3", {}).get("_spread", 14.0))))
			shore_rect_now = r.rect
			SeaWash.fresh()
			ShoreWaves.start(r.rect, wcfg.get("live", {}), dtex, wcfg.get("fronts", {}))       # V14
			depth_ready = true
			if OS.get_cmdline_user_args().has("--timing"):
				print("Depth map (island): ", Time.get_ticks_msec() - t0, " ms")
		if valley_sea:
			valley_sea.set_shore(r.img, r.rect)
		if PlotField.land == "island":
			_mirror_begin(r)                                   # MIRROR1
		if OS.get_cmdline_user_args().has("--timing"):
			print("Shore map (valley): ", r.lines, " lines, ", r.ms, " ms")
	_shore_switch()


## MIRROR1: calm water near land mirrors what stands beside it (sea_mirror.gd). r: the shore map.
func _mirror_begin(r: Dictionary) -> void:
	var was := get_node_or_null("SeaMirror")
	if was != null:
		remove_child(was)
		was.queue_free()
	if not Quality.can():
		return
	var M := SeaMirror.numbers()
	var mirror := SeaMirror.new()
	mirror.setup(valley_water, SeaMirror.squares(Island.isles, r.img, (valley_water.get_shader_parameter("depth_tex") as Texture2D).get_image(), r.rect,
			func(p: Vector2) -> Vector2: return Island.to_map(p, 1), float(M.tile), float(M.land[1])))
	add_child(mirror)


var sea_due := LightSet.SEA            # LIGHT3: how strong and how bright the sea's own colours are at this hour (main.gd _apply_time)
var _sea_lit := LightSet.SEA           # how the sea's colours were last given (LightSet.SEA: as in data/water.json)


## LIGHT3: the light by day takes some strength out of all colours; the sea's own get theirs back, at the hours light.json says. Only numbers, given when they change.
func _sea_light() -> void:
	var by := sea_due
	if by.is_equal_approx(_sea_lit):
		return
	_sea_lit = by
	for k in ["shallow", "deep"]:
		var c = (wcfg.get("sea3", {}) as Dictionary).get(k)
		if c != null:
			valley_water.set_shader_parameter("sea3_" + k, LightSet.sea_colour(Color(c[0], c[1], c[2]), by, k == "deep"))


## Ocean run W2: what the painted sea floor needs every frame: the direction of the sun, and the
## boats riding the island's sea nearest the camera (up to 16) for their shadows on the floor.
## Each boat is the float the sea already keeps (scripts/sea.gd): its place, the way its hull
## points (its own z axis) and the hull's half length and half width.
func _floor_light() -> void:
	if valley_water == null:
		return
	if sun:                                                 # W2 floor and W3 glitter
		valley_water.set_shader_parameter("sun_dir", sun.global_transform.basis.z.normalized())
		var up := clampf(sun.light_energy / maxf(float(base.get("sun", 1.0)), 0.01), 0.0, 1.0) if sun.visible else 0.0      # sea round one: no sun glitter at night
		valley_water.set_shader_parameter("sea3_sun", Vector3(sun.light_color.r, sun.light_color.g, sun.light_color.b) * up)
	if sky_due.has("hor_col"):                              # V12: the clear sky the water mirrors at a slant (the hour's own colours: V2 paints the sky itself less often)
		valley_water.set_shader_parameter("sky_clear", (sky_due.hor_col as Color).lerp(sky_due.top_col, float((wcfg.get("mend", {}) as Dictionary).get("sky_high", 0.45))))
	_sea_light()
	if not depth_ready:
		return
	if valley_sea == null:
		return
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	var near := []
	var planes := LessPainting.view_planes(cam)
	for f in valley_sea.floats:
		var nv = f.node
		if not is_instance_valid(nv) or not (nv as Node3D).is_visible_in_tree():
			continue
		var nd: Node3D = nv
		var p := nd.global_position
		if not planes.is_empty() and LessPainting.outside(planes, p, 40.0):
			continue                                          # HI1: its shadow on the sea floor cannot be in the picture
		near.append([Vector2(p.x - eye.x, p.z - eye.z).length_squared(), nd, f])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var pos := []
	var size := []
	var rigs := []                                             # SHADOW1
	var to_sun := sun.global_transform.basis.z.normalized() if sun else Vector3.UP
	for i in mini(near.size(), 16):
		var nd: Node3D = near[i][1]
		var z := nd.global_transform.basis.z
		var d := Vector2(z.x, z.z)
		d = d.normalized() if d.length() > 0.001 else Vector2(0, 1)
		pos.append(Vector4(nd.global_position.x, nd.global_position.z, d.x, d.y))
		size.append(Vector2(float(near[i][2].half_len), float(near[i][2].half_wid)))
		rigs.append(BoatShade.of(near[i][2], nd, to_sun, get_process_delta_time()))
	valley_water.set_shader_parameter("shadow_count", pos.size())
	if OS.get_cmdline_user_args().has("--timing") and Engine.get_process_frames() % 120 == 1:
		print("Floor light: sun towards %s, %d boat shadows" % [sun.global_transform.basis.z.normalized() if sun else Vector3.ZERO, pos.size()])
	if pos.size() > 0:
		valley_water.set_shader_parameter("shadow_boats", pos)
		valley_water.set_shader_parameter("shadow_size", size)
		valley_water.set_shader_parameter("shadow_rig", rigs)


## Ocean run W1: the sea floor's height (metres, under 0 = under water) for every square of the shore
## map, in the same layout (one 1 m square per pixel; each island's square with sea.json's
## shore_margin of sea round it, packed as Island.pack(1)). Each island's depth file
## (data/islands/<name>_floor.bin, made by tools/island/sea_floor.py) covers exactly that square;
## an island without one (a stand-in) uses its own height grid. Elsewhere: the flat sea bed.
func _depth_bake(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RF)
	img.fill(Color(-float(Island.cfg.sea_depth), 0, 0))
	img.convert(Image.FORMAT_RH)
	var mg := float(Island.sea.get("shore_margin", 32.0))
	var lo0 := Vector2(-(Island.half + mg), -(Island.half + mg))
	for i in Island.isles.size():
		var isl: Dictionary = Island.isles[i]
		var hw: float = float(isl.half) + mg
		var side := int(round(2.0 * hw))
		var sq: Image = null
		var path := "res://data/islands/%s_floor.bin" % str(isl.name)
		if Island.sea_shelf() and FileAccess.file_exists("res://data/islands/%s_sea1_floor.bin" % str(isl.name)):
			path = "res://data/islands/%s_sea1_floor.bin" % str(isl.name)   # SEA1: the gentler shallows round Cala
		if FileAccess.file_exists(path):
			var bytes := FileAccess.get_file_as_bytes(path)
			if bytes.size() == side * side * 2:
				sq = Image.create_from_data(side, side, false, Image.FORMAT_RH, bytes)
			else:
				push_warning("%s is %d bytes; a %d x %d map was wanted (shore_margin changed? run tools/island again)" % [path, bytes.size(), side, side])
		var at: Vector2 = (isl.at as Vector2) - Vector2(hw, hw)
		if sq == null:                                   # a stand-in: its own grid, inside the margin
			var m: int = isl.n
			sq = Image.create_from_data(m, m, false, Image.FORMAT_RF, (isl.h as PackedFloat32Array).to_byte_array())
			sq.convert(Image.FORMAT_RH)
			at += Vector2(mg, mg)
		var to: Vector2 = at + (isl.shift[1] as Vector2) - lo0 if Island.isles.size() > 1 else at - lo0
		img.blit_rect(sq, Rect2i(0, 0, sq.get_width(), sq.get_height()), Vector2i(int(round(to.x)), int(round(to.y))))
	return ImageTexture.create_from_image(img)


## The stone and quay run: one of its switches was pressed in Test tools.
## L1: the hillside's switch, for the ground and the grass on it. The shrubs and stones follow at the next redraw.
var hill_grass: HillGrass


func _hill_switched() -> void:
	if hill_grass == null:
		return
	var yes := StoneRun.on("hill") and PlotField.hill and PlotField.land == "island"
	HillGrass.ground_look(hill_grass.ground_mat, yes)
	hill_grass.visible = yes and GroundCover.on
	RenderingServer.global_shader_parameter_set("wall_broken", 1.0 if StoneRun.on("hill") else 0.0)   # L2
	if not hill_grass.visible:
		hill_grass.clear()


func _stone_switched(what: String) -> void:
	if what == "sail_gozzo" and field:                         # T4: every sailing gozzo is drawn again
		field.redraw_big_boats()
	if what == "rooms":                                        # V11
		WindowRooms.switched()
	if what == "hoist" and field:                              # T3-hoist: every boat that carries goods is drawn again
		field.redraw_big_boats()
	if what == "big_boats" and field:                          # T1: every tartana and leudo is drawn again
		field.redraw_big_boats()
		field.services_changed()                               # and the one on the stocks at the boatyard
		field.refresh()
	if what in ["gozzo", "net", "tarnet", "beach_haul", "toss"] and field:                     # H1, H2, T5: the fishing boats are drawn again
		if valley_sea:
			valley_sea.process_priority = 1 if GozzoNew.on() else 0
		if what == "beach_haul":                                  # P2: and their courses begin elsewhere
			field.moorings().refresh()
			field._land_ways.clear()                                 # (the crew's way round the bow)
			field.services_changed()                                 # and a ramp has its winch, or its old capstan
		field._boats_sig = ""
		field._draw_boats()
	if what == "boat_ramp" and field:                          # Y6: ramps and quays are drawn again; a tossed loop lies as high as the new stone wants it
		field.services_changed()
		field.refresh()
		field._boats_sig = ""
		field._draw_boats()
	if what == "hill" and field:
		_hill_switched()
		field.refresh()
	if what in ["use", "use2"] and hill_grass != null:                   # LOOK2
		hill_grass.cover.use.work()
		hill_grass.cover.replant()
	if what == "plants" and hill_grass != null:                # X3: the same places with the other plants on them
		hill_grass.cover.replant()
	if what == "cliffs" and field:                             # C1, C2
		if terrace_walls != null:
			terrace_walls.again()
			for tw4 in terrace_walls_more:
				tw4.again()
		_rock_look()
		if not _crag_args.is_empty():
			_crags_rehide(_crag_args[0], _crag_args[1])
			(_crag_args[1] as GroundCover).replant()             # D4: without the rock the ground stands, and the plants on it
			if field.trees != null:
				field.trees.rehide()
	if what in ["stairs", "lowstep"] and field:                # X1, X2: only the steps at the doors are drawn again, with the goods that stand beside them, and people find their way over them
		field._draw_steps()
		field._draw_trade_props()
		if field.movers:
			field.movers.dirty = true
		field.live_view._sig_ways = ""
	if what == "softfoot" and field:                           # V10: only what lies at the foot of the walls
		field._draw_house_feet()
		field._draw_lanes()                                     # Y3: and the edges of the paving
		field._draw_yards()                                     # and the ground of the yards
	if what == "weave":
		_shore_switch()
	if what == "fog":                                          # FOG1: the chart, the signs and the cards ask again too
		Chart.version += 1
	if what == "rain_now" and cloud_shadows != null:           # RAIN1 (the full renderer only)
		Rain.see(self as Node)
	if what == "clouds" and cloud_shadows != null:             # V5
		_apply_time()
	if what in ["sea_mend", "sea_beds", "sea_waves", "sea_isles", "sea_depth", "sea_shore", "sea_fronts", "sea_open"]:          # V12, V12b, V13: the other way of reading the sea's shader; its numbers stay
		if valley_water:
			valley_water.shader = SeaMend.shader()
			Quality.sea_back(valley_water)
			SeaBeds.numbers(valley_water, wcfg)                # (the floor's pictures are others)
			Quality.sea_look(valley_water)
		for sheet in find_children("*", "MeshInstance3D", true, false):
			if sheet is Sea and (sheet as Sea).mat:
				(sheet as Sea).set_waves()                       # V13: lower waves, for the boats too
	if what == "walk" and field:                               # W1: the ways are found again
		field.services_changed()
		field.refresh()
	if what == "stone" and field:                              # S1 to S4
		StoneWall.reset()
		field.lane_stone.reset()
		field.stone_floors_reset()
		_palette_env()
		field.services_changed()
		field.refresh()


## Tell the seas and the ground which looks are on (some only where there is a depth map: the island; some switched in Test tools).
func _shore_switch() -> void:
	if valley_water:
		var m := valley_water
		Quality.sea_back(m)                                  # GS1
		m.set_shader_parameter("depth_on", 1.0 if depth_ready else 0.0)
		m.set_shader_parameter("sea3_on", 1.0 if sea3_look and depth_ready else 0.0)   # sea round one
		m.set_shader_parameter("roll_bend", Sea.bend_m if Sea.bend_on else 0.0)
		m.set_shader_parameter("sea3_weave", 1.0 if StoneRun.on("weave") else 0.0)   # F2
		m.set_shader_parameter("sea1_on", 1.0 if sea1_look else 0.0)   # SEA1
		m.set_shader_parameter("sea2_on", 1.0 if sea2_floor else 0.0)   # SEA2
		var cuts := []
		for r in SeaRocks.all:
			if int(r.get("spot", 0)) == 0 and (SeaRocks.cleared.has(int(r.id)) or SeaRocks.aside.has(int(r.id))) and cuts.size() < 32:
				cuts.append(Vector4((r.p as Vector2).x, (r.p as Vector2).y, float(r.s) * 0.6, 0.0))
		m.set_shader_parameter("sea2_ncut", cuts.size())
		while cuts.size() < 32:
			cuts.append(Vector4.ZERO)
		m.set_shader_parameter("sea2_cut", cuts)
		m.set_shader_parameter("soft_on", 1.0)
		m.set_shader_parameter("polish_on", 1.0)
		Quality.sea_look(m)
	if field_mat:
		var sw: Dictionary = wcfg.get("soft", {})
		field_mat.set_shader_parameter("wet_height", float(sw.get("wet_height", 0.0)))
		field_mat.set_shader_parameter("pebble_far_flat", float(sw.get("pebble_far_flat", 0.0)))
		field_mat.set_shader_parameter("pebble_mix", float(wcfg.get("close", {}).get("pebble_mix", 0.0)))
		if not wcfg.is_empty():
			field_mat.set_shader_parameter("wet_dark", float(wcfg.wet_dark))


## One triangle of terraced ground (corners: x, z, height in terrace steps, terrace weight),
## cut into its level strips and the wall faces between them.
func _terrace_tri(tri: Array, tst: float, out: Dictionary) -> void:
	var wf: float = PlotField.V.wall_from
	var lo: float = min(tri[0].z, tri[1].z, tri[2].z)
	var hi: float = max(tri[0].z, tri[1].z, tri[2].z)
	for j in range(int(floor(lo)), int(floor(hi)) + 1):
		for band in [[float(j), j + wf, false], [j + wf, j + 1.0, true]]:
			var poly := _clip_k(_clip_k(tri, band[0], 1.0), band[1], -1.0)
			if poly.size() < 3:
				continue
			var pts := []
			var tw := 0.0
			for q in poly:
				pts.append(Vector3(q.x, PlotField.terraced(q.z * tst, q.w), q.y))
				tw += q.w / poly.size()
			var nrm := Vector3.ZERO
			for i in range(1, pts.size() - 1):
				nrm += (pts[i + 1] - pts[0]).cross(pts[i] - pts[0])
			if nrm.length() < 1e-7:
				continue
			nrm = nrm.normalized()
			var wall: bool = band[2] and (tw > 0.5 if not out.has("walled") else tw > 0.3 and out.walled.has(out.cell))      # (D2: a bank without a wall is hill, not masonry)
			for i in range(1, pts.size() - 1):
				for t in [0, i, i + 1]:
					if wall:
						out.wv.append(pts[t])
						out.wn.append(nrm)
					else:
						out.tv.append(pts[t])
						# D2: where the terraces fade out into the hill the light goes over into the hill's own, corner by corner: with one
						# light for each triangle the rock and the grass there met in hard diamonds and saw teeth. The shape stays as it is.
						# A steep bank with no wall before it takes the hill's light too, or it lies there as a patch of bare rock.
						var fade := (1.0 if band[2] and out.has("walled") and not out.walled.has(out.cell) else 1.0 - smoothstep(0.35, 0.8, poly[t].w)) if out.has("hill") and TerraceLook.on() else 0.0
						out.tn.append(nrm if fade <= 0.0 else nrm.lerp(_hill_normal(out.hill, poly[t].x, poly[t].y), fade).normalized())
						out.tc.append(Color(0.0 if band[2] else poly[t].w, 0.0, 0.0))


## K7: one square metre of ground with the player's terraces in it: cut along each wall's foot, its top edge and where its flat ends, so that walls and flats
## are true whatever the grid. The hill between them is left as it is. What is drawn is what Terraces.ground says.
func _own_terrace(k: int, bands: Array, parts: PackedVector3Array, rock: PackedByteArray, n: int, half: float, at: Vector2, out: Dictionary) -> void:
	var lean := Terraces.LEAN
	var P := []
	var cov := []                                               # how much bare earth there is before the cliffs
	for kk in [k, k + 1, k + n + 1, k + n]:
		P.append(Vector3(-half + (kk % n) + at.x, -half + (kk / n) + at.y, parts[kk].x))
		cov.append(rock[kk] / 255.0 if not rock.is_empty() else 0.0)
	var strips := []                                            # [from, to, what: 0 hill, 1 a wall's face, 2 its flat, the band, other bands over the same heights]
	var low := -1e9
	var over := false
	for b in bands:
		over = over or b[0] < low - 1e-4
		if b[0] - low > 1e-4:
			strips.append([low, b[0], 0, null, []])
		strips.append([b[0], b[0] + lean, 1, b, []])
		strips.append([b[0] + lean, b[3], 2, b, []])
		low = maxf(low, b[3])
	strips.append([low, 1e9, 0, null, []])
	if over:                                                    # TH1: a wall that is being made higher or lower: the old one and the new one lie over each other
		strips = _over_strips(bands, lean)
	for tri in [[0, 1, 2], [0, 2, 3]]:
		var lo := minf(minf(P[tri[0]].z, P[tri[1]].z), P[tri[2]].z)
		var hi := maxf(maxf(P[tri[0]].z, P[tri[1]].z), P[tri[2]].z)
		for S in strips:
			if S[0] > hi or S[1] < lo:
				continue
			var what: int = S[2]
			var E: float = S[3][0] if what > 0 else 0.0
			var H: float = S[3][3] - E if what > 0 else 0.0         # (TH1: how high that wall is)
			var q: Vector4 = S[3][1] if what > 0 else Vector4.ZERO
			var poly := []
			for i in tri:
				poly.append(Vector4(P[i].x, P[i].y, P[i].z, q[i]))
			poly = _clip_k(_clip_k(poly, S[0], 1.0), S[1], -1.0)
			if poly.size() < 3:
				continue
			# At a wall's end the ground bends between the corners (lower along the hill and less full at once): cut finer there. Only what an edge's own two
			# ends say decides, so the triangle on its other side does the same and no gap opens.
			var fine := []
			for i in poly.size():
				var c0: Vector4 = poly[i]
				var c1: Vector4 = poly[(i + 1) % poly.size()]
				fine.append(c0)
				var bent := absf((c1.w - c0.w) * (c1.z - c0.z)) * (H / lean if what == 1 else 1.0) if what > 0 else 0.0
				for b in S[4]:
					bent = maxf(bent, absf((Terraces.full(b[1], c1.x - P[0].x, c1.y - P[0].y) - Terraces.full(b[1], c0.x - P[0].x, c0.y - P[0].y)) * (c1.z - c0.z)) * ((b[3] - b[0]) / lean if what == 1 else 1.0))
				if bent > 0.04:
					fine.append((c0 + c1) * 0.5)
			if fine.size() > poly.size():
				var mid := Vector4.ZERO
				for c: Vector4 in fine:
					mid += c / fine.size()
				poly = [mid] + fine + [fine[0]]
			var pts := []
			var till := PackedFloat32Array()
			var filled := PackedFloat32Array()
			var tw := 0.0
			for c in poly:
				var y: float = c.z
				if what == 1:
					y = lerpf(c.z, E + H * clampf((c.z - E) / lean, 0.0, 1.0), c.w)
				elif what == 2:
					y = lerpf(c.z, E + H, c.w)
				tw += c.w / poly.size()
				var tilled: float = c.w * float(S[3][2]) if what > 0 else 0.0
				for b in S[4]:
					var wb := Terraces.full(b[1], c.x - P[0].x, c.y - P[0].y)
					y += Terraces.lift(c.z, b[0], wb, b[3]) - c.z
					tilled += wb * float(b[2])
					tw += wb / poly.size()
					c.w += wb
				filled.append(c.w)
				pts.append(Vector3(c.x, y, c.y))
				till.append(tilled)
			var nrm := Vector3.ZERO
			for i in range(1, pts.size() - 1):
				nrm += (pts[i + 1] - pts[0]).cross(pts[i] - pts[0])
			if nrm.length() < 1e-7:
				continue
			nrm = nrm.normalized()
			var wall := what == 1 and tw > 0.3
			for i in range(1, pts.size() - 1):
				for t in [0, i, i + 1]:
					if wall:
						out.wv.append(pts[t])
						out.wn.append(nrm)
						continue
					out.tv.append(pts[t])
					var fade := 1.0 if what != 2 else 1.0 - smoothstep(0.35, 0.8, filled[t])      # (as in _terrace_tri: where the flat runs out the light goes over into the hill's)
					out.tn.append(nrm if fade <= 0.0 else nrm.lerp(_hill_normal(out.hill, poly[t].x, poly[t].y), fade).normalized())
					var u: float = poly[t].x - P[0].x
					var v: float = poly[t].y - P[0].y
					var g := Terraces.full(Vector4(cov[0], cov[1], cov[2], cov[3]), u, v)
					out.tc.append(Color(till[t] / maxf(1.0 - g, 0.2) if what == 2 else 0.0, g, 0.0))


## TH1: the same strips where bands lie over each other: cut at every height where one of them begins or ends, each with all that lie there.
static func _over_strips(bands: Array, lean: float) -> Array:
	var cuts := []
	for b in bands:
		cuts.append_array([b[0], b[0] + lean, b[3]])
	cuts.sort()
	var out := [[-1e9, cuts[0], 0, null, []]]
	for i in range(1, cuts.size()):
		if cuts[i] - cuts[i - 1] < 1e-4:
			continue
		var mid: float = (cuts[i] + cuts[i - 1]) * 0.5
		var here := bands.filter(func(b): return mid > b[0] and mid < b[3])
		out.append([cuts[i - 1], cuts[i], 0 if here.is_empty() else (1 if here.any(func(b): return mid < b[0] + lean) else 2), null if here.is_empty() else here[0], here.slice(1)])
	out.append([cuts[-1], 1e9, 0, null, []])
	return out


## D2: which way the hill would face at (x, z) if it had no terraces, from its 1 m grid: [parts, n, half, at].
func _hill_normal(g: Array, x: float, z: float) -> Vector3:
	var parts: PackedVector3Array = g[0]
	var n: int = g[1]
	var fx := clampf(x - (g[3] as Vector2).x + float(g[2]), 1.0, n - 2.001)
	var fz := clampf(z - (g[3] as Vector2).y + float(g[2]), 1.0, n - 2.001)
	var k := int(fz) * n + int(fx)
	var u := fx - int(fx)
	var v := fz - int(fz)
	var d := Vector2.ZERO
	for c in [[k, (1.0 - u) * (1.0 - v)], [k + 1, u * (1.0 - v)], [k + n, (1.0 - u) * v], [k + n + 1, u * v]]:
		d += Vector2(parts[c[0] - 1].x - parts[c[0] + 1].x, parts[c[0] - n].x - parts[c[0] + n].x) * float(c[1])
	return Vector3(d.x, 2.0, d.y).normalized()


## The part of a polygon (corners as in _terrace_tri) on one side of a terrace line.
func _clip_k(poly: Array, level: float, side: float) -> Array:
	var res := []
	for i in poly.size():
		var a: Vector4 = poly[i]
		var b: Vector4 = poly[(i + 1) % poly.size()]
		var da := side * (a.z - level)
		var db := side * (b.z - level)
		if da >= 0.0:
			res.append(a)
		if (da > 0.0 and db < 0.0) or (da < 0.0 and db > 0.0):
			var q := a.lerp(b, da / (da - db))
			q.z = level
			res.append(q)
	return res


## Vine rows on or off (v1.49): the rows themselves, and how much painted green stays under them.
func _vine_look() -> void:
	if terrace_walls == null:
		return
	var vines: bool = TerraceWalls.vines_on and bool(terrace_walls.vcfg.on)
	terrace_walls._vine_holder.visible = vines
	for tw3 in terrace_walls_more:
		tw3._vine_holder.visible = vines
	if field_mat != null:
		field_mat.set_shader_parameter("painted_rows", float(terrace_walls.vcfg.paint) if vines else 1.0)


## The rock look (v1.47): the ground shader's rock and pebbles, the terrace walls'
## dry-stone texture and fill light, and the boulders' texture. Numbers: data/ground.json -> rock.
func _rock_look() -> void:
	if field_mat != null:
		field_mat.set_shader_parameter("rock_amount", float(rock_cfg.amount))
		TerraceLook.ground_look(field_mat)
		_rock_fill(_fill_day)                                # V3
	if crag_mat != null:
		crag_mat.set_shader_parameter("rock_amount", float(rock_cfg.amount))
	if terrace_mat != null:
		var w: Dictionary = rock_cfg.wall
		terrace_mat.set_shader_parameter("col_tex", _tex("stone_wall_c"))
		terrace_mat.set_shader_parameter("nrm_tex", _tex("stone_wall_n"))
		terrace_mat.set_shader_parameter("rgh_tex", null)
		terrace_mat.set_shader_parameter("has_hgt", false)
		terrace_mat.set_shader_parameter("tex_scale", float(w.scale))
		var t: Array = w.tint
		terrace_mat.set_shader_parameter("tint", Vector3(t[0], t[1], t[2]))
		var pieces_on := terrace_walls != null
		terrace_mat.set_shader_parameter("gain", float(w.gain) * (float(terrace_walls.cfg.flat_gain) if pieces_on else 1.0))
		terrace_mat.set_shader_parameter("fill", float(w.fill))
		# the wall pieces (v1.48) are separate stones, so they take a plain rock surface, not a
		# picture of a wall; toned to the wall's average colour so far walls (flat) match near ones
		if terrace_piece_mat == null:
			terrace_piece_mat = terrace_mat.duplicate()
			terrace_piece_mat.shader = load("res://shaders/plaster_tex.gdshader")      # (N19: the flat face is drawn another way)
		for key in ["col_tex", "nrm_tex", "rgh_tex", "has_hgt", "tex_scale", "tint", "gain", "fill"]:
			terrace_piece_mat.set_shader_parameter(key, terrace_mat.get_shader_parameter(key))
		terrace_piece_mat.set_shader_parameter("gain", float(w.gain))
		if TerraceLook.on():                       # C1, D2: the walls of single stones have their own material; the flat face, seen beside houses and far off, matches it
			TerraceLook.flat_face(terrace_mat)
		else:
			var pm: Array = w.piece_tint
			terrace_piece_mat.set_shader_parameter("col_tex", _tex(String(w.piece_tex) + "_c"))
			terrace_piece_mat.set_shader_parameter("nrm_tex", _tex(String(w.piece_nrm) + "_n"))
			terrace_piece_mat.set_shader_parameter("tex_scale", float(w.piece_scale))
			terrace_piece_mat.set_shader_parameter("tint", Vector3(t[0] * pm[0], t[1] * pm[1], t[2] * pm[2]))
	if boulder_mat != null:
		var b: Dictionary = rock_cfg.boulder
		boulder_mat.albedo_texture = _tex("boulder_c")
		boulder_mat.uv1_triplanar = true
		boulder_mat.uv1_world_triplanar = true
		boulder_mat.uv1_scale = Vector3.ONE * float(b.scale)
		boulder_mat.albedo_color = Color(1, 1, 1) * float(b.gain)
		if Cliffs.solid() and TerraceLook.on():           # D1: the fallen rocks are of the cliffs' stone
			var fc: Array = Cliffs.S().stones.fallen
			boulder_mat.albedo_color = Color(fc[0], fc[1], fc[2])


## Crags set into the cliffs (v1.50): rock pieces from tools/kit/rocks.py, scattered where the
## valley's ground is steep, turned to face out of the slope and part buried. Drawing only: the
## ground the rules see is unchanged. Numbers: data/ground.json -> crags.
func _valley_crags(cfg: Dictionary, cover: GroundCover) -> void:
	Kit.ready()
	if not Kit.has("crag"):
		return
	var t0 := Time.get_ticks_msec()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.seed)
	var ledges: Array = Kit.pieces["crag"].get("ledges", ["LedgeA"])
	var starts := []                                    # Vector3 of each run's start, to keep runs apart
	var many := {}
	var shore: float = PlotField.V.shore_z
	var count := 0
	var runs := 0
	var isle := PlotField.land == "island"                 # the island: cliffs anywhere on it, not along one shore line
	var home_tries := int(Island.cfg.crags.tries) if isle else int(cfg.tries)
	var more := PackedInt32Array()                         # V3: one entry per try on another island
	if isle:
		for oi in range(1, Island.isles.size()):
			var os: Dictionary = Island.isles[oi]
			if os.cfg.has("crags"):
				for t in int(os.cfg.crags.tries):
					more.append(oi)
	for i in home_tries + more.size():
		var p := Vector2(rng.randf_range(-138.0, 138.0), rng.randf_range(shore - float(cfg.inland), shore + float(cfg.seaward)))
		if isle:
			p = Vector2(rng.randf_range(-Island.half, Island.half), rng.randf_range(-Island.half, Island.half))
			if i >= home_tries:
				var os2: Dictionary = Island.isles[more[i - home_tries]]
				p = (os2.at as Vector2) + Vector2(rng.randf_range(-float(os2.half), float(os2.half)), rng.randf_range(-float(os2.half), float(os2.half)))
			if Island.coast(p.x, p.y) < 0.0:
				continue
		var y0 := PlotField.height(p.x, p.y)
		if y0 < float(cfg.min_height) or _crag_slope(p).y < float(cfg.min_steep) or PlotField.valley_parts(p.x, p.y).y > 0.02:
			continue                                         # not in the sea, only on steep bare rock, not on farm terraces
		var clash := false
		for q in starts:
			if absf(q.y - y0) < float(cfg.bed_gap) and Vector2(q.x, q.z).distance_to(p) < float(cfg.run_gap):
				clash = true
				break
		if clash:
			continue
		starts.append(Vector3(p.x, y0, p.y))
		runs += 1
		# a bed of rock: ledges one after another along the cliff at this height, both ways
		var size := lerpf(float(cfg.size[0]), float(cfg.size[1]), pow(rng.randf(), float(cfg.size_bias)))
		var thick := size * rng.randf_range(float(cfg.thick[0]), float(cfg.thick[1]))
		var each := int(round(rng.randf_range(float(cfg.run[0]), float(cfg.run[1])) * 0.5))
		for way in [1.0, -1.0]:
			var at := p
			for k in each:
				var sl := _crag_slope(at)
				if sl.y < float(cfg.min_steep) or PlotField.valley_parts(at.x, at.y).y > 0.02:
					break
				var o := Vector2(sl.x, sl.z)
				var zdir := Vector3(o.x, 0.0, o.y).rotated(Vector3.UP, rng.randf_range(-0.12, 0.12))
				var xdir := Vector3.UP.cross(zdir).normalized()
				var sx := size * rng.randf_range(0.85, 1.25)
				var sz := size * rng.randf_range(0.8, 1.3)
				var shape: String = ledges[rng.randi() % ledges.size()]
				if k > 0 or way > 0.0:
					if not many.has(shape):
						many[shape] = {"xf": [], "at": PackedVector2Array()}
					many[shape].xf.append(Transform3D(Basis(xdir * sx, Vector3.UP * thick * rng.randf_range(0.85, 1.15), zdir * sz),
						Vector3(at.x, y0 + rng.randf_range(-0.1, 0.1) * thick, at.y) - zdir * (float(cfg.embed) * sz)))
					many[shape].at.append(at)
					count += 1
				# on along the cliff, then back onto this height
				at += Vector2(xdir.x, xdir.z) * (way * 3.0 * sx * float(cfg.lap))
				for it in 3:
					var g := _crag_slope(at)
					var dy := PlotField.height(at.x, at.y) - y0
					var grade := tan(acos(clampf(1.0 - g.y, 0.05, 1.0)))
					at += Vector2(g.x, g.z) * clampf(dy / maxf(grade, 0.3), -2.0, 2.0)
	crag_mat = ShaderMaterial.new()
	crag_mat.shader = load("res://shaders/rock.gdshader")
	crag_mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	crag_mat.set_shader_parameter("rock_tex", load("res://textures/rock_pebble.png"))
	for key in ["rock_tile", "rock_tile_far", "rock_hue", "rock_contrast"]:
		crag_mat.set_shader_parameter(key, float(rock_cfg[key]))
	for key in ["far_from", "far_to", "wet_height", "wet_dark"]:
		if field_mat != null and field_mat.get_shader_parameter(key) != null:
			crag_mat.set_shader_parameter(key, field_mat.get_shader_parameter(key))
	crag_holder = Node3D.new()
	crag_holder.name = "Crags"
	add_child(crag_holder)
	for shape in many:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Kit.mesh("crag", shape)
		mm.instance_count = many[shape].xf.size()
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = crag_mat
		crag_holder.add_child(mmi)
		crag_xf.append([mm, many[shape].xf, many[shape].at])
	crag_holder.visible = crags_on
	_crags_rehide(cfg, cover)
	_rock_look()
	print("Cliff rocks: %d ledges in %d beds, %d ms" % [count, runs, Time.get_ticks_msec() - t0])


## The ground's outward direction on plan (x, z) and its steepness (y: 0 flat, 1 a wall).
func _crag_slope(p: Vector2) -> Vector3:
	var e := 1.0
	var n := Vector3(PlotField.height(p.x - e, p.y) - PlotField.height(p.x + e, p.y), 2.0 * e, PlotField.height(p.x, p.y - e) - PlotField.height(p.x, p.y + e)).normalized()
	var o := Vector2(n.x, n.z)
	if o.length() < 1e-4:
		return Vector3(1.0, 0.0, 0.0)
	o = o.normalized()
	return Vector3(o.x, 1.0 - n.y, o.y)


## Hide crags that stand where the town is built (after every re-plan).
func _crags_rehide(cfg: Dictionary, cover: GroundCover, pace = null) -> void:
	_crag_args = [cfg, cover]
	for cl in cliffs:                                          # C2
		if not await cl.follow(field_mat, pace):              # V3: broken off: the town has changed again
			return
	if crag_holder != null:
		crag_holder.visible = crags_on and not (Cliffs.on() and not cliffs.is_empty())
	var chart_on := field != null and not field.uncharted().is_empty()
	for b in crag_xf:
		var mm: MultiMesh = b[0]
		for i in b[1].size():
			var built: bool = (cover != null and cover.wear_at(b[2][i]) > float(cfg.hide_wear)) or (chart_on and _no_rock(b[2][i]))   # X3: no rocks on a chart
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)) if built else b[1][i])


## Does this spot lie on an island that is not drawn yet? (EXPLORE1: one that a boat has seen something of is drawn whole, and the cover lies on the rest.)
func _no_rock(p: Vector2) -> bool:
	if not UnknownSea.on():
		return not field.charted_at(p)
	var i := Island.which_at(p)
	return i > 0 and not UnknownSea.shows(str(Island.isles[i].name))


## Fallen rocks along the foot of the cliffs (v1.31). Numbers: plots.json -> valley.boulders.
func _valley_boulders() -> void:
	var B: Dictionary = PlotField.V.boulders
	var rng := RandomNumberGenerator.new()
	rng.seed = 3131
	var mb := MeshBuilder.new()
	var x := -138.0
	while x < 138.0:
		x += float(B.every) * rng.randf_range(0.6, 1.4)
		var z: float = float(PlotField.V.shore_z) - 12.0
		while z < float(PlotField.V.shore_z) + 30.0 and PlotField.height(x, z) > 0.5:
			z += 0.5
		if PlotField.valley_parts(x, z - 14.0).x < float(B.above_height):
			continue                                         # the beach and low shore stay clear
		for i in rng.randi_range(1, 3):
			var r := lerpf(float(B.size_from), float(B.size_to), pow(rng.randf(), 2.0))
			var at := Vector2(x + rng.randf_range(-1.5, 1.5), z + rng.randf_range(0.2, 4.0))
			var y := maxf(PlotField.height(at.x, at.y), -0.6)
			var g := rng.randf_range(0.30, 0.46)
			mb.rock("boulder", Vector3(at.x, y + r * 0.2, at.y), Vector3(r, r * rng.randf_range(0.5, 0.8), r * rng.randf_range(0.7, 1.1)),
				Color(g * 1.08, g, g * 0.9), rng, 0.0, Basis(Vector3.UP, rng.randf() * TAU))
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.roughness = 0.95
	boulder_mat = bm
	_rock_look()
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit({"boulder": bm})
	mi.name = "Boulders"
	add_child(mi)


var sea_fog: SeaFog = null                               # FOG1: null where there is only one island
var cloud_shadows: CloudShadows                          # V5 (26 Dec 2026): null without the PC renderer
## The rock of the islands other than the home one has a little light of its own, so that a cliff in shade is not a dark hole (V3; data/ground.json,
## rock.fill_other_islands): by day only. At night it glowed (seen in the pictures of U3, 25 Dec 2026).
var _fill_day := 1.0


## V2 (25 Dec 2026): each change of the sky's numbers makes Godot draw the sky's light picture (what the sky throws on the town and the sea) anew, over
## eight frames; as the hour moves four times a second it was at it most of the time. While no sky is in the picture and the sun is high, it now waits until the hour has moved a
## little further (data/less_painting.json sky). As soon as the camera looks up far enough to see the sky, it is brought up to date at once.
var sky_due := {}
