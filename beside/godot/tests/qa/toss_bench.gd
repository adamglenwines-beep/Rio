extends SceneTree
## T5 (29 Dec 2026): the rope tossed on to a bollard, alone on a plain sea beside a piece of quay, under the game's sun: seconds instead of minutes. Pictures into --out:
##   godot --path godot -s res://tests/qa/toss_bench.gd -- --out=DIR --moments=2.8,3.4,4.52 [--aside=0,3,-2.5] [--views=near,low,forty] [--film=0,9.6,12]
## aside: how far to the boat's left the bollard stands. Needs the PC renderer (vulkan) for the look.
const HIM := ["three", "threeb", "six", "twelve", "front", "left", "right_", "behind", "legs", "legsf", "legsb", "legsl", "sleeve", "sleeve2", "sleeve3", "sleeve4"]      # (these look at him, wherever in the boat he is)
const VIEWS := {"front": [Vector3.UP * 0.8, 180.0, 6.0, 2.6], "left": [Vector3.UP * 0.8, 90.0, 6.0, 2.6], "right_": [Vector3.UP * 0.8, -90.0, 6.0, 2.6], "behind": [Vector3.UP * 0.8, 0.0, 6.0, 2.6],      # his front, his sides, his back
	"legs": [Vector3.UP * 0.4, 55.0, 20.0, 1.7], "legsf": [Vector3.UP * 0.4, 160.0, 25.0, 1.7], "legsb": [Vector3.UP * 0.4, -20.0, 20.0, 1.7], "legsl": [Vector3.UP * 0.4, -75.0, 20.0, 1.7], "sleeve": [Vector3.UP * 1.15, 40.0, 4.0, 1.25], "sleeve2": [Vector3.UP * 1.15, -40.0, 4.0, 1.25], "sleeve3": [Vector3.UP * 1.1, 125.0, -10.0, 1.25], "sleeve4": [Vector3.UP * 1.1, -125.0, -10.0, 1.25],
	"three": [Vector3(0, 0.85, 2.0), 55.0, 14.0, 3.0], "threeb": [Vector3(0, 0.85, 2.0), -75.0, 14.0, 3.0], "six": [Vector3(0, 0.85, 2.0), 55.0, 18.0, 6.0], "twelve": [Vector3(0, 0.85, 1.0), 55.0, 25.0, 12.0],      # Y9: the man himself, from 3, 6 and 12 m
	"near": [Vector3(0, 1.0, -1.6), 62.0, 16.0, 6.5], "right": [Vector3(0, 1.0, -1.6), -70.0, 14.0, 6.5], "top": [Vector3(0, 1.0, -1.2), 20.0, 62.0, 7.0], "stone": [Vector3(0, 1.5, 0.95), 140.0, 28.0, 2.6],
	"hands": [Vector3(0, 0.9, 2.4), 50.0, 24.0, 3.0], "hands2": [Vector3(0, 0.9, 2.4), -60.0, 30.0, 3.0], "back": [Vector3(0, 1.0, -1.0), 200.0, 22.0, 7.0], "forty": [Vector3(0, 1.0, -2.0), 40.0, 28.0, 40.0]}


func _arg(k: String, or_: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k):
			return a.get_slice("=", 1)
	return or_


func _init() -> void:
	PropKit.ready()
	var w := Node3D.new()
	root.add_child(w)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	w.add_child(sun)
	sun.look_at_from_position(Vector3(-25.88, 75.43, -60.34), Vector3.ZERO)
	if _arg("dusk", "") != "":                                                # Y9: a low, warm sun and a dim sky
		sun.light_color = Color(1.0, 0.62, 0.36)
		sun.light_energy = 0.9
		sun.look_at_from_position(Vector3(-60.0, 12.0, -20.0), Vector3.ZERO)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.65, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.8, 1.0)
	e.ambient_light_energy = 0.55
	if _arg("dusk", "") != "":
		e.background_color = Color(0.42, 0.36, 0.42)
		e.ambient_light_color = Color(0.62, 0.6, 0.85)
		e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	w.add_child(we)
	for q in [[Vector3(60, 0.1, 60), Vector3(0, -0.05, 0), Color(0.06, 0.24, 0.34)], [Vector3(60, 2.0, 12), Vector3(0, 0.2, 6), Color(0.62, 0.58, 0.5)]]:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = q[0]
		b.mesh = bm
		b.position = q[1]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = q[2]
		b.material_override = mat
		w.add_child(b)
		if _arg("bare", "") != "" and q[0].z > 20.0:                              # (the water lies as high as his shins: a floor under his soles instead)
			TossShow.ready()
			b.position.y = float(TossShow.parts.floor) - 0.05
			mat.albedo_color = Color(0.42, 0.44, 0.45)
	var cam := Camera3D.new()
	cam.fov = 45
	w.add_child(cam)
	cam.make_current()
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	root.scaling_3d_scale = 0.77
	root.msaa_3d = Viewport.MSAA_2X
	var look := ShaderMaterial.new()
	HarbourMaster.ready()
	var LC: Dictionary = HarbourMaster.cfg.line
	look.shader = load("res://shaders/rope.gdshader")
	look.set_shader_parameter("colour", Color(LC.colour[0], LC.colour[1], LC.colour[2]))
	look.set_shader_parameter("thick", float(LC.thick))
	look.set_shader_parameter("twist", load("res://kit/props/bigboats/sail_c.webp"))
	look.set_shader_parameter("gone", Vector2(float(LC.fades[0]), float(LC.fades[1])))
	for i in 3:
		await process_frame
	var moments := []
	for x in _arg("moments", "2.4,2.8,3.42,3.78,4.16,4.5,4.75,5.0,5.2,5.4,5.7,6.2,6.8,8.0,8.6,9.4").split(","):
		moments.append(float(x))
	var F := _arg("film", "").split(",")
	if F.size() == 3:
		moments = []
		for i in int((float(F[1]) - float(F[0])) * float(F[2])):
			moments.append(float(F[0]) + i / float(F[2]))
	for how in _arg("ways", "now").split(","):                                   # Y9: --ways=old,bones = from finished points and from bones, one after the other
		for aside in _arg("aside", "0").split(","):
			var x := float(aside)
			var sp := {"yaw": 0.0, "at": Vector2(0, -4.45)}
			var stone := PropKit.add(w, "bollard_stone", Vector3(x, 1.2, 0.95), 0.0, _arg("kind", "Plain"))      # (--kind=Roped: with rope about its waist)
			var boat := GozzoNew.make("Afloat", {})
			w.add_child(boat)
			var crew := GozzoNew.board(boat, 7)
			if _arg("bare", "") != "":                                            # --bare=1: him alone, without the boat that hides his legs
				for q in boat.find_children("*", "MeshInstance3D", true, false):
					(q as MeshInstance3D).transparency = 1.0
			var toss := TossShow.make(boat, sp, Vector2(x, 0.95), 1.2, look)
			if toss == null:
				print("Toss bench: a stone %.1f m aside is out of his reach" % x)
				continue
			if how != "now":
				toss.bent = how == "bones"
			var home := Transform3D(Basis.IDENTITY, Vector3(0, 0, -4.45))
			var line := TossShow._strip(boat, "MooringLine", look)
			line.mesh = toss.at_rest(home)
			for c: float in moments:
				var moored := c >= float(RopeToss.cfg.clip.end)
				toss.c = c
				toss._does = 1 if c >= 0.0 else 0
				crew.rowing.go("back", 0.0, 3.0, 0.1)
				toss.tell(moored)
				if moored:
					crew.sail("moored", Vector2.ZERO, 0.0, Vector2.ZERO, 0.1)
				else:
					crew._show()
				line.visible = moored
				var t := home.translated(Vector3(0, 0, -(RopeToss.way_left(c) if c > 0.0 else RopeToss.way_left(0.0) - c)))
				boat.transform = t.translated(Vector3(0, float(_arg("swell", "0")) * sin(c * 2.0), 0))
				toss.show(t, cam.global_position)
				for v in _arg("views", "near").split(","):
					var V: Array = VIEWS[v]
					var to: Vector3 = V[0] + (Vector3(0, 0, boat.position.z) if (v.begins_with("hands") or v in HIM) else Vector3.ZERO) + Vector3(0.0 if (v.begins_with("hands") or v in HIM) else x * (0.5 if v != "stone" else 1.0), 0, 0)
					if v in HIM:
						var mid := TossShow._middle(BeachHaulShow.moment(TossShow._clip, c))
						to = Vector3(mid.x, V[0].y, mid.y + boat.position.z)
					var yaw := deg_to_rad(180.0 - float(V[1]))
					var p := deg_to_rad(float(V[2]))
					cam.look_at_from_position(to + Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * float(V[3]), to)
					if DisplayServer.get_name() == "headless":
						continue
					await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("%s/%s_%s%s_%05.2f.png" % [_arg("out", "/tmp"), v, aside, "" if how == "now" else "_" + how, c])
			boat.free()
			stone.free()
	if DisplayServer.get_name() != "headless" and _arg("memory", "") != "":
		for bent: bool in [false, true]:
			var P := TossShow.way(bent)
			var l: Array = [P.bones, P.folds[0].folds, P.folds[1].folds] if bent else [P.places, P.turns]
			print("Toss bench: ", "bones" if bent else "points", " ", l.map(func(x): return x.get_image().get_data_size()))
			for i in (P.mesh as ArrayMesh).get_surface_count():
				var pm := (P.mesh as ArrayMesh).surface_get_material(i) as ShaderMaterial
				print("Toss bench: picture ", i, " ", ["colour", "bumps"].map(func(k): return (pm.get_shader_parameter(k) as Texture2D).get_image().get_data_size()))
	quit()
