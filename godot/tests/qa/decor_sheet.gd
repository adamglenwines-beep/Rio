extends SceneTree
## DECO1: every decoration alone, whole, from one three-quarter view, in even light: the pictures of the menu and of the asset sheets. A small scene of its own, not the game:
##   godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 960x880 -s tests/qa/decor_sheet.gd -- --out=DIR [--only=bunting,bulbs] [--clear] [--lit]
## --clear: no background (menu pictures). --lit: the lamps burn. The sheets are laid from these by tools/run/decor_sheets.py.

const Decor := preload("res://scripts/decor.gd")
const View := preload("res://scripts/decor_view.gd")


func _arg(name: String, other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name):
			return a.get_slice("=", 1) if "=" in a else "1"
	return other


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	Decor.ready()
	PropKit.ready()
	var clear := _arg("clear") != ""
	var lit := 1.0 if _arg("lit") != "" else 0.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.80, 0.80, 0.80)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.99, 0.97)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	for L in [[Vector3(-42, 38, 0), 0.9], [Vector3(-25, -70, 0), 0.32]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = L[0]
		sun.light_energy = L[1]
		sun.light_color = Color(1.0, 0.98, 0.94)
		root.add_child(sun)
	root.transparent_bg = clear
	root.msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.fov = 24.0
	root.add_child(cam)
	cam.make_current()
	var floor_ := MeshInstance3D.new()                                 # (what stands on the ground goes a little into it: the ground is there, of the colour of the paper)
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(40, 40)
	var paper := StandardMaterial3D.new()
	paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paper.albedo_color = env.background_color
	floor_.material_override = paper
	root.add_child(floor_)
	var only := _arg("only")
	var view: View = View.new(null)
	root.add_child(view)
	for w in ["bulb", "glass", "glow", "pool"]:
		View.mat(w)
	View.own("LampPost")
	View.burn(lit)
	for k: String in (Decor.cfg.order as Array) + ["pole", "tab"]:
		if only != "" and not k in only.split(","):
			continue
		for c in view.ghost.get_children():
			c.free()
		view._ghost_of = 0
		var K := Decor.kind(k)
		var box := AABB()
		floor_.visible = not clear and (k == "pole" or str(K.get("how", "")) == "ground")
		if k == "tab":                                             # the button of the tab: flags over a lamp
			view.show_ghost({"id": 1, "k": "bunting", "a": {"on": "none", "p": Vector3(-0.95, 1.2, 0)}, "b": {"on": "none", "p": Vector3(0.95, 1.2, 0)}, "look": 0}, true)
			var held := view.ghost.get_children()
			view._ghost_of = 0
			var lamp := Node3D.new()
			root.add_child(lamp)
			var l := MeshInstance3D.new()
			l.mesh = View.own("LampPost")
			l.position = Vector3(0, -3.3, 0.1)
			lamp.add_child(l)
			await _shot(cam, AABB(Vector3(-0.95, -0.35, -0.2), Vector3(1.9, 1.7, 0.4)), k)
			lamp.queue_free()
			assert(not held.is_empty())
			continue
		if k == "pole":
			var n := MeshInstance3D.new()
			n.mesh = View.small("pole")
			view.ghost.add_child(n)
			box = AABB(Vector3(-0.17, 0.0, -0.1), Vector3(0.34, 4.18, 0.2))
		elif str(K.how) == "line":
			var half := (1.2 if K.has("drop") else 0.72) if clear else 1.5
			view.show_ghost({"id": int(_arg("id", "1")), "k": k, "a": {"on": "none", "p": Vector3(-half, 0.15, 0)}, "b": {"on": "none", "p": Vector3(half, 0.15, 0)}, "look": 0}, true)
			box = AABB(Vector3(-half, -0.52, -0.02), Vector3(half * 2.0, 0.69, 0.04))
			if K.has("drop"):
				box = AABB(Vector3(-half, -0.92, -0.02), Vector3(half * 2.0, 1.09, 0.04))
		else:
			view.show_ghost({"id": 1, "k": k, "at": Vector2.ZERO, "yaw": 0.0, "size": 1.0, "look": 0} if str(K.how) == "ground" else {"id": 1, "k": k, "p": Vector3.ZERO, "o": Vector2(0, 1)}, true)
			for n in view.ghost.get_children():
				if n is MultiMeshInstance3D and not (n as Node).is_queued_for_deletion():
					if str(n.name).begins_with("glow"):
						n.visible = lit > 0.0
						continue
					n.visibility_range_end = 0.0
					n.visibility_range_begin = 0.0
					if n.name.contains("far"):
						n.visible = false
					var b: AABB = n.transform * (n as MultiMeshInstance3D).multimesh.get_aabb()
					if str(K.how) == "ground" and b.position.y < 0.0:
						b = AABB(Vector3(b.position.x, 0.0, b.position.z), Vector3(b.size.x, b.end.y, b.size.z))
					box = b if box.size == Vector3.ZERO else box.merge(b)
			if K.has("tree"):                                       # (its leaves for far away stand in the same place)
				view.ghost.get_child(2).visible = false
		await _shot(cam, box, k, -18.0 if str(K.get("how", "")) == "line" else -32.0)
	quit()


## The whole of it in the middle, from the front, a little to the left and from above.
func _shot(cam: Camera3D, box: AABB, k: String, yaw := -32.0) -> void:
	var dir := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(-14.0)) * Vector3(0, 0, 1)
	cam.look_at_from_position(box.get_center() + dir, box.get_center())
	var inv := cam.global_transform.affine_inverse()
	var t := tan(deg_to_rad(cam.fov * 0.5)) * 0.92
	var wide := float(root.size.x) / root.size.y
	var need := 0.0
	for i in 8:
		var q := inv * box.get_endpoint(i) + Vector3(0, 0, 1)
		need = maxf(need, maxf(absf(q.y) / t, absf(q.x) / (t * wide)) + q.z)
	cam.position = box.get_center() + dir * need
	cam.far = need + 60.0
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_arg("out", ".") + "/%s.png" % k)
	print("sheet: ", k, " ", box.size.snapped(Vector3.ONE * 0.01))
