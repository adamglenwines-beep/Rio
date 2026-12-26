extends SceneTree
## P2: the gozzo pulled up a beach or a boat ramp and pushed down again, on the game's own sea, without the town (~1.5 GB, starts in seconds; as tests/qa/net_bench.gd):
##   godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 640x360 --fixed-fps <fps times views> -s res://tests/qa/haul_bench.gd
##     -- --out=DIR --ground=steep|gentle|ramp --when=home|morn --view=close,side --fps=12 --from=-3 --to=17 [--side=-1] [--fast=5] [--light=dusk|night] [--shots=0.5,2,3.4]
## Seconds since the bow touched, or in the morning since they came to the boat. --shots: only these moments. Headless it only counts (feet, hands, rope: "QA haul").

const VIEWS := {                         # yaw (0 = from the sea), pitch, metres away, what it looks at: along the way (d), height
	"close": [62.0, -14.0, 9.5, -1.8, 0.9], "side": [90.0, -8.0, 12.0, -1.0, 0.9], "bow": [148.0, -13.0, 7.0, -3.0, 1.1], "stern": [-35.0, -16.0, 8.5, 1.0, 0.6],
	"his": [-42.0, -36.0, 15.0, -2.6, 0.2], "back": [150.0, -28.0, 11.0, -2.4, 0.6], "low": [-28.0, -7.0, 9.0, -2.2, 0.4], "down": [178.0, -24.0, 7.5, -2.6, 0.6], "crest": [-150.0, -50.0, 3.0, -2.6, 1.1], "far40": [-42.0, -36.0, 40.0, -2.6, 0.2], "stones": [-60.0, -40.0, 4.0, 0.6, 0.4], "post": [-50.0, -26.0, 3.2, -4.4, 1.4], "wench": [60.0, -22.0, 4.0, -5.2, 1.6], "keelview": [-12.0, -3.0, 4.5, 0.6, 0.5],
	"over": [10.0, -60.0, 7.0, -3.0, 0.5], "winch": [140.0, -12.0, 5.0, -4.2, 1.5], "crank": [65.0, -10.0, 4.5, -4.2, 1.3], "front": [-25.0, -14.0, 5.0, -4.2, 1.3], "left": [-75.0, -14.0, 9.5, -1.8, 0.9], "high": [40.0, -38.0, 45.0, 2.0, 0.0], "usual": [30.0, -42.0, 110.0, 2.0, 0.0], "in": [62.0, -14.0, 9.0, 6.0, 0.6]}
const GROUND := {"deep": [1.0, 1.0, 1.0, 1.0, -0.6, -0.7, -0.8, -0.9, -0.7, -0.9, -1.1, -1.25, -1.35, -1.45, -1.55, -1.6, -1.7, -1.74, -1.79, -1.91, -2.01, -2.13],
	"steep": [1.73, 1.64, 1.54, 1.42, 1.29, 1.12, 0.91, 0.69, 0.46, 0.14, -0.25, -0.46, -0.67, -0.87, -1.07, -1.27, -1.46, -1.64, -1.79, -1.91, -2.01, -2.13],
	"gentle": [1.62, 1.5, 1.39, 1.29, 1.19, 1.08, 0.95, 0.82, 0.68, 0.54, 0.39, 0.08, -0.15, -0.28, -0.4, -0.51, -0.62, -0.72, -0.81, -0.89, -0.92, -0.99],
	"ramp": [1.35, 1.25, 1.2, 1.1, 0.9, 0.6, 0.2, -0.1, -0.45, -0.75, -1.0, -1.15, -1.25, -1.35, -1.45, -1.5, -1.6, -1.64, -1.79, -1.91, -2.01, -2.13]}

var cam := Camera3D.new()
var sea: Sea
var kind := "steep"


func _initialize() -> void:
	StoneRun.set_on("beach_haul", true)
	_go.call_deferred()


func _arg(k: String, other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.trim_prefix("--" + k + "=")
	return other


func _high(p: Vector2) -> float:                              # dir = -z: d = -z
	var a: Array = GROUND["deep" if _arg("shore") == "deep" else kind]   # (Y6: deep = the ramp stands free in the water, as at a quay)
	var u := clampf(-p.y + 6.0, 0.0, a.size() - 1.001)
	return lerpf(a[int(u)], a[int(u) + 1], u - floorf(u))


func _ramp(p: Vector2) -> float:
	var z := -p.y + 3.0
	return maxf(_high(p), 1.17 - maxf(z, 0.0) * 0.3) if z < 7.0 else _high(p)


## The paving and the walls round the ramp, nearly as the game lays them (field_harbour.gd _lay_ramp), and with the new look the ramp itself.
func _stone_round(w: Node3D) -> void:
	StoneWall.ready()
	LaneStone.ready()
	var top := Vector2(0, 3)
	var d := Vector2(0, -1)
	var tint := StoneWall.tint(Origins.colour(Origins.of_island("")))
	var sw := StoneWall.new(5)
	sw.datum = 1.2
	sw.wet_y = 0.45
	var z0 := 0.0 if BoatRamp.on() else 0.6
	if BoatRamp.on():
		BoatRamp.ready()
		sw.weed = BoatRamp._col(BoatRamp.cfg.wet.weed_col)
		var laid := BoatRamp.lay(w, top, d, 1.2, 0.3, 7.0, tint, _arg("calm", "open"))
		var tris := 0
		print("QA ramp: %d triangles, lighter versions %s" % [BoatRamp.last_tris, str(RenderingServer.mesh_get_surface(laid.mesh.get_rid(), 0).get("lods", []).map(func(l): return l.index_data.size() / (2 if laid.mesh.surface_get_array_len(0) <= 65536 else 4) / 3))])
		var r := Node3D.new()
		w.add_child(r)
		r.position = Vector3(0, 0, 3.0)
		r.rotation.y = PI
		BoatRamp.landing(r, 1.2, top)
		RampWash.add(r, 1.17, 0.3, 7.0, _arg("calm", "open"))
	var mb := MeshBuilder.new()
	mb.quad("cobble", Vector3(-2.5, 1.2, 3.0 - z0), Vector3(2.5, 1.2, 3.0 - z0), Vector3(2.5, 1.2, 7.0), Vector3(-2.5, 1.2, 7.0), Vector3.UP)
	for sd: float in [-1.0, 1.0]:
		if BoatRamp.on():
			mb.quad("cobble", Vector3(sd * 1.6, 1.2, 2.4), Vector3(sd * 2.5, 1.2, 2.4), Vector3(sd * 2.5, 1.2, 3.0), Vector3(sd * 1.6, 1.2, 3.0), Vector3.UP)
		var L := PackedVector2Array()
		var tp := PackedFloat32Array()
		var bt := PackedFloat32Array()
		for k in 15:
			var z := lerpf(0.2, 7.0, k / 14.0)
			L.append(top + d * z + Vector2(1.75 * sd, 0))
			tp.append(1.17 - z * 0.3)
			bt.append(minf(tp[k] - 0.1, -0.7))
		sw.wall(L, bt, tp, -sd, tint, false, 0.0, Callable(), 0.4)
		var x := 1.65 if not BoatRamp.on() else 1.8
		sw.wall(PackedVector2Array([Vector2(2.5 * sd, 2.4), Vector2(x * sd, 2.4)]), PackedFloat32Array([-0.7, -0.7]), PackedFloat32Array([1.2, 1.2]), sd, tint, true, float(LaneStone.cfg.cap_depth), Callable(), 0.2)
		sw.wall(PackedVector2Array([Vector2(2.5 * sd, 2.4), Vector2(2.5 * sd, 7.0)]), PackedFloat32Array([-0.7, -0.7]), PackedFloat32Array([1.2, 1.2]), -sd, tint, true, float(LaneStone.cfg.cap_depth), Callable(), 0.2)
	var mi := MeshInstance3D.new()
	mi.mesh = mb.commit({"cobble": StoneWall.floor_material(3, "cobbles")})
	if _arg("noshade") != "":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mi)
	sw.commit(w)


func _go() -> void:
	kind = _arg("ground", "steep")
	var w := Node3D.new()
	root.add_child(w)
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR        # as the game draws (data/quality.json, smooth)
	root.scaling_3d_scale = 0.77
	root.msaa_3d = Viewport.MSAA_2X
	var light := _arg("light", "noon")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = {"noon": Vector3(-55, 215, 0), "dusk": Vector3(-7, 75, 0), "night": Vector3(-40, 20, 0)}[light]
	sun.light_energy = {"noon": 1.7, "dusk": 0.9, "night": 0.12}[light]
	sun.light_color = {"noon": Color(1.0, 0.95, 0.86), "dusk": Color(1.0, 0.62, 0.36), "night": Color(0.6, 0.7, 1.0)}[light]
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 200.0
	w.add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = {"noon": Color(0.62, 0.74, 0.86), "dusk": Color(0.55, 0.45, 0.5), "night": Color(0.03, 0.04, 0.09)}[light]
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = {"noon": Color(0.66, 0.70, 0.82), "dusk": Color(0.45, 0.42, 0.58), "night": Color(0.20, 0.26, 0.48)}[light]
	e.ambient_light_energy = {"noon": 0.62, "dusk": 0.45, "night": 0.2}[light]
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 5.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.22
	env.environment = e
	w.add_child(env)
	cam.fov = 45.0
	cam.far = 2000.0
	w.add_child(cam)
	cam.make_current()
	cam.fov = 40.0
	var mm = load("res://scripts/main.gd").new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mat.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
	mat.set_shader_parameter("shore_z", 100000.0)
	mm.valley_water = mat
	mm._water_numbers(mat)
	sea = Sea.new()
	sea.setup(mat, 0.0)
	w.add_child(sea)
	var n := 512
	var shore := Image.create_empty(n, n, false, Image.FORMAT_RF)
	var deep := Image.create_empty(n, n, false, Image.FORMAT_RF)
	var edge := 0.0
	while _high(Vector2(0, -edge)) > 0.0:
		edge += 0.05
	for y in n:
		var h := _high(Vector2(0, y - 400))
		for x in n:
			shore.set_pixel(x, y, Color(maxf(-(y - 400.0) - edge, 0.0), 0, 0))
			deep.set_pixel(x, y, Color(1.0 if h > 0.0 else h - clampf((-(y - 400.0) - 25.0) * 0.8, 0.0, 26.0), 0, 0))
	var rect := Vector4(-256, -400, 1.0 / n, 1.0 / n)
	mat.set_shader_parameter("shore_tex", ImageTexture.create_from_image(shore))
	mat.set_shader_parameter("depth_tex", ImageTexture.create_from_image(deep))
	mat.set_shader_parameter("soft_depth_tex", SeaWash.soft_depth(deep, float(mm.wcfg.get("sea3", {}).get("_spread", 14.0))))
	mat.set_shader_parameter("shore_rect", rect)
	mat.set_shader_parameter("sun_dir", sun.global_transform.basis.z.normalized())
	mat.set_shader_parameter("sea3_sun", Vector3(0.4, 0.38, 0.34) if light == "noon" else (Vector3(0.8, 0.4, 0.2) if light == "dusk" else Vector3.ZERO))
	Palette.ready()
	mat.set_shader_parameter("shallow", Palette.col(Palette.cur().sea[0]))
	mat.set_shader_parameter("deep", Palette.col(Palette.cur().sea[1]))
	mm.depth_ready = true
	mm.lighting_full = true
	mm._shore_switch()
	mat.set_shader_parameter("sea1_on", 0.0)
	mat.set_shader_parameter("sea2_on", 0.0)
	sea.set_shore(shore, rect)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(-56, 40):
		for ix in range(-40, 40):
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var p := Vector2((ix + q[0]) * 1.0, (iz + q[1]) * 0.5)
				st.set_uv(p * 0.4)
				st.add_vertex(Vector3(p.x, _high(p), p.y))
	st.generate_normals()
	st.generate_tangents()
	var sand := MeshInstance3D.new()
	sand.mesh = st.commit()
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.74, 0.66, 0.52)
	sm.albedo_texture = load("res://textures/pebbles_c.jpg")
	sm.roughness = 1.0
	sand.material_override = sm
	w.add_child(sand)
	if kind == "ramp":
		PropKit.ready()
		var ramp := Node3D.new()
		w.add_child(ramp)
		ramp.position = Vector3(0, 0, 3.0)
		ramp.rotation.y = PI
		var slip: Node3D = PropKit.add(ramp, "slipway", Vector3(0, 1.2, 0), 0.0) if not BoatRamp.on() else null
		RampWinch.add(ramp, slip, 1.2, Vector2(0, 3))
		_stone_round(w)
	BeachHaulShow.ready()
	var boat: Node3D = GozzoNew.make("", {})
	w.add_child(boat)
	sea.add_float(boat, 3.0, 1.05)
	var crew := GozzoNew.board(boat, int(_arg("place", "5")))
	var H := BeachHaulShow.make(boat, Vector2.ZERO, Vector2(0, -1), _ramp if kind == "ramp" else _high, Vector2(1.5 * int(_arg("side", "1")), 0) * -1.0, kind != "ramp", 3.0 if kind == "ramp" else 0.0)
	var morning := _arg("when", "home") == "morn"
	var have := BeachHaul.whole(H.P) if morning else BeachHaul.whole_home(H.P)   # (Y2: each its own)
	var day := 480.0
	var out0 := 60.0
	var back0 := 200.0
	var row := 40.0
	var S := {"out_from": out0 / day, "out_to": (out0 + have + row) / day, "back_from": back0 / day, "back_to": (back0 + have + row) / day, "ramp_share": have / (have + row), "up_share": have / (have + row), "gather": 4.0 / row, "drift": 0.7, "turn": 7.0 / day}
	print("QA haul: %s %s, side %d, %d heaves, astern %d, touch %.1f, land %.1f s of %.1f" % [kind, _arg("when", "home"), H.side, H.P.heaves, H.P.astern, H.P.touch, BeachHaul.seconds(H.P, morning), have])
	var zero := out0 if morning else back0 + row + have - BeachHaul.seconds(H.P)
	var move := func(b: Node3D, t: Transform3D, dry: float) -> void:
		b.transform = t
		sea.set_float_base(b, t)
		sea.set_float_dry(b, dry)
	sea.after = func() -> void: crew.dip(sea, cam.global_position)
	var out := _arg("out", "/tmp")
	var names := _arg("view", "close").split(",")
	for v in names:
		DirAccess.make_dir_recursive_absolute(out + "/" + v)
	var fps := float(_arg("fps", "12"))
	var fast := float(_arg("fast", "1"))
	var times := []
	if _arg("shots") != "":
		times = Array(_arg("shots").split(",")).map(func(q): return float(q))
	else:
		var q := float(_arg("from", "-3"))
		while q <= float(_arg("to", "17")):
			times.append(q)
			q += fast / fps
	Sea._clock = 200.0
	var home := H.afloat()
	var far := home + Vector2(0, -70)
	var way := PackedVector2Array([home, home.lerp(far, 0.5), far])
	var k := 0
	var was_t := float(times[0]) - 1.0
	for t: float in times:
		for again in (30 if k == 0 or _arg("shots") != "" else 1):    # the way there, so that the crew and the boat have their pose
			var tt := lerpf(maxf(was_t, t - 3.0), t, (again + 1.0) / 30.0) if k == 0 or _arg("shots") != "" else t
			var clock := zero + tt
			var ph := clock / day
			var real := maxf(0.0, tt - was_t) / fast
			was_t = tt
			if not H.go(S, ph, day, crew, real, fast, false, move):
				ph = float(BoatRoutes.ramp(ph, S).phase)
				var g := BoatRoutes.at(ph, home, H.yaw, far, S, clock, way, 7.0)
				var tr := Transform3D(Basis(Vector3.UP, g.yaw), Vector3(g.at.x, 0, g.at.y))
				tr.origin += tr.basis.z * crew.sail(str(g.state), g.at, g.yaw, home, real) + Vector3(H.dir.x, 0, H.dir.y) * H.ahead
				move.call(boat, tr, 0.0)
			if again % 10 == 9:
				await process_frame
		for v in names:
			Sea._clock = 200.0 + t / fast
			var q: Array = VIEWS[v]
			if _arg("bare") != "":                                  # Y6: only the ramp
				boat.visible = false
				for who in H._who.values():
					(who as Node3D).visible = false
			var at := Vector3(0, q[4], -(q[3] + (0.0 if _arg("bare") != "" else minf(H._d, 7.0) * 0.75 if H._d < 100.0 and v != "usual" else 0.0)))
			cam.position = at + Vector3(0, 0, -q[2]).rotated(Vector3.RIGHT, deg_to_rad(-q[1])).rotated(Vector3.UP, deg_to_rad(q[0]))
			cam.look_at(at)
			await RenderingServer.frame_post_draw
			if k == 0 or _arg("shots") != "":
				await process_frame
				await RenderingServer.frame_post_draw
			if DisplayServer.get_name() != "headless":
				root.get_texture().get_image().save_jpg("%s/%s/%05d.jpg" % [out, v, k], 0.92)
			await process_frame
		k += 1
	print("QA haul: done, %d moments" % k)
	mm.free()
	quit()
