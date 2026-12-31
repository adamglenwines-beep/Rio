extends "res://scripts/main.gd"
## V12 (25 Dec 2026): the sea alone, without towns: the game's own light, sky, sea and sea floor round the bare shapes of the four islands, with a few plain
## blocks that throw shade. Needs 1.5 GB and starts in a quarter of a minute (the whole game: 9 GB and minutes). For trying numbers; the last word has
## the whole game (sea_repairs.gd). Start: godot --path godot ... -s? no: godot --path godot res://tests/qa/sea_bench.tscn -- --out=<dir> [--only= --takes= --view=]

var pics


func _ready() -> void:
	_materials()
	_environment()
	PlotField.hill = true
	PlotField.land = "island" if Island.ready() else "valley"
	var land := StandardMaterial3D.new()
	land.albedo_color = Color(0.55, 0.47, 0.32)
	land.roughness = 1.0
	land.metallic_specular = 0.0
	for isl in Island.isles:
		var n: int = isl.n
		var hw: float = isl.half
		var st := 2.0 * hw / (n - 1)
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var ix := PackedInt32Array()
		for z in n:
			for x in n:
				var h: float = isl.h[z * n + x]
				v.append(Vector3(-hw + x * st + isl.at.x, h, -hw + z * st + isl.at.y))
				nn.append(Vector3(isl.h[z * n + maxi(x - 1, 0)] - isl.h[z * n + mini(x + 1, n - 1)], 2.0 * st, isl.h[maxi(z - 1, 0) * n + x] - isl.h[mini(z + 1, n - 1) * n + x]).normalized())
				if x < n - 1 and z < n - 1:
					var k := z * n + x
					ix.append_array([k, k + 1, k + n + 1, k, k + n + 1, k + n])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = nn
		a[Mesh.ARRAY_INDEX] = ix
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		am.surface_set_material(0, land)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		add_child(mi)
	for b in [[70, -96, 16, 16, 10], [95, -87, 7, 6, 7], [108, 60, 6, 9, 6]].slice(0, 2 if pics_only_cala() else 3):       # blocks that throw shade on the sea
		var bi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(b[2], b[3], b[4])
		bm.material = land
		bi.mesh = bm
		bi.position = Vector3(b[0], b[3] * 0.5 + 0.6, b[1])
		add_child(bi)
	sea1_look = Island.sea_shelf()
	sea2_floor = true
	var water := ShaderMaterial.new()
	water.shader = SeaMend.shader()
	water.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	valley_water = water
	_water_numbers(water)
	var sea := Sea.new()
	sea.name = "Sea"
	sea.setup(water, 0.0)
	valley_sea = sea
	add_child(sea)
	_sea_rocks_draw()                                       # V12b: K1's rocks, and two gozzi afloat over Cala's floor, to measure by (one is 5.6 m long)
	for b in [[88.0, 73.0, 60.0], [70.0, 86.0, 20.0]]:
		var g := GozzoNew.make("Afloat", {})
		add_child(g)
		g.position = Vector3(b[0], 0.0, b[1])
		g.rotation.y = deg_to_rad(b[2])
		sea.add_float(g, 2.8, 0.95)
	_shore_bake()
	cam = Camera3D.new()
	cam.set_script(load("res://scripts/orbit_camera.gd"))
	cam.presets = PLOT_VIEWS
	add_child(cam)
	cam.make_current()
	_apply_lighting()
	print("SEA bench ready after %d s" % (Time.get_ticks_msec() / 1000))
	pics = load(preload("res://tests/qa/qa.gd").arg("views", "res://tests/qa/sea_repairs.gd")).new()      # (--views=: another script of views, as tests/qa/mirror.gd)    (kept, or it stops at its first wait)
	pics.run(self)


## V12b: --noblock leaves out the block at Cala, which stands on one of the dark beds.
func pics_only_cala() -> bool:
	return OS.get_cmdline_user_args().has("--noblock")


func _process(_d: float) -> void:
	_floor_light()


func _unhandled_input(_e: InputEvent) -> void:
	pass


func _input(_e: InputEvent) -> void:
	pass
