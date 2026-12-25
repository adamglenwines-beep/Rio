extends SceneTree
## v1.308: osteria fronts on plain walls, drawn with the game's own rule and prop kit, for pictures (no game needed).
## godot --path godot --script res://tools/front_show.gd -- OUTDIR
var root3: Node3D

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	root3 = Node3D.new()
	root.add_child(root3)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.74, 0.86)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.78, 0.9)
	e.ambient_light_energy = 0.32
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	root3.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 38, 0)
	sun.light_color = Color(1, 0.95, 0.86)
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60
	root3.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 42
	root3.add_child(cam)
	cam.make_current()
	var fronts := [[8.5, 4, 0], [8.5, 5, 1], [7.0, 3, 2], [9.0, 2, 4], [6.0, 1, 1], [8.5, 5, 5], [7.5, 4, 7], [9.0, 3, 9], [7.0, 2, 6]]
	var used := {}
	for i in fronts.size():
		var F: Array = fronts[i]
		var L := float(F[0])
		var grp := Node3D.new()
		root3.add_child(grp)
		_box(grp, Vector3(0, -0.1, 4), Vector3(L + 8, 0.2, 16), Color(0.56, 0.52, 0.46))
		_box(grp, Vector3(0, 3.0, -2.0), Vector3(L, 6.0, 4.0), [Color(0.80, 0.62, 0.42), Color(0.78, 0.50, 0.42), Color(0.82, 0.74, 0.56)][i % 3])
		var walls := [{"a": Vector2(-L / 2, 0), "b": Vector2(L / 2, 0), "n": Vector2(0, 1), "rise": 0.05}]
		var f := ShopFronts.pick("osteria", "show%d" % i, walls, func(at: Vector2, r: float) -> bool: return r < 0 or (at.y > r * 0.3 and at.y < 7.0), int(F[1]), used, int(F[2]))
		for P in f.pieces:
			var y := float(P.get("up", 0.0))
			PropKit.add(grp, str(P.prop), Vector3(P.at.x, y, P.at.y), float(P.get("turn", 0.0)), str(P.variant), P.colours)
		print("%d: %.1f m level %d: %s" % [i, L, int(F[1]), ShopFronts.look_key(f)])
		cam.position = Vector3(2.6, 3.0, 9.4)
		cam.look_at(Vector3(0, 1.35, 0.8))
		for k in 6:
			await process_frame
		root.get_texture().get_image().save_png("%s/front%d.png" % [out, i])
		grp.free()
	var row := Node3D.new()
	root3.add_child(row)
	for B in ["osteria", "store_house", "trade_post", "mule_stable"]:
		var n: Node3D = PropKit.add(row, B, Vector3.ZERO, 0.0, "")
		var g := _box(row, Vector3(0, -0.05, 0), Vector3(30, 0.1, 30), Color(0.5, 0.47, 0.38))
		cam.position = Vector3(6.8, 5.2, 11.6)
		cam.look_at(Vector3(0.3, 2.4, 0.8))
		for k in 6:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [out, B])
		n.free()
		g.free()
	quit()

func _box(p: Node3D, at: Vector3, s: Vector3, c: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	m.mesh = b
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.roughness = 0.95
	m.material_override = mt
	m.position = at
	p.add_child(m)
	return m
