extends "res://tests/play/play_test.gd"
## Taking pictures and films: views, tours of a town, the trees.


func _apply_kit_mats(node: Node, km: Dictionary) -> void:
	for c in node.get_children():
		_apply_kit_mats(c, km)
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and km.has(m.resource_name):
				mi.set_surface_override_material(i, km[m.resource_name])


## Sun height above the horizon at a given hour, from -1 (midnight) to 1 (overhead at noon).
func _sun_height(h: float) -> float:
	return sin((h - 6.0) / 12.0 * PI)


## Film mode, for showing movement: `--film=view:frames` holds one view for that many frames
## with the buttons hidden, then quits. Run it with Godot's own recorder, which draws every
## frame however slow the machine is:
##   godot --path godot --write-movie /tmp/clip.avi --fixed-fps 30 -- --cam=... --film=w-out:150
func _film(spec: String) -> void:
	game.get_node("UI").visible = false
	if game.field:
		game.field.get_node("PlotUI").visible = false
		game.field.preview_mi.visible = false
	while _testing:
		await game.get_tree().process_frame
	for v in game.views:
		if v.name == spec.get_slice(":", 0):
			game.cam.set_view(v)
	for i in int(spec.get_slice(":", 1)) + 12:
		await game.get_tree().process_frame
	game.get_tree().quit()


## Screenshot mode for checking the look: `godot --path godot -- --shots=/some/folder`
func _shots(dir: String) -> void:
	var with_ui := "--ui" in OS.get_cmdline_user_args()
	game.get_node("UI").visible = with_ui
	if game.sea_map:
		game.sea_map.visible = with_ui
	if game.field:
		game.field.get_node("PlotUI").visible = with_ui
		game.field.preview_mi.visible = " --ghost=" in " " + " ".join(OS.get_cmdline_user_args())   # issue 14: pictures of the Build tool's ghost
		if game.field.game_ui:                                    # the game's screen: only in pictures that ask for it
			game.field.game_ui.hidden = not with_ui
			game.field.game_ui.set_test(game.field.game_ui.test_open)
			game.field.game_ui.update()
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 6:
		await game.get_tree().process_frame
	while _testing:
		await game.get_tree().process_frame
	for a in OS.get_cmdline_user_args():                 # --colours=N: press the Colours button N times first (v1.37)
		if a.begins_with("--colours=") and game.field:
			for i in int(a.trim_prefix("--colours=")):
				game.field.palette_btn.pressed.emit()
				await game.get_tree().process_frame
	for a in OS.get_cmdline_user_args():                 # tuning aids for pictures (v1.41): --water=name:value,... sets numbers
		if a.begins_with("--water="):                    # on the water; --env=name:value,... sets numbers on the lighting
			for kv in a.trim_prefix("--water=").split(","):
				for m in [game.water_mat, game.valley_water]:
					if m:
						m.set_shader_parameter(kv.get_slice(":", 0), float(kv.get_slice(":", 1)))
		if a.begins_with("--env="):
			for kv in a.trim_prefix("--env=").split(","):
				game.env.set(kv.get_slice(":", 0), str_to_var(kv.get_slice(":", 1)))
	for v in game.views:
		if game.shot_views.size() > 0 and not (v.name in game.shot_views):
			continue
		game.cam.set_view(v)
		RoofTiles.pump(-1.0)                             # R1: every near roof built before the picture
		for i in (24 if game.lighting_full else 4):
			await game.get_tree().process_frame
		await RenderingServer.frame_post_draw
		game.get_viewport().get_texture().get_image().save_png(dir.path_join(v.name + ".png"))
		if OS.get_cmdline_user_args().has("--timing"):
			print("Drawn in %s: %d objects, %d triangles, %d draw calls" % [v.name, int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			# how long a frame takes here (v1.49): the triangle count above does not multiply
			# repeated pieces (MultiMesh), so this is the honest comparison between two builds
			var f0 := Time.get_ticks_usec()
			for i in 4:
				await RenderingServer.frame_post_draw
			print("Frame time in %s: %d ms" % [v.name, int((Time.get_ticks_usec() - f0) / 4000.0)])
		for a in OS.get_cmdline_user_args():             # --frames=N: N more pictures a second apart, to check movement (v1.40)
			if a.begins_with("--frames="):
				for k in int(a.trim_prefix("--frames=")):
					await game.get_tree().create_timer(1.0).timeout
					await RenderingServer.frame_post_draw
					game.get_viewport().get_texture().get_image().save_png(dir.path_join("%s-f%d.png" % [v.name, k + 1]))
	game.get_tree().quit()


## v1.282: a look round a loaded game, for judging the graphics: the biggest town from the views a player uses
## (far, usual, close, street, harbour, the hills behind) at midday, late afternoon and night. Pictures go to BORGO_OUT.
func _look_tour() -> void:
	if Engine.has_meta("look_x"):
		return
	Engine.set_meta("look_x", true)
	Play.ready()
	Play.cfg["autosave"] = false
	for fr in 400:
		await game.get_tree().process_frame
	var tid := int(Towns.ids()[0])
	for t in Towns.ids():
		if Play.families(int(t)) > Play.families(tid):
			tid = int(t)
	for a0 in OS.get_cmdline_user_args():                    # --looktown=<n>: the n-th town instead of the biggest
		if a0.begins_with("--looktown="):
			tid = int(Towns.ids()[clampi(int(a0.trim_prefix("--looktown=")), 0, Towns.ids().size() - 1)])
	var at: Vector2 = Towns.book(tid).at
	if OS.get_cmdline_user_args().has("--piazzaedge2"):      # plan P2: the ground as the game shaped it round each piazza model's edge
		for sv in game.field.services:
			var PM2: Dictionary = PlotField.piazza_model(sv)
			if PM2.is_empty():
				continue
			var ol: PackedVector2Array = sv.piazza_poly
			for i in ol.size():
				var mid := (ol[i] + ol[(i + 1) % ol.size()]) * 0.5
				var o := (mid - (sv.at as Vector2)).normalized()
				var hs := PackedStringArray()
				for d in [-1.0, 0.0, 1.0, 2.0, 4.0, 8.0]:
					hs.append("%.1f" % game.field.height(mid.x + o.x * d, mid.y + o.y * d))
				print("PZ2 edge %d mid %s out %s | shaped ground at -1, 0, 1, 2, 4, 8 m out: %s (well at %s, y %.2f)" % [i, str(mid.snapped(Vector2(0.1, 0.1))), str(o.snapped(Vector2(0.01, 0.01))), " ".join(hs), str(sv.at), float(sv.get("pad_y", -9.0))])
	var day_s := float(Coin.cfg.rent.every_seconds)
	var nf := float(Coin.cfg.day.night_from)
	var dock: Vector2 = at
	for sv in game.field.services:
		if int(sv.get("town", 0)) == tid and str(sv.kind) in ["dock", "pier"]:
			dock = sv.at
	var y0: float = game.field.height(at.x, at.y)
	var views := []
	for yaw in [0.0, 90.0, 180.0, 270.0]:
		views.append(["far-%d" % int(yaw), at, yaw, -24.0, 260.0, 0.45])
		views.append(["usual-%d" % int(yaw), at, yaw, -42.0, 110.0, 0.45])
	views.append(["close-well", at, 200.0, -28.0, 38.0, 0.45])
	views.append(["street", at, 135.0, -14.0, 22.0, 0.45])
	views.append(["harbour", dock, 200.0, -30.0, 60.0, 0.45])
	views.append(["harbour-low", dock, 20.0, -12.0, 45.0, 0.45])
	views.append(["high", at, 200.0, -65.0, 420.0, 0.45])
	views.append(["usual-morning", at, 200.0, -42.0, 110.0, 0.12])
	views.append(["usual-late", at, 200.0, -42.0, 110.0, 0.92])
	views.append(["far-late", at, 0.0, -24.0, 260.0, 0.92])
	views.append(["usual-night", at, 200.0, -42.0, 110.0, 1.08])
	var tag := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lookname="):
			tag = a.trim_prefix("--lookname=") + "-"
		if a.begins_with("--lookonly="):
			var keep := a.trim_prefix("--lookonly=").split(",")
			views = views.filter(func(v: Array) -> bool: return keep.has(str(v[0])))
	if OS.get_cmdline_user_args().has("--lookfacts"):
		var seen := {}
		for c in game.field.boats_node.get_children():
			var nm := str(c.name).rstrip("0123456789_@")
			seen[nm] = int(seen.get(nm, 0)) + 1
		print("LOOKF fishing boats drawn: ", seen)
		print("LOOKF boat kinds by house: ", game.field.trade_by.get(tid, {}).get("boat_kinds", {}))
		for h in game.field.plots.houses:
			if str(h.get("use", "")) == "fishing":
				print("LOOKF fishing house %s: level %d, boats %s" % [game.field.house_id(h), game.field.households.house_level_of(game.field.house_id(h)), str(game.field.trade_by.get(tid, {}).get("boat_kinds", {}).get(game.field.house_id(h), "?"))])
		for sv in game.field.services:
			if int(sv.get("town", 0)) == tid:
				print("LOOKF service %s at %s%s" % [str(sv.kind), str(sv.at), " (site)" if sv.has("site") else ""])
		print("LOOKF town boats: ", game.field.boat_book(tid))
	print("LOOK town %d, %d families, well at %s, dock at %s" % [tid, Play.families(tid), str(at), str(dock)])
	for v in views:
		var p: Vector2 = v[1]
		Coin.clock = float(v[5]) * nf * day_s
		game.cam.set_view({"target": Vector3(p.x, maxf(0.0, game.field.height(p.x, p.y)), p.y), "yaw": float(v[2]), "pitch": float(v[3]), "dist": float(v[4]), "fov": 45.0})
		for fr in 50:
			Coin.clock = float(v[5]) * nf * day_s
			await game.get_tree().process_frame
		game.get_viewport().get_texture().get_image().save_png(_l5_dir() + "/look-%s%s.png" % [tag, str(v[0])])
		print("LOOK %s, %d fps" % [str(v[0]), int(Engine.get_frames_per_second())])
	print("Look tour: done")
	game.get_tree().quit()


func _t2_trees() -> IslandTrees:
	return game.get_node_or_null("IslandTrees") as IslandTrees


func _t2_shots(dir: String) -> void:
	if Engine.has_meta("t2_done"):
		var tr2 := _t2_trees()
		print("T2: after the load: %d trees, %d standing, by kind %s" % [tr2.count if tr2 else -1, tr2.shown if tr2 else -1, str(tr2.by_kind) if tr2 else ""])
		game.get_tree().quit()
		return
	Engine.set_meta("t2_done", true)
	DirAccess.make_dir_recursive_absolute(dir)
	for fr in 20:
		await game.get_tree().process_frame
	var tr := _t2_trees()
	print("T2: %d trees, %d standing, by kind %s (new trees %s)" % [tr.count if tr else -1, tr.shown if tr else -1, str(tr.by_kind) if tr else "", "on" if IslandTrees.new_used() else "off"])
	var views := []
	var lem: Array = Island.resources("lemons")
	if not lem.is_empty():
		views.append({"name": "lemons", "at": lem[0].at, "dist": 45.0, "pitch": -35.0})
	for sv in game.field.services:
		if Towns.has_piazza(str(sv.kind)):
			views.append({"name": "piazza", "at": sv.at, "dist": 55.0, "pitch": -35.0})
			break
	var tb: Dictionary = Towns.book(int(Towns.ids()[0]))
	views.append({"name": "town-high", "at": tb.at, "dist": 170.0, "pitch": -45.0})
	views.append({"name": "town-mid", "at": tb.at, "dist": 80.0, "pitch": -30.0})
	var tag := "new" if IslandTrees.new_used() else "old"
	for v in views:
		var q: Vector2 = v.at
		game.cam.set_view({"target": Vector3(q.x, game.field.height(q.x, q.y), q.y), "yaw": 210.0, "pitch": v.pitch, "dist": v.dist, "fov": 50.0})
		for fr in 8:
			await game.get_tree().process_frame
		await RenderingServer.frame_post_draw
		game.get_viewport().get_texture().get_image().save_png(dir + "%s-%s.png" % [v.name, tag])
		var f0 := Time.get_ticks_usec()
		for i in 8:
			await RenderingServer.frame_post_draw
		print("T2: frame time in %s (%s): %.1f ms" % [v.name, tag, (Time.get_ticks_usec() - f0) / 8000.0])
	if SaveGame.save(game.field, "t2test"):
		Engine.set_meta("pd_before", true)
		game.field.load_game("t2test")
	else:
		game.get_tree().quit()
