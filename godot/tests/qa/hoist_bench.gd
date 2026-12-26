extends SceneTree
## T3-hoist (27 Dec 2026): a leudo at a pier, 2.4 m wide, on a plain sea, without the game: its hoist and its men, unloading (or loading), seconds instead of minutes.
##   godot --path godot --rendering-method forward_plus ... --resolution 640x360 -s res://tests/qa/hoist_bench.gd -- --out=DIR [--goods=wine:20,salt:20]
##       [--way=off|on] [--side=port|starboard] [--stay=63] [--fps=12] [--from=0] [--to=20] [--view=side|close|deck|pier|low|40m|150m[,more]] [--say]
##       [--tip=9: degrees it is tipped by the sea] [--short=-0.9: a pier that begins only there]
## Every picture is DIR/<view>-<number>.jpg. --side turns the pier to the other side of the boat.

static func arg(n: String, other := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.trim_prefix("--" + n + "=")
	return other


## A pier along the boat's side, in place of the town's harbour (FootWays).
class BenchPier:
	var side := 1.0
	var _seen := 1
	func look() -> void:
		pass
	func _on_deck(p: Vector2) -> bool:
		return p.x * side > 3.95 and p.x * side < 6.35 and absf(p.y) < 14.0 and p.y > from
	var from := -14.0                                         # (--short=-0.9: the pier begins only there: is there still room for the plank?)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := arg("out", "/tmp/hoist")
	DirAccess.make_dir_recursive_absolute(out)
	var fps := float(arg("fps", "12"))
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
	Hoist.ready()
	HoistShow.all = true
	var pier := BenchPier.new()
	pier.from = float(arg("short", "-14"))
	pier.side = 1.0 if arg("side", "port") == "port" else -1.0
	var deck := MeshInstance3D.new()
	deck.mesh = BoxMesh.new()
	(deck.mesh as BoxMesh).size = Vector3(2.4, 0.4, 28.0)
	deck.position = Vector3(5.15 * pier.side, 1.0, 0.0)
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.50, 0.42, 0.33)
	deck.material_override = dm
	w.add_child(deck)
	var b := PropKit.add(w, arg("boat", "leudo"), Vector3.ZERO, 0.0, "Afloat")
	var s := HoistShow.of(b, arg("key", "bench"))
	if OS.get_cmdline_user_args().has("--loads"):               # every kind of load on its board, slung as it stands on a pier: --loads: DIR/loads-0 and -1
		await _loads(w, s, cam, out)
		quit()
		return
	var cargo := {}
	for g in arg("goods", "wine:20,salt:20").split(","):
		cargo[g.get_slice(":", 0)] = int(g.get_slice(":", 1))
	s.stow(arg("way", "off"), cargo)
	var stay := float(arg("stay", "63"))
	while not HoistShow._read():
		await process_frame
	var t := float(arg("from", "0"))
	var to := float(arg("to", "20"))
	var n := 0
	var stand_ins := []
	while t <= to:
		SailingBoat.clock = t
		var tip := deg_to_rad(float(arg("tip", "0.7")))            # --tip=9: as far as the sea of the game tips it at a berth
		b.transform = Transform3D(Basis.from_euler(Vector3(-tip * sin(t * 1.15 + 0.7), 0.0, tip * sin(t * 1.3))), Vector3(0, 0.03 * sin(t * 0.9), 0))
		var when := arg("when")                                 # --when=morning: they come up from below deck first; --when=evening: they came home in the dark and go below
		var hours: Dictionary = {"morning": {"opens": 9.45, "up": t}, "evening": {"down": t - float(Hoist.cfg.below)}}.get(when, {})
		s.berth(Transform3D.IDENTITY, t, stay, 1.0, true, [], Vector3.ZERO, pier, when == "evening", hours)
		for q in stand_ins:                                     # (the town's walkers draw those who are under way; here a plain figure stands in for each)
			q.queue_free()
		stand_ins = []
		for c in HoistShow.crews:
			var q := MeshInstance3D.new()
			q.mesh = CapsuleMesh.new()
			(q.mesh as CapsuleMesh).radius = 0.2
			(q.mesh as CapsuleMesh).height = 1.72
			q.position = Vector3(c.w.at.x, float(c.w.y) + 0.86, c.w.at.y)
			w.add_child(q)
			stand_ins.append(q)
		if OS.get_cmdline_user_args().has("--say"):
			var W := Hoist.at(s.plan, t)
			print("%5.2f s: %s, lift %d at %5.2f, %d done; %d men; hook %s" % [t, W.phase, W.k, W.u, W.done, s.men(), str(s._rig.hook.global_position) if s._rig.has("hook") else "-"])
		if not headless:
			for v in arg("view", "side").split(","):
				var V: Array = {"side": [100.0, -12.0, 17.0, Vector3(2.0 * pier.side, 2.8, 2.6)], "close": [125.0, -14.0, 9.0, Vector3(3.2 * pier.side, 2.2, 2.6)], "deck": [150.0, -30.0, 8.0, Vector3(0.3 * pier.side, 2.0, 2.6)],
					"pier": [60.0, -14.0, 7.0, Vector3(4.6 * pier.side, 2.0, 2.6)], "low": [170.0, -4.0, 16.0, Vector3(2.0 * pier.side, 3.0, 2.0)], "40m": [115.0, -32.0, 40.0, Vector3(1.0, 1.5, 1.0)], "up": [205.0, -24.0, 11.0, Vector3(0.0, 1.6, -4.3)], "walk": [60.0, -20.0, 14.0, Vector3(2.4 * pier.side, 1.6, -1.5)], "mouth": [150.0, -30.0, 5.0, Vector3(0.0, 1.8, -4.9)], "150m": [115.0, -42.0, 150.0, Vector3(1.0, 1.5, 1.0)]}[v]
				var dir := Basis(Vector3.UP, deg_to_rad(V[0]) * pier.side) * Basis.from_euler(Vector3(deg_to_rad(V[1]), 0, 0))
				cam.transform = Transform3D(dir, (V[3] as Vector3) + dir.z * float(V[2]))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s-%03d.jpg" % [out, v, n], 0.9)
		HoistShow.crews.clear()
		n += 1
		t += 1.0 / fps
	print("Hoist bench: %d pictures of each view; %d off, %d on, over after %.1f of %.1f s" % [n, s.plan.off, s.plan.on, s.plan.whole, stay])
	quit()


## Every kind of load on its board in one row, on the bench's deck, seen from two sides.
func _loads(w: Node3D, s: HoistShow, cam: Camera3D, out: String) -> void:
	var i := 0
	var seen := {}
	Cargo.ready()
	for g in Cargo.cfg.goods:
		var G: Array = Hoist.groups({g: 5}, 1)
		if seen.has(str(G[0].prop) + str(G[0].variant)):
			continue
		seen[str(G[0].prop) + str(G[0].variant)] = 1
		var e: Dictionary = s._group(G[0], 0)
		(e.node as Node3D).top_level = true
		(e.node as Node3D).global_position = Vector3((i % 7) * 1.7 - 5.0, 20.0 - floorf(i / 7.0) * 1.9, floorf(i / 7.0) * 1.2)
		print("Hoist bench: %d %s, %s" % [i, g, G[0].prop])
		i += 1
	await process_frame
	for v in 2:
		var at := Vector3(0.2, 19.4, 0.6)
		var dir := Basis(Vector3.UP, deg_to_rad([12.0, 70.0][v])) * Basis(Vector3.RIGHT, deg_to_rad([-18.0, -30.0][v]))
		if v == 1:
			for n in s.boat.get_children():
				if str(n.name).begins_with("Load_") or str(n.name).begins_with("@"):
					n.rotation.y = deg_to_rad(65.0)
			dir = Basis(Vector3.UP, deg_to_rad(0.0)) * Basis(Vector3.RIGHT, deg_to_rad(-35.0))
		cam.transform = Transform3D(dir, at + dir.z * 13.5)
		for q in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/loads-%d.jpg" % [out, v], 0.92)
