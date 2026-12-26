extends SceneTree
## T2: a tartana or leudo sails a short trip on a plain sea, without the game (seconds instead of minutes): off a berth astern, the sail goes up,
## a turn through the wind, a turn before the wind, and in to a berth again. The same scripts/sailing.gd and sailing_boat.gd as in the game.
##   godot --path godot --rendering-method forward_plus ... --resolution 480x300 -s res://tests/qa/sailing_bench.gd -- --out=DIR --boat=leudo
##       [--fps=4] [--from=0] [--to=80] [--view=close|lee|quarter|stern|deck|deck2|hands|helm|above|150m[,more]] [--fast=4] [--say]
## Every picture is DIR/<boat>-<view>-<number>.jpg; --say prints the numbers as well. Without a window (--headless) only --say.

const V := 3.2                          # metres a second

static func arg(n: String, other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.trim_prefix("--" + n + "=")
	return other


func _initialize() -> void:
	_go.call_deferred()


## The way: every corner in directions counted from the wind (0 = straight before it, 180 = into it), metres.
static func course() -> PackedVector2Array:
	var w := Wind.way()
	var p := PackedVector2Array([Vector2.ZERO])
	for e in [[100.0, 12.0], [100.0, 50.0], [240.0, 60.0], [330.0, 45.0], [60.0, 50.0], [60.0, 12.0]]:
		p.append(p[-1] + w.rotated(deg_to_rad(e[0])) * float(e[1]))
	return p


## Where it is after t of `whole` seconds: it backs off its berth, and noses into the other.
static func place(p: PackedVector2Array, t: float, whole: float) -> Dictionary:
	var u := smoothstep(0.0, 1.0, t / whole) * 0.35 + 0.65 * clampf(t / whole, 0.0, 1.0)
	var c := SeaLanes.along(p, u)
	var yaw := atan2(c.heading.x, c.heading.y)
	var d := (c.at as Vector2).distance_to(p[0])
	if t < whole * 0.4 and d < 21.0:
		var h := p[0] - p[1]
		yaw = lerp_angle(atan2(h.x, h.y), yaw, smoothstep(12.0, 21.0, d))
	return {"at": c.at, "yaw": yaw}


func _go() -> void:
	var out := arg("out", "/tmp/sailing")
	DirAccess.make_dir_recursive_absolute(out)
	var id := arg("boat", "tartana")
	var fps := float(arg("fps", "4"))
	var fast := float(arg("fast", "1"))
	var headless := DisplayServer.get_name() == "headless"
	var w := Node3D.new()
	root.add_child(w)
	root.msaa_3d = Viewport.MSAA_4X
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.7
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	w.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.72, 0.85)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	w.add_child(env)
	var sea := MeshInstance3D.new()
	sea.mesh = PlaneMesh.new()
	(sea.mesh as PlaneMesh).size = Vector2(1400, 1400)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.05, 0.25, 0.42)
	sm.roughness = 0.4
	sea.material_override = sm
	w.add_child(sea)
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.far = 1500.0
	w.add_child(cam)
	cam.make_current()
	Coin.ready()
	Trades.ready()
	SailingBoat.all = true
	var b := PropKit.add(w, id, Vector3.ZERO, 0.0, "Afloat")
	var s := SailingBoat.of(b, "bench " + id)
	var p := course()
	var whole := BoatRoutes.length(p) / V
	var marks := Sailing.leg(0.0, whole, BoatRoutes.length(p), 0.3, 12.0, 12.0)
	var from := float(arg("from", "0"))
	var to := float(arg("to", str(whole + 3.0)))
	var views := arg("view", "close").split(",")
	var t := maxf(0.0, from - 8.0)                            # (a run-up, so that what goes on from frame to frame is right)
	var i := 0
	var sub := maxi(1, roundi(30.0 / fps))                    # the rules at 30 looks a second, pictures at fps
	var n := 0
	var long := 13.0 if id == "tartana" else 19.0
	while t <= to:
		var q := place(p, t, whole)
		var W := {"tied": t >= whole, "since": marks.x + t, "until": marks.y - t}
		var tf := Transform3D(Basis(Vector3.UP, q.yaw), Vector3(q.at.x, 0, q.at.y))
		var dt := 1.0 / (fps * sub)
		SailingBoat.clock += dt
		BigBoats.tick(dt)
		var lean := s.go(tf, W, dt * fast, dt, fast, Vector3.ZERO, [])
		b.transform = Transform3D(tf.basis * Basis(Vector3.BACK, lean), tf.origin)
		if i % sub == 0 and t >= from:
			var r := s.rule
			if OS.get_cmdline_user_args().has("--say"):
				print("%5.1f s: yard %.2f open %.2f jib %.2f side %+.2f sheet %.2f full %.2f flutter %.2f lean %+.1f tiller %+5.1f; off the wind %3.0f, push %+.2f; %s, %s" % [t, r.yard, r.open, r.jib, r.side, r.sheet, r.full, r.flutter, r.lean, r.tiller, r.off, r.push, ("aboard " + r.task) if r.aboard else "ashore", s.play.doing if s.play != null else "-"])
			if OS.get_cmdline_user_args().has("--shots"):          # for tools/kit/props/big_boats/rig/preview/preview.py: a film without Godot's renderer
				print("SHOT %s:%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f," % [id, r.open, r.side, r.full, r.flutter, r.yard, r.sheet, r.jib, SailingBoat.clock])
			if not headless:
				for v in views:
					var yaw := 0.0
					var pitch := -14.0
					var dist := long * 1.75
					var at := Vector3(q.at.x, long * 0.3, q.at.y)
					match v:
						"close": yaw = 62.0
						"quarter": yaw = 205.0; pitch = -18.0; dist = long * 1.5
						"lee": yaw = -62.0
						"deck": yaw = 140.0; pitch = -24.0; dist = 9.5; at.y = 1.6
						"deck2": yaw = -140.0; pitch = -20.0; dist = 9.5; at.y = 1.6
						"hands", "helm":                              # close to the one man or the other
							var p2: Vector3 = tf * ((s.hand if v == "hands" else s.helmsman).position + Vector3(0, 1.1, 0)) if s.hand != null else at
							at = p2
							yaw = 120.0 if v == "hands" else 60.0
							pitch = -16.0
							dist = 4.2
						"stern": yaw = 180.0; pitch = -10.0; dist = long * 1.4
						"above": yaw = 120.0; pitch = -45.0; dist = 45.0
						"150m": yaw = 120.0; pitch = -40.0; dist = 150.0
					var dir := Basis.from_euler(Vector3(deg_to_rad(pitch), 0, 0))
					dir = Basis(Vector3.UP, (float(q.yaw) if arg("fixed") == "" else deg_to_rad(float(arg("fixed")))) + deg_to_rad(yaw)) * dir
					cam.transform = Transform3D(dir, at + dir.z * dist)
					await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg("%s/%s-%s-%03d.jpg" % [out, id, v, n], 0.9)
				n += 1
		t += dt * fast
		i += 1
	print("Sailing bench: %d pictures of each view; the whole trip takes %.1f s, the yard may go up at %.1f s and must be in at %.1f s" % [n, whole, -marks.x, marks.y])
	quit()
